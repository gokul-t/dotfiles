# Copilot Instructions

See [AGENTS.md](../AGENTS.md) for the canonical instructions.

- This is a GNU Stow-based dotfiles repository, not application code.
- Validate: `ansible-playbook -i ansible/inventory.ini ansible/site.yml --syntax-check`
- Test: `stow <package-name>` or `bash ansible/containers/test-stow.sh`
