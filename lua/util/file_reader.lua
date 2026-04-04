local M = {}

function M.read_json_file(json_file_path)
  if vim.fn.filereadable(json_file_path) == 0 then
    return false, {}
  end
  local lines = vim.fn.readfile(json_file_path)
  local content_string = table.concat(lines, "\n")
  local ok, json_table = pcall(vim.json.decode, content_string)
  if not ok or type(json_table) ~= "table" then
    return false, {}
  end
  return true, json_table
end

return M
