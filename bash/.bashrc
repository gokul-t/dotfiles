# .bashrc

# Source global definitions
if [ -f /etc/bashrc ]; then
  . /etc/bashrc
fi

# User specific environment
export LANG="en_US.UTF-8"
if ! locale -a 2>/dev/null | grep -Eqi '^en_US\.utf-?8$' \
  && locale -a 2>/dev/null | grep -Eqi '^C\.utf-?8$'; then
  export LANG="C.UTF-8"
fi
export COLORTERM="truecolor"

if [[ -d "$HOME/bin" && ":$PATH:" != *":$HOME/bin:"* ]]; then
  PATH="$HOME/bin:$PATH"
fi
if [[ -d "$HOME/.local/bin" && ":$PATH:" != *":$HOME/.local/bin:"* ]]; then
  PATH="$HOME/.local/bin:$PATH"
fi
if [[ -d "$HOME/.cargo/bin" && ":$PATH:" != *":$HOME/.cargo/bin:"* ]]; then
  PATH="$HOME/.cargo/bin:$PATH"
fi
if [[ -d "$HOME/ops/bin" && ":$PATH:" != *":$HOME/ops/bin:"* ]]; then
  PATH="$HOME/ops/bin:$PATH"
fi
export PATH

# Keep the portable agent settings available in either shell.
export AI_CLAUDE_AGENT=claude
export AI_COPILOT_AGENT="copilot --autopilot --model auto"
export AI_OPENCODE_AGENT=opencode
if [[ -d "$HOME/Documents/notes" ]]; then
  printf -v _notes_dir '%q' "$HOME/Documents/notes"
  export AI_CLAUDE_AGENT="claude --add-dir $_notes_dir"
  export AI_COPILOT_AGENT="copilot --autopilot --model auto --add-dir $_notes_dir"
  unset _notes_dir
fi
export AI_AGENT="${AI_AGENT:-$AI_CLAUDE_AGENT}"
export WORKTRUNK_COMMIT__GENERATION__COMMAND="MAX_THINKING_TOKENS=0 claude -p --no-session-persistence --model=haiku --tools='' --safe-mode --setting-sources='user' --system-prompt=''"

# Catppuccin Mocha colors for fzf (matches the zsh setup).
export FZF_DEFAULT_OPTS=" \
--color=bg+:#313244,bg:-1,spinner:#f5e0dc,hl:#f38ba8 \
--color=fg:#cdd6f4,header:#f38ba8,info:#cba6f7,pointer:#f5e0dc \
--color=marker:#b4befe,fg+:#cdd6f4,prompt:#cba6f7,hl+:#f38ba8 \
--color=border:#6c7086,label:#cdd6f4"

# Older distro packages do not support selected-bg.
if command -v fzf >/dev/null 2>&1 \
  && printf 'test\n' | FZF_DEFAULT_OPTS= FZF_DEFAULT_OPTS_FILE= command fzf --color=selected-bg:#45475a --filter=test >/dev/null 2>&1; then
  FZF_DEFAULT_OPTS="$FZF_DEFAULT_OPTS --color=selected-bg:#45475a"
fi

# eza reads theme.yml from this directory; pin it for Linux/macOS parity.
export EZA_CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/eza"

# lazygit uses ~/Library/Application Support on macOS; point it at the stowed
# config so the same theme applies on every platform.
export LG_CONFIG_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/lazygit/config.yml"

