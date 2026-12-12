local task_builder = require("cucumber.overseer_task")

return {
  name = "Cucumber feature",
  desc = "Run a Cucumber feature with Maven or Gradle",
  condition = { filetype = { "cucumber", "gherkin" } },
  params = {
    feature = {
      type = "string",
      desc = "Feature file (defaults to the current buffer)",
      optional = true,
    },
  },
  builder = function(params)
    return task_builder.build(params.feature)
  end,
}
