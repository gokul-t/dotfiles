local M = {}
local project_context = require("project.context")
local inventory, inventory_env
local selections = {}

function M.refresh()
  inventory, inventory_env, selections = nil, nil, {}
end

M.root_markers = {
  "mvnw",
  "gradlew",
  "pom.xml",
  "build.gradle",
  "build.gradle.kts",
  "settings.gradle",
  "settings.gradle.kts",
  "build.xml",
  ".project",
  ".classpath",
  ".git",
}

local function executable(path)
  return path ~= nil and path ~= "" and vim.fn.executable(path) == 1
end

local function release_major(home)
  local ok, lines = pcall(vim.fn.readfile, home .. "/release")
  if not ok then
    return nil
  end
  for _, line in ipairs(lines) do
    local version = line:match('^JAVA_VERSION="([^"]+)"')
    if version then
      return tonumber(version:match("^1%.(%d+)") or version:match("^(%d+)"))
    end
  end
end

local function mise_java_home(root, run_process)
  if not root or vim.fn.executable("mise") ~= 1 then
    return nil
  end
  root = vim.fs.abspath(root)
  local signature = { vim.env.MISE_ENV or "", vim.env.PATH or "", vim.env.MISE_CONFIG_FILE or "" }
  local dirs = { root, vim.fn.expand("~/.config/mise"), vim.fn.expand("~") }
  for parent in vim.fs.parents(root) do
    dirs[#dirs + 1] = parent
  end
  for _, dir in ipairs(dirs) do
    for _, name in ipairs({
      "mise.toml",
      ".mise.toml",
      "mise.local.toml",
      ".mise.local.toml",
      ".tool-versions",
      "config.toml",
    }) do
      local stat = vim.uv.fs_stat(vim.fs.joinpath(dir, name))
      signature[#signature + 1] = stat and ("%s:%s:%s"):format(stat.mtime.sec, stat.mtime.nsec, stat.size) or "-"
    end
  end
  if vim.env.MISE_CONFIG_FILE then
    local stat = vim.uv.fs_stat(vim.env.MISE_CONFIG_FILE)
    signature[#signature + 1] = stat and vim.inspect(stat.mtime) .. stat.size or "-"
  end
  signature = table.concat(signature, "|")
  local cached = selections[root]
  if cached and cached.signature == signature then
    return cached.home
  end
  local cache = selections
  local ok, result
  if run_process then
    result = run_process({ "mise", "where", "java" }, { cwd = root, text = true, timeout = 3000 })
    ok = true
  else
    ok, result = pcall(function()
      return vim.system({ "mise", "where", "java" }, { cwd = root, text = true }):wait(3000)
    end)
  end
  local home = ok and result.code == 0 and vim.trim(vim.split(result.stdout or "", "\n")[1] or "") or ""
  home = home ~= "" and home or nil
  if selections == cache and cache[root] == cached then
    selections[root] = { signature = signature, home = home }
  end
  return home
end

local function discover_homes()
  local homes, seen = {}, {}

  local function add(path)
    if not path or not executable(path .. "/bin/java") then
      return
    end
    local real = vim.uv.fs_realpath(path) or path
    if seen[real] then
      return
    end
    seen[real] = true
    local jdk = { home = real, major = release_major(real) }
    homes[#homes + 1] = jdk
    return jdk
  end

  add(vim.env.JAVA_HOME)
  for _, pattern in ipairs({
    "~/.local/share/mise/installs/java/*",
    "~/.asdf/installs/java/*",
    "~/.sdkman/candidates/java/*",
    "~/.jdks/*",
    "/usr/lib/jvm/*",
    "/usr/java/*",
    "/opt/java/*",
    "~/Library/Java/JavaVirtualMachines/*/Contents/Home",
    "/Library/Java/JavaVirtualMachines/*/Contents/Home",
    "/opt/homebrew/opt/openjdk*/libexec/openjdk.jdk/Contents/Home",
    "/usr/local/opt/openjdk*/libexec/openjdk.jdk/Contents/Home",
  }) do
    for _, path in ipairs(vim.fn.glob(pattern, false, true)) do
      add(path)
    end
  end

  return homes
end

function M.jdk_homes(root, run_process)
  local env = (vim.env.JAVA_HOME or "") .. "|" .. (vim.env.PATH or "")
  if not inventory or inventory_env ~= env then
    inventory, inventory_env = discover_homes(), env
  end
  local homes = vim.list_extend({}, inventory)
  local home = mise_java_home(root, run_process)
  local project
  if home and executable(home .. "/bin/java") then
    home = vim.uv.fs_realpath(home) or home
    for index, jdk in ipairs(homes) do
      if jdk.home == home then
        project = table.remove(homes, index)
        break
      end
    end
    project = project or { home = home, major = release_major(home) }
    table.insert(homes, 1, project)
  end
  return homes, project
end

function M.jdk_home(root, run_process)
  local homes, project = M.jdk_homes(root, run_process)
  if project then
    return project.home
  end

  local home = vim.env.JAVA_HOME
  if executable(home and home .. "/bin/java") then
    return vim.uv.fs_realpath(home) or home
  end

  local path = vim.fn.exepath("java")
  local real = path ~= "" and vim.uv.fs_realpath(path)
  local path_home = real and real:match("^(.*)/bin/java$")
  if path_home and executable(path_home .. "/bin/javac") then
    return path_home
  end

  if path == "" and homes[1] then
    return homes[1].home
  end
end

function M.java_executable(root)
  local home = M.jdk_home(root)
  if home then
    return home .. "/bin/java"
  end

  local path = vim.fn.exepath("java")
  return path ~= "" and path or nil
end

function M.task_env(root, run_process)
  local home = M.jdk_home(root, run_process)
  if not home then
    return nil
  end
  return {
    JAVA_HOME = home,
    PATH = home .. "/bin:" .. (vim.env.PATH or ""),
  }
end

local function has(dir, name)
  return vim.uv.fs_stat(vim.fs.joinpath(dir, name)) ~= nil
end

local function application_plugin(dir)
  for _, name in ipairs({ "build.gradle", "build.gradle.kts" }) do
    local path = vim.fs.joinpath(dir, name)
    if has(dir, name) then
      local ok, lines = pcall(vim.fn.readfile, path)
      if ok then
        local text = table.concat(lines, "\n")
        if
          text:match("id%s+['\"]application['\"]")
          or text:match("id%s*%(%s*['\"]application['\"]%s*%)")
          or text:match("apply%s+plugin%s*:%s*['\"]application['\"]")
        then
          return true
        end
      end
    end
  end
  return false
end

local function has_spring_boot(dir)
  for _, name in ipairs({ "build.gradle", "build.gradle.kts", "pom.xml" }) do
    if has(dir, name) then
      local ok, lines = pcall(vim.fn.readfile, vim.fs.joinpath(dir, name))
      if ok and table.concat(lines, "\n"):match("org%.springframework%.boot") then
        return true
      end
    end
  end
  return false
end

function M.root(path)
  local context = project_context.find(path)
  if context then
    return context.root
  end
  local dirs = project_context.directories(path)
  local root = dirs[1] and vim.fs.root(dirs[1], { M.root_markers })
  return root and vim.tbl_contains(dirs, root) and root or nil
end

local function build_contexts(path)
  local context = project_context.find(path)
  if not context then
    return nil, nil
  end

  local root, module = context.root, context.module
  local gradle
  if context.tool == "gradle" then
    local relative = vim.fs.relpath(root, module)
    local prefix = relative and relative ~= "." and (":" .. relative:gsub("/", ":")) or ""
    local has_application = application_plugin(module)
    local spring_boot = has_spring_boot(module) or has_spring_boot(root)
    local actions = {}
    if spring_boot then
      actions[#actions + 1] = {
        label = "bootRun",
        task = { prefix .. ":bootRun" },
        desc = "Run the Spring Boot application",
      }
    elseif has_application then
      actions[#actions + 1] = {
        label = "run",
        task = { prefix .. ":run" },
        desc = "Run the application",
      }
    end
    actions[#actions + 1] = {
      label = "test",
      task = { prefix .. ":test" },
      desc = "Run Gradle tests",
    }
    actions[#actions + 1] = {
      label = "build",
      task = { prefix .. ":build" },
      desc = "Build and check the project",
    }
    actions[#actions + 1] = {
      label = "clean",
      task = { prefix .. ":clean" },
      desc = "Clean Gradle build outputs",
    }
    gradle = {
      name = "Gradle",
      root = root,
      module = module,
      cmd = context.cmd,
      spring_boot = spring_boot,
      actions = actions,
    }
  end

  local maven
  if context.tool == "maven" then
    local relative = vim.fs.relpath(root, module)
    local module_prefix = relative and relative ~= "." and { "-pl", relative, "-am" } or {}
    local function task(goal)
      return vim.list_extend(vim.deepcopy(module_prefix), { goal })
    end
    local spring_boot = has_spring_boot(module) or has_spring_boot(root)
    local actions = {}
    if spring_boot then
      actions[#actions + 1] = {
        label = "spring-boot:run",
        task = task("spring-boot:run"),
        desc = "Run the Spring Boot application",
      }
    end
    actions[#actions + 1] = {
      label = "test",
      task = task("test"),
      desc = "Run Maven tests",
    }
    actions[#actions + 1] = {
      label = "package",
      task = task("package"),
      desc = "Build the project package",
    }
    actions[#actions + 1] = {
      label = "verify",
      task = task("verify"),
      desc = "Run Maven verification",
    }
    actions[#actions + 1] = {
      label = "clean",
      task = task("clean"),
      desc = "Clean Maven build outputs",
    }
    maven = {
      name = "Maven",
      root = root,
      module = module,
      cmd = context.cmd,
      spring_boot = spring_boot,
      actions = actions,
    }
  end

  return gradle, maven
end

function M.gradle_context(path)
  local gradle = build_contexts(path)
  return gradle
end

function M.maven_context(path)
  local _, maven = build_contexts(path)
  return maven
end

return M
