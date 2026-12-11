# Bug QA Report

## Basic Information

- Software Under Test: Geany
- Software Version: Geany 2.1, pinned commit 4c1191ac442e1bcceb60d7c2497e0baf5d5f4fa9
- Shared Test Environment: Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic x86_64, GNOME/Xorg 1920x1080, en_US.UTF-8, GTK 3.24.33 and GLib 2.72.4. Guest system zone sampled as Asia/Hong_Kong (+08:00); GNOME session timezone unknown (sampled process TZ unset). Task commands used TZ=UTC.

## Bug List

### BUG-001: SystemVerilog instance creates a false module definition in Symbols

**Environment and Preconditions:**

Geany 2.1 pinned build; instance-only.sv contains only a_module inst (clk, d, q); and is opened as SystemVerilog; Symbols pane visible.

**Steps to Reproduce:**

1. Open instance-only.sv, containing only `a_module inst (clk, d, q);`, as SystemVerilog.
2. Expand Modules and Instances in the Symbols pane.

**Expected Behavior:**

The instance line should not produce a module-definition tag for a_module, since the file declares no module.

**Basis for Expected Behavior:**

The file contains an instantiation but no `module` declaration. In the same GUI, module-control.sv with an actual `module a_module` declaration produces the normal module entry and ports.

**Actual Behavior:**

The Symbols pane displayed Modules > a_module [1] as well as Instances > inst [1] for the single instance line. Control: Opened module-control.sv with an actual module a_module declaration; Geany displayed Modules > a_module [1] with its ports beneath it.

**Affected Workflow and User Impact:**

The Symbols pane presents an instance reference as a module definition, so navigation suggests a definition exists in a file that has none.

**Reproducibility:**
  Consistently reproducible

### BUG-002: Paste inserts text at only one of two column carets

**Environment and Preconditions:**

Pinned Geany GUI editing column-fresh.txt, with equal completionm prefixes on lines 3 and 4 and two column-mode carets placed after the m.

**Steps to Reproduce:**

1. Open column-fresh.txt with `completionm` on lines 3 and 4 and `token` in the same document.
2. Place the caret after the final `m`, then use Alt+Shift+Down to create the two-row column caret.
3. Copy `token` from the document and paste at the column carets.

**Expected Behavior:**

Pasting token should insert it at both active column carets, as ordinary typed characters do.

**Basis for Expected Behavior:**

Typing `Z` at the same two caret positions inserted `Z` on both rows; Undo restored both prefixes before the paste. Pasting at active column carets should apply to both rows.

**Actual Behavior:**

After paste, line 4 read completionmtoken while line 3 remained completionm. Only the primary caret received token. Control: At the same two-caret positions, typing Z inserted it on both lines 3 and 4; Undo restored the prefixes before paste.

**Affected Workflow and User Impact:**

Column editing by paste leaves one row unchanged, requiring the user to fill it separately.

**Reproducibility:**
  Consistently reproducible

### BUG-003: Toggle Line Comment twice adds more markers around a PHP opening tag

**Environment and Preconditions:**

Geany 2.1 at pinned commit on Ubuntu 22.04.3/Xorg; test.php detected as PHP, containing `<html>`, `<?php`, `echo "marker";`, `?>`, `</html>` on five lines.

**Steps to Reproduce:**

1. Open test.php as PHP with five lines: `<html>`, `<?php`, `echo "marker";`, `?>`, `</html>`.
2. Place the caret after `<?php` on line 2 and press Ctrl+E twice without moving it.

**Expected Behavior:**

The second toggle restores the original `<?php` line; Toggle Line Comment should reverse its first application.

**Basis for Expected Behavior:**

Toggle Line Comment should reverse its first application. In the same document, two Ctrl+E presses on the PHP `echo` line restored the original text and five-line count.

**Actual Behavior:**

First toggle inserted an HTML-style `<!--` and `-->` around the opening tag. The second toggle inserted another HTML comment pair; the editor line count increased from 6 to 10 (five to nine nonempty lines, with a trailing blank line), and `<?php` was not restored. Control: After Undo twice restored the original document, placed the caret on the PHP echo line and pressed Ctrl+E twice. The line returned to exactly echo "marker"; and the original five nonempty lines remained intact.

**Affected Workflow and User Impact:**

