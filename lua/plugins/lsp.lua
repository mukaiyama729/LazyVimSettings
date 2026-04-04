return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        jdtls = nil, -- 自動起動させない
      },
    },
  },
  -- Java Debug AdapterとJava Testをインストール
  {
    "mason-org/mason.nvim",
    opts = {
      ensure_installed = {
        "lua-language-server",
        "java-debug-adapter",
        "java-test",
      },
    },
  },
  -- jdtls 本体 - LazyVimのJava設定をオーバーライド
  {
    "mfussenegger/nvim-jdtls",
    opts = function(_, opts)
      -- jenv から Java のパスを取得する汎用関数
      local function jenv_prefix(version)
        local jenv_cmd = vim.fn.exepath("jenv")
        if jenv_cmd == "" then 
          jenv_cmd = os.getenv("HOME") .. "/.jenv/bin/jenv" 
        end
        if vim.fn.filereadable(jenv_cmd) == 0 then 
          return "" 
        end

        local out = vim.fn.systemlist(string.format("%q prefix %s", jenv_cmd, version))
        if vim.v.shell_error ~= 0 or not out or #out == 0 then 
          return "" 
        end
        return out[1]
      end
      
      -- Java 21パスを取得
      local java21_home = jenv_prefix("21")
      if java21_home == "" then
        vim.notify("jenv から Java 21 が取得できませんでした。`jenv add <JDK21>` を確認してください。", vim.log.levels.ERROR)
        return opts
      end
      
      -- Java 17パスを取得（プロジェクト用）
      local java17_home = jenv_prefix("17")
      
      -- JAVA_HOME環境変数をJava 21に設定
      vim.fn.setenv("JAVA_HOME", java21_home)
      
      -- Mason上のjdtls関連パスを取得
      local mason = vim.fn.stdpath("data") .. "/mason/packages/jdtls"
      local launcher = vim.fn.glob(mason .. "/plugins/org.eclipse.equinox.launcher_*.jar")
      local uname = vim.loop.os_uname().sysname
      local config_os = (uname == "Darwin") and "config_mac"
        or (uname == "Linux") and "config_linux"
        or "config_win"
      local config_dir = mason .. "/" .. config_os
      
      -- full_cmd関数をオーバーライドして完全なjdtlsコマンドを構築
      opts.full_cmd = function(opts_inner)
        local fname = vim.api.nvim_buf_get_name(0)
        local root_dir = opts_inner.root_dir(fname)
        local project_name = opts_inner.project_name(root_dir)
        
        local cmd = {
          java21_home .. "/bin/java",
          "-Declipse.application=org.eclipse.jdt.ls.core.id1",
          "-Dosgi.bundles.defaultStartLevel=4",
          "-Declipse.product=org.eclipse.jdt.ls.core.product",
          "-Dlog.protocol=true",
          "-Dlog.level=ALL",
          "-Xms1g",
          "--add-modules=ALL-SYSTEM",
          "--add-opens", "java.base/java.util=ALL-UNNAMED",
          "--add-opens", "java.base/java.lang=ALL-UNNAMED",
        }
        
        -- Lombokサポートを追加
        local lombok_jar = mason .. "/lombok.jar"
        if vim.fn.filereadable(lombok_jar) == 1 then
          table.insert(cmd, string.format("-javaagent:%s", lombok_jar))
        end
        
        vim.list_extend(cmd, {
          "-jar", launcher,
          "-configuration", config_dir,
        })
        
        if project_name then
          vim.list_extend(cmd, {
            "-data",
            opts_inner.jdtls_workspace_dir(project_name),
          })
        end
        
        return cmd
      end
      
      -- プロジェクトのJavaランタイム設定
      local runtimes = {
        { name = "JavaSE-21", path = java21_home },
      }
      
      if java17_home ~= "" then
        table.insert(runtimes, 1, { name = "JavaSE-17", path = java17_home, default = true })
      else
        runtimes[1].default = true
      end
      
      -- DAPバンドル（デバッグとテスト）を設定
      local bundles = {}
      local mason_registry_ok, mason_registry = pcall(require, "mason-registry")
      if mason_registry_ok then
        -- Java Debug Adapter
        if mason_registry.is_installed("java-debug-adapter") then
          local debug_jar_patterns = {
            vim.fn.expand("$MASON/share/java-debug-adapter/com.microsoft.java.debug.plugin-*.jar"),
          }
          for _, jar_pattern in ipairs(debug_jar_patterns) do
            for _, bundle in ipairs(vim.split(vim.fn.glob(jar_pattern), "\n")) do
              if bundle ~= "" then
                table.insert(bundles, bundle)
              end
            end
          end
        end
        
        -- Java Test
        if mason_registry.is_installed("java-test") then
          local test_jar_patterns = {
            vim.fn.expand("$MASON/share/java-test/*.jar"),
          }
          for _, jar_pattern in ipairs(test_jar_patterns) do
            for _, bundle in ipairs(vim.split(vim.fn.glob(jar_pattern), "\n")) do
              if bundle ~= "" then
                table.insert(bundles, bundle)
              end
            end
          end
        end
      end
      
      -- init_optionsにバンドルを設定
      opts.init_options = vim.tbl_deep_extend("force", opts.init_options or {}, {
        bundles = bundles,
      })
      
      -- settingsを拡張（Springサポートも含む）
      opts.settings = vim.tbl_deep_extend("force", opts.settings or {}, {
        java = {
          configuration = {
            runtimes = runtimes,
          },
          inlayHints = {
            parameterNames = {
              enabled = "all",
            },
          },
          -- Spring Boot関連の設定
          completion = {
            favoriteStaticMembers = {
              "org.assertj.core.api.Assertions.*",
              "org.junit.jupiter.api.Assertions.*",
              "org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*",
              "org.springframework.test.web.servlet.result.MockMvcResultMatchers.*",
            },
          },
          sources = {
            organizeImports = {
              starThreshold = 9999,
              staticStarThreshold = 9999,
            },
          },
        },
      })
      
      -- DAP設定を有効化
      opts.dap = vim.tbl_deep_extend("force", opts.dap or {}, {
        hotcodereplace = "auto",
        config_overrides = {},
      })
      
      -- テスト設定を有効化
      opts.test = true
      
      return opts
    end,
  },
}
