local jdtls = require("jdtls")
local home = os.getenv("HOME")
local uname = vim.loop.os_uname().sysname

-- mason 上の jdtls パス（必要なら調整）
local mason = vim.fn.stdpath("data") .. "/mason/packages/jdtls"
local launcher = vim.fn.glob(mason .. "/plugins/org.eclipse.equinox.launcher_*.jar")

-- OS ごとの config ディレクトリ名
local config_os = (uname == "Darwin") and "config_mac"
  or (uname == "Linux") and "config_linux"
  or "config_win"
local config_dir = mason .. "/" .. config_os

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

-- Java 21（LSPランタイム用）のパスを取得
local java21_home = jenv_prefix("21")
if java21_home == "" then
  vim.notify("jenv から Java 21 が取得できませんでした。`jenv add <JDK21>` を確認してください。", vim.log.levels.ERROR)
  return
end

-- Java 17（プロジェクト用）のパスを取得
local java17_home = jenv_prefix("17")
if java17_home == "" then
  vim.notify("jenv から Java 17 が取得できませんでした。`jenv add <JDK17>` を確認してください。", vim.log.levels.WARN)
end

-- ワークスペース（プロジェクトごとに分離）
local workspace_dir = home .. "/.local/share/eclipse/" .. vim.fn.fnamemodify(vim.fn.getcwd(), ":p:h:t")

-- JAVA_HOME環境変数をJava 21に設定（MasonのjdtlsスクリプトのJavaバージョンチェックを通すため）
vim.fn.setenv("JAVA_HOME", java21_home)

-- LSPランタイムは Java 21 を使用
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
  "-data", workspace_dir,
}

-- プロジェクト用のランタイム設定（Java 17をデフォルト、Java 21も利用可能）
local runtimes = {
  { name = "JavaSE-21", path = java21_home },
}

-- Java 17が利用できる場合はデフォルトに設定
if java17_home ~= "" then
  table.insert(runtimes, 1, { name = "JavaSE-17", path = java17_home, default = true })
else
  -- Java 17が見つからない場合は Java 21 をデフォルトに設定
  runtimes[1].default = true
end

local settings = {
  java = {
    configuration = {
      runtimes = runtimes,
    },
    compile = {
      nullAnalysis = {
        mode = "automatic",
      },
    },
    sources = {
      organizeImports = {
        starThreshold = 9999,
        staticStarThreshold = 9999,
      },
    },
  },
}

-- Capabilities
local capabilities = vim.lsp.protocol.make_client_capabilities()
capabilities.textDocument.completion.completionItem.snippetSupport = true

-- nvim-jdtlsがMasonのjdtlsを検出しないようにPATHからMasonのbinを一時的に除外
local original_path = vim.env.PATH
local mason_bin = vim.fn.stdpath("data") .. "/mason/bin"
if vim.env.PATH:find(mason_bin, 1, true) then
  vim.env.PATH = vim.env.PATH:gsub(":" .. vim.fn.escape(mason_bin, "/.") .. ":", ":")
  vim.env.PATH = vim.env.PATH:gsub("^" .. vim.fn.escape(mason_bin, "/.") .. ":", "")
  vim.env.PATH = vim.env.PATH:gsub(":" .. vim.fn.escape(mason_bin, "/.") .. "$", "")
end

jdtls.start_or_attach({
  cmd = cmd,
  settings = settings,
  capabilities = capabilities,
  root_dir = jdtls.setup.find_root({ ".git", "mvnw", "gradlew", "pom.xml", "build.gradle" }),
  on_attach = function(client, bufnr)
    -- PATHを元に戻す
    vim.env.PATH = original_path
    
    -- キーマップなどの設定
    local opts = { noremap = true, silent = true, buffer = bufnr }
    vim.keymap.set("n", "<leader>co", function() require("jdtls").organize_imports() end, opts)
    vim.keymap.set("n", "<leader>cv", function() require("jdtls").extract_variable() end, opts)
    vim.keymap.set("v", "<leader>cv", function() require("jdtls").extract_variable(true) end, opts)
    vim.keymap.set("n", "<leader>cc", function() require("jdtls").extract_constant() end, opts)
    vim.keymap.set("v", "<leader>cc", function() require("jdtls").extract_constant(true) end, opts)
    vim.keymap.set("v", "<leader>cm", function() require("jdtls").extract_method(true) end, opts)
  end,
})

-- PATHを元に戻す（起動に失敗した場合のため）
vim.env.PATH = original_path