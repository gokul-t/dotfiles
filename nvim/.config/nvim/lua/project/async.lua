local M = {}

local system = require("nio").wrap(function(command, opts, token, callback)
  local process
  local ok, err = pcall(
    vim.system,
    command,
    opts,
    vim.schedule_wrap(function(result)
      if token and token.process == process then
        token.process = nil
      end
      callback(result)
    end)
  )
  if not ok then
    vim.schedule(function()
      callback({ code = -1, stdout = "", stderr = tostring(err) })
    end)
  elseif token then
    process = err
    token.process = process
  end
end, 4)

function M.system(command, opts, token)
  return system(command, opts, token)
end

return M
