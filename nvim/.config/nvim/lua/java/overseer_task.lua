local java_project = require("java.project")

local M = {}

local function command_def(context, task)
  local result = {
    cmd = { context.cmd },
    args = vim.split(task, "%s+", { trimempty = true }),
    cwd = context.root,
    components = { { "open_output", on_start = "always", direction = "dock" }, "default" },
  }
  result.env = java_project.task_env(context.root)
  return result
end

local function action_task(context, action)
  return {
    name = context.name .. ": " .. action.label,
    desc = action.desc,
    condition = { filetype = { "java" } },
    builder = function()
      return command_def(context, action.task)
    end,
  }
end

local function custom_task(context)
  return {
    name = context.name .. ": custom task",
    desc = "Run any " .. context.name .. " task or arguments",
    condition = { filetype = { "java" } },
    params = function()
      return {
        task = {
          type = "string",
          desc = context.name .. " task to run",
        },
      }
    end,
    builder = function(params)
      local task = vim.trim(params.task or "")
      if task == "" then
        error("No " .. context.name .. " task specified")
      end

      return command_def(context, task)
    end,
  }
end

function M.tasks(context)
  local tasks = {}
  for _, action in ipairs(context.actions or {}) do
    tasks[#tasks + 1] = action_task(context, action)
  end
  tasks[#tasks + 1] = custom_task(context)
  return tasks
end

return M
