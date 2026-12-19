-- SQL (Postgres): postgres-language-server (LSP: sintaxis, lint y, con conexión
-- a la BD, tipos y autocompletado de tablas/columnas) + sqlfluff (formato).
-- La conexión se declara por proyecto en postgres-language-server.jsonc
-- (`postgres-language-server init` lo genera); sin él solo hay sintaxis y lint.
return {
  { "nvim-treesitter/nvim-treesitter", opts = { ensure_installed = { "sql" } } },
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        postgres_lsp = {
          -- El default exige el .jsonc y no arranca en archivos sueltos ni en
          -- repos sin configurar; así basta con estar en un repo git (o en nada).
          root_markers = { "postgres-language-server.jsonc", ".git" },
          workspace_required = false,
        },
      },
    },
  },
  {
    "stevearc/conform.nvim",
    opts = {
      formatters_by_ft = { sql = { "sqlfluff" } },
      formatters = {
        -- require_cwd = false: el builtin exige .sqlfluff/pyproject.toml en la raíz y se niega en archivos sueltos.
        sqlfluff = { args = { "fix", "--dialect", "postgres", "-" }, require_cwd = false },
      },
    },
  },
}
