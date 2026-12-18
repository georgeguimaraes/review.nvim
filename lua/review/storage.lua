local M = {}

local utils = require("review.utils")
local data_dir = vim.fn.stdpath("data") .. "/review"

---@return string|nil
function M.git_branch()
  if not utils.git_root() then
    return nil
  end
  local result = vim.fn.systemlist({ "git", "rev-parse", "--abbrev-ref", "HEAD" })
  return vim.v.shell_error == 0 and result[1] or nil
end

---@param str string
---@return string
local function hash(str)
  local h = 0
  for i = 1, #str do
    h = ((h * 31) + string.byte(str, i)) % 2147483647
  end
  return string.format("%x", h)
end

---@return string
function M.get_storage_path()
  if not utils.git_root() then
    return string.format("%s/dir-%s.json", data_dir, vim.fn.sha256(utils.project_root()))
  end
  return string.format("%s/%s.json", data_dir, hash(utils.storage_root()))
end

---Reviewed-file marks sit next to the comments, in their own file. Uses the
---cached git root: this is looked up on every explorer render.
---@return string|nil
function M.reviewed_path()
  local root = utils.git_root()
  return root and string.format("%s/%s.reviewed.json", data_dir, hash(root))
end

---Where releases before the per-repo store kept the current branch's comments.
---@return string|nil
function M.legacy_storage_path()
  local branch = M.git_branch()
  if not branch then
    return nil
  end
  pcall(vim.fn.mkdir, data_dir, "p")
  local safe_branch = branch:gsub("[^%w%-_]", "_")
  return string.format("%s/%s-%s.json", data_dir, hash(utils.storage_root()), safe_branch)
end

---@return string
function M.archive_dir()
  return data_dir .. "/archive"
end

-- Keep the lock across the read, change and rename. Do not run user callbacks here.
function M.with_lock(fn)
  vim.fn.mkdir(data_dir, "p")
  local lock = M.get_storage_path() .. ".lock"
  local deadline = vim.uv.hrtime() + 500e6
  while true do
    local ok, err, code = vim.uv.fs_mkdir(lock, 448)
    if ok then break end
    if code ~= "EEXIST" then error(err) end
    if vim.uv.hrtime() >= deadline then
      error("Review store is busy. Check for an abandoned lock at " .. lock)
    end
    vim.uv.sleep(5)
  end
  local ok, result = pcall(fn)
  assert(vim.uv.fs_rmdir(lock))
  if not ok then error(result, 0) end
  return result
end

---Move the live file into the archive so a close or clear never loses text.
---@return string|nil archived file path, nil when there was nothing to archive
function M.archive()
  local path = M.get_storage_path()
  if vim.fn.filereadable(path) == 0 then
    return nil
  end
  local dir = M.archive_dir()
  pcall(vim.fn.mkdir, dir, "p")
  local h = vim.fn.fnamemodify(path, ":t:r")
  -- Old releases copied branch stores during migration. Keep those backups
  -- out of the import path before removing the live store.
  if utils.git_root() then
    for _, legacy in ipairs(vim.fn.globpath(data_dir, h .. "-*.json", false, true)) do
      local backup = legacy .. ".migrated"
      assert(not vim.uv.fs_stat(backup), "Review backup already exists: " .. backup)
      assert(vim.uv.fs_rename(legacy, backup))
    end
  end
  local target = string.format("%s/%s-%s.json", dir, h, os.date("%Y%m%d-%H%M%S"))
  local n = 1
  while vim.fn.filereadable(target) == 1 do
    target = string.format("%s/%s-%s-%d.json", dir, h, os.date("%Y%m%d-%H%M%S"), n)
    n = n + 1
  end
  assert(vim.uv.fs_rename(path, target))
  return target
end

local function write_json(path, data)
  vim.fn.mkdir(data_dir, "p")
  local json = vim.fn.json_encode(data)
  local fd, tmp = vim.uv.fs_mkstemp(path .. ".XXXXXX")
  assert(fd, tmp)
  local written, err = vim.uv.fs_write(fd, json, 0)
  local closed, close_err = vim.uv.fs_close(fd)
  if written == #json and closed then
    local ok
    ok, err = vim.uv.fs_rename(tmp, path)
    if ok then return end
  end
  vim.uv.fs_unlink(tmp)
  error(err or close_err or "Incomplete write to " .. path)
end

---@param comments table
function M.save(comments)
  write_json(M.get_storage_path(), comments)
end

-- Archived exports are kept for 30 days. The live file never expires:
-- notes are meant to accumulate while you browse.
local ARCHIVE_EXPIRY_SECONDS = 30 * 24 * 60 * 60
local cleanup_scheduled = false

function M.cleanup_expired()
  local now = os.time()
  for _, filepath in ipairs(vim.fn.glob(M.archive_dir() .. "/*.json", false, true)) do
    local mtime = vim.fn.getftime(filepath)
    if mtime > 0 and (now - mtime) > ARCHIVE_EXPIRY_SECONDS then
      os.remove(filepath)
    end
  end
end

local function schedule_cleanup()
  if cleanup_scheduled then
    return
  end
  cleanup_scheduled = true
  vim.defer_fn(M.cleanup_expired, 0)
end

---@param path string
---@return table|nil
local function read_json(path)
  local file, err, code = io.open(path, "r")
  if not file and code == 2 then return nil end
  assert(file, err)
  local content = file:read("*a")
  file:close()
  local ok, data = pcall(vim.fn.json_decode, content)
  if not ok or type(data) ~= "table" then
    error("Invalid review data in " .. path)
  end
  return data
end

function M.load(locked)
  schedule_cleanup()
  local path = M.get_storage_path()
  local data = read_json(path)
  if data then return data end

  -- Move the legacy file only once. A later close must not restore it.
  local legacy = M.legacy_storage_path()
  if not legacy or vim.fn.filereadable(legacy) == 0 then return {} end
  if not locked then
    return M.with_lock(function() return M.load(true) end)
  end
  data = read_json(legacy)
  assert(vim.uv.fs_rename(legacy, path))
  return data
end

function M.clear()
  os.remove(M.get_storage_path())
  M.clear_reviewed()
end

function M.clear_reviewed()
  local path = M.reviewed_path()
  if path then
    os.remove(path)
  end
end

---@return table<string, number> reviewed_at by mark key
function M.load_reviewed()
  local path = M.reviewed_path()
  return path and read_json(path) or {}
end

---@param marks table<string, number>
function M.save_reviewed(marks)
  local path = M.reviewed_path()
  if path then
    write_json(path, vim.tbl_isempty(marks) and vim.empty_dict() or marks)
  end
end

return M
