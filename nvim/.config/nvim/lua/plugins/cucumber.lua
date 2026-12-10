-- Cucumber-JVM support: Gherkin treesitter, cucumber-language-server, and a
-- buffer-local runner that works for both Maven and Gradle projects.

local build_markers = {
  "settings.gradle",
  "settings.gradle.kts",
  "pom.xml",
  "build.gradle",
  "build.gradle.kts",
}

-- The language server indexes glue and feature files relative to its root.
-- The leading **/ is what makes multi-module projects work: the default
-- patterns (src/test/**) only match a repository with a single top-level module.
local cucumber_settings = {
  features = {
    "**/src/test/**/*.feature",
    "**/features/**/*.feature",
  },
  glue = {
    "**/src/test/**/*.java",
    "**/src/testFixtures/**/*.java",
    "**/src/test/**/*.kt",
    "**/src/test/**/*.scala",
  },
  -- Required when pushing settings for a reindex; 2.0.0 reads it directly.
  parameterTypes = {},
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
local function project_root(file)
  local dir = vim.fs.dirname(file)
  if not dir or dir == "" then
    return nil
  end

  local git = vim.fs.root(dir, { ".git" })
  local home = vim.fn.expand("~")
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
          [[@RunWith\s*\(\s*Cucumber\.class\s*\]],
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
  local runner = cucumber_runner(root, module)
  local feature = feature_arg(file, line)
  if not runner then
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
    if runner then
      vim.list_extend(cmd, { "--tests", runner })
    end
    return cmd, root
  end

  local cmd = { wrapper(root, "mvnw", "mvn"), "-B" }
  local rel_module = vim.fs.relpath(root, module)
  if rel_module and rel_module ~= "." then
    vim.list_extend(cmd, { "-pl", rel_module })
  end
  vim.list_extend(cmd, { "test", "-Dcucumber.features=" .. feature })
  if runner then
    vim.list_extend(cmd, { "-Dtest=" .. runner })
  end
  return cmd, root
end

-- Overseer keeps every run in its task list with its output buffer, so closing
-- the Dock never costs another build. The dock shows the run list next to the
-- output and does not steal focus, so editing keeps working while tests run.
local task_components = {
  "default",
  { "open_output", on_start = "always", direction = "dock", focus = false },
}

-- Shared by the buffer keymaps and the Overseer template.
local function task_spec(file, line)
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

local function start_task(spec)
  local ok, overseer = pcall(require, "overseer")
  if not ok then
    vim.notify("Cucumber: overseer.nvim is not available", vim.log.levels.ERROR)
    return
  end

  local task = overseer.new_task({
    name = spec.name,
    cmd = spec.cmd,
    cwd = spec.cwd,
    components = vim.deepcopy(task_components),
  })
  task:start()
end

local function run_feature(line)
  local file = vim.api.nvim_buf_get_name(0)
  if vim.bo.buftype ~= "" or file == "" then
    return
  end

  local spec = task_spec(file, line)
  if spec then
    start_task(spec)
  else
    vim.notify("Cucumber: could not find a Maven or Gradle build root", vim.log.levels.ERROR)
  end
end

local function register_cucumber_template()
  require("overseer").register_template({
    name = "Cucumber feature",
    desc = "Run a Cucumber feature with Maven or Gradle",
    condition = { filetype = { "cucumber" } },
    params = {
      feature = {
        type = "string",
        desc = "Feature file (defaults to the current buffer)",
        optional = true,
      },
      line = {
        type = "number",
        desc = "Scenario line number",
        optional = true,
      },
    },
    builder = function(params)
      local file = params.feature
      if not file or file == "" then
        file = vim.api.nvim_buf_get_name(0)
      end
      if file == "" then
        error("Cucumber: no feature file to run")
      end

      local line = params.line and params.line > 0 and params.line or nil
      local spec = task_spec(vim.fn.fnamemodify(file, ":p"), line)
      if not spec then
        error("Cucumber: could not find a Maven or Gradle build root for " .. file)
      end

      return {
        name = spec.name,
        cmd = spec.cmd,
        cwd = spec.cwd,
        components = vim.deepcopy(task_components),
      }
    end,
  })
end

-- The server does not watch glue sources, so new Java step definitions are only
-- visible after a restart. Push the configuration again to trigger a reindex.
local reindex_timer = vim.uv.new_timer()
local function schedule_reindex()
  reindex_timer:stop()
  reindex_timer:start(
    1500,
    0,
    vim.schedule_wrap(function()
      for _, client in ipairs(vim.lsp.get_clients({ name = "cucumber_language_server" })) do
        -- The server passes the notification payload straight to its reindex
        -- routine, so it needs the raw settings. This differs from the
        -- initialize settings, which Neovim nests under the "cucumber" section.
        client:notify("workspace/didChangeConfiguration", { settings = cucumber_settings })
      end
    end)
  )
end

-- Buffer-local keymaps for Cucumber files.
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("UserCucumber", { clear = true }),
  pattern = { "cucumber", "gherkin" },
  callback = function(ev)
    vim.keymap.set("n", "<leader>tf", function()
      run_feature(nil)
    end, { buffer = ev.buf, desc = "Run feature (Cucumber)" })
    vim.keymap.set("n", "<leader>tF", function()
      run_feature(vim.api.nvim_win_get_cursor(0)[1])
    end, { buffer = ev.buf, desc = "Run scenario at cursor (Cucumber)" })
  end,
})

