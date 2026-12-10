return {
  name = "Cargo",
  builder = function()
    local cargo_toml = vim.fn.readfile("Cargo.toml")
    local is_workspace = false
    if #cargo_toml > 0 then
      local content = table.concat(cargo_toml, "\n")
      is_workspace = content:match("%[workspace%]") ~= nil
    end
    local args = is_workspace and { "build", "--workspace" } or { "build" }
    return {
      cmd = { "cargo" },
      args = args,
      components = { { "on_output_quickfix", open = true }, "default" },
    }
  end,
  condition = {
    callback = function()
      return vim.fn.filereadable("Cargo.toml") == 1
    end,
  },
}