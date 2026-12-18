local M = {}

local store = require("review.store")
local export = require("review.export")
local hooks = require("review.hooks")
local popup = require("review.popup")
local marks = require("review.marks")
local utils = require("review.utils")

local function notify(msg, level)
  vim.notify(msg, level, { title = "review.nvim" })
end

-- Re-render after a change: the review's panes and, for notes, the buffer
-- the comment was made in (captured before the popup takes focus).
local function refresh_marks(bufnr)
  vim.schedule(function()
    marks.refresh()
    marks.render_plain_buffer(bufnr)
  end)
end

---@param initial_type? "note"|"suggestion"|"issue"|"praise"
function M.add_at_cursor(initial_type)
  local target_buf = vim.api.nvim_get_current_buf()
  local file, line, side, commit = hooks.get_cursor_position()
  if not file or not line then
    notify("Could not determine cursor position", vim.log.levels.WARN)
    return
  end

  local existing = store.get_at_line(file, line, side, commit)
  if existing then
    notify("Comment already exists at this line. Use edit instead.", vim.log.levels.WARN)
    return
  end

  popup.open(initial_type or "note", nil, function(comment_type, text)
    if comment_type and text then
      local saved = store.add(file, line, comment_type, text, nil, side, commit)
      refresh_marks(target_buf)
      if not saved then return false end
      notify(string.format("Added %s comment", comment_type), vim.log.levels.INFO)
    end
  end)
end

-- Alias for backwards compatibility
function M.add_with_menu()
  M.add_at_cursor()
end

---@param initial_type? "note"|"suggestion"|"issue"|"praise"
function M.file_comment(initial_type)
  local target_buf = vim.api.nvim_get_current_buf()
  local file, _, _, commit = hooks.get_cursor_position()
  if not file then
    notify("Could not determine file", vim.log.levels.WARN)
    return
  end

  local existing = store.get_file_comment(file, commit)
  if existing then
    popup.open(existing.type, existing.text, function(new_type, text)
      if new_type and text then
        local saved = store.update(existing.id, text, new_type, existing)
        refresh_marks(target_buf)
        if not saved then return false end
        notify("File comment updated", vim.log.levels.INFO)
      end
    end)
  else
    popup.open(initial_type or "note", nil, function(comment_type, text)
      if comment_type and text then
        local saved = store.add(file, 0, comment_type, text, nil, nil, commit)
        refresh_marks(target_buf)
        if not saved then return false end
        notify(string.format("Added %s file comment", comment_type), vim.log.levels.INFO)
      end
    end)
  end
end

---@param initial_type? "note"|"suggestion"|"issue"|"praise"
---@param start_line? number defaults to the visual selection
---@param end_line? number
function M.add_for_range(initial_type, start_line, end_line)
  local target_buf = vim.api.nvim_get_current_buf()
  local file, side, commit
  if start_line and end_line then
    local _
    file, _, side, commit = hooks.get_cursor_position()
    if start_line > end_line then
      start_line, end_line = end_line, start_line
    end
  else
    file, start_line, end_line, side, commit = hooks.get_visual_range()
  end
  if not file or not start_line or not end_line then
    notify("Could not determine visual selection", vim.log.levels.WARN)
    return
  end

  local existing = store.get_overlapping(file, start_line, end_line, side, commit)
  if existing then
    notify("Comment already exists in this range. Use edit instead.", vim.log.levels.WARN)
    return
  end

  popup.open(initial_type or "note", nil, function(comment_type, text)
    if comment_type and text then
      local saved = store.add(file, start_line, comment_type, text, end_line, side, commit)
      refresh_marks(target_buf)
      if not saved then return false end
      notify(string.format("Added %s comment", comment_type), vim.log.levels.INFO)
    end
  end)
end

function M.edit_at_cursor()
  local target_buf = vim.api.nvim_get_current_buf()
  local file, line, side, commit = hooks.get_cursor_position()
  if not file or not line then
    notify("Could not determine cursor position", vim.log.levels.WARN)
    return
  end

  local comment = store.get_at_line(file, line, side, commit)
  if not comment and line == 1 then
    comment = store.get_file_comment(file, commit)
  end
  if not comment then
    notify("No comment at cursor position", vim.log.levels.WARN)
    return
  end

  popup.open(comment.type, comment.text, function(new_type, text)
    if new_type and text then
      local saved = store.update(comment.id, text, new_type, comment)
      refresh_marks(target_buf)
      if not saved then return false end
      notify("Comment updated", vim.log.levels.INFO)
    end
  end)
