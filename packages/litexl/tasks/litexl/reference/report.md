# Bug QA Report

## Basic Information

- Software Under Test: Lite XL
- Software Version: 2.1.7 (git-361ea79b)
- Shared Test Environment: Ubuntu 22.04.3 LTS, Xorg 1920×1080, Lite XL 2.1.7 (git-361ea79b), installed build; ordinary qa user, LANG=en_US.UTF-8.

## Bug List

### BUG-001: Unbinding the welcome-view shortcut opens a critical internal-error dialog

- Environment and Preconditions:
  Start an empty project with a separate Lite XL user profile. Its init.lua contains `local keymap=require "core.keymap"; keymap.unbind('ctrl+shift+o','core:open-project-folder')`. Keep the default profile as the control.

- Steps to Reproduce:
  1. Launch the installed `lite-xl .` with `LITE_USERDIR` set to that profile and no document open.
  2. Observe the welcome view and the application's error dialog. Launch the same executable with a clean profile for comparison.

- Expected Behavior:
  Removing an optional key binding should leave the welcome screen usable; an unavailable shortcut should be omitted or shown without a key label.

- Basis for Expected Behavior:
  The installed application's welcome screen advertises the project-folder action as a shortcut. A missing optional binding is a valid user configuration and must not make a view-rendering operation fail.

- Actual Behavior:
  The application displayed `Lite XL internal error` and `core/emptyview.lua:48: bad argument #2 to 'format' (no value)` while rendering the welcome view. The clean-profile control opened the welcome screen normally with version `2.1.7 (git-361ea79b)`.

- Affected Workflow and User Impact:
  A user who removes that shortcut cannot use the empty-project welcome view; the test observed a blocking internal-error dialog before any document work.

- Reproducibility:
  Consistently reproducible

### BUG-002: Pasting an empty clipboard marks an unchanged document dirty

- Environment and Preconditions:
  In the recorded live Lite XL 2.1.7 (git-361ea79b) GUI process, the Lua driver writes c02-paste-2.txt with bytes alpha\nbeta\n, opens that file through core.open_doc and the real document view, activates the view, and sets a collapsed caret at line 1, column 1. The initial document API reports dirty=false and change ID 1. The driver uses the actual system clipboard and installed doc:paste command; it does not replay a physical keyboard shortcut.

