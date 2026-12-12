local java_project = require("java.project")

local function standalone_task()
  return {
    name = "Java Source File",
    desc = "Run the current source file directly without the project classpath",
    condition = { filetype = { "java" } },
    builder = function()
      local file = vim.fn.expand("%:p")
      local root = java_project.root(file)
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

return standalone_task()
