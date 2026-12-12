local markers = { "Cargo.toml" }

local task = {
  name = "Cargo Build",
  builder = function()
    local root = vim.fs.root(vim.fn.expand("%:p:h"), markers)
    if not root then
      error("No Cargo.toml found")
    end
    local cargo_toml = vim.fn.readfile(root .. "/Cargo.toml")
    local content = table.concat(cargo_toml, "\n")
    local args = content:match("%[workspace%]") and { "build", "--workspace" } or { "build" }
    return {
      cmd = { "cargo" },
      args = args,
      cwd = root,
      components = { { "open_output", on_start = "always", direction = "dock" }, "default" },
    }
  end,
}

return {
  name = "user.cargo_build",
  generator = function(opts)
    if vim.fs.root(opts.dir, markers) then
      return { task }
    end
    return {}
  end,
}
