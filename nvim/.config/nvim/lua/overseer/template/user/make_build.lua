return {
  name = "user.make_build",
  generator = function(opts)
    -- The built-in provider only discovers the capitalized Makefile variant.
    local root = vim.fs.root(opts.dir, { { "Makefile", "makefile", "GNUmakefile" } })
    if not root or vim.uv.fs_stat(root .. "/Makefile") or vim.fn.executable("make") ~= 1 then
      return {}
    end
    return {
      {
        name = "Make Build",
        builder = function()
          return {
            cmd = { "make" },
            cwd = root,
            components = { { "open_output", on_start = "always", direction = "dock" }, "default" },
          }
        end,
      },
    }
  end,
}
