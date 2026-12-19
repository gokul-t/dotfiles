-- Shared project discovery and command construction for Cucumber tasks.
local project_context = require("project.context")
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

local function root_for_dir(dir)
  if not dir or dir == "" then
    return nil
  end

  local context = project_context.find(dir)
  return context and context.root or vim.fs.root(dir, ".git") or dir
end

local function project_root(file)
  return root_for_dir(vim.fs.dirname(file))
end

local function read_text(path)
  local ok, lines = pcall(vim.fn.readfile, path)
  return ok and table.concat(lines, "\n") or nil
end

-- Find a Cucumber runner so only the cucumber test task/class runs instead of
-- the whole module test suite. Users can pin one with vim.g.cucumber_test_class.
local function cucumber_runner(root, module, run_process)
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
        local command = {
          "rg",
          "-l",
          "--glob",
          "*.java",
          "-e",
          [[@RunWith\s*\(\s*Cucumber\.class\s*\)]],
          "-e",
          [[@Suite\b]],
          dir,
        }
        if run_process then
          local result = run_process(command, { text = true, timeout = 30000 })
          if result.code ~= 0 and result.code ~= 1 then
            vim.notify("Cucumber: runner discovery failed or timed out", vim.log.levels.WARN)
          end
          files = result.code == 0 and vim.split(result.stdout or "", "\n", { trimempty = true }) or {}
        else
          files = vim.fn.systemlist(command)
        end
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
    "    ['cucumber.features', 'cucumber.filter.tags', 'cucumber.glue', 'cucumber.plugin'].each { key ->",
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

local function report_plugins(root, module, report_path)
  local plugins = ""
  for _, dir in ipairs({ root, module }) do
    for _, suffix in ipairs({ "/cucumber.properties", "/src/test/resources/cucumber.properties" }) do
      local text = read_text(dir .. suffix)
      local value = text and ("\n" .. text):match("\n%s*cucumber%.plugin%s*[=:]%s*([^\n]+)")
      if value then
        plugins = value
      end
      plugins = vim.env.CUCUMBER_PLUGIN or plugins
    end
  end
  local extra = vim.g.cucumber_plugins
  if type(extra) == "table" then
    extra = table.concat(extra, ",")
  end
  return table.concat(
    vim.tbl_filter(function(value)
      return value ~= ""
    end, { plugins, type(extra) == "string" and extra or "", "json:" .. report_path }),
    ","
  )
end

local function build_command(context, file, line, report_path, run_process)
  local root, module = context.root, context.module
  local test_runner = cucumber_runner(root, module, run_process)
  local feature = feature_arg(file, line)
  if not test_runner then
    vim.notify(
      "Cucumber: no runner class found; running the module test task filtered to this feature",
      vim.log.levels.INFO
    )
  end

  local report = report_path and ("-Dcucumber.plugin=" .. report_plugins(root, module, report_path))
  if context.tool == "gradle" then
    local cmd = { context.cmd, "--console=plain" }
    local relative = vim.fs.relpath(root, module)
    local prefix = relative and relative ~= "." and (":" .. relative:gsub("/", ":")) or ""
    vim.list_extend(cmd, { "-I", gradle_init_script(), prefix .. ":test", "-Dcucumber.features=" .. feature })
    if report then
      cmd[#cmd + 1] = report
    end
    if test_runner then
      vim.list_extend(cmd, { "--tests", test_runner })
    end
    return cmd
  end

  local cmd = { context.cmd, "-B" }
  local rel_module = vim.fs.relpath(root, module)
  if rel_module and rel_module ~= "." then
    vim.list_extend(cmd, { "-pl", rel_module })
  end
  vim.list_extend(cmd, { "test", "-Dcucumber.features=" .. feature })
  if report then
    cmd[#cmd + 1] = report
  end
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
  local context = project_context.find(file)
  if not context then
    return {}
  end

  local module = context.module
  if context.tool == "gradle" then
    return { vim.fs.joinpath(module, "build", "test-results", "test") }
  end
  return { vim.fs.joinpath(module, "target", "surefire-reports") }
end

function M.task_spec(file, line, report_path, run_process)
  local context = project_context.find(file)
  if not context then
    return nil
  end

  local root = context.root
  local cmd = build_command(context, file, line, report_path, run_process)
  if not cmd then
    return nil
  end

  local rel = vim.fs.relpath(root, file) or vim.fs.basename(file)
  return {
    name = "Cucumber: " .. rel .. (line and (":" .. line) or ""),
    cmd = cmd,
    cwd = root,
    env = require("java.project").task_env(root, run_process),
    context = context,
  }
end

return M
