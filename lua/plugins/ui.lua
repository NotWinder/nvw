-- UI / notification layer
-- nvim-notify: replaces vim.notify with a styled notification system
-- fidget.nvim:  LSP progress spinner in the bottom-right corner
-- trouble.nvim: structured diagnostics panel

return {
	-- ── nvim-notify ─────────────────────────────────────────────────────────
	-- Must load before LSP so any early vim.notify calls are styled correctly.
	{
		"rcarriga/nvim-notify",
		lazy = false,
		priority = 900, -- after tokyonight (1000), before everything else
		config = function()
			local notify = require("notify")
			notify.setup({
				-- tokyonight storm background — required when transparent = true
				background_colour = "#1f2335",
				render = "compact",
				stages = "fade",
				timeout = 3000,
				max_width = 80,
				top_down = false, -- notifications grow from the bottom-right
			})
			-- Replace the default handler so all plugins use the styled UI
			vim.notify = notify
		end,
	},

	-- ── fidget.nvim ──────────────────────────────────────────────────────────
	-- Displays LSP initialisation / indexing progress in the bottom-right.
	-- Loaded eagerly so it is ready the moment the first server attaches.
	{
		"j-hui/fidget.nvim",
		lazy = false,
		priority = 800,
		opts = {
			progress = {
				display = {
					done_ttl = 3, -- seconds to keep a completed task visible
					done_icon = "✓",
				},
			},
			notification = {
				window = {
					winblend = 0, -- match transparent theme; set >0 for slight opacity
				},
			},
		},
	},

	-- ── trouble.nvim ─────────────────────────────────────────────────────────
	-- Structured diagnostics panel — complements <leader>pd (telescope) with a
	-- persistent, filterable list view.
	{
		"folke/trouble.nvim",
		dependencies = { "nvim-tree/nvim-web-devicons" },
		cmd = "Trouble",
		keys = {
			{ "<leader>xx", "<cmd>Trouble diagnostics toggle<cr>", desc = "Diagnostics (Trouble)" },
			{
				"<leader>xX",
				"<cmd>Trouble diagnostics toggle filter.buf=0<cr>",
				desc = "Buffer Diagnostics (Trouble)",
			},
			{ "<leader>xl", "<cmd>Trouble loclist toggle<cr>", desc = "Location List (Trouble)" },
			{ "<leader>xq", "<cmd>Trouble qflist toggle<cr>", desc = "Quickfix List (Trouble)" },
		},
		opts = {
			focus = true, -- focus the trouble window when it opens
		},
	},
}
