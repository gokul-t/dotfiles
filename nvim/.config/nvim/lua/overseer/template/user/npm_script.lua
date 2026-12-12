local markers = { "package.json" }

local function scripts(root)
  local package_json = vim.fn.readfile(root .. "/package.json")
  local ok, parsed = pcall(vim.json.decode, table.concat(package_json, "\n"))
  if not ok or type(parsed) ~= "table" or type(parsed.scripts) ~= "table" then
    return {}
  end
  local names = {}
  for name in pairs(parsed.scripts) do
    table.insert(names, name)
  end
  table.sort(names)
  return names
end

local task = {
  name = "npm Script",
  params = function()
    local root = vim.fs.root(vim.fn.expand("%:p:h"), markers)
    local choices = root and scripts(root) or {}
    if #choices == 0 then
      return {}
    end
    return {
      script = {
        type = "enum",
        desc = "npm script",
        choices = choices,
      },
    }
  end,
  builder = function(params)
    local root = vim.fs.root(vim.fn.expand("%:p:h"), markers)
    if not root then
      error("No package.json found")
    end
    if not params.script then
      error("No npm scripts found in package.json")
    end
    return {
      cmd = { "npm", "run", params.script },
      cwd = root,
      components = { { "open_output", on_start = "always", direction = "dock" }, "default" },
    }
  end,
}

return {
  name = "user.npm_script",
  generator = function(opts)
    local root = vim.fs.root(opts.dir, markers)
    if root and #scripts(root) > 0 then
      return { task }
    end
    return {}
  end,
}
