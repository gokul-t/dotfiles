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
| Test a package | `stow <package-name>` |
| Re-run Stow | `ansible-playbook -i ansible/inventory.ini ansible/site.yml --tags stow` |

## Workflow

1. Edit the package directory.
2. Test the layout with `stow <package>`.
3. Validate YAML with the script or `--syntax-check`.
4. Commit with a Conventional Commits message (`fix(nvim): ...`).

See [AGENTS.md](../../../AGENTS.md) for the full guide.
