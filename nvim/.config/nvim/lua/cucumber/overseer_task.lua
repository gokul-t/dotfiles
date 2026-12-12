local runner = require("cucumber.runner")

local M = {}

function M.build(file, line)
  file = file and file ~= "" and file or vim.api.nvim_buf_get_name(0)
  if file == "" then
    error("Cucumber: no feature file to run")
  end

  if type(line) ~= "number" or line < 1 then
    line = nil
  end

  local spec = runner.task_spec(vim.fn.fnamemodify(file, ":p"), line)
  if not spec then
    error("Cucumber: could not find a Maven or Gradle build root for " .. file)
  end

  return {
    name = spec.name,
    cmd = spec.cmd,
    cwd = spec.cwd,
    components = {
      "default",
      { "open_output", on_start = "always", direction = "dock", focus = false },
    },
  }
end

return M
