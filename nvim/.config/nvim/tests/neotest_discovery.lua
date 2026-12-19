-- Run with: nvim --headless -u NONE -l nvim/.config/nvim/tests/neotest_discovery.lua
local config = vim.fs.dirname(vim.fs.dirname(debug.getinfo(1, "S").source:sub(2)))
vim.opt.rtp:prepend(vim.fs.abspath(config))
for _, plugin in ipairs({ "neotest", "nvim-nio", "plenary.nvim" }) do
  local path = vim.fs.joinpath(vim.fn.stdpath("data"), "lazy", plugin)
  assert(vim.uv.fs_stat(path), "Missing test dependency: " .. path)
  vim.opt.rtp:append(path)
end

local calls = {}
local java = {
  name = "neotest-java",
  is_test_file = function(path)
    calls[#calls + 1] = path
    return vim.endswith(path, "ExampleTest.java")
  end,
}
package.loaded["neotest-java"] = java
local adapter = require("java.neotest_adapter")
local opts = require("plugins.neotest")[1].opts(nil, { adapters = { ["neotest-python"] = {} } })
assert(opts.adapters["neotest-python"] ~= nil)
assert(vim.tbl_contains(opts.adapters, "java.neotest_adapter"))
assert(vim.tbl_contains(opts.adapters, "cucumber.neotest_adapter"))
assert(opts.adapters["neotest-java"] == nil)
assert(adapter.name == java.name)

local paths = {}
for i = 1, 20000 do
  paths[#paths + 1] = "/project/src/test/resources/features/resources/payload" .. i .. ".json"
end
paths[#paths + 1] = "/project/src/test/resources/features/ExampleTest.feature"
paths[#paths + 1] = "/project/src/test/resources/features/ExampleTest.json"
paths[#paths + 1] = "/project/src/test/java/ExampleTest.java"
paths[#paths + 1] = "/project/src/test/java/Other.java"
local found = require("neotest.lib.func_util").filter_list(adapter.is_test_file, paths)
assert(#calls == 2, "Non-Java files reached the Java test checker")
assert(#found == 1 and found[1] == paths[#paths - 1], "Java test selection changed")

local cucumber = require("cucumber.neotest_adapter")
local runner = require("cucumber.runner")
local positions = require("neotest.lib").positions
local original_root, original_marker = runner.project_root, runner.has_build_marker
local original_parse = positions.parse_tree
local feature = vim.fn.tempname() .. ".feature"
local tree_root = vim.fn.tempname()
local nested = tree_root .. "/features/e2e/DIR/resources/GEDC/nested.feature"
vim.fn.writefile({ "Feature: Example", "  Scenario: Test", "    Given a step" }, feature)
vim.fn.mkdir(vim.fs.dirname(nested), "p")
vim.fn.writefile({ "Feature: Nested", "  Scenario: Test" }, nested)

local function slow()
  local until_time = vim.uv.hrtime() + 1000000
  while vim.uv.hrtime() < until_time do
  end
end

local function check_yields(fn, concurrent)
  local done, ticked, failure = false, false
  vim.defer_fn(function()
    ticked = not done
  end, 10)
  require("nio").run(function()
    if concurrent then
      local workers = {}
      for _ = 1, 100 do
        workers[#workers + 1] = fn
      end
      require("nio").gather(workers)
    else
      for _ = 1, 100 do
        fn()
      end
    end
  end, function(ok, err)
    failure = not ok and err or nil
    done = true
  end)
  assert(
    vim.wait(5000, function()
      return done
    end, 10),
    "Discovery did not finish"
  )
  assert(not failure, failure)
  assert(ticked, "Discovery blocked the editor between feature files")
end

local ok, err = xpcall(function()
  local found_nested, scan_done, scan_error = false, false
  require("nio").run(function()
    local files = require("neotest.lib").files.find(tree_root, { filter_dir = cucumber.filter_dir })
    found_nested = vim.tbl_contains(files, nested)
  end, function(success, result)
    scan_error = not success and result or nil
    scan_done = true
  end)
  assert(
    vim.wait(5000, function()
      return scan_done
    end, 10),
    "Nested feature scan did not finish"
  )
  assert(not scan_error, scan_error)
  assert(found_nested, "A feature inside a resources directory was excluded")

  runner.project_root = function()
    slow()
    return "/project"
  end
  runner.has_build_marker = function()
    return true
  end
  check_yields(function()
    assert(cucumber.is_test_file(feature))
  end)
  positions.parse_tree = function(...)
    slow()
    return original_parse(...)
  end
  check_yields(function()
    assert(cucumber.discover_positions(feature))
  end, true)
end, debug.traceback)
runner.project_root, runner.has_build_marker = original_root, original_marker
positions.parse_tree = original_parse
vim.uv.fs_unlink(feature)
vim.fn.delete(tree_root, "rf")
assert(ok, err)
print("Neotest discovery tests passed")
