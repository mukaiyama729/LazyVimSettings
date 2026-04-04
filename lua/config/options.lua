-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here
vim.opt.fillchars:append({
  vert = "│",
  horiz = "─",
  horizup = "┴",
  horizdown = "┬",
  verthoriz = "┼",
})

vim.opt.winhl = "WinSeparator:Normal"
--vim.g.lazyvim_python_lsp = "pyright"
vim.g.lazyvim_python_ruff = "ruff"

local function prepend_path(dir)
  if not dir or dir == "" then
    return
  end

  local path_sep = (vim.uv.os_uname().sysname == "Windows_NT") and ";" or ":"
  local current = vim.env.PATH or ""
  for entry in string.gmatch(current, "[^" .. path_sep .. "]+") do
    if vim.fs.normalize(entry) == vim.fs.normalize(dir) then
      return
    end
  end
  vim.env.PATH = dir .. path_sep .. current
end

local function ensure_mason_python()
  local function python_at_least_310(executable)
    if vim.fn.executable(executable) ~= 1 then
      return false
    end

    local result = vim.system({ executable, "--version" }, { text = true }):wait()
    if result.code ~= 0 then
      return false
    end

    local output = (result.stdout or "") .. (result.stderr or "")
    local major, minor = output:match("Python%s+(%d+)%.(%d+)")
    major = tonumber(major)
    minor = tonumber(minor)
    return major == 3 and minor and minor >= 10
  end

  if python_at_least_310("python3") then
    return
  end

  -- Mason PyPI installer resolves versioned executables from PATH first.
  local versioned = { "python3.12", "python3.11", "python3.10" }
  for _, exe in ipairs(versioned) do
    if python_at_least_310(exe) then
      return
    end
  end

  local uv_bins = vim.fn.glob(vim.fn.expand("~/.local/share/uv/python/*/bin"), true, true)
  table.sort(uv_bins)
  for i = #uv_bins, 1, -1 do
    local bin = uv_bins[i]
    for _, exe in ipairs(versioned) do
      if vim.fn.executable(vim.fs.joinpath(bin, exe)) == 1 then
        prepend_path(bin)
        return
      end
    end
  end
end

ensure_mason_python()

-- Work around a parser/query mismatch that raises:
-- "Invalid node type \"tab\"" when opening the command-line with ":".
local function fix_broken_vim_treesitter_query()
  local ts_query_path = vim.fn.stdpath("data") .. "/lazy/nvim-treesitter/runtime/queries/vim/highlights.scm"
  if vim.fn.filereadable(ts_query_path) == 0 then
    return
  end

  local query = table.concat(vim.fn.readfile(ts_query_path), "\n")
  local ok, err = pcall(vim.treesitter.query.parse, "vim", query)
  if ok or type(err) ~= "string" or not err:find('Invalid node type "tab"', 1, true) then
    return
  end

  local fallback_path = vim.env.VIMRUNTIME .. "/queries/vim/highlights.scm"
  if vim.fn.filereadable(fallback_path) == 0 then
    return
  end

  local fallback_query = table.concat(vim.fn.readfile(fallback_path), "\n")
  pcall(vim.treesitter.query.set, "vim", "highlights", fallback_query)
end

--fix_broken_vim_treesitter_query()
