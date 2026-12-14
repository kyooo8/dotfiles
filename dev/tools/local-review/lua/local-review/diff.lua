local M = {}

local function strip_prefix(path)
  if vim.startswith(path, "a/") or vim.startswith(path, "b/") then
    return path:sub(3)
  end
  return path
end

function M.parse(text)
  local files = {}
  local file
  local old_line
  local new_line

  for _, value in ipairs(vim.split(text, "\n", { plain = true })) do
    if vim.startswith(value, "diff --git ") then
      local old_path, path = value:match("^diff %-%-git a/(.+) b/(.+)$")
      file = {
        path = path or "",
        old_path = old_path or "",
        status = "modified",
        lines = {},
        additions = 0,
        deletions = 0,
      }
      table.insert(files, file)
      old_line = nil
      new_line = nil
    elseif file then
      if vim.startswith(value, "new file mode ") then
        file.status = "added"
      elseif vim.startswith(value, "deleted file mode ") then
        file.status = "deleted"
      elseif vim.startswith(value, "rename from ") then
        file.status = "renamed"
        file.old_path = value:sub(#"rename from " + 1)
      elseif vim.startswith(value, "rename to ") then
        file.status = "renamed"
        file.path = value:sub(#"rename to " + 1)
      end

      if vim.startswith(value, "--- ") then
        local path = value:sub(5)
        if path ~= "/dev/null" then
          file.old_path = strip_prefix(path)
          if file.path == "" then file.path = file.old_path end
        end
      elseif vim.startswith(value, "+++ ") then
        local path = value:sub(5)
        if path ~= "/dev/null" then file.path = strip_prefix(path) end
      end

      local old_start, new_start = value:match("^@@ %-(%d+)[^ ]* %+(%d+)[^ ]* @@")
      if old_start then
        old_line = tonumber(old_start)
        new_line = tonumber(new_start)
        table.insert(file.lines, { kind = "hunk", text = value })
      elseif old_line and new_line then
        local marker = value:sub(1, 1)
        if marker == "+" then
          table.insert(file.lines, { kind = "add", text = value:sub(2), new_line = new_line })
          file.additions = file.additions + 1
          new_line = new_line + 1
        elseif marker == "-" then
          table.insert(file.lines, { kind = "delete", text = value:sub(2), old_line = old_line })
          file.deletions = file.deletions + 1
          old_line = old_line + 1
        elseif marker == " " then
          table.insert(file.lines, { kind = "context", text = value:sub(2), old_line = old_line, new_line = new_line })
          old_line = old_line + 1
          new_line = new_line + 1
        elseif value == "\\ No newline at end of file" then
          table.insert(file.lines, { kind = "meta", text = value })
        end
      elseif value:match("^(new file mode|deleted file mode|similarity index|rename from|rename to)") then
        table.insert(file.lines, { kind = "meta", text = value })
      end
    end
  end

  return vim.tbl_filter(function(entry) return entry.path ~= "" end, files)
end

function M.stats(files)
  local additions, deletions = 0, 0
  for _, file in ipairs(files) do
    additions = additions + file.additions
    deletions = deletions + file.deletions
  end
  return additions, deletions
end

return M
