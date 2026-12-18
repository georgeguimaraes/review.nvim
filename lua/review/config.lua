local M = {}

---@class ReviewConfig
---@field comment_types table<string, CommentType>
---@field keymaps ReviewKeymaps
---@field branch { base: string|nil, pick_base: boolean }
---@field export ReviewExportConfig
---@field codediff ReviewCodediffConfig

---@class ReviewExportConfig
---@field sort "file"|"created"|fun(a: Comment, b: Comment): boolean
---@field header string header block prepended to exported markdown
---@field clipboard boolean copy the markdown to the + and * registers
---@field on_export nil|fun(markdown: string, comments: Comment[]) called on every export
---@field clear_on_close boolean archive and clear comments when the review closes (q)

---@class CommentType
---@field key string
---@field name string
---@field icon string
---@field hl string
---@field line_hl string

---@class ReviewKeymaps
---@field add_comment string|false
---@field add_note string|false
---@field add_suggestion string|false
---@field add_issue string|false
---@field add_praise string|false
---@field delete_comment string|false
---@field edit_comment string|false
---@field next_comment string|false
---@field prev_comment string|false
---@field list_comments string|false
---@field export_clipboard string|false
---@field send_sidekick string|false
---@field clear_comments string|false
---@field close string|false
---@field toggle_readonly string|false
---@field next_file string|false
---@field prev_file string|false
---@field toggle_file_panel string|false
---@field readonly_add string|false
---@field readonly_delete string|false
---@field readonly_edit string|false
---@field readonly_add_file string|false
---@field add_file_comment string|false
---@field popup_submit string|false
---@field popup_cancel string|false
---@field show_help string|false
---@field popup_cycle_type string|false
---@field toggle_reviewed string|false
---@field readonly_toggle_reviewed string|false

---@class ReviewCodediffConfig
---@field readonly boolean
---@field focus_on_open boolean

---@type ReviewConfig
M.defaults = {
  comment_types = {
    note = { key = "n", name = "Note", icon = "📝", hl = "ReviewNote", line_hl = "ReviewNoteLine" },
    suggestion = { key = "s", name = "Suggestion", icon = "💡", hl = "ReviewSuggestion", line_hl = "ReviewSuggestionLine" },
    issue = { key = "i", name = "Issue", icon = "⚠️", hl = "ReviewIssue", line_hl = "ReviewIssueLine" },
    praise = { key = "p", name = "Praise", icon = "✨", hl = "ReviewPraise", line_hl = "ReviewPraiseLine" },
  },
  keymaps = {
    -- Edit mode (leader-based)
    add_comment = "<localleader>cc",
    add_note = "<localleader>cn",
    add_suggestion = "<localleader>cs",
    add_issue = "<localleader>ci",
    add_praise = "<localleader>cp",
    add_file_comment = "<localleader>cf",
    toggle_reviewed = "<localleader>cr",
    delete_comment = "<localleader>cd",
    edit_comment = "<localleader>ce",
    -- Navigation
    next_comment = "]n",
    prev_comment = "[n",
    next_file = "<Tab>",
    prev_file = "<S-Tab>",
    toggle_file_panel = "f",
    -- Common actions
    list_comments = "c",
    export_clipboard = "C",
    send_sidekick = "S",
    clear_comments = "<C-r>",
    close = "q",
    toggle_readonly = "R",
    -- Readonly mode (simple keys)
    readonly_add = "i",
    readonly_delete = "d",
    readonly_edit = "e",
    readonly_add_file = "F",
    readonly_toggle_reviewed = "r",
    -- Help
    show_help = "?",
    -- Popup keymaps
    popup_submit = "<C-s>",
    popup_cancel = "q",
    popup_cycle_type = "<Tab>",
  },
  branch = {
    base = nil, -- automatic base for :Review branch; nil detects origin/HEAD, main, or master
    pick_base = false, -- open a second branch picker for the base
  },
  export = {
    sort = "file",
    header = table.concat({
      "I reviewed your code and have the following comments. Please address them.",
      "",
      "Comment types: ISSUE (problems to fix), SUGGESTION (improvements), NOTE (observations), PRAISE (positive feedback)",
      "Lines prefixed with ~ refer to the old (left) side of the diff.",
    }, "\n"),
    clipboard = true, -- copy exported markdown to the clipboard
    on_export = nil, -- function(markdown, comments) for tmux, an agent, a file...
    clear_on_close = true, -- q exports, archives and clears; C only exports
  },
  codediff = {
    readonly = true,
    focus_on_open = true,
  },
}

---@type ReviewConfig
M.config = vim.deepcopy(M.defaults)

---@param opts? ReviewConfig
function M.setup(opts)
  -- deepcopy: tbl_deep_extend assigns nested tables by reference when only
  -- one side has them, so edits to config.get() would leak into the defaults
  M.config = vim.tbl_deep_extend("force", vim.deepcopy(M.defaults), opts or {})
end

---@return ReviewConfig
function M.get()
  return M.config
end

return M
