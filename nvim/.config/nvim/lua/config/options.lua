vim.o.swapfile = false

vim.o.wrap = true
vim.o.linebreak = true
vim.o.breakindent = true

vim.g.autoformat = false

-- Use tmux buffers instead of launching wl-paste on Wayland.
if vim.env.TMUX and vim.fn.has("mac") == 0 then
  vim.g.clipboard = "tmux"
end
