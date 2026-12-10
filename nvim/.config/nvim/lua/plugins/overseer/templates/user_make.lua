return {
  name = "Make",
  builder = function()
    return {
      cmd = { "make" },
      components = { { "on_output_quickfix", open = true }, "default" },
    }
  end,
  condition = {
    has_makefile = true,
  },
}