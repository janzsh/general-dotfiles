-- Binarios del editor (LSP, formateadores, depuradores y jars de Java) con
-- mason: casi ninguno está en los repos oficiales de Arch y así la lista vive
-- junto a la config que los usa. Los runtimes (go, node, python, rustup, JDK)
-- vienen del sistema (packages/). rust-analyzer lo pone rustup, no mason.
-- Sin lazy: mason añade su bin/ al PATH al cargarse, antes de que lspconfig,
-- nvim-jdtls o nvim-dap lancen nada.
return {
  {
    "mason-org/mason.nvim",
    lazy = false,
    opts = {},
  },
  {
    "WhoIsSethDaniel/mason-tool-installer.nvim",
    lazy = false,
    dependencies = { "mason-org/mason.nvim" },
    opts = {
      ensure_installed = {
        -- lua
        "lua-language-server", "stylua",
        -- go (goimports para conform, delve para nvim-dap-go)
        "gopls", "goimports", "delve",
        -- python (debugpy para nvim-dap-python)
        "basedpyright", "ruff", "debugpy",
        -- toml y json
        "taplo", "json-lsp",
        -- sql (postgres)
        "postgres-language-server", "sqlfluff",
        -- typescript/javascript
        "vtsls", "eslint-lsp", "prettierd", "js-debug-adapter",
        -- rust (depurador)
        "codelldb",
        -- java (lua/plugins/lang/java.lua)
        "jdtls", "java-debug-adapter", "java-test", "vscode-spring-boot-tools",
        -- kotlin
        "kotlin-language-server", "ktlint",
      },
    },
  },
}
