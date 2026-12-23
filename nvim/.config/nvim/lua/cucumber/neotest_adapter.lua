-- Neotest adapter for Cucumber-JVM feature files.
--
-- Discovery works on Gherkin features/scenarios. Running reuses the shared
-- Maven/Gradle command builder in cucumber.runner, and results are read from
-- isolated Cucumber JSON reports, with a conservative JUnit XML fallback.
local lib = require("neotest.lib")
local xml = require("neotest.lib.xml")
local nio = require("nio")
local runner = require("cucumber.runner")
local report = require("cucumber.report")

local M = { name = "neotest-cucumber" }
local output_files = {}
local pending = {}
-- Avoid running many ready parsers in the same event-loop turn.
local discovery = nio.control.semaphore(1)

vim.api.nvim_create_autocmd("VimLeavePre", {
  group = vim.api.nvim_create_augroup("UserCucumberOutput", { clear = true }),
  callback = function()
    for path in pairs(output_files) do
      vim.uv.fs_unlink(path)
    end
  end,
})

local ignored_dirs = {
  [".git"] = true,
  [".hg"] = true,
  [".svn"] = true,
  [".idea"] = true,
  [".gradle"] = true,
  ["node_modules"] = true,
  target = true,
  build = true,
  out = true,
}

local function trim(value)
  return vim.trim(value or "")
end

local dialects = {
  en = {
    feature = { "Feature" },
    rule = { "Rule" },
    outline = { "Scenario Outline", "Scenario Template" },
    scenario = { "Scenario", "Example" },
    examples = { "Examples", "Scenarios" },
  },
  de = {
    feature = { "Funktionalität", "Geschäftsbedürfnis", "Geschäftsregel" },
    rule = { "Regel" },
    outline = { "Szenariogrundriss" },
    scenario = { "Szenario", "Beispiel" },
    examples = { "Beispiele" },
  },
  es = {
    feature = { "Característica", "Necesidad del negocio", "Requisito" },
    rule = { "Regla" },
    outline = { "Esquema del escenario", "Plantilla del escenario" },
    scenario = { "Escenario", "Ejemplo" },
    examples = { "Ejemplos", "Escenarios" },
  },
  fr = {
    feature = { "Fonctionnalité" },
    rule = { "Règle" },
    outline = { "Plan du scénario" },
    scenario = { "Scénario", "Exemple" },
    examples = { "Exemples" },
  },
  it = {
    feature = { "Funzionalità", "Caratteristica" },
    rule = { "Regola" },
    outline = { "Schema dello scenario" },
    scenario = { "Scenario", "Esempio" },
    examples = { "Esempi" },
  },
  nl = {
    feature = { "Functionaliteit", "Business Need" },
    rule = { "Regel" },
    outline = { "Abstract Scenario" },
    scenario = { "Scenario", "Voorbeeld" },
    examples = { "Voorbeelden", "Scenarios" },
  },
  pt = {
    feature = { "Funcionalidade", "Característica", "Necessidade de negócio" },
    rule = { "Regra" },
    outline = { "Esquema do Cenário", "Delineação do Cenário" },
    scenario = { "Cenário", "Exemplo" },
    examples = { "Exemplos", "Cenários" },
  },
}

local function keyword(line, aliases)
  for _, alias in ipairs(aliases) do
    local name = line:match("^%s*" .. vim.pesc(alias) .. ":%s*(.-)%s*$")
    if name then
      return name
    end
  end
end

local function main_thread()
  if nio.current_task() then
    nio.sleep(0)
  elseif vim.in_fast_event() then
    nio.scheduler()
  end
end

