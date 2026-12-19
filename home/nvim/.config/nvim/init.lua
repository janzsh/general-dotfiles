-- Punto de entrada. Cada cosa vive en su archivo:
--   lua/config/*   opciones, atajos, autocmds y bootstrap de lazy.nvim
--   lua/plugins/*  un archivo por plugin, agrupados por carpeta (ver lua/config/lazy.lua)
-- Los proveedores (node, perl, ruby, python3) están desactivados: ningún plugin los usa.

vim.g.mapleader = " "
vim.g.maplocalleader = "\\"
vim.g.loaded_node_provider = 0
vim.g.loaded_perl_provider = 0
vim.g.loaded_ruby_provider = 0
vim.g.loaded_python3_provider = 0

require("config.options")
require("config.keymaps")
require("config.autocmds")
require("config.lazy")