A user toggling a comment on a PHP opening tag cannot return the mixed HTML/PHP document to its original text with the same command; extra comment markers remain.

**Reproducibility:**
  Consistently reproducible

### BUG-004: Shell command after a substitution is colored as a comment

**Environment and Preconditions:**

Geany 2.1 pinned build, shell file issue1754.sh with a # apostrophe comment inside $(...), opened as Sh filetype.

**Steps to Reproduce:**

1. Open the six-line issue1754.sh fixture as Sh in Geany.
2. Inspect the final `echo` line after the `#` apostrophe comment inside `$(...)`.
3. Open issue1754-control.sh, which moves that comment outside `$(...)`, and inspect its final `echo` line.

**Expected Behavior:**

The # comment ends at its newline; the final echo command is syntax-highlighted as a command with a separate string.

**Basis for Expected Behavior:**

A shell `#` comment ends at its newline. The relocated-comment control colors the following `echo` command and quoted string separately, demonstrating the normal highlighting in this editor.

**Actual Behavior:**

The final echo line was wholly green, including the echo keyword and quoted argument, matching the comment coloring. In the control file the echo keyword was black and the quoted argument orange. Control: Opened issue1754-control.sh with the same # apostrophe comment outside $(...); the final echo keyword and string received distinct normal shell highlighting.

**Affected Workflow and User Impact:**

Shell code below the command substitution is visually classified like a comment, concealing command/string syntax distinctions during editing.

**Reproducibility:**
  Consistently reproducible

### BUG-005: Opening a file from the Documents sidebar leaves typing in the sidebar

**Environment and Preconditions:**

Geany 2.1 pinned build with first text document open, Documents sidebar visible, and second.txt containing second on one line.

**Steps to Reproduce:**

1. With a first document open, click the Documents sidebar tab and press Ctrl+O.
2. Open second.txt, whose first line is `second`, then type `targetfocus3958` without clicking the editor.
3. Dismiss the sidebar popup, click the editor, and type `controlfocus3958` as a control.

**Expected Behavior:**

The opened document should receive keyboard focus so the typed token enters its editor.

**Basis for Expected Behavior:**

Opening a document for editing should direct subsequent typing to its editor. The direct-editor control inserted `controlfocus3958` on line 2 and moved accessibility focus to the text control.

**Actual Behavior:**

second.txt became the active document but its text remained second; targetfocus3958 appeared in the sidebar's type-ahead popup, and accessibility focus remained on a Documents tree cell after opening. Control: Dismissed the type-ahead popup with Escape, clicked the editor, then typed controlfocus3958; it appeared on line 2 and accessibility focus changed to the editor text control.

**Affected Workflow and User Impact:**

Typing immediately after opening a second document from a focused Documents sidebar does not edit that document.

**Reproducibility:**
  Consistently reproducible

### BUG-006: Toolbar search Return skips alternate matches after its overflow proxy opens

**Environment and Preconditions:**

Pinned Geany 2.1 on Ubuntu 22.04.3/Xorg; search.txt contains three `alpha beta alpha` lines. The window is narrowed until the toolbar search entry overflows, its dropdown proxy is opened, and the window is widened to reveal the entry.

**Steps to Reproduce:**

1. Open search.txt with `alpha beta alpha` on each of three lines.
2. Narrow the Geany window until the toolbar search entry is hidden, open the toolbar overflow dropdown, dismiss it, and widen the window to reveal the entry.
3. Enter `alpha` in the toolbar search entry and press Return repeatedly; compare with one click on the adjacent search button.

**Expected Behavior:**

Each Return advances to the next `alpha`, including the second occurrence on the same line.

**Basis for Expected Behavior:**

The fixture has two matches on each line. A click on the toolbar search button advanced from the first to the second `alpha` on line 3 in the same session.

**Actual Behavior:**

Entering the query selected the first `alpha` on line 1. Six consecutive Returns selected only the first `alpha` on lines 2, 3, 1, 2, 3 and 1, skipping each line's second match. Shift+Return then selected the first `alpha` on line 3. A search-button click advanced to the second `alpha` on line 3.

**Affected Workflow and User Impact:**

Keyboard search navigation omits half the matches in this observed sequence; the adjacent search button remains usable to reach a skipped match.

