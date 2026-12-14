# .bashrc

# Source global definitions
if [ -f /etc/bashrc ]; then
  . /etc/bashrc
fi

# User specific environment
export LANG="en_US.UTF-8"

if [[ -d "$HOME/bin" && ":$PATH:" != *":$HOME/bin:"* ]]; then
  PATH="$HOME/bin:$PATH"
fi
if [[ -d "$HOME/.local/bin" && ":$PATH:" != *":$HOME/.local/bin:"* ]]; then
  PATH="$HOME/.local/bin:$PATH"
fi
if [[ -d "$HOME/.cargo/bin" && ":$PATH:" != *":$HOME/.cargo/bin:"* ]]; then
  PATH="$HOME/.cargo/bin:$PATH"
fi
export PATH

# Catppuccin Mocha colors for fzf (matches the zsh setup).
export FZF_DEFAULT_OPTS=" \
--color=bg+:#313244,bg:-1,spinner:#f5e0dc,hl:#f38ba8 \
--color=fg:#cdd6f4,header:#f38ba8,info:#cba6f7,pointer:#f5e0dc \
--color=marker:#b4befe,fg+:#cdd6f4,prompt:#cba6f7,hl+:#f38ba8 \
--color=selected-bg:#45475a \
--color=border:#6c7086,label:#cdd6f4"

# eza reads theme.yml from this directory; pin it for Linux/macOS parity.
export EZA_CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/eza"

# lazygit uses ~/Library/Application Support on macOS; point it at the stowed
# config so the same theme applies on every platform.
export LG_CONFIG_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/lazygit/config.yml"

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

alias vi="vim"

############################
# Quality of Life Aliases
############################

if command -v eza >/dev/null 2>&1; then
  alias ls="eza --icons always"
fi
alias ll="eza -lah"
alias la="eza -A"
alias l="eza -CF"

alias ..="cd .."
alias ...="cd ../.."

if command -v bat >/dev/null 2>&1; then
  alias cat="bat --paging=never"
fi

alias inv='nvim $(fzf -m --tmux --preview="bat --color=always {}")'

if command -v terraform >/dev/null 2>&1; then
  complete -C "$(command -v terraform)" terraform
fi

# Fedora installs these CLI tools through dnf; keep mise from shadowing them.
if [[ -r /etc/fedora-release ]]; then
  export MISE_DISABLE_TOOLS="${MISE_DISABLE_TOOLS:+$MISE_DISABLE_TOOLS,}uv,lazygit"
fi

if command -v mise >/dev/null 2>&1; then
  eval "$(mise activate bash)"
fi

if command -v starship >/dev/null 2>&1; then
  eval "$(starship init bash)"
fi

if command -v wt >/dev/null 2>&1; then eval "$(command wt config shell init bash)"; fi
