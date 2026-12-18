local H = dofile("tests/helpers.lua")
local eq = H.eq
local a, b = MiniTest.new_child_neovim(), MiniTest.new_child_neovim()
local helpers = dofile("tests/e2e/helpers.lua")
local A, B = helpers(a), helpers(b)
local sandbox = A.sandbox()
local repo

local T = MiniTest.new_set({
  hooks = {
    pre_case = function()
      repo = A.tempdir()
      A.git(repo, "init", "-q", "--initial-branch=main")
      vim.fn.writefile({ "one", "two", "three", "four" }, repo .. "/notes.txt")
      A.git(repo, "add", ".")
      A.git(repo, "commit", "-qm", "initial")
      vim.fn.writefile({ "five" }, repo .. "/notes.txt", "a")
      A.restart(repo)
      B.restart(repo)
      for _, child in ipairs({ a, b }) do
        child.cmd("edit notes.txt")
        child.lua([[_G.store = require("review.store"); store.load()]])
      end
      eq(a.lua_get('require("review.storage").get_storage_path()'), b.lua_get('require("review.storage").get_storage_path()'))
      H.neq(a.fn.getpid(), b.fn.getpid())
    end,
    post_case = function()
      a.stop()
      b.stop()
      vim.fn.delete(repo, "rf")
    end,
    post_once = function() vim.fn.delete(sandbox, "rf") end,
  },
})

local function disk()
  return a.lua_get([[vim.tbl_map(function(c) return c.text end, require("review.storage").load()["notes.txt"] or {})]])
end

T["an unrelated save preserves edits and deletions from the other editor"] = function()
  a.lua([[store.add("notes.txt", 1, "note", "before"); store.add("notes.txt", 2, "note", "remove")]])
  b.lua([[store.reset(); store.load()]])
  a.lua([[store.update(store.get_at_line("notes.txt", 1).id, "after"); store.delete(store.get_at_line("notes.txt", 2).id)]])
  b.lua([[store.add("notes.txt", 3, "note", "new")]])
  eq(disk(), { "after", "new" })
end

T["focus refreshes the display without letting a stale popup overwrite another edit"] = function()
  a.lua([[store.add("notes.txt", 1, "note", "draft")]])
  b.cmd("doautocmd FocusGained")
  eq(b.lua_get("store.count()"), 1)
  b.cmd("Review edit")
  B.wait_for(B.IN_POPUP, "edit popup")
  a.lua([[store.update(store.get_all()[1].id, "saved elsewhere")]])
  b.cmd("doautocmd FocusGained")
  b.type_keys(" stale", "<C-s>")
  B.wait_for([[vim.fn.execute("messages"):find("changed", 1, true) ~= nil]], "conflict warning")
  eq(b.lua_get(B.IN_POPUP), true)
  H.expect_match(b.fn.getline("."), "stale", true)
  b.type_keys("<Esc>", "q")
  B.wait_for(B.BACK_IN_DIFF, "popup closed")
  eq(disk(), { "saved elsewhere" })
  B.wait_for([[vim.inspect(vim.api.nvim_buf_get_extmarks(0, vim.api.nvim_create_namespace("review"), 0, -1, {details=true})):find("saved elsewhere",1,true) ~= nil]], "fresh note rendered")
end

T["closing exports both editors' notes and a stale save cannot restore the archive"] = function()
  a.cmd("Review")
  A.wait_for(A.READY, "review")
  a.lua([[store.add("notes.txt", 1, "note", "first")]])
  b.lua([[store.add("notes.txt", 2, "note", "second")]])
  a.cmd("Review close")
  H.expect_match(a.fn.getreg("+"), "second", true)
  H.expect_match(a.fn.getreg("+"), "first", true)
  eq(disk(), {})
  b.lua([[store.add("notes.txt", 3, "note", "next review")]])
  eq(disk(), { "next review" })
end

