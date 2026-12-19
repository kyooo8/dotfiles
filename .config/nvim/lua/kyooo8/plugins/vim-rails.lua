local function spec_path()
	local path = vim.fn.expand("%:p")
	if path:match("_spec%.rb$") then
		return path
	end
	local root = vim.fs.root(path, { "Gemfile", ".git" })
	if not root then
		return nil
	end
	local rel = vim.fs.relpath(root, path)
	if not rel then
		return nil
	end
	local candidates = {}
	if rel:match("^app/") then
		candidates[#candidates + 1] = "spec/" .. rel:gsub("^app/", ""):gsub("%.rb$", "_spec.rb")
	end
	candidates[#candidates + 1] = "spec/" .. rel:gsub("%.rb$", "_spec.rb")
	for _, candidate in ipairs(candidates) do
		local full = root .. "/" .. candidate
		if vim.fn.filereadable(full) == 1 then
			return full
		end
	end
	return nil
end

local function run_spec(nearest)
	local spec = spec_path()
	if not spec then
		vim.notify("対応する spec が見つからない", vim.log.levels.WARN)
		return
	end
	if vim.bo.modified and vim.fn.expand("%") ~= "" then
		vim.cmd("write")
	end
	local target = spec
	if nearest and vim.fn.expand("%:p"):match("_spec%.rb$") then
		target = spec .. ":" .. vim.api.nvim_win_get_cursor(0)[1]
	end
	local root = vim.fs.root(spec, { "Gemfile", ".git" }) or vim.fn.getcwd()
	local cmd = "bundle exec rspec " .. vim.fn.shellescape(target)
	if _G.Snacks and Snacks.terminal then
		Snacks.terminal(cmd, { cwd = root, win = { position = "bottom" } })
	else
		vim.cmd("botright split | terminal cd " .. vim.fn.shellescape(root) .. " && " .. cmd)
	end
end

return {
	"tpope/vim-rails",
	ft = { "ruby", "eruby" },
	dependencies = { "tpope/vim-projectionist" },
	keys = {
		{ "<leader>ra", "<cmd>A<cr>", desc = "Rails: alternate (spec)" },
		{ "<leader>rr", "<cmd>R<cr>", desc = "Rails: related (view/controller/schema)" },
		{ "<leader>ri", "<cmd>AV<cr>", desc = "Rails: alternate in vsplit" },
		{ "<leader>ru", "<cmd>AS<cr>", desc = "Rails: alternate in split" },
		{ "<leader>rm", ":Emodel ", desc = "Rails: model" },
		{ "<leader>rc", ":Econtroller ", desc = "Rails: controller" },
		{ "<leader>rv", ":Eview ", desc = "Rails: view" },
		{ "<leader>rs", ":Espec ", desc = "Rails: spec" },
		{ "<leader>rt", function() run_spec(false) end, desc = "Rails: run current spec" },
		{ "<leader>rT", function() run_spec(true) end, desc = "Rails: run nearest spec" },
	},
}
