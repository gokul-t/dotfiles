# Validate Changes

Commands to validate changes before committing.

## Validate YAML

```sh
python3 - <<'PY'
from pathlib import Path
import yaml
for path in sorted(Path('ansible').rglob('*.yml')):
    yaml.safe_load(open(path))
    print(f'✓ Valid: {path}')
PY
```

## Test linking

```sh
stow <package-name>
```

## Full check

```sh
ansible-playbook -i ansible/inventory.ini ansible/site.yml --tags stow --check
```

## Checklist

- [ ] YAML files are valid
- [ ] Stow package structure is correct
- [ ] No application source code in packages
- [ ] Change is scoped to one package
