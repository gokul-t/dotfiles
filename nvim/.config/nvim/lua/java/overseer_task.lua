local java_project = require("java.project")

local M = {}

function M.build(context)
  local name = context.name .. " Project Task"
  local desc = "Run a task using the project build tool"
  if context.configured_application then
    name = context.name .. " Configured Application"
    desc = "Run the Gradle application.mainClass, which may differ from the current file"
  elseif context.name == "Maven" then
    desc = "Run Maven goals with the project wrapper; Maven has no standard application run goal"
  end

  return {
    name = name,
    desc = desc,
    condition = { filetype = { "java" } },
    params = function()
      return {
        task = {
          type = "string",
          desc = context.name .. " task to run",
          default = context.default_task,
        },
      }
    end,
    builder = function(params)
      local task = vim.trim(params.task or "")
      if task == "" then
        error("No " .. context.name .. " task specified")
      end

      local result = {
        cmd = { context.cmd },
        args = vim.split(task, "%s+", { trimempty = true }),
        cwd = context.root,
        components = { { "open_output", on_start = "always", direction = "dock" }, "default" },
      }
      result.env = java_project.task_env(context.root)
      return result
    end,
  }
end

return M
