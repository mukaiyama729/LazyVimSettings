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
      
      -- JAVA_HOME環境変数をJava 21に設定
      vim.fn.setenv("JAVA_HOME", java21_home)
      
      -- LazyVimのcmdをオーバーライドしてJava 21を直接使用
      opts.cmd = { java21_home .. "/bin/java" }
      
      return opts
    end,
  },
}
