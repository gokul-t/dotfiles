# OpenCode Rules

See [AGENTS.md](../AGENTS.md) for the canonical instructions.

- This is a GNU Stow-based dotfiles repository, not application code.
- Validate: `ansible-playbook -i ansible/inventory.ini ansible/site.yml --syntax-check`
- Test Stow selection safely: `bash ansible/containers/test-stow.sh`

Skills live in [../.agents/skills/](../.agents/skills/); roles live in [../.agents/roles/](../.agents/roles/).
