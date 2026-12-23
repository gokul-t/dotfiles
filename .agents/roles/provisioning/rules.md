# Provisioning

| File | Purpose |
|---|---|
| `ansible/site.yml` | Entry point |
| `ansible/roles/stow/tasks/main.yml` | Links packages |
| `ansible/roles/user-tools/tasks/main.yml` | Installs shell and editor tooling |
| `ansible/profiles/*.yml` | Package lists per profile |
| `ansible/packages/` | Shared package manifests |
| `ansible/containers/` | Test scripts |

## Validate

```sh
ansible-playbook -i ansible/inventory.ini ansible/site.yml --syntax-check
bash ansible/containers/test-stow.sh
```

The Stow test uses disposable targets. Do not test by running Stow against the
live home directory.

## Profiles

| Profile | Purpose |
|---|---|
| `default` | Shared workstation setup |
| `personal` | Workstation setup plus the optional private personal overlay |
| `work` | Workstation setup plus an optional private work overlay |
| `server` | Minimal setup; links only the Vim configuration |

Personal/work inherit the default workstation package selection. Private
manifests, when available, are optional additions to shared manifests.
