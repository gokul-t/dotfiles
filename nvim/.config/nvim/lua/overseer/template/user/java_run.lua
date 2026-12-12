return {
  name = "Java Run",
  builder = function()
    local file = vim.fn.expand("%:p")
    return {
      cmd = { "java", file },
      cwd = vim.fn.expand("%:p:h"),
      components = { { "on_output_quickfix", open = true }, "default" },
    }
  end,
  condition = {
    filetype = { "java" },
  },
}
