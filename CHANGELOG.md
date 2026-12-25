# Changelog

**Upgrading to 1.14.0**

* `:Review commits` now opens the history sidebar in place of the commit picker. Use `:Review commits main..HEAD` for individual commits or `:Review commits main HEAD` for one combined diff. [Review one commit at a time](README.md#review-one-commit-at-a-time)
* In history, `r` marks a whole commit. Notes and marks follow the commit hash. The comment list and exports show the first eight characters of the hash. [#64](https://github.com/georgeguimaraes/review.nvim/issues/64)
* Set `export.sort = "created"` to keep comments in the order you wrote them. The default remains file path and line number. You can also supply a comparison function. [#70](https://github.com/georgeguimaraes/review.nvim/issues/70)

## [1.14.2](https://github.com/georgeguimaraes/review.nvim/compare/v1.14.1...v1.14.2) (2026-12-25)


### Miscellaneous

* **deps:** Update release-please-action to 5.0.4 ([0408bcc](https://github.com/georgeguimaraes/review.nvim/commit/0408bcc5d33b692fc783ccb89ce7137460fbbbfb))

## [1.14.1](https://github.com/georgeguimaraes/review.nvim/compare/v1.14.0...v1.14.1) (2026-12-18)


### Bug Fixes

* Preserve review changes across Neovim sessions ([#61](https://github.com/georgeguimaraes/review.nvim/issues/61)) ([e8c4dd3](https://github.com/georgeguimaraes/review.nvim/commit/e8c4dd318e4c3e64e33bb38b79377f4cbc302b3b))
* Wrap long comments to the window width ([#68](https://github.com/georgeguimaraes/review.nvim/issues/68)) ([e5d9d2f](https://github.com/georgeguimaraes/review.nvim/commit/e5d9d2feb8c6a9254333eabbbd2a878641d8c6ad))

## [1.14.0](https://github.com/georgeguimaraes/review.nvim/compare/v1.13.1...v1.14.0) (2026-12-18)


### Features

* Review individual commits in the CodeDiff history sidebar ([3232fc7](https://github.com/georgeguimaraes/review.nvim/commit/3232fc753ddd24c8bb8538328b676f6a8b67b795)), refs [#64](https://github.com/georgeguimaraes/review.nvim/issues/64)
* Support creation order and custom sorting for comments ([75167df](https://github.com/georgeguimaraes/review.nvim/commit/75167df158ad38b0d7466ab2bbe71e9e245337ac)), refs [#70](https://github.com/georgeguimaraes/review.nvim/issues/70)


### Bug Fixes

* Move the history cursor before loading commit files ([e62e6a6](https://github.com/georgeguimaraes/review.nvim/commit/e62e6a68db38151fd34896aa07193c5a3a3d10bf))
* Navigate to the nearest comment within the current file ([bc98145](https://github.com/georgeguimaraes/review.nvim/commit/bc9814593ddfc1005e1cad577dae402a6d6de31d))
* Replace the current review tab when switching diffs ([2e95475](https://github.com/georgeguimaraes/review.nvim/commit/2e95475adc8480225079104549ad758b4681f21d)), refs [#65](https://github.com/georgeguimaraes/review.nvim/issues/65)
* Send review comments to Sidekick as literal text ([33b12ac](https://github.com/georgeguimaraes/review.nvim/commit/33b12acc7434b6122225a20778230a1a8ecccbb3))


### Documentation

* Explain commit reviews, tab replacement, and comment sorting ([dedb6b6](https://github.com/georgeguimaraes/review.nvim/commit/dedb6b676d1e0d673aae0217b43f3edb6700d4d3))

## [1.13.1](https://github.com/georgeguimaraes/review.nvim/compare/v1.13.0...v1.13.1) (2026-12-18)


### Bug Fixes

* Limit review keymaps and read-only mode to active review tabs ([d69e739](https://github.com/georgeguimaraes/review.nvim/commit/d69e739d389dc342f186ef51a57fb8ecfb54702a)), refs [#69](https://github.com/georgeguimaraes/review.nvim/issues/69)

## [1.13.0](https://github.com/georgeguimaraes/review.nvim/compare/v1.12.0...v1.13.0) (2026-12-18)


### Features

* Support notes outside Git repositories ([b928f61](https://github.com/georgeguimaraes/review.nvim/commit/b928f61b21fb6e188e7aff42eda510b79e75963e)), refs [#73](https://github.com/georgeguimaraes/review.nvim/issues/73)


### Bug Fixes

* Resolve note paths inside Git repositories on Windows ([810524c](https://github.com/georgeguimaraes/review.nvim/commit/810524cbf4928c072da2465611722f32bdba826b))


### Miscellaneous

* **ci:** Pin GitHub Actions to commit SHAs ([0a379fa](https://github.com/georgeguimaraes/review.nvim/commit/0a379fae01709645956005f76c4650b7740931a3))
* **deps:** bump googleapis/release-please-action from 5.0.0 to 5.0.3 ([#75](https://github.com/georgeguimaraes/review.nvim/issues/75)) ([840a622](https://github.com/georgeguimaraes/review.nvim/commit/840a622266cf6a7f84758e929b13e09bd7d4d8f5))
* **deps:** bump rhysd/action-setup-vim from 1.6.1 to 1.6.2 ([#74](https://github.com/georgeguimaraes/review.nvim/issues/74)) ([e82e2e2](https://github.com/georgeguimaraes/review.nvim/commit/e82e2e2afd5ff82d7e4e17ec9b91fc8dfabb94b9))

## [1.12.0](https://github.com/georgeguimaraes/review.nvim/compare/v1.11.0...v1.12.0) (2026-10-13)


### Features

* Mark files as reviewed ([#59](https://github.com/georgeguimaraes/review.nvim/issues/59)) ([f0cd307](https://github.com/georgeguimaraes/review.nvim/commit/f0cd30711ac9ed29c628668cf4052ba698b7c5c5)), closes [#55](https://github.com/georgeguimaraes/review.nvim/issues/55)

## [1.11.0](https://github.com/georgeguimaraes/review.nvim/compare/v1.10.1...v1.11.0) (2026-10-13)


### Features

* Add optional interactive base branch picker ([#56](https://github.com/georgeguimaraes/review.nvim/issues/56)) ([e3018c3](https://github.com/georgeguimaraes/review.nvim/commit/e3018c3f0b0565eac1fdc80b14e60935a4c28630))
* Make review header configurable ([#52](https://github.com/georgeguimaraes/review.nvim/issues/52)) ([7aed6c4](https://github.com/georgeguimaraes/review.nvim/commit/7aed6c4a84916bf416068fe4da89d6dd8c1706fa))
* Set the markdown filetype on the comment box ([#57](https://github.com/georgeguimaraes/review.nvim/issues/57)) ([d9eb26e](https://github.com/georgeguimaraes/review.nvim/commit/d9eb26e9670323d2207271099821d5ae891d9007)), closes [#53](https://github.com/georgeguimaraes/review.nvim/issues/53)


### Bug Fixes

* **comments:** file navigation ([#54](https://github.com/georgeguimaraes/review.nvim/issues/54)) ([b677c15](https://github.com/georgeguimaraes/review.nvim/commit/b677c1520fcbc9df070f86bc47934f1937bab045))


### Documentation

* Record the demo gifs in Victor Mono ([f72a347](https://github.com/georgeguimaraes/review.nvim/commit/f72a347538913ac558d2440dd3899426a2dd85ae))
* Update the README and help for 1.11 ([#58](https://github.com/georgeguimaraes/review.nvim/issues/58)) ([5d2a0b0](https://github.com/georgeguimaraes/review.nvim/commit/5d2a0b0a969ae19e8fc639888ed7ec5d3e4a2b05))

## [1.10.1](https://github.com/georgeguimaraes/review.nvim/compare/v1.10.0...v1.10.1) (2026-09-17)


### Documentation

* Fix the lazy.nvim example ([bd1e376](https://github.com/georgeguimaraes/review.nvim/commit/bd1e376479d6c9d00fafaffa810d4f21649f9c83))
* version = "*" in the lazy.nvim example ([daa19cf](https://github.com/georgeguimaraes/review.nvim/commit/daa19cfbd1bc2c7b1c20adef057fc281799e21a0))


### Continuous Integration

* Let release-please create the tag and GitHub release ([228b335](https://github.com/georgeguimaraes/review.nvim/commit/228b335e9ba257c234f17b8ca971e22a155e552c))

## [1.10.0](https://github.com/georgeguimaraes/review.nvim/compare/v1.9.2...v1.10.0) (2026-09-17)


### Features

* Add export.on_export callback and :checkhealth review ([1c9586e](https://github.com/georgeguimaraes/review.nvim/commit/1c9586e8ee6ab8c5f0536fb5395a4d7916af89ab))
* Add Review branch with a branch picker ([8061612](https://github.com/georgeguimaraes/review.nvim/commit/8061612e8470a79de69b69b13bcb0edd26b8e0c4))
* Keep note positions in step with edits ([d8c80d0](https://github.com/georgeguimaraes/review.nvim/commit/d8c80d0500c1812a7ffa89baaa076b7b9ce479f7))
* Notes on any file with :Review note ([1b43daa](https://github.com/georgeguimaraes/review.nvim/commit/1b43daa411a10a881e803870fc4522cdf5dc51cd))
* One comment store per repo, archived and cleared on close ([c8ec75e](https://github.com/georgeguimaraes/review.nvim/commit/c8ec75e482d5708a3ef598f77cfc11437397f801))


### Documentation

* Add a gif of notes outside the diff, captions for both ([27bda4f](https://github.com/georgeguimaraes/review.nvim/commit/27bda4f68a1dc0ed75ce609c0efcdcaaa9a783b5))
* Bring the README up to date ([ef08a68](https://github.com/georgeguimaraes/review.nvim/commit/ef08a682759a27b7f4ca223448cfe6ea75b8d466))


### Tests

* Don't depend on how :checkhealth renders ([977b489](https://github.com/georgeguimaraes/review.nvim/commit/977b48906948399706334709b563f2d1e4301f6b))
* Wait for normal mode after popup submits ([1948500](https://github.com/georgeguimaraes/review.nvim/commit/19485003119b9396466b2f0acbb6ebdf843c4299))


### Continuous Integration

* Test against nvim stable and nightly ([73e84a5](https://github.com/georgeguimaraes/review.nvim/commit/73e84a51e2628cf88df380434f42c4c4d877197a))

## [1.9.2](https://github.com/georgeguimaraes/review.nvim/compare/v1.9.1...v1.9.2) (2026-09-16)


### Bug Fixes

* Follow codediff.nvim API changes for paths and explorer ([58a5b29](https://github.com/georgeguimaraes/review.nvim/commit/58a5b29fe53fbd38959c2a72de380f17317726dc)), closes [#39](https://github.com/georgeguimaraes/review.nvim/issues/39)
* Keep review keymaps on the diff panes and refocus only once ([33256ea](https://github.com/georgeguimaraes/review.nvim/commit/33256eaaea53137f48958f7bb015181ff434defa))
* prevent FileType autocmd conflicts with plugins like render-markdown.nvim ([211cc2f](https://github.com/georgeguimaraes/review.nvim/commit/211cc2f45af84ba2621b9b12cbf4e172b3bb50e6))
* prevent focus stealing on file select and keymaps on explorer buffer ([63f2502](https://github.com/georgeguimaraes/review.nvim/commit/63f25027d038b7e54e53f0d17d781bd0d7bc71f3))
* Restore buffer options when a review closes ([bc71bc4](https://github.com/georgeguimaraes/review.nvim/commit/bc71bc4fe0c6facdbdd2d3f5c4c024461c0daee2)), closes [#38](https://github.com/georgeguimaraes/review.nvim/issues/38)
* show configured popup submit key ([db3bd60](https://github.com/georgeguimaraes/review.nvim/commit/db3bd607edf25d1f78d781c8ba40a16e227598ac))
* support codediff &gt;= 2.50.0 typed Path return from get_paths ([50a8b54](https://github.com/georgeguimaraes/review.nvim/commit/50a8b549be1cc4b0197b02d9684b9c5724629080))


### Miscellaneous

* Add Dependabot for GitHub Actions ([#43](https://github.com/georgeguimaraes/review.nvim/issues/43)) ([d09662d](https://github.com/georgeguimaraes/review.nvim/commit/d09662da1d9aea623650823fdc951f8d1420b7c0))
* **deps:** bump actions/checkout from 4 to 7 ([#46](https://github.com/georgeguimaraes/review.nvim/issues/46)) ([ccaec23](https://github.com/georgeguimaraes/review.nvim/commit/ccaec23e8f08be8325190ac2d17ddb9f43350f23))
* **deps:** bump googleapis/release-please-action from 4 to 5 ([#45](https://github.com/georgeguimaraes/review.nvim/issues/45)) ([a15b8c2](https://github.com/georgeguimaraes/review.nvim/commit/a15b8c2f026508681a05910dc79a8ea43f7b2c67))


### Documentation

* Add demo gif to the README ([5e9f762](https://github.com/georgeguimaraes/review.nvim/commit/5e9f7628c3997e19382a82433145ddf01e27f7ae))
* Record the demo in Tokyo Night ([ceca3b0](https://github.com/georgeguimaraes/review.nvim/commit/ceca3b01f9e53b950a67c5109199f6545265089c))


### Tests

* Migrate to mini.test and add e2e suite against real codediff ([f77246c](https://github.com/georgeguimaraes/review.nvim/commit/f77246c3071ed831cd27e6e9bda5ace89048ea54))

## [1.9.1](https://github.com/georgeguimaraes/review.nvim/compare/v1.9.0...v1.9.1) (2026-03-16)


### Bug Fixes

* don't steal focus from floating windows during session init ([400dffe](https://github.com/georgeguimaraes/review.nvim/commit/400dffe09ddeda450959544fcb3d60d1834c5577)), closes [#29](https://github.com/georgeguimaraes/review.nvim/issues/29)


### Documentation

* recommend pinning to released tags in installation ([33622c8](https://github.com/georgeguimaraes/review.nvim/commit/33622c81154ded1d681ea033ed49e3e9061c0a19))

## [1.9.0](https://github.com/georgeguimaraes/review.nvim/compare/v1.8.1...v1.9.0) (2026-03-05)


### Features

* add &lt;localleader&gt;cc to add comment with type picker in edit mode ([f788b03](https://github.com/georgeguimaraes/review.nvim/commit/f788b03e8b954332a3af32fa13420b7fe2fdaf05))


### Bug Fixes

* use localleader instead of leader for buffer-local edit mode keymaps ([19440b5](https://github.com/georgeguimaraes/review.nvim/commit/19440b57634a5e512334f9581f6c15a85bf0ff1d))

## [1.8.1](https://github.com/georgeguimaraes/review.nvim/compare/v1.8.0...v1.8.1) (2026-03-05)


### Miscellaneous

* remove unused export config options (context_lines, include_file_stats) ([77e5a1a](https://github.com/georgeguimaraes/review.nvim/commit/77e5a1a794f80ad397e4c1985793daf9a8ef90e5))

## [1.8.0](https://github.com/georgeguimaraes/review.nvim/compare/v1.7.0...v1.8.0) (2026-03-05)


### Features

* support single commit review with :Review commits SHA ([abe44ca](https://github.com/georgeguimaraes/review.nvim/commit/abe44ca1e7b3e893d5e708e9a56cb0158c8b4333))


### Documentation

* add single commit usage to README and command desc ([ba5ba10](https://github.com/georgeguimaraes/review.nvim/commit/ba5ba1067663ee2e86a6942393c03edd04c52e61))

## [1.7.0](https://github.com/georgeguimaraes/review.nvim/compare/v1.6.3...v1.7.0) (2026-03-05)


### Features

* scope storage to revision range, enforce contiguous commit selection ([378b0ea](https://github.com/georgeguimaraes/review.nvim/commit/378b0ea90bcd3f2d39da6e8bf8a18cfe78bfc774))


### Bug Fixes

* bind picker reset to r instead of n, update help text ([d7d96a5](https://github.com/georgeguimaraes/review.nvim/commit/d7d96a50d789f836f5a3f12b6c49213bc3b17c9f))
* hide block cursor in commit picker ([fedd052](https://github.com/georgeguimaraes/review.nvim/commit/fedd05280753c4ba200e6dab799743b000e3881d))
* lock cursor to checkbox column in picker, drop guicursor hack ([9339d67](https://github.com/georgeguimaraes/review.nvim/commit/9339d67a179d5c37243e04e7023c7c74c652ede4))
* pass file paths directly to render_for_buffer, focus right pane on tab enter ([a1759c2](https://github.com/georgeguimaraes/review.nvim/commit/a1759c26bcc9b6285f1772d7dcbe57c38095b197))
* picker help text says select range ([6030157](https://github.com/georgeguimaraes/review.nvim/commit/6030157afd4040516d9f59d79f1d4f5e6fbb7333))
* re-setup hooks after codediff layout toggle ([4de4962](https://github.com/georgeguimaraes/review.nvim/commit/4de4962ff6fedad5a94562fe2b00100db38c1933))
* relativize paths against git root, align comment boxes across panes ([d71a621](https://github.com/georgeguimaraes/review.nvim/commit/d71a621c17e215707767db1c3c65e90e9af8cf09))
* remove full-line Visual highlight from picker range selection ([eebdf35](https://github.com/georgeguimaraes/review.nvim/commit/eebdf35c73a3ceae2258b9401489958974f927a2))
* use cursorlineopt=line to avoid block cursor in picker ([3a02930](https://github.com/georgeguimaraes/review.nvim/commit/3a02930909c677262f01474917bd3f89e9c04d7a))


### Documentation

* add layout toggle and codediff help to keybindings ([63f1750](https://github.com/georgeguimaraes/review.nvim/commit/63f1750ee2882dc8565eb9a61c49b14acdc4735f))


### Code Refactoring

* extract shared normalize_path, clean up review issues ([864904e](https://github.com/georgeguimaraes/review.nvim/commit/864904e8df1cd772a6b770b916d47ecbf6f697ea))

## [1.6.3](https://github.com/georgeguimaraes/review.nvim/compare/v1.6.2...v1.6.3) (2026-03-04)


### Documentation

* mention XDG data directory for comment storage ([916209d](https://github.com/georgeguimaraes/review.nvim/commit/916209d72eb1e2992baa5c168724482a27d940dc))

## [1.6.2](https://github.com/georgeguimaraes/review.nvim/compare/v1.6.1...v1.6.2) (2026-03-04)


### Miscellaneous

* move emoji after plugin name in README title ([2041881](https://github.com/georgeguimaraes/review.nvim/commit/2041881247801f0d13dc8c00ace04063a21d2245))
* use review.nvim as plugin name consistently ([687cdb0](https://github.com/georgeguimaraes/review.nvim/commit/687cdb0dd8a2e4b1a38ff7f1aab577b123a71466))


### Documentation

* explain ~ prefix for old-side lines in export header ([1b32cd5](https://github.com/georgeguimaraes/review.nvim/commit/1b32cd50a780821a6a2d7ba4e333bccb10a595da))

## [1.6.1](https://github.com/georgeguimaraes/review.nvim/compare/v1.6.0...v1.6.1) (2026-03-04)


### Documentation

* add vim help file and g? entry to help popup ([ca6632b](https://github.com/georgeguimaraes/review.nvim/commit/ca6632ba5b9b37b7ed9f05946b513dc347db0f54))

## [1.6.0](https://github.com/georgeguimaraes/review.nvim/compare/v1.5.0...v1.6.0) (2026-03-03)


### Features

* add configurable file panel toggle keymap ([6cd2567](https://github.com/georgeguimaraes/review.nvim/commit/6cd2567ca5ac07b67366075b33dc83699690b772))
* allow open_commits to accept rev arguments directly ([#16](https://github.com/georgeguimaraes/review.nvim/issues/16)) ([97180f8](https://github.com/georgeguimaraes/review.nvim/commit/97180f86548253a6990bbeda3056e02df1d7e85d))
* Comment side awareness, help popup, and picker improvements ([#20](https://github.com/georgeguimaraes/review.nvim/issues/20)) ([fb70ca5](https://github.com/georgeguimaraes/review.nvim/commit/fb70ca5db078d95fadf87dcb52a6326c299d8a05))


### Bug Fixes

* **popup:** exit insert mode after submit, add configurable keymaps ([#17](https://github.com/georgeguimaraes/review.nvim/issues/17)) ([004ae79](https://github.com/georgeguimaraes/review.nvim/commit/004ae79ede88ce8655a777c87fb8d200c86b7bf6))


### Documentation

* document keymap options ([3602c4e](https://github.com/georgeguimaraes/review.nvim/commit/3602c4ecb9abcd661c7e94815cd335f18beb527c))

## [1.5.0](https://github.com/georgeguimaraes/review.nvim/compare/v1.4.0...v1.5.0) (2026-01-29)


### Features

* improve edit mode and make all keymaps configurable ([#14](https://github.com/georgeguimaraes/review.nvim/issues/14)) ([e86a26d](https://github.com/georgeguimaraes/review.nvim/commit/e86a26db7f14f6207ad36c491d5010a28f966808))


### Bug Fixes

* enable syntax highlighting when reviewing commits ([#11](https://github.com/georgeguimaraes/review.nvim/issues/11)) ([d50dc2f](https://github.com/georgeguimaraes/review.nvim/commit/d50dc2f307d93cfc8672d5ee8aa27487f1b82bd7))

## [1.4.0](https://github.com/georgeguimaraes/review.nvim/compare/v1.3.0...v1.4.0) (2026-01-15)


### Features

* add commit picker and auto-jump to first hunk ([d828f63](https://github.com/georgeguimaraes/review.nvim/commit/d828f63c5ca2d50f8adaebfb33015cfb25fd0708))
* add sidekick.nvim integration ([1c183ee](https://github.com/georgeguimaraes/review.nvim/commit/1c183eef5a1ee55f086806e2f7131de480d6c28f))
* auto-export comments to clipboard on close ([2584566](https://github.com/georgeguimaraes/review.nvim/commit/258456653c8d4617f88e46222c03a54d96e113b1))
* auto-switch to unified view on open ([d1a6a42](https://github.com/georgeguimaraes/review.nvim/commit/d1a6a426bd6976cb7bec57ac1ced991cdec61af4))
* change keymaps - C for export, C-r for clear ([29f9f8b](https://github.com/georgeguimaraes/review.nvim/commit/29f9f8b78cd80efe4e5ac93979e859720174b69e))
* improve UX with focus management and export preview ([cfa3561](https://github.com/georgeguimaraes/review.nvim/commit/cfa35612d2add9799dab716cf1accdd092c8aac6))
* initial implementation of diffnotes.nvim ([2939401](https://github.com/georgeguimaraes/review.nvim/commit/2939401e054d148557e280b282ac3680fa7401ac))
* multi-line comments with box-style virtual text ([693b9f2](https://github.com/georgeguimaraes/review.nvim/commit/693b9f25c7ba7ab53c6bb4f62e26fcc5eea42ac7))
* persist comments per branch ([4433a78](https://github.com/georgeguimaraes/review.nvim/commit/4433a78b6d77ae7dd080d2e8a7006e36be5adc14))


### Bug Fixes

* export preview buffer handling and focus restoration ([b48249a](https://github.com/georgeguimaraes/review.nvim/commit/b48249a51dff5bf14726979401b2ff1e32bcd951))
* focus picker window on open ([507b111](https://github.com/georgeguimaraes/review.nvim/commit/507b11119e4285061d918d5c36c0ddce9c2111c9))
* issue keymaps not cleared on close ([#5](https://github.com/georgeguimaraes/review.nvim/issues/5)) ([98a1986](https://github.com/georgeguimaraes/review.nvim/commit/98a19868c389c03e007c8cbcb2e31d01fc020a6f))
* mark release PR as tagged after release creation ([b2a17b0](https://github.com/georgeguimaraes/review.nvim/commit/b2a17b03d888d9b2c4dcdba6c05f944eea748ff1))
* picker keymaps and remove select all option ([23c850b](https://github.com/georgeguimaraes/review.nvim/commit/23c850b362e88910ab47ee02173db684de530340))
* remove invalid diff1_plain layout config ([7ef7d72](https://github.com/georgeguimaraes/review.nvim/commit/7ef7d72591dc2ab73dd71bf449d15f5a5bbcf5a4))
* toggle layout for current entry explicitly ([001668d](https://github.com/georgeguimaraes/review.nvim/commit/001668d3da5217a91296015dad64a9af47fa26f9))


### Miscellaneous

* add Apache 2.0 license ([54c7aca](https://github.com/georgeguimaraes/review.nvim/commit/54c7aca13227c4eee82f0a59c33f8b34d54017b0))
* add release-please config and manifest files ([71ad52a](https://github.com/georgeguimaraes/review.nvim/commit/71ad52acd8b96d51fd94d463cce2b8cb4a1b033b))
* **main:** release 1.0.0 ([#1](https://github.com/georgeguimaraes/review.nvim/issues/1)) ([78c1c97](https://github.com/georgeguimaraes/review.nvim/commit/78c1c9742b3a43825d0d02753b72f08b4a38dab8))
* **main:** release 1.1.0 ([#2](https://github.com/georgeguimaraes/review.nvim/issues/2)) ([f47e2a4](https://github.com/georgeguimaraes/review.nvim/commit/f47e2a4363cfcb22a259d09460df3531e988f986))
* **main:** release 1.2.0 ([#3](https://github.com/georgeguimaraes/review.nvim/issues/3)) ([e730613](https://github.com/georgeguimaraes/review.nvim/commit/e730613d669f45c86bd87b1705e8db244d5f0a04))
* **main:** release 1.3.0 ([#4](https://github.com/georgeguimaraes/review.nvim/issues/4)) ([d7184b5](https://github.com/georgeguimaraes/review.nvim/commit/d7184b5e192c607cc271effdfd2d558ad3b45175))


### Documentation

* add keymap examples to README ([f5e49ec](https://github.com/georgeguimaraes/review.nvim/commit/f5e49ec1b36f072a37414472df3b587687c43868))
* credit tuicr as inspiration ([845b334](https://github.com/georgeguimaraes/review.nvim/commit/845b334af0f542348a328dedd5381b22fe85bc38))
* simplify config with opts ([4cccd98](https://github.com/georgeguimaraes/review.nvim/commit/4cccd98fa414725950811bf6c892a540d78a9e26))
* update README with new features ([763d682](https://github.com/georgeguimaraes/review.nvim/commit/763d68205798b09e864662cd171a3ef41762e31c))
* update repo username ([8ec6803](https://github.com/georgeguimaraes/review.nvim/commit/8ec68033afb2c91c60b0a81506f44a750376d2d4))


### Code Refactoring

* migrate from diffview.nvim to codediff.nvim ([416c10d](https://github.com/georgeguimaraes/review.nvim/commit/416c10db6bc6f6ca5b2331cb0cd7f3a330df416a))
* rename plugin from diffnotes to review ([07f7dfd](https://github.com/georgeguimaraes/review.nvim/commit/07f7dfd7868d4b1d726f8f6b4c73b4ec0afd2d9d))
* use title-based notifications ([1a3b3a5](https://github.com/georgeguimaraes/review.nvim/commit/1a3b3a5d3006daab0a37c19e94e0ef479d5ce636))


### Tests

* add integration tests for marks rendering ([fe7d884](https://github.com/georgeguimaraes/review.nvim/commit/fe7d884a386c7d17e04a63f0a256384a61141788))


### Continuous Integration

* add GitHub Actions workflow for tests ([839ef48](https://github.com/georgeguimaraes/review.nvim/commit/839ef4807fbeb4c6c6e1f961160d81fc4de2520b))
* add release-please workflows ([b90cbe9](https://github.com/georgeguimaraes/review.nvim/commit/b90cbe9032168426fe70ddc357d81aa08105740a))


### Performance Improvements

* only update changed line on selection toggle ([c2f7285](https://github.com/georgeguimaraes/review.nvim/commit/c2f7285d8b2ed3847e9ff8c82244be2267be2654))

## [1.3.0](https://github.com/georgeguimaraes/review.nvim/compare/v1.2.0...v1.3.0) (2026-01-15)


### Features

* multi-line comments with box-style virtual text ([693b9f2](https://github.com/georgeguimaraes/review.nvim/commit/693b9f25c7ba7ab53c6bb4f62e26fcc5eea42ac7))


### Bug Fixes

* issue keymaps not cleared on close ([#5](https://github.com/georgeguimaraes/review.nvim/issues/5)) ([98a1986](https://github.com/georgeguimaraes/review.nvim/commit/98a19868c389c03e007c8cbcb2e31d01fc020a6f))

## [1.2.0](https://github.com/georgeguimaraes/review.nvim/compare/v1.1.0...v1.2.0) (2026-01-15)


### Features

* add commit picker and auto-jump to first hunk ([d828f63](https://github.com/georgeguimaraes/review.nvim/commit/d828f63c5ca2d50f8adaebfb33015cfb25fd0708))
* add sidekick.nvim integration ([1c183ee](https://github.com/georgeguimaraes/review.nvim/commit/1c183eef5a1ee55f086806e2f7131de480d6c28f))
* auto-export comments to clipboard on close ([2584566](https://github.com/georgeguimaraes/review.nvim/commit/258456653c8d4617f88e46222c03a54d96e113b1))
* auto-switch to unified view on open ([d1a6a42](https://github.com/georgeguimaraes/review.nvim/commit/d1a6a426bd6976cb7bec57ac1ced991cdec61af4))
* change keymaps - C for export, C-r for clear ([29f9f8b](https://github.com/georgeguimaraes/review.nvim/commit/29f9f8b78cd80efe4e5ac93979e859720174b69e))
* improve UX with focus management and export preview ([cfa3561](https://github.com/georgeguimaraes/review.nvim/commit/cfa35612d2add9799dab716cf1accdd092c8aac6))
* initial implementation of diffnotes.nvim ([2939401](https://github.com/georgeguimaraes/review.nvim/commit/2939401e054d148557e280b282ac3680fa7401ac))
* persist comments per branch ([4433a78](https://github.com/georgeguimaraes/review.nvim/commit/4433a78b6d77ae7dd080d2e8a7006e36be5adc14))


### Bug Fixes

* export preview buffer handling and focus restoration ([b48249a](https://github.com/georgeguimaraes/review.nvim/commit/b48249a51dff5bf14726979401b2ff1e32bcd951))
* focus picker window on open ([507b111](https://github.com/georgeguimaraes/review.nvim/commit/507b11119e4285061d918d5c36c0ddce9c2111c9))
* mark release PR as tagged after release creation ([b2a17b0](https://github.com/georgeguimaraes/review.nvim/commit/b2a17b03d888d9b2c4dcdba6c05f944eea748ff1))
* picker keymaps and remove select all option ([23c850b](https://github.com/georgeguimaraes/review.nvim/commit/23c850b362e88910ab47ee02173db684de530340))
* remove invalid diff1_plain layout config ([7ef7d72](https://github.com/georgeguimaraes/review.nvim/commit/7ef7d72591dc2ab73dd71bf449d15f5a5bbcf5a4))
* toggle layout for current entry explicitly ([001668d](https://github.com/georgeguimaraes/review.nvim/commit/001668d3da5217a91296015dad64a9af47fa26f9))


### Miscellaneous

* add Apache 2.0 license ([54c7aca](https://github.com/georgeguimaraes/review.nvim/commit/54c7aca13227c4eee82f0a59c33f8b34d54017b0))
* add release-please config and manifest files ([71ad52a](https://github.com/georgeguimaraes/review.nvim/commit/71ad52acd8b96d51fd94d463cce2b8cb4a1b033b))
* **main:** release 1.0.0 ([#1](https://github.com/georgeguimaraes/review.nvim/issues/1)) ([78c1c97](https://github.com/georgeguimaraes/review.nvim/commit/78c1c9742b3a43825d0d02753b72f08b4a38dab8))
* **main:** release 1.1.0 ([#2](https://github.com/georgeguimaraes/review.nvim/issues/2)) ([f47e2a4](https://github.com/georgeguimaraes/review.nvim/commit/f47e2a4363cfcb22a259d09460df3531e988f986))


### Documentation

* add keymap examples to README ([f5e49ec](https://github.com/georgeguimaraes/review.nvim/commit/f5e49ec1b36f072a37414472df3b587687c43868))
* credit tuicr as inspiration ([845b334](https://github.com/georgeguimaraes/review.nvim/commit/845b334af0f542348a328dedd5381b22fe85bc38))
* simplify config with opts ([4cccd98](https://github.com/georgeguimaraes/review.nvim/commit/4cccd98fa414725950811bf6c892a540d78a9e26))
* update README with new features ([763d682](https://github.com/georgeguimaraes/review.nvim/commit/763d68205798b09e864662cd171a3ef41762e31c))
* update repo username ([8ec6803](https://github.com/georgeguimaraes/review.nvim/commit/8ec68033afb2c91c60b0a81506f44a750376d2d4))


### Code Refactoring

* migrate from diffview.nvim to codediff.nvim ([416c10d](https://github.com/georgeguimaraes/review.nvim/commit/416c10db6bc6f6ca5b2331cb0cd7f3a330df416a))
* rename plugin from diffnotes to review ([07f7dfd](https://github.com/georgeguimaraes/review.nvim/commit/07f7dfd7868d4b1d726f8f6b4c73b4ec0afd2d9d))
* use title-based notifications ([1a3b3a5](https://github.com/georgeguimaraes/review.nvim/commit/1a3b3a5d3006daab0a37c19e94e0ef479d5ce636))


### Tests

* add integration tests for marks rendering ([fe7d884](https://github.com/georgeguimaraes/review.nvim/commit/fe7d884a386c7d17e04a63f0a256384a61141788))


### Continuous Integration

* add GitHub Actions workflow for tests ([839ef48](https://github.com/georgeguimaraes/review.nvim/commit/839ef4807fbeb4c6c6e1f961160d81fc4de2520b))
* add release-please workflows ([b90cbe9](https://github.com/georgeguimaraes/review.nvim/commit/b90cbe9032168426fe70ddc357d81aa08105740a))


### Performance Improvements

* only update changed line on selection toggle ([c2f7285](https://github.com/georgeguimaraes/review.nvim/commit/c2f7285d8b2ed3847e9ff8c82244be2267be2654))

## [1.1.0](https://github.com/georgeguimaraes/review.nvim/compare/v1.0.0...v1.1.0) (2026-01-15)


### Features

* add commit picker and auto-jump to first hunk ([d828f63](https://github.com/georgeguimaraes/review.nvim/commit/d828f63c5ca2d50f8adaebfb33015cfb25fd0708))
* add sidekick.nvim integration ([1c183ee](https://github.com/georgeguimaraes/review.nvim/commit/1c183eef5a1ee55f086806e2f7131de480d6c28f))
* change keymaps - C for export, C-r for clear ([29f9f8b](https://github.com/georgeguimaraes/review.nvim/commit/29f9f8b78cd80efe4e5ac93979e859720174b69e))


### Bug Fixes

* focus picker window on open ([507b111](https://github.com/georgeguimaraes/review.nvim/commit/507b11119e4285061d918d5c36c0ddce9c2111c9))
* mark release PR as tagged after release creation ([b2a17b0](https://github.com/georgeguimaraes/review.nvim/commit/b2a17b03d888d9b2c4dcdba6c05f944eea748ff1))
* picker keymaps and remove select all option ([23c850b](https://github.com/georgeguimaraes/review.nvim/commit/23c850b362e88910ab47ee02173db684de530340))


### Miscellaneous

* add Apache 2.0 license ([54c7aca](https://github.com/georgeguimaraes/review.nvim/commit/54c7aca13227c4eee82f0a59c33f8b34d54017b0))
* add release-please config and manifest files ([71ad52a](https://github.com/georgeguimaraes/review.nvim/commit/71ad52acd8b96d51fd94d463cce2b8cb4a1b033b))


### Documentation

* add keymap examples to README ([f5e49ec](https://github.com/georgeguimaraes/review.nvim/commit/f5e49ec1b36f072a37414472df3b587687c43868))
* simplify config with opts ([4cccd98](https://github.com/georgeguimaraes/review.nvim/commit/4cccd98fa414725950811bf6c892a540d78a9e26))


### Performance Improvements

* only update changed line on selection toggle ([c2f7285](https://github.com/georgeguimaraes/review.nvim/commit/c2f7285d8b2ed3847e9ff8c82244be2267be2654))

## 1.0.0 (2026-01-14)


### Features

* auto-export comments to clipboard on close ([2584566](https://github.com/georgeguimaraes/review.nvim/commit/258456653c8d4617f88e46222c03a54d96e113b1))
* auto-switch to unified view on open ([d1a6a42](https://github.com/georgeguimaraes/review.nvim/commit/d1a6a426bd6976cb7bec57ac1ced991cdec61af4))
* improve UX with focus management and export preview ([cfa3561](https://github.com/georgeguimaraes/review.nvim/commit/cfa35612d2add9799dab716cf1accdd092c8aac6))
* initial implementation of diffnotes.nvim ([2939401](https://github.com/georgeguimaraes/review.nvim/commit/2939401e054d148557e280b282ac3680fa7401ac))
* persist comments per branch ([4433a78](https://github.com/georgeguimaraes/review.nvim/commit/4433a78b6d77ae7dd080d2e8a7006e36be5adc14))


### Bug Fixes

* export preview buffer handling and focus restoration ([b48249a](https://github.com/georgeguimaraes/review.nvim/commit/b48249a51dff5bf14726979401b2ff1e32bcd951))
* remove invalid diff1_plain layout config ([7ef7d72](https://github.com/georgeguimaraes/review.nvim/commit/7ef7d72591dc2ab73dd71bf449d15f5a5bbcf5a4))
* toggle layout for current entry explicitly ([001668d](https://github.com/georgeguimaraes/review.nvim/commit/001668d3da5217a91296015dad64a9af47fa26f9))
