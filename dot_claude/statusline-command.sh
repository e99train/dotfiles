#!/bin/bash
# Claude Code status line: model, repo/branch, context bar, usage limit bars + resets, prompt cache, subagents
# Runs every second (refreshInterval), so it avoids forks: one jq call reads every field,
# the branch comes from .git/HEAD directly, and helpers set variables instead of using $(...).
# Written for macOS /bin/bash 3.2.

# UTF-8 so ${#var} counts characters (for right-alignment), not bytes.
export LC_ALL=en_US.UTF-8
right1=""; right2=""

RST=$'\033[0m'; DIM=$'\033[2m'; BOLD=$'\033[1m'
CYAN=$'\033[36m'; MAG=$'\033[35m'; GRN=$'\033[32m'; YEL=$'\033[33m'; RED=$'\033[31m'; BLU=$'\033[34m'
SEP="${DIM} │ ${RST}"

# All fields in one pass, joined by \x1f so empty fields survive `read`.
IFS=$'\x1f' read -r now model cwd repo session tp ctx p5 r5 p7 r7 cobs cexp < <(jq -r '[
  (now | floor),
  (.model.display_name // "Claude"),
  (.workspace.current_dir // .cwd // ""),
  (.workspace.repo | if . then .owner + "/" + .name else "" end),
  (.session_id // ""),
  (.transcript_path // ""),
  (.context_window.used_percentage // ""),
  (.rate_limits.five_hour.used_percentage // ""), (.rate_limits.five_hour.resets_at // ""),
  (.rate_limits.seven_day.used_percentage // ""), (.rate_limits.seven_day.resets_at // ""),
  (.prompt_cache.caching_observed == true),
  (.prompt_cache.expires_at // "")
] | map(tostring) | join("\u001f")' 2>/dev/null)

# color_for PCT -> $color
color_for() {
  local p=${1%.*}; p=${p:-0}
  if [ "$p" -ge 85 ]; then color=$RED
  elif [ "$p" -ge 60 ]; then color=$YEL
  else color=$GRN; fi
}

# bar PCT -> $barstr (10 wide), also sets $color
bar() {
  local p=${1%.*}; p=${p:-0}
  [ "$p" -gt 100 ] && p=100; [ "$p" -lt 0 ] && p=0
  local f=$(( (p * 10 + 50) / 100 )) i
  color_for "$p"
  barstr=$color
  for ((i=0;i<f;i++)); do barstr+="█"; done
  barstr+=$DIM
  for ((i=f;i<10;i++)); do barstr+="░"; done
  barstr+=$RST
}

# reset_in EPOCH -> $rin
reset_in() {
  local d=$(( ${1%.*} - now ))
  if [ "$d" -le 0 ]; then rin=now
  elif [ "$d" -ge 86400 ]; then printf -v rin '%dd%dh' $((d/86400)) $(((d%86400)/3600))
  elif [ "$d" -ge 3600 ]; then printf -v rin '%dh%02dm' $((d/3600)) $(((d%3600)/60))
  else rin="$((d/60))m"; fi
}

# Line 1: model, repo, branch
branch=""
dir=$cwd
while [ -n "$dir" ] && [ "$dir" != "/" ]; do
  if [ -e "$dir/.git" ]; then
    gd="$dir/.git"
    if [ -f "$gd" ]; then  # worktree/submodule: "gitdir: <path>"
      read -r _ gd < "$gd"
      [ "${gd:0:1}" != "/" ] && gd="$dir/$gd"
    fi
    if read -r head < "$gd/HEAD" 2>/dev/null; then
      case "$head" in
        "ref: refs/heads/"*) branch=${head#ref: refs/heads/} ;;
        "ref: "*) branch=${head#ref: } ;;
        *) branch=${head:0:7} ;;
      esac
    fi
    [ -z "$repo" ] && repo=${dir##*/}
    break
  fi
  dir=${dir%/*}
done
[ -z "$repo" ] && [ -n "$cwd" ] && repo=${cwd##*/}

line1="${BOLD}${CYAN}◆ ${model}${RST}${SEP}${BLU}${repo}${RST}"
[ -n "$branch" ] && line1+=" ${MAG}⎇ ${branch}${RST}"

# Line 2: context + limits
if [ -n "$ctx" ]; then
  bar "$ctx"; printf -v pr '%.0f' "$ctx"
  line2="ctx ${barstr} ${color}${pr}%${RST}"
else
  line2="ctx ${DIM}░░░░░░░░░░ --${RST}"
fi

for label in 5h 7d; do
  if [ "$label" = 5h ]; then pct=$p5 rs=$r5; else pct=$p7 rs=$r7; fi
  if [ -n "$pct" ]; then
    bar "$pct"; printf -v pr '%.0f' "$pct"
    line2+="${SEP}${label} ${barstr} ${color}${pr}%${RST}"
    [ -n "$rs" ] && { reset_in "$rs"; line2+=" ${DIM}resets in ${rin}${RST}"; }
  fi
done

# Prompt cache: time left until the cached prefix goes cold
if [ "$cobs" = "true" ]; then
  left=""
  [ -n "$cexp" ] && left=$(( ${cexp%.*} - now ))
  if [ -n "$left" ] && [ "$left" -gt 0 ]; then
    if [ "$left" -ge 3600 ]; then printf -v ct '%dh%02dm' $((left/3600)) $(((left%3600)/60))
    else printf -v ct '%d:%02d' $((left/60)) $((left%60)); fi
    if [ "$left" -le 300 ]; then cc=$RED; elif [ "$left" -le 900 ]; then cc=$YEL; else cc=$GRN; fi
    right2="cache ${cc}${ct}${RST}"
  else
    right2="cache ${DIM}cold${RST}"
  fi
fi

# Hook-tracked subagents: marker files
# written by ~/.claude/hooks/subagent-tracker.sh on SubagentStart/SubagentStop.
shopt -s nullglob
markers=( "${TMPDIR:-/tmp}/claude-subagents/$session"/* )
shopt -u nullglob
[ -z "$session" ] && markers=()

right1="agents ${YEL}●${RST} ${BOLD}${#markers[@]}${RST}"

# Right-align: pad between left and right parts to the terminal width ($COLUMNS, set by
# Claude Code). Falls back to a separator when there is no width or not enough room.
# Claude Code's status line area is narrower than $COLUMNS; it truncates with "…" past
# COLUMNS-4, so stop the right part 4 columns short of the terminal edge.
RMARGIN=4
# vislen STR -> $vl: character count with ANSI color codes (ESC ... m) skipped. A plain
# loop, since bash 3.2's extglob substitution is slow enough to triple the run time.
vislen() {
  local s=$1 pre
  vl=0
  while [[ $s == *$'\033'* ]]; do
    pre=${s%%$'\033'*}; vl=$(( vl + ${#pre} ))
    s=${s#*$'\033'}; s=${s#*m}
  done
  vl=$(( vl + ${#s} ))
}
align() {
  local left=$1 right=$2 pad
  if [ -z "$right" ]; then out=$left; return; fi
  vislen "$left"; pad=$vl; vislen "$right"; pad=$(( ${COLUMNS:-0} - RMARGIN - pad - vl ))
  if [ "$pad" -ge 3 ]; then printf -v out '%s%*s%s' "$left" "$pad" '' "$right"
  else out="${left}${SEP}${right}"; fi
}
align "$line1" "$right1"; line1=$out
align "$line2" "$right2"; line2=$out
printf '%s\n%s\n' "$line1" "$line2"
exit 0