**Reproducibility:**
  Consistently reproducible

### BUG-007: SystemVerilog packed-struct members appear outside their parent in Symbols

**Environment and Preconditions:**

Geany 2.1 pinned build, packed.sv contains exact anonymous struct packed with byte s_a/s_b/s_c, string s_str and variable s_member; Symbols sidebar visible.

**Steps to Reproduce:**

1. Open packed.sv as SystemVerilog; confirm the status bar says filetype: SystemVerilog. It declares an anonymous packed struct with `s_a`, `s_b`, `s_c`, `s_str` and variable `s_member`.
2. Expand the Symbols tree and inspect the Structs and Members categories.
3. Open control.c with `struct Foo` and members `bar` and `baz` for comparison.

**Expected Behavior:**

s_member appears as parent of s_a, s_b, s_c and s_str in the Symbols hierarchy.

**Basis for Expected Behavior:**

The bundled manual says parsed document symbols appear in the Sidebar Symbol list. At this pin, `src/symbols.c` uses each tag's scope to find a parent row and nest the tag beneath it (`get_parent_name` and `update_tree_tags`); the target's `s_member.*` labels show that these members have `s_member` scope. Post-pin upstream fix 876242d8bb754afd17a60c6871a1a05861970114 names this exact SystemVerilog `struct packed { ... } s_member` case and explains that line ordering prevents the existing parent lookup from working. The C control only illustrates tree presentation; the pinned tree model and language-specific repair explain the expected parentage, while the screenshots establish the actual result.

**Actual Behavior:**

Members appeared before Structs as separate top-level category entries s_member.s_a/s_b/s_c/s_str; s_member appeared separately under Structs, without its members as children. A fresh pinned-build screenshot with the exact packed.sv fixture confirms filetype: SystemVerilog and the same hierarchy. Control: Opened control.c containing struct Foo with int bar and baz; Symbols showed Structs > Foo > bar/baz in the expected nested hierarchy.

**Affected Workflow and User Impact:**

Navigation in the SystemVerilog Symbols pane does not present the packed struct's parent/member tree coherently, so the user cannot browse those members under s_member.

**Reproducibility:**
  Consistently reproducible

### BUG-008: Typing after a Symbols search-icon click enters the document instead of the filter

**Environment and Preconditions:**

Geany 2.1 pinned build with the Symbols sidebar visible and second.txt active as filetype None. The recorded in-memory document was already modified: the screenshots show second on line 1 and inherited controlfocus3958 text on line 2. The archived second.txt contains only second followed by a newline, so it does not reconstruct that exact starting buffer.

**Steps to Reproduce:**

1. With the described modified buffer in second.txt, activate that tab and click its editor.
2. Click the search icon at the left of the Symbols filter, then request typing targetfilter4441 and capture the target view.
3. Click directly inside the Symbols filter, request typing controlfilter4441, and capture the control view. Compare the visible text destinations.

**Expected Behavior:**

Clicking the Symbols search icon should direct the intended query to the Symbols filter before typing, rather than insert that query into the document.

**Basis for Expected Behavior:**

Issue #4441 explicitly describes intended Symbols search text entering the editor after clicking the search icon, and compares it with other search fields. In the saved local control, clicking directly in the filter accepts query text there. The related e95e060d1abfdd2b3f31f5fda7b335bd62b4557b message concerns the clear button when clearing; its Fixes #4441 reference does not establish that clearing and this left-search-icon action are equivalent.

**Actual Behavior:**

The action log requests targetfilter4441. The target screenshot shows its visible prefix targetfilter444 appended after controlfocus3958 in the editor while the Symbols filter is empty; the later control screenshot shows the complete targetfilter4441 suffix in that editor line. The log then requests controlfilter4441, and the control screenshot shows the visible controlfilter444 prefix in the Symbols filter, with no control-token prefix visible in the editor. The final character of the control request is not clearly established by that screenshot. Both target and control AT-SPI samples contain only role=text and an empty name, without a widget identifier; they do not independently identify the editor or filter.

**Affected Workflow and User Impact:**

In the recorded already-modified document, text intended for the Symbols filter instead adds to the editor buffer.

**Reproducibility:**
  Consistently reproducible

### BUG-009: Color-scheme typeahead leaves the matching scheme unselected

