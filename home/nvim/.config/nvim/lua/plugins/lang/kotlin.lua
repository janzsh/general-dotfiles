-- Kotlin, básico: kotlin-language-server (fwcd; abandonado pero es el que hay
-- en mason) + ktlint. Para Kotlin en serio (Spring, Ktor), IntelliJ.
-- Binarios por mason (lua/plugins/lsp/mason.lua). Opciones de buffer: ftplugin/kotlin.lua.
return {
  { "nvim-treesitter/nvim-treesitter", opts = { ensure_installed = { "kotlin" } } },
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        kotlin_language_server = {
          -- El default guarda su índice (kls_database.db) en la raíz del proyecto.
          init_options = { storagePath = vim.fs.joinpath(vim.fn.stdpath("cache"), "kotlin-language-server") },
        },
      },
    },
  },
  { "stevearc/conform.nvim", opts = { formatters_by_ft = { kotlin = { "ktlint" } } } },
}
