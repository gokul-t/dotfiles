# Automated Installation

Run this as a regular user:

```sh
curl -fsSL https://raw.githubusercontent.com/gokul-t/dotfiles/main/ansible/bootstrap.sh | bash
```

The script installs Ansible and Git, clones the repository to `~/.dotfiles`, and runs the playbook. The default profile installs the shared workstation setup only. Configure a UTF-8 locale before running it; setup no longer changes the system locale.

## Supported systems

| Platform | Profiles |
|---|---|
| Fedora | all |
| RHEL 9+ and derivatives (Rocky, Alma, CentOS Stream) | server |
| Ubuntu 24.04+ and derivatives, including WSL | all |
| Debian 13+ and derivatives, including WSL | all |
| macOS | all |

Older releases fail with a clear error. Snap is off by default outside Ubuntu; enable it with `-e dotfiles_install_snap_apps=true`.

## Server profile

For minimal servers on Ubuntu 24.04+, Debian 13+, or RHEL 9+ and derivatives:

```sh
curl -fsSL https://raw.githubusercontent.com/gokul-t/dotfiles/main/ansible/bootstrap.sh | bash -s -- --profile server
```

The server profile installs core CLI tools, links only the `vim` config, and leaves the login shell and existing files untouched.

## Customization

Packages are listed per profile in `ansible/profiles/*.yml`. Override them per run:

```sh
ansible-playbook -i ansible/inventory.ini ansible/site.yml --tags stow \
  -e '{"dotfiles_stow_packages":["zsh","tmux"],"dotfiles_stow_skip_packages":["tmux"]}'
```

Personal and work overlays are private and optional:

```sh
./ansible/bootstrap.sh --profile personal
./ansible/bootstrap.sh --profile work
```

The personal profile initializes the `personal` submodule using the SSH URL in
`.gitmodules`; configure GitHub SSH authentication and access to the private
repository first. It combines the shared package manifests and Stow packages
with the personal overlay. On Fedora and Debian-family workstations, install
Linuxbrew first and make `brew` available on `PATH`, or explicitly disable
Linuxbrew package installation when running Ansible manually.

Private package manifests are optional. If no private submodule is configured,
bootstrap offers to add one and continues without it if declined. Switching
profiles does not undo previous links. Remove an overlay with:

```sh
stow --dir ~/.dotfiles --target ~ --delete personal
```

## Run the playbook manually

```sh
ansible-galaxy collection install -r ansible/requirements.yml
ansible-playbook -i ansible/inventory.ini ansible/site.yml --ask-become-pass
```

On macOS, omit `--ask-become-pass`. Add `-e dotfiles_profile=server` for the server profile.
To use the personal overlay manually, initialize the submodule and enable it.
Setting the profile alone does not enable the overlay:

```sh
git submodule update --init personal
ansible-playbook -i ansible/inventory.ini ansible/site.yml --ask-become-pass \
  -e dotfiles_profile=personal -e dotfiles_private_enabled=true
```

The playbook does not restore credentials, application databases, device
identities, or machine-specific network and monitor settings. Consult the
personal overlay's backup documentation for its separate recovery procedure.
GNOME extensions must be installed and enabled manually; managed extension
preferences are still restored in a GNOME session. Favorites are left unchanged
unless explicitly configured. See [INSTALL_MANUAL.md](INSTALL_MANUAL.md).

## Linux tool migration

Linuxbrew now installs `sesh` as well as `ghq`, `lazygit`, `uv`, and
`worktrunk`. If Linuxbrew is disabled, install `sesh` separately. On an
existing system, older copies may take precedence on `PATH`; inspect
`type -a sesh` and remove an obsolete copy only after reviewing it.

Normal provisioning no longer removes old installations. After installing and
verifying the Linuxbrew tools, you can explicitly remove native `lazygit` and
`uv`, user-local `uv`/`uvx`, and the four older mise-managed tools with:

```sh
ansible-playbook -i ansible/inventory.ini ansible/migrate-linuxbrew.yml --ask-become-pass
```

For optional Toshy installation, follow its
[requirements and installation guide](https://github.com/RedBearAK/Toshy#requirements).

## Testing

```sh
bash ansible/containers/test-stow.sh

docker build -f ansible/containers/fedora.Dockerfile -t dotfiles-test:fedora .
docker run --rm dotfiles-test:fedora
```

See [INSTALL_MANUAL.md](INSTALL_MANUAL.md) for the individual setup steps.