**Environment and Preconditions:**

Geany 2.1 pinned build; View > Change Color Scheme opens a dialog listing Default and Alternate, initially selecting Default.

**Steps to Reproduce:**

1. Open View > Change Color Scheme; observe Default and Alternate in the list with Default selected.
2. Click the list and type the exact scheme name `Alternate` into its interactive search field.
3. Dismiss typeahead and click the Alternate row as a control.

**Expected Behavior:**

The listed Alternate scheme should become selected or be navigated to by its exact name.

**Basis for Expected Behavior:**

The list contains an exact `Alternate` entry. Entering that name into the list's interactive search should navigate to it; a direct click selects the row successfully.

**Actual Behavior:**

The interactive search field showed Alternate, while the list still outlined Default and did not select Alternate. Control: After dismissing the search field, clicked the visible Alternate row; it became orange-selected, showing the list can navigate/select that item directly.

**Affected Workflow and User Impact:**

Typing a scheme name does not navigate to the matching row; users must locate and select it manually.

**Reproducibility:**
  Consistently reproducible

### BUG-010: Custom statusbar format drops unrecognized percent tokens

**Environment and Preconditions:**

Geany 2.1 at the pinned commit on Ubuntu 22.04.3/Xorg. A disposable Geany configuration sets statusbar_template, and edit.txt is open with the caret on line 4.

**Steps to Reproduce:**

1. In a disposable Geany configuration set statusbar_template=Probe %q END, launch the pinned Geany with edit.txt, and place the caret on line 4.
2. Inspect the statusbar. As a control, relaunch with statusbar_template=Probe %l END and the same file/caret state.
3. For a second variant, relaunch with statusbar_template=Probe END% and inspect the statusbar.

**Expected Behavior:**

An unrecognized %q remains literal, yielding Probe %q END; a trailing literal percent remains in Probe END%. The documented %l control expands to the current line number.

**Basis for Expected Behavior:**

The Geany manual lists %l as the current line number. The later upstream correction Use utils_replace_placeholders() in ui_update_statusbar() explicitly says unknown placeholders are kept entirely unmodified and fixes a percent at the end of the format string. The known %l control verifies that the configured template is active.

**Actual Behavior:**

With Probe %q END configured, the pinned desktop displayed Probe q END: the percent was dropped. With Probe END% configured, it displayed Probe END: the trailing percent was dropped. Control: Probe %l END displayed Probe 4 END at the same caret line.

**Affected Workflow and User Impact:**

A customized statusbar cannot faithfully show an unrecognized token or a literal trailing percent. Users lose the configured marker and can mistake the displayed format for their original setting.

**Reproducibility:**
  Consistently reproducible

### BUG-011: Project base-path chooser does not open with platform-native dialogs

**Environment and Preconditions:**

Geany 2.1 at commit 4c1191ac442e1bcceb60d7c2497e0baf5d5f4fa9 on Ubuntu 22.04.3/Xorg. A saved project OFF039Probe.geany has a valid base path. In an isolated Geany configuration, use_native_dialogs=true is set before launch.

**Steps to Reproduce:**

1. Launch the pinned Geany with the isolated configuration, then choose Project > Open and open OFF039Probe.geany.
2. Choose Project > Properties. On the Project tab, click the folder chooser button beside Base path.
3. Inspect the desktop and application log. As a control, repeat with the same project and use_native_dialogs=false.

**Expected Behavior:**

The button opens a folder chooser so a project base path can be selected, regardless of the platform-native dialog preference.

**Basis for Expected Behavior:**

The Project Properties UI places a chooser button beside Base path. The later upstream correction, Fix project base path button when using native dialogs, identifies the missing universal chooser-run call for this exact button. The same pinned binary with the preference off opens a dialog titled Choose Project Base Path.

**Actual Behavior:**

With use_native_dialogs=true, clicking the button left Project Properties visible and no folder chooser appeared. The Geany log at 05:41:18 UTC recorded an invalid cast from GtkFileChooserNative to GtkDialog followed by a gtk_dialog_run assertion failure. With use_native_dialogs=false, the same button opened Choose Project Base Path at 05:49:38 UTC.

**Affected Workflow and User Impact:**

A user who enables platform-native dialogs cannot browse for a project base path through the provided button and must enter the path manually.

