return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        jdtls = nil, -- 自動起動させない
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
          "-jar", launcher,
          "-configuration", config_dir,
        }
        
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
      
      -- settingsを拡張
      opts.settings = vim.tbl_deep_extend("force", opts.settings or {}, {
        java = {
          configuration = {
            runtimes = runtimes,
          },
        },
      })
      
      return opts
    end,
  },
}
