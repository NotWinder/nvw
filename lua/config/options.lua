vim.opt.nu = true
vim.opt.relativenumber = true

vim.opt.tabstop = 4
vim.opt.softtabstop = 4
vim.opt.shiftwidth = 4
vim.opt.expandtab = true

vim.opt.smartindent = true

vim.opt.wrap = false

vim.opt.swapfile = false
vim.opt.backup = false
local undodir = vim.fn.expand("~") .. "/.cache/nvim/undodir"
vim.fn.mkdir(undodir, "p")
vim.opt.undodir = undodir
vim.opt.undofile = true

vim.opt.scrolloff = 8
vim.opt.hlsearch = true
vim.opt.incsearch = true

vim.opt.termguicolors = true

vim.opt.signcolumn = "yes"
vim.opt.isfname:append("@-@")

vim.opt.updatetime = 50
vim.opt.colorcolumn = "100"

vim.g.netrw_browse_split = 0
vim.g.netrw_banner = 0
vim.g.netrw_winsize = 25

-- Extend PATH so Neovim can find tools not on the login shell's PATH.
-- ~/.cargo/bin: rustfmt and other Cargo-installed binaries.
local cargo_bin = vim.fn.expand("~") .. "/.cargo/bin"
if vim.fn.isdirectory(cargo_bin) == 1 then
	vim.env.PATH = cargo_bin .. ":" .. (vim.env.PATH or "")
end
-- ~/.nix-profile/bin: Nix user packages (when not running via nixCats wrapper)
local nix_bin = vim.fn.expand("~") .. "/.nix-profile/bin"
if vim.fn.isdirectory(nix_bin) == 1 then
	vim.env.PATH = nix_bin .. ":" .. (vim.env.PATH or "")
end
