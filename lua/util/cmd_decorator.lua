local M = {}

local function to_shell_command(argv)
  return table.concat(vim.tbl_map(vim.fn.shellescape, argv), " ")
end

local function run_command(argv)
  if vim.system ~= nil then
    return vim.system(argv, { text = true }):wait()
  end

  local stdout = vim.fn.system(argv)
  return {
    code = vim.v.shell_error,
    stdout = stdout,
    stderr = "",
  }
end

function M.noice_cmd(cmd, opts)
  opts = opts or {}
  vim.notify(":" .. cmd, vim.log.levels.INFO, {
    title = opts.title or "Command",
  })

  if opts.redirect then
    require("noice").redirect(function()
      vim.cmd(cmd)
    end)
  else
    vim.cmd(cmd)
  end
end

function M.noice_job(argv, opts)
  opts = opts or {}
  local title = opts.title or "Command"
  local shell_command = to_shell_command(argv)
  local result = run_command(argv)
  local output = {}

  if result.stdout ~= nil and result.stdout ~= "" then
    table.insert(output, vim.trim(result.stdout))
  end
  if result.stderr ~= nil and result.stderr ~= "" then
    table.insert(output, vim.trim(result.stderr))
  end
  if #output == 0 then
    output = { "(no output)" }
  end

  local ok, noice = pcall(require, "noice")
  local message = ":" .. shell_command .. "\n\n" .. table.concat(output, "\n")
  if ok then
    noice.redirect(function()
      print(message)
    end)
  else
    vim.notify(message, vim.log.levels.INFO, {
      title = title,
    })
  end

  local level = result.code == 0 and vim.log.levels.INFO or vim.log.levels.ERROR
  vim.notify(("Exit code: %d"):format(result.code), level, {
    title = title,
  })

  return result
end

return M
