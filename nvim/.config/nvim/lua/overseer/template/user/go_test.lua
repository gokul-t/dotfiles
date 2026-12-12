return {
  name = "Go Test",
  builder = function()
    local dir = vim.fn.expand("%:p:h")
    return {
      cmd = { "go", "test", "-v", "./..." },
      cwd = vim.fs.root(dir, { "go.mod" }) or dir,
      components = { { "on_output_quickfix", open = true }, "default" },
    }
  end,
  condition = {
    filetype = { "go" },
  },
}
