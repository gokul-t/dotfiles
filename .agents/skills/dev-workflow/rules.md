# Dev Workflow Rules

This is a dotfiles repository, not application code.

## Commands

```sh
# Validate Ansible syntax
ansible-playbook -i ansible/inventory.ini ansible/site.yml --syntax-check

# Validate all YAML files
python3 - <<'PY'
from pathlib import Path
import yaml
for path in sorted(Path('ansible').rglob('*.yml')):
    yaml.safe_load(open(path))
    print(f'✓ Valid: {path}')
PY

# Test a Stow package
stow <package-name>

# Re-run Stow via Ansible
ansible-playbook -i ansible/inventory.ini ansible/site.yml --tags stow
```

## Conventions

- One tool per top-level directory.
- Files mirror the `$HOME` layout.
- Use the existing Ansible tasks.
- Prefer minimal, scoped edits.
