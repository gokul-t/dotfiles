local markers = { "Makefile", "makefile", "GNUmakefile" }

local task = {
  name = "Make Build",
  builder = function()
    local root = vim.fs.root(vim.fn.expand("%:p:h"), markers)
    if not root then
      error("No Makefile found")
    end
    return {
      cmd = { "make" },
      cwd = root,
      components = { { "open_output", on_start = "always", direction = "dock" }, "default" },
    }
  end,
}

return {
  name = "user.make_build",
  generator = function(opts)
    if vim.fs.root(opts.dir, markers) then
      return { task }
    end
    return {}
  end,
}
