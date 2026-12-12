-- Cucumber-JVM language support: Gherkin treesitter and cucumber-language-server.

local runner = require("cucumber.runner")

-- The language server indexes glue and feature files relative to its root.
-- The leading **/ is what makes multi-module projects work: the default
-- patterns (src/test/**) only match a repository with a single top-level module.
local cucumber_settings = {
  features = {
    "**/src/test/**/*.feature",
    "**/features/**/*.feature",
  },
  glue = {
    "**/src/test/**/*.java",
    "**/src/testFixtures/**/*.java",
    "**/src/test/**/*.kt",
    "**/src/test/**/*.scala",
  },
  -- Required when pushing settings for a reindex; 2.0.0 reads it directly.
  parameterTypes = {},
}

-- The server does not watch glue sources, so new Java step definitions are only
-- visible after a restart. Push the configuration again to trigger a reindex.
local reindex_timer = vim.uv.new_timer()
local function schedule_reindex()
  reindex_timer:stop()
  reindex_timer:start(
    1500,
    0,
    vim.schedule_wrap(function()
      for _, client in ipairs(vim.lsp.get_clients({ name = "cucumber_language_server" })) do
        -- The server passes the notification payload straight to its reindex
        -- routine, so it needs the raw settings. This differs from the
        -- initialize settings, which Neovim nests under the "cucumber" section.
        client:notify("workspace/didChangeConfiguration", { settings = cucumber_settings })
      end
    end)
  )
end

vim.api.nvim_create_autocmd("BufWritePost", {
  group = vim.api.nvim_create_augroup("UserCucumberReindex", { clear = true }),
  pattern = { "*.java", "*.kt", "*.scala" },
  callback = schedule_reindex,
})

-- nvim-treesitter does not ship a gherkin parser. Register the grammar
-- explicitly and install its queries alongside the compiled parser.
-- nvim-treesitter clears its parser table before every install, so the
-- registration must also run from the User TSUpdate hook it fires afterwards.
local function register_gherkin()
  require("nvim-treesitter.parsers").gherkin = {
    install_info = {
      url = "https://github.com/binhtddev/tree-sitter-gherkin",
      revision = "6bd665dd7d4159c63c0b7a9f69d784f3315328c1",
      queries = "queries/gherkin",
    },
    tier = 2,
  }
  vim.treesitter.language.register("gherkin", { "cucumber", "gherkin" })
end

vim.api.nvim_create_autocmd("User", {
  group = vim.api.nvim_create_augroup("UserGherkinParser", { clear = true }),
  pattern = "TSUpdate",
  callback = register_gherkin,
})

return {
  {
    "nvim-treesitter/nvim-treesitter",
    opts = function(_, opts)
      register_gherkin()

      opts.ensure_installed = opts.ensure_installed or {}
      if not vim.tbl_contains(opts.ensure_installed, "gherkin") then
        table.insert(opts.ensure_installed, "gherkin")
      end

      return opts
    end,
  },

  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        cucumber_language_server = {
          filetypes = { "cucumber", "gherkin" },
          root_dir = function(bufnr, on_dir)
            local file = vim.api.nvim_buf_get_name(bufnr)
            if file == "" then
              return
            end
            local root = runner.project_root(file)
            if root then
              on_dir(root)
            end
          end,
          settings = {
            cucumber = cucumber_settings,
          },
        },
      },
    },
  },
}
