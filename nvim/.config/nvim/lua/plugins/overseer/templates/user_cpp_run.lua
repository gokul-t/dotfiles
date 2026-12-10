return {
  name = "C++ Run",
  builder = function()
    local outfile = vim.fn.expand("%:p:r")
    return {
      cmd = { outfile },
      components = { { "on_output_quickfix", open = true }, "default" },
    }
  end,
  condition = {
    filetype = { "cpp", "cc", "cxx" },
  },
}