# Apply personal environment before aliases and tool initialization.
for env_file in "$HOME"/.config/bash/env.d/*.bash "$HOME"/.config/bash/user-env.d/*.bash; do
  [[ -f "$env_file" ]] && . "$env_file"
done
case "$OSTYPE" in
  darwin*)
    for env_file in "$HOME"/.config/bash/darwin.env.d/*.bash "$HOME"/.config/bash/user-darwin.env.d/*.bash; do
      [[ -f "$env_file" ]] && . "$env_file"
    done
    ;;
  linux*)
    for env_file in "$HOME"/.config/bash/linux.env.d/*.bash "$HOME"/.config/bash/user-linux.env.d/*.bash; do
      [[ -f "$env_file" ]] && . "$env_file"
    done
    ;;
esac
unset env_file

if [[ $- == *i* ]]; then
  shopt -s checkwinsize

  if [[ -x /usr/bin/lesspipe ]]; then
    eval "$(SHELL=/bin/sh lesspipe)"
  fi

  if ! command -v starship >/dev/null 2>&1; then
    if [[ -z ${debian_chroot:-} && -r /etc/debian_chroot ]]; then
      debian_chroot=$(cat /etc/debian_chroot)
    fi

    case ${TERM:-} in
      xterm-color|*-256color) color_prompt=yes ;;
    esac
    if [[ -n ${force_color_prompt:-} ]]; then
      if command -v tput >/dev/null 2>&1 && tput setaf 1 >/dev/null 2>&1; then
        color_prompt=yes
      else
        color_prompt=
      fi
    fi
    if [[ ${color_prompt:-} == yes ]]; then
      PS1='${debian_chroot:+($debian_chroot)}\[\033[01;32m\]\u@\h\[\033[00m\]:\[\033[01;34m\]\w\[\033[00m\]\$ '
    else
      PS1='${debian_chroot:+($debian_chroot)}\u@\h:\w\$ '
    fi
    unset color_prompt force_color_prompt
    case ${TERM:-} in
      xterm*|rxvt*) PS1="\[\e]0;${debian_chroot:+($debian_chroot)}\u@\h: \w\a\]$PS1" ;;
    esac
  fi

  if command -v dircolors >/dev/null 2>&1; then
    if [[ -r $HOME/.dircolors ]]; then
      eval "$(dircolors -b "$HOME/.dircolors")"
    else
      eval "$(dircolors -b)"
    fi
    alias ls='ls --color=auto'
    alias grep='grep --color=auto'
    alias fgrep='fgrep --color=auto'
    alias egrep='egrep --color=auto'
  fi
  alias ll='ls -alF'
  alias la='ls -A'
  alias l='ls -CF'
  alias alert='notify-send --urgency=low -i "$([ $? = 0 ] && echo terminal || echo error)" "$(history|tail -n1|sed -e '\''s/^\s*[0-9]\+\s*//;s/[;&|]\s*alert$//'\'')"'

  if ! shopt -oq posix; then
    if [[ -f /usr/share/bash-completion/bash_completion ]]; then
      . /usr/share/bash-completion/bash_completion
    elif [[ -f /etc/bash_completion ]]; then
      . /etc/bash_completion
    fi
  fi
fi

# Uncomment the following line if you don't like systemctl's auto-paging feature:
# export SYSTEMD_PAGER=

