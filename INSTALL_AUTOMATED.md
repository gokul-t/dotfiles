# Automated Installation

Run this as a regular user:

```sh
curl -fsSL https://raw.githubusercontent.com/gokul-t/dotfiles/main/ansible/bootstrap.sh | bash
```

The script installs Ansible and Git, clones the repository to `~/.dotfiles`, and runs the playbook. The default profile installs the shared workstation setup only.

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

Switching profiles does not undo previous links. Remove an overlay with:

```sh
stow --dir ~/.dotfiles --target ~ --delete personal
```

## Run the playbook manually

```sh
ansible-galaxy collection install -r ansible/requirements.yml
ansible-playbook -i ansible/inventory.ini ansible/site.yml --ask-become-pass
```

On macOS, omit `--ask-become-pass`. Add `-e dotfiles_profile=server` for the server profile.
To use the personal overlay manually, initialize the submodule and pass all
three variables; setting the profile alone does not enable the overlay:

```sh
git submodule update --init personal
ansible-playbook -i ansible/inventory.ini ansible/site.yml --ask-become-pass \
  -e dotfiles_profile=personal -e dotfiles_private_enabled=true \
  -e dotfiles_private_profile=personal
```

The playbook does not restore credentials, application databases, device
identities, or machine-specific network and monitor settings. Consult the
personal overlay's backup documentation for its separate recovery procedure.

## Testing

```sh
bash ansible/containers/test-stow.sh

docker build -f ansible/containers/fedora.Dockerfile -t dotfiles-test:fedora .
docker run --rm dotfiles-test:fedora
```

See [INSTALL_MANUAL.md](INSTALL_MANUAL.md) for the individual setup steps.
