-- Notes on any file: :Review note works in ordinary buffers, renders there,
-- and ends up in the review and the export like any other comment.
local H = dofile("tests/helpers.lua")
local eq, expect_match = H.eq, H.expect_match
local child = MiniTest.new_child_neovim()
local E = dofile("tests/e2e/helpers.lua")(child)

local sandbox = E.sandbox()

local API_BASE = { "local M = {}", "", "function M.a()", "  return 1", "end", "", "return M" }
local API_NEW = { "local M = {}", "", "function M.a()", "  if true then", "    return 2", "  end", "end", "", "return M" }

local function make_repo()
  local dir = E.tempdir()
  vim.fn.writefile(API_BASE, dir .. "/api.lua")
  vim.fn.writefile({ "local M = {}", "", "return M" }, dir .. "/utils.lua")
  E.git(dir, "init", "-q", "--initial-branch=main")
  E.git(dir, "add", ".")
  E.git(dir, "commit", "-q", "-m", "init")
  vim.fn.writefile(API_NEW, dir .. "/api.lua")
  return dir
end

local function extmark_count()
  return child.lua_get([[#vim.api.nvim_buf_get_extmarks(0, vim.api.nvim_create_namespace("review"), 0, -1, {})]])
end

local function summary()
  return child.lua_get([[table.concat(vim.tbl_map(function(c)
    return c.type .. "@" .. c.file .. ":" .. c.line .. (c.line_end and ("-" .. c.line_end) or "")
  end, require("review.store").get_all()), ",")]])
end

local function add_note_here(text)
  child.cmd("Review note")
  E.wait_for(E.IN_POPUP, "popup")
  child.type_keys(text, "<C-s>")
  E.wait_for(E.BACK_IN_DIFF, "popup closed")
end

local repo

local T = MiniTest.new_set({
  hooks = {
    pre_case = function()
      vim.fn.delete(sandbox .. "/data/nvim/review", "rf")
      repo = make_repo()
      E.restart(repo)
    end,
    post_case = function()
      if repo then
        vim.fn.delete(repo, "rf")
      end
    end,
    post_once = function()
      child.stop()
      vim.fn.delete(sandbox, "rf")
    end,
  },
})

T["adds a note on the current line of a plain buffer"] = function()
  child.cmd("edit api.lua")
  child.type_keys("3G")
  add_note_here("plain note")
  eq(summary(), "note@api.lua:3")
  E.wait_for([[#vim.api.nvim_buf_get_extmarks(0, vim.api.nvim_create_namespace("review"), 0, -1, {}) >= 1]], "note rendered")
end

T["adds a range note from a visual selection"] = function()
  child.cmd("edit utils.lua")
  child.type_keys("V", "2j", ":Review note<CR>")
  E.wait_for(E.IN_POPUP, "popup")
  child.type_keys("range note", "<C-s>")
  E.wait_for([[require("review.store").count() == 1]], "note stored")
  eq(summary(), "note@utils.lua:1-3")
end

T["renders notes when the file is opened again"] = function()
  child.cmd("edit api.lua")
  child.type_keys("2G")
  add_note_here("sticky")
  child.cmd("edit utils.lua")
  eq(extmark_count(), 0)
  child.cmd("edit api.lua")
  E.wait_for([[#vim.api.nvim_buf_get_extmarks(0, vim.api.nvim_create_namespace("review"), 0, -1, {}) >= 1]], "note re-rendered")
end

T["wraps a long note again when its window gets narrower"] = function()
  local box_height = [[(function()
    local marks = vim.api.nvim_buf_get_extmarks(0, vim.api.nvim_create_namespace("review"), 0, -1, { details = true })
    return marks[1] and #marks[1][4].virt_lines or 0
  end)()]]
  child.cmd("edit api.lua")
  child.type_keys("3G")
  add_note_here(vim.trim(string.rep("long ", 50)))
  E.wait_for(box_height .. " > 0", "note rendered")
  local wide = child.lua_get(box_height)
  child.cmd("vsplit")
  child.cmd("vertical resize 50")
  E.wait_for(box_height .. " > " .. wide, "note wrapped to the narrower window")
end

T["a resize draws saved notes before the store is loaded"] = function()
  child.cmd("edit api.lua")
  child.type_keys("3G")
  add_note_here("saved note")
  child.lua([[require("review.marks").clear_all(); require("review.store").reset()]])
  eq(extmark_count(), 0)
  child.o.columns = 120
  E.wait_for([[#vim.api.nvim_buf_get_extmarks(0, vim.api.nvim_create_namespace("review"), 0, -1, {}) >= 1]], "note drawn on resize")
end

T["notes appear in the review and in the export"] = function()
  child.cmd("edit api.lua")
  child.type_keys("4G")
  add_note_here("seen from the diff too")
  child.cmd("Review")
  E.wait_ready("api.lua")
  E.wait_for([[#vim.api.nvim_buf_get_extmarks(0, vim.api.nvim_create_namespace("review"), 0, -1, {}) >= 1]], "note on the diff pane")
  child.type_keys("C")
  E.wait_for([[vim.bo.filetype == "markdown"]], "preview")
  expect_match(child.fn.getreg("+"), "%*%*%[NOTE%]%*%* `api%.lua:4` %- seen from the diff too")
end

T["edits and deletes the note at the cursor"] = function()
  child.cmd("edit api.lua")
  child.type_keys("3G")
  add_note_here("first draft")
  child.cmd("Review edit")
  E.wait_for(E.IN_POPUP, "edit popup")
  child.type_keys("<Esc>", "ggdG", "i", "final", "<C-s>") -- replace the prefilled text
  E.wait_for([[(require("review.store").get_all()[1] or {}).text == "final"]], "note updated")
  E.wait_for(E.BACK_IN_DIFF, "popup closed") -- stopinsert is deferred; don't type into the file
  -- typed, not child.cmd: the confirmation prompt would block a synchronous request
  child.type_keys(":Review delete<CR>", "1<CR>")
  E.wait_for([[require("review.store").count() == 0]], "note deleted")
  E.wait_for([[#vim.api.nvim_buf_get_extmarks(0, vim.api.nvim_create_namespace("review"), 0, -1, {}) == 0]], "mark removed")
end

T["notes follow edits once the file is written"] = function()
  child.cmd("edit api.lua")
  child.type_keys("3G")
  add_note_here("on the function")
  child.type_keys("gg", "O", "-- new first line", "<Esc>")
  child.cmd("write")
  E.wait_for([[require("review.store").get_all()[1].line == 4]], "note moved to line 4")
  eq(child.api.nvim_buf_get_lines(0, 3, 4, false), { "function M.a()" })
end

local function pick_first_from_list()
  child.lua([[vim.ui.select = function(items, _, on_choice) on_choice(items[1]) end]])
  child.cmd("Review list")
end

T["a visual note outside Git survives a restart and opens from the list"] = function()
  local dir = sandbox .. "/plain files"
  vim.fn.mkdir(dir, "p")
  vim.fn.writefile(API_BASE, dir .. "/my file.lua")
  E.restart(dir)
  child.cmd([[edit my\ file.lua]])
  child.type_keys("2G", "V", "j", ":Review note<CR>")
  E.wait_for(E.IN_POPUP, "popup")
  child.type_keys("check both lines", "<C-s>")
  E.wait_for(E.BACK_IN_DIFF, "popup closed")
  eq(summary(), "note@my file.lua:2-3")
  E.restart(dir)
  pick_first_from_list()
  E.wait_for([[vim.fn.expand("%:t") == "my file.lua" and vim.fn.line(".") == 2]], "saved range")
  eq(summary(), "note@my file.lua:2-3")
  eq(child.lua_get([[require("review.store").get_all()[1].text]]), "check both lines")
  eq(child.lua_get([[require("review.store").get_all()[1].branch == nil]]), true)
end

T["the same file has separate notes under different working directories outside Git"] = function()
  local dir = sandbox .. "/parent"
  vim.fn.mkdir(dir .. "/sub", "p")
  vim.fn.writefile(API_BASE, dir .. "/sub/api.lua")
  E.restart(dir)
  child.cmd("edit sub/api.lua")
  add_note_here("parent")
  eq(summary(), "note@sub/api.lua:1")
  child.cmd("cd sub")
  eq(summary(), "")
  eq(extmark_count(), 0)
  child.type_keys("3G")
  add_note_here("child")
  eq(summary(), "note@api.lua:3")
  child.cmd("cd ..")
  eq(summary(), "note@sub/api.lua:1")
  eq(extmark_count(), 1)
  child.cmd("Review clear")
  E.restart(dir .. "/sub")
  child.cmd("edit api.lua")
  eq(summary(), "note@api.lua:3")
  eq(extmark_count(), 1)
  child.cmd("cd ..")
  eq(summary(), "")
end

T["switching between Git and a plain directory keeps identical filenames separate"] = function()
  local dir = sandbox .. "/plain"
  vim.fn.mkdir(dir, "p")
  vim.fn.writefile(API_BASE, dir .. "/api.lua")
  child.cmd("edit api.lua")
  add_note_here("repository")
  child.cmd("cd " .. vim.fn.fnameescape(dir))
  child.cmd("edit api.lua")
  eq(summary(), "")
  add_note_here("standalone")
  child.cmd("cd " .. vim.fn.fnameescape(repo))
  child.cmd("edit api.lua")
  eq(child.lua_get([[require("review.store").get_all()[1].text]]), "repository")
  vim.fn.mkdir(repo .. "/src")
  child.cmd("cd src")
  eq(summary(), "note@api.lua:1")
  E.restart(dir)
  child.cmd("edit api.lua")
  eq(child.lua_get([[require("review.store").get_all()[1].text]]), "standalone")
end

T[":Review list follows the creation order set for exports"] = function()
  child.lua([[
    require("review.config").setup({ export = { sort = "created" } })
    local store = require("review.store")
    store.add("utils.lua", 2, "note", "define it")
    store.add("api.lua", 1, "note", "use it")
  ]])
  child.cmd("edit api.lua")
  pick_first_from_list()
  E.wait_for([[vim.fn.expand("%:t") == "utils.lua" and vim.fn.line(".") == 2]], "first note in utils.lua")
end

T[":Review list opens a note's file when no review is open"] = function()
  child.cmd("edit utils.lua")
  child.type_keys("3G")
  add_note_here("in utils")
  child.cmd("edit api.lua")
  pick_first_from_list()
  E.wait_for([[vim.fn.expand("%:t") == "utils.lua" and vim.fn.line(".") == 3]], "utils.lua at line 3")
end

T[":Review list switches the review to the comment's file and line"] = function()
  vim.fn.writefile({ "local M = {}", "", "M.x = 1", "", "return M" }, repo .. "/utils.lua")
  child.lua([[require("review.store").add("utils.lua", 3, "note", "in utils")]])
  child.cmd("Review")
  E.wait_ready("api.lua")
  pick_first_from_list()
  E.wait_ready("utils.lua")
  E.wait_for([[vim.fn.line(".") == 3]], "cursor on line 3")
end

T[":Review list puts old-side comments in the original pane"] = function()
  child.lua([[require("review.store").add("api.lua", 4, "issue", "old line", nil, "old")]])
  child.cmd("Review")
  E.wait_ready("api.lua")
  pick_first_from_list()
  E.wait_for([[(function()
    local original_win = require("codediff.ui.lifecycle").get_windows(vim.api.nvim_get_current_tabpage())
    return vim.api.nvim_get_current_win() == original_win and vim.fn.line(".") == 4
  end)()]], "original pane at line 4")
end

T["notes work without a Git executable and stay inside the working directory"] = function()
  local dir = sandbox .. "/notes"
  vim.fn.mkdir(dir, "p")
  vim.fn.mkdir(dir .. "-other", "p")
  vim.fn.writefile(API_BASE, dir .. "/api.lua")
  vim.fn.writefile(API_BASE, dir .. "-other/api.lua")
  child.lua([[vim.env.PATH = ""]])
  eq(child.fn.executable("git"), 0)
  child.cmd("cd " .. vim.fn.fnameescape(dir))
  child.cmd("edit api.lua")
  add_note_here("local only")
  child.cmd("Review export")
  expect_match(child.fn.getreg("+"), "local only")
  child.type_keys("q")
  child.cmd("edit ../notes-other/api.lua")
  eq(extmark_count(), 0)
  eq(child.lua_get([[require("review.hooks").plain_buffer_file() == nil]]), true)
  child.cmd("edit api.lua")
  child.type_keys("gg", "O", "-- insert", "<Esc>")
  child.cmd("write")
  eq(summary(), "note@api.lua:2")
  E.restart(dir)
  child.cmd("edit api.lua")
  eq(summary(), "note@api.lua:2")
end

T["directories with the same legacy hash keep separate notes"] = function()
  for _, name in ipairs({ "Aa", "BB" }) do
    local dir = sandbox .. "/" .. name
    vim.fn.mkdir(dir, "p")
    vim.fn.writefile(API_BASE, dir .. "/api.lua")
    child.cmd("cd " .. vim.fn.fnameescape(dir))
    child.cmd("edit api.lua")
    eq(summary(), "")
    add_note_here(name)
  end
  child.cmd("cd ../Aa")
  eq(child.lua_get([[require("review.store").get_all()[1].text]]), "Aa")
end

T["window-local directories select the store for the active window"] = function()
  local dir = sandbox .. "/windows"
  vim.fn.mkdir(dir .. "/sub", "p")
  vim.fn.writefile(API_BASE, dir .. "/sub/api.lua")
  E.restart(dir)
  child.cmd("edit sub/api.lua")
  add_note_here("parent window")
  local parent = child.api.nvim_get_current_win()
  child.cmd("split")
  local sub = child.api.nvim_get_current_win()
  child.cmd("lcd sub")
  eq(summary(), "")
  child.type_keys("2G")
  add_note_here("child window")
  child.api.nvim_set_current_win(parent)
  eq(child.fn.fnamemodify(child.fn.getcwd(), ":t"), "windows")
  eq(summary(), "note@sub/api.lua:1")
  child.api.nvim_set_current_win(sub)
  eq(summary(), "note@api.lua:2")
end

T["refuses files outside the repository"] = function()
  local outside = vim.fn.tempname() .. ".lua"
  vim.fn.writefile({ "elsewhere" }, outside)
  child.cmd("edit " .. vim.fn.fnameescape(outside))
  child.cmd("Review note")
  vim.uv.sleep(200)
  eq(child.lua_get([[require("review.store").count()]]), 0)
  expect_match(child.lua_get([[vim.fn.execute("messages")]]), "Could not determine cursor position", true)
  vim.fn.delete(outside)
end

return T
