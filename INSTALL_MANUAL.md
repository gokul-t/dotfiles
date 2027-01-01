# Manual Installation

Use this guide to set up the environment step by step.

## Prerequisites

Install Stow and Git with your package manager:

```sh
# Fedora / RHEL
sudo dnf install stow git

# Ubuntu / Debian
sudo apt install stow git

# macOS
brew install stow git
```

## 1. Clone

```sh
git clone https://github.com/gokul-t/dotfiles.git ~/.dotfiles
cd ~/.dotfiles
```

## 2. Link configurations

```sh
stow zsh tmux nvim git
```

The default package list is `dotfiles_profile_stow_packages` in `ansible/profiles/default.yml`. Personal settings are optional:

```sh
git submodule update --init personal
stow personal
```

`ansible/` and `resources/` are not Stow packages.

## 3. Install packages

**Fedora:**

```sh
sudo rpm --import https://download1.rpmfusion.org/free/fedora/RPM-GPG-KEY-rpmfusion-free-fedora-2020
sudo rpm --import https://download1.rpmfusion.org/nonfree/fedora/RPM-GPG-KEY-rpmfusion-nonfree-fedora-2020
curl -LO https://download1.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm
curl -LO https://download1.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$(rpm -E %fedora).noarch.rpm
sudo rpm -Uvh rpmfusion-*-release-$(rpm -E %fedora).noarch.rpm
sudo dnf install $(grep -v '^#' ~/.dotfiles/ansible/packages/dnf-packages.txt | xargs)
brew bundle --file ~/.dotfiles/ansible/packages/Brewfile.linux
```

**Ubuntu / Debian:**

```sh
sudo apt install $(grep -v '^#' ~/.dotfiles/ansible/packages/apt-packages.txt | xargs)
brew bundle --file ~/.dotfiles/ansible/packages/Brewfile.linux
```

Install Linuxbrew separately before running its Brewfile. Linuxbrew owns `ghq`, `lazygit`, `sesh`, `uv`, and `worktrunk` on supported Linux systems; those packages are excluded from the native package manifests. Without Linuxbrew, install them separately.

**macOS:**

```sh
brew bundle --file ~/.dotfiles/ansible/packages/Brewfile
```

## 4. Tool setup

```sh
# tmux plugins
git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm

# Neovim: open nvim and let LazyVim install plugins
nvim

# IdeaVim
git clone https://github.com/cufarvid/lazy-idea.git ~/.lazy-idea

# Oh My Zsh
sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"

# mise
curl https://mise.run | sh
mise trust ~/.config/mise/config.toml
mise install
```

## 5. Final touches

```sh
# Fonts
curl -s https://raw.githubusercontent.com/ryanoasis/nerd-fonts/master/install.sh -o install.sh
chmod u+x install.sh
./install.sh Meslo

# Git identity
cp ~/.dotfiles/git/.identity.conf.example ~/.dotfiles/git/.identity.conf
```

Edit `.identity.conf` with your name and email.

## 6. GNOME extensions (optional)

Install and enable desired extensions using GNOME Extension Manager or
[extensions.gnome.org](https://extensions.gnome.org/). Provisioning no longer
installs, upgrades, enables, or disables them. Previously managed extensions
included Auto Move Windows, Blur My Shell, Focused Window D-Bus, Space Bar,
Tactile, xremap, Merge Workspaces, Apps Menu, and Places Menu.

To back up its settings, add its name to `dotfiles_gnome_extension_prefs` and dump them:

```sh
dconf dump /org/gnome/shell/extensions/<name>/ \
  > ansible/roles/user-tools/files/gnome-extensions/<name>.dconf
```

Tiling Shell is handled separately when a private overlay contains
`ansible/gnome-extensions/tilingshell.dconf`. Its portable settings and layouts
are restored only when the installed extension version matches the snapshot;
monitor selections and temporary GNOME override state are left untouched.
See the private overlay's backup documentation for capture and recovery.

Log out and back in once on Wayland after installing an extension.

GNOME favorites are not changed by default. To restore a machine-specific dock,
capture `dconf read /org/gnome/shell/favorite-apps` and add it as the value for
that key in the private overlay's `ansible/gnome-settings.yml`. The
`dotfiles_gnome_favorite_applications` variable can also be set explicitly.
Dock order determines which application each configured Super+Ctrl shortcut
opens; update the shortcuts if the order differs.

## Troubleshooting

- **Fonts**: install MesloLGS Nerd Font and select it in Ghostty.
- **Tmux plugins**: ensure TPM is at `~/.tmux/plugins/tpm`, then run `tmux source-file ~/.tmux.conf` and press `prefix + I`. After installation, reload with `prefix + r` to apply the Catppuccin theme.
- **Neovim**: run `:checkhealth` and check language servers with `:Mason`.
- **Zsh plugins**: confirm they exist in `~/.oh-my-zsh/custom/plugins/`, then restart the shell.
