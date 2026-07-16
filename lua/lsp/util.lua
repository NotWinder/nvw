-- LSP Utility functions
-- Provides helpers for Python path detection
local M = {}

-- Cache for Python paths per working directory
local python_path_cache = {}

--- Get the Python interpreter path for a project
--- Checks for virtualenv in order: VIRTUAL_ENV, .venv, venv, .virtualenv
---@param root_dir? string
---@return string Python interpreter path
function M.get_python_path(root_dir)
	local project_dir = type(root_dir) == "string" and root_dir or vim.fn.getcwd()

	-- Return cached path if available
	if python_path_cache[project_dir] then
		return python_path_cache[project_dir]
	end

	-- Check if we're in a virtualenv
	local venv = os.getenv("VIRTUAL_ENV")
	if venv and vim.fn.executable(venv .. "/bin/python") == 1 then
		python_path_cache[project_dir] = venv .. "/bin/python"
		return python_path_cache[project_dir]
	end

	-- Check common venv locations
	local venv_paths = {
		project_dir .. "/.venv/bin/python",
		project_dir .. "/venv/bin/python",
		project_dir .. "/.virtualenv/bin/python",
	}

	for _, path in ipairs(venv_paths) do
		if vim.fn.executable(path) == 1 then
			python_path_cache[project_dir] = path
			return path
		end
	end

	-- Fallback to system python
	python_path_cache[project_dir] = "python3"
	return "python3"
end

return M
