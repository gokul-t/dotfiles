return {
  name = "Java Run",
  builder = function()
    local file = vim.fn.expand("%:p")
    return {
      cmd = { "java", file },
      cwd = vim.fn.expand("%:p:h"),
      components = { { "open_output", on_start = "always", direction = "dock" }, "default" },
    }
  end,
  condition = {
    filetype = { "java" },
  },
}
