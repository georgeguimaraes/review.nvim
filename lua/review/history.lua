local M = {}

local reviewed = require("review.reviewed")
local storage = require("review.storage")

local function current_hash(view)
  if vim.api.nvim_get_current_buf() == view.bufnr then
    local node = view.tree:get_node()
    if node then
      return node.data.hash or node.data.commit_hash
    end
  end
  return view.data.current_commit
end

-- CodeDiff loads the files of a collapsed commit on demand.
function M.select(view, hash, path, done)
  local commit = view.tree:get_node("commit:" .. hash)
  if not commit then
    return false
  end
  view.load_commit_files(commit, function(err)
    if err or vim.api.nvim_get_current_tabpage() ~= view.tabpage then
      return
    end
    local row = view.tree:get_node("commit:" .. hash)
    if not row then
      return
    end
    local files = view.data.files[hash] or {}
    if #files == 0 and view.is_hidden then
      require("codediff.ui.history").toggle_visibility(view)
    end
    if row._line and not view.is_hidden and view.winid and vim.api.nvim_win_is_valid(view.winid) then
      vim.api.nvim_win_set_cursor(view.winid, { row._line, 0 })
      if #files == 0 then
        -- Empty commits have no diff. Keep navigation and marking on the commit row.
        vim.api.nvim_set_current_win(view.winid)
        return
      end
    end
    for _, file in ipairs(files) do
      if not path or file.path == path or file.old_path == path then
        local node = view.tree:get_node("file:" .. hash .. ":" .. file.path)
        if node then
          view.on_file_select(node.data)
          if done then
            done()
          end
          return
        end
      end
    end
    vim.notify("No matching file in this commit", vim.log.levels.WARN, { title = "review.nvim" })
  end)
  return true
end

function M.navigate(view, direction)
  local commits = view.data.commits
  local hash = current_hash(view)
  local step = direction == "next" and 1 or -1
  local start = step == 1 and 0 or #commits + 1
  for i, commit in ipairs(commits) do
    if commit.hash == hash then
      start = i
      break
    end
  end
  local marks = reviewed.get_marks()
  for i = 1, #commits do
    local target = commits[(start - 1 + step * i) % #commits + 1].hash
    if target ~= hash and not marks["commit:" .. target] then
      return M.select(view, target)
    end
  end
  local all = not hash or marks["commit:" .. hash]
  vim.notify(all and "All commits reviewed" or "No other unreviewed commits", vim.log.levels.INFO, { title = "review.nvim" })
  return false
end

function M.redraw(view)
  view.review_marks = reviewed.get_marks()
  view.tree:render()
end

function M.toggle_current(view)
  local hash = current_hash(view)
  if not hash then
    return false
  end
  local key = "commit:" .. hash
  local marks = reviewed.get_marks()
  if marks[key] then
    marks[key] = nil
  else
    marks[key] = os.time()
  end
  storage.save_reviewed(marks)
  M.redraw(view)
  return marks[key] ~= nil and M.navigate(view, "next")
end

function M.attach(view)
  -- History has no formatter option. Decorate only this review's tree.
  if not view.review_marks then
    local prepare = view.tree._prepare_node
    view.tree._prepare_node = function(node)
      local line = prepare(node)
      if node.data.type == "commit" and view.review_marks[node:get_id()] then
        table.insert(line._segments, 1, { text = "✓ ", hl = "ReviewReviewed" })
      end
      return line
    end
    local km = require("review.config").get().keymaps
    local function map(key, callback, desc)
      if key and key ~= "" then
        vim.keymap.set("n", key, callback, { buffer = view.bufnr, silent = true, nowait = true, desc = desc })
      end
    end
    map(km.readonly_toggle_reviewed, function() M.toggle_current(view) end, "Toggle commit reviewed")
    map(km.next_file, function() M.navigate(view, "next") end, "Next unreviewed commit")
    map(km.prev_file, function() M.navigate(view, "prev") end, "Previous unreviewed commit")
  end
  M.redraw(view)
end

return M
