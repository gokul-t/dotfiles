local java_project = require("java.project")
local java_task = require("java.overseer_task")

return {
  name = "user.java_gradle_task",
  generator = function(opts)
    if vim.bo.filetype ~= "java" then
      return {}
    end
    local context = java_project.gradle_context(opts.dir)
    return context and { java_task.build(context) } or {}
  end,
}