# User specific aliases and functions
if [[ -d "$HOME/.bashrc.d" ]]; then
  for rc in "$HOME"/.bashrc.d/*; do
    [[ -f "$rc" ]] && . "$rc"
  done
fi
unset rc

for brew in /opt/homebrew/bin/brew /usr/local/bin/brew /home/linuxbrew/.linuxbrew/bin/brew; do
  if [[ -x "$brew" ]]; then
    eval "$("$brew" shellenv)"
    break
  fi
done

if command -v podman >/dev/null 2>&1; then
  alias docker="podman"
fi

# Docker-API clients (oxker, docker CLI, testcontainers) default to
# /var/run/docker.sock, which Podman does not provide. Point them at the
# rootless Podman socket exposed by podman.socket, unless one is configured.
_podman_socket="${XDG_RUNTIME_DIR:-/run/user/$UID}/podman/podman.sock"
if [[ -z $DOCKER_HOST && -S $_podman_socket ]]; then
  export DOCKER_HOST="unix://$_podman_socket"
fi
unset _podman_socket

if [[ -n "$SSH_CONNECTION" ]]; then
  export EDITOR="vim"
  export VISUAL="vim"
else
  export EDITOR="nvim"
  export VISUAL="nvim"
fi

HISTSIZE=10000
HISTFILESIZE=10000
HISTCONTROL=ignoreboth:erasedups
shopt -s histappend
set -o vi

alias vi="vim"
alias ai="$AI_AGENT"

############################
# Quality of Life Aliases
############################

if command -v eza >/dev/null 2>&1; then
  alias ls="eza --icons always"
  alias ll="eza -lah"
  alias la="eza -A"
  alias l="eza -CF"
fi

alias ..="cd .."
alias ...="cd ../.."

if command -v bat >/dev/null 2>&1; then
  alias cat="bat --paging=never"
fi

alias inv='nvim $(fzf -m --tmux --preview="bat --color=always {}")'

if command -v terraform >/dev/null 2>&1; then
  complete -C "$(command -v terraform)" terraform
fi

if command -v mise >/dev/null 2>&1; then
  if [[ -z "$MISE_GITHUB_TOKEN" ]] && command -v gh >/dev/null 2>&1; then
    MISE_GITHUB_TOKEN="$(gh auth token 2>/dev/null)"
    if [[ -n "$MISE_GITHUB_TOKEN" ]]; then
      export MISE_GITHUB_TOKEN
    else
      unset MISE_GITHUB_TOKEN
    fi
  fi
  eval "$(mise activate bash)"
fi

if command -v starship >/dev/null 2>&1; then
  eval "$(starship init bash)"
fi

if command -v wt >/dev/null 2>&1; then eval "$(command wt config shell init bash)"; fi

if command -v uv >/dev/null 2>&1; then
  eval "$(uv generate-shell-completion bash)"
fi

if command -v fzf >/dev/null 2>&1; then
  eval "$(fzf --bash 2>/dev/null)"
fi

extract() {
  local archive
  for archive in "$@"; do
    [[ -f "$archive" ]] || { printf 'extract: not a file: %s\n' "$archive" >&2; continue; }
    case "$archive" in
      *.tar.bz2|*.tbz2) tar xjf "$archive" ;;
      *.tar.gz|*.tgz)   tar xzf "$archive" ;;
      *.tar.xz|*.txz)   tar xJf "$archive" ;;
      *.tar)            tar xf "$archive" ;;
      *.zip)
        if command -v unzip >/dev/null 2>&1; then unzip -q "$archive"
        else printf '%s\n' "extract: unzip not installed" >&2; fi ;;
      *.7z)
        if command -v 7z >/dev/null 2>&1; then 7z x "$archive" >/dev/null
        else printf '%s\n' "extract: 7z not installed" >&2; fi ;;
      *.gz)  gunzip -k "$archive" ;;
      *.bz2) bunzip2 -k "$archive" ;;
      *) printf 'extract: unknown archive: %s\n' "$archive" >&2 ;;
    esac
  done
}

ports() {
  if command -v ss >/dev/null 2>&1; then
    ss -tulpn 2>/dev/null | column -t
  elif command -v lsof >/dev/null 2>&1; then
    lsof -nP -iTCP -sTCP:LISTEN
  else
    printf '%s\n' "ports: neither ss nor lsof is installed" >&2
    return 1
  fi
}

path() {
  printf '%s\n' "${PATH//:/$'\n'}"
}

serve() {
  local port="${1:-8000}"
  printf 'Serving %s on http://localhost:%s\n' "$PWD" "$port" >&2
  python3 -m http.server "$port"
}

clip() {
  if command -v wl-copy >/dev/null 2>&1; then
    wl-copy "$@"
  elif command -v pbcopy >/dev/null 2>&1; then
    pbcopy "$@"
  elif command -v xclip >/dev/null 2>&1; then
    xclip -selection clipboard "$@"
  elif command -v xsel >/dev/null 2>&1; then
    xsel --clipboard --input "$@"
  else
    printf '%s\n' "clip: no clipboard tool (wl-copy/pbcopy/xclip/xsel)" >&2
    return 1
  fi
}

theyk() {
  if command -v wl-paste >/dev/null 2>&1; then
    wl-paste "$@"
  elif command -v pbpaste >/dev/null 2>&1; then
    pbpaste "$@"
  elif command -v xclip >/dev/null 2>&1; then
    xclip -selection clipboard -output "$@"
  elif command -v xsel >/dev/null 2>&1; then
    xsel --clipboard --output "$@"
  else
    printf '%s\n' "theyk: no clipboard tool (wl-paste/pbpaste/xclip/xsel)" >&2
    return 1
  fi
}

y() {
  local tmp cwd status
  tmp="$(mktemp -t "yazi-cwd.XXXXXX")" || return
  command yazi "$@" --cwd-file="$tmp"
  status=$?
  if IFS= read -r cwd < "$tmp" && [[ "$cwd" != "$PWD" && -d "$cwd" ]]; then
    cd -- "$cwd" || status=$?
  fi
  command rm -f -- "$tmp"
  return "$status"
}

if [[ -d "$HOME/Documents/notes" ]]; then
  n() {
    if (( $# == 0 )); then
      sesh connect "Notes"
      return
    fi
    printf '%s\n' "- $(date '+%Y-%m-%d %H:%M') | $*" >> "$HOME/Documents/notes/inbox.md"
  }
fi

if command -v lazygit >/dev/null 2>&1; then
  alias lg="lazygit"
fi

if [[ $- == *i* && -f $HOME/.bash_aliases ]]; then
  . "$HOME/.bash_aliases"
fi

# Load personal configuration last so it can override shared defaults.
for config_file in "$HOME"/.config/bash/conf.d/*.bash "$HOME"/.config/bash/user-conf.d/*.bash; do
  [[ -f "$config_file" ]] && . "$config_file"
done
case "$OSTYPE" in
  darwin*)
    for config_file in "$HOME"/.config/bash/darwin.conf.d/*.bash "$HOME"/.config/bash/user-darwin.conf.d/*.bash; do
      [[ -f "$config_file" ]] && . "$config_file"
    done
    ;;
  linux*)
    for config_file in "$HOME"/.config/bash/linux.conf.d/*.bash "$HOME"/.config/bash/user-linux.conf.d/*.bash; do
      [[ -f "$config_file" ]] && . "$config_file"
    done
    ;;
esac
unset config_file
