local H = dofile("tests/helpers.lua")
local eq, expect_match = H.eq, H.expect_match
local child = MiniTest.new_child_neovim()
local E = dofile("tests/e2e/helpers.lua")(child)
local sandbox = E.sandbox()
local repo, hashes

local T = MiniTest.new_set({
  hooks = {
    pre_case = function()
      repo = E.tempdir()
      E.git(repo, "init", "-q", "--initial-branch=main")
      hashes = {}
      for version = 0, 3 do
        vim.fn.writefile({ "local M = {}", "M.value = " .. version, "return M" }, repo .. "/api.lua")
        E.git(repo, "add", "api.lua")
        E.git(repo, "commit", "-qm", "version " .. version)
        hashes[version] = vim.trim(E.git(repo, "rev-parse", "HEAD"))
      end
      E.restart(repo)
    end,
    post_case = function()
      vim.fn.delete(repo, "rf")
    end,
    post_once = function()
      child.stop()
      vim.fn.delete(sandbox, "rf")
    end,
  },
})

local function wait_version(version)
  E.wait_for(string.format([[%s and vim.fn.getline(2) == "M.value = %d"]], E.READY, version), "version " .. version, 10000)
end

local function open_history()
  child.cmd("Review commits")
  wait_version(3)
  expect_match(child.lua_get(E.EXPLORER_TEXT), hashes[0]:sub(1, 8), true)
end

local function marked(version)
  for _, row in ipairs(vim.split(child.lua_get(E.EXPLORER_TEXT), "\n")) do
    if row:find(hashes[version]:sub(1, 8), 1, true) then
      return row:find("✓", 1, true) ~= nil
    end
  end
  error("Missing history row for version " .. version)
end

local function note(text)
  child.type_keys("2G", "i")
  E.wait_for(E.IN_POPUP, "note popup")
  child.type_keys(text, "<C-s>")
  E.wait_for(E.BACK_IN_DIFF, "note saved")
end

T["a range keeps notes on the same file and line separate by commit"] = function()
  child.cmd("Review commits HEAD~2..HEAD")
  wait_version(3)
  H.expect_no_match(child.lua_get(E.EXPLORER_TEXT), hashes[1]:sub(1, 8), true)
  note("third note")
  child.type_keys("<Tab>")
  wait_version(2)
  note("second note")
  E.restart(repo)
  child.cmd("Review commits HEAD~2..HEAD")
  wait_version(3)
  local marks = [[vim.inspect(vim.api.nvim_buf_get_extmarks(0, vim.api.nvim_create_namespace("review"), 0, -1, { details = true }))]]
  E.wait_for(marks .. [[:find("third note", 1, true) ~= nil]], "third note restored")
  H.expect_no_match(child.lua_get(marks), "second note", true)
  child.lua([[
    vim.ui.select = function(items, _, choose)
      for _, item in ipairs(items) do
        if item.comment.text == "second note" then choose(item) return end
      end
    end
  ]])
  child.cmd("Review list")
  wait_version(2)
  E.wait_for([[vim.fn.line(".") == 2]], "selected note")
  child.type_keys("C")
  E.wait_for([[vim.bo.filetype == "markdown"]], "export")
  local markdown = child.fn.getreg("+")
  expect_match(markdown, hashes[3]:sub(1, 8) .. ":api.lua:2` - third note", true)
  expect_match(markdown, hashes[2]:sub(1, 8) .. ":api.lua:2` - second note", true)
end

T["resizing history wraps only the selected commit's note and preserves its export"] = function()
  open_history()
  local text = vim.trim(string.rep("check the return value ", 10))
  note(text)
  child.type_keys("<Tab>")
  wait_version(2)
  note("another revision")
  child.type_keys("<S-Tab>")
  wait_version(3)
  local box = [[(function()
    local ns = vim.api.nvim_create_namespace("review")
    local marks = vim.api.nvim_buf_get_extmarks(0, ns, 0, -1, { details = true })
    return marks[1] and marks[1][4].virt_lines or {}
  end)()]]
  E.wait_for("#" .. box .. " > 2", "comment on the latest revision")
  local wide = #child.lua_get(box)
  child.cmd("vertical resize 38")
  E.wait_for("#" .. box .. " > " .. wide, "wrapped history comment")
  local rendered = vim.inspect(child.lua_get(box))
  expect_match(rendered, "check the return", true)
  H.expect_no_match(rendered, "another revision", true)
  child.cmd("Review export")
  expect_match(child.fn.getreg("+"), hashes[3]:sub(1, 8) .. ":api.lua:2` - " .. text, true)
end

