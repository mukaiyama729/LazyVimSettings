local M = {}

function M.find_venv(root)
  root = root or vim.fn.getcwd()

  local candidates = {
    root .. "/.venv/bin/python",
    root .. "/venv/bin/python",
  }

  for _, path in ipairs(candidates) do
    if vim.fn.executable(path) == 1 then
      return path
    end
  end

  return "python3"
end

function M.find_vscode_json_file(root)
  root = root or vim.fn.getcwd()

  local candidates = {
    root .. "/.vscode/settings.json",
  }

  for _, path in ipairs(candidates) do
    if vim.fn.filereadable(path) == 1 then
      return path
    end
  end
  return nil
end

function M.find_tool(root, name)
  root = root or vim.fn.getcwd()

  local candidates = {
    root .. "/.venv/bin/" .. name,
    root .. "/venv/bin/" .. name,
  }

  for _, path in ipairs(candidates) do
    if vim.fn.executable(path) == 1 then
      return path
    end
  end

  return name
end

return M
