return {
	"github/copilot.vim",
	cmd = "Copilot",
	event = "InsertEnter",
	config = function()
		vim.g.copilot_no_tab_map = true
		vim.keymap.set("i", "<M-space>", 'copilot#Accept("\\<CR>")', { expr = true, silent = true, script = true })
		vim.keymap.set("i", "<M-]>", "<Cmd>call copilot#Next()<CR>", { silent = true, script = true })
		vim.keymap.set("i", "<M-[>", "<Cmd>call copilot#Previous()<CR>", { silent = true, script = true })
		vim.keymap.set("i", "<C-]>", "<Cmd>call copilot#Dismiss()<CR>", { silent = true, script = true })
	end,
}
