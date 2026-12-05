-- Java projects conventionally use four-space indents. Respect an existing
-- EditorConfig applier first; only fall back to Java defaults when the project
-- does not describe its own indentation.
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("UserJava", { clear = true }),
  pattern = "java",
  callback = function()
    local ec = type(vim.b.editorconfig) == "table" and vim.b.editorconfig or {}
    if not (ec.indent_size or ec.indent_style or ec.tab_width) then
      vim.opt_local.expandtab = true
      vim.opt_local.shiftwidth = 4
      vim.opt_local.tabstop = 4
      vim.opt_local.softtabstop = 4
    end
  end,
})
