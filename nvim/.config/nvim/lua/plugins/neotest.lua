return {
  {
    "nvim-neotest/neotest",
    optional = true,
    dependencies = {
      "rcasia/neotest-java",
    },
    keys = {
      {
        "<leader>tS",
        function()
          require("cucumber.neotest_adapter").cancel_pending()
          require("neotest").run.stop()
        end,
        desc = "Stop (Neotest)",
      },
    },
    opts = function(_, opts)
      opts.adapters = opts.adapters or {}
      opts.adapters["neotest-java"] = nil
      table.insert(opts.adapters, "java.neotest_adapter")
      table.insert(opts.adapters, "cucumber.neotest_adapter")
      return opts
    end,
  },
}
