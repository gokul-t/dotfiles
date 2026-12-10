return {
  name = "C++ Build",
  builder = function()
    local file = vim.fn.expand("%:p")
    local outfile = vim.fn.expand("%:p:r")
    return {
      cmd = { "g++" },
      args = { "-std=c++17", "-Wall", "-Wextra", "-O2", file, "-o", outfile },
      components = { { "on_output_quickfix", open = true }, "default" },
    }
  end,
  condition = {
    filetype = { "cpp", "cc", "cxx" },
  },
}