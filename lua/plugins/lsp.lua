-- LSP Configuration
-- Uses Neovim 0.12+ native vim.lsp.config / vim.lsp.enable APIs
-- Servers are enabled based on whether their binary is available on PATH.
-- Mason installs binaries into ~/.local/share/nvim/mason/bin/ and
-- extends PATH at startup so the has() checks below find them automatically.

--- Check if a binary is available on PATH
local function has(bin)
	return vim.fn.executable(bin) == 1
end

return {
	-- ── Mason: LSP server installer ─────────────────────────────────────────
	{
		"williamboman/mason.nvim",
		build = ":MasonUpdate",
		lazy = false, -- must load early so mason/bin is on PATH before LSP checks
		config = function()
			require("mason").setup()

			-- Auto-install servers that match the LSP configs below.
			-- On first launch Mason installs them in the background;
			-- LSP will be active from the second launch onward.
			local registry = require("mason-registry")
			-- Packages Mason can install without extra system toolchains.
			-- Includes both LSP servers and standalone formatters/tools.
			-- gopls  → needs `go` on PATH  (install Go, then Mason can get it)
			-- nixd   → needs Nix           (not available via Mason at all)
			-- qmlls  → needs Qt SDK        (not available via Mason at all)
			local packages = {
				"lua-language-server", -- lua_ls
				"basedpyright", -- basedpyright
				"rust-analyzer", -- rust_analyzer  (pre-built binary)
				"typescript-language-server", -- ts_ls
				"bash-language-server", -- bashls
				"yaml-language-server", -- yamlls
				"zls", -- zls (Zig)
				"prettier", -- formatter: js, ts, json, etc.
			}
			-- Refresh registry so newly-added packages are recognised
			registry.refresh(function()
				for _, name in ipairs(packages) do
					local ok, pkg = pcall(registry.get_package, name)
					if ok and not pkg:is_installed() then
						pkg:install()
					end
				end
			end)
		end,
	},

	-- ── LSP servers ──────────────────────────────────────────────────────────
	{
		"neovim/nvim-lspconfig",
		event = { "BufReadPre", "BufNewFile" },
		dependencies = {
			"williamboman/mason.nvim", -- ensure mason (and its PATH extension) loads first
			"j-hui/fidget.nvim", -- LSP progress UI; must be ready before first attach
			{
				"folke/lazydev.nvim",
				ft = "lua",
				opts = {},
			},
		},
		config = function()
			local capabilities = require("lsp.capabilities").make()
			local on_attach = require("lsp.on_attach")
			local diagnostics = require("lsp.diagnostics")
			local util = require("lsp.util")

			-- Setup diagnostics
			diagnostics.setup()

			-- Global LSP defaults
			vim.lsp.config("*", {
				capabilities = capabilities,
			})

			-- Named nvim-lspconfig definitions can provide their own on_attach and
			-- override wildcard defaults, so explicitly compose both callbacks.
			local function setup_server(name, config)
				local server_on_attach = vim.lsp.config[name].on_attach
				config.on_attach = function(client, bufnr)
					on_attach(client, bufnr)
					if server_on_attach then
						server_on_attach(client, bufnr)
					end
				end
				vim.lsp.config(name, config)
				vim.lsp.enable(name)
			end

			-- Lua
			if has("lua-language-server") then
				setup_server("lua_ls", {
					filetypes = { "lua" },
					settings = {
						Lua = {
							runtime = { version = "LuaJIT" },
							format = { enable = false },
							signatureHelp = { enabled = true },
							diagnostics = {
								globals = { "vim" },
								disable = { "missing-fields" },
							},
							telemetry = { enabled = false },
						},
					},
				})
			end

			-- Python
			if has("basedpyright") then
				setup_server("basedpyright", {
					filetypes = { "python" },
					before_init = function(_, config)
						config.settings = config.settings or {}
						config.settings.python = config.settings.python or {}
						config.settings.python.pythonPath = util.get_python_path(config.root_dir)
					end,
					settings = {
						basedpyright = {
							analysis = {
								typeCheckingMode = "basic",
								autoSearchPaths = true,
								useLibraryCodeForTypes = true,
								diagnosticMode = "workspace",
								diagnosticSeverityOverrides = {
									reportGeneralTypeIssues = "none",
									reportOptionalMemberAccess = "none",
									reportAttributeAccessIssue = "none",
								},
							},
						},
					},
				})
			end

			-- Go
			if has("gopls") then
				setup_server("gopls", {
					filetypes = { "go" },
					settings = {
						gopls = {
							analyses = { unusedparams = true },
							staticcheck = true,
							gofumpt = true,
						},
					},
				})
			end

			-- Nix
			if has("nixd") then
				setup_server("nixd", {
					filetypes = { "nix" },
					settings = {
						nixd = {
							nixpkgs = {
								expr = "import <nixpkgs> {}",
							},
							formatting = {
								command = { "alejandra" },
							},
							diagnostic = {
								suppress = { "sema-escaping-with" },
							},
						},
					},
				})
			end

			-- Rust
			if has("rust-analyzer") then
				setup_server("rust_analyzer", {
					filetypes = { "rust" },
				})
			end

			-- TypeScript / JavaScript
			if has("typescript-language-server") then
				setup_server("ts_ls", {
					filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" },
				})
			end

			-- Bash
			if has("bash-language-server") then
				setup_server("bashls", {
					filetypes = { "sh", "bash" },
				})
			end

			-- YAML
			if has("yaml-language-server") then
				setup_server("yamlls", {
					filetypes = { "yaml" },
				})
			end

			-- Zig
			if has("zls") then
				setup_server("zls", {
					filetypes = { "zig" },
				})
			end

			-- QML
			if has("qmlls") then
				setup_server("qmlls", {
					filetypes = { "qml" },
					cmd = { "qmlls", "-E" },
				})
			end
		end,
	},
}
