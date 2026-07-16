-- LSP Configuration
-- Uses Neovim 0.12+ native vim.lsp.config / vim.lsp.enable APIs.
-- Servers are enabled based on whether their binary is available on PATH.
-- Binaries are provided by Nix (nix/categoryDefinitions.nix), not Mason.

--- Check if a binary is available on PATH
local function has(bin)
	return vim.fn.executable(bin) == 1
end

return {
	-- ── LSP servers ──────────────────────────────────────────────────────────
	{
		"neovim/nvim-lspconfig",
		event = { "BufReadPre", "BufNewFile" },
		dependencies = {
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
