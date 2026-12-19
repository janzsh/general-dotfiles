-- TypeScript/JavaScript (+ JSX/TSX): vtsls (LSP), eslint (LSP de
-- vscode-langservers-extracted; solo arranca si el proyecto tiene config de
-- eslint), prettierd (formato), js-debug (dap) y vitest/jest (neotest).
-- NestJS: depurar con su script start:debug y tests e2e con test/jest-e2e.json.
-- Binarios por mason (lua/plugins/lsp/mason.lua); node viene del sistema (nodejs).
-- Opciones de buffer: ftplugin/{type,java}script*.lua.
local fts = { "typescript", "javascript", "typescriptreact", "javascriptreact" }

local function per_ft(value)
  local t = {}
  for _, ft in ipairs(fts) do
    t[ft] = value
  end
  return t
end

return {
  {
    "nvim-treesitter/nvim-treesitter",
    opts = { ensure_installed = { "javascript", "typescript", "tsx", "jsdoc" } },
  },
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        vtsls = {
          settings = {
            -- Usa el typescript de node_modules si el proyecto lo trae.
            vtsls = { autoUseWorkspaceTsdk = true },
          },
        },
        eslint = {},
      },
    },
  },
  {
    "stevearc/conform.nvim",
    -- prettierd usa el prettier (y su config) del proyecto si existe.
    opts = { formatters_by_ft = per_ft({ "prettierd" }) },
  },
  -- js-debug (js-debug-adapter de mason) es el servidor DAP de VS Code: se lanza
  -- con el puerto como argumento. Node 24 ejecuta .ts directamente (type
  -- stripping), así que "Lanzar archivo" sirve también para TypeScript.
  {
    "mfussenegger/nvim-dap",
    opts = {
      adapters = {
        ["pwa-node"] = {
          type = "server",
          host = "localhost",
          port = "${port}",
          executable = { command = "js-debug-adapter", args = { "${port}", "localhost" } },
        },
      },
      configurations = per_ft({
        {
          type = "pwa-node",
          request = "launch",
          name = "Lanzar archivo (node)",
          program = "${file}",
          cwd = "${workspaceFolder}",
          sourceMaps = true,
        },
        -- Decoradores (Nest, TypeORM...) no son type stripping: arranca por el
        -- script del proyecto (`nest start --debug --watch`); js-debug se engancha
        -- solo al proceso hijo y sobrevive a los reinicios del watch.
        {
          type = "pwa-node",
          request = "launch",
          name = "NestJS (npm run start:debug)",
          runtimeExecutable = "npm",
          runtimeArgs = { "run", "start:debug" },
          cwd = "${workspaceFolder}",
          sourceMaps = true,
          skipFiles = { "<node_internals>/**", "**/node_modules/**" },
        },
        {
          type = "pwa-node",
          request = "attach",
          name = "Adjuntar a proceso",
          processId = function() return require("dap.utils").pick_process() end,
          cwd = "${workspaceFolder}",
          sourceMaps = true,
        },
      }),
    },
  },
  -- Cada adaptador se activa solo si el package.json del proyecto usa ese runner.
  {
    "nvim-neotest/neotest",
    dependencies = { "marilari88/neotest-vitest", "nvim-neotest/neotest-jest" },
    opts = {
      adapters = {
        ["neotest-vitest"] = {},
        ["neotest-jest"] = {
          -- Nest: los *.e2e-spec.ts usan su propio config (test/jest-e2e.json); con el
          -- del package.json (rootDir: src) jest no los encuentra.
          jestConfigFile = function(file)
            if file:match("%.e2e%-spec%.[jt]s$") then
              local e2e = vim.fs.find("jest-e2e.json", { upward = true, path = vim.fs.dirname(file) })[1]
              if e2e then return e2e end
            end
            return require("neotest-jest.jest-util").getJestConfig(file)
          end,
        },
      },
    },
  },
}
