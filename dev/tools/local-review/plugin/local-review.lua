if vim.g.loaded_local_review then return end
vim.g.loaded_local_review = true

vim.api.nvim_create_user_command("LocalReview", function()
  require("local-review").open()
end, { desc = "Review local Git changes" })

vim.api.nvim_create_user_command("LocalReviewCopy", function()
  require("local-review").copy_reviews()
end, { desc = "Copy local review comments" })
