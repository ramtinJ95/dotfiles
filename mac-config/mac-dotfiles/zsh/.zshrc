export EZA_CONFIG_DIR="/Users/ramtin/.config/eza"
export XDG_CONFIG_HOME="$HOME/.config"
export EDITOR="nvim"

setopt SHARE_HISTORY

bindkey '^y' autosuggest-accept
source $(brew --prefix)/share/zsh-autosuggestions/zsh-autosuggestions.zsh

# Yazi function for cwd changes when moving around filesystem
function y() {
	local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
	yazi "$@" --cwd-file="$tmp"
	IFS= read -r -d '' cwd < "$tmp"
	[ -n "$cwd" ] && [ "$cwd" != "$PWD" ] && builtin cd -- "$cwd"
	rm -f -- "$tmp"
}

# Neovim aliases
alias vim='nvim'
alias n='nvim'

# Git aliases
alias gs='git status'
alias gp='git push'
alias gpl='git pull'
alias gaa='git add .'
alias gc='git commit --verbose'
alias gcm='git checkout main && git pull'

# eza (better 'ls')
alias ls='eza --icons=auto'
alias lsa='eza -a -lg --icons=auto'
alias ll='eza -lg --icons=auto'
alias lz='eza -lag --icons=auto'
alias lt='eza -lTg --icons=auto'
alias lt1='eza -lTg --level=1 --icons=auto'
alias lt2='eza -lTg --level=2 --icons=auto'
alias lt3='eza -lTg --level=3 --icons=auto'
alias lta='eza -lTag --icons=auto'
alias lta1='eza -lTag --level=1 --icons=auto'
alias lta2='eza -lTag --level=2 --icons=auto'
alias lta3='eza -lTag --level=3 --icons=auto'

# Random c++ alias to make my life easier
alias cr='cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_EXPORT_COMPILE_COMMANDS=ON && cmake --build build && ./build/main'

# Quality of life aliases
alias ..='cd ..'
alias ...='cd ../..'
alias py='python3'
alias decompress='tar -xvf'
alias compress='tar -cvf'

alias claude='claude --disallowedTools=ScheduleWakeup,ShareOnboardingGuide'

function control() {
	"$HOME/.local/bin/control" "$@"
}

eval "$(starship init zsh)"
eval "$(zoxide init zsh)"
export CPATH=/opt/homebrew/include:$CPATH
export LIBRARY_PATH=/opt/homebrew/lib:$LIBRARY_PATH

export PATH="$PATH:$HOME/.spicetify"

source /opt/homebrew/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# fzf key bindings and completions
source /opt/homebrew/opt/fzf/shell/key-bindings.zsh
source /opt/homebrew/opt/fzf/shell/completion.zsh

# added by Snowflake SnowflakeCLI installer v1.0
export PATH=/Applications/SnowflakeCLI.app/Contents/MacOS/:$PATH

# bun completions
[ -s "$HOME/.bun/_bun" ] && source "$HOME/.bun/_bun"

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"
export PATH="$HOME/.local/bin:$PATH"

# opencode
export PATH=/Users/ramtin/.opencode/bin:$PATH
export PATH="$HOME/go/bin:$PATH"
# ScribeBase remote API
[ -f "$HOME/.scribebase.env" ] && source "$HOME/.scribebase.env"

# Voxcraft remote API
[ -f "$HOME/.voxcraft.env" ] && source "$HOME/.voxcraft.env"

. "$HOME/.atuin/bin/env"

eval "$(atuin init zsh)"

# Antigravity CLI
export AGY_CLI_AUTO_COMPACT_OVERRIDE=500K

# Added by Antigravity CLI installer
export PATH="/Users/ramtin/.local/bin:$PATH"

# Nexus (personal vs work — isolated configs)
alias nexus-personal='/Users/ramtin/personal/nexus/deploy/mac/nexus'
alias nexus-work='XDG_CONFIG_HOME="$HOME/.config/nexus-work" node /Users/ramtin/workspace/intric-monorepo/nexus/src/cli/nexus.ts'
