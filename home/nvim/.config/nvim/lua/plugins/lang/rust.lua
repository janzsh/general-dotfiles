-- Rust: rustaceanvim gestiona rust-analyzer (no pasa por lspconfig), el
-- depurador (codelldb) y el adaptador de neotest; crates.nvim ayuda en
-- Cargo.toml. rust-analyzer, rustfmt y clippy vienen del toolchain de
-- rustup (rustup component add rust-analyzer); codelldb de mason.
-- Opciones de buffer: ftplugin/rust.lua.
return {
  { "nvim-treesitter/nvim-treesitter", opts = { ensure_installed = { "rust", "ron" } } },
  {
    "mrcjkb/rustaceanvim",
    lazy = false, -- se carga solo al abrir un .rs; no debe lazy-cargarlo lazy.nvim
    init = function()
      vim.g.rustaceanvim = {
        server = {
          default_settings = {
            ["rust-analyzer"] = {
              check = { command = "clippy" }, -- diagnósticos de clippy al guardar
              cargo = { allFeatures = true },
            },
          },
        },
      }
    end,
  },
  { "stevearc/conform.nvim", opts = { formatters_by_ft = { rust = { "rustfmt" } } } },
  {
    "nvim-neotest/neotest",
    dependencies = { "mrcjkb/rustaceanvim" },
    opts = { adapters = { ["rustaceanvim.neotest"] = {} } },
  },
  {
    "saecki/crates.nvim",
    event = "BufRead Cargo.toml",
    -- LSP en proceso: versiones, features y acciones en Cargo.toml (blink lo usa solo).
    opts = { lsp = { enabled = true, actions = true, completion = true, hover = true } },
  },
}
