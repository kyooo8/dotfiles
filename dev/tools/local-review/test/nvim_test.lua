local root = vim.fn.getcwd()
vim.opt.runtimepath:append(root)

local parser = require("local-review.diff")
local sample = [[diff --git a/app/index.tsx b/app/index.tsx
index 1111111..2222222 100644
--- a/app/index.tsx
+++ b/app/index.tsx
@@ -1,2 +1,2 @@
-const value = 1
+const value = "1"
 unchanged
]]

local files = parser.parse(sample)
assert(#files == 1, "one file should be parsed")
assert(files[1].path == "app/index.tsx", "path should be parsed")
assert(files[1].additions == 1 and files[1].deletions == 1, "stats should be parsed")
assert(files[1].lines[2].text == "const value = 1", "diff marker should not be part of buffer text")

vim.cmd.runtime("plugin/local-review.lua")
assert(vim.fn.exists(":LocalReview") == 2, "LocalReview command should exist")
assert(vim.fn.exists(":LocalReviewCopy") == 2, "LocalReviewCopy command should exist")

vim.cmd.cd(root .. "/._/manual-repo")
require("local-review").open()
assert(#vim.api.nvim_tabpage_list_wins(0) == 2, "review should open two panes")

local found_tree, found_detail = false, false
local detail_buffer, detail_window
for _, buffer in ipairs(vim.api.nvim_list_bufs()) do
  if vim.bo[buffer].filetype == "localreview-tree" then found_tree = true end
  if vim.bo[buffer].filetype == "localreview" then
    found_detail = true
    detail_buffer = buffer
    assert(#vim.api.nvim_buf_get_extmarks(buffer, -1, 0, -1, {}) > 0, "detail should have extmarks")
  end
end
assert(found_tree and found_detail, "review buffers should be created")

for _, window in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
  if vim.api.nvim_win_get_buf(window) == detail_buffer then detail_window = window end
end
vim.api.nvim_set_current_win(detail_window)
vim.api.nvim_win_set_cursor(detail_window, { 2, 0 })
vim.api.nvim_feedkeys("c", "x", false)
vim.wait(50)
assert(#vim.api.nvim_tabpage_list_wins(0) == 3, "comment editor should open inline")
vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Esc>", true, false, true), "x", false)
vim.wait(50)
assert(#vim.api.nvim_tabpage_list_wins(0) == 2, "comment editor should close with Escape")

vim.api.nvim_set_current_win(detail_window)
vim.api.nvim_win_set_cursor(detail_window, { 3, 0 })
vim.api.nvim_feedkeys("vllc", "x", false)
vim.wait(50)
assert(#vim.api.nvim_tabpage_list_wins(0) == 3, "Visual selection should open a comment editor")
local editor_buffer = vim.api.nvim_get_current_buf()
vim.api.nvim_buf_set_lines(editor_buffer, 0, -1, false, { "型を確認してください" })
vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<CR>", true, false, true), "x", false)
vim.wait(50)
assert(#vim.api.nvim_tabpage_list_wins(0) == 2, "Enter should save and close the comment editor")
require("local-review").copy_reviews()
assert(vim.fn.getreg('"'):match("型を確認してください"), "reviews should be copied as Markdown")

print("nvim tests passed")
