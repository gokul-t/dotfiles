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
    with path.open() as stream:
        yaml.safe_load(stream)
    print(f'Valid YAML: {path}')
PY

# Safe Stow selection test (uses disposable targets)
bash ansible/containers/test-stow.sh
```

Validate after editing `ansible/` files or package directories. Do not run
plain Stow or the Ansible `stow` tag against the live home directory as a test.
