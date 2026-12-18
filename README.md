# review.nvim 🧐

Code review annotations for codediff.nvim, optimized for AI feedback loops.

Inspired by [tuicr](https://github.com/agavra/tuicr).

![review.nvim demo: adding typed comments in a codediff view and exporting them as markdown](assets/demo.gif)

*A review of a diff: an issue, a praise and a range suggestion. Then `C` exports them as markdown.*

## Features

- Comments on lines of a diff, with four types: Note, Suggestion, Issue and Praise
- Comments on a range of lines
- Signs, line highlights and boxes of virtual text for each comment
- Notes that persist across restarts, with or without Git
- An export to the clipboard when you close a review, then an archive of the comments
- Markdown export for AI agents, with a callback for tmux, agents or files
- A command to send the comments to [sidekick.nvim](https://github.com/folke/sidekick.nvim)
- A [history sidebar](#review-one-commit-at-a-time) with separate notes and review marks for each commit
- A branch picker to review a branch against its base. The base is automatic, or you pick it. review.nvim uses the merge base and does not check out the branch.
- Notes on any file, exported with the review comments
- Keyboard navigation that skips reviewed files or commits
- The diff view of codediff.nvim

## Requirements

- Neovim >= 0.10
- [codediff.nvim](https://github.com/esmuellert/codediff.nvim)
- [nui.nvim](https://github.com/MunifTanjim/nui.nvim)

## Installation

The plugin follows [semantic versioning](https://semver.org/). To get only compatible updates, set `version` to a release.

With lazy.nvim:

```lua
{
  "georgeguimaraes/review.nvim",
  version = "*",
  dependencies = {
    "esmuellert/codediff.nvim",
    "MunifTanjim/nui.nvim",
  },
  event = "VeryLazy",
  keys = {
    { "<leader>rr", "<cmd>Review<cr>", desc = "Review working tree" },
    { "<leader>rc", "<cmd>Review commits<cr>", desc = "Review commits" },
    { "<leader>rb", "<cmd>Review branch<cr>", desc = "Review branch" },
    { "<leader>rn", ":Review note<cr>", mode = { "n", "v" }, desc = "Review: note here" },
    { "<leader>re", "<cmd>Review edit<cr>", desc = "Review: edit comment" },
    { "<leader>rd", "<cmd>Review delete<cr>", desc = "Review: delete comment" },
    { "<leader>rx", "<cmd>Review export<cr>", desc = "Review: export" },
  },
  opts = {},
}
```

Some notes on this snippet:

- All the `keys` start with `<leader>r`, so which-key shows them together. Do not map `<leader>r` itself. If you do, Neovim waits for the timeout before it runs the mapping.
- `<leader>rn` uses `:` and not `<cmd>`. In visual mode, `:` becomes `:'<,'>Review note`, so the same key adds single-line notes and range notes.
- `event = "VeryLazy"` loads the plugin shortly after startup. Because of this, notes from earlier sessions show when you open a file. With `cmd = { "Review" }`, notes do not show until you run `:Review` in the session. Use `cmd` only if you do not use notes.
- In the diff view, the plugin sets the single-key mappings (`i`, `d`, `e`, `C`, `q` and others). See [Keybindings](#keybindings-in-diff-view).

## Usage

```vim
:Review              " Open codediff with comment keymaps (default)
:Review open         " Same as :Review
:Review commits      " Review recent commits individually
:Review commits main..HEAD  " Review each commit on HEAD that main does not contain
:Review commits SHA  " Review a single commit (diffs SHA^ against SHA)
:Review commits REV1 REV2  " Review the combined diff between two revisions
:Review branch       " Pick a branch to review (and its base, with branch.pick_base)
:Review branch TARGET [BASE]  " Review TARGET, such as origin/feature, against BASE (no picker)
:Review note         " Add a note on the current line of any file (:'<,'>Review note for a range)
:Review edit         " Edit the comment at the cursor
:Review delete       " Delete the comment at the cursor
:Review close        " Export comments and close the review
:Review export       " Export the comments to the clipboard
:Review preview      " Show the export in a split
:Review sidekick     " Send the comments to sidekick.nvim
:Review list         " List all comments
:Review clear        " Archive comments and remove all review marks
:Review toggle       " Toggle readonly and edit mode
```

## Workflow

`:Review` opens your staged and unstaged changes in a side-by-side diff. The diff opens in a new tab, with a file panel on the left. `:Review branch` shows a list of branches, with your current branch first.

If you run `:Review commits` or `:Review branch` in a review tab, the new diff replaces that tab only after it opens. You keep your comments and review marks. Run `:Review close` once to return to the editor.

Run `:CodeDiff` directly to use CodeDiff with its own focus, keymaps, and editing settings. Review keymaps and read-only mode apply only while you are in a review tab. Press `gf` to edit the file in the previous tab. Return to the review tab to resume the review.

When you review your current branch, review.nvim compares the merge base with your working tree. Thus, the diff includes your uncommitted changes. When you review a different branch, such as `origin/feature-x`, review.nvim compares commits and does not check out the branch.

The base is `origin/HEAD`, `main` or `master`. To use a different base, set `branch.base` or give the base as the second argument. To pick the base from a list after the target, set `branch.pick_base = true`. `:Review branch TARGET [BASE]` never opens a picker.

`<Tab>` and `<S-Tab>` move between files. `f` shows or hides the file panel. `t` switches between the side-by-side layout and the inline layout. `<C-w>h` and `<C-w>l` move between the old (left) pane and the new (right) pane.

To add a comment, press `i` on the line and pick a type from the menu: note, suggestion, issue or praise. The comment box is a markdown buffer, so your `FileType markdown` settings, such as spell check, apply there. The comment shows as a box below the line, with an icon in the sign column.

For a comment on many lines, select the lines in visual mode and press `i`. For a comment on the whole file, press `F`. A comment on the left side shows only on the left side. A comment on the right side shows only on the right side.

When you finish a file, press `r`. The file gets a ✓ in the file panel, and the review goes to the next unreviewed file. `<Tab>` and `<S-Tab>` also skip reviewed files. To go to every file, reviewed or not, use `]f` and `[f` from codediff. Press `r` on a reviewed file to remove the mark. A mark stays only while the file is the same. If the file changes, the mark no longer applies, and `<Tab>` goes to the file again. The ✓ goes away at the next redraw of the file panel, for example when you go to a different file.

`]n` and `[n` go to the next comment and the previous comment. `e` edits the comment at the cursor, and `d` deletes it. `c` shows a list of all the comments in all the files. Pick a comment to go to it.

`C` copies the comments to the clipboard as markdown and shows a preview. `q` exports one more time, archives the comments and closes the review. The next review then starts empty. Paste the markdown into Claude Code, sidekick.nvim (`S`) or a different tool. The export looks like this:

```
1. **[ISSUE]** `src/api.ts:23` - This endpoint does not handle errors
2. **[SUGGESTION]** `src/utils.ts:~10` - The old implementation was cleaner
```

A `~` before the line number means the old (left) side of the diff.

## Review one commit at a time

Starting with v1.14.0, `:Review commits` opens CodeDiff’s history sidebar in place of the commit picker. The two dots between revisions select individual commits. A space selects one combined diff.

| Command | What opens |
|---|---|
| `:Review commits` | The latest 100 non-merge commits, newest first |
| `:Review commits main..HEAD` | Non-merge commits reachable from `HEAD` that are absent from `main` |
| `:Review commits HEAD` | The diff between `HEAD` and its parent |
| `:Review commits main HEAD` | One combined diff between `main` and `HEAD` |

1. Run `:Review commits main..HEAD` on your feature branch.
2. Press Enter on a commit in the sidebar to expand its file list.
3. Press Enter on a file to compare it with the parent commit.
4. Press `i` in the diff to add a comment.
5. Press `r` when you finish the whole commit.

A check mark appears beside the commit. The review advances to the next unreviewed commit. Press `r` on a marked commit to remove its mark. Use `<Tab>` and `<S-Tab>` to skip reviewed commits in either direction. Use `f` in the diff to hide or show the sidebar.

The same line can have different notes in different commits. Use `:Review list` in the history tab to return to a note. If its commit falls outside the current range, open a range that includes it.

## Notes on any file

![review.nvim notes demo: leaving notes on files with no diff open, then seeing them in the review and the export](assets/notes.gif)

*Notes added while reading files, with no diff open. The notes show in the review and in the export like all other comments.*

You do not need a diff to add a comment. Run `:Review note` to add a note to the current line. For a visual selection, use `:'<,'>Review note`. Notes show in the buffer while you read. They also show in the diff when you open a review, and they go into the same export as the other comments.

`:Review edit` and `:Review delete` work at the cursor in all buffers. `:Review list` also works with no diff open: pick a note to open its file at that line. Outside the diff, there are no default keymaps. The [installation](#installation) snippet maps `<leader>rn`, `<leader>re` and `<leader>rd` for these commands.

Notes follow your edits. While the buffer is open, each note is attached to an extmark. When you write the file, review.nvim updates the stored line numbers. If you add lines above a note, the note stays on the same code.

Inside a Git repository, you can add notes to files under the repository root. Outside Git, you can add notes to files under Neovim’s working directory. Use `:pwd` to see that directory.

**Outside Git, each working directory has its own notes.** For example, if you add a note to `src/api.lua` and run `:cd src`, the note disappears from view. Run `:cd ..` to see it again.

## How comments are stored

review.nvim saves comments in `~/.local/share/nvim/review/` (the Neovim data directory). Comments stay after a restart, so you can stop a review and continue it later.

All branches in a Git repository share one comment store. The comment list and export include all saved comments, even when the history sidebar shows a smaller range. review.nvim warns you about comments from other branches.

Neovim sessions that use the same store share one review. Comments and marks refresh when Neovim regains focus. If two sessions edit the same note, the first save wins. The other session warns you and keeps your draft open so you can copy it.

By default, closing the review in one session ends it for all sessions. Set `export.clear_on_close = false` to continue in another session. If the review changes during export, review.nvim keeps the live review.

A file mark applies to the exact contents of both sides of the diff. A history mark applies to the full commit hash. If you amend a commit, the new commit starts without the old notes or mark. The original notes keep their original hash.

| Action | Comments and review marks |
|---|---|
| `C` or `:Review export` | Export comments and keep both comments and marks. |
| `q` or `:Review close` | Export comments. By default, archive the comments and clear both comments and marks. |
| `:Review clear` | Archive the comments and clear both comments and marks without exporting. |

Set `export.clear_on_close = false` to keep comments and marks when you close the review. review.nvim keeps archived comments for 30 days. Exports and archives exclude review marks.

## Keybindings (in diff view)

`r`, `<Tab>`, and `<S-Tab>` act on commits in history and on files in other diffs. The history sidebar also accepts `r`, `<Tab>`, and `<S-Tab>`.

**Readonly mode** (default):
| Key | Action |
|-----|--------|
| `i` | Add a comment (pick the type from a menu) |
| `F` | Add a comment on the whole file |
| `r` | Mark the file or commit and advance, or remove its mark |
| `d` | Delete the comment at the cursor |
| `e` | Edit the comment at the cursor |
| `c` | List all comments |
| `f` | Show or hide the file panel or history sidebar |
| `R` | Toggle readonly and edit mode |
| `<Tab>` | Next unreviewed file or commit |
| `<S-Tab>` | Previous unreviewed file or commit |
| `]f` / `[f` | Next file and previous file, including reviewed files (from codediff) |
| `]n` | Next comment |
| `[n` | Previous comment |
| `C` | Export to the clipboard and show a preview |
| `S` | Send the comments to sidekick.nvim |
| `<C-r>` | Archive comments and remove all review marks |
| `q` | Export and close the review (see [storage settings](#how-comments-are-stored)) |
| `t` | Toggle the side-by-side and inline layouts |
| `?` | Show the review.nvim help |
| `g?` | Show the codediff help |

**Edit mode** (when `codediff.readonly = false`):
| Key | Action |
|-----|--------|
| `<localleader>cc` | Add a comment (pick the type from a menu) |
| `<localleader>cn/cs/ci/cp` | Add a Note, Suggestion, Issue or Praise |
| `<localleader>cf` | Add a comment on the whole file |
| `<localleader>cr` | Mark the file or commit and advance, or remove its mark |
| `<localleader>cd` | Delete the comment |
| `<localleader>ce` | Edit the comment |

**Comment popup** (when you add or edit a comment):
| Key | Action |
|-----|--------|
| `Enter` | Insert mode: add a new line. Normal mode: submit the comment |
| `Ctrl+s` | Submit the comment |
| `Tab` | Go to the next comment type |
| `Esc` / `q` | Cancel (normal mode) |

## Configuration

To disable a keymap, set it to `false`.

**Keymap options**
| Option | Default | Action |
|--------|---------|--------|
| `add_comment` | `<localleader>cc` | Add a comment, pick the type (edit mode) |
| `add_note` | `<localleader>cn` | Add a note (edit mode) |
| `add_suggestion` | `<localleader>cs` | Add a suggestion (edit mode) |
| `add_issue` | `<localleader>ci` | Add an issue (edit mode) |
| `add_praise` | `<localleader>cp` | Add a praise (edit mode) |
| `add_file_comment` | `<localleader>cf` | Add a comment on the whole file (edit mode) |
| `toggle_reviewed` | `<localleader>cr` | Mark the file or commit and advance, or remove its mark (edit mode) |
| `delete_comment` | `<localleader>cd` | Delete the comment (edit mode) |
| `edit_comment` | `<localleader>ce` | Edit the comment (edit mode) |
| `next_comment` | `]n` | Next comment |
| `prev_comment` | `[n` | Previous comment |
| `next_file` | `<Tab>` | Next unreviewed file or commit |
| `prev_file` | `<S-Tab>` | Previous unreviewed file or commit |
| `toggle_file_panel` | `f` | Show or hide the file panel or history sidebar |
| `list_comments` | `c` | List all comments |
| `export_clipboard` | `C` | Export to the clipboard |
| `send_sidekick` | `S` | Send the comments to sidekick.nvim |
| `clear_comments` | `<C-r>` | Archive comments and remove all review marks |
| `close` | `q` | Export comments and close the review |
| `toggle_readonly` | `R` | Toggle readonly and edit mode |
| `show_help` | `?` | Show the review.nvim help |
| `readonly_add` | `i` | Add a comment (readonly mode) |
| `readonly_add_file` | `F` | Add a comment on the whole file (readonly mode) |
| `readonly_toggle_reviewed` | `r` | Mark the file or commit and advance, or remove its mark (readonly mode) |
| `readonly_delete` | `d` | Delete the comment (readonly mode) |
| `readonly_edit` | `e` | Edit the comment (readonly mode) |
| `popup_submit` | `<C-s>` | Submit the comment (popup, insert mode and normal mode) |
| `popup_cancel` | `q` | Cancel the comment (popup, normal mode) |
| `popup_cycle_type` | `<Tab>` | Go to the next comment type (popup) |

**Other options**
| Option | Default | Meaning |
|--------|---------|---------|
| `codediff.focus_on_open` | `true` | Focus the modified pane when a review opens. Set this option to `false` to keep CodeDiff’s initial focus. |
| `codediff.readonly` | `true` | Make the diff panes read-only and use the single-key mappings above |
| `branch.base` | `nil` | The base for `:Review branch`. With `nil`, use `origin/HEAD`, then `main` or `master` |
| `branch.pick_base` | `false` | After you pick a target, open a second picker for its base |
| `export.sort` | `"file"` | Sort exports and the comment list by file and line, by creation time (`"created"`), or with a comparison function. |
| `export.header` | The four-line header in [Export format](#export-format) | The text at the top of every export |
| `export.clipboard` | `true` | Copy the export to the `+` and `*` registers |
| `export.on_export` | `nil` | `function(markdown, comments)` that runs on every export |
| `export.clear_on_close` | `true` | `q` archives comments and removes all review marks after the export |

An example setup:

```lua
require("review").setup({
  comment_types = {
    note = { key = "n", name = "Note", icon = "📝", hl = "ReviewNote" },
    suggestion = { key = "s", name = "Suggestion", icon = "💡", hl = "ReviewSuggestion" },
    issue = { key = "i", name = "Issue", icon = "⚠️", hl = "ReviewIssue" },
    praise = { key = "p", name = "Praise", icon = "✨", hl = "ReviewPraise" },
  },
  keymaps = {
    add_note = "<localleader>cn",
    add_suggestion = "<localleader>cs",
    add_issue = "<localleader>ci",
    add_praise = "<localleader>cp",
    delete_comment = "<localleader>cd",
    edit_comment = "<localleader>ce",
    next_comment = "]n",
    prev_comment = "[n",
    toggle_file_panel = "f",
  },
  codediff = {
    readonly = true,
    focus_on_open = true,
  },
  branch = {
    base = "main",
    pick_base = false,
  },
  export = {
    sort = "file",
    header = "Review feedback:\nPlease address every comment.",
    clipboard = true,
    on_export = nil,
    clear_on_close = true,
  },
})
```

## Export format

The export contains a numbered list of comments in Markdown.

```markdown
I reviewed your code and have the following comments. Please address them.

Comment types: ISSUE (problems to fix), SUGGESTION (improvements), NOTE (observations), PRAISE (positive feedback)
Lines prefixed with ~ refer to the old (left) side of the diff.

1. **[ISSUE]** `src/components/Button.tsx:23` - Wrapping onClick creates a new function every render
2. **[SUGGESTION]** `src/utils/api.ts:~45` - The old implementation was cleaner
3. **[NOTE]** `a1b2c3d4:src/hooks/useAuth.ts:12-18` - Check the token expiry before retrying
```

History notes start with the first eight characters of the commit hash. In item 3, the note applies to lines 12 through 18 in commit `a1b2c3d4`. A `~` before a line number refers to the old side of the diff.

`export.header` replaces the first four lines. A custom header also replaces the comment types and the `~` legend. If the reader needs them, explain them in your header.

### Comment order

By default, review.nvim sorts comments by file path and then by line number. To keep instructions in the order you wrote them across files, use this setting.

```lua
require("review").setup({
  export = { sort = "created" },
})
```

Editing a comment does not change its creation time. The export, preview, `on_export` callback, and comment list (`c` or `:Review list`) use the same order.

For a custom order, set `export.sort` to a function that takes two comments. Return `true` when the first comment should come before the second.

## Export targets

Each export (`C`, `:Review export` and `q`) copies the markdown to the clipboard. It also calls `export.on_export` if you set it. Use `on_export` to send the export to a tmux pane, a file that an agent reads, Avante or a different tool.

```lua
require("review").setup({
  export = {
    clipboard = true,
    on_export = function(markdown, comments)
      -- send it to the pane on the right
      vim.fn.system({ "tmux", "send-keys", "-t", "right", markdown, "Enter" })
    end,
  },
})
```

`comments` is the list of comment tables (`file`, `line`, `line_end`, `side`, `type`, `text`). For history notes, `commit` contains the full commit hash. Use these fields to make your own format.

## Health check

`:checkhealth review` checks Neovim, git, codediff.nvim, nui.nvim and the clipboard. It also checks that the codediff functions that review.nvim calls exist. Thus, a version mismatch between the two plugins shows in the health check, not as an error on `:Review`.

## Tests

The tests use [mini.test](https://github.com/nvim-mini/mini.test). On the first run, `make` clones the dependencies into `deps/`.

```bash
make test        # unit tests (tests/test_*.lua)
make test-e2e    # end-to-end tests: run :Review in a child Neovim with codediff.nvim and nui.nvim
make test-all    # both
make test-file FILE=tests/test_store.lua
```

The end-to-end tests compare screenshots with the files in `tests/e2e/screenshots/`. If you change the UI on purpose, delete the screenshot and run the tests again to make a new one.

## License

Copyright 2025 George Guimarães

review.nvim uses the Apache License, Version 2.0. See [LICENSE](LICENSE) for details.
