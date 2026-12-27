-- <C-[> and <Esc> share a byte, but the kitty keyboard protocol reports them
-- separately. TUIs should treat both the same; plain shells use <C-[> to exit
-- terminal mode.
local shell_commands = {
  bash = true,
  zsh = true,
  fish = true,
  sh = true,
  dash = true,
  ksh = true,
  nu = true,
}

local function executable(cmd)
  local exe
  if type(cmd) == "table" then
    exe = cmd[1]
  elseif type(cmd) == "string" then
    exe = cmd:match("^%S+")
  end
  local base = exe and vim.fs.basename(exe)
  return base ~= "" and base or nil
end

vim.api.nvim_create_autocmd("TermOpen", {
  group = vim.api.nvim_create_augroup("UserTerminalKeys", { clear = true }),
  callback = function(ev)
    local ok, snacks = pcall(vim.api.nvim_buf_get_var, ev.buf, "snacks_terminal")
    local cmd = ok and type(snacks) == "table" and snacks.cmd or nil
    local name = executable(cmd)

    if not name then
      -- term://<cwd>//<pid>:<executable>
      name = executable(vim.api.nvim_buf_get_name(ev.buf):match("//%d+:(.+)$"))
    end

    local is_shell = not name or shell_commands[name] == true

    if is_shell then
      vim.keymap.set("t", "<C-[>", "<C-\\><C-n>", { buffer = ev.buf, desc = "Exit terminal mode" })
    else
      vim.keymap.set("t", "<C-[>", "<Esc>", { buffer = ev.buf, desc = "Send Esc to TUI" })
    end
  end,
})
vim.keymap.set("x", "<leader>P", [["_dP]], {
  desc = "Delete and paste without overwriting the default register",
})
-- Run the motion and centering in one call so snacks.scroll animates to the
-- final centered view.
local function move_and_center(motion, center)
  local count = vim.v.count > 0 and vim.v.count or ""
  vim.cmd("normal! " .. count .. motion .. center)
end

vim.keymap.set("n", "<C-d>", function()
  move_and_center(vim.api.nvim_replace_termcodes("<C-d>", true, false, true), "zz")
end, { desc = "move down 1/2 screen and center" })
vim.keymap.set("n", "<C-u>", function()
  move_and_center(vim.api.nvim_replace_termcodes("<C-u>", true, false, true), "zz")
end, { desc = "move up 1/2 screen and center" })
vim.keymap.set("n", "n", function()
  move_and_center("n", "zzzv")
end, { desc = "next and center" })
vim.keymap.set("n", "N", function()
  move_and_center("N", "zzzv")
end, { desc = "previous and center" })

for _, pair in ipairs({ "()", "{}", "[]", "''", '""', "``" }) do
  local opening = pair:sub(1, 1)
  vim.keymap.set("i", opening, pair .. "<Esc>hli", {
    noremap = true,
    desc = "Insert " .. pair .. " and place the cursor between",
  })
end
