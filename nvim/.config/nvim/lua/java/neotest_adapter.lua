local java = require("neotest-java")
local adapter = vim.tbl_extend("force", {}, java)
local is_test_file = java.is_test_file

function adapter.is_test_file(path)
  return vim.endswith(path, ".java") and is_test_file(path)
end

return adapter
