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

function M.root(path)
  return vim.fs.root(path, M.root_markers)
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

function M.build_tool(root)
  if not root then
    return nil
  end

  if vim.uv.fs_stat(vim.fs.joinpath(root, "settings.gradle"))
    or vim.uv.fs_stat(vim.fs.joinpath(root, "settings.gradle.kts"))
    or vim.uv.fs_stat(vim.fs.joinpath(root, "build.gradle"))
    or vim.uv.fs_stat(vim.fs.joinpath(root, "build.gradle.kts"))
  then
    local wrapper = vim.fs.joinpath(root, "gradlew")
    return {
      name = "Gradle",
      cmd = vim.fn.executable(wrapper) == 1 and wrapper or "gradle",
      default_task = "test",
    }
  end

  if vim.uv.fs_stat(vim.fs.joinpath(root, "pom.xml")) then
    local wrapper = vim.fs.joinpath(root, "mvnw")
    return {
      name = "Maven",
      cmd = vim.fn.executable(wrapper) == 1 and wrapper or "mvn",
      default_task = "test",
    }
  end
end

return M
