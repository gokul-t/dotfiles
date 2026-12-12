local java_project = require("java.project")

local function standalone_task()
  return {
    name = "Java Run",
    condition = { filetype = { "java" } },
    builder = function()
      local file = vim.fn.expand("%:p")
      local root = java_project.root(file)
      if root and java_project.build_tool(root) then
        error("Use the Java project task for Maven or Gradle projects")
      end

      local cmd = java_project.java_executable(root)
      if not cmd then
        error("No Java runtime found")
      end

      return {
        cmd = { cmd, file },
        cwd = vim.fn.expand("%:p:h"),
        components = { { "open_output", on_start = "always", direction = "dock" }, "default" },
      }
    end,
  }
end

local function project_task(root, tool)
  return {
    name = tool.name .. " Java Project Task",
    condition = { filetype = { "java" } },
    params = function()
      return {
        task = {
          type = "string",
          desc = tool.name .. " task to run",
          default = tool.default_task,
        },
      }
    end,
    builder = function(params)
      local task = vim.trim(params.task or "")
      if task == "" then
        error("No " .. tool.name .. " task specified")
      end

      local result = {
        cmd = { tool.cmd },
        args = vim.split(task, "%s+", { trimempty = true }),
        cwd = root,
        components = { { "open_output", on_start = "always", direction = "dock" }, "default" },
      }
      result.env = java_project.task_env(root)
      return result
    end,
  }
end

return {
  name = "user.java",
  generator = function(opts)
    if vim.bo.filetype ~= "java" then
      return {}
    end

    local root = java_project.root(opts.dir)
    local tool = java_project.build_tool(root)
    if tool then
      return { project_task(root, tool) }
    end
    return { standalone_task() }
  end,
}
