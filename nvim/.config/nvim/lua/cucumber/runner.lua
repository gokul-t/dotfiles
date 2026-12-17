-- Shared project discovery and command construction for Cucumber tasks.
local build_markers = {
  "settings.gradle",
  "settings.gradle.kts",
  "pom.xml",
  "build.gradle",
  "build.gradle.kts",
}

local function has_build_marker(dir)
  for _, marker in ipairs(build_markers) do
    if vim.uv.fs_stat(vim.fs.joinpath(dir, marker)) then
      return true
    end
  end
  return false
end

local function under(parent, child)
  return vim.fs.relpath(parent, child) ~= nil
end

-- Find the outermost Maven/Gradle root that contains the file. Gradle's
-- settings.gradle is the most reliable aggregator marker; otherwise prefer the
-- git root when it is itself a build root, and finally the nearest module.
local function root_for_dir(dir)
  if not dir or dir == "" then
    return nil
  end

  local git = vim.fs.root(dir, { ".git" })
  local home = vim.uv.os_homedir()
  local stop = git or (under(home, dir) and home or "/")
  local root

  local current = dir
  while current do
    if has_build_marker(current) then
      root = current
    end
    if current == stop then
      break
    end
    local parent = vim.fs.dirname(current)
    if parent == current then
      break
    end
    current = parent
  end

  return root or git or dir
end

local function project_root(file)
  return root_for_dir(vim.fs.dirname(file))
end

local function module_dir(root, file)
  local dir = vim.fs.dirname(file)
  local module = vim.fs.root(dir, { "pom.xml", "build.gradle", "build.gradle.kts" })
  if module and under(root, module) then
    return module
  end

  -- Subprojects without their own build file still conventionally keep tests
  -- under <module>/src.
  local src_root = dir:match("^(.*)/src/")
  if src_root and under(root, src_root) then
    return src_root
  end

  return root
end

local function is_gradle(root)
  return vim.uv.fs_stat(vim.fs.joinpath(root, "settings.gradle")) ~= nil
    or vim.uv.fs_stat(vim.fs.joinpath(root, "settings.gradle.kts")) ~= nil
    or vim.uv.fs_stat(vim.fs.joinpath(root, "build.gradle")) ~= nil
    or vim.uv.fs_stat(vim.fs.joinpath(root, "build.gradle.kts")) ~= nil
end

local function wrapper(root, name, fallback)
  local path = vim.fs.joinpath(root, name)
  return vim.fn.executable(path) == 1 and path or fallback
end

local function read_text(path)
  local ok, lines = pcall(vim.fn.readfile, path)
  return ok and table.concat(lines, "\n") or nil
end

-- Find a Cucumber runner so only the cucumber test task/class runs instead of
-- the whole module test suite. Users can pin one with vim.g.cucumber_test_class.
local function cucumber_runner(root, module)
  local override = vim.b.cucumber_test_class or vim.g.cucumber_test_class
  if type(override) == "string" and override ~= "" then
    return override
  end

  local dirs = { vim.fs.joinpath(module, "src/test") }
  if module ~= root then
    table.insert(dirs, vim.fs.joinpath(root, "src/test"))
  end

  local seen = {}
  for _, dir in ipairs(dirs) do
    if vim.uv.fs_stat(dir) and not seen[dir] then
      seen[dir] = true
      local files
      if vim.fn.executable("rg") == 1 then
        files = vim.fn.systemlist({
          "rg",
          "-l",
          "--glob",
          "*.java",
          "-e",
          [[@RunWith\s*\(\s*Cucumber\.class\s*\)]],
          "-e",
          [[@Suite\b]],
          dir,
        })
      else
        files = vim.fs.find(function(name)
          return name:match("%.java$") ~= nil
        end, { path = dir, type = "file", limit = math.huge })
      end

      for _, file in ipairs(files or {}) do
        local text = read_text(file)
        if
          text
          and (
            text:match("@RunWith%s*%(%s*Cucumber%.class%s*%)")
            or (text:match("@Suite") and text:lower():find("cucumber", 1, true))
          )
        then
          local source_root = vim.fs.joinpath(dir, "java")
          local rel = vim.fs.relpath(source_root, file)
          if rel then
            return (rel:gsub("%.java$", ""):gsub("[/\\]", "."))
          end
        end
      end
    end
  end
end

-- Gradle does not forward command-line system properties to the forked test
-- JVM. This init script bridges the Cucumber properties without touching the
-- project's build files.
local function gradle_init_script()
  local dir = vim.fn.stdpath("cache") .. "/cucumber"
  local path = dir .. "/forward-cucumber-properties.gradle"
  local lines = {
    "allprojects {",
    "  tasks.withType(org.gradle.api.tasks.testing.Test).configureEach {",
    "    ['cucumber.features', 'cucumber.filter.tags', 'cucumber.glue'].each { key ->",
    "      def value = System.getProperty(key)",
    "      if (value != null) {",
    "        systemProperty key, value",
    "      }",
    "    }",
    "  }",
    "}",
  }

  local current = read_text(path)
  if current ~= table.concat(lines, "\n") then
    vim.fn.mkdir(dir, "p")
    vim.fn.writefile(lines, path)
  end
  return path
end

local function feature_arg(file, line)
  local arg = vim.fn.fnamemodify(file, ":p")
  return line and (arg .. ":" .. line) or arg
end

local function build_command(root, module, file, line)
  local test_runner = cucumber_runner(root, module)
  local feature = feature_arg(file, line)
  if not test_runner then
    vim.notify(
      "Cucumber: no runner class found; running the module test task filtered to this feature",
      vim.log.levels.INFO
    )
  end

  if is_gradle(root) then
    local cmd = { wrapper(root, "gradlew", "gradle"), "--console=plain" }
    if module ~= root then
      vim.list_extend(cmd, { "-p", module })
    end
    vim.list_extend(cmd, { "-I", gradle_init_script(), "test", "-Dcucumber.features=" .. feature })
    if test_runner then
      vim.list_extend(cmd, { "--tests", test_runner })
    end
    return cmd
  end

  local cmd = { wrapper(root, "mvnw", "mvn"), "-B" }
  local rel_module = vim.fs.relpath(root, module)
  if rel_module and rel_module ~= "." then
    vim.list_extend(cmd, { "-pl", rel_module })
  end
  vim.list_extend(cmd, { "test", "-Dcucumber.features=" .. feature })
  if test_runner then
    vim.list_extend(cmd, { "-Dtest=" .. test_runner })
  end
  return cmd
end

local M = {}

function M.project_root(file)
  return project_root(file)
end

function M.project_root_dir(dir)
  return root_for_dir(dir)
end

function M.has_build_marker(dir)
  return dir ~= nil and has_build_marker(dir)
end

function M.report_dirs(file)
  local root = project_root(file)
  if not root or not has_build_marker(root) then
    return {}
  end

  local module = module_dir(root, file)
  if is_gradle(root) then
    return { vim.fs.joinpath(module, "build", "test-results", "test") }
  end
  return { vim.fs.joinpath(module, "target", "surefire-reports") }
end

function M.task_spec(file, line)
  local root = project_root(file)
  if not root or not has_build_marker(root) then
    return nil
  end

  local module = module_dir(root, file)
  local cmd = build_command(root, module, file, line)
  if not cmd then
    return nil
  end

  local rel = vim.fs.relpath(root, file) or vim.fs.basename(file)
  return {
    name = "Cucumber: " .. rel .. (line and (":" .. line) or ""),
    cmd = cmd,
    cwd = root,
  }
end

return M
