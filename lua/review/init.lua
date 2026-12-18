local M = {}

local config = require("review.config")
local highlights = require("review.highlights")
local hooks = require("review.hooks")
local keymaps = require("review.keymaps")
local storage = require("review.storage")
local store = require("review.store")
local export = require("review.export")
local comments = require("review.comments")

local initialized = false
local augroup = nil

local function refresh_session(ev)
  local tab = ev.data and ev.data.tabpage or vim.api.nvim_get_current_tabpage()
  if not vim.t[tab].review_active then
    return
  end
  -- History selections do not emit CodeDiffFileSelect.
  local history_file = ev.event == "BufWinEnter" or ev.match == "CodeDiffVirtualFileLoaded"
  if history_file then
    if not hooks.get_history(tab) or vim.t[tab].review_refresh_pending then
      return
    end
    vim.t[tab].review_refresh_pending = true
  end
  -- CodeDiff announces the session before it replaces the placeholder buffers.
  vim.defer_fn(function()
    if history_file and vim.api.nvim_tabpage_is_valid(tab) then
      vim.t[tab].review_refresh_pending = nil
    end
    if vim.api.nvim_get_current_tabpage() ~= tab or not require("codediff.ui.lifecycle").get_session(tab) then
      return
    end
    if history_file or ev.match == "CodeDiffFileSelect" then
      hooks.on_file_changed(tab)
    else
      hooks.on_session_created(tab)
      require("review.reviewed").attach(tab)
    end
    keymaps.setup_keymaps(tab)
  end, 100)
end

