return {
  name = "Python Test",
  builder = function()
    local file = vim.fn.expand("%:p")
    return {
      cmd = { "python", "-m", "pytest", file, "-v" },
      cwd = vim.fn.expand("%:p:h"),
      components = { { "open_output", on_start = "always", direction = "dock" }, "default" },
    }
  end,
  condition = {
    filetype = { "python" },
  },
}
