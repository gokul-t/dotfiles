# Agent Instructions

This is a GNU Stow-based dotfiles collection, not an application repository.
Configuration packages mirror the user's home directory: a file at
`zsh/.zshrc` is linked to `~/.zshrc`. `ansible/site.yml` provisions packages
and links selected configurations.

## Repository model

- Tool configurations live in their own top-level Stow package where practical.
- `ansible/` contains provisioning, manifests, and tests; `resources/` contains
  manual exports. Neither is a normal configuration package.
- The default workstation profile is in `ansible/profiles/default.yml`.
  Personal and work profiles inherit its shared setup and add their optional
  private overlay. The server profile is intentionally minimal and links only
  `vim`; it does not run workstation user-tool setup or change the login shell.
- Shared package manifests are in `ansible/packages/`; platform-specific
  provisioning tasks are under `ansible/roles/packages/tasks/`.
- The `personal/` path is the optional private Git submodule declared in
  `.gitmodules`. Keep personal/work-specific configuration out of shared
  packages; do not inspect or edit private overlay contents unless the task
  explicitly requires it.
- Selecting `personal` or `work` does not by itself enable the overlay in a
  manual playbook run. Initialize the appropriate private content and set
  `dotfiles_private_enabled=true` when the overlay is intended.
- The Stow role discovers top-level directories as packages, validates the
  selected names, applies exclusions, and can preserve existing-file conflicts.
  Add a package to only the profiles that should link it; personal/work inherit
  the default profile, while server intentionally does not.

## Validation

```sh
# Install the collection dependency if it is not already available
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

# Exercise package selection against disposable targets; does not touch $HOME
bash ansible/containers/test-stow.sh
```

Run checks relevant to the changed package or Ansible path. The default Stow
target is the current user's home directory: do not run `stow <package>` or
`ansible-playbook ... --tags stow` as a test unless the target is explicitly set
to a disposable directory. The container recipes and verifier scripts under
`ansible/containers/` cover workstation and server provisioning and
idempotence.

## Layout

- `ansible/site.yml` is the entry point for provisioning.
- `ansible/roles/stow/tasks/main.yml` links the selected packages.
- `ansible/profiles/*.yml` lists packages per profile.
- `ansible/packages/` holds shared package manifests; private overlays may
  provide optional manifests under their own `ansible/packages/`.
- `ansible/roles/user-tools/tasks/main.yml` installs shell and editor tooling.
- OS-specific tasks live under `ansible/roles/packages/tasks/` and are selected
  by platform facts. Use the existing OS-specific task files and manifests
  rather than adding ad hoc install scripts.
- Neovim's Java and Cucumber workflows share project discovery in
  `nvim/.config/nvim/lua/project/context.lua`. Read the Neovim package README
  and reuse this shared context before changing project-root or JDK discovery;
  avoid duplicating that logic in adapters.

Supported workstation platforms are Fedora, Ubuntu 24.04+, Debian 13+, and
macOS. The `server` profile also supports RHEL 9+ and derivatives. Personal
and work profiles use the workstation platform set.

## Conventions

- Keep each tool's config under its own top-level directory.
- Mirror the target `$HOME` layout, not the repository layout.
- Add new tools to the relevant profile and keep the package directory
  consistent. The server profile is deliberately smaller than the workstation
  profiles.
- Prefer native package managers. The standalone Linux CLIs in
  `ansible/packages/Brewfile.linux` are managed by Linuxbrew; `mise` installs
  configured versioned runtimes and tools.
- Keep provisioning idempotent and preserve existing user data. GNOME
  preferences are applied only in a GNOME session; favorites remain unchanged
  unless configured explicitly.
- Keep machine-specific overrides out of the tracked repo where possible.
- Make minimal, scoped edits and validate the relevant Stow or Ansible path.
- Only generic configurations belong in this public repository. Keep
  work-specific or personal private configurations in the private overlay, not
  in shared packages.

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
