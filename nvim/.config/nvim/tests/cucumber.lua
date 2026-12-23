-- Run with: nvim --headless -u NONE -l nvim/.config/nvim/tests/cucumber.lua
local config = vim.fs.dirname(vim.fs.dirname(debug.getinfo(1, "S").source:sub(2)))
vim.opt.rtp:prepend(vim.fs.abspath(config))
for _, plugin in ipairs({ "neotest", "nvim-nio", "plenary.nvim", "nvim-treesitter" }) do
  local path = vim.fs.joinpath(vim.fn.stdpath("data"), "lazy", plugin)
  assert(vim.uv.fs_stat(path), "Missing test dependency: " .. path)
  vim.opt.rtp:append(path)
end

local rg = vim.fn.exepath("rg")
assert(rg ~= "", "These tests require ripgrep")
local temp = vim.fn.tempname()
local old_path, old_java_home = vim.env.PATH, vim.env.JAVA_HOME
local function write(path, lines, executable)
  vim.fn.mkdir(vim.fs.dirname(path), "p")
  vim.fn.writefile(lines, path)
  if executable then
    assert(vim.uv.fs_chmod(path, 493))
  end
end
local function exists(path)
  return vim.uv.fs_stat(path) ~= nil
end
local function contains(list, value)
  return vim.tbl_contains(list, value)
end
local function wait_for(fn, message, timeout)
  assert(vim.wait(timeout or 10000, fn, 10), message)
end
local function async(fn)
  local done, result, failure = false
  require("nio").run(fn, function(ok, value)
    if ok then
      result = value
    else
      failure = value
    end
    done = true
  end)
  wait_for(function()
    return done
  end, "Async task did not finish")
  assert(not failure, failure)
  return result
end