**Reproducibility:**
  Consistently reproducible

### BUG-012: Build command reinterprets a percent token inside the document directory

**Environment and Preconditions:**

Geany 2.1 at commit 4c1191ac442e1bcceb60d7c2497e0baf5d5f4fa9 on Ubuntu 22.04.3/Xorg. Open edit.txt from a project whose actual base directory is /home/qa/projects/off039-%p. Its independent Build command is printf RESULT:%s %d with working directory /home/qa.

**Steps to Reproduce:**

1. Create /home/qa/projects/off039-%p/edit.txt and a Geany project at the same path. Set its base_path to that directory, and set the first independent Build command to printf RESULT:%s %d.
2. Open the project and edit.txt in the pinned Geany desktop. Choose Build > Probe Project Path (Shift+F9), then inspect the Compiler output.
3. As a control, repeat the same command and action with the file and project in /home/qa/projects/off039-plain.

**Expected Behavior:**

%d denotes the current file directory. The target command should print RESULT:/home/qa/projects/off039-%p, preserving the literal percent characters in the directory name.

**Basis for Expected Behavior:**

The bundled Geany 2.1 manual defines %d as the absolute path to the current file directory. The later upstream correction Fix build placeholder replacement explicitly addresses placeholders found inside replacement strings, such as paths containing placeholder text.

**Actual Behavior:**

For the target directory, the pinned desktop displayed the command and its output as RESULT:/home/qa/projects/off039-/home/qa/projects/off039-%p/ in the Compiler pane. The embedded %p in the directory name was replaced with the project base path after %d expanded. The plain-directory control displayed RESULT:/home/qa/projects/off039-plain.

**Affected Workflow and User Impact:**

Build commands that use %d with a directory containing percent-token text receive a different path. Commands operating on that path may fail or target the wrong location.

**Reproducibility:**
  Consistently reproducible

### BUG-013: Czech Find dialog puts an action outside a 1024-pixel desktop

**Environment and Preconditions:**

Geany 2.1 at the fixed pin on Ubuntu 22.04.3/Xorg, 1024x768 desktop, default GTK theme, with Czech selected by LANGUAGE=cs_CZ:cs. The same desktop and theme are available in English for the control.

**Steps to Reproduce:**

1. Launch the pinned Geany desktop in Czech and press Ctrl+F.
2. Expand the Find All row in the Find dialog and inspect the rightmost action on the 1024x768 desktop.
3. Repeat in English with the same desktop geometry and GTK theme.

**Expected Behavior:**

The Find entry and its action buttons remain visible and reachable within the desktop.

**Basis for Expected Behavior:**

The Find dialog exposes these actions for use. The English control displays the same expanded row within a 598-pixel dialog. The later upstream layout repair describes the Czech label as too long for homogeneous button spacing.

**Actual Behavior:**

The Czech expanded Find dialog measured 1046 pixels wide with its left edge at x=176, extending beyond the 1024-pixel desktop. The rightmost action was outside the visible screen. The English control measured 598 pixels wide and remained fully visible.

**Affected Workflow and User Impact:**

A Czech user at this desktop resolution cannot reach the off-screen Find action through the visible dialog layout.

**Reproducibility:**
  Consistently reproducible

### BUG-014: Disabling Save Actions Auto Save leaves its active timer writing files

**Environment and Preconditions:**

Geany 2.1 fixed-pin desktop with the bundled Save Actions plugin enabled, a disposable profile, a two-second Auto Save interval, and loss-of-focus saving off. A local text file is open.

**Steps to Reproduce:**

1. Enable Auto Save and edit the file to contain A; wait for the baseline timed save.
2. In the same Geany process disable Auto Save, insert B before A, and wait six seconds without using Save.
3. Restart Geany with the saved disabled configuration, type C into a new empty file, and wait six seconds as a control.

**Expected Behavior:**

After Auto Save is disabled, further edits remain unsaved until an explicit save, matching the disabled-from-start control.

**Basis for Expected Behavior:**

The Save Actions plugin exposes an Auto Save enable/disable control. With the same plugin configuration loaded disabled at process start, the control kept the edited buffer unsaved and its disk file empty.

**Actual Behavior:**

