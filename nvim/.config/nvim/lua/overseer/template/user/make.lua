local markers = { "Makefile", "makefile", "GNUmakefile" }

local task = {
  name = "Make",
  builder = function()
    local root = vim.fs.root(vim.fn.expand("%:p:h"), markers)
    if not root then
      error("No Makefile found")
    end
    return {
      cmd = { "make" },
      cwd = root,
      components = { { "on_output_quickfix", open = true }, "default" },
    }
  end,
}

return {
  name = "user.make",
  generator = function(opts)
    if vim.fs.root(opts.dir, markers) then
      return { task }
    end
    return {}
  end,
}
