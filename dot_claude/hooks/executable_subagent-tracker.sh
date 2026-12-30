#!/bin/bash
# Tracks running subagents for the status line: one marker file per agent under
# $TMPDIR/claude-subagents/<session_id>/. Usage: subagent-tracker.sh start|stop|reset
input=$(cat)
sid=$(jq -r '.session_id // empty' <<<"$input" 2>/dev/null)
[ -z "$sid" ] && exit 0
dir="${TMPDIR:-/tmp}/claude-subagents/$sid"
case "$1" in
  start)
    aid=$(jq -r '.agent_id // empty' <<<"$input")
    [ -n "$aid" ] && mkdir -p "$dir" && jq -r '.agent_type // ""' <<<"$input" > "$dir/$aid" ;;
  stop)
    aid=$(jq -r '.agent_id // empty' <<<"$input")
    [ -n "$aid" ] && rm -f "$dir/$aid" ;;
  reset)
    # Only on a fresh start or resume; /clear and compaction keep running agents.
    case "$(jq -r '.source // ""' <<<"$input")" in startup|resume) rm -rf "$dir" ;; esac ;;
esac
exit 0
