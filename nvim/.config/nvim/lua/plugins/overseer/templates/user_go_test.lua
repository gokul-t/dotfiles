return {
  name = "Go Test",
  builder = function()
    local dir = vim.fn.expand("%:p:h")
    return {
      cmd = { "go", "test", "-v", "./..." },
      cwd = dir,
      components = { { "on_output_quickfix", open = true }, "default" },
    }
  end,
  condition = {
    filetype = { "go" },
  },
}