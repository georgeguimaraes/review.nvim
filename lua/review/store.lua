local M = {}

local storage = require("review.storage")
local config = require("review.config")

---@class Comment
---@field id string
---@field file string
---@field line number
---@field line_end? number
---@field side? "old"|"new"
---@field type "note"|"suggestion"|"issue"|"praise"
---@field text string
---@field created_at number
---@field commit? string full commit hash for history notes
---@field branch? string branch checked out when the comment was made

---@type table<string, Comment[]>
M.comments = {}

local id_counter = 0
local loaded_root

local function sequence(comment)
  return tonumber(comment.id:match("^comment_%d+_(%d+)")) or 0
end

function M.reset()
  M.comments = {}
  loaded_root = nil
end

function M.load(force)
  local root = require("review.utils").project_root()
  if not force and loaded_root == root then return false end
  M.comments = storage.load()
  loaded_root = root
  return true
end

-- Publish the new snapshot only after the write succeeds.
local function change(apply)
  local result = storage.with_lock(function()
    local latest = storage.load(true)
    local changed = apply(latest)
    if changed then storage.save(latest) end
    M.comments = latest
    loaded_root = require("review.utils").project_root()
    return changed
  end)
  if not result then
    vim.notify("This comment changed in another session. Check the latest notes and try again.", vim.log.levels.WARN, { title = "review.nvim" })
  end
  return result
end

local function find(data, id)
  for _, comments in pairs(data) do
    for i, comment in ipairs(comments) do
      if comment.id == id then return comment, i end
    end
  end
end

---@param file string
---@param line number
---@param type "note"|"suggestion"|"issue"|"praise"
---@param text string
---@param line_end? number
---@param side? "old"|"new"
---@param commit? string
---@return Comment|false
function M.add(file, line, type, text, line_end, side, commit)
  local branch = storage.git_branch()
  return change(function(latest)
    for _, comments in pairs(latest) do
      for _, c in ipairs(comments) do
        id_counter = math.max(id_counter, sequence(c))
      end
    end
    local comments = latest[file] or {}
    for _, c in ipairs(comments) do
      if c.commit == commit and (c.side or "new") == (side or "new")
        and c.line <= (line_end or line) and (c.line_end or c.line) >= line then
        return false
      end
    end
    id_counter = id_counter + 1
    local now = os.time()
    local comment = {
      id = string.format("comment_%d_%d_%d", now, id_counter, vim.uv.os_getpid()),
      file = file,
      line = line,
      line_end = (line_end and line_end ~= line) and line_end or nil,
      side = side or "new",
      type = type,
      text = text,
      created_at = now,
      branch = branch,
      commit = commit,
    }
    table.insert(comments, comment)
    latest[file] = comments
    return comment
  end)
end

---@param id string
---@return Comment|nil
function M.get(id)
  return (find(M.comments, id))
end

---@param file string
---@param side? "old"|"new"
---@param commit? string
---@return Comment[]
function M.get_for_file(file, side, commit)
  local filtered = {}
  for _, comment in ipairs(M.comments[file] or {}) do
    if comment.commit == commit and (not side or comment.line == 0 or (comment.side or "new") == side) then
      table.insert(filtered, comment)
    end
  end
  return filtered
end

---@param file string
---@param commit? string
---@return Comment|nil
function M.get_file_comment(file, commit)
  return M.get_at_line(file, 0, nil, commit)
end

---@param file string
---@param line number
---@param side? "old"|"new"
---@param commit? string
---@return Comment|nil
function M.get_at_line(file, line, side, commit)
  return M.get_overlapping(file, line, line, side, commit)
end

---@param file string
---@param start_line number
---@param end_line number
---@param side? "old"|"new"
---@param commit? string
---@return Comment|nil
function M.get_overlapping(file, start_line, end_line, side, commit)
  for _, comment in ipairs(M.get_for_file(file, side, commit)) do
    if comment.line <= end_line and (comment.line_end or comment.line) >= start_line then
      return comment
    end
  end
  return nil
end

-- A popup can outlive a focus refresh. Compare against the note it opened.
function M.update(id, text, new_type, expected)
  expected = expected or M.get(id)
  if not expected then return false end
  return change(function(latest)
    local comment = find(latest, id)
    if not vim.deep_equal(comment, expected) then return false end
    comment.text = text
    comment.type = new_type or comment.type
    return true
  end)
end

function M.move(id, line, line_end)
  local expected = M.get(id)
  if not expected then return false end
  return change(function(latest)
    local comment = find(latest, id)
    if not comment or comment.line ~= expected.line or comment.line_end ~= expected.line_end then
      return false
    end
    comment.line = line
    comment.line_end = (line_end and line_end ~= line) and line_end or nil
    return true
  end)
end

function M.delete(id, expected)
  expected = expected or M.get(id)
  if not expected then return false end
  return change(function(latest)
    local comment, index = find(latest, id)
    if not vim.deep_equal(comment, expected) then return false end
    local comments = latest[comment.file]
    table.remove(comments, index)
    if #comments == 0 then latest[comment.file] = nil end
    return true
  end)
end

local function by_file(a, b)
  if a.file ~= b.file then
    return a.file < b.file
  end
  return a.line < b.line
end

local function by_created(a, b)
  if a.created_at ~= b.created_at then
    return a.created_at < b.created_at
  end
  return sequence(a) < sequence(b)
end

---@return Comment[]
function M.get_all()
  local all = {}
  for _, comments in pairs(M.comments) do
    for _, comment in ipairs(comments) do
      table.insert(all, comment)
    end
  end
  local sort = config.get().export.sort
  if sort == "created" then
    table.sort(all, by_created)
  elseif type(sort) == "function" then
    table.sort(all, sort)
  else
    table.sort(all, by_file)
  end
  return all
end

---@return table<string, Comment[]>
function M.get_all_by_file()
  return M.comments
end

---@return number
function M.count()
  local count = 0
  for _, comments in pairs(M.comments) do
    count = count + #comments
  end
  return count
end

---Comments made on other branches than `branch`, grouped by branch name.
---@param branch string|nil
---@return table<string, number> counts by branch
function M.count_from_other_branches(branch)
  local counts = {}
  for _, comments in pairs(M.comments) do
    for _, comment in ipairs(comments) do
      if comment.branch and branch and comment.branch ~= branch then
        counts[comment.branch] = (counts[comment.branch] or 0) + 1
      end
    end
  end
  return counts
end

-- Never clear changes made while export callbacks were running.
function M.archive_and_clear(expected)
  local archived = storage.with_lock(function()
    if expected and (storage.get_storage_path() ~= expected.path
      or not vim.deep_equal(storage.load(true), expected.comments)
      or not vim.deep_equal(storage.load_reviewed(), expected.marks)) then
      return false
    end
    local path = storage.archive()
    storage.clear_reviewed()
    return path
  end)
  if archived == false then
    M.load(true)
    vim.notify("The review changed during export. Kept the live review.", vim.log.levels.WARN, { title = "review.nvim" })
    return false
  end
  M.reset()
  require("review.reviewed").reset()
  return archived
end

function M.clear()
  M.archive_and_clear()
end

return M
