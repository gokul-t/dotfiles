local M = {}

local function has(dir, name)
  return vim.uv.fs_stat(vim.fs.joinpath(dir, name)) ~= nil
end

local function gradle(dir)
  return has(dir, "build.gradle") or has(dir, "build.gradle.kts")
end

local function settings(dir)
  return has(dir, "settings.gradle") or has(dir, "settings.gradle.kts")
end

function M.directories(path)
  if not path or path == "" then
    return {}
  end
  path = vim.fs.abspath(path)
  local stat = vim.uv.fs_stat(path)
  local dir = stat and stat.type == "directory" and path or vim.fs.dirname(path)
  local home = vim.uv.os_homedir()
  local boundary = vim.fs.root(dir, ".git") or (vim.fs.relpath(home, dir) and home or "/")
  local dirs = { dir }
  if dir ~= boundary then
    for parent in vim.fs.parents(dir) do
      dirs[#dirs + 1] = parent
      if parent == boundary then
        break
      end
    end
  end
  return dirs
end

local function includes_module(dir, module)
  local ok, lines = pcall(vim.fn.readfile, vim.fs.joinpath(dir, "pom.xml"))
  if not ok then
    return false
  end
  local pom = table.concat(lines, "\n"):gsub("<!%-%-.-%-%->", "")
  for name in pom:gmatch("<module>%s*(.-)%s*</module>") do
    if vim.fs.relpath(vim.fs.normalize(vim.fs.joinpath(dir, name)), module) then
      return true
    end
  end
  return false
end

function M.find(path)
  local dirs = M.directories(path)
  local module = dirs[1]
    and vim.fs.root(dirs[1], {
      { "pom.xml", "build.gradle", "build.gradle.kts", "settings.gradle", "settings.gradle.kts" },
    })
  if not module or not vim.tbl_contains(dirs, module) then
    return nil
  end
  local tool = (gradle(module) or settings(module)) and "gradle" or "maven"
  local first = vim.iter(dirs):enumerate():find(function(_, dir)
    return dir == module
  end)

  local root, wrapper = module, nil
  for index = first, #dirs do
    local dir = dirs[index]
    if tool == "gradle" then
      if dir ~= module and has(dir, "pom.xml") and not (gradle(dir) or settings(dir)) then
        break
      end
      if has(dir, "gradlew") or settings(dir) then
        root = (settings(dir) or gradle(dir)) and dir or root
        wrapper = has(dir, "gradlew") and vim.fs.joinpath(dir, "gradlew") or nil
        break
      end
    else
      if dir ~= module and (gradle(dir) or settings(dir)) then
        break
      end
      if dir ~= module and has(dir, "pom.xml") then
        if not includes_module(dir, root) then
          break
        end
        root = dir
      end
      if has(dir, "mvnw") or has(dir, ".mvn") then
        root = has(dir, "pom.xml") and dir or root
        wrapper = has(dir, "mvnw") and vim.fs.joinpath(dir, "mvnw") or nil
        break
      end
    end
  end

  -- Gradle subprojects can have their build configured entirely by the root.
  if tool == "gradle" then
    local source_module = vim.fs.abspath(path):match("^(.*)/src/")
    if source_module and vim.fs.relpath(root, source_module) and vim.fs.relpath(module, source_module) then
      module = source_module
    end
  end

  return {
    tool = tool,
    root = root,
    module = module,
    cmd = wrapper and vim.fn.executable(wrapper) == 1 and wrapper or (tool == "gradle" and "gradle" or "mvn"),
  }
end

return M
