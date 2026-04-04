-- このファイルを無効化したい場合でも、Lazy の spec 形式として table を返す必要がある
return {}

-- return {
--   {
--     "github/copilot.vim",
--     init = function()
--       vim.g.copilot_no_tab_map = true
--       vim.keymap.set(
--         "i",
--         "<C-l>",
--         'copilot#Accept("<CR>")',
--         { expr = true, silent = true, noremap = true, script = true }
--       )
--     end,
--   },
-- }
