export LANG="en_US.UTF-8"

# Catppuccin Mocha colors for fzf (matches Ghostty, tmux, and nvim).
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

# eza reads theme.yml from this directory. Pin it explicitly because the
# default config location differs on macOS, and this repo is used on both.
export EZA_CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/eza"

# lazygit defaults to ~/Library/Application Support on macOS. Point it at the
# stowed config so the same theme/config applies on Linux and macOS.
export LG_CONFIG_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/lazygit/config.yml"

[[ -d "$HOME/bin" ]] && export PATH="$HOME/bin:$PATH"
[[ -d "$HOME/.local/bin" ]] && export PATH="$HOME/.local/bin:$PATH"
[[ -d "$HOME/.cargo/bin" ]] && export PATH="$HOME/.cargo/bin:$PATH"
[[ -d "$HOME/ops/bin" ]] && export PATH="$HOME/ops/bin:$PATH"
