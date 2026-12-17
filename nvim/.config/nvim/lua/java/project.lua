local M = {}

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

local function mise_java_home(root)
  if not root or vim.fn.executable("mise") ~= 1 then
    return nil
  end
  local ok, result = pcall(function()
    return vim.system({ "mise", "where", "java" }, { cwd = root, text = true }):wait(3000)
  end)
  if not ok or result.code ~= 0 then
    return nil
  end
  local home = vim.trim(vim.split(result.stdout or "", "\n")[1] or "")
  return home ~= "" and home or nil
end

function M.jdk_homes(root)
  local homes, seen = {}, {}
  local project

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

  project = add(mise_java_home(root))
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

  return homes, project
end

function M.jdk_home(root)
  local homes, project = M.jdk_homes(root)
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

function M.task_env(root)
  local home = M.jdk_home(root)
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

local function has_gradle_build(dir)
  return has(dir, "build.gradle") or has(dir, "build.gradle.kts")
end

local function has_gradle_settings(dir)
  return has(dir, "settings.gradle") or has(dir, "settings.gradle.kts")
end

local function application_plugin(dir)
  for _, name in ipairs({ "build.gradle", "build.gradle.kts" }) do
    local path = vim.fs.joinpath(dir, name)
    if has(dir, name) then
      local ok, lines = pcall(vim.fn.readfile, path)
      if ok then
        local text = table.concat(lines, "\n")
        if text:match("id%s+['\"]application['\"]")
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

local function directories(path)
  local current = vim.fn.isdirectory(path) == 1 and path or vim.fs.dirname(path)
  local result = {}
  while current and current ~= "" do
    result[#result + 1] = current
    if has(current, ".git") then
      break
    end
    local parent = vim.fs.dirname(current)
    if parent == current then
      break
    end
    current = parent
  end
  return result
end

local function has_maven_modules(dir)
  if not has(dir, "pom.xml") then
    return false
  end
  local path = vim.fs.joinpath(dir, "pom.xml")
  local ok, lines = pcall(vim.fn.readfile, path)
  if not ok then
    return false
  end
  local pom = table.concat(lines, "\n")
  return pom:match("<modules%s*>") ~= nil and pom:match("</modules%s*>") ~= nil
end

function M.root(path)
  local fallback
  for _, dir in ipairs(directories(path)) do
    if has_gradle_settings(dir) or has_maven_modules(dir) then
      return dir
    end
    if not fallback then
      for _, marker in ipairs(M.root_markers) do
        if has(dir, marker) then
          fallback = dir
          break
        end
      end
    end
  end
  return fallback
end

local function build_contexts(path)
  if not path or path == "" then
    return nil, nil
  end

  local dirs = directories(path)
  local gradle_module, gradle_root, gradle_wrapper
  local maven_module, maven_root, maven_wrapper
  for _, dir in ipairs(dirs) do
    if not gradle_module and has_gradle_build(dir) then
      gradle_module = dir
    end
    if not gradle_root and has_gradle_settings(dir) then
      gradle_root = dir
    end
    if not gradle_wrapper and has(dir, "gradlew") then
      gradle_wrapper = dir
    end
    if not maven_module and has(dir, "pom.xml") then
      maven_module = dir
    end
    if has(dir, "pom.xml") then
      maven_root = dir
    end
    if not maven_wrapper and has(dir, "mvnw") then
      maven_wrapper = dir
    end
  end

  local gradle
  if gradle_module then
    local root = gradle_root or gradle_wrapper or gradle_module
    local module = gradle_module
    local relative = vim.fs.relpath(root, module)
    local prefix = relative and relative ~= "." and (":" .. relative:gsub("/", ":")) or ""
    local has_application = application_plugin(module)
    local spring_boot = has_spring_boot(module) or (gradle_root and has_spring_boot(gradle_root))
    local wrapper = vim.fs.joinpath(gradle_wrapper or root, "gradlew")
    local actions = {}
    if spring_boot then
      actions[#actions + 1] = {
        label = "bootRun",
        task = prefix .. ":bootRun",
        desc = "Run the Spring Boot application",
      }
    elseif has_application then
      actions[#actions + 1] = {
        label = "run",
        task = prefix .. ":run",
        desc = "Run the application",
      }
    end
    actions[#actions + 1] = {
      label = "test",
      task = prefix .. ":test",
      desc = "Run Gradle tests",
    }
    actions[#actions + 1] = {
      label = "build",
      task = prefix .. ":build",
      desc = "Build and check the project",
    }
    actions[#actions + 1] = {
      label = "clean",
      task = prefix .. ":clean",
      desc = "Clean Gradle build outputs",
    }
    gradle = {
      name = "Gradle",
      root = root,
      module = module,
      cmd = vim.fn.executable(wrapper) == 1 and wrapper or "gradle",
      default_task = prefix .. (spring_boot and ":bootRun" or has_application and ":run" or ":test"),
      spring_boot = spring_boot,
      actions = actions,
    }
  end

  local maven
  if maven_module then
    local root = maven_root or maven_wrapper or maven_module
    local wrapper = vim.fs.joinpath(maven_wrapper or root, "mvnw")
    local relative = vim.fs.relpath(root, maven_module)
    local module_prefix = relative and relative ~= "." and ("-pl " .. relative .. " -am ") or ""
    local spring_boot = has_spring_boot(maven_module) or (maven_root and has_spring_boot(maven_root))
    local actions = {}
    if spring_boot then
      actions[#actions + 1] = {
        label = "spring-boot:run",
        task = module_prefix .. "spring-boot:run",
        desc = "Run the Spring Boot application",
      }
    end
    actions[#actions + 1] = {
      label = "test",
      task = module_prefix .. "test",
      desc = "Run Maven tests",
    }
    actions[#actions + 1] = {
      label = "package",
      task = module_prefix .. "package",
      desc = "Build the project package",
    }
    actions[#actions + 1] = {
      label = "verify",
      task = module_prefix .. "verify",
      desc = "Run Maven verification",
    }
    actions[#actions + 1] = {
      label = "clean",
      task = module_prefix .. "clean",
      desc = "Clean Maven build outputs",
    }
    maven = {
      name = "Maven",
      root = root,
      module = maven_module,
      cmd = vim.fn.executable(wrapper) == 1 and wrapper or "mvn",
      default_task = module_prefix .. (spring_boot and "spring-boot:run" or "test"),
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