local function parse_feature(path)
  local lines = vim.fn.readfile(path)
  local language = "en"
  for _, line in ipairs(lines) do
    local declared = line:match("^%s*#%s*language:%s*([%w%-_]+)")
    if declared then
      language = declared:lower()
      break
    end
    if not line:match("^%s*$") and not line:match("^%s*#") then
      break
    end
  end
  local dialect = dialects[language]
  if not dialect then
    vim.notify_once(
      ("Cucumber discovery does not support Gherkin language %q; using English keywords"):format(language),
      vim.log.levels.WARN
    )
    dialect = dialects.en
  end
  local last_line = math.max(#lines - 1, 0)
  local positions = {
    {
      type = "file",
      name = vim.fs.basename(path),
      path = path,
      range = { 0, 0, last_line, 0 },
    },
  }

  local markers = {}
  local current_outline
  local in_examples = false
  local examples_header = false
  local example_number = 0
  local docstring

  for index, line in ipairs(lines) do
    local delimiter = line:match('^%s*(""")') or line:match("^%s*(```)")
    if docstring then
      if line:match("^%s*(.-)%s*$") == docstring then
        docstring = nil
      end
    elseif delimiter then
      docstring = delimiter
    else
      local row = index - 1
      local feature = keyword(line, dialect.feature)
      local rule = keyword(line, dialect.rule)
      local outline = keyword(line, dialect.outline)
      local scenario = keyword(line, dialect.scenario)
      local examples = keyword(line, dialect.examples)

      local kind, name, label
      if feature then
        kind, name, label = "feature", feature, "Feature"
      elseif rule then
        kind, name, label = "rule", rule, "Rule"
      elseif outline then
        kind, name, label = "outline", outline, "Scenario"
      elseif scenario then
        kind, name, label = "scenario", scenario, "Scenario"
      end

      if kind then
        markers[#markers + 1] = {
          kind = kind,
          name = trim(name) ~= "" and trim(name) or label,
          start_row = row,
          examples = {},
        }
        current_outline = kind == "outline" and markers[#markers] or nil
        in_examples = false
        examples_header = false
        example_number = 0
      elseif current_outline then
        if examples then
          in_examples = true
          examples_header = false
        elseif in_examples and line:match("^%s*|") then
          -- The first row after Examples: is the header; every following row
          -- is one generated test case, numbered like Cucumber's JUnit XML.
          if examples_header then
            example_number = example_number + 1
            current_outline.examples[#current_outline.examples + 1] = {
              row = row,
              number = example_number,
            }
          else
            examples_header = true
          end
        elseif not (line:match("^%s*$") or line:match("^%s*[#@]")) then
          in_examples = false
        end
      end
    end
  end

  for i, marker in ipairs(markers) do
    local end_row = last_line
    for j = i + 1, #markers do
      local next_marker = markers[j]
      if
        marker.kind == "scenario"
        or marker.kind == "outline"
        or (marker.kind == "rule" and (next_marker.kind == "rule" or next_marker.kind == "feature"))
        or (marker.kind == "feature" and next_marker.kind == "feature")
      then
        end_row = next_marker.start_row - 1
        break
      end
    end

    -- An outline with example rows becomes a namespace so its generated
    -- examples can appear as individual, runnable tests beneath it.
    local has_examples = marker.kind == "outline" and #marker.examples > 0
    positions[#positions + 1] = {
      type = (marker.kind == "feature" or marker.kind == "rule" or has_examples) and "namespace" or "test",
      name = marker.name,
      path = path,
      range = { marker.start_row, 0, math.max(end_row, marker.start_row), 0 },
    }

    for _, example in ipairs(marker.examples) do
      positions[#positions + 1] = {
        type = "test",
        name = marker.name .. " #" .. example.number,
        path = path,
        range = { example.row, 0, example.row, 0 },
      }
    end
  end

  local function position_id(position)
    return table.concat({
      position.path,
      position.type,
      position.name,
      tostring(position.range[1]),
    }, "::")
  end

  return lib.positions.parse_tree(positions, { position_id = position_id })
end

local function report_files(dirs)
  local files = {}
  for _, dir in ipairs(dirs or {}) do
    local handle = vim.uv.fs_scandir(dir)
    if handle then
      while true do
        local name = vim.uv.fs_scandir_next(handle)
        if not name then
          break
        end
        if name:match("^TEST%-.*%.xml$") then
          local path = vim.fs.joinpath(dir, name)
          local stat = vim.uv.fs_stat(path)
          if stat and stat.type == "file" then
            files[path] = {
              mtime_sec = stat.mtime.sec,
              mtime_nsec = stat.mtime.nsec,
              size = stat.size,
            }
          end
        end
      end
    end
  end
  return files
end

local function report_changed(old, new)
  if not old then
    return true
  end
  return old.mtime_sec ~= new.mtime_sec or old.mtime_nsec ~= new.mtime_nsec or old.size ~= new.size
end

local function element_text(element)
  if type(element) == "string" then
    return element
  end
  if type(element) ~= "table" then
    return ""
  end
  local parts = {}
  for _, value in ipairs(element) do
    local text = element_text(value)
    if text ~= "" then
      parts[#parts + 1] = text
    end
  end
  return table.concat(parts, "\n")
end

local function append_problem(parts, label, element)
  if not element then
    return
  end
  local attr = type(element) == "table" and element._attr or {}
  local header = label
  if attr.type and attr.type ~= "" then
    header = header .. " [" .. attr.type .. "]"
  end
  if attr.message and attr.message ~= "" then
    header = header .. ": " .. attr.message
  end
  parts[#parts + 1] = header
  local text = element_text(element)
  if text ~= "" then
    parts[#parts + 1] = text
  end
end

local function collect_testcases(node, output)
  if type(node) ~= "table" then
    return
  end
  for key, child in pairs(node) do
    if key == "testcase" then
      if type(child) == "table" then
        if child._attr then
          output[#output + 1] = child
        else
          for _, value in ipairs(child) do
            if type(value) == "table" and value._attr then
              output[#output + 1] = value
            end
          end
        end
      end
    elseif key ~= "_attr" and type(child) == "table" then
      collect_testcases(child, output)
    end
  end
end

local function testcase_status(testcase)
  if testcase.failure or testcase.error then
    return "failed"
  end
  if testcase.skipped then
    return "skipped"
  end
  return "passed"
end

local function decode_control_entities(text)
  -- Cucumber's JUnit XML formatter leaves ANSI escapes double-encoded inside
  -- CDATA as e.g. "&amp#27;[32m". Restore the control bytes so Neotest's
  -- terminal output renders colors instead of entity text.
  text = text:gsub("&amp#(%d+);", function(code)
    local value = tonumber(code)
    if value and value >= 1 and value <= 255 then
      return string.char(value)
    end
    return "&amp#" .. code .. ";"
  end)
  text = text:gsub("&amp#x(%x+);", function(code)
    local value = tonumber(code, 16)
    if value and value >= 1 and value <= 255 then
      return string.char(value)
    end
    return "&amp#x" .. code .. ";"
  end)
  return text
end

local function testcase_output(testcase)
  local parts = {}
  append_problem(parts, "Failure", testcase.failure)
  append_problem(parts, "Error", testcase.error)
  if testcase.skipped then
    append_problem(parts, "Skipped", testcase.skipped)
  end
  local stdout = element_text(testcase["system-out"])
  if stdout ~= "" then
    parts[#parts + 1] = stdout
  end
  local stderr = element_text(testcase["system-err"])
  if stderr ~= "" then
    parts[#parts + 1] = stderr
  end
  return decode_control_entities(table.concat(parts, "\n\n"))
end

local function write_output(text)
  local fd, path = assert(vim.uv.fs_mkstemp(vim.fs.joinpath(vim.uv.os_tmpdir(), "nvim-cucumber-XXXXXX")))
  local ok, err = vim.uv.fs_write(fd, text)
  vim.uv.fs_close(fd)
  if not ok then
    vim.uv.fs_unlink(path)
    error(err)
  end
  output_files[path] = true
  return path
end

function M.root(dir)
  main_thread()
  local root = runner.project_root_dir(dir)
  if root and runner.has_build_marker(root) then
    return root
  end
  return nil
end

function M.filter_dir(name)
  return not ignored_dirs[name]
end

function M.is_test_file(file_path)
  if not vim.endswith(file_path, ".feature") then
    return false
  end
  main_thread()
  local root = runner.project_root(file_path)
  return root ~= nil and runner.has_build_marker(root)
end

function M.discover_positions(path)
  if nio.current_task() then
    local positions
    discovery.with(function()
      main_thread()
      positions = parse_feature(path)
    end)
    return positions
  end
  main_thread()
  return parse_feature(path)
end

function M.cancel_pending()
  local path = vim.api.nvim_buf_get_name(0)
  path = vim.uv.fs_realpath(path) or path
  local row = vim.api.nvim_win_get_cursor(0)[1] - 1
  for token in pairs(pending) do
    local range = token.position.range
    local position_path = vim.uv.fs_realpath(token.position.path) or token.position.path
    if position_path == path and (not range or (row >= range[1] and row <= range[3])) then
      token.cancelled = true
      if token.process then
        pcall(token.process.kill, token.process, 15)
      end
    end
  end
end

local function cancelled_spec()
  local output = write_output("Cucumber run cancelled")
  return {
    command = {},
    context = { cancelled = true },
    strategy = function()
      return {
        result = function()
          return 0
        end,
        output = function()
          return output
        end,
        stop = function() end,
        attach = function() end,
      }
    end,
  }
end

function M.build_spec(args)
  main_thread()
  local position = args.tree:data()
  if position.type == "dir" or not vim.endswith(position.path, ".feature") then
    return nil
  end

  local file = vim.fn.fnamemodify(position.path, ":p")
  -- Namespaces for a feature, rule or outline run their matching line range;
  -- only the file position runs everything.
  local line
  if position.type ~= "file" and position.range then
    line = position.range[1] + 1
  end
  local report_path = vim.fn.tempname() .. ".json"
  local token = { position = position }
  pending[token] = true
  local ok, spec = pcall(runner.task_spec, file, line, report_path, function(command, opts)
    if token.cancelled then
      error(token, 0)
    end
    local result = require("project.async").system(command, opts, token)
    if token.cancelled then
      error(token, 0)
    end
    return result
  end)
  pending[token] = nil
  if token.cancelled then
    return cancelled_spec()
  end
  if not ok then
    error(spec)
  end
  if not spec then
    error("Cucumber: could not build a task for " .. file)
  end
  vim.list_extend(spec.cmd, args.extra_args or {})

  local report_dirs = runner.report_dirs(file)
  return {
    command = spec.cmd,
    cwd = spec.cwd,
    env = spec.env,
    context = {
      root = spec.context.root,
      module = spec.context.module,
      report_path = report_path,
      report_dirs = report_dirs,
      snapshot = report_files(report_dirs),
    },
  }
end

function M.results(spec, result, tree)
  local context = spec.context or {}
  if context.cancelled then
    local results = {}
    for _, position in tree:iter() do
      if position.type == "test" then
        results[position.id] = { status = "skipped", output = result.output }
      end
    end
    return results
  end
  local read_ok, records, report_error = pcall(report.read, context.report_path, context)
  if not read_ok then
    records, report_error = nil, "Could not read Cucumber report: " .. tostring(records)
  end
  if context.report_path then
    vim.uv.fs_unlink(context.report_path)
  end
  local current = report_files(context.report_dirs)
  local fresh = {}
  for path, stat in pairs(current) do
    if report_changed(context.snapshot and context.snapshot[path], stat) then
      fresh[#fresh + 1] = path
    end
  end
  table.sort(fresh)

  local positions_by_name = {}
  local matched = false
  for _, position in tree:iter() do
    if position.type == "test" then
      local name = trim(position.name)
      positions_by_name[name] = positions_by_name[name] or {}
      table.insert(positions_by_name[name], position)
      matched = matched or records and records[report.key(position.path, position.range[1] + 1)] ~= nil
    end
  end
  if records and next(records) and not matched then
    report_error = "Cucumber report does not match the selected tests"
  end

  local grouped = {}
  for _, path in ipairs(records and {} or fresh) do
    local ok, content = pcall(lib.files.read, path)
    if ok then
      local parsed_ok, parsed = pcall(xml.parse, content)
      if parsed_ok and type(parsed) == "table" then
        local testcases = {}
        collect_testcases(parsed, testcases)
        for _, testcase in ipairs(testcases) do
          local reported_name = trim(testcase._attr and testcase._attr.name)
          local name = reported_name
          if not positions_by_name[name] then
            -- Older reports collapse outline examples under the bare outline
            -- name; strip the "<name> #1" suffix so they still map.
            name = reported_name:gsub("%s+#%d+[%d%.]*$", "")
          end
          if positions_by_name[name] and #positions_by_name[name] == 1 then
            local entry = grouped[name]
            if not entry then
              entry = { status = "passed", parts = {}, count = 0 }
              grouped[name] = entry
            end
            entry.count = entry.count + 1
            local status = testcase_status(testcase)
            if status == "failed" then
              entry.status = "failed"
            elseif status == "skipped" and entry.status == "passed" then
              entry.status = "skipped"
            end
            local output = testcase_output(testcase)
            if output ~= "" then
              entry.parts[#entry.parts + 1] = output
            end
          end
        end
      end
    end
  end

  local results = {}
  for name, entry in pairs(grouped) do
    if entry.count == 1 then
      local text = table.concat(entry.parts, "\n\n")
      if text == "" then
        text = "(no output)"
      end
      local output_path = write_output(text)
      for _, position in ipairs(positions_by_name[name]) do
        results[position.id] = {
          status = entry.status,
          output = output_path,
        }
      end
    end
  end

  for _, position in tree:iter() do
    if position.type == "test" then
      local entry = records and records[report.key(position.path, position.range[1] + 1)]
      if entry then
        results[position.id] = {
          status = entry.status,
          output = write_output(entry.text .. "\n\nFull process output: " .. result.output),
          short = entry.status == "failed" and entry.text or nil,
          errors = entry.status == "failed" and { { message = entry.text, line = position.range[1] } } or nil,
        }
      elseif not results[position.id] then
        local filtered = records and not report_error and result.code == 0
        local message = filtered and "Not executed (filtered by Cucumber)"
          or report_error
          or "No matching Cucumber result"
        results[position.id] = {
          status = filtered and "skipped" or "failed",
          output = result.output,
          short = message,
          errors = not filtered and { { message = message } } or nil,
        }
      end
    end
  end
  if result.code ~= 0 or report_error and records then
    local root = tree:data()
    if root.type ~= "test" then
      results[root.id] = {
        status = "failed",
        output = result.output,
        short = report_error or ("Cucumber exited with code " .. tostring(result.code)),
      }
    end
  end
  return results
end

return M
