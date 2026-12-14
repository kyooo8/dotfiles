local git = require("local-review.git")
local diff = require("local-review.diff")

local M = {}
local namespace = vim.api.nvim_create_namespace("local-review")
local state

local status_labels = {
  added = "追加",
  deleted = "削除",
  renamed = "移動",
  modified = "変更",
}

local function notify(message, level)
  vim.notify(message, level or vim.log.levels.INFO, { title = "local-review" })
end

local function valid_window(window)
  return window and vim.api.nvim_win_is_valid(window)
end

local function line_key(line)
  local side = line.new_line and "new" or "old"
  return string.format("%s:%s", side, line.new_line or line.old_line or 0)
end

local function set_buffer_lines(buffer, lines)
  vim.bo[buffer].modifiable = true
  vim.api.nvim_buf_set_lines(buffer, 0, -1, false, #lines > 0 and lines or { "" })
  vim.bo[buffer].modifiable = false
end

local function map(buffer, modes, lhs, callback, description)
  vim.keymap.set(modes, lhs, callback, { buffer = buffer, silent = true, desc = description })
end

local function setup_highlights()
  local highlights = {
    LocalReviewBase = { fg = "#cdd6f4", bg = "#1e1e2e" },
    LocalReviewMuted = { fg = "#6c7086", bg = "#1e1e2e" },
    LocalReviewHeader = { fg = "#cba6f7", bg = "#181825", bold = true },
    LocalReviewFile = { fg = "#89b4fa", bg = "#313244" },
    LocalReviewSelected = { fg = "#cba6f7", bg = "#45475a", bold = true },
    LocalReviewAdd = { fg = "#a6e3a1", bg = "#24352f" },
    LocalReviewDelete = { fg = "#f38ba8", bg = "#3b2731" },
    LocalReviewHunk = { fg = "#b4befe", bg = "#313244" },
    LocalReviewComment = { fg = "#f9e2af", bg = "#313244" },
    LocalReviewCommentRange = { bg = "#45475a" },
  }
  for name, value in pairs(highlights) do
    vim.api.nvim_set_hl(0, name, vim.tbl_extend("force", { default = true }, value))
  end
end

local function close()
  if not state then return end
  local tab = state.tab
  state = nil
  if tab and vim.api.nvim_tabpage_is_valid(tab) then
    vim.api.nvim_set_current_tabpage(tab)
    vim.cmd("tabclose")
  end
end

local function toggle_window()
  if not state then return end
  local current = vim.api.nvim_get_current_win()
  vim.api.nvim_set_current_win(current == state.sidebar_win and state.detail_win or state.sidebar_win)
end

local function render_sidebar()
  if not state then return end
  local lines = {}
  for index, file in ipairs(state.files) do
    local selected = index == state.selected and "▶" or " "
    local viewed = state.viewed[file.path] and "✓" or " "
    local status = status_labels[file.status] or "変更"
    table.insert(lines, string.format("%s%s %-4s %s  +%d -%d", selected, viewed, status, file.path, file.additions, file.deletions))
  end
  set_buffer_lines(state.sidebar_buf, lines)
  vim.api.nvim_buf_clear_namespace(state.sidebar_buf, namespace, 0, -1)
  if state.files[state.selected] then
    vim.api.nvim_buf_set_extmark(state.sidebar_buf, namespace, state.selected - 1, 0, {
      line_hl_group = "LocalReviewSelected",
      hl_eol = true,
    })
  end
  local additions, deletions = diff.stats(state.files)
  vim.wo[state.sidebar_win].winbar = string.format(" %%#LocalReviewHeader# Changes %d  +%d -%d ", #state.files, additions, deletions)
end

local function comment_rows(comment)
  local start_row, end_row
  for row, line in pairs(state.row_meta) do
    local key = line_key(line)
    if key == comment.start_key then start_row = row end
    if key == comment.end_key then end_row = row end
  end
  if not start_row or not end_row then return nil end
  if start_row > end_row then start_row, end_row = end_row, start_row end
  return start_row, end_row
end

local function render_comments()
  for _, comment in ipairs(state.comments) do
    if comment.path == state.files[state.selected].path then
      local start_row, end_row = comment_rows(comment)
      if start_row then
        comment.display_start = start_row
        comment.display_end = end_row
        vim.api.nvim_buf_set_extmark(state.detail_buf, namespace, start_row - 1, 0, {
          end_row = end_row,
          line_hl_group = "LocalReviewCommentRange",
          hl_eol = true,
          priority = 30,
        })
        local location = comment.start_number == comment.end_number
            and tostring(comment.start_number)
          or string.format("%d-%d", comment.start_number, comment.end_number)
        vim.api.nvim_buf_set_extmark(state.detail_buf, namespace, end_row - 1, 0, {
          virt_lines = { { { string.format("  💬 %s: %s", location, comment.text), "LocalReviewComment" } } },
          virt_lines_above = false,
        })
      end
    end
  end
end

local function render_detail()
  if not state or not state.current_file then return end
  local buffer_lines = {}
  state.row_meta = {}
  for _, line in ipairs(state.current_file.lines) do
    table.insert(buffer_lines, line.text)
    state.row_meta[#buffer_lines] = line
  end
  set_buffer_lines(state.detail_buf, buffer_lines)
  vim.api.nvim_buf_clear_namespace(state.detail_buf, namespace, 0, -1)

  for row, line in ipairs(state.current_file.lines) do
    if line.kind == "hunk" then
      vim.api.nvim_buf_set_extmark(state.detail_buf, namespace, row - 1, 0, {
        line_hl_group = "LocalReviewHunk", hl_eol = true,
      })
    elseif line.kind == "meta" then
      vim.api.nvim_buf_set_extmark(state.detail_buf, namespace, row - 1, 0, {
        line_hl_group = "LocalReviewMuted", hl_eol = true,
      })
    else
      local marker = line.kind == "add" and "+" or line.kind == "delete" and "-" or " "
      local highlight = line.kind == "add" and "LocalReviewAdd"
        or line.kind == "delete" and "LocalReviewDelete" or "LocalReviewBase"
      local gutter = string.format("%4s %4s │%s", line.old_line or "", line.new_line or "", marker)
      vim.api.nvim_buf_set_extmark(state.detail_buf, namespace, row - 1, 0, {
        virt_text = { { gutter, highlight } },
        virt_text_pos = "inline",
        line_hl_group = highlight,
        hl_eol = true,
        priority = 10,
      })
    end
  end
  render_comments()
  local file = state.files[state.selected]
  local context = state.contexts[state.context_index]
  local context_label = context == 999999 and "全体" or (context .. "行")
  local path = file.status == "renamed" and (file.old_path .. " → " .. file.path) or file.path
  vim.wo[state.detail_win].winbar = string.format(
    " %%#LocalReviewFile# %s %s  +%d -%d  context:%s ",
    status_labels[file.status], path, file.additions, file.deletions, context_label
  )
end

local function load_file(index)
  if not state or not state.files[index] then return end
  state.selected = index
  local file = state.files[index]
  local context = state.contexts[state.context_index]
  local selected = git.changed_files(state.root, context, file.path)
  state.current_file = selected[1] or file
  render_sidebar()
  render_detail()
  vim.api.nvim_win_set_cursor(state.detail_win, { 1, 0 })
end

local function refresh()
  local selected_path = state.files[state.selected] and state.files[state.selected].path
  state.files = git.changed_files(state.root, 3)
  state.selected = 1
  for index, file in ipairs(state.files) do
    if file.path == selected_path then state.selected = index end
  end
  if #state.files == 0 then
    set_buffer_lines(state.sidebar_buf, { "変更はありません" })
    set_buffer_lines(state.detail_buf, { "変更はありません" })
    return
  end
  load_file(state.selected)
end

local function current_comment()
  local row = vim.api.nvim_win_get_cursor(state.detail_win)[1]
  for _, comment in ipairs(state.comments) do
    if comment.path == state.files[state.selected].path
      and comment.display_start and row >= comment.display_start and row <= comment.display_end then
      return comment
    end
  end
end

local function comment_target(visual)
  local start_row, start_col, end_row, end_col
  if visual then
    local left = vim.fn.getpos("v")
    local right = vim.fn.getpos(".")
    start_row, start_col, end_row, end_col = left[2], left[3] - 1, right[2], right[3] - 1
    if start_row > end_row or (start_row == end_row and start_col > end_col) then
      start_row, end_row = end_row, start_row
      start_col, end_col = end_col, start_col
    end
  else
    start_row = vim.api.nvim_win_get_cursor(state.detail_win)[1]
    end_row = start_row
    start_col = 0
    end_col = #(vim.api.nvim_buf_get_lines(state.detail_buf, start_row - 1, start_row, false)[1] or "")
  end

  local function is_code_row(row)
    local metadata = state.row_meta[row]
    return metadata and (metadata.new_line or metadata.old_line)
  end
  while start_row <= end_row and not is_code_row(start_row) do
    start_row = start_row + 1
  end
  while end_row >= start_row and not is_code_row(end_row) do
    end_row = end_row - 1
  end
  if start_row > end_row then return nil, "コード行を選択してください" end
  local first, last = state.row_meta[start_row], state.row_meta[end_row]
  local first_side = first.new_line and "new" or "old"
  local last_side = last.new_line and "new" or "old"
  if first_side ~= last_side then return nil, "追加行と削除行をまたぐコメントは作れません" end
  local selected_text = table.concat(vim.api.nvim_buf_get_lines(state.detail_buf, start_row - 1, end_row, false), "\n")
  return {
    path = state.files[state.selected].path,
    start_key = line_key(first),
    end_key = line_key(last),
    start_number = first.new_line or first.old_line,
    end_number = last.new_line or last.old_line,
    old_side = not first.new_line,
    start_col = start_col,
    end_col = end_col,
    selected_text = selected_text,
    start_row = start_row,
    end_row = end_row,
  }
end

local function open_comment(visual)
  local existing = current_comment()
  local target, err
  if existing and not visual then
    target = vim.deepcopy(existing)
  else
    target, err = comment_target(visual)
  end
  if not target then return notify(err, vim.log.levels.WARN) end

  local buffer = vim.api.nvim_create_buf(false, true)
  vim.bo[buffer].buftype = "prompt"
  vim.bo[buffer].bufhidden = "wipe"
  vim.api.nvim_buf_set_lines(buffer, 0, -1, false, { existing and existing.text or "" })
  local width = math.max(24, math.min(72, vim.api.nvim_win_get_width(state.detail_win) - 8))
  local top = vim.fn.line("w0", state.detail_win)
  local row = math.max(1, math.min(vim.api.nvim_win_get_height(state.detail_win) - 3, target.end_row - top + 2))
  local window = vim.api.nvim_open_win(buffer, true, {
    relative = "win", win = state.detail_win, row = row, col = 10,
    width = width, height = 1, style = "minimal", border = "rounded",
    title = existing and " コメントを編集 " or " コメントを追加 ", title_pos = "left",
  })
  vim.wo[window].winhighlight = "Normal:LocalReviewComment,FloatBorder:LocalReviewComment,FloatTitle:LocalReviewComment"
  vim.api.nvim_win_set_cursor(window, { 1, #(existing and existing.text or "") })

  local function close_editor()
    if vim.api.nvim_win_is_valid(window) then vim.api.nvim_win_close(window, true) end
    if valid_window(state.detail_win) then vim.api.nvim_set_current_win(state.detail_win) end
  end
  local function submit()
    local text = (vim.api.nvim_buf_get_lines(buffer, 0, -1, false)[1] or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if text == "" then return notify("コメントを入力してください", vim.log.levels.WARN) end
    if existing then
      existing.text = text
    else
      target.text = text
      table.insert(state.comments, target)
    end
    close_editor()
    render_detail()
  end
  map(buffer, { "i", "n" }, "<CR>", submit, "Save review comment")
  map(buffer, { "i", "n" }, "<Esc>", close_editor, "Cancel review comment")
  vim.cmd("startinsert!")
end

local function delete_comment()
  local comment = current_comment()
  if not comment then return notify("この位置にコメントはありません", vim.log.levels.WARN) end
  for index, candidate in ipairs(state.comments) do
    if candidate == comment then table.remove(state.comments, index) break end
  end
  render_detail()
end

function M.copy_reviews()
  if not state or #state.comments == 0 then return notify("コピーするコメントがありません", vim.log.levels.WARN) end
  local output = {}
  for _, comment in ipairs(state.comments) do
    local location = comment.start_number == comment.end_number
        and ("line:" .. comment.start_number)
      or string.format("lines:%d-%d", comment.start_number, comment.end_number)
    local suffix = comment.old_side and " (削除前)" or ""
    table.insert(output, string.format("%s %s%s %s", comment.path, location, suffix, comment.text))
  end
  local text = table.concat(output, "\n")
  vim.fn.setreg('"', text)
  pcall(vim.fn.setreg, "+", text)
  notify(string.format("%d件のレビューをコピーしました", #state.comments))
end

local function setup_mappings()
  map(state.sidebar_buf, "n", "<CR>", function()
    load_file(vim.api.nvim_win_get_cursor(state.sidebar_win)[1])
    vim.api.nvim_set_current_win(state.detail_win)
  end, "Open changed file")
  map(state.sidebar_buf, "n", "m", function()
    local index = vim.api.nvim_win_get_cursor(state.sidebar_win)[1]
    local file = state.files[index]
    if file then state.viewed[file.path] = not state.viewed[file.path]; render_sidebar() end
  end, "Toggle viewed")
  map(state.sidebar_buf, "n", "r", refresh, "Refresh review")
  map(state.sidebar_buf, "n", "<Tab>", toggle_window, "Switch review pane")
  map(state.sidebar_buf, "n", "q", close, "Close local review")

  map(state.detail_buf, { "n", "x" }, "c", function() open_comment(vim.fn.mode():match("[vV\22]") ~= nil) end, "Add/edit review comment")
  map(state.detail_buf, "n", "x", delete_comment, "Delete review comment")
  map(state.detail_buf, "n", "gy", M.copy_reviews, "Copy all reviews")
  map(state.detail_buf, "n", "u", function()
    state.context_index = state.context_index % #state.contexts + 1
    load_file(state.selected)
  end, "Expand diff context")
  map(state.detail_buf, "n", "r", refresh, "Refresh review")
  map(state.detail_buf, "n", "<Tab>", toggle_window, "Switch review pane")
  map(state.detail_buf, "n", "q", close, "Close local review")
end

function M.open()
  if state then close() end
  local root = git.root()
  if not root then return notify("Gitリポジトリ内で実行してください", vim.log.levels.ERROR) end
  local ok, files = pcall(git.changed_files, root, 3)
  if not ok then return notify(files, vim.log.levels.ERROR) end

  vim.cmd("tabnew")
  local detail_win = vim.api.nvim_get_current_win()
  local detail_buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_win_set_buf(detail_win, detail_buf)
  vim.cmd("topleft 36vnew")
  local sidebar_win = vim.api.nvim_get_current_win()
  local sidebar_buf = vim.api.nvim_get_current_buf()

  state = {
    root = root, files = files, selected = 1, comments = {}, viewed = {},
    contexts = { 3, 10, 30, 999999 }, context_index = 1,
    tab = vim.api.nvim_get_current_tabpage(),
    sidebar_win = sidebar_win, sidebar_buf = sidebar_buf,
    detail_win = detail_win, detail_buf = detail_buf,
  }
  for _, buffer in ipairs({ sidebar_buf, detail_buf }) do
    vim.bo[buffer].buftype = "nofile"
    vim.bo[buffer].bufhidden = "wipe"
    vim.bo[buffer].swapfile = false
    vim.bo[buffer].modifiable = false
  end
  vim.bo[sidebar_buf].filetype = "localreview-tree"
  vim.bo[detail_buf].filetype = "localreview"
  vim.wo[sidebar_win].number = false
  vim.wo[sidebar_win].relativenumber = false
  vim.wo[sidebar_win].signcolumn = "no"
  vim.wo[detail_win].number = false
  vim.wo[detail_win].relativenumber = false
  vim.wo[detail_win].signcolumn = "no"
  setup_mappings()
  if #files == 0 then
    set_buffer_lines(sidebar_buf, { "変更はありません" })
    set_buffer_lines(detail_buf, { "変更はありません" })
  else
    load_file(1)
  end
  vim.api.nvim_set_current_win(sidebar_win)
end

function M.setup(_) setup_highlights() end

setup_highlights()
return M