The enabled baseline saved A. After Auto Save was disabled in the running process, Geany's status showed another automatic save at 12:02:38 and the target disk file contained BA followed by a newline. In the restarted disabled control, C remained visibly unsaved and the disk file stayed zero bytes after six seconds.

**Affected Workflow and User Impact:**

Turning off Auto Save during a session does not prevent subsequent automatic writes to the current file.

**Reproducibility:**
  Consistently reproducible

### BUG-015: Opening a PHP echo-tag fixture keeps Geany busy without a window

**Environment and Preconditions:**

Geany 2.1 fixed-pin binary on Ubuntu 22.04.3/Xorg. Open the exact nine-line php-echo-tag.php fixture as PHP in a new process; use php-control.php in a separate new process on the same desktop.

**Steps to Reproduce:**

1. Open the included php-echo-tag.php fixture with Geany --new-instance --no-session and a disposable configuration directory.
2. Observe its process CPU use and whether a window appears for more than two minutes; terminate the busy target process after recording the bounded result.
3. Open php-control.php in another new instance and inspect its window and Symbols pane after six seconds.

**Expected Behavior:**

The PHP document should open a usable editor window and allow symbol parsing without sustained full-core CPU use.

**Basis for Expected Behavior:**

The paired ordinary PHP control opens in six seconds and lists function1. The later parser repair identifies recursive HTML/PHP handoff for echo tags; the fixed-pin observation supplies the actual user-visible failure.

**Actual Behavior:**

The target Geany process remained running at 99.7% CPU after 2 minutes 8 seconds, with no window observed, and was terminated. The control opened within six seconds and displayed function1 in Symbols.

**Affected Workflow and User Impact:**

Opening this PHP document can leave the editor unavailable while its process consumes a CPU core.

**Reproducibility:**
  Consistently reproducible

### BUG-016: Line-ending suboption remains clickable when its parent is initially off

**Environment and Preconditions:**

Geany 2.1 fixed-pin desktop with Show line endings off, then Preferences opened to Editor > Display.

**Steps to Reproduce:**

1. With Show line endings off, open Preferences > Editor > Display.
2. Click Show only non-default line endings while its parent remains off.
3. Toggle Show line endings on and then off in the same dialog; inspect the dependent checkbox again.

**Expected Behavior:**

The dependent option is insensitive whenever Show line endings is off, including on initial dialog display.

**Basis for Expected Behavior:**

The bundled manual presents Show only non-default line endings as an option governing line-ending display. The same dialog disables it after the parent is toggled on and off, establishing the intended dependency.

**Actual Behavior:**

On initial display, the dependent checkbox was enabled and accepted a click while Show line endings was off. After toggling the parent on and off, Geany made that checkbox insensitive.

**Affected Workflow and User Impact:**

The Preferences dialog initially offers a setting that cannot affect visible line endings while its parent setting is disabled.

**Reproducibility:**
  Consistently reproducible

### BUG-017: Instant Save default C leaves a new document with filetype None

**Environment and Preconditions:**

Geany 2.1 at pin 4c1191ac442e1bcceb60d7c2497e0baf5d5f4fa9 on Ubuntu 22.04.3/Xorg. In a disposable profile, enable the bundled Save Actions plugin and Instant Save, set default filetype to C and target directory to an empty local folder, and leave Auto Save off.

**Steps to Reproduce:**

1. Choose File > New without a template and inspect the generated file, Geany's status-bar filetype, and the Build menu.
2. In the same process choose File > New (with Template) > C and inspect its filetype, highlighting, and Build menu as a control.

**Expected Behavior:**

The no-template document should receive the configured C filetype after Instant Save creates its file.

**Basis for Expected Behavior:**

The bundled Geany manual's Instant Save section says that a no-template new document uses the configured default filetype. The same-process C-template control shows that the installed C language mode and its Compile/Build commands are available.

**Actual Behavior:**

Instant Save created the extensionless file gis_2PF7Y3, containing a newline, but the target status bar showed filetype: None and its Build menu lacked Compile and Build. The C-template control showed filetype: C, C syntax coloring, and Compile and Build actions.

**Affected Workflow and User Impact:**

A new document saved by Instant Save does not enter the configured C editing and compile/build workflow until its filetype is changed manually.

**Reproducibility:**
  Consistently reproducible
