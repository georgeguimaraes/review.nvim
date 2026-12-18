local H = dofile("tests/helpers.lua")
local expect_match, expect_no_match = H.expect_match, H.expect_no_match
local eq = H.eq

local store = require("review.store")
local config = require("review.config")
local export = require("review.export")

local T = MiniTest.new_set({
  hooks = {
    pre_case = function()
      store.clear()
      config.setup()
    end,
  },
})

T["Sidekick receives literal Markdown without prompt expansion"] = function()
  store.add("api.lua", 2, "note", "Keep {file} and {x = 1}\nSecond line")
  local original, sent = package.loaded["sidekick.cli"], nil
  package.loaded["sidekick.cli"] = { send = function(opts) sent = opts end }
  local ok, err = pcall(export.to_sidekick)
  package.loaded["sidekick.cli"] = original
  assert(ok, err)
  eq(sent.msg, nil)
  local lines = vim.tbl_map(function(line) return line[1][1] end, sent.text)
  eq(table.concat(lines, "\n"), export.generate_markdown())
end

T["generate_markdown"] = MiniTest.new_set()

T["generate_markdown"]["returns empty message when no comments"] = function()
  local md = export.generate_markdown()
  expect_match(md, "No comments yet")
end

T["generate_markdown"]["includes file and comment in output"] = function()
  store.add("src/main.lua", 10, "issue", "Fix this bug")

  local md = export.generate_markdown()
  local default_header = table.concat({
    "I reviewed your code and have the following comments. Please address them.",
    "",
    "Comment types: ISSUE (problems to fix), SUGGESTION (improvements), NOTE (observations), PRAISE (positive feedback)",
    "Lines prefixed with ~ refer to the old (left) side of the diff.",
  }, "\n")
  eq(md:sub(1, #default_header), default_header)
  expect_match(md, "src/main.lua:10")
  expect_match(md, "%[ISSUE%]")
  expect_match(md, "Fix this bug")
end

T["generate_markdown"]["uses the configured export header"] = function()
  config.setup({ export = { header = "Review feedback:\nAct on each item." } })
  store.add("src/main.lua", 10, "issue", "Fix this bug")

  local md = export.generate_markdown()
  expect_match(md, "^Review feedback:\nAct on each item%.\n\n1%.")
  expect_no_match(md, "Comment types:")
  expect_no_match(md, "Lines prefixed with")
end

T["generate_markdown"]["formats comments as numbered list"] = function()
  store.add("a.lua", 1, "note", "Note A")
  store.add("b.lua", 1, "issue", "Issue B")
  store.add("a.lua", 5, "suggestion", "Suggestion A")

  local md = export.generate_markdown()
  expect_match(md, "1%. %*%*%[NOTE%]%*%*")
  expect_match(md, "2%. %*%*%[SUGGESTION%]%*%*")
  expect_match(md, "3%. %*%*%[ISSUE%]%*%*")
end

T["generate_markdown"]["uses tilde notation for old-side comments"] = function()
  store.add("src/main.lua", 10, "issue", "Removed bug", nil, "old")

  local md = export.generate_markdown()
  expect_match(md, "src/main.lua:~10")
end

T["generate_markdown"]["uses tilde on both ends for old-side range"] = function()
  store.add("src/main.lua", 10, "issue", "Old range", 15, "old")

  local md = export.generate_markdown()
  expect_match(md, "src/main.lua:~10%-~15")
end

T["generate_markdown"]["uses normal notation for new-side comments"] = function()
  store.add("src/main.lua", 10, "issue", "New side", nil, "new")

  local md = export.generate_markdown()
  expect_match(md, "src/main.lua:10")
  expect_no_match(md, "~10")
end

T["deliver"] = MiniTest.new_set({
  hooks = {
    pre_case = function()
      store.clear()
      config.setup()
      vim.fn.setreg("+", "untouched")
    end,
    post_case = function()
      config.setup()
    end,
  },
})

T["deliver"]["returns nothing when there are no comments"] = function()
  local markdown, count = export.deliver()
  eq(markdown, nil)
  eq(count, 0)
  eq(vim.fn.getreg("+"), "untouched")
end

T["deliver"]["copies to the clipboard and calls on_export with markdown and comments"] = function()
  local got
  config.get().export.on_export = function(markdown, comments)
    got = { markdown = markdown, comments = comments }
  end
  store.add("src/main.lua", 10, "issue", "Fix this bug")

  local markdown, count = export.deliver()
  eq(count, 1)
  eq(vim.fn.getreg("+"), markdown)
  eq(got.markdown, markdown)
  eq(#got.comments, 1)
  eq(got.comments[1].file, "src/main.lua")
  eq(got.comments[1].line, 10)
end

T["deliver"]["keeps creation order across files, edits and reloads"] = function()
  local texts
  config.setup({ export = {
    sort = "created",
    on_export = function(_, comments)
      texts = vim.tbl_map(function(c) return c.text end, comments)
    end,
  } })
  local first = store.add("z.lua", 8, "note", "draft")
  local second = store.add("a.lua", 1, "note", "use it")
  local third = store.add("z.lua", 2, "note", "test it")
  first.created_at, second.created_at, third.created_at = 100, 100, 101
  first.id, second.id = "comment_100_9", "comment_100_10_1234"
  require("review.storage").save({ ["z.lua"] = { first, third }, ["a.lua"] = { second } })
  store.load(true)
  store.update(first.id, "define it")
  store.reset()
  store.load()

  local markdown = export.deliver()
  eq(texts, { "define it", "use it", "test it" })
  expect_match(markdown, "1. **[NOTE]** `z.lua:8` - define it", true)
  expect_match(markdown, "2. **[NOTE]** `a.lua:1` - use it", true)
  expect_match(markdown, "3. **[NOTE]** `z.lua:2` - test it", true)
end

T["deliver"]["accepts a custom comparison function"] = function()
  config.setup({ export = { sort = function(a, b) return a.line > b.line end } })
  store.add("a.lua", 2, "note", "middle")
  store.add("b.lua", 1, "note", "last")
  store.add("c.lua", 3, "note", "first")
  local markdown = export.deliver()
  expect_match(markdown, "1%. .-first\n2%. .-middle\n3%. .-last")
end

T["deliver"]["leaves the clipboard alone when export.clipboard is off"] = function()
  local called = false
  config.get().export.clipboard = false
  config.get().export.on_export = function() called = true end
  store.add("src/main.lua", 10, "issue", "Fix this bug")

  local markdown = export.deliver()
  expect_match(markdown, "Fix this bug")
  eq(vim.fn.getreg("+"), "untouched")
  eq(called, true)
  eq(export.delivered_message(1), "Exported 1 comment(s) to on_export")
end

T["deliver"]["survives a failing on_export"] = function()
  config.get().export.on_export = function() error("boom") end
  store.add("src/main.lua", 10, "issue", "Fix this bug")

  local markdown, count = export.deliver()
  eq(count, 1)
  eq(vim.fn.getreg("+"), markdown)
end

return T