T["simultaneous additions keep all comments and distinct IDs"] = function()
  for i, child in ipairs({ a, b }) do
    child.api_notify.nvim_exec_lua([[
      local offset = ...
      for n = 1, 12 do store.add("notes.txt", n + offset, "note", tostring(n + offset)) end
      _G.finished = true
    ]], { (i - 1) * 12 })
  end
  A.wait_for("_G.finished", "first writer")
  B.wait_for("_G.finished", "second writer")
  eq(#disk(), 24)
  eq(a.lua_get([[(function()
    local ids = {}
    for _, c in ipairs(require("review.storage").load()["notes.txt"]) do ids[c.id] = true end
    return vim.tbl_count(ids)
  end)()]]), 24)
end

T["a stale delete cannot remove a revised note or a new review"] = function()
  a.lua([[_G.id = store.add("notes.txt", 1, "note", "first").id]])
  b.lua([[store.load(true); _G.original = store.get_all()[1] ]])
  a.lua([[store.update(id, "revised")]])
  eq(b.lua_get("store.delete(original.id, original)"), false)
  eq(disk(), { "revised" })
  a.cmd("Review clear")
  a.lua([[store.add("notes.txt", 1, "note", "next")]])
  eq(b.lua_get('store.update(original.id, "stale")'), false)
  eq(disk(), { "next" })
end

T["each editor keeps the other editor's review marks until clear"] = function()
  for _, child in ipairs({ a, b }) do
    child.lua([[_G.reviewed = require("review.reviewed"); reviewed.get_marks()]])
  end
  a.lua([[reviewed.toggle_mark("commit:first")]])
  b.lua([[reviewed.toggle_mark("commit:second")]])
  a.cmd("doautocmd FocusGained")
  eq(a.lua_get("vim.tbl_count(reviewed.get_marks())"), 2)
  a.cmd("Review clear")
  b.lua([[reviewed.toggle_mark("commit:third")]])
  eq(a.lua_get([[vim.tbl_keys(require("review.storage").load_reviewed())]]), { "commit:third" })
end

T["simultaneous comments cannot overlap on the same side"] = function()
  a.lua([[store.add("notes.txt", 1, "note", "range", 3)]])
  eq(b.lua_get([[store.add("notes.txt", 2, "note", "overlap")]]), false)
  b.lua([[store.add("notes.txt", 2, "note", "old side", nil, "old")]])
  eq(disk(), { "range", "old side" })
end

T["a save during the export callback keeps the review open on disk"] = function()
  a.cmd("Review")
  A.wait_for(A.READY, "review")
  a.lua([[
    store.add("notes.txt", 1, "note", "exported")
    require("review.config").get().export.on_export = function()
      store.add("notes.txt", 2, "note", "not exported")
    end
  ]])
  a.cmd("Review close")
  H.expect_no_match(a.fn.getreg("+"), "not exported", true)
  eq(disk(), { "exported", "not exported" })
  H.expect_match(a.fn.execute("messages"), "changed during export", true)
end

T["focus adopts a position changed by another editor"] = function()
  a.lua([[store.add("notes.txt", 2, "note", "move me")]])
  b.cmd("doautocmd FocusGained")
  local row = [[vim.api.nvim_buf_get_extmarks(0, vim.api.nvim_create_namespace("review"), 0, -1, {})[1][2] ]]
  eq(b.lua_get(row), 1)
  a.lua([[store.move(store.get_all()[1].id, 4)]])
  b.cmd("doautocmd FocusGained")
  eq(b.lua_get(row), 3)
  b.cmd("write")
  eq(a.lua_get([[require("review.storage").load()["notes.txt"][1].line]]), 4)
end

T["a busy store rejects a write without taking the other editor's lock"] = function()
  a.lua([[store.add("notes.txt", 1, "note", "saved")]])
  local lock = a.lua_get([[require("review.storage").get_storage_path()]]) .. ".lock"
  a.api_notify.nvim_exec_lua([[
    require("review.storage").with_lock(function()
      vim.uv.sleep(1200)
    end)
    _G.finished = true
  ]], {})
  eq(vim.wait(2000, function() return vim.fn.isdirectory(lock) == 1 end, 10), true)
  local ok, err = pcall(b.lua, [[store.add("notes.txt", 2, "note", "blocked")]])
  eq(ok, false)
  H.expect_match(err, "store is busy", true)
  eq(vim.fn.isdirectory(lock), 1)
  A.wait_for("_G.finished", "lock released")
  b.lua([[store.add("notes.txt", 2, "note", "retry")]])
  eq(disk(), { "saved", "retry" })
end

T["a file mark in another comparison survives a working tree review"] = function()
  A.git(repo, "commit", "-qam", "add line five")
  vim.fn.writefile({ "six" }, repo .. "/notes.txt", "a")
  a.cmd("Review commits HEAD")
  A.wait_for(A.READY, "commit review")
  b.cmd("Review")
  B.wait_for(B.READY, "working tree")
  a.type_keys("r")
  A.wait_for([[vim.tbl_count(require("review.storage").load_reviewed()) == 1]], "first mark")
  b.type_keys("r")
  B.wait_for([[vim.tbl_count(require("review.storage").load_reviewed()) == 2]], "both comparisons marked", 1500)
end

return T
