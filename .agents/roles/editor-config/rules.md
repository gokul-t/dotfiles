# Editor Configuration

| Package | Purpose |
|---|---|
| `nvim/` | Neovim config (LazyVim with LSP) |
| `vim/` | Vim fallback config |
| `ideavim/` | IntelliJ IDEA vim config |
| `code/` | VS Code settings |

## Validate

```sh
nvim --headless -c 'checkhealth' -c 'qa!'
vim -c 'qa!'
```

## Files

- `nvim/.config/nvim/init.lua` — entry point
- `nvim/.config/nvim/lua/` — custom Lua modules
