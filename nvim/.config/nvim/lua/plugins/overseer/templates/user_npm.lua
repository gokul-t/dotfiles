return {
  name = "npm Script",
  params = function()
    local package_json = vim.fn.readfile("package.json")
    local scripts = {}
    if #package_json > 0 then
      local ok, parsed = pcall(vim.json.decode, table.concat(package_json, "\n"))
      if ok and type(parsed) == "table" and type(parsed.scripts) == "table" then
        for name in pairs(parsed.scripts) do
          table.insert(scripts, name)
        end
      end
    end
    table.sort(scripts)
    if #scripts == 0 then
      return {}
    end
    return {
      script = {
        type = "enum",
        desc = "npm script",
        choices = scripts,
      },
    }
  end,
  builder = function(params)
    if not params.script then
      error("No npm scripts found in package.json")
    end
    return {
      cmd = { "npm", "run", params.script },
      components = { { "on_output_quickfix", open = true }, "default" },
    }
  end,
  condition = {
    callback = function()
      return vim.fn.filereadable("package.json") == 1
    end,
  },
}