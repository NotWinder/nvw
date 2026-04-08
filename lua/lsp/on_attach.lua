-- LSP on_attach handler
-- Sets up keybindings, inlay hints, codelens, and document highlights
return function(client, bufnr)
	local nmap = function(keys, func, desc)
		if desc then
			desc = "LSP: " .. desc
		end
		vim.keymap.set("n", keys, func, { buffer = bufnr, desc = desc })
	end

	nmap("<leader>vrn", vim.lsp.buf.rename, "[R]e[n]ame")
	nmap("<leader>vca", vim.lsp.buf.code_action, "[C]ode [A]ction")
	nmap("gd", vim.lsp.buf.definition, "[G]oto [D]efinition")

	-- Telescope-powered LSP navigation (lazy.nvim loads telescope on demand)
	nmap("gr", function()
		require("telescope.builtin").lsp_references()
	end, "[G]oto [R]eferences")
	nmap("gI", function()
		require("telescope.builtin").lsp_implementations()
	end, "[G]oto [I]mplementation")
	nmap("<leader>ds", function()
		require("telescope.builtin").lsp_document_symbols()
	end, "[D]ocument [S]ymbols")
	nmap("<leader>ws", function()
		require("telescope.builtin").lsp_dynamic_workspace_symbols()
	end, "[W]orkspace [S]ymbols")

	nmap("<leader>D", vim.lsp.buf.type_definition, "Type [D]efinition")
	nmap("K", vim.lsp.buf.hover, "Hover Documentation")
	nmap("<C-k>", vim.lsp.buf.signature_help, "Signature Documentation")
	nmap("gD", vim.lsp.buf.declaration, "[G]oto [D]eclaration")
	nmap("<leader>vwa", vim.lsp.buf.add_workspace_folder, "[W]orkspace [A]dd Folder")
	nmap("<leader>vwr", vim.lsp.buf.remove_workspace_folder, "[W]orkspace [R]emove Folder")

	-- View diagnostics for current line
	nmap("<leader>vd", function()
		local diags = vim.diagnostic.get(bufnr, { lnum = vim.api.nvim_win_get_cursor(0)[1] - 1 })
		if #diags == 0 then
			print("No diagnostics on this line")
		else
			vim.diagnostic.open_float()
		end
	end, "[V]iew [d]iagnostic")

	nmap("<leader>vrr", vim.lsp.buf.references, "[V]iew [r]eferences")

	nmap("[d", function()
		vim.diagnostic.jump({ count = -1, float = true })
	end, "Previous diagnostic")

	nmap("]d", function()
		vim.diagnostic.jump({ count = 1, float = true })
	end, "Next diagnostic")

	nmap("<leader>wl", function()
		print(vim.inspect(vim.lsp.buf.list_workspace_folders()))
	end, "[W]orkspace [L]ist Folders")

	-- Format command using conform for consistency
	vim.api.nvim_buf_create_user_command(bufnr, "Format", function(_)
		local ok, conform = pcall(require, "conform")
		if ok then
			conform.format({ bufnr = bufnr, lsp_format = "fallback" })
		else
			vim.lsp.buf.format()
		end
	end, { desc = "Format current buffer with conform or LSP" })

	-- Document highlight on cursor hold (if supported)
	if client.server_capabilities.documentHighlightProvider then
		local group = vim.api.nvim_create_augroup("lsp_doc_highlight_" .. bufnr, { clear = true })
		vim.api.nvim_create_autocmd({ "CursorHold", "CursorHoldI" }, {
			buffer = bufnr,
			group = group,
			callback = vim.lsp.buf.document_highlight,
		})
		vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
			buffer = bufnr,
			group = group,
			callback = vim.lsp.buf.clear_references,
		})
	end

	-- Inlay hints support (Neovim 0.10+)
	if client.server_capabilities.inlayHintProvider and vim.lsp.inlay_hint then
		vim.lsp.inlay_hint.enable(true, { bufnr = bufnr })

		-- Toggle keybind for inlay hints
		nmap("<leader>ih", function()
			local enabled = vim.lsp.inlay_hint.is_enabled({ bufnr = bufnr })
			vim.lsp.inlay_hint.enable(not enabled, { bufnr = bufnr })
		end, "Toggle [I]nlay [H]ints")
	end

    -- Codelens support (optional, for LSPs like gopls)
    if client.server_capabilities.codeLensProvider and vim.lsp.codelens then
        local codelens = vim.lsp.codelens

        -- Prefer the modern `enable` API when available, but fall back safely
        -- to older APIs if the runtime doesn't provide it to avoid hard errors.
        if type(codelens.enable) == "function" then
            pcall(codelens.enable, true, { bufnr = bufnr })
        elseif type(codelens.refresh) == "function" then
            -- Deprecated in newer Neovim, use only as a safe fallback.
            pcall(codelens.refresh)
        end

        if type(codelens.run) == "function" then
            nmap("<leader>cl", codelens.run, "Run [C]ode[l]ens")
        end
    end
end
