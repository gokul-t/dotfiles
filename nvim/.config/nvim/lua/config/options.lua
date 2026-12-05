vim.o.swapfile = false

vim.o.wrap = true
vim.o.linebreak = true
vim.o.breakindent = true

vim.g.lazyvim_python_lsp = "pyright"
vim.g.lazyvim_python_ruff = "ruff"
vim.g.autoformat = false

vim.opt.termguicolors = true

-- Use tmux buffers instead of launching wl-paste on Wayland.
if vim.env.TMUX and vim.fn.has("mac") == 0 then
  vim.g.clipboard = "tmux"
end
