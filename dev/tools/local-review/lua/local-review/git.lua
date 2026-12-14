local diff = require("local-review.diff")
local M = {}

local function run(args, cwd, allowed_codes)
  local result = vim.system(args, { cwd = cwd, text = true }):wait()
  allowed_codes = allowed_codes or { [0] = true }
  if not allowed_codes[result.code] then
    error((result.stderr or "git command failed"):gsub("%s+$", ""))
  end
  return result.stdout or ""
end

function M.root()
  local result = vim.system({ "git", "rev-parse", "--show-toplevel" }, { text = true }):wait()
  if result.code ~= 0 then return nil end
  return (result.stdout or ""):gsub("%s+$", "")
end

local function untracked(root, context, selected_path)
  local output = run({ "git", "ls-files", "--others", "--exclude-standard", "-z" }, root)
  local chunks = {}
  for _, path in ipairs(vim.split(output, "\0", { plain = true, trimempty = true })) do
    if not selected_path or selected_path == path then
      table.insert(chunks, run({
        "git", "diff", "--no-index", "--no-color", "--unified=" .. context,
        "--", "/dev/null", path,
      }, root, { [0] = true, [1] = true }))
    end
  end
  return table.concat(chunks)
end

function M.changed_files(root, context, selected_path)
  context = context or 3
  local pathspec = selected_path and { "--", selected_path } or { "--" }
  local args = {
    "git", "diff", "--find-renames", "--no-ext-diff", "--no-color",
    "--unified=" .. context, "HEAD",
  }
  vim.list_extend(args, pathspec)
  local result = vim.system(args, { cwd = root, text = true }):wait()
  local tracked
  if result.code == 0 then
    tracked = result.stdout or ""
  else
    local staged = { "git", "diff", "--cached", "--find-renames", "--no-color", "--unified=" .. context }
    vim.list_extend(staged, pathspec)
    local unstaged = { "git", "diff", "--find-renames", "--no-color", "--unified=" .. context }
    vim.list_extend(unstaged, pathspec)
    tracked = run(staged, root) .. run(unstaged, root)
  end
  return diff.parse(tracked .. untracked(root, context, selected_path))
end

return M
