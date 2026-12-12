return {
  name = "Python Test",
  builder = function()
    local file = vim.fn.expand("%:p")
    return {
      cmd = { "python", "-m", "pytest", file, "-v" },
      cwd = vim.fn.expand("%:p:h"),
      components = { { "on_output_quickfix", open = true }, "default" },
    }
  end,
  condition = {
    filetype = { "python" },
  },
}
