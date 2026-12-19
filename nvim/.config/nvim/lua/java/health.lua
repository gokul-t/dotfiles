local M = {}

local function source_buffer()
  local buf = vim.api.nvim_get_current_buf()
  if vim.api.nvim_buf_get_name(buf):match("^health://") then
    buf = vim.fn.bufnr("#")
  end
  return buf ~= -1 and vim.api.nvim_buf_is_valid(buf) and buf or nil
end

local function launcher(cmd)
  if type(cmd) ~= "table" then
    return nil
  end
  for i, arg in ipairs(cmd) do
    if arg == "--java-executable" then
      return cmd[i + 1]
    elseif type(arg) == "string" and arg:match("^%-%-java%-executable=") then
      return arg:match("^%-%-java%-executable=(.+)$")
    end
  end
  local executable = cmd[1]
  if type(executable) == "string" then
    local name = vim.fs.basename(executable)
    if name == "java" or name == "java.exe" then
      return executable
    end
  end
end

local function check_client(buf)
  local clients = buf and vim.lsp.get_clients({ bufnr = buf, name = "jdtls" }) or {}
  if #clients == 0 then
    vim.health.warn("No JDTLS client attached to the source buffer")
    return
  end
  for _, client in ipairs(clients) do
    local config = client.config or {}
    vim.health.ok(("JDTLS attached (client %s)"):format(client.id))
    vim.health.info("JDTLS root: " .. (config.root_dir or "undetermined"))
    vim.health.info("JDTLS launcher: " .. (launcher(config.cmd) or "undetermined (server wrapper or custom command)"))
    local runtimes = vim.tbl_get(config, "settings", "java", "configuration", "runtimes")
    if type(runtimes) ~= "table" or #runtimes == 0 then
      vim.health.info("Configured JDTLS project runtimes: none reported")
    else
      for _, runtime in ipairs(runtimes) do
        vim.health.info(
          ("JDTLS runtime %s%s: %s"):format(
            runtime.name or "unknown",
            runtime.default and " (default)" or "",
            runtime.path or "undetermined"
          )
        )
      end
    end
  end
end

local function check_mason()
  local ok, registry = pcall(require, "mason-registry")
  if not ok then
    vim.health.warn("Mason registry unavailable; Java package status is unknown")
    return
  end
  for _, name in ipairs({ "jdtls", "java-debug-adapter", "java-test" }) do
    local checked, installed = pcall(registry.is_installed, name)
    if not checked then
      vim.health.warn("Mason " .. name .. ": status unknown")
    elseif installed then
      vim.health.ok("Mason " .. name .. ": installed")
    else
      vim.health.warn("Mason " .. name .. ": not installed")
    end
  end
end

function M.check()
  vim.health.start("Java")
  local buf = source_buffer()
  local file = buf and vim.api.nvim_buf_get_name(buf) or ""
  if file == "" or file:match("^%a[%w+.-]*://") then
    vim.health.warn("No source file available; run this check from a Java buffer")
    file = nil
  elseif vim.bo[buf].filetype ~= "java" then
    vim.health.info("Source buffer is not Java; open a Java file for attachment details")
  end

  local project = require("java.project")
  local root = file and project.root(file) or nil
  vim.health.info("Detected project root: " .. (root or "undetermined"))
  local jdk = project.jdk_home(root)
  if jdk then
    vim.health.info("Selected task JDK: " .. jdk)
  else
    vim.health.warn("Selected task JDK: undetermined")
  end

  check_client(buf)
  check_mason()
end

return M
