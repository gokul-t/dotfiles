return {
  name = "C++ Run",
  builder = function()
    local dir = vim.fn.expand("%:p:h")
    return {
      cmd = { vim.fn.expand("%:p:r") },
      cwd = dir,
      components = { { "on_output_quickfix", open = true }, "default" },
    }
  end,
  condition = {
    filetype = { "cpp", "cc", "cxx" },
  },
}
