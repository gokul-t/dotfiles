# Agent Instructions

This is a GNU Stow-based dotfiles collection. It is not application code.

Top-level directories are Stow packages that mirror `$HOME`. `ansible/site.yml` installs packages and links the configurations.

## Validation

```sh
# Install the collection dependency
ansible-galaxy collection install -r ansible/requirements.yml

# Check playbook syntax
ansible-playbook -i ansible/inventory.ini ansible/site.yml --syntax-check

# Validate all Ansible YAML
python3 - <<'PY'
from pathlib import Path
import yaml
for path in sorted(Path('ansible').rglob('*.yml')):
    with path.open() as stream:
        yaml.safe_load(stream)
    print(f'Valid YAML: {path}')
PY

# Link one package
stow <package-name>

# Re-run the Stow step
ansible-playbook -i ansible/inventory.ini ansible/site.yml --tags stow

# Check package selection against disposable targets
bash ansible/containers/test-stow.sh
```

Validate only the package or Ansible path you changed.

## Layout

- `ansible/site.yml` is the entry point for provisioning.
- `ansible/roles/stow/tasks/main.yml` links the selected packages.
- `ansible/profiles/*.yml` lists packages per profile.
- `ansible/packages/` holds OS-specific package manifests.
- `ansible/roles/user-tools/tasks/main.yml` installs shell and editor tooling.
- OS-specific tasks live under `ansible/roles/packages/tasks/` and are selected by `ansible_facts['os_family']`.

Supported platforms are Fedora, RHEL 9+ and derivatives, Ubuntu 24.04+, Debian 13+, and macOS. The `server` profile supports the Debian and RedHat families.

## Conventions

- Keep each tool's config under its own top-level directory.
- Mirror the target `$HOME` layout, not the repository layout.
- Add new tools to the relevant profile and keep the package directory consistent.
- Prefer native package managers except for the standalone Linux CLIs listed in `Brewfile.linux`, which are managed by Linuxbrew. Use `mise` for versioned runtimes and tools without a suitable Linux formula.
- Keep machine-specific overrides out of the tracked repo where possible.
- Make minimal, scoped edits and validate the relevant Stow or Ansible path.

## Commit messages

Use Conventional Commits: `<type>(<scope>): <summary>`, for example `fix(nvim): honor an explicit dap_main opt-out`.

- Types: `feat`, `fix`, `refactor`, `chore`, `docs`, `test`, `perf`, `build`, `ci`, `revert`.
- Scopes are optional; use the affected package (`ansible`, `nvim`, `tmux`, `zsh`, `sesh`, `git`, ...).
- Write the summary in the imperative mood, lowercase, with no trailing period, under 72 characters.
- Use the body to explain why the change is needed.
- Leave existing history as is; do not rewrite `main` to normalize old messages.

`~/.config/git/hooks/commit-msg` warns about non-conforming subjects in repositories that contain a `.commit-convention` file. It is advisory and never blocks a commit.

## Avoid

- Application source code or build artifacts in config packages.
- New repo-wide test infrastructure.
- Ad hoc install scripts when Ansible tasks and manifests already exist.

## Agent files

- `AGENTS.md` is the canonical instruction file.
- `.agents/skills/` and `.agents/roles/` hold skill and role definitions.
- `.clinerules`, `.github/copilot-instructions.md`, and `.opencode/rules.md` point here.
