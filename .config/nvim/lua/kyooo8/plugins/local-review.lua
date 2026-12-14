return {
	{
		dir = "~/dev/tools/local-review",
		name = "local-review",
		cmd = { "LocalReview", "LocalReviewCopy" },
		keys = {
			{ "<leader>gv", "<cmd>LocalReview<cr>", desc = "Review local changes" },
		},
		config = function()
			require("local-review").setup()
		end,
	},
}
