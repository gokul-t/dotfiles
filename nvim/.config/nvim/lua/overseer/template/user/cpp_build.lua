return {
  name = "C++ Build",
  builder = function()
    local file = vim.fn.expand("%:p")
    local outfile = vim.fn.expand("%:p:r")
    return {
      cmd = { "g++" },
      args = { "-std=c++17", "-Wall", "-Wextra", "-O2", file, "-o", outfile },
      cwd = vim.fn.expand("%:p:h"),
      components = { { "open_output", on_start = "always", direction = "dock" }, "default" },
    }
  end,
  condition = {
    filetype = { "cpp", "cc", "cxx" },
  },
}
