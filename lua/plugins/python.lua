return {
  {
    "neovim/nvim-lspconfig",
    opts = function(_, opts)
      opts.servers = opts.servers or {}

      -- basedpyright を無効化
      opts.servers.basedpyright = false

      -- pyright を使う
      opts.servers.pyright = vim.tbl_deep_extend("force", opts.servers.pyright or {}, {
        before_init = function(_, config)
          local root = config.root_dir
          local python = root .. "/.venv/bin/python"

          if vim.fn.executable(python) == 1 then
            config.settings = config.settings or {}
            config.settings.python = config.settings.python or {}
            config.settings.python.pythonPath = python
          end
        end,
        settings = {
          python = {
            analysis = {
              autoSearchPaths = true,
              diagnosticMode = "openFilesOnly",
              useLibraryCodeForTypes = true,
              diagnosticSeverityOverrides = {
                reportCallIssue = "none",
              },
            },
          },
        },
      })

      -- Ruff は hover を切って pyright に寄せる
      opts.servers.ruff = vim.tbl_deep_extend("force", opts.servers.ruff or {}, {
        init_options = {
          settings = {
            fixAll = true,
          },
        },
        on_attach = function(client)
          client.server_capabilities.hoverProvider = false
        end,
      })
    end,
  },
}
