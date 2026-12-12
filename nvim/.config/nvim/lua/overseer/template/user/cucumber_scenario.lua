local task_builder = require("cucumber.overseer_task")

return {
  name = "Cucumber scenario",
  desc = "Run the scenario at the current cursor line",
  condition = { filetype = { "cucumber", "gherkin" } },
  params = function()
    return {
      feature = {
        type = "string",
        desc = "Feature file (defaults to the current buffer)",
        optional = true,
      },
      line = {
        type = "number",
        desc = "Scenario or step line",
        default = vim.api.nvim_win_get_cursor(0)[1],
      },
    }
  end,
  builder = function(params)
    return task_builder.build(params.feature, params.line)
  end,
}
