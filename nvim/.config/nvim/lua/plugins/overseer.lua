return {
  {
    "stevearc/overseer.nvim",
    opts = {
      dap = true,
    },
    keys = {
      { "<leader>ow", "<cmd>OverseerToggle<cr>", desc = "Task list" },
    },
    config = function(_, opts)
      local overseer = require("overseer")
      overseer.setup(opts)
      for _, module in ipairs({ "npm", "cargo", "make" }) do
        overseer.add_template_hook({ module = "^" .. module .. "$" }, function(task, util)
          util.add_component(task, { "open_output", on_start = "always", direction = "dock" })
        end)
      end
    end,
  },
}
