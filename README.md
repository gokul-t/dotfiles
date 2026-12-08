# Dotfiles

Configuration files for my development environment, managed with GNU Stow and Ansible.

## Install

- [Automated setup](INSTALL_AUTOMATED.md) (recommended): one command for Fedora, RHEL 9+, Ubuntu 24.04+, Debian 13+, and macOS.
- [Manual setup](INSTALL_MANUAL.md): step-by-step for unsupported systems.

## Layout

- Each top-level directory (`zsh`, `nvim`, `tmux`, ...) is a Stow package that mirrors `$HOME`.
- `ansible/` provisions packages and links the configs.
- `vimium/` and `windows/` are manual exports in `resources/`, not linked.

## Tools

Neovim (LazyVim), tmux, Ghostty, Zsh, Starship, Sesh, mise, fzf, ripgrep, zoxide, yazi, and lazygit.

## Keys

- `prefix + I`: install tmux plugins
- `prefix + r`: reload tmux
- `prefix + T`: session picker
- `Ctrl + h/j/k/l`: move between tmux panes and Neovim splits
- `Ctrl + Alt + U/D`: scroll in TUIs; `U` also scrolls tmux history from a shell, and `D` pages back down

## Troubleshooting

See [INSTALL_MANUAL.md](INSTALL_MANUAL.md#troubleshooting).
