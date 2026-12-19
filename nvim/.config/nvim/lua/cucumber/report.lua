local M = {}

function M.key(path, line)
  return (vim.uv.fs_realpath(path) or vim.fs.abspath(path)) .. ":" .. line
end

local function feature_path(uri, context)
  if type(uri) ~= "string" then
    return nil
  end
  if uri:match("^file:[^/]") then
    uri = uri:sub(6)
  elseif uri:match("^file:") then
    local ok, path = pcall(vim.uri_to_fname, uri)
    return ok and path or nil
  end
  local classpath = uri:match("^classpath:(.*)")
  uri = vim.uri_decode(classpath or uri):gsub("^/+", classpath and "" or "/")
  if vim.startswith(uri, "/") then
    return uri
  end
  for _, dir in ipairs({ context.module, context.root }) do
    for _, prefix in
      ipairs(classpath and { "src/test/resources/", "src/main/resources/", "" } or { "", "src/test/resources/" })
    do
      local path = vim.fs.joinpath(dir, prefix .. uri)
      if vim.uv.fs_stat(path) then
        return path
      end
    end
  end
end

local rank = { passed = 1, skipped = 2, failed = 3 }

local function summary(nodes)
  local status, parts, seen = "passed", {}, false
  local function visit(node)
    for _, hook in ipairs(node.before or {}) do
      visit(hook)
    end
    if node.result then
      seen = true
      local value = node.result.status
      local mapped = (value == "passed" or value == "skipped") and value or "failed"
      if rank[mapped] > rank[status] then
        status = mapped
      end
      parts[#parts + 1] = ("%s: %s"):format(value or "unknown", node.name or "hook")
      if node.result.error_message then
        parts[#parts + 1] = node.result.error_message
      end
    end
    local output = node.output
    if output then
      parts[#parts + 1] = type(output) == "table" and table.concat(output, "\n") or tostring(output)
    end
    for _, step in ipairs(node.steps or {}) do
      visit(step)
    end
    for _, hook in ipairs(node.after or {}) do
      visit(hook)
    end
  end
  for _, node in ipairs(nodes) do
    visit(node)
  end
  return { status = seen and status or "skipped", text = table.concat(parts, "\n") }
end

function M.read(path, context)
  if not path then
    return nil, "No Cucumber JSON report was requested"
  end
  local file = io.open(path, "r")
  if not file then
    return nil, "Cucumber did not produce its JSON report"
  end
  local text = file:read("*a")
  file:close()
  local decoded, features = pcall(vim.json.decode, text)
  if not decoded or type(features) ~= "table" or not vim.islist(features) then
    return nil, "Cucumber produced an invalid JSON report"
  end
  local records, run_error = {}, nil
  for _, feature in ipairs(features) do
    if type(feature) ~= "table" or type(feature.elements) ~= "table" then
      return nil, "Cucumber JSON report has no scenario elements"
    end
    local file = feature_path(feature.uri, context)
    if feature.uri and not file then
      run_error = "Could not resolve Cucumber feature URI: " .. tostring(feature.uri)
    end
    local background
    for _, scenario in ipairs(feature.elements) do
      if scenario.type == "background" then
        background = scenario
      elseif scenario.type == "scenario" then
        local nodes = background and { background, scenario } or { scenario }
        local entry = summary(nodes)
        if file and type(scenario.line) == "number" then
          local key = M.key(file, scenario.line)
          local previous = records[key]
          if previous then
            entry.status = rank[entry.status] > rank[previous.status] and entry.status or previous.status
            entry.text = previous.text .. "\n" .. entry.text
          end
          records[key] = entry
        elseif entry.status == "failed" then
          run_error = entry.text
        end
        background = nil
      end
    end
  end
  return records, run_error
end

return M