end

function M.delete_at_cursor()
  local target_buf = vim.api.nvim_get_current_buf()
  local file, line, side, commit = hooks.get_cursor_position()
  if not file or not line then
    notify("Could not determine cursor position", vim.log.levels.WARN)
    return
  end

  local comment = store.get_at_line(file, line, side, commit)
  if not comment and line == 1 then
    comment = store.get_file_comment(file, commit)
  end
  if not comment then
    notify("No comment at cursor position", vim.log.levels.WARN)
    return
  end

  vim.ui.select({ "Yes", "No" }, {
    prompt = "Delete this comment?",
  }, function(choice)
    if choice == "Yes" then
      local saved = store.delete(comment.id, comment)
      refresh_marks(target_buf)
      if saved then notify("Comment deleted", vim.log.levels.INFO) end
    end
  end)
end

local function goto_comment(direction)
  local file, line, side, commit = hooks.get_cursor_position()
  if not file or not line then
    return
  end

  local last = vim.api.nvim_buf_line_count(0)
  local nearest, distance = nil, math.huge
  for _, comment in ipairs(store.get_for_file(file, side, commit)) do
    local target = math.max(comment.line, 1)
    local delta = (target - line) * direction
    if target <= last and delta > 0 and delta < distance then
      nearest, distance = target, delta
    end
  end

  if nearest then
    vim.api.nvim_win_set_cursor(0, { nearest, 0 })
  else
    notify(direction == 1 and "No more comments in this file" or "No previous comments in this file", vim.log.levels.INFO)
  end
end

function M.goto_next()
  goto_comment(1)
end

function M.goto_prev()
  goto_comment(-1)
end

function M.list()
  store.load(true)
  local config = require("review.config").get()
  local all_comments = store.get_all()

  if #all_comments == 0 then
    notify("No comments yet", vim.log.levels.INFO)
    return
  end

  -- Build display items
  local items = {}
  for _, comment in ipairs(all_comments) do
    local type_info = config.comment_types[comment.type]
    local icon = type_info and type_info.icon or "●"
    local name = type_info and type_info.name or comment.type
    local location = export.location(comment)
    local display = string.format("%s %s [%s] %s", icon, location, name, comment.text)
    table.insert(items, { display = display, comment = comment })
  end

  -- Show picker
  vim.ui.select(items, {
    prompt = "Comments:",
    format_item = function(item)
      return item.display
    end,
  }, function(choice)
    if not choice then
      return
    end

    local comment = choice.comment

    local tab = vim.api.nvim_get_current_tabpage()
    local history = hooks.get_history(tab)
    local explorer = hooks.get_explorer(tab)
    local function jump()
      vim.defer_fn(function()
        if vim.api.nvim_get_current_tabpage() ~= tab or hooks.get_commit() ~= comment.commit then
          return
        end
        if history or explorer then
          local original, modified = require("codediff.ui.lifecycle").get_windows(tab)
          local win = comment.side == "old" and original or modified or original
          if win and vim.api.nvim_win_is_valid(win) then
            vim.api.nvim_set_current_win(win)
          end
        end
        pcall(vim.api.nvim_win_set_cursor, 0, { math.max(comment.line, 1), 0 })
      end, 100)
    end

    if comment.commit then
      if not history or not vim.t[tab].review_active
        or not require("review.history").select(history, comment.commit, comment.file, jump) then
        notify("Open :Review commits with a range that includes " .. comment.commit:sub(1, 8), vim.log.levels.WARN)
      end
      return
    elseif history then
      notify("Open this note outside the commit history tab.", vim.log.levels.WARN)
      return
    elseif explorer then
      local file_data
      for _, node in ipairs(require("codediff.ui.explorer.tree").get_all_files(explorer.tree)) do
        if node.data.path == comment.file then
          file_data = node.data
          break
        end
      end
      if not file_data then
        notify("Not in this review's file list: " .. comment.file, vim.log.levels.WARN)
        return
      end
      explorer.on_file_select(file_data)
    else
      vim.cmd.edit(vim.fn.fnameescape(vim.fs.joinpath(utils.project_root(), comment.file)))
    end

    jump()
  end)
end

return M
