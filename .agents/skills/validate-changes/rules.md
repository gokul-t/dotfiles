# Validate Changes Rules

Run these before any commit:

```sh
# Ansible playbook syntax
ansible-playbook -i ansible/inventory.ini ansible/site.yml --syntax-check

# All YAML files
python3 - <<'PY'
from pathlib import Path
import yaml
for path in sorted(Path('ansible').rglob('*.yml')):
    yaml.safe_load(open(path))
    print(f'✓ Valid: {path}')
PY

# Stow package test
stow <package-name>
```

Validate after editing `ansible/` files, after changing package directories, and before any commit or PR.
