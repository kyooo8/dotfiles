local function dirs()
	local items = { "." }

	if vim.fn.executable("fd") == 1 then
		vim.list_extend(
			items,
			vim.fn.systemlist({
				"fd",
				"--color=never",
				"--type",
				"d",
				"--hidden",
				"--exclude",
				".git",
				"--exclude",
				".jj",
			})
		)
		return items
	end

	local cwd = vim.uv.cwd()
	local function scan(dir)
		for name, type in vim.fs.dir(dir) do
			if type == "directory" and name ~= ".git" and name ~= ".jj" then
				local path = vim.fs.joinpath(dir, name)
				items[#items + 1] = vim.fs.relpath(cwd, path) or path
				scan(path)
			end
		end
	end

	scan(cwd)
	return items
end

local function pick_dir(prompt, on_select)
	vim.ui.select(dirs(), { prompt = prompt }, function(dir)
		if not dir or dir == "" then
			return
		end

		on_select(vim.fs.normalize(vim.fn.fnamemodify(dir, ":p")))
	end)
end

local function files_in_selected_dir()
	pick_dir("Files dir> ", function(dir)
		Snacks.picker.files({ cwd = dir })
	end)
end

local function grep_in_selected_dir()
	pick_dir("Grep dir> ", function(dir)
		Snacks.picker.grep({ cwd = dir })
	end)
end

local function todo_comments(opts)
	require("lazy").load({ plugins = { "todo-comments.nvim" } })
	Snacks.picker.sources.todo_comments = require("todo-comments.snacks").source
	Snacks.picker.pick("todo_comments", opts)
end

local function todos_in_selected_dir()
	pick_dir("Todos dir> ", function(dir)
		todo_comments({ cwd = dir })
	end)
end

return {
	"folke/snacks.nvim",
	priority = 1000,
	lazy = false,
	keys = {
		{
			"<leader>lg",
			function()
				Snacks.lazygit()
			end,
			desc = "Open Lazygit",
		},
		{
			"<leader>ff",
			function()
				Snacks.picker.files()
			end,
			desc = "Find files in cwd",
		},
		{ "<leader>fF", files_in_selected_dir, desc = "Find files in selected dir" },
		{
			"<leader>fb",
			function()
				Snacks.picker.buffers()
			end,
			desc = "Find open buffers",
		},
		{
			"<leader>fr",
			function()
				Snacks.picker.recent()
			end,
			desc = "Find recent files",
		},
		{
			"<leader>fs",
			function()
				Snacks.picker.grep()
			end,
			desc = "Find string in cwd",
		},
		{ "<leader>fS", grep_in_selected_dir, desc = "Find string in selected dir" },
		{
			"<leader>fc",
			function()
				Snacks.picker.grep_word()
			end,
			desc = "Find word under cursor in cwd",
			mode = { "n", "x" },
		},
		{
			"<leader>ft",
			function()
				todo_comments()
			end,
			desc = "Find todos",
		},
		{ "<leader>fT", todos_in_selected_dir, desc = "Find todos in selected dir" },
		{
			"<leader>fk",
			function()
				require("kyooo8.cheatsheet").open()
			end,
			desc = "Cheatsheet (surround / motion)",
		},
		{
			"<leader>fd",
			function()
				Snacks.picker.lsp_symbols()
			end,
			desc = "Find symbols in current file",
		},
		{
			"<leader>zz",
			function()
				Snacks.zen()
			end,
			desc = "Zen Mode",
		},
		{
			"<leader>zc",
			function()
				Snacks.zen.zoom()
			end,
			desc = "Zoom Window",
		},
		{
			"<leader>to",
			function()
				Snacks.terminal()
			end,
			desc = "Toggle terminal (float)",
		},
		{
			"<leader>ti",
			function()
				Snacks.terminal(nil, { win = { position = "right" } })
			end,
			desc = "Toggle terminal (vsplit)",
		},
		{
			"<leader>tu",
			function()
				Snacks.terminal(nil, { win = { position = "bottom" } })
			end,
			desc = "Toggle terminal (split)",
		},
	},
	opts = {
		picker = {
			win = {
				input = {
					keys = {
						["H"] = { "toggle_hidden", mode = "n" },
						["I"] = { "toggle_ignored", mode = "n" },
					},
				},
				list = {
					keys = {
						["H"] = "toggle_hidden",
						["I"] = "toggle_ignored",
					},
				},
			},
		},
		input = {
			enabled = true,
		},
		scroll = {
			enabled = true,
		},
		words = {
			enabled = true,
		},
		zen = {},
		styles = {
			input = {
				border = "rounded",
				relative = "cursor",
				wo = {
					colorcolumn = "",
					conceallevel = 0,
					cursorline = true,
					foldenable = false,
					list = true,
					listchars = "precedes:…,extends:…",
					number = true,
					relativenumber = true,
					signcolumn = "yes",
					spell = false,
					wrap = false,
				},
			},
		},
	},
}
