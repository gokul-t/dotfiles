# Editor Configuration

| Package | Purpose |
|---|---|
| `nvim/` | Neovim config (LazyVim with LSP) |
| `vim/` | Vim fallback config |
| `ideavim/` | IntelliJ IDEA vim config |

Neovim's Java and Cucumber workflows share project discovery in
`nvim/.config/nvim/lua/project/context.lua`. Read the package README and reuse
that shared context before changing project-root or JDK discovery; do not
duplicate it in adapters.

## Validate

Validate the configuration or behavior affected by the change; avoid treating
health checks as proof that project-specific integrations work.

```sh
nvim --headless -c 'checkhealth' -c 'qa!'
vim -c 'qa!'
```

## Files

- `nvim/.config/nvim/init.lua` — entry point
- `nvim/.config/nvim/lua/` — custom Lua modules