-- Overseer output buffers are terminals, so focusing one enters terminal mode,
-- which swallows normal-mode keys such as H/L and q. Test runs do not read
-- stdin, so leave terminal mode whenever their output is entered; shells keep
-- terminal mode so typing reaches the shell.
local function leave_terminal_mode()
  local ft = vim.bo.filetype
  if vim.fn.mode() == "t" and ft == "OverseerOutput" then
    vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<C-\\><C-n>", true, false, true), "n", false)
  end
end

-- Switch between runs in the dock, like IntelliJ's run tabs.
local function jump_run(direction)
  local sidebar = require("overseer.task_list.sidebar")
  local sb = sidebar.get()
  local list_win = sb and sb:get_winid()
  if not list_win or not vim.api.nvim_win_is_valid(list_win) then
    return false
  end
  if vim.api.nvim_get_current_win() == list_win then
    sb:jump(direction)
  else
    vim.api.nvim_win_call(list_win, function()
      sb:jump(direction)
    end)
  end
  return true
end

local function toggle_runs()
  local ok, window = pcall(require, "overseer.window")
  if not ok then
    return
  end

  local list_win = window.get_win_id()
  if not list_win then
    window.open({ direction = "bottom", enter = true })
    return
  end

  local current = vim.api.nvim_get_current_win()
  if current == list_win or vim.b[vim.api.nvim_win_get_buf(current)].overseer_task then
    window.close()
  else
    vim.api.nvim_set_current_win(list_win)
  end
end

local function close_runs()
  local ok, window = pcall(require, "overseer.window")
  if ok and window.is_open() then
    window.close()
  elseif #vim.api.nvim_tabpage_list_wins(0) == 1 and vim.fn.tabpagenr("$") > 1 then
    vim.cmd("tabclose")
  elseif not pcall(vim.cmd, "close") then
    vim.cmd("enew")
  end
end

-- Output buffers keep their own buffer, so closing the dock is always safe.
vim.api.nvim_create_autocmd({ "FileType", "BufWinEnter" }, {
  group = vim.api.nvim_create_augroup("UserCucumberTaskOutput", { clear = true }),
  callback = function(ev)
    if vim.bo[ev.buf].filetype ~= "OverseerOutput" then
      return
    end

    local mapped = {}
    for _, map in ipairs(vim.api.nvim_buf_get_keymap(ev.buf, "n")) do
      mapped[map.lhs] = true
    end

    if not mapped["q"] then
      vim.keymap.set("n", "q", close_runs, { buffer = ev.buf, desc = "Close task output" })
    end

    -- Bufferline's H/L cycle skips unlisted buffers, so they would do nothing
    -- here. Use them to switch runs, and fall back to buffer navigation when
    -- the dock is not open.
    if not mapped["H"] then
      vim.keymap.set("n", "H", function()
        if not jump_run(-1) then
          vim.cmd("bprevious")
        end
      end, { buffer = ev.buf, desc = "Previous run" })
    end
    if not mapped["L"] then
      vim.keymap.set("n", "L", function()
        if not jump_run(1) then
          vim.cmd("bnext")
        end
      end, { buffer = ev.buf, desc = "Next run" })
    end

    vim.schedule(leave_terminal_mode)
  end,
})

