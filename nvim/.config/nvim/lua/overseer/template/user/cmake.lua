local markers = { "CMakeLists.txt" }

local task = {
  name = "CMake Build",
  builder = function()
    local root = vim.fs.root(vim.fn.expand("%:p:h"), markers)
    if not root then
      error("No CMakeLists.txt found")
    end
    return {
      cmd = { "cmake", "--build", "build" },
      cwd = root,
      components = { { "on_output_quickfix", open = true }, "default" },
    }
  end,
}

return {
  name = "user.cmake",
  generator = function(opts)
    if vim.fs.root(opts.dir, markers) then
      return { task }
    end
    return {}
  end,
}
