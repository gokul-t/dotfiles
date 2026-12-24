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

For optional Toshy installation, follow its
[requirements and installation guide](https://github.com/RedBearAK/Toshy#requirements).

## Testing

Preview links as your regular user in an existing disposable directory:

```sh
target=$(mktemp -d)
ansible-playbook -i ansible/inventory.ini ansible/site.yml --tags stow \
  -e "dotfiles_stow_target=$target" --check --diff
```

Stow's `--simulate` output is the preview, not a file diff. If Stow or the
target is missing, the preview is incomplete. A real run creates a missing
target without changing permissions on an existing one. Without `--tags stow`,
other tasks still use your actual home; test full provisioning in containers.
Existing files are preserved. Conflicting packages are skipped independently;
`-e dotfiles_stow_strict=true` reports failure after processing other packages.

New links use `--no-folding`. If a plan would split an existing directory
symlink, provisioning stops before applying it. To migrate deliberately,
back up the linked tree including untracked runtime files, verify the symlink's
destination and review `stow --simulate --verbose=1 --no-folding` with the
same explicit `--dir`, `--target` and packages. Only after review, move the
directory **symlink itself** aside (no trailing slash), rerun provisioning for
all packages sharing that directory and verify the resulting leaf links.
Never delete the linked directory or use `--adopt` to resolve conflicts.

```sh
bash ansible/containers/test-stow.sh

docker build -f ansible/containers/fedora.Dockerfile -t dotfiles-test:fedora .
docker run --rm dotfiles-test:fedora
```

The selection suite uses fixture overlays by default. Set `DOTFILES_TEST_PRIVATE=true`
only to include a locally initialized personal overlay.

See [INSTALL_MANUAL.md](INSTALL_MANUAL.md) for the individual setup steps.
