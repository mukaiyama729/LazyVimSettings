return {
  {
    "sphamba/smear-cursor.nvim",
    event = "VeryLazy",
    cond = vim.g.neovide == nil,
    opts = {
      cursor_color = "#ff8800",
      --stiffness = 0.8,
      --trailing_stiffness = 0.6,
      --damping = 0.95,
      --trailing_exponent = 5,
      --never_draw_over_target = true,
      --hide_target_hack = true,
      --gamma = 1,
    },
    specs = {
      -- disable mini.animate cursor
      {
        "nvim-mini/mini.animate",
        optional = true,
        opts = {
          cursor = { enable = false },
        },
      },
    },
  },
}
