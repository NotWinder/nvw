-- LSP Diagnostics configuration
-- Sets up diagnostic display and signs
local M = {}

function M.setup()
	-- Configure diagnostic display (signs.text is the Neovim 0.10+ API;
	-- vim.fn.sign_define for diagnostic signs is deprecated)
	vim.diagnostic.config({
		-- Show source name when multiple LSP clients send diagnostics for the
		-- same buffer (e.g. gopls + efm). For single-client buffers this is silent.
		virtual_text = {
			source = "if_many",
			prefix = "●",
		},
		underline = true,
		update_in_insert = false,
		severity_sort = true,
		float = {
			border = "rounded",
			source = true, -- always show the source in the floating window
			header = "",
			prefix = "",
		},
		signs = {
			text = {
				[vim.diagnostic.severity.ERROR] = "󰅚 ",
				[vim.diagnostic.severity.WARN] = "󰀪 ",
				[vim.diagnostic.severity.HINT] = "󰌶 ",
				[vim.diagnostic.severity.INFO] = " ",
			},
		},
	})
end

return M