---@param opts? ReviewConfig
function M.setup(opts)
  if initialized then
    return
  end

  config.setup(opts)
  highlights.setup()

  augroup = vim.api.nvim_create_augroup("review", { clear = true })

  vim.api.nvim_create_autocmd("TabLeave", {
    group = augroup,
    callback = function()
      if hooks.get_current_tabpage() then
        hooks.on_tab_leave()
      end
    end,
  })

  vim.api.nvim_create_autocmd("TabEnter", { group = augroup, callback = refresh_session })
  vim.api.nvim_create_autocmd("User", {
    group = augroup,
    pattern = { "CodeDiffOpen", "CodeDiffFileSelect", "CodeDiffVirtualFileLoaded" },
    callback = refresh_session,
  })

  vim.api.nvim_create_autocmd("BufWinEnter", {
    group = augroup,
    pattern = "codediff://*",
    callback = refresh_session,
  })

  local function load_project()
    if not store.load() then
      return
    end
    local marks = require("review.marks")
    marks.clear_all()
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      marks.render_plain_buffer(vim.api.nvim_win_get_buf(win))
    end
  end

  vim.api.nvim_create_autocmd({ "DirChanged", "WinEnter" }, {
    group = augroup,
    callback = load_project,
  })
  load_project()

  -- Notes live on ordinary files too: draw them whenever such a buffer shows up
  vim.api.nvim_create_autocmd("BufWinEnter", {
    group = augroup,
    callback = function(ev)
      local file = hooks.plain_buffer_file(ev.buf)
      if not file then
        return
      end
      local orig_buf, mod_buf = hooks.get_buffers()
      if ev.buf == orig_buf or ev.buf == mod_buf then
        return -- the session hooks render these
      end
      store.load()
      if #store.get_for_file(file) > 0 then
        require("review.marks").render_for_buffer(ev.buf, "new", file)
      end
    end,
  })

  -- A read (or :edit!) puts the file's text back, so notes go back to the stored lines
  vim.api.nvim_create_autocmd("BufReadPost", {
    group = augroup,
    callback = function(ev)
      require("review.marks").forget_positions(ev.buf)
    end,
  })

  -- Edits move the marks; on write, move the stored lines with them
  vim.api.nvim_create_autocmd("BufWritePost", {
    group = augroup,
    callback = function(ev)
      if hooks.plain_buffer_file(ev.buf) then
        require("review.marks").sync_positions(ev.buf)
      end
    end,
  })

  vim.api.nvim_create_autocmd({ "FocusGained", "WinResized", "VimResized" }, {
    group = augroup,
    callback = function(ev)
      local focus = ev.event == "FocusGained"
      store.load(focus)
      if focus then require("review.reviewed").reset() end
      local marks = require("review.marks")
      marks.refresh()
      local orig_buf, mod_buf = hooks.get_buffers()
      for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
        local buf = vim.api.nvim_win_get_buf(win)
        local file = hooks.plain_buffer_file(buf)
        if file and buf ~= orig_buf and buf ~= mod_buf and (focus or #store.get_for_file(file) > 0) then
          marks.render_for_buffer(buf, "new", file)
        end
      end
    end,
  })

  initialized = true
end

---Comments made on another branch are still in the per-repo store; say so
---once so they don't end up in an export by surprise.
local function notify_other_branch_comments()
  local counts = store.count_from_other_branches(storage.git_branch())
  local parts = {}
  for branch, count in pairs(counts) do
    table.insert(parts, string.format("%d from %s", count, branch))
  end
  if #parts > 0 then
    table.sort(parts)
    vim.notify(
      "Comments made on other branches: " .. table.concat(parts, ", ") .. ". :Review clear archives and drops them.",
      vim.log.levels.WARN,
      { title = "review.nvim" }
    )
  end
end

---@param opts { args: string[] } :CodeDiff arguments
local function open_codediff(opts)
  local ok, _ = pcall(require, "codediff")
  if not ok then
    vim.notify("codediff.nvim is required", vim.log.levels.ERROR, { title = "review.nvim" })
    return
  end

  store.load(true)
  notify_other_branch_comments()

  -- CodeDiff creates its tab asynchronously and emits no event on failure.
  -- Keep the wait inside this command so a later :CodeDiff cannot inherit it.
  local origin = vim.api.nvim_get_current_tabpage()
  local existing = {}
  for _, tab in ipairs(vim.api.nvim_list_tabpages()) do
    existing[tab] = true
  end
  vim.cmd({ cmd = "CodeDiff", args = opts.args })
  if not vim.api.nvim_tabpage_is_valid(origin) then
    return
  end
  local lifecycle = require("codediff.ui.lifecycle")
  local opened = vim.wait(1500, function()
    local tab = vim.api.nvim_get_current_tabpage()
    return not existing[tab] and lifecycle.get_session(tab) ~= nil
  end, 10)
  if opened then
    vim.t.review_active = true
    refresh_session({})
    -- Switching diffs keeps the review's comments and marks.
    if vim.api.nvim_tabpage_is_valid(origin) and vim.t[origin].review_active then
      vim.cmd("tabclose " .. vim.api.nvim_tabpage_get_number(origin))
    end
  end
end

---@return string|nil branch name, nil when not on a branch
local function current_branch()
  local result = vim.fn.systemlist({ "git", "rev-parse", "--abbrev-ref", "HEAD" })
  if vim.v.shell_error ~= 0 or not result[1] or result[1] == "HEAD" then
    return nil
  end
  return result[1]
end

---True for the checked-out branch and for its upstream (origin/feature while
---on feature), so both review the working tree rather than the pushed commit.
---@param name string
---@return boolean
local function is_current_branch(name)
  if name == current_branch() then
    return true
  end
  local upstream = vim.fn.systemlist({ "git", "rev-parse", "--abbrev-ref", "@{upstream}" })[1]
  return vim.v.shell_error == 0 and name == upstream
end

---@param ref string
---@return boolean
local function ref_exists(ref)
  vim.fn.system({ "git", "rev-parse", "--verify", "--quiet", ref .. "^{commit}" })
  return vim.v.shell_error == 0
end

---The branch a review is compared against: config.branch.base when set,
---else origin/HEAD, main, or master, whichever exists first.
---@return string|nil
local function default_base()
  local configured = config.get().branch.base
  if configured and configured ~= "" then
    return configured
  end
  local origin_head = vim.fn.systemlist({ "git", "symbolic-ref", "-q", "--short", "refs/remotes/origin/HEAD" })[1]
  if vim.v.shell_error == 0 and origin_head and ref_exists(origin_head) then
    return origin_head
  end
  for _, name in ipairs({ "main", "master" }) do
    if ref_exists(name) then
      return name
    end
  end
  return nil
end

---Review a branch against a base. With the checked-out branch as target the
---diff is `base...` (merge base vs working tree, so uncommitted work counts);
---with any other branch it's `base...target`, no checkout needed. Comments are
---stored per (base, target) pair, so they survive new commits.
---@param target? string branch to review; opens the configured picker flow when omitted
---@param base? string direct-invocation base; defaults to config.branch.base, main, or master
function M.open_branch(target, base)
  local function open(chosen, chosen_base)
    local resolved_base = chosen_base or default_base()
    if not resolved_base then
      vim.notify("No base branch found (set branch.base or create main/master)", vim.log.levels.WARN, { title = "review.nvim" })
      return
    end
    if chosen == resolved_base then
      vim.notify("Target and base are both " .. resolved_base, vim.log.levels.WARN, { title = "review.nvim" })
      return
    end
    local arg = is_current_branch(chosen) and (resolved_base .. "...") or (resolved_base .. "..." .. chosen)
    open_codediff({ args = { arg } })
  end

  if target then
    open(target, base)
    return
  end

  local picker = require("review.picker")
  picker.open_branches(function(chosen)
    if not chosen then
      return
    end
    if not config.get().branch.pick_base then
      open(chosen)
      return
    end

    picker.open_branches(function(chosen_base)
      if chosen_base then
        open(chosen, chosen_base)
      end
    end, {
      title = "Select base branch",
      exclude = chosen,
      preferred = default_base(),
    })
  end)
end

function M.open()
  open_codediff({ args = {} })
end

function M.open_commits(rev1, rev2)
  if rev2 then
    open_codediff({ args = { rev1, rev2 } })
  elseif rev1 and not rev1:find("..", 1, true) then
    open_codediff({ args = { rev1 .. "^", rev1 } })
  else
    open_codediff({ args = { "history", rev1 } })
  end
end

---Close the review: export, then (by default) archive and clear the comments
---so the next review starts empty. C and :Review export never clear.
function M.close()
  store.load(true)
  local snapshot = {
    path = storage.get_storage_path(),
    comments = vim.deepcopy(store.get_all_by_file()),
    marks = storage.load_reviewed(),
  }
  local markdown, count = export.deliver()
  local message = markdown and export.delivered_message(count) or nil

  vim.cmd("tabclose")

  if config.get().export.clear_on_close ~= false then
    if store.archive_and_clear(snapshot) == false then return end
    require("review.marks").clear_all()
    if message then message = message .. ", archived and cleared" end
  end
  if message then
    vim.notify(message, vim.log.levels.INFO, { title = "review.nvim" })
  end
end

function M.export()
  export.to_clipboard()
end

function M.preview()
  export.preview()
end

function M.clear()
  local had_marks = next(storage.load_reviewed()) ~= nil
  local archived = store.archive_and_clear()
  require("review.marks").clear_all()
  local message = archived and "All comments archived and cleared"
    or had_marks and "Reviewed marks cleared"
    or "No comments to clear"
  vim.notify(message, vim.log.levels.INFO, { title = "review.nvim" })
end

function M.count()
  return store.count()
end

function M.add_note()
  comments.add_at_cursor("note")
end

function M.add_suggestion()
  comments.add_at_cursor("suggestion")
end

function M.add_issue()
  comments.add_at_cursor("issue")
end

function M.add_praise()
  comments.add_at_cursor("praise")
end

function M.toggle_readonly()
  local cfg = config.get()
  cfg.codediff.readonly = not cfg.codediff.readonly

  local tabpage = hooks.get_current_tabpage()
  if not tabpage then
    return
  end

  hooks.restore_buffer_options()
  hooks.on_file_changed(tabpage)
  keymaps.setup_keymaps(tabpage)

  local mode = cfg.codediff.readonly and "readonly" or "edit"
  vim.notify("Switched to " .. mode .. " mode", vim.log.levels.INFO, { title = "review.nvim" })
end

return M
