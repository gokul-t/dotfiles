# Provisioning

| File | Purpose |
|---|---|
| `ansible/site.yml` | Entry point |
| `ansible/roles/stow/tasks/main.yml` | Links packages |
| `ansible/roles/user-tools/tasks/main.yml` | Installs shell and editor tooling |
| `ansible/profiles/*.yml` | Package lists per profile |
| `ansible/packages/` | OS-specific manifests |
| `ansible/containers/` | Test scripts |

## Validate

```sh
ansible-playbook -i ansible/inventory.ini ansible/site.yml --syntax-check
stow ansible
```

## Profiles

| Profile | Purpose |
|---|---|
| Default | Workstation setup |
| Personal | Personal overlay |
| Work | Work overlay |
| Server | Minimal server setup |
