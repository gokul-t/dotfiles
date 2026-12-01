# Locale
export LANG="en_US.UTF-8"

# Catppuccin Mocha colors for fzf (matches Ghostty, tmux, and nvim).
export FZF_DEFAULT_OPTS=" \
--color=bg+:#313244,bg:#1e1e2e,spinner:#f5e0dc,hl:#f38ba8 \
--color=fg:#cdd6f4,header:#f38ba8,info:#cba6f7,pointer:#f5e0dc \
--color=marker:#b4befe,fg+:#cdd6f4,prompt:#cba6f7,hl+:#f38ba8 \
--color=selected-bg:#45475a \
--color=border:#6c7086,label:#cdd6f4"

# eza reads theme.yml from this directory. Pin it explicitly because the
# default config location differs on macOS, and this repo is used on both.
export EZA_CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/eza"

# lazygit defaults to ~/Library/Application Support on macOS. Point it at the
# stowed config so the same theme/config applies on Linux and macOS.
export LG_CONFIG_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/lazygit/config.yml"

# Base paths and tool roots (all shells)
[[ -d "$HOME/bin" ]] && export PATH="$HOME/bin:$PATH"
[[ -d "$HOME/.local/bin" ]] && export PATH="$HOME/.local/bin:$PATH"
[[ -d "$HOME/.cargo/bin" ]] && export PATH="$HOME/.cargo/bin:$PATH"
[[ -d "$HOME/ops/bin" ]] && export PATH="$HOME/ops/bin:$PATH"
