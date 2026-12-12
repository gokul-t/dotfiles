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
      components = { { "open_output", on_start = "always", direction = "dock" }, "default" },
    }
  end,
}

return {
  name = "user.cmake_build",
  generator = function(opts)
    if vim.fs.root(opts.dir, markers) then
      return { task }
    end
    return {}
  end,
}