T["marking a commit advances and navigation skips it in both directions"] = function()
  open_history()
  child.type_keys("<Tab>")
  wait_version(2)
  child.type_keys("r")
  wait_version(1)
  eq(marked(2), true)
  eq(marked(3), false)
  child.type_keys("<S-Tab>")
  wait_version(3)
  child.type_keys("<Tab>")
  wait_version(1)
  child.cmd("Review clear")
  eq(marked(2), false)
end

T["the sidebar can mark and unmark a commit other than the active one"] = function()
  open_history()
  child.lua([[
    local history = require("review.hooks").get_history(vim.api.nvim_get_current_tabpage())
    vim.api.nvim_set_current_win(history.winid)
  ]])
  local function toggle()
    child.fn.search(hashes[2]:sub(1, 8), "w")
    expect_match(child.fn.getline("."), "version 2", true)
    child.type_keys("r")
  end
  toggle()
  E.wait_for([[vim.fn.getline("."):find("version 1") ~= nil]], "next unreviewed commit row")
  eq(marked(2), true)
  eq(marked(3), false)
  toggle()
  eq(marked(2), false)
end

T["a mark survives a restart but does not apply to an amended commit"] = function()
  open_history()
  child.type_keys("r")
  wait_version(2)
  E.restart(repo)
  open_history()
  eq(marked(3), true)
  E.git(repo, "commit", "--amend", "-qm", "amended message")
  hashes[3] = vim.trim(E.git(repo, "rev-parse", "HEAD"))
  E.restart(repo)
  open_history()
  eq(marked(3), false)
end

T["closing a history review clears marks without comments"] = function()
  open_history()
  child.type_keys("r")
  wait_version(2)
  child.type_keys("q")
  E.wait_for([[vim.fn.tabpagenr("$") == 1]], "history closed")
  open_history()
  eq(marked(3), false)
end

T["a single revision and two revisions still open one combined diff"] = function()
  local function compare(args, original)
    child.cmd("Review commits " .. args)
    wait_version(3)
    eq(child.lua_get([[require("codediff.ui.lifecycle").get_panel(vim.api.nvim_get_current_tabpage()).name]]), "explorer")
    local old = child.lua_get([[(require("review.hooks").get_buffers())]])
    eq(child.api.nvim_buf_get_lines(old, 1, 2, false), { "M.value = " .. original })
  end
  compare(hashes[3], 2)
  child.cmd("Review close")
  compare("HEAD~2 HEAD", 1)
end

T["a deleted file and the root commit accept notes on the remaining pane"] = function()
  E.git(repo, "rm", "-q", "api.lua")
  E.git(repo, "commit", "-qm", "remove api")
  local deletion = vim.trim(E.git(repo, "rev-parse", "HEAD"))
  child.cmd("Review commits")
  E.wait_for([[vim.fn.getline(2) == "M.value = 3" and vim.fn.maparg("i", "n") ~= ""]], "deleted file")
  note("removed here")
  child.type_keys("F")
  E.wait_for(E.IN_POPUP, "file comment")
  child.type_keys("whole file", "<C-s>")
  E.wait_for(E.BACK_IN_DIFF, "file comment saved")
  child.lua([[
    local history = require("review.hooks").get_history(vim.api.nvim_get_current_tabpage())
    vim.api.nvim_set_current_win(history.winid)
    vim.ui.select = function(items, _, choose) choose(items[1]) end
  ]])
  child.cmd("Review list")
  E.wait_for([[vim.fn.getline(2) == "M.value = 3" and vim.fn.line(".") == 1]], "file comment in the original pane")
  child.type_keys("<S-Tab>")
  wait_version(0)
  note("added here")
  child.type_keys("C")
  E.wait_for([[vim.bo.filetype == "markdown"]], "export")
  local markdown = child.fn.getreg("+")
  expect_match(markdown, deletion:sub(1, 8) .. ":api.lua:~2` - removed here", true)
  expect_match(markdown, hashes[0]:sub(1, 8) .. ":api.lua:2` - added here", true)
end

T["navigation reaches an empty commit with the sidebar hidden"] = function()
  E.git(repo, "commit", "--allow-empty", "-qm", "empty change")
  vim.fn.writefile({ "local M = {}", "M.value = 4", "return M" }, repo .. "/api.lua")
  E.git(repo, "commit", "-am", "version 4")
  child.cmd("Review commits")
  wait_version(4)
  child.type_keys("f")
  E.wait_for([[require("review.hooks").get_history(vim.api.nvim_get_current_tabpage()).is_hidden]], "hidden history")
  child.type_keys("<Tab>")
  E.wait_for([[vim.bo.filetype == "codediff-history" and vim.fn.getline("."):find("empty change") ~= nil]], "empty commit row")
  child.type_keys("r")
  E.wait_for([[vim.fn.getline("."):find("version 3") ~= nil]], "next commit row")
  expect_match(child.lua_get(E.EXPLORER_TEXT), "✓[^\n]*empty change")
end

return T
