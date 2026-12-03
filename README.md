# Dotfiles

My .dotfiles repository - configuration files for a highly customized development environment.

## 🚀 Quick Start

Depending on your preference and system, choose one of the following paths:

- **[Automated Setup](INSTALL_AUTOMATED.md)**: Recommended. A one-command bootstrap using Ansible to handle package installation and configuration. Supported platforms: Fedora, RedHat Enterprise Linux 9+ (and RHEL-family derivatives such as Rocky Linux and AlmaLinux), Ubuntu 24.04+ and Debian 13+ (and derivatives, incl. WSL), and macOS. (The default profile is the shared public workstation setup; optional personal/work overlays and a minimal server profile are also supported.)
- **[Manual Setup](INSTALL_MANUAL.md)**: For power users who prefer granular control or are on unsupported platforms.

---

## 🗂️ Repository Layout

- Top-level tool directories (`zsh`, `tmux`, `nvim`, ...) are Stow packages laid out like `$HOME`; defaults are listed per profile in `ansible/profiles/`.
- `ansible/` holds provisioning, OS package manifests (`ansible/packages/`), and container tests. Package drift reporting is provided by [user-installed-packages](https://github.com/gokul-t/user-installed-packages) (see [INSTALL_AUTOMATED.md](INSTALL_AUTOMATED.md)).
- `vimium/` and `windows/` are exports imported manually, not linked.

---

## 🛠️ Key Configured Tools

This environment is centered around a cohesive, keyboard-centric workflow:

### 💻 Editor & Terminal
- **Neovim**: Powered by **LazyVim** with full LSP support for Python, Java, Terraform, YAML, and TOML.
- **Tmux**: Terminal multiplexer with session persistence and a shared navigation experience with Neovim.
- **Ghostty**: A high-performance terminal emulator with custom keybindings for seamless navigation.

### 🐚 Shell & Workflow
- **Zsh**: Enhanced with Oh My Zsh, auto-suggestions, and syntax highlighting.
- **Sesh**: A powerful session manager for Tmux to organize projects and workspaces.
- **Mise**: Tool version manager for Java, Node.js, Python, and Rust.
- **Stow**: Used to manage the symlink farm from this repository to the home directory.

### 📦 CLI Utilities
- **fzf** & **rg (ripgrep)**: For lightning-fast searching and filtering.
- **zoxide**: A smarter `cd` command.
- **yazi** & **lazygit**: TUI interfaces for file and git management.
- **Starship**: A cross-shell customizable prompt.

---

## ⌨️ Usage & Key Bindings

### Tmux Navigation
- `prefix + I` : Install tmux plugins
- `prefix + r` : Reload tmux configuration
- `prefix + h/v` : Split window horizontally/vertically
- `Ctrl + h/j/k/l` : Seamless navigation between tmux panes and Neovim splits

### CLI/TUI Scrolling
- `Ctrl + Alt + U` / `Ctrl + Alt + D` (`Ctrl + Option` on macOS) : Scroll up/down in Copilot CLI, OpenCode, and Claude Code (fullscreen renderer)
- `prefix + [` : Enter tmux copy mode to browse pane history; use the same scroll keys, then `q` to exit

Ghostty translates the scroll chords to page-up/page-down events. OpenCode keeps its half-page scroll behavior; Claude Code's conversation scrolling requires fullscreen rendering.

### Sesh Session Management
- `prefix + T` : Open the session picker (the heart of the workflow)
- `prefix + P` : Pick a ghq project and connect to it as a session
- `prefix + W` : Pick a window in the current session
- `prefix + L` : Switch to the last session

### Zsh Features
- **Auto-venv**: Automatic Python virtual environment activation.
- **Vi-Mode**: Use `V` to edit the current command line in Neovim.

---

## ❓ Troubleshooting & Support

For common issues regarding fonts, LSP setup, or plugin loading, please refer to the **[Manual Installation Guide](INSTALL_MANUAL.md)** under the Troubleshooting section.
