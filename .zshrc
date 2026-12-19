# Kiro CLI pre block. Keep at the top of this file.
[[ -f "${HOME}/Library/Application Support/kiro-cli/shell/zshrc.pre.zsh" ]] && builtin source "${HOME}/Library/Application Support/kiro-cli/shell/zshrc.pre.zsh"

case "$(uname -s)" in
  Darwin*)
    # macOS用Homebrew
    if [[ -x "/opt/homebrew/bin/brew" ]]; then
      eval "$(/opt/homebrew/bin/brew shellenv)"
    fi
    ;;
  Linux*)
    # WSL / Linux用Homebrew (Linuxbrew)
    if [[ -x "/home/linuxbrew/.linuxbrew/bin/brew" ]]; then
      eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
      export BROWSER="/mnt/c/Program Files/Google/Chrome/Application/chrome.exe"
    fi
    ;;
esac

export LANG=ja_JP.UTF-8
export LC_ALL=ja_JP.UTF-8

if [[ "$(uname -r)" == *microsoft* ]]; then
  export TMPDIR="$HOME/tmp"
  export TMP="$TMPDIR"
  export TEMP="$TMPDIR"
  export COMPOSER_TMP_DIR="$TMPDIR"
fi

export EDITOR=nvim
# nvimのTUI起動時に端末機能検出結果を書き出すログ(~/.local/state/nvim/nvim.log)を捨てる
export NVIM_LOG_FILE=/dev/null

export PATH="$HOME/.local/bin:$PATH"

# Volta
export VOLTA_HOME="$HOME/.volta"
export PATH="$VOLTA_HOME/bin:$PATH"

# Zimfw
ZIM_HOME=${ZDOTDIR:-${HOME}}/.zim
if [[ ! ${ZIM_HOME}/init.zsh -nt ${ZIM_CONFIG_FILE:-${ZDOTDIR:-${HOME}}/.zimrc} ]]; then
  source "$(brew --prefix zimfw)/share/zimfw.zsh" init
fi
source "${ZIM_HOME}/init.zsh"

# Starship
eval "$(starship init zsh)"

# fzf
export FZF_DEFAULT_COMMAND="fd --hidden --strip-cwd-prefix --exclude .git"
export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
export FZF_ALT_C_COMMAND="fd --type=d --hidden --strip-cwd-prefix --exclude .git"

_fzf_compgen_path() {
  fd --hidden --exclude .git . "$1"
}
_fzf_compgen_dir() {
  fd --type=d --hidden --exclude .git . "$1"
}

show_file_or_dir_preview="if [ -d {} ]; then eza --tree --color=always {} | head -200; else bat -n --color=always --line-range :500 {}; fi"

export FZF_CTRL_T_OPTS="--preview '$show_file_or_dir_preview'"
export FZF_ALT_C_OPTS="--preview 'eza --tree --color=always {} | head -200'"

_fzf_comprun() {
  local command=$1
  shift

  case "$command" in
    cd)           fzf --preview 'eza --tree --color=always {} | head -200' "$@" ;;
    export|unset) fzf --preview "eval 'echo \$'{}"         "$@" ;;
    ssh)          fzf --preview 'dig {}'                   "$@" ;;
    *)            fzf --preview "$show_file_or_dir_preview" "$@" ;;
  esac
}

[[ -f ~/dev/vendor/fzf-git.sh/fzf-git.sh ]] && source ~/dev/vendor/fzf-git.sh/fzf-git.sh

# eza
alias ls="eza --color=always --long --git --no-filesize --icons=always --no-time --no-user --no-permissions"

# zoxide
eval "$(zoxide init zsh)"
alias cd="z"
alias cdi="zi"

## ghq
function yazi-ghq() {
  local repo=$(ghq list -p | fzf)
  [ -n "$repo" ] && yazi "$repo"
}

zle -N yazi-ghq
bindkey '^]' yazi-ghq

alias ca='cursor-agent'
alias n='nvim'
alias tf='terraform'
export XDG_CONFIG_HOME="$HOME/.config"

autoload -Uz add-zsh-hook
_set_title_precmd() {
  print -Pn "\e]0;%1~\a"
}
_set_title_preexec() {
  print -n "\e]0;${1%% *} | ${PWD:t}\a"
}
add-zsh-hook precmd _set_title_precmd
add-zsh-hook preexec _set_title_preexec

# Google Cloud SDK
if [ -f "${HOME}/google-cloud-sdk/path.zsh.inc" ]; then . "${HOME}/google-cloud-sdk/path.zsh.inc"; fi
if [ -f "${HOME}/google-cloud-sdk/completion.zsh.inc" ]; then . "${HOME}/google-cloud-sdk/completion.zsh.inc"; fi

[ -f ~/.zshrc.local ] && source ~/.zshrc.local

export PATH="$HOME/.local/share/mise/shims:$PATH"
eval "$(mise activate zsh)"

# wt (worktree agent slots)
export PATH="$HOME/dev/tools/wt/bin:$PATH"
eval "$(wt shell-init)"

# Kiro CLI post block. Keep at the bottom of this file.
[[ -f "${HOME}/Library/Application Support/kiro-cli/shell/zshrc.post.zsh" ]] && builtin source "${HOME}/Library/Application Support/kiro-cli/shell/zshrc.post.zsh"
[[ -d /opt/homebrew/opt/curl/bin ]] && export PATH="/opt/homebrew/opt/curl/bin:$PATH"
