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
    with path.open() as stream:
        yaml.safe_load(stream)
    print(f'Valid YAML: {path}')
PY

# Test Stow package selection using disposable targets
bash ansible/containers/test-stow.sh
```

## Conventions

- One tool per top-level directory.
- Files mirror the `$HOME` layout.
- Use the existing Ansible tasks.
- Keep personal/work-specific configuration in the private overlay, not shared packages.
- Prefer minimal, scoped edits.
- Do not use plain Stow or the Ansible `stow` tag against the live home directory for testing.
- Neovim Java and Cucumber project discovery is shared through `nvim/.config/nvim/lua/project/context.lua`; do not duplicate it in adapters.
