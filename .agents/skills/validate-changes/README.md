# Validate Changes

Commands to validate changes before committing.

## Validate YAML

```sh
python3 - <<'PY'
from pathlib import Path
import yaml
for path in sorted(Path('ansible').rglob('*.yml')):
    with path.open() as stream:
        yaml.safe_load(stream)
    print(f'Valid YAML: {path}')
PY
```

## Test Stow selection

```sh
bash ansible/containers/test-stow.sh
```

The harness exercises package selection against disposable targets and does not
modify the live home directory.

## Checklist

- [ ] YAML files are valid
- [ ] Stow package structure is correct
- [ ] No application source code in packages
- [ ] Change is scoped to one package
