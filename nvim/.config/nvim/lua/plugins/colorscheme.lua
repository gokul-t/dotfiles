return {
  {
    "catppuccin/nvim",
    name = "catppuccin",
    priority = 1000,
    opts = {
      flavour = "mocha",
      transparent_background = true,
      float = {
        transparent = true,
        solid = false,
      },
      auto_integrations = true,
      -- Catppuccin's default Visual block is surface1, which nearly disappears
      -- against the dark background and gets blended further by Ghostty's
      -- background-opacity-cells. Use the same opaque accent block as the
      -- terminal's selection so it stays readable in fullscreen and windowed
      -- modes alike.
      custom_highlights = function(colors)
        return {
          Visual = { bg = colors.blue, fg = colors.base },
          VisualNOS = { bg = colors.blue, fg = colors.base },
        }
      end,
    },
  },

  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = "catppuccin-mocha",
    },
  },
}
