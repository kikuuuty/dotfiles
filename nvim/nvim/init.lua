vim.g.mapleader = ' '

--require("config.path")
require("config.options")
require("config.gui")
pcall(require, "config.gui_local")
require("config.lazy")
require("config.keymaps")

-- Neovide専用
if vim.g.neovide then
  require("config.neovide_config")
end

-- gnvim専用
if vim.g.gnvim then
  require("config.gnvim_config")
end
