-- Inline diagnostic virtual text is clipped at the window edge and cannot be
-- scrolled to, so long messages are unreadable. Put the current line's
-- diagnostics on their own wrapped virtual lines instead.
return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      diagnostics = {
        virtual_text = false,
        virtual_lines = { current_line = true, overflow = "wrap" },
      },
    },
  },
}
