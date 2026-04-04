return {
  {
    "stevearc/conform.nvim",
    opts = function(_, opts)
      local py = require("config.python_venv")

      opts.formatters_by_ft = opts.formatters_by_ft or {}
      opts.formatters_by_ft.python = { "ruff_format", "black" }

      opts.formatters = opts.formatters or {}

      opts.formatters.black = {
        command = function(self, ctx)
          return py.find_tool(ctx.dirname, "black")
        end,
      }

      opts.formatters.ruff_format = {
        command = function(self, ctx)
          return py.find_tool(ctx.dirname, "ruff")
        end,
        args = { "format", "--stdin-filename", "$FILENAME", "-" },
      }
    end,
  },
}
