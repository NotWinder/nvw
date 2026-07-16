local has_avante = false
pcall(function()
	local nixCats = require("nixCats")
	has_avante = nixCats.get("avante")
end)

if has_avante then
	return {
		{
			"yetone/avante.nvim",
			event = "VeryLazy",
			build = "make",
			dependencies = {
				"nvim-lua/plenary.nvim",
				"MunifTanjim/nui.nvim",
				"stevearc/dressing.nvim",
				"MeanderingProgrammer/render-markdown.nvim",
			},
			opts = {
				provider = "copilot",
			},
		},
	}
end

return {}
