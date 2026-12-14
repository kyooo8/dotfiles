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
	},
}
