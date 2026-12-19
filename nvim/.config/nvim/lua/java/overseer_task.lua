local java_project = require("java.project")

local M = {}

local function command_def(context, task)
  local result = {
    cmd = { context.cmd },
    args = task,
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
          desc = context.name .. " arguments (quotes supported; no shell expansion)",
        },
      }
    end,
    builder = function(params)
      local task = vim.trim(params.task or "")
      if task == "" then
        error("No " .. context.name .. " task specified")
      end

      local args, word, quote, escape, started = {}, "", nil, false, false
      for char in task:gmatch(".") do
        if escape then
          word, escape = word .. char, false
        elseif char == "\\" and quote ~= "'" then
          escape, started = true, true
        elseif quote then
          if char == quote then
            quote = nil
          else
            word = word .. char
          end
        elseif char == "'" or char == '"' then
          quote, started = char, true
        elseif char:match("%s") then
          if started then
            args[#args + 1], word, started = word, "", false
          end
        else
          word, started = word .. char, true
        end
      end
      if quote or escape then
        error("Unterminated quote or escape in " .. context.name .. " arguments")
      end
      if started then
        args[#args + 1] = word
      end
      return command_def(context, args)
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
