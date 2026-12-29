local wezterm = require 'wezterm'
local act = wezterm.action
local config = wezterm.config_builder()

-- Replace 'Ubuntu' with your exact distro name from `wsl -l -v`
config.default_domain = 'WSL:Ubuntu'
config.wsl_domains = {
  {
    name = 'WSL:Ubuntu',
    distribution = 'Ubuntu',
    default_prog = {
      'zsh',
      '-l',
      '-c',
      'tmux attach-session || sesh connect "Notes 📓"; exec zsh -l',
    },
  },
}
config.font = wezterm.font('MesloLGL Nerd Font') -- or 'MesloLGS Nerd Font'
config.font_size = 16.0
config.color_scheme = 'Catppuccin Mocha'
config.window_background_opacity = 0.8
config.text_background_opacity = 0.8
config.win32_system_backdrop = 'Acrylic'
config.hide_mouse_cursor_when_typing = true
config.colors = {
  selection_bg = '#89b4fa',
  selection_fg = '#1e1e2e',
}

config.keys = {
  { key = 'x', mods = 'CTRL|SHIFT', action = act.CloseCurrentPane { confirm = false } },
  { key = '[', mods = 'CTRL', action = act.SendString '\x1b' },
  { key = 'u', mods = 'CTRL|ALT', action = act.SendKey { key = 'PageUp' } },
  { key = 'd', mods = 'CTRL|ALT', action = act.SendKey { key = 'PageDown' } },
  {
    key = 'f',
    mods = 'CTRL|ALT',
    action = act.Multiple {
      act.ToggleFullScreen,
      act.SendString '\x02C',
    },
  },
}

local mux = wezterm.mux
wezterm.on('gui-startup', function(cmd)
  local _, _, window = mux.spawn_window(cmd or {})
  window:gui_window():maximize()
end)

return config