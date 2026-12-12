return {
  name = "Go Test",
  builder = function()
    local dir = vim.fn.expand("%:p:h")
    return {
      cmd = { "go", "test", "-v", "./..." },
      cwd = vim.fs.root(dir, { "go.mod" }) or dir,
      components = { { "open_output", on_start = "always", direction = "dock" }, "default" },
    }
  end,
  condition = {
    filetype = { "go" },
  },
}
