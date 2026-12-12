return {
  name = "C++ Run",
  builder = function()
    local dir = vim.fn.expand("%:p:h")
    return {
      cmd = { vim.fn.expand("%:p:r") },
      cwd = dir,
      components = { { "open_output", on_start = "always", direction = "dock" }, "default" },
    }
  end,
  condition = {
    filetype = { "cpp", "cc", "cxx" },
  },
}
