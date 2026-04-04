-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here
--
local opts = { noremap = true, silent = true }

--ビジュアルモード
vim.keymap.set("v", "<C-k>", "5k", opts)
vim.keymap.set("v", "<C-j>", "5j", opts)

--  ノーマルモード
vim.keymap.set("n", "<C-k>", "5k", opts)
vim.keymap.set("n", "<C-j>", "5j", opts)
vim.keymap.set("n", "gb", function()
  vim.cmd("split")
  vim.lsp.buf.definition()
end, { desc = "Go to definition (split)" })

vim.keymap.set("n", "gn", function()
  vim.cmd("vsplit")
  vim.lsp.buf.definition()
end, { desc = "Go to definition (vsplit)" })

-- ターミナルモード
vim.keymap.set("t", "<leader><Esc>", [[<C-\><C-n>]], { noremap = true, silent = true })

--
vim.api.nvim_create_user_command("MypyProject", function()
  local py = require("config.python_venv")
  local utils = require("util.file_reader")
  local notice = require("util.cmd_decorator")
  local root = vim.fn.getcwd()
  local mypy = py.find_tool(root, "mypy")
  local cmd_args = { mypy, "." }
  local setting_json_path = py.find_vscode_json_file(root)
  if setting_json_path == nil then
    goto continue
  else
    local ok, json_table = utils.read_json_file(setting_json_path)
    if not ok or type(json_table) ~= "table" then
      vim.notify("Invalid JSON: " .. setting_json_path, vim.log.levels.ERROR)
      goto continue
    end
    local mypy_args = json_table["mypy-type-checker.args"]
    if type(mypy_args) == "table" and #mypy_args > 0 then
      for _, arg in ipairs(mypy_args) do
        table.insert(cmd_args, tostring(arg))
      end
    end
  end

  ::continue::
  notice.noice_job(cmd_args, { title = "MypyProject" })
end, {})