local function run()
  local bin = temp .. "/bin"
  local jdk = temp .. "/jdk"
  local fallback = temp .. "/fallback-jdk"
  local markers = temp .. "/markers"
  vim.fn.mkdir(markers, "p")
  write(jdk .. "/bin/java", { "#!/bin/sh", "exit 0" }, true)
  write(jdk .. "/bin/javac", { "#!/bin/sh", "exit 0" }, true)
  write(fallback .. "/bin/java", { "#!/bin/sh", "exit 0" }, true)
  write(fallback .. "/bin/javac", { "#!/bin/sh", "exit 0" }, true)
  write(bin .. "/rg", {
    "#!/bin/sh",
    "touch " .. vim.fn.shellescape(markers .. "/rg-start"),
    "/bin/sleep 0.3",
    "touch " .. vim.fn.shellescape(markers .. "/rg-end"),
    "exec " .. vim.fn.shellescape(rg) .. ' "$@"',
  }, true)
  write(bin .. "/mise", {
    "#!/bin/sh",
    "touch " .. vim.fn.shellescape(markers .. "/mise-start"),
    "/bin/sleep 0.3",
    "touch " .. vim.fn.shellescape(markers .. "/mise-end"),
    "printf '%s\\n' " .. vim.fn.shellescape(jdk),
  }, true)
  for _, name in ipairs({ "mvn", "gradle" }) do
    write(bin .. "/" .. name, {
      "#!/bin/sh",
      "printf '%s\\n' \"$@\" > " .. vim.fn.shellescape(markers .. "/" .. name .. "-args"),
    }, true)
  end
  vim.env.PATH = bin .. ":" .. old_path
  vim.env.JAVA_HOME = fallback

  local function fixture(tool)
    local root = temp .. "/" .. tool
    write(root .. (tool == "maven" and "/pom.xml" or "/build.gradle"), { "" })
    write(root .. "/src/test/java/example/RunCucumberTest.java", {
      "package example;",
      "@RunWith(Cucumber.class)",
      "class RunCucumberTest {}",
    })
    local lines = { "Feature: Long feature" }
    for i = 1, 40 do
      vim.list_extend(lines, { "  Scenario: Test " .. i, "    Given a step" })
    end
    vim.list_extend(lines, {
      "  Scenario Outline: Outline",
      "    Given a <value>",
      "    Examples:",
      "      | value |",
      "      | one   |",
      "      | two   |",
    })
    local feature = root .. "/src/test/resources/features/long.feature"
    write(feature, lines)
    return root, feature
  end

  local maven, feature = fixture("maven")
  local gradle, gradle_feature = fixture("gradle")
  vim.cmd.cd(maven)
  vim.cmd.edit(feature)

  local adapter = require("cucumber.neotest_adapter")
  local localized_feature = temp .. "/localized.feature"
  write(localized_feature, {
    "# language: fr",
    "Fonctionnalité: Connexion",
    "  Règle: accès",
    "    Scénario: utilisateur connu",
    "      Soit un utilisateur",
    "    Plan du scénario: utilisateur <état>",
    "      Étant donné un utilisateur <état>",
    "      Exemples:",
    "        | état |",
    "        | actif |",
    "        | bloqué |",
  })
  local localized_tree = adapter.discover_positions(localized_feature)
  local localized_tests = {}
  for _, position in localized_tree:iter() do
    if position.type == "test" then
      localized_tests[#localized_tests + 1] = position.name
    end
  end
  assert(
    vim.deep_equal(localized_tests, { "utilisateur connu", "utilisateur <état> #1", "utilisateur <état> #2" }),
    "French feature/scenario/outline discovery failed"
  )

  local build_spec, parse_results = adapter.build_spec, adapter.results
  local completed, test_results, test_positions, captured_spec
  adapter.build_spec = function(args)
    local spec = build_spec(args)
    if spec and not captured_spec then
      captured_spec = spec
      test_positions = {}
      local elements = {}
      for _, position in args.tree:iter() do
        if position.type == "test" then
          test_positions[#test_positions + 1] = position
          elements[#elements + 1] = {
            type = "scenario",
            line = position.range[1] + 1,
            steps = { { name = position.name, result = { status = "passed" } } },
          }
        end
      end
      write(spec.context.report_path, { vim.json.encode({ { uri = feature, elements = elements } }) })
    end
    return spec
  end
  adapter.results = function(...)
    test_results = parse_results(...)
    completed = true
    return test_results
  end

  require("neotest").setup({ adapters = { adapter }, discovery = { concurrent = 1 } })
  local seen = { rg = false, mise = false }
  local timer = vim.uv.new_timer()
  timer:start(
    10,
    10,
    vim.schedule_wrap(function()
      for _, name in ipairs({ "rg", "mise" }) do
        if exists(markers .. "/" .. name .. "-start") and not exists(markers .. "/" .. name .. "-end") then
          seen[name] = true
        end
      end
    end)
  )
  require("neotest").run.run(feature)
  wait_for(function()
    return completed
  end, "Neotest run did not finish")
  timer:stop()
  timer:close()
  assert(seen.rg and seen.mise, "Editor did not remain responsive during both subprocesses")
  assert(#test_positions == 42, "Expected 40 scenarios and two example rows")
  for _, position in ipairs(test_positions) do
    assert(test_results[position.id] and test_results[position.id].status == "passed", position.name)
  end
  assert(captured_spec.env.JAVA_HOME == jdk, "Project JDK was not selected")
  local maven_args = vim.fn.readfile(markers .. "/mvn-args")
  assert(contains(maven_args, "-Dtest=example.RunCucumberTest"), "Maven runner missing")
  assert(contains(maven_args, "-Dcucumber.features=" .. feature), "Maven feature filter missing")

  vim.uv.fs_unlink(markers .. "/mvn-args")
  vim.uv.fs_unlink(markers .. "/rg-start")
  write(bin .. "/rg", {
    "#!/bin/sh",
    "touch " .. vim.fn.shellescape(markers .. "/rg-start"),
    "exec /bin/sleep 5",
  }, true)
  completed = false
  require("neotest").run.run(feature)
  wait_for(function()
    return exists(markers .. "/rg-start")
  end, "Runner discovery did not start")
  require("plugins.neotest")[1].keys[1][2]()
  wait_for(function()
    return completed
  end, "Cancelled run did not finish")
  assert(not exists(markers .. "/mvn-args"), "Cancelled run launched Maven")
  for _, position in ipairs(test_positions) do
    assert(test_results[position.id] and test_results[position.id].status == "skipped", position.name)
  end
  write(bin .. "/rg", { "#!/bin/sh", "exec " .. vim.fn.shellescape(rg) .. ' "$@"' }, true)

  require("java.project").refresh()
  vim.uv.fs_unlink(markers .. "/mise-start")
  write(bin .. "/mise", {
    "#!/bin/sh",
    "touch " .. vim.fn.shellescape(markers .. "/mise-start"),
    "exec /bin/sleep 5",
  }, true)
  completed = false
  require("neotest").run.run(feature)
  wait_for(function()
    return exists(markers .. "/mise-start")
  end, "JDK discovery did not start")
  require("plugins.neotest")[1].keys[1][2]()
  wait_for(function()
    return completed
  end, "Run cancelled during JDK discovery did not finish")
  assert(not exists(markers .. "/mvn-args"), "Run cancelled during JDK discovery launched Maven")
  for _, position in ipairs(test_positions) do
    assert(test_results[position.id] and test_results[position.id].status == "skipped", position.name)
  end

  write(bin .. "/mise", { "#!/bin/sh", "printf '%s\\n' " .. vim.fn.shellescape(jdk) }, true)
  completed, captured_spec = false, nil
  require("neotest").run.run(feature)
  wait_for(function()
    return completed
  end, "Run after cancellation did not finish")
  assert(exists(markers .. "/mvn-args"), "Run after cancellation did not launch Maven")
  assert(captured_spec.env.JAVA_HOME == jdk, "Cancelled JDK discovery polluted the cache")
  for _, position in ipairs(test_positions) do
    assert(test_results[position.id] and test_results[position.id].status == "passed", position.name)
  end

  local runner = require("cucumber.runner")
  local run_process = require("project.async").system
  local spec = async(function()
    return runner.task_spec(gradle_feature, 2, temp .. "/report.json", run_process)
  end)
  assert(spec.cwd == gradle)
  assert(spec.env.JAVA_HOME == jdk)
  assert(contains(spec.cmd, "--tests") and contains(spec.cmd, "example.RunCucumberTest"))
  assert(contains(spec.cmd, "-Dcucumber.features=" .. gradle_feature .. ":2"))

  vim.g.cucumber_test_class = "example.Override"
  spec = async(function()
    return runner.task_spec(gradle_feature, nil, nil, run_process)
  end)
  vim.g.cucumber_test_class = nil
  assert(contains(spec.cmd, "example.Override"), "Runner override not honored")

  vim.uv.fs_unlink(gradle .. "/src/test/java/example/RunCucumberTest.java")
  spec = async(function()
    return runner.task_spec(gradle_feature, nil, nil, run_process)
  end)
  assert(not contains(spec.cmd, "--tests"), "Missing runner should fall back to module test task")

  local java_project = require("java.project")
  local original_glob = vim.fn.glob
  local jre = temp .. "/jre"
  write(jre .. "/bin/java", { "#!/bin/sh", "exit 0" }, true)
  vim.env.PATH, vim.env.JAVA_HOME = jre .. "/bin", nil
  vim.fn.glob = function(pattern, ...)
    if pattern == "/usr/lib/jvm/*" then
      return { jdk }
    end
    return {}
  end
  java_project.refresh()
  local jre_task_env = java_project.task_env()
  assert(jre_task_env and jre_task_env.JAVA_HOME == jdk, "Discovered JDK was ignored because PATH contains a JRE")
  vim.fn.glob = original_glob
  vim.env.PATH, vim.env.JAVA_HOME = bin .. ":" .. old_path, fallback
  java_project.refresh()
  local lookups, first_done = 0, false
  require("nio").run(function()
    java_project.task_env(maven, function()
      lookups = lookups + 1
      require("nio").sleep(100)
      return { code = 0, stdout = jdk }
    end)
    first_done = true
  end)
  java_project.refresh()
  wait_for(function()
    return first_done
  end, "In-flight JDK lookup did not finish")
  async(function()
    return java_project.task_env(maven, function()
      lookups = lookups + 1
      return { code = 0, stdout = jdk }
    end)
  end)
  assert(lookups == 2, "Refresh allowed an in-flight lookup to repopulate the JDK cache")

  java_project.refresh()
  local finished = 0
  for _, delay in ipairs({ 100, 20 }) do
    require("nio").run(function()
      java_project.task_env(maven, function()
        require("nio").sleep(delay)
        return delay == 20 and { code = 0, stdout = jdk } or { code = 1 }
      end)
      finished = finished + 1
    end)
  end
  wait_for(function()
    return finished == 2
  end, "Concurrent JDK lookups did not finish")
  local cached = async(function()
    return java_project.task_env(maven, function()
      error("Concurrent JDK selection was not cached")
    end)
  end)
  assert(cached.JAVA_HOME == jdk, "An older JDK lookup overwrote a newer result")

  require("java.project").refresh()
  write(bin .. "/mise", { "#!/bin/sh", "exec /bin/sleep 5" }, true)
  local before = vim.uv.hrtime()
  spec = async(function()
    return runner.task_spec(gradle_feature, nil, nil, run_process)
  end)
  local elapsed = (vim.uv.hrtime() - before) / 1e6
  assert(elapsed >= 2800 and elapsed < 4800, "JDK lookup timeout was not enforced")
  assert(spec.env.JAVA_HOME == fallback, "JDK timeout did not use existing fallback")
  print("Cucumber async startup tests passed")
end

local ok, err = xpcall(run, debug.traceback)
vim.env.PATH, vim.env.JAVA_HOME = old_path, old_java_home
vim.g.cucumber_test_class = nil
if exists(temp) then
  vim.fn.delete(temp, "rf")
end
if not ok then
  io.stderr:write(err .. "\n")
  vim.cmd.cquit()
end
