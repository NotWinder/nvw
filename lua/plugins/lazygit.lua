-- Lazygit floating terminal
-- Opens lazygit in a centered float; requires lazygit on PATH.
-- Keybinding: <leader>gg

local function open_lazygit()
	if vim.fn.executable("lazygit") == 0 then
		vim.notify("lazygit not found on PATH", vim.log.levels.WARN)
		return
	end

	local buf = vim.api.nvim_create_buf(false, true)

	local ui = vim.api.nvim_list_uis()[1]
	local width = math.floor(ui.width * 0.92)
	local height = math.floor(ui.height * 0.88)
	local row = math.floor((ui.height - height) / 2)
	local col = math.floor((ui.width - width) / 2)

	local win = vim.api.nvim_open_win(buf, true, {
		relative = "editor",
		width = width,
		height = height,
		row = row,
		col = col,
		style = "minimal",
		border = "rounded",
		title = " lazygit ",
		title_pos = "center",
	})

	-- Close float and wipe buffer on lazygit exit
	vim.fn.termopen("lazygit", {
		on_exit = function()
			if vim.api.nvim_win_is_valid(win) then
				vim.api.nvim_win_close(win, true)
			end
			if vim.api.nvim_buf_is_valid(buf) then
				vim.api.nvim_buf_delete(buf, { force = true })
			end
		end,
	})

	vim.cmd("startinsert")
end

vim.keymap.set("n", "<leader>gg", open_lazygit, { desc = "[G]it La[z]ygit" })

return {}
