local generated_excludes = {
  "**/.git/**",
  "**/node_modules/**",
  "**/.gradle/**",
  "**/target/**",
  "**/build/**",
  "**/out/**",
  "**/dist/**",
  "**/*.class",
}

return {
  "folke/snacks.nvim",
  ---@type snacks.Config
  opts = {
    explorer = {},
    picker = {
      sources = {
        files = {
          hidden = true,
          exclude = generated_excludes,
        },
        explorer = {
          hidden = true,
          exclude = generated_excludes,
        },
      },
    },
  },
}
