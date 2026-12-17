vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

local keymap = vim.keymap

keymap.set("i", "jk", "<Esc>", { noremap = true })
keymap.set("n", ";", ":")
keymap.set("n", ":", ";")

keymap.set("n", "nh", ":nohl<CR>", { desc = "Clear search highlights" })

keymap.set("n", "<leader>+", "<C-a>", { desc = "Increment" })
keymap.set("n", "<leader>-", "<C-x>", { desc = "Decrement" })

local function copy_project_path(format)
	local path = vim.api.nvim_buf_get_name(0)
	if path == "" or vim.bo.buftype ~= "" then
		vim.notify("No file to copy a path for", vim.log.levels.WARN)
		return
	end

	local root = vim.fs.root(path, { { ".git", ".jj" } }) or vim.fn.getcwd()
	path = vim.fs.relpath(root, path) or path
	vim.fn.setreg("+", format and format(path) or path, "v")
end

keymap.set("n", "<leader>..", copy_project_path, { desc = "Copy project-relative file path" })
keymap.set("n", "<leader>./", function()
	copy_project_path(function(path)
		return vim.fs.dirname(path) or "."
	end)
end, { desc = "Copy project-relative directory path" })
keymap.set("n", "<leader>.l", function()
	copy_project_path(function(path)
		return ("%s:%d"):format(path, vim.api.nvim_win_get_cursor(0)[1])
	end)
end, { desc = "Copy project-relative file path with line number" })

keymap.set("n", "si", "<cmd>vsplit<CR>")
keymap.set("n", "su", "<cmd>split<CR>")
keymap.set("n", "sh", "<C-w>h")
keymap.set("n", "sj", "<C-w>j")
keymap.set("n", "sk", "<C-w>k")
keymap.set("n", "sl", "<C-w>l")
keymap.set("n", "sH", "<C-w>H")
keymap.set("n", "sJ", "<C-w>J")
keymap.set("n", "sK", "<C-w>K")
keymap.set("n", "sL", "<C-w>L")
keymap.set("n", "sw", "10<C-w>>")
keymap.set("n", "sn", "10<C-w>-")
keymap.set("n", "sp", "10<C-w>+")
keymap.set("n", "ss", "10<C-w><")
keymap.set("n", "s,", "<C-w>R")
keymap.set("n", "s.", "<C-w>r")
keymap.set("n", "sq", "<cmd>close<CR>")

keymap.set("n", "tf", "<cmd>tabfirst<CR>")
keymap.set("n", "tn", "<cmd>tabn<CR>")
keymap.set("n", "tp", "<cmd>tabp<CR>")
keymap.set("n", "tl", "<cmd>tablast<CR>")
keymap.set("n", "tt", "<cmd>tabedit .<CR>")
keymap.set("n", "ts", "<cmd>tab split<CR>")
keymap.set("n", "tq", "<cmd>tabclose<CR>")

vim.keymap.set("n", "i", function()
	return vim.fn.len(vim.fn.getline(".")) ~= 0 and "i" or '"_cc'
end, { expr = true, silent = true })
vim.keymap.set("n", "A", function()
	return vim.fn.len(vim.fn.getline(".")) ~= 0 and "A" or '"_cc'
end, { expr = true, silent = true })

keymap.set({ "n", "v" }, "x", '"_x')
keymap.set({ "n", "v" }, "X", '"_d$')
keymap.set("n", "U", "<C-r>")
keymap.set("n", "M", "%")
keymap.set("x", "p", "P")
keymap.set("x", "y", "mzy`z")

keymap.set("v", "<", "<gv")
keymap.set("v", ">", ">gv")

keymap.set("n", "j", "<Plug>(accelerated_jk_gj)")
keymap.set("n", "k", "<Plug>(accelerated_jk_gk)")

vim.api.nvim_create_user_command("W", function()
	require("kyooo8.util.buffer").trim_trailing_blank_lines(vim.api.nvim_get_current_buf())
	vim.cmd("noautocmd w")
end, {})