-- Entering the output window later (click, <C-w>, ...) starts terminal mode
-- again; leave it there as well.
vim.api.nvim_create_autocmd("TermEnter", {
  group = vim.api.nvim_create_augroup("UserCucumberTaskTerm", { clear = true }),
  callback = function(ev)
    if vim.bo[ev.buf].filetype == "OverseerOutput" then
      vim.schedule(leave_terminal_mode)
    end
  end,
})

-- H/L switch runs while the dock is focused too.
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("UserCucumberRunList", { clear = true }),
  pattern = "OverseerList",
  callback = function(ev)
    local existing = {}
    for _, map in ipairs(vim.api.nvim_buf_get_keymap(ev.buf, "n")) do
      existing[map.lhs] = true
    end
    if not existing["H"] then
      vim.keymap.set("n", "H", function()
        jump_run(-1)
      end, { buffer = ev.buf, desc = "Previous run" })
    end
    if not existing["L"] then
      vim.keymap.set("n", "L", function()
        jump_run(1)
      end, { buffer = ev.buf, desc = "Next run" })
    end
  end,
})

vim.api.nvim_create_autocmd("BufWritePost", {
  group = vim.api.nvim_create_augroup("UserCucumberReindex", { clear = true }),
  pattern = { "*.java", "*.kt", "*.scala" },
  callback = schedule_reindex,
})

-- nvim-treesitter does not ship a gherkin parser. Register the grammar
-- explicitly and install its queries alongside the compiled parser.
-- nvim-treesitter clears its parser table before every install, so the
-- registration must also run from the User TSUpdate hook it fires afterwards.
local function register_gherkin()
  require("nvim-treesitter.parsers").gherkin = {
    install_info = {
      url = "https://github.com/binhtddev/tree-sitter-gherkin",
      revision = "6bd665dd7d4159c63c0b7a9f69d784f3315328c1",
      queries = "queries/gherkin",
    },
    tier = 2,
  }
  vim.treesitter.language.register("gherkin", { "cucumber", "gherkin" })
end

vim.api.nvim_create_autocmd("User", {
  group = vim.api.nvim_create_augroup("UserGherkinParser", { clear = true }),
  pattern = "TSUpdate",
  callback = register_gherkin,
})

return {
  {
    "nvim-treesitter/nvim-treesitter",
    opts = function(_, opts)
      register_gherkin()

      opts.ensure_installed = opts.ensure_installed or {}
      if not vim.tbl_contains(opts.ensure_installed, "gherkin") then
        table.insert(opts.ensure_installed, "gherkin")
      end

      return opts
    end,
  },

  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        cucumber_language_server = {
          filetypes = { "cucumber", "gherkin" },
          root_dir = function(bufnr, on_dir)
            local file = vim.api.nvim_buf_get_name(bufnr)
            if file == "" then
              return
            end
            local root = project_root(file)
            if root then
              on_dir(root)
            end
          end,
          settings = {
            cucumber = cucumber_settings,
          },
        },
      },
    },
  },

  {
    "stevearc/overseer.nvim",
    keys = {
      { "<leader>or", toggle_runs, desc = "Toggle runs" },
    },
    opts = function(_, opts)
      -- Keep finished runs for an hour after they are viewed. require_view stops
      -- a run from being disposed before the output has ever been opened.
      opts.component_aliases = opts.component_aliases or {}
      opts.component_aliases.default = {
        "on_exit_set_status",
        "on_complete_notify",
        { "on_complete_dispose", timeout = 3600, require_view = { "SUCCESS", "FAILURE" } },
      }
      return opts
    end,
    config = function(_, opts)
      require("overseer").setup(opts)
      register_cucumber_template()
    end,
  },
}
