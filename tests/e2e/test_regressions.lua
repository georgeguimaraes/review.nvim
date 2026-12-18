-- Regression cases for reported bugs. Each drives a real :Review session in a
-- child Neovim (see tests/e2e/child_init.lua) and asserts the fixed behavior.
local H = dofile("tests/helpers.lua")
local eq, neq, expect_match, expect_no_match = H.eq, H.neq, H.expect_match, H.expect_no_match
local child = MiniTest.new_child_neovim()
local E = dofile("tests/e2e/helpers.lua")(child)
local wait_for, READY, IN_POPUP = E.wait_for, E.READY, E.IN_POPUP

local sandbox = E.sandbox()


-- Two changed files, one of them markdown (issue #30).
local function make_repo()
  local dir = E.tempdir()
  vim.fn.writefile({ "# Title", "", "Some text." }, dir .. "/README.md")
  vim.fn.writefile({ "local M = {}", "", "function M.a()", "  return 1", "end", "", "return M" }, dir .. "/api.lua")
  E.git(dir, "init", "-q", "--initial-branch=main")
  E.git(dir, "add", ".")
  E.git(dir, "commit", "-q", "-m", "init")
  vim.fn.writefile({ "# Title", "", "Some text.", "", "More text." }, dir .. "/README.md")
  vim.fn.writefile({ "local M = {}", "", "function M.a()", "  if true then", "    return 2", "  end", "end", "", "return M" }, dir .. "/api.lua")
  return dir
end



local function open_review()
  child.cmd("Review")
  wait_for(READY, "review ready", 15000)
end


-- Review's buffer-local normal-mode mappings present in the current buffer.
local REVIEW_MAPS = [[(function()
  local out = {}
  for _, key in ipairs({ "i", "q", "c", "d", "e", "C", "]n" }) do
    local m = vim.fn.maparg(key, "n", false, true)
    if m.buffer == 1 and m.desc and (m.desc:find("omment") or m.desc == "Close" or m.desc:find("clipboard")) then
      out[#out + 1] = key
    end
  end
  return table.concat(out, ",")
end)()]]

-- The explorer window: the non-floating window that shows neither diff buffer.
local EXPLORER_WIN = [[(function()
  local lifecycle = require("codediff.ui.lifecycle")
  local tab = vim.api.nvim_get_current_tabpage()
  local orig_buf, mod_buf = lifecycle.get_buffers(tab)
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(tab)) do
    local buf = vim.api.nvim_win_get_buf(win)
    if buf ~= orig_buf and buf ~= mod_buf and vim.api.nvim_win_get_config(win).relative == "" then
      return win
    end
  end
end)()]]

local repo

local T = MiniTest.new_set({
  hooks = {
    pre_case = function()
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

T["#31 explorer buffer keeps codediff's own keymaps"] = function()
  open_review()
  local explorer_win = child.lua_get(EXPLORER_WIN)
  neq(explorer_win, vim.NIL)
  child.api.nvim_set_current_win(explorer_win)
  vim.uv.sleep(300) -- let BufEnter handlers run
  eq(child.lua_get(REVIEW_MAPS), "")
  -- and the diff pane still has them
  child.lua([[vim.api.nvim_set_current_win((select(2, require("codediff.ui.lifecycle").get_windows(vim.api.nvim_get_current_tabpage()))))]])
  neq(child.lua_get(REVIEW_MAPS), "")
end

T["#31 switching files does not refocus the modified pane"] = function()
  open_review()
  child.lua([[
    local hooks = require("review.hooks")
    _G.FOCUS_CALLS = 0
    local orig = hooks._focus_modified_pane
    hooks._focus_modified_pane = function(...)
      _G.FOCUS_CALLS = _G.FOCUS_CALLS + 1
      return orig(...)
    end
  ]])
  child.type_keys("<Tab>")
  wait_for([[(require("review.hooks").get_cursor_position()) == "api.lua"]], "file switched", 10000)
  vim.uv.sleep(600) -- longer than review's deferred refocus (100ms + 150ms)
  eq(child.lua_get([[_G.FOCUS_CALLS]]), 0)
  -- keymaps survived the switch on the new modified buffer
  wait_for(READY, "keymaps on new file")
end

T["#30 comment popup keeps its own keymaps"] = function()
  open_review()
  child.type_keys("3G", "i")
  wait_for(IN_POPUP, "popup")
  eq(child.lua_get(REVIEW_MAPS), "")
  child.type_keys("<Tab>", "still works", "<C-s>")
  wait_for([[require("review.store").count() == 1]], "comment stored")
  eq(child.lua_get([[require("review.store").get_all()[1].type]]), "suggestion")
end

T["#30 review does not fire FileType on the diff buffers it highlights"] = function()
  child.lua([[
    _G.FT_FIRES = {}
    vim.api.nvim_create_autocmd("FileType", {
      callback = function(ev) _G.FT_FIRES[ev.buf] = (_G.FT_FIRES[ev.buf] or 0) + 1 end,
    })
  ]])
  open_review()
  vim.uv.sleep(300)
  -- The original side is codediff's virtual buffer: only review touches it.
  local orig_fires = child.lua_get([[_G.FT_FIRES[(require("codediff.ui.lifecycle").get_buffers(vim.api.nvim_get_current_tabpage()))] or 0]])
  eq(orig_fires, 0)
  -- highlighting still comes from treesitter
  eq(child.lua_get([[vim.treesitter.highlighter.active[(require("codediff.ui.lifecycle").get_buffers(vim.api.nvim_get_current_tabpage()))] ~= nil]]), true)
end

T["#38 closing the review restores modifiable on the working-tree buffer"] = function()
  open_review()
  local mod_buf = child.lua_get([[select(2, require("codediff.ui.lifecycle").get_buffers(vim.api.nvim_get_current_tabpage()))]])
  eq(child.api.nvim_get_option_value("modifiable", { buf = mod_buf }), false) -- readonly mode is on
  child.type_keys("q")
  wait_for([[vim.fn.tabpagenr("$") == 1]], "review closed")
  if child.api.nvim_buf_is_valid(mod_buf) then
    eq(child.api.nvim_get_option_value("modifiable", { buf = mod_buf }), true)
    eq(child.api.nvim_get_option_value("readonly", { buf = mod_buf }), false)
  end
  -- what a user does next: open the file normally and expect to edit it
  child.cmd("edit " .. vim.fn.fnameescape(repo .. "/api.lua"))
  eq(child.lua_get([[vim.bo.modifiable]]), true)
  eq(child.lua_get([[vim.bo.readonly]]), false)
end

T["#40 popup title shows the configured submit key"] = function()
  child.lua([[require("review.config").setup({ keymaps = { popup_submit = "<C-CR>" } })]])
  open_review()
  child.type_keys("3G", "i")
  wait_for(IN_POPUP, "popup")
  local screen = table.concat(vim.tbl_map(function(line) return table.concat(line) end, child.get_screenshot().text), "\n")
  expect_match(screen, "Comment (C-CR: submit)", true)
  expect_no_match(screen, "C-s: submit", true)
end

local function wait_for_diff()
  wait_for([[(function()
    local _, buf = require("codediff.ui.lifecycle").get_buffers(vim.api.nvim_get_current_tabpage())
    return buf and vim.api.nvim_buf_line_count(buf) > 1
  end)()]], "CodeDiff buffers")
  vim.uv.sleep(500)
end

T["comment navigation follows line order in both directions"] = function()
  open_review()
  for _, line in ipairs({ 5, 3 }) do
    child.type_keys(line .. "G", "i")
    wait_for(IN_POPUP, "comment popup")
    child.type_keys("check this line", "<C-s>")
    wait_for(E.BACK_IN_DIFF, "comment saved")
  end
  child.type_keys("gg", "]n")
  eq(child.fn.line("."), 3)
  child.type_keys("]n")
  eq(child.fn.line("."), 5)
  child.type_keys("[n")
  eq(child.fn.line("."), 3)
end

T["previous comment jumps to the first line for a file comment"] = function()
  open_review()
  child.type_keys("F")
  wait_for(IN_POPUP, "file comment popup")
  child.type_keys("check the whole file", "<C-s>")
  wait_for(E.BACK_IN_DIFF, "file comment saved")
  child.type_keys("3G", "[n")
  eq(child.fn.line("."), 1)
end

T["next comment skips notes past the end of a shorter revision"] = function()
  E.git(repo, "commit", "-qam", "change both files")
  vim.fn.writefile({ "Work in progress" }, repo .. "/README.md", "a")
  open_review()
  child.type_keys("G", "i")
  wait_for(IN_POPUP, "comment popup")
  child.type_keys("working tree only", "<C-s>")
  wait_for(E.BACK_IN_DIFF, "comment saved")
  child.cmd("Review commits HEAD")
  E.wait_ready("README.md")
  eq(child.fn.line("$"), 5)
  child.type_keys("gg", "]n")
  eq(child.fn.line("."), 1)
end

T["#65 switching commits preserves notes and marks until a single close"] = function()
  E.git(repo, "commit", "-qam", "change both files")
  vim.fn.writefile({ "Another change." }, repo .. "/README.md", "a")
  E.git(repo, "commit", "-qam", "change README")
  local editor = child.api.nvim_get_current_tabpage()
  child.cmd("Review commits HEAD")
  wait_for(READY, "first commit")
  local first = child.api.nvim_get_current_tabpage()
  child.type_keys("3G", "i")
  wait_for(IN_POPUP, "popup")
  child.type_keys("keep this note", "<C-s>")
  wait_for(E.BACK_IN_DIFF, "note saved")
  child.type_keys("r")
  wait_for([[vim.tbl_count(require("review.storage").load_reviewed()) == 1]], "file marked")

  child.cmd("Review commits HEAD~")
  wait_for(READY, "second commit")
  eq(child.api.nvim_tabpage_is_valid(first), false)
  eq(child.lua_get([[require("review.store").get_all()[1].text]]), "keep this note")
  eq(child.lua_get([[vim.tbl_count(require("review.storage").load_reviewed())]]), 1)
  eq(child.fn.getreg("+"), "")
  child.cmd("Review close")
  eq(child.api.nvim_list_tabpages(), { editor })
  expect_match(child.fn.getreg("+"), "keep this note", true)
end

T["#65 an empty comparison keeps the current review open"] = function()
  open_review()
  local review = child.api.nvim_get_current_tabpage()
  child.cmd("Review commits HEAD HEAD")
  wait_for([[vim.fn.execute("messages"):find("No changes to show") ~= nil]], "empty comparison")
  eq(child.api.nvim_get_current_tabpage(), review)
  wait_for(READY, "original review")
end

T["#65 opening a review from plain CodeDiff keeps its tab"] = function()
  E.git(repo, "commit", "-qam", "change both files")
  child.cmd("CodeDiff HEAD~ HEAD")
  wait_for_diff()
  local plain = child.api.nvim_get_current_tabpage()
  child.cmd("Review commits HEAD")
  wait_for(READY, "commit review")
  child.cmd("Review close")
  eq(child.api.nvim_get_current_tabpage(), plain)
  eq(child.lua_get(REVIEW_MAPS), "")
end

T["#69 plain CodeDiff keeps its focus and editable buffer"] = function()
  child.cmd("CodeDiff")
  wait_for_diff()
  eq(child.api.nvim_get_current_win(), child.lua_get(EXPLORER_WIN))
  child.lua([[vim.api.nvim_set_current_win((select(2, require("codediff.ui.lifecycle").get_windows(vim.api.nvim_get_current_tabpage()))))]])
  eq(child.lua_get(REVIEW_MAPS), "")
  eq(child.lua_get([[vim.bo.modifiable and not vim.bo.readonly]]), true)
end

T["#69 gf restores editing and returning restores review without moving focus"] = function()
  open_review()
  local tab = child.api.nvim_get_current_tabpage()
  local buf = child.api.nvim_get_current_buf()
  child.type_keys("gf")
  wait_for([[vim.fn.tabpagenr() == 1]], "previous tab")
  eq(child.api.nvim_get_current_buf(), buf)
  eq(child.lua_get(REVIEW_MAPS), "")
  eq(child.lua_get([[vim.bo.modifiable and not vim.bo.readonly]]), true)
  child.type_keys("i")
  eq(child.fn.mode(), "i")
  child.type_keys("<Esc>")
  child.api.nvim_set_current_tabpage(tab)
  wait_for(READY, "review restored")
  local explorer = child.lua_get(EXPLORER_WIN)
  child.api.nvim_set_current_win(explorer)
  child.cmd("tabprevious")
  child.api.nvim_set_current_tabpage(tab)
  vim.uv.sleep(500)
  eq(child.api.nvim_get_current_win(), explorer)
  eq(child.api.nvim_get_option_value("modifiable", { buf = buf }), false)
end

T["#69 review can keep CodeDiff's initial focus"] = function()
  child.lua([[require("review.config").setup({ codediff = { focus_on_open = false } })]])
  child.cmd("Review")
  wait_for_diff()
  eq(child.api.nvim_get_current_win(), child.lua_get(EXPLORER_WIN))
  child.lua([[vim.api.nvim_set_current_win((select(2, require("codediff.ui.lifecycle").get_windows(vim.api.nvim_get_current_tabpage()))))]])
  wait_for(READY, "review mappings")
end

T["#69 leaving before delayed focus keeps the editor active"] = function()
  child.cmd("Review")
  wait_for([[require("review.hooks").get_current_tabpage() ~= nil]], "session attached")
  child.cmd("tabprevious")
  vim.uv.sleep(600)
  eq(child.fn.tabpagenr(), 1)
  eq(child.lua_get([[require("review.hooks").get_current_tabpage() == nil]]), true)
end

T["#69 restores user mappings and releases buffers after a mode toggle"] = function()
  child.cmd("edit README.md")
  child.lua([[
    vim.keymap.set("n", "i", "a", { buffer = true, desc = "my insert" })
    require("review.config").setup({ codediff = { readonly = false } })
  ]])
  child.cmd("Review")
  wait_for_diff()
  neq(child.lua_get(REVIEW_MAPS), "")
  child.cmd("Review toggle")
  eq(child.lua_get([[vim.bo.modifiable]]), false)
  child.cmd("tabprevious")
  eq(child.lua_get([[vim.bo.modifiable and not vim.bo.readonly]]), true)
  eq(child.fn.maparg("i", "n"), "a")
  eq(child.lua_get(REVIEW_MAPS), "")
end

T["#69 toggling a review closed leaves the next CodeDiff independent"] = function()
  open_review()
  child.cmd("Review")
  wait_for([[vim.fn.tabpagenr("$") == 1]], "review closed")
  child.cmd("CodeDiff")
  wait_for_diff()
  eq(child.api.nvim_get_current_win(), child.lua_get(EXPLORER_WIN))
end

T["#69 an empty review does not capture a later CodeDiff"] = function()
  E.git(repo, "add", ".")
  E.git(repo, "commit", "-q", "-m", "changes")
  child.cmd("Review")
  wait_for([[vim.fn.execute("messages"):find("No changes to show") ~= nil]], "empty review")
  child.cmd("CodeDiff HEAD~ HEAD")
  wait_for_diff()
  eq(child.api.nvim_get_current_win(), child.lua_get(EXPLORER_WIN))
end

return T
