# Dev Workflow

Guidance for safely changing this Stow-based dotfiles repository.

## Use when

- Editing a configuration package (`nvim/`, `tmux/`, `zsh/`, `git/`, etc.)
- Adding a new tool configuration
- Validating changes before committing

## Commands

| Task | Command |
|---|---|
| Validate playbook | `ansible-playbook -i ansible/inventory.ini ansible/site.yml --syntax-check` |
| Validate all YAML | see `skill.yaml` |
| Test Stow selection safely | `bash ansible/containers/test-stow.sh` |

## Workflow

1. Edit the package directory.
2. Test Stow selection with the disposable-target harness.
3. Validate YAML with the script or `--syntax-check`.
4. Commit with a Conventional Commits message (`fix(nvim): ...`).

Do not run Stow against the live home directory as a test; both plain Stow and
the Ansible `stow` tag modify their target.

See [AGENTS.md](../../../AGENTS.md) for the full guide.