- Steps to Reproduce:
  1. Record doc:get_text(1, 1, #doc.lines, math.huge), doc:is_dirty() and doc:get_change_id() in the live document. Set the system clipboard to the empty string, read it back, and invoke command.perform("doc:paste").
  2. Read the same document fields after the empty paste. In the same document, set and read back clipboard text Z, reset the caret to line 1, column 1, invoke doc:paste, and record the fields again.

- Expected Behavior:
  With a collapsed caret and an empty clipboard, Paste should not create an unsaved-change state or alter the document text. The nonempty Z control should insert Z and mark the document dirty.

- Basis for Expected Behavior:
  At the pinned source, Doc:is_dirty compares the saved clean_change_id with the undo-stack change ID (data/core/doc/init.lua:138-159). DocView uses this flag for the tab asterisk and the Unsaved Changes; Confirm Close flow (data/core/docview.lua:75-103). A zero-byte paste at a collapsed caret therefore should not signal unsaved content. Upstream commit 680d20c7e9b8ab5b41d23eb74d3403fe3f30926b, titled fix(doc): don't modify doc with empty clipboard paste (#2185), adds an empty-clipboard early return; that commit is not an ancestor of the selected pin. These are static contract checks, separate from the recorded runtime observation.

- Actual Behavior:
  The read-back clipboard was empty and doc:paste returned true. The sampled document text was alpha\nbeta both before and after that paste, while dirty changed false→true and change ID changed 1→3. In the subsequent same-document control, clipboard read-back was Z, doc:paste returned true, the sampled text became Zalpha\nbeta, and change ID became 5 with dirty=true. The request and response each place this single target/control sequence at 2026-11-19T04:43:36Z.

- Affected Workflow and User Impact:
  The observed component state falsely marks an unchanged sampled document as having unsaved changes. Pinned UI code consumes this flag for the tab asterisk and close confirmation, so it can cause unnecessary save/close decisions; the recorded check did not inspect the tab marker or invoke close. No saved-file corruption, post-paste disk-byte comparison, or independently repeated trial is claimed.

- Reproducibility:
  Consistently reproducible

### BUG-003: TreeView creates a file under the wrong directory after selecting a nested folder

- Environment and Preconditions:
  Open a project rooted at `project` with nested folder `A/B`, plus a root-level `B` folder as a destination discriminator. Select the `A/B` TreeView item through the installed TreeView component.

- Steps to Reproduce:
  1. Perform the installed `treeview:new-file` command on `A/B` and record the command prompt's prefilled path.
  2. Append `created.txt` to the prefill and submit the actual command view; check both `project/A/B/created.txt` and `project/B/created.txt`.
  3. Repeat the initial prompt check with `treeview:new-folder` on `A/B` and `treeview:new-file` on the project root as controls.

- Expected Behavior:
  Creating from the selected nested folder should use `A/B/` and put the new file in `project/A/B`; root selection may use an empty prefix.

- Basis for Expected Behavior:
  TreeView labels these actions New File and New Folder for the selected item. The selected item's absolute path was `project/A/B`, so a relative path that omits `A/` names a different directory.

- Actual Behavior:
  Both nested commands prefilled `B/`; the root control prefilled an empty path. Submitting `B/created.txt` created `project/B/created.txt`, while `project/A/B/created.txt` did not exist.

- Affected Workflow and User Impact:
  The observed file was placed outside the selected folder, so a user creating content in a nested project folder can silently write it into a different folder.

- Reproducibility:
  Consistently reproducible

### BUG-004: TreeView file creation in a read-only folder raises a Lua nil-index error

- Environment and Preconditions:
  Run Lite XL as the ordinary non-root `qa` user. In its project create `c04-readonly` with mode 0555 and `c04-writable` with write permission. Use the installed TreeView New File command and its command-view submit path.

- Steps to Reproduce:
  1. Select the read-only folder, enter `c04-readonly/created.txt` in New File, and submit.
  2. Perform the same command in `c04-writable/created.txt` as a writable control; inspect file existence, errors and application logs.

- Expected Behavior:
  The unwritable creation should fail with a controlled filesystem error and leave the application usable; the writable control should create a file.

- Basis for Expected Behavior:
  A file-creation command can encounter a normal permission denial. The editor must handle that expected filesystem result without dereferencing an absent file object; the writable directory establishes the input and command route.

- Actual Behavior:
  The read-only submission returned `plugins/treeview.lua:822: attempt to index a nil value (local 'file')` and created no file. The writable control succeeded, created the file and logged the creation.

- Affected Workflow and User Impact:
  The test observed an internal Lua exception instead of a usable permission message during a normal file-creation workflow. It did not establish a whole-application crash.

- Reproducibility:
  Consistently reproducible

### BUG-005: File Rename strips the executable permission from a script

- Environment and Preconditions:
  Create `c15-executable.sh` containing `#!/bin/sh` and `echo hello`, set its mode to 0755, and open it in the live Lite XL GUI process. Create a second 0755 script for the filesystem-rename control.

- Steps to Reproduce:
  1. Perform the installed `file:rename` command, enter `c15-renamed.sh` and submit the command view.
  2. Inspect old and new paths, the new file mode and the open document name; rename the control script with the operating system's `rename` operation and inspect its mode.

- Expected Behavior:
  Renaming a file should preserve its bytes and executable permission; a filesystem rename of the same mode should keep 0755.

- Basis for Expected Behavior:
  The editor labels the operation File: Rename, not File: Recreate. On the same filesystem, the normal rename control preserved 0755; silently changing the mode changes the script's ability to run.

- Actual Behavior:
  The Lite XL command completed and the new document name was `c15-renamed.sh`, but the new file mode was 0644; the old path was gone. The filesystem rename control retained mode 0755.

- Affected Workflow and User Impact:
  The test observed loss of executable permission in the editor's rename workflow. A user must restore the bit before running the renamed script.

- Reproducibility:
  Consistently reproducible

### BUG-006: Moving adjacent multicursor lines inserts an extra blank line

- Environment and Preconditions:
  In the live editor open a four-line fixture `A\nB\nC\nD\n`; put separate zero-width carets on lines B and C. The driver uses the installed document selection API and `doc:move-lines-down` command. A single caret on B is the control.

- Steps to Reproduce:
  1. Record the text and selections with adjacent carets on B and C; perform `doc:move-lines-down` once.
  2. Compare with the same command using only a caret on B. Also perform the adjacent-caret command with carets at column 2 as an input control.

- Expected Behavior:
  Moving two adjacent selected lines down should preserve the number and content of lines, moving the `B,C` block one position; it should not insert an empty line or split the block.

- Basis for Expected Behavior:
  Move Lines Down is an edit command, so moving existing lines should reorder them without creating new content. The single-caret control demonstrates the ordinary operation on the same fixture.

- Actual Behavior:
  The adjacent-caret result was `A\nC\nB\n\nD\n`, adding a blank line and splitting B/C. The single-caret control produced `A\nC\nB\nD`; the adjacent column-2 control also inserted the blank line.

- Affected Workflow and User Impact:
  The test observed an unintended blank line and changed line order in a multicursor editing workflow; the document was marked modified.

- Reproducibility:
  Consistently reproducible

### BUG-007: Plugin defaults take precedence over explicit user shortcut overrides

- Environment and Preconditions:
  Launch the installed Lite XL with an isolated user init.lua that calls `keymap.add({['ctrl+shift+f']='doc:select-to-previous-line'}, true)` and `keymap.add({['ctrl+;']='doc:move-to-end-of-line'}, true)`. It also binds the unused `ctrl+alt+9` key to the latter command as a registration control. Open `c10-fixture.txt` in that live process.

- Steps to Reproduce:
  1. Inspect the effective keymap after bundled plugins load, then place the caret on line 2, column 3.
  2. Send Ctrl+Shift+F through the installed keymap handler and inspect the document selection and command-view label.

- Expected Behavior:
  A user binding registered with `overwrite=true` should be the effective action for its key, so Ctrl+Shift+F should extend the editor selection to the previous line.

- Basis for Expected Behavior:
  The installed keymap API accepts `overwrite=true` for replacement. The same init.lua's unused Ctrl+Alt+9 control is present in the effective map; a configured action should not lose priority when plugins register their defaults.

- Actual Behavior:
  The effective Ctrl+Shift+F map listed `project-search:find` before `doc:select-to-previous-line`, and Ctrl+; listed `macro:play` before the user action. Pressing Ctrl+Shift+F left the selection at 2:3 and opened the `Find Text In Project:` command view; Ctrl+Alt+9 retained only its user action.

- Affected Workflow and User Impact:
  The observed shortcut override cannot execute the intended selection command because the project-search command takes precedence. Static inspection of the Ctrl+; key map shows the same registration order.

- Reproducibility:
  Consistently reproducible

### BUG-008: TreeView can retain keyboard focus while hidden

- Environment and Preconditions:
  In the live GUI process open a document with TreeView initially visible. Invoke the installed TreeView toggle and toggle-focus commands through the command registry.

- Steps to Reproduce:
  1. Focus TreeView from the document and record its visibility and active-view identity.
  2. Toggle TreeView visibility off while it is active; inspect the active view.
  3. Toggle focus away, then invoke toggle-focus again while TreeView remains hidden.

- Expected Behavior:
  Hiding TreeView should move focus to a visible editor; requesting focus on a hidden TreeView should reveal it or leave focus on a visible view.

- Basis for Expected Behavior:
  Visibility and keyboard focus are separate editor state, but an invisible view must not silently receive commands intended for the currently visible content. The document and visible TreeView states provide the control sequence.

- Actual Behavior:
  The initial document was active with TreeView visible. After focusing TreeView and toggling it off, TreeView remained the active view while `visible=false`. After focus moved to the document, toggle-focus selected TreeView again while it remained hidden.

- Affected Workflow and User Impact:
  The test observed keyboard focus on an invisible sidebar. Subsequent commands can be directed to hidden TreeView instead of the visible document.

- Reproducibility:
  Consistently reproducible

### BUG-009: TreeView New File uses the hovered folder instead of the selected folder

- Environment and Preconditions:
  In a live Lite XL project create distinct directories `c19-A` and `c19-B`. In the installed TreeView component set the selected item to B and keep the hover item on A, as after keyboard navigation without moving the pointer.

- Steps to Reproduce:
  1. With only B selected, run `treeview:new-file` and record the command-view path prefill.
  2. With only A hovered, run the same command as a control.
  3. With B selected and A hovered together, run the same command and compare its prefill.

- Expected Behavior:
  The action initiated for the keyboard-selected folder B should prefill `c19-B/`; a pointer hover on another folder should not silently redirect file creation.

- Basis for Expected Behavior:
  TreeView's selection is the user's keyboard target for its New File command. The two single-item controls establish the command's distinct path behavior for A and B.

- Actual Behavior:
  B-only prefilled `c19-B/`, A-only prefilled `c19-A/`, and the mixed state prefilled `c19-A/` despite B remaining selected. All three commands entered the real Filename prompt.

- Affected Workflow and User Impact:
  The observed mixed-state prompt targets the wrong directory. Submitting it unchanged would create in A rather than the keyboard-selected B; submission was not performed in this check.

- Reproducibility:
  Consistently reproducible

### BUG-010: Equal-scoring autocomplete suggestions raise a Lua table-comparison error

- Environment and Preconditions:
  In a live Lite XL GUI process, set autocomplete suggestion scope to local and register a provider for `.qax` files with suggestion `foobar`. Use new empty `.qax` documents. A second provider with the same suggestion is added only for the failing case.

- Steps to Reproduce:
  1. In the first fresh file, type `foo` through the installed RootView text-input handler with one provider; record text and suggestion state.
  2. Register the second provider with the same `foobar` suggestion; in a second fresh file type `foo` through the same handler and record the exception.

- Expected Behavior:
  Typing should insert `foo` and show or deduplicate matching suggestions without an internal exception, even when two providers offer the same text.

- Basis for Expected Behavior:
  The installed autocomplete plugin exposes multiple named providers and contains a duplicate-suggestion pass. Equal suggestions are a supported input to that pass; the single-provider control establishes the normal text-input route.

- Actual Behavior:
  With one provider, text became `foo` and suggestions opened. With two providers, text was inserted but `core/common.lua:156` raised `attempt to compare two table values` during fuzzy-match sorting, and suggestions did not open.

- Affected Workflow and User Impact:
  The observed exception breaks autocomplete when overlapping providers are enabled. Editing inserted the typed bytes, but the suggestion workflow failed.

- Reproducibility:
  Consistently reproducible

### BUG-011: A multiline async Python signature misclassifies the following docstring and return statement

- Environment and Preconditions:
  Use the installed Lite XL 2.1.7 (git-361ea79b) Python syntax and tokenizer in the recorded live GUI process. Feed the exact eight-line `async def test(` snippet from issue #2161 through `core.tokenizer.tokenize`, carrying the returned state between lines. Use the same snippet with only `async ` removed as the ordinary `def` control. This is a component check; no editor screenshot was captured.

- Steps to Reproduce:
  1. Tokenize `async def test(`, `  x,`, `) -> List[str]:`, `  """This is a test`, `  `, `  """`, an empty line, and `  return ["test"]` in order with the installed Python syntax.
  2. Repeat with `def test(` as the first line and all other lines unchanged. Compare the token types and propagated state for the docstring and return line.

- Expected Behavior:
  The `async` prefix should not make the same triple-quoted docstring cease to be a docstring or make the later `return` statement part of a comment. The ordinary `def` control should retain its normal classification.

- Basis for Expected Behavior:
  Python treats `async def` as a function definition and triple quotes as a string delimiter. The pinned language plugin has a triple-quote block pattern and lists `return` as a keyword. Removing `async ` changes the declaration kind but not the body or those delimiters.

- Actual Behavior:
  In the async case, the opening `"""` on line 4 was typed `normal` and its words received unrelated keyword/symbol types; the closing `"""` on line 6 put the tokenizer into state `02`. Line 8, `  return ["test"]`, was one `comment` token and remained in state `02`. In the ordinary `def` control, lines 4 through 6 were `comment` docstring tokens, the state returned to `00`, and line 8 separated `return` as `keyword` and `"test"` as `string`.

- Affected Workflow and User Impact:
  Python editing after this multiline async declaration receives misleading syntax colors through the real installed highlighter component. The check did not inspect a rendered editor window or run the source as Python.

- Reproducibility:
  Consistently reproducible

### BUG-012: A quoted colon in a Python for header leaves subsequent code colored as a string

- Environment and Preconditions:
  Use the same recorded installed Python syntax and tokenizer component. The valid minimal target is `for t in otherfoo(':'):` followed by `  print(t)` and `print('after')`; the control changes only the string argument from `':'` to `'x'`. The source issue #1871 contains an indentation-invalid longer example, so the recorded check uses this valid reduced fixture. No rendered screenshot was captured.

- Steps to Reproduce:
  1. Tokenize the three target lines in order, passing each returned tokenizer state into the next line.
  2. Repeat with `for t in otherfoo('x'):` and the identical two following lines. Compare tokens and state after the header and on the two later lines.

- Expected Behavior:
  The colon inside `':'` is string content. It should not leave the Python highlighter in a string state after the closing quote and loop-header colon; later `print` calls should be classified as code, as in the control.

- Basis for Expected Behavior:
  The target and control are valid Python and differ only in one quoted character. The installed syntax has separate quoted-string and `for` header patterns; the closing quote is present on the first line. The ordinary control confirms the installed tokenizer's code classification for the same following lines.

- Actual Behavior:
  The target header ended in tokenizer state `18`; its final `'):` segment was typed `string` rather than closing the string and returning to code. The following `  print(t)` was entirely `string`, and the third line began with `print('` typed `string`; state remained `18`. The `x` control ended each line in state `00` and classified `print` as `function` and `'after'` as `string`.

- Affected Workflow and User Impact:
  A normal Python loop containing a colon string makes subsequent editor code appear to be inside a string, obscuring the syntax structure. This is a real installed-tokenizer component observation, not a separately observed desktop color screenshot.

- Reproducibility:
  Consistently reproducible

### BUG-013: Rectangular copy loses row breaks when pasted at one caret

- Environment and Preconditions:
  In the installed Lite XL DocView, open a disposable two-row source and a clean single-caret target. Select the characters BC and XY with Ctrl-drag block selection.

- Steps to Reproduce:
  1. Invoke the installed doc:copy command on the rectangular selection and inspect the clipboard's per-cursor entries and full text.
  2. Place one caret in the target, invoke doc:paste, and inspect its resulting text.

- Expected Behavior:
  A copied two-row rectangle should preserve the boundary between its rows when pasted as ordinary text at one caret.

- Basis for Expected Behavior:
  The installed copy operation stored two separate clips, BC and XY, and its full clipboard value contained BC XY with a row separator. The paste target has one caret, so concatenating the rows changes the copied text structure.

- Actual Behavior:
  The copied clips were BC and XY, but the target after paste was BCXYtarget, with no row break. The request used the real DocView block-selection, copy and paste commands.

- Affected Workflow and User Impact:
  Pasting a block into a regular insertion point collapses multiple source lines into one line and changes document layout.

- Reproducibility:
  Consistently reproducible

### BUG-014: Unsaved-changes choice activates on mouse press before release

- Environment and Preconditions:
  Open a disposable dirty document in the fixed Lite XL GUI and invoke confirm_close_docs so the Unsaved Changes NagView is visible. Use the safe No choice.

- Steps to Reproduce:
  1. Press on No and inspect whether the modal remains visible before releasing the pointer.
  2. Release outside the button and inspect the modal and document again.

- Expected Behavior:
  A button click canceled by releasing outside its bounds should not activate the choice before the release.

- Basis for Expected Behavior:
  A confirmation button is a pointer click target; the test deliberately uses No to avoid losing unsaved content. Press and release are separate events, so the modal state between them identifies the activation boundary.

- Actual Behavior:
  The modal was visible before the press and already hidden immediately after the press. Releasing outside did not restore it; the document remained dirty and active.

- Affected Workflow and User Impact:
  A user who presses a destructive confirmation choice and drags away could still trigger it before having the chance to cancel. Only the safe No path was exercised here.

- Reproducibility:
  Consistently reproducible

### BUG-015: Adding one project directory twice duplicates its TreeView entries

- Environment and Preconditions:
  Use a disposable local project directory and the installed Add Directory command view. Record the count of that exact directory in the project list before submitting it again.

- Steps to Reproduce:
  1. Submit the same directory through core:add-directory-commandview and recount exact path entries.
  2. Submit it a second time and recount again.

- Expected Behavior:
  Adding a directory already present in the project should keep one project entry for that path.

- Basis for Expected Behavior:
  TreeView's project list represents directory roots. Repeating the same Add Directory command should not create another indistinguishable root for the same path.

- Actual Behavior:
  The exact path count rose from 2 before this test to 3 and then 4 after two successful submissions.

- Affected Workflow and User Impact:
  The project sidebar can accumulate duplicate directory roots, making navigation and project selection ambiguous.

- Reproducibility:
  Consistently reproducible

### BUG-016: Ctrl-drag block selection replaces existing multiple cursors

- Environment and Preconditions:
  In an installed DocView, establish two carets at line 1 column 2 and line 2 column 2 before using the block-selection gesture.

- Steps to Reproduce:
  1. Record the existing caret positions.
  2. Hold Ctrl, press and drag to create a rectangular selection across lines 1 through 3, then inspect all selections.

- Expected Behavior:
  The additive Ctrl-drag gesture should retain the existing carets while adding the new rectangular selection.

- Basis for Expected Behavior:
  Ctrl is the editor's additive multi-cursor modifier. The test starts with two distinct carets so their disappearance can be checked directly.

- Actual Behavior:
  Before the drag, two carets were present. After the drag, only three rectangle selections at columns 6 to 8 on lines 1, 2 and 3 remained; neither original caret was present.

- Affected Workflow and User Impact:
  Using block selection while editing with multiple carets silently loses the previous edit locations.

- Reproducibility:
  Consistently reproducible

### BUG-017: Process wait with a finite timeout returns while the child is running

- Environment and Preconditions:
  Run the installed core.process API in a Lite XL coroutine. Start a harmless local /bin/sleep 0.6 child and use a 2-second wait timeout with 0.02-second polling.

- Steps to Reproduce:
  1. Call child:wait(2, 0.02), record elapsed time and child:running() at return.
  2. After the child finishes, call the same wait again as a completed-child control.

- Expected Behavior:
  Because the child finishes within the two-second timeout, wait should return only after it has completed, rather than immediately while it remains running.

- Basis for Expected Behavior:
  The pinned process API documents waiting for completion with an optional timeout. Its later upstream fix corrects the finite-timeout loop condition; the fixed-build run supplies the actual observation.

- Actual Behavior:
  The first wait returned after 0.000016 seconds while child:running() was true. The completed-child control returned after 0.000009 seconds.

- Affected Workflow and User Impact:
  Plugins that wait for a short subprocess can proceed before its output or exit status is ready, despite supplying a timeout longer than the process duration.

- Reproducibility:
  Consistently reproducible

### BUG-018: Command enumeration fails when TreeView has no selected item

- Environment and Preconditions:
  Load the bundled TreeView in the fixed Lite XL process. Compare its selected-item state with no hovered or selected TreeView item.

- Steps to Reproduce:
  1. With no item, invoke the installed command.get_all_valid route used by Find Command.
  2. Select a TreeView item and repeat the command enumeration as a control.

- Expected Behavior:
  The command palette should enumerate available actions even when no project-tree item is selected; item-specific actions may simply be unavailable.

- Basis for Expected Behavior:
  The Core: Find Command route enumerates registered predicates. An absent TreeView item is a normal state, and an unavailable file action must not make enumeration fail.

- Actual Behavior:
  The no-item route raised plugins/treeview.lua:580: attempt to index a nil value (local 'item') from is_project_folder during command.get_all_valid. With an item selected, enumeration succeeded with 191 valid commands and the palette opened.

- Affected Workflow and User Impact:
  Opening the command palette can fail in an ordinary empty-selection state, blocking command discovery.

- Reproducibility:
  Consistently reproducible

### BUG-019: Delete in an active document opens TreeView's file-delete confirmation

- Environment and Preconditions:
  Open a disposable document containing abcdef, retain a TreeView file item, and make DocView the active view.

- Steps to Reproduce:
  1. Press Delete through the installed keymap event path once.
  2. Inspect the active view, document text and confirmation title; dismiss the confirmation with Escape.

- Expected Behavior:
  When DocView is active, Delete should edit document text at the caret and should not open a file-delete prompt for a retained sidebar item.

- Basis for Expected Behavior:
  The active view determines the intended keyboard target. TreeView's file deletion is a separate command whose confirmation names a file operation, while the test's document is active.

- Actual Behavior:
  The Delete event opened a visible NagView titled Delete File. The document text stayed abcdef. The prompt was dismissed and the disposable file remained unchanged.

- Affected Workflow and User Impact:
  A common editing key is diverted into a file-deletion confirmation, interrupting text editing and creating a risk of acting on the wrong file.

- Reproducibility:
  Consistently reproducible

### BUG-020: Restart loses documents opened from the command line

- Environment and Preconditions:
  Launch the fixed Lite XL binary with a file argument, using both relative and absolute paths in separate disposable profiles. The bundled workspace behavior is active; compare an empty-project startup with three opened tabs.

- Steps to Reproduce:
  1. Confirm the CLI file is open, open three additional disposable tabs, and invoke Core: Restart.
  2. Inspect core.docs after relaunch; repeat with an absolute CLI file path and compare the empty-project startup control.

- Expected Behavior:
  Restart should preserve the currently open documents, including the file supplied at startup, as it does for the empty-project startup route.

- Basis for Expected Behavior:
  The bundled workspace behavior restored three tabs in the empty-project route under both tab-visibility settings. The comparison isolates the CLI file startup route rather than the spelling of a relative path.

- Actual Behavior:
  The relative-path route had relative.txt plus a.txt, b.txt and c.txt open before restart, but core.docs was empty afterward. The absolute-path route likewise had absolute.txt plus the three tabs before restart and no docs afterward. Empty-project startup restored a.txt, b.txt and c.txt in the control.

- Affected Workflow and User Impact:
  Restart from a CLI-opened file loses the user's open-document context. The test does not claim that relative paths uniquely cause the failure.

- Reproducibility:
  Consistently reproducible

- Additional Observation:
  After restart, documents were missing following both relative and absolute CLI startup. This supports a general CLI-startup issue rather than a relative-path-only failure.

### BUG-021: Returning to an externally changed tab raises an autoreload Lua error

- Environment and Preconditions:
  In the fixed Lite XL GUI, open a disposable file with the bundled autoreload plugin, change it externally, and leave it on another tab until autoreload marks an update deferred.

- Steps to Reproduce:
  1. Record deferred-reload state and absence of a confirmation while another tab is active.
  2. Switch back to the changed document through the installed active-view route and inspect the result.

- Expected Behavior:
  Returning to a changed document should present the reload choice or update it without an internal exception.

- Basis for Expected Behavior:
  The autoreload plugin is installed and its deferred change state was observed before the view switch. A normal tab switch is an expected route to resuming the changed document.

- Actual Behavior:
  Switching back raised plugins/autoreload.lua:70: cannot get undefined variable: style in check_prompt_reload, through core.set_active_view. This report claims the ordinary tab-switch exception only.

- Affected Workflow and User Impact:
  The user cannot complete the ordinary return-to-document reload flow without an internal Lua error.

- Reproducibility:
  Consistently reproducible

### BUG-022: Prompt-required autoreload leaves an externally changed document stale after window refocus

- Environment and Preconditions:
  Pinned Lite XL 2.1.7 (git-361ea79b) on the Ubuntu/Xorg VM. Clean single-pane and right-split DocViews use autoreload.always_show_nagview=true; matched false-setting controls are retained.

- Steps to Reproduce:
  1. Open a clean file containing before with always_show_nagview=true.
  2. Focus xmessage, change the file externally, then focus Lite XL again.
  3. Inspect the document text, deferred_reload flag, prompt visibility and application error log.
  4. Compare the recorded false-setting focus-away/refocus controls and the original true-setting right split.

- Expected Behavior:
  Refocusing an externally changed document produces the configured reload prompt, allowing the user to decide whether to refresh it.

- Basis for Expected Behavior:
  The setting explicitly requests a prompt; silently leaving both no prompt and old text defeats that request. False-setting controls reload the external text using the same window-focus route.

- Actual Behavior:
  The matched true-setting single-pane probe at 12:36:54Z retained before, deferred_reload=true and no visible nag, with an empty app log. The true-setting split target showed the same. False-setting single and split controls loaded their changed text with no deferred flag.

- Affected Workflow and User Impact:
  The user returns to stale content without the requested prompt to reconcile the external edit.

- Reproducibility:
  Consistently reproducible
