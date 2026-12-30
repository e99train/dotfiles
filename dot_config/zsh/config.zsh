[[ -r ~/Repos/znap/znap.zsh ]] ||
    git clone --depth 1 -- https://github.com/marlonrichert/zsh-snap.git ~/Repos/znap
source ~/Repos/znap/znap.zsh


# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi


# Variable defaults
#
EZA_CONFIG_DIR=$HOME/.config/eza
EDITOR=/opt/homebrew/bin/nvim
export MANPAGER='nvim +Man\!'
export MISE_ENV_FILE=.env
export ANDROID_HOME=$HOME/Library/Android/sdk
export TMS_CONFIG_FILE=$HOME/.config/tms/config.toml


# PATH additions
#
export PATH=/opt/homebrew/bin:/opt/homebrew/sbin:$PATH
export PATH="$PATH:$HOME/Documents/Tools/tmux-sessionizer-aarch64-apple-darwin"
export PATH=$PATH:$ANDROID_HOME/emulator
export PATH=$PATH:$ANDROID_HOME/platform-tools
export PATH=$PATH:$HOME/.dotnet/tools
export PATH=$PATH:$HOME/.local/bin


source ~/.config/zsh/colors.zsh


# Vim mode options
#
MODE_CURSOR_VIINS="#ffffff blinking bar"
MODE_CURSOR_REPLACE="$MODE_CURSOR_VIINS #ff0000"
MODE_CURSOR_VICMD="#ababab block"
MODE_CURSOR_SEARCH="#ff00ff steady underline"
MODE_CURSOR_VISUAL="$MODE_CURSOR_VICMD steady bar"
MODE_CURSOR_VLINE="$MODE_CURSOR_VISUAL #00ffff"

KEYTIMEOUT=1

export GITHUB_LS_TOKEN="$(chezmoi secret keyring get --service=githubUIG --user=e99train)"

export KULALA_CORE_LICENSE_TOKEN="$(chezmoi secret keyring get --service=kulala-nvim --user=e99train)"

export CONTEXT7_API_KEY="$(chezmoi secret keyring get --service=context7 --user=e99train)"

# Main plugins
#
znap source romkatv/powerlevel10k
znap source softmoth/zsh-vim-mode
znap source zsh-users/zsh-completions
znap source zsh-users/zsh-autosuggestions

# znap source marlonrichert/zsh-autocomplete
zstyle ':completion:*' file-sort date
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}' 'r:|=*' 'l:|=* r:|=*'
zstyle ':completion:*:processes' command 'ps -afu $USER'

if type brew &>/dev/null; then
    FPATH="/opt/homebrew/share/zsh/site-functions:${FPATH}"
fi

(( $+commands[direnv] )) && znap eval direnv "direnv hook zsh"

alias ta="tmux attach -t"
alias tad="tmux attach -d -t"
alias ts="tmux new-session -s"
alias tl="tmux list-sessions"
alias tksv="tmux kill-server"
alias tkss="tmux kill-session -t"
alias dotnet8="mise x dotnet@8 -- dotnet"

alias ls="eza"
alias fzfp="fzf --preview \"bat --color=always {}\""

alias hr="herdr-project"
alias hwl="herdr workspace list | jq"

if type brew &>/dev/null; then
    FPATH="$(brew --prefix)/share/zsh/site-functions:${FPATH}"
fi

# Skipped in Claude Code shells (CLAUDECODE=1): its shell snapshot copies the `cd` wrapper but not
# zoxide's precmd hook, so zoxide's doctor warns on every `cd` there. Plain builtin cd is fine.
[[ -z $CLAUDECODE ]] && (( $+commands[zoxide] )) && znap eval zoxide 'zoxide init --cmd cd zsh'
# eval "$(zoxide init zsh --cmd cd)"

# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

znap source zsh-users/zsh-history-substring-search


eval "$(mise activate zsh)"

bindkey '^[[A' history-substring-search-up
bindkey '^[[B' history-substring-search-down
znap source zsh-users/zsh-syntax-highlighting

# Yazi function to change cwd when quitting
function y() {
	local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
	yazi "$@" --cwd-file="$tmp"
	IFS= read -r -d '' cwd < "$tmp"
	[ -n "$cwd" ] && [ "$cwd" != "$PWD" ] && builtin cd -- "$cwd"
	rm -f -- "$tmp"
}

for _f in ${HOME}/.config/herdr/plugins/github/herdr-automatic-rename-*/shell/hook.zsh(N); do
  source $_f; break
done

# resterm is not recursive by default, and it resolves exactly one env file per
# workspace root, so both flags are required to reach the subdirectories
alias resterm-uig='resterm --workspace ~/Documents/repos/uig/requests --recursive'

# load the private values (RESTERM_BASIC_AUTH, RESTERM_API_KEY_*, ...) before
# launching resterm, e.g.  resterm-uig  or  set -a; . .env; set +a; resterm-uig
function resterm-uig-secrets() {
	builtin cd -- ~/Documents/repos/uig/requests || return 1
	[[ -f .env ]] || { print -u2 "no .env in $PWD"; return 1 }
	set -a; . ./.env; set +a
	resterm --workspace "$PWD" --recursive
}

source ~/.config/zsh/completions.zsh

# Force macOS PTY driver to broadcast current window size to tmux
# [[ -n "$TMUX" ]] && kill -WINCH $$
