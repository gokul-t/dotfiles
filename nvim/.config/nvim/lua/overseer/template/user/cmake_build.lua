return {
  name = "user.cmake_build",
  generator = function(opts)
    local root = vim.fs.root(opts.dir, "CMakeLists.txt")
    if not root then
      return {}
    end
    return {
      {
        name = "CMake Build",
        builder = function()
          return {
            cmd = { "cmake", "--build", "build" },
            cwd = root,
            components = { { "open_output", on_start = "always", direction = "dock" }, "default" },
          }
        end,
      },
    }
  end,
}
