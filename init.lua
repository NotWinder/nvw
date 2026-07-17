-- Set leader key before anything else
vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- Neovim 0.13 resets the runtimepath after VIMINIT, removing the
-- nixCats configDir. Add it to package.path so module resolution
-- works for lazy-loaded plugins (lsp.capabilities, etc.).
if nixCats and nixCats.configDir then
	local lua_dir = nixCats.configDir .. "/lua"
	package.path = lua_dir .. "/?.lua;" .. lua_dir .. "/?/init.lua;" .. package.path
end

-- Bootstrap lazy.nvim
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
	local lazyrepo = "https://github.com/folke/lazy.nvim.git"
	local out =
		vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", lazyrepo, lazypath })
	if vim.v.shell_error ~= 0 then
		vim.api.nvim_echo({
			{ "Failed to clone lazy.nvim:\n", "ErrorMsg" },
			{ out, "WarningMsg" },
			{ "\nPress any key to exit..." },
		}, true, {})
		vim.fn.getchar()
		os.exit(1)
	end
end
vim.opt.rtp:prepend(lazypath)

-- Load core settings
require("config.options")
require("config.keymaps")

-- Setup lazy.nvim
require("lazy").setup({
	spec = {
		{ import = "plugins" },
	},
	install = {
		colorscheme = { "tokyonight" },
	},
	checker = {
		enabled = false,
	},
	lockfile = vim.fn.stdpath("config") .. "/lazy-lock.json",
})
