# All the default Omarchy aliases and functions
# (don't mess with these directly, just overwrite them here!)
# /etc/omarchy.conf is written by omarchy-dev-link. When absent, force the
# package default instead of preserving a stale inherited dev-link value before
# we decide which rc file to source.
if [[ -f /etc/omarchy.conf ]]; then
  source /etc/omarchy.conf
  export OMARCHY_PATH="${OMARCHY_PATH:-/usr/share/omarchy}"
else
  export OMARCHY_PATH=/usr/share/omarchy
fi
source "$OMARCHY_PATH/default/bash/rc"
PROMPT_COMMAND="history -a; history -n; ${PROMPT_COMMAND}"
[[ -f "$HOME/.scribebase.env" ]] && source "$HOME/.scribebase.env"
# Add your own exports, aliases, and functions here.
#
# Make an alias for invoking commands you use constantly
# alias p='python'
alias battime='upower -i $(upower -e | grep "BAT") | grep "time to empty" | awk "{print \$4\" \"\$5}"'
alias batinfo='sudo tlp-stat -b && echo "Time remaining:" && upower -i $(upower -e | grep 'BAT') | grep "time to empty"'
alias battery='upower -i $(upower -e | grep "BAT")'

# Power profiles go through TLP (tlpctl talks to tlp-pd), so TLP and Omarchy's
# power menu stay in sync. Each profile sets platform profile, EPP and boost.
alias tlp-prof='echo -n "TLP: "; tlpctl get; echo -n "Platform: "; cat /sys/firmware/acpi/platform_profile; echo -n "EPP: "; cat /sys/devices/system/cpu/cpu0/cpufreq/energy_performance_preference; echo -n "Boost: "; cat /sys/devices/system/cpu/cpufreq/boost'
alias tlp-perf='tlpctl set performance'
alias tlp-bal='tlpctl set balanced'
alias tlp-save='tlpctl set power-saver'

# Git aliases
alias ga='git add'
alias gaa='git add --all'
alias gc='git commit'
alias gs='git status'
alias gp='git push'
alias gdif='git diff --word-diff'

# Neovim aliases
alias vim='nvim'
alias n='nvim'

# eza (better 'ls')
alias ls='eza --icons'
alias lsa='eza -a -lg --icons'
alias ll='eza -lg --icons'
alias lz='eza -lag --icons'
alias lt='eza -lTg --icons'
alias lt1='eza -lTg --level=1 --icons'
alias lt2='eza -lTg --level=2 --icons'
alias lt3='eza -lTg --level=3 --icons'
alias lta='eza -lTag --icons'
alias lta1='eza -lTag --level=1 --icons'
alias lta2='eza -lTag --level=2 --icons'
alias lta3='eza -lTag --level=3 --icons'

# Random c++ alias to make my life easier
alias cr='cmake --build build && ./build/main'

function y() {
  local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
  yazi "$@" --cwd-file="$tmp"
  IFS= read -r -d '' cwd <"$tmp"
  [ -n "$cwd" ] && [ "$cwd" != "$PWD" ] && builtin cd -- "$cwd"
  rm -f -- "$tmp"
}

ssh_auth() {
  # Location to store ssh-agent environment variables
  AGENT_ENV="$HOME/.ssh/agent_env"

  # Check if agent is already running
  if [ -f "$AGENT_ENV" ]; then
    source "$AGENT_ENV" >/dev/null 2>&1
    if ! ps -p "$SSH_AGENT_PID" >/dev/null 2>&1; then
      echo "Old ssh-agent not running, starting a new one..."
      eval "$(ssh-agent -s)" >"$AGENT_ENV"
    else
      echo "ssh-agent already running (PID $SSH_AGENT_PID)"
    fi
  else
    echo "Starting ssh-agent..."
    eval "$(ssh-agent -s)" >"$AGENT_ENV"
  fi

  # Add key if not already loaded
  ssh-add -l >/dev/null 2>&1
  if [ $? -ne 0 ]; then
    echo "Adding SSH key..."
    ssh-add ~/.ssh/id_ed25519
  else
    echo "SSH key already added"
  fi
}

[ -f "$HOME/.local/bin/env" ] && . "$HOME/.local/bin/env"
export PATH="$HOME/.cargo/bin:$PATH"

# zsh-style autosuggestions + syntax highlighting (https://github.com/ramtinJ95/inkline)
if [[ $- == *i* ]]; then
  if [[ -f ~/.local/lib/bash/inkline.so ]]; then
    enable -f ~/.local/lib/bash/inkline.so inkline
  else
    echo "inkline not installed: run scripts/dotfiles install-inkline arch in the dotfiles repo" >&2
  fi
fi
[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"


# Antigravity CLI
export PATH="$HOME/.local/bin:$PATH"
export AGY_CLI_AUTO_COMPACT_OVERRIDE=500K

