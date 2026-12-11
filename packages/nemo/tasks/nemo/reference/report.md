# Bug QA Report

## Basic Information

- Software Under Test: Nemo
- Software Version: 6.8.3, source commit 390db04056b9add0638378af7af9498ce805996f
- Shared Test Environment: Ubuntu 22.04.3, Xorg 1920x1080, en_US.UTF-8, windowed Nemo from the fixed build; ordinary qa user on a local writable filesystem. The tested executable SHA-256 is 71a7b63d8ff37dea9ade8c7ebcede23720901195f6d25f7b586381b67506bb5c.

## Bug List

### BUG-001: Undo after a rejected filename collision aborts Nemo

- Environment and Preconditions:

  Open windowed Nemo on a writable local folder containing file_a.txt with the text 'alpha', file_b.txt with 'beta', and file_c.txt with 'gamma'. The target is the ordinary file view, with no special permissions or remote mount.

- Steps to Reproduce:

  1. Select file_b.txt and press F2. Replace the name with file_a.txt and press Enter.
  2. Observe the message that file_a.txt is already used, then dismiss it with Enter.
  3. Press Ctrl+Z and inspect the Nemo windows and process.

- Expected Behavior:

  The failed rename leaves file_a.txt and file_b.txt intact. Invoking Undo after that failure must keep Nemo open; any previous valid operation may be undone normally.

- Basis for Expected Behavior:

  The rename collision dialog says the item could not be renamed and directs the user to choose a different name. Nemo's Edit > Undo command and the ordinary file-manager invariant require a rejected operation to leave the application usable. In the same session, Undo after a successful rename restored the original name while Nemo remained open.

- Actual Behavior:

  The collision dialog correctly rejected file_b.txt -> file_a.txt. After dismissal and Ctrl+Z at 03:49:33 UTC, both Nemo windows and process 18920 disappeared. The application log ended with 'nemo_file_get_internal: assertion failed: (location != NULL)' and 'Bail out!'. All three files and their contents remained intact. A same-process control renamed file_c.txt to file_d.txt and Ctrl+Z restored file_c.txt without exiting.

- Affected Workflow and User Impact:

  Undo during an ordinary file rename closes the file manager and loses its open browsing windows. The test did not observe file-content loss.

- Reproducibility:
  Consistently reproducible

### BUG-002: Extra Pane fails to reopen after its remembered directory is removed

- Environment and Preconditions:

  Open windowed Nemo on a writable local parent folder containing a child folder with marker.txt. The main pane remains at parent; use the right Extra Pane to browse child.

- Steps to Reproduce:

  1. Press F3 to open Extra Pane, then enter child in the right pane.
  2. Press F3 to close Extra Pane. Remove child while the pane is closed.
  3. Press F3 again and dismiss the resulting message. Inspect whether the right pane opens.

- Expected Behavior:

  Extra Pane should reopen at an existing location, such as the main pane's parent, when its remembered child directory no longer exists.

- Basis for Expected Behavior:

  Nemo's View menu labels F3 as the command to toggle Extra Pane. The saved issue #3742 identifies the missing remembered path as the failure condition and requests a fallback to the main pane's directory. In the same session, F3 reopened the pane at child while that directory still existed.

- Actual Behavior:

  At 05:02:53 UTC, F3 displayed 'Could not find /home/qa/work/sys021/extra/parent/child'. After the error was dismissed at 05:03:11 UTC, the main pane remained at parent and Extra Pane was absent. Process 23681 remained running. Before child was removed, the same F3 close/reopen sequence restored the right pane at child and showed marker.txt.

- Affected Workflow and User Impact:

  Split browsing cannot be restored immediately after the extra pane's last directory is removed. The observed failure loses the requested pane, without process exit or file-content loss.

- Reproducibility:
  Consistently reproducible

### BUG-003: Copying a 254-byte filename silently removes the distinguishing suffix

- Environment and Preconditions:

  Open Nemo on a local ext4 folder containing one 15-byte text file whose 254-byte basename is 247 ASCII 'a' characters followed by 'XYZ.txt'. The filesystem's per-component name limit is 255 bytes. The normal control folder contains short.txt with 16 bytes.

- Steps to Reproduce:

  1. Select the 254-byte file in Nemo and press Ctrl+C. Confirm that Nemo's clipboard refers to that file.
  2. Press Ctrl+V in the same folder to duplicate it. Inspect both visible names and the on-disk names and hashes.
  3. For the control, select short.txt in its own folder, press Ctrl+C and Ctrl+V, then inspect the resulting name.

- Expected Behavior:

  If Nemo cannot form an unambiguous duplicate name within the filesystem limit, it should report that condition rather than silently discard the original filename's distinguishing characters. The source file must remain intact.

- Basis for Expected Behavior:

  The ext4 directory component limit is 255 bytes. The saved issue #3862 explicitly describes the expected filename-too-long error rather than an unnoticed changed stem. Nemo's ordinary short-name duplication labels a copy with '(copy)' while retaining the original stem. A file manager must disclose a name change that alters identifying characters.

- Actual Behavior:

  At 05:12 UTC, Ctrl+V created a second 15-byte file with the same SHA-256 as the selected original. The source name was 254 bytes and ended in 'XYZ.txt'; the new 255-byte name ended in 'aaaa (copy).txt', losing 'XYZ'. Nemo showed both files without an error. In the short-name control at 05:13 UTC, 'short.txt' became 'short (copy).txt' with its content preserved.

- Affected Workflow and User Impact:

  A user copying a near-limit filename receives a silently changed filename. The test observed name loss, not content loss; scripts or references that depend on the distinguishing suffix may subsequently miss the copy.

- Reproducibility:
  Consistently reproducible

### BUG-004: Moving another file by drag clears a pending copy from the clipboard

- Environment and Preconditions:

  Open fixed-build Nemo on a local writable folder with A.txt containing 'alpha', B.txt containing 'beta', and an empty dest subfolder. The ordinary qa desktop uses Xorg.

- Steps to Reproduce:

  1. Select A.txt and press Ctrl+C. The clipboard exposes the Nemo file-copy URI for A.txt.
  2. Drag B.txt onto dest with the primary mouse button and release to move B. Leave A.txt in place.
  3. Inspect the clipboard and press Ctrl+V in the original folder. Compare with a control in which Ctrl+C then Ctrl+V on A.txt, without the intervening drag, creates A.txt (copy).

- Expected Behavior:

  Moving the unrelated B.txt should not clear the pending copy of A.txt. Ctrl+V should still duplicate A.txt while B.txt remains in dest.

- Basis for Expected Behavior:

  The saved issue #3892 gives this exact A/B sequence and expected paste. Nemo’s own Ctrl+C/Ctrl+V control on A.txt creates a copy. A drag move of B does not involve the copied A URI, so it should not invalidate that pending operation.

- Actual Behavior:

  The clipboard initially contained 'copy' and the file URI for A.txt. A GUI drag moved B.txt into dest, leaving A.txt at its original path. Immediately afterward, the clipboard no longer offered x-special/gnome-copied-files; Ctrl+V created no A copy. A control immediately before the target created A.txt (copy) with matching 6-byte content.

- Affected Workflow and User Impact:

  A user who copies one file and moves a different file by drag must copy the first file again before pasting. The test observed lost clipboard state, not loss of A.txt or B.txt content.

- Reproducibility:
  Reproduced

### BUG-005: Opening a URL link launcher with a text editor edits the destination instead of the launcher

- Environment and Preconditions:

  Open fixed Nemo on a local writable folder containing an executable link.desktop with Type=Link, Name=QA Local Link, and URL=file:///home/qa/work/sys021/desktopmenu/target.txt. target.txt contains TARGET_CONTENT_2854. Gedit appears as Text Editor in the Open With submenu. A Type=Application demo.desktop is the normal control.

- Steps to Reproduce:

  1. Right-click QA Local Link (link.desktop) in Nemo and choose Open With > Text Editor.
  2. Inspect the editor window title and its file content.
  3. For the control, right-click the executable demo.desktop in the same Nemo folder and choose the same Open With > Text Editor action.

- Expected Behavior:

  The explicit choice of Text Editor should open the selected link.desktop file and show its Desktop Entry text, including the URL field.

- Basis for Expected Behavior:

  Nemo labels the menu action Open With > Text Editor for the selected item. The saved issue #2854 describes this same Type=Link action and expects editing the .desktop source. In the same runtime, the same action on a Type=Application .desktop file opens that selected source file.

- Actual Behavior:

  At 06:29–06:30 UTC, choosing Text Editor on QA Local Link opened gedit with target.txt in its title and TARGET_CONTENT_2854 in the buffer. The link.desktop source lines were absent. The Type=Application control opened demo.desktop and displayed its Desktop Entry lines. The target file was not modified.

- Affected Workflow and User Impact:

  A user trying to inspect or change a link launcher through Nemo is sent to its destination and may edit the wrong file. The test used a local file URL.

- Reproducibility:
  Consistently reproducible

### BUG-006: Immediate Enter opens a stale selection instead of the newly filtered folder

- Environment and Preconditions:

  Open fixed Nemo in icon view on a local folder containing aa_control/control.txt and bb_target/target.txt. Select aa_control by mouse before each trial; the filter bar is closed.

- Steps to Reproduce:

  1. With aa_control selected, type b to start type-to-find, then immediately press Enter, within the filter bar's 100 ms update interval.
  2. Inspect which folder opens. Repeat from the same parent and initial selection.
  3. As a control, type b, wait at least 350 ms for the filter to update, then press Enter.

- Expected Behavior:

  Enter should act on the current b filter and open the only matching folder, bb_target, regardless of how soon Enter follows the typed character.

- Basis for Expected Behavior:

  After the 350 ms control delay, Nemo visibly filters to and selects bb_target, and Enter opens it. The later Nemo commit 41d2f77caa9ad4d75d3bfb4670df61f71cd0e3e3 explicitly describes flushing a pending 100 ms filter update before keyboard activation; that commit follows the tested pin. The independent basis is the same-session successful control and the user's typed filter, not the later fix alone.

- Actual Behavior:

  Immediately sending b and Enter opened the previously selected aa_control and displayed control.txt. The delayed control showed b in the filter bar, selected bb_target, and opened it to display target.txt. Nemo remained running.

- Affected Workflow and User Impact:

  Fast keyboard navigation can open a folder that does not match the user's current filter. This can send the user to the wrong location; the test did not modify files.

- Reproducibility:
  Reproduced

### BUG-007: Enter pauses a newly presented file copy without selecting Pause

- Environment and Preconditions:

  Use fixed Nemo on the local Xorg desktop. A src folder contains 100000 zero-byte files; control2, target, and target2 start empty. Copying src through Nemo takes long enough to display the file-operation progress window.

- Steps to Reproduce:

  1. Select src, press Ctrl+C, open an empty destination folder, and press Ctrl+V.
  2. When the progress window becomes the active window, press Enter without clicking or tabbing to Pause or Stop. Inspect its state and destination file count.
  3. For the control, repeat the same copy into control2 without pressing Enter and inspect completion.

- Expected Behavior:

  A plain Enter carried over from keyboard file navigation should not pause or stop a newly presented copy unless the user explicitly chooses a copy-control button. The 100000-file copy should continue to completion.

- Basis for Expected Behavior:

  Issue #3842 describes this same unintended Enter activation in the progress window and explicitly expects no copy-control button to have default focus. The same fixed Nemo copied all 100000 files to control2 when no Enter was sent. A pause is an operational change, not an ordinary response to Enter in the file view.

- Actual Behavior:

  In one target with the progress window explicitly activated, Enter paused the copy after 22761 of 100000 files. In a second target, the window became active automatically; Enter paused it after 26751 files. The progress window displayed Paused, and both counts remained stable until the operations were explicitly stopped. The no-Enter control completed all 100000 files. The issue's stronger Stop/cancel outcome was not observed.

- Affected Workflow and User Impact:

  Continued keyboard navigation can unexpectedly suspend a long copy. The user must notice the paused transfer and resume it; no source-file deletion or corruption was observed.

- Reproducibility:
  Reproduced

### BUG-008: Sort change hides the selected file and leaves keyboard focus on the header

- Environment and Preconditions:

  Open fixed Nemo in List view on a local folder with 501 items, including zzzz-target.txt modified more recently than the other files. The 1920x1080 list requires scrolling. Sort by Date Modified descending so zzzz-target.txt is the first visible row.

- Steps to Reproduce:

  1. Select the first row, zzzz-target.txt, under Date Modified descending.
  2. Click the Name header to switch to alphabetical order. Inspect the visible rows and the selected-item status bar.
  3. Press Down once. As a control, re-enter the same directory, select zzzz-target.txt under Date Modified again, and press Down without clicking a different sort header.

- Expected Behavior:

  After sorting, Nemo should keep the selected file visible or restore file-list focus so keyboard navigation can reach it. Down should move the selection to an adjacent file rather than remain trapped on the column header.

- Basis for Expected Behavior:

  The full saved issue #3691 describes both the hidden selection and header focus after changing from Date Modified to Name. Two later public comments independently discuss the same failure and an F5 workaround; no maintainer comment in that snapshot calls it intentional. In the same fixed Nemo, the control Down key moves the selection normally when the file list has focus.

- Actual Behavior:

  At about 09:07-09:09 UTC, changing to Name sort left the status bar reporting zzzz-target.txt selected while the viewport began around file-106.txt; the selected row was off screen. The Name header had focus. Down left the viewport and selected-item status unchanged, and the before/after screenshots are byte-identical. In the re-entered-folder control, Down moved the highlight and status to unfinished.txt.

- Affected Workflow and User Impact:

  After changing sort order in a large directory, a user loses visual access to the selected item and cannot continue from it with the arrow key until focus or the view is reset. No file contents changed.

- Reproducibility:
  Reproduced

### BUG-009: List-view rename editor ignores the enlarged filename font size

- Environment and Preconditions:

  Open the fixed Nemo build in List view on a local writable folder containing sample-file.txt. Use the same 1920x1080 Xorg desktop and ordinary qa user. Ctrl+0 restores standard zoom; Ctrl+plus increases List-view zoom.

- Steps to Reproduce:

  1. At standard List zoom, select sample-file.txt and press F2. Observe the active rename editor; press Escape without changing the filename.
  2. Press Ctrl+plus three times in the same List view and observe the enlarged filename row.
  3. Select the same file and press F2 again. Compare the text size inside the focused editor with the enlarged text in the surrounding row.

- Expected Behavior:

  The focused rename editor should render the filename at the same enlarged text size as its List-view cell so the name remains legible while editing.

- Basis for Expected Behavior:

  The complete issue #3821 explicitly describes the editor opening at the default font size above Standard zoom and asks for it to match the cell text. In the same fixed runtime, the standard-zoom control shows visually matching normal-size cell and editor text. Zoom controls change the visible List cell size, and F2 edits that same filename in place.

- Actual Behavior:

  At 09:33:49–09:33:52 UTC, three zoom increments enlarged the file row and its filename, but pressing F2 drew the filename inside the focused editor at the small standard size. The four screenshots show the same sample-file.txt at standard cell/editor and enlarged cell/editor states. Escape left the filename unchanged.

- Affected Workflow and User Impact:

  Users who enlarge List view for readability lose that text size while renaming a file. The abrupt shrink makes filename editing harder to read; no file content changed in this test.

- Reproducibility:
  Consistently reproducible

### BUG-010: File conflict dialog has no Replace mnemonic and reuses Alt+S for two controls

- Environment and Preconditions:

  Use the fixed Nemo build on the Xorg desktop. In a local writable fixture, src/same.txt contains SOURCE-3733 and dest/same.txt contains DEST-3733. GUI copy the source file and paste it into dest until the File conflict dialog appears.

- Steps to Reproduce:

  1. With the File conflict dialog visible, press Alt+R. Inspect whether Replace runs and whether dest/same.txt changes.
  2. Press Alt+S and inspect which control receives focus.
  3. As a control, click the visible Replace button with the mouse and inspect the destination content.

- Expected Behavior:

  The frequent Replace choice should have a unique Alt mnemonic, and Alt+S should select Skip without colliding with the rename expander.

- Basis for Expected Behavior:

  The complete issue #3733 explicitly identifies the missing Replace shortcut and duplicate S assignment. The fixed-pin conflict-dialog source gives _Skip and _Select a new name for the destination but labels the Replace button without an underscore. The GUI presents all three as choices in the same dialog; mouse Replace proves the command is available.

- Actual Behavior:

  At 09:39–09:40 UTC, Alt+R left the conflict dialog visible and dest/same.txt still contained DEST-3733. Alt+S focused Select a new name rather than resolving the conflict as Skip. Clicking Replace closed the dialog and changed the destination to SOURCE-3733. The fixed-source label snippet and four screenshots are attached.

- Affected Workflow and User Impact:

  Keyboard-driven file replacement requires tab navigation or pointer use; the shared S mnemonic also interferes with selecting Skip during a conflict. The test changed only the local fixture file.

- Reproducibility:
  Consistently reproducible

### BUG-011: Rapidly cancelling the folder icon chooser closes all Nemo windows

- Environment and Preconditions:

  Run the fixed Nemo build on the Xorg desktop. Open Properties for a local directory and click its folder icon to open Choose an icon. The ordinary qa user and local directory /home/qa/work/sys021-case3787 were used.

- Steps to Reproduce:

  1. In folder Properties, open Choose an icon. As a control, allow it to load fully, click Cancel, and confirm Properties and Nemo remain open.
  2. Open Choose an icon again. As soon as the chooser is visible, click Cancel; repeat the same quick open-and-Cancel sequence from the returned Properties dialog.
  3. Check whether the Nemo windows and process remain. Repeat after restarting Nemo through the frozen launcher, capturing its stderr.

- Expected Behavior:

  Cancel should dismiss only the icon chooser and return to the same Properties dialog while Nemo keeps running.

- Basis for Expected Behavior:

  The complete issue #3787 describes a crash after quickly cancelling folder-icon selection. The same fixed-runtime normal-Cancel control returned to Properties with Nemo alive. Cancel is a dismissal command and does not request closing the file manager.

- Actual Behavior:

  In the original process, normal Cancel kept PID 23681 and Properties, but two subsequent quick Cancels left no Nemo window or PID. After a frozen-launcher restart, PID 103272 survived the first quick Cancel and vanished after the second at 09:47:56 UTC. The captured application log reports an invalid unclassed pointer cast to GtkWidget and GTK assertions near the two actions.

- Affected Workflow and User Impact:

  Cancelling a folder icon choice can terminate Nemo and close its open file windows, disrupting navigation and other file-manager work. The local fixture folder was not renamed or modified.

- Reproducibility:
  Reproduced

### BUG-012: Collapsing a large List-view folder can leave its children in the parent listing

- Environment and Preconditions:

  Run the fixed Nemo 6.8.3 build in List view on a writable local parent folder with seven direct child directories. One child, src, contains 100000 zero-byte files. Use the Xorg 1920x1080 desktop and ordinary qa user.

- Steps to Reproduce:

  1. Open the parent folder and confirm that List view shows only its seven direct child directories, with src collapsed.
  2. Click src's disclosure arrow to expand it; after about 0.15 second, click the same arrow again to collapse while child rows are still populating.
  3. Wait for the deferred list update and inspect the parent item count and rows. Compare with the parent filesystem, then press Ctrl+R as a refresh control.

- Expected Behavior:

  After src is collapsed, its files should disappear from the parent listing. The parent should continue to show only its seven direct child directories.

- Basis for Expected Behavior:

  The complete issue #3600 describes child rows being inserted into the parent after collapsing a large folder during loading. In the same fixed-runtime trial, the parent filesystem had seven direct children, the pre-expansion view showed seven, and Ctrl+R restored seven. A collapsed disclosure arrow represents hidden child rows, not a change to directory membership.

- Actual Behavior:

  Immediately after collapse, the view showed the seven parent entries; it could still show seven after one and two seconds before the deferred update added child rows. The incorrect listing contained 1,007 or 1,707 items, including file-00057.txt and other src-only filenames below the seven collapsed directories. The filesystem still had seven parent entries and 100000 files under src. Ctrl+R restored the seven-entry listing. Nemo remained running and the files stayed at their original paths.

- Affected Workflow and User Impact:

  After collapsing a large List-view folder, users can mistake nested files for direct children of the parent and act on the wrong visible list. Refresh clears the incorrect presentation; no on-disk misplacement was observed.

- Reproducibility:
  Consistently reproducible

### BUG-013: Right-to-left filename is split around the English status message

- Environment and Preconditions:

  Run the fixed Nemo 6.8.3 GUI in English on the Xorg desktop, in icon view. A local directory contains file.txt (5 bytes) and קובץ.txt (6 bytes). Keep the status bar visible.

- Steps to Reproduce:

  1. Open the fixture directory and click file.txt. Wait for the status line to settle; record it as the same-window ASCII control.
  2. Click קובץ.txt, wait for the status line to settle, and compare the quoted filename and the remainder of the sentence.
  3. Select file.txt and then קובץ.txt again, waiting between clicks, to repeat the comparison.

- Expected Behavior:

  The selected filename should remain a readable quoted unit before 'selected (6 bytes), Free space: ...' in the English status line, as the ASCII filename does.

- Basis for Expected Behavior:

  The full issue #3542 identifies unisolated bidirectional filename text in Nemo's status bar. The same fixed GUI presents file.txt as one quoted unit before the English selection/space message, and the selected Hebrew file has a valid 6-byte fixture. A status line should not visually move part of its filename beyond the free-space field.

- Actual Behavior:

  After selecting the Hebrew file and allowing the status to settle, the left side begins with the .txt fragment followed by 'selected (6 bytes), Free space: 70.1 GB', while the Hebrew stem and a quote appear at the far right after the free-space value. The file icon itself remains correctly selected. Switching to the ASCII control restores the normal quoted-name order; switching back repeats the split display.

- Affected Workflow and User Impact:

  Users selecting a right-to-left named file cannot reliably read its name as a single unit in the status bar; the displaced text can be mistaken for part of the free-space value or another field. No on-disk filename changed.

- Reproducibility:
  Reproduced

### BUG-014: Nemo Action %F corrupts a newline-containing filename

- Environment and Preconditions:

  Run the fixed Nemo 6.8.3 GUI on the Xorg desktop. In a local writable folder create normal.txt and a second file whose exact basename bytes are 61 0a 62 2e 74 78 74 (a, newline, b.txt). Install the attached Nemo Actions and the direct Python argv logger; each action accepts one selected file.

- Steps to Reproduce:

  1. Select normal.txt in Nemo and invoke QA Newline Path Probe, whose Exec is /usr/bin/python3 .../newline_probe.py "%F"; inspect the appended argv record.
  2. Select the actual a<newline>b.txt file and invoke the same action. Repeat after reopening fixed Nemo and inspect each argv record.
  3. On the same selected file invoke QA Newline URI Probe ("%U") and QA Newline Single Quote Probe ('%F'); compare their argv records and the exact on-disk basename bytes.

- Expected Behavior:

  A one-file %F action should pass exactly one argument equal to the selected file's full local path, including the embedded newline and the trailing b.txt. Quoting choice should not silently change which file path the action receives.

- Basis for Expected Behavior:

  The full issue #3601 and its five visible comments describe this action argument failure. The maintainer suggested single quotes, so that variant was checked explicitly. The selected filename is a valid local filename (basename hex 610a622e747874); normal.txt via %F yields its exact path, and the same newline file via %U yields its complete percent-encoded URI. The logger receives Python argv directly, removing zenity's argument handling from this test.

- Actual Behavior:

  At 10:53:48 UTC normal.txt via double-quoted %F produced one correct path. At 10:54:16 UTC the newline file via that action produced an argument with inserted apostrophes and U+0003; after fixed Nemo relaunch, at 10:57:39 UTC it produced only /home/qa/work/sys021-case3601/a'<newline>' and omitted b.txt. The same selected file via %U at 10:57:25 UTC produced file:///home/qa/work/sys021-case3601/a%0Ab.txt. At 11:01:04 UTC the maintainer-suggested single-quoted %F produced two arguments, /home/qa/work/sys021-case3601/a and an empty string. None of the %F target argv records equals the real path.

- Affected Workflow and User Impact:

  A Nemo Action using %F can receive the wrong file path or the wrong number of arguments for a legitimate newline-containing filename, so scripts may fail or act on the wrong input. The test observed argument corruption, not a file modification or a proven Nemo crash.

- Reproducibility:
  Reproduced

### BUG-015: File menu opened by right-click silently ignores a left-click command

- Environment and Preconditions:

  Run the fixed Nemo 6.8.3 GUI on the English Xorg desktop with a normal local folder open. Use the File menu and its New Tab item in the same window; start with one visible tab.

- Steps to Reproduce:

  1. Right-click File in the menu bar; confirm that the File menu visibly opens with New Tab enabled.
  2. Left-click New Tab and count the tabs. Repeat the right-open/left-select combination once.
  3. As controls in the same window, left-click File then left-click New Tab, and right-click File then right-click New Tab; compare the tab strip after each command.

- Expected Behavior:

  When Nemo displays an enabled File > New Tab command after opening the menu with the right mouse button, a normal left-click on that command should create a tab. If this pointer-button combination is intentionally unsupported, the menu should not present an apparently actionable item that silently discards the click.

- Basis for Expected Behavior:

  The complete issue #3579 describes this precise click combination; its one visible comment says right-clicking the item also works. On the same fixed build, the identical New Tab item creates a tab with left-open/left-select and right-open/right-select. A visible enabled menu item offers the same command regardless of the button used to open the menu.

- Actual Behavior:

  Right-clicking File visibly opened its menu, but left-clicking New Tab closed the menu without adding a tab. The left-open/left-select and right-open/right-select controls each added a tab. Nemo remained running.

- Affected Workflow and User Impact:

  A user can choose an apparently enabled File command and receive no action or error solely because the menu was opened with the secondary mouse button. The observed effect is a lost New Tab command; no file content changed.

- Reproducibility:
  Reproduced

### BUG-016: Question-mark wildcard anchors a filename search token and hides substring matches

- Environment and Preconditions:

  Run fixed Nemo 6.8.3 on the English Xorg desktop. Create one local folder with 14 empty files named A, B, C, AB, BA, BCA, AAA, AAAA, D, AA, BB, CC, BAB and CBAC. Open Nemo's Search for files field in that folder; leave Containing empty and use the displayed default search options.

- Steps to Reproduce:

  1. Search for A B and record the result names as the ordinary two-term control.
  2. Replace the query with A B? and record the result names.
  3. Replace it with A *B?* and compare which files return. As a second variant, compare A? with *A?* in the same field.

- Expected Behavior:

  A question-mark wildcard in a search token should retain Nemo's usual substring scope: among files containing A, B? should find BA, BAB, BCA and CBAC, as the explicit A *B?* control does. The wildcard should not silently switch the token to whole-filename matching.

- Basis for Expected Behavior:

  Issue #3462's full body and reporter's October 2026 comment give the exact fixture, paired queries and expected substring behavior. On this fixed GUI, plain A B finds five names containing both letters, while explicit surrounding asterisks make A *B?* find four. This same-session behavior supplies a concrete consistency basis; the report does not claim that a literal ? in a filename must be searchable or that a maintainer promised a particular parser implementation.

- Actual Behavior:

  In the fixed GUI, A B returned AB, BA, BAB, BCA and CBAC. A B? returned only BA, omitting BAB, BCA and CBAC. A *B?* returned BA, BAB, BCA and CBAC. In the second variant, A? returned only AA and AB, while *A?* returned AA, AAA, AAAA, AB, BAB and CBAC. Search entry and result counts are visible in the attached screenshots; Nemo PID 135874 stayed alive.

- Affected Workflow and User Impact:

  Adding ? to narrow a filename search can unexpectedly hide files that satisfy the surrounding substring terms. Users may conclude that a file is absent unless they know to add explicit asterisks around the wildcard token. No files were modified.

- Reproducibility:
  Reproduced

### BUG-017: Renaming a .theme file silently converts it into a .desktop file and adds Desktop Entry content

- Environment and Preconditions:

  Use the fixed Nemo 6.8.3 build at commit 390db04056b9add0638378af7af9498ce805996f on the English Xorg desktop. In a disposable local ext4 folder, create empty.theme containing exactly one LF byte (hex 0a) and control.txt containing the 20-byte text control-marker-2026 plus LF. Open that folder in Nemo icon view.

- Steps to Reproduce:

  1. Select empty.theme, press F2, select the whole inline name with Ctrl+A, enter renamed.theme and press Return.
  2. Compare the name shown in Nemo with the actual filesystem name and bytes using ls/stat/od or the attached raw result file.
  3. As a control, rename control.txt to control-renamed.txt with the same F2 workflow and compare its bytes.

- Expected Behavior:

  The rename should leave a file named exactly renamed.theme with the same single LF byte; changing a filename should not add an extension or alter file contents.

- Basis for Expected Behavior:

  Issue #3457 reports exactly this .theme-to-.desktop conversion and explains its effect on terminal theme files. The same fixed-GUI session's control.txt rename preserved its 20 bytes and requested .txt name. A plain Rename action has no user-facing indication that it will convert the selected file into a launcher or add content.

- Actual Behavior:

  After Return, Nemo displayed renamed.theme, but direct disk inspection found no renamed.theme. It found renamed.theme.desktop, 43 bytes, containing the original LF followed by [Desktop Entry] and Name[en_HK]=renamed.theme. The extra .desktop suffix was hidden in the GUI, and no warning appeared. The control became control-renamed.txt with its original 20 bytes. Nemo PID 135874 remained alive.

- Affected Workflow and User Impact:

  Renaming a .theme file can silently change its true filename and add launcher metadata, invalidating theme files or scripts that depend on their exact path and contents. The hidden extension makes the mutation difficult to notice in Nemo.

- Reproducibility:
  Reproduced

### BUG-018: Apostrophes in a folder path corrupt the URI argument of a Nemo Action

- Environment and Preconditions:

  Use fixed Nemo 6.8.3 on the English Xorg desktop. Install the attached QA Token Probe Action with Exec=python3 /home/qa/work/sys021/action-tokens/action_probe.py f=%f F=%F U=%U P=%P, Selection=s and Extensions=any;. Create a sample.txt in each of three local folders: PlainDir, O'Neil and B'ongo's big day. The probe logs each received argv element as JSON.

- Steps to Reproduce:

  1. Open B'ongo's big day in Nemo, right-click sample.txt and choose QA Token Probe; inspect the logged U= and F=/P= arguments.
  2. Repeat the same menu action from PlainDir and O'Neil, then compare the logged arguments with each actual folder name and a correctly encoded file URI.

- Expected Behavior:

  The %U URI argument must identify the selected file exactly. Apostrophes may be percent-encoded as %27, but they must not disappear or change argument boundaries.

- Basis for Expected Behavior:

  Issue #798 reports that apostrophes in Nemo Action path/filename substitutions are stripped or break invocation, although its original example used %P. The same fixed-version probe receives intact apostrophes in %F and %P for the two-apostrophe folder and an intact URI for PlainDir. Python pathlib.Path.as_uri() encodes the two apostrophes as %27, establishing an unambiguous URI for the existing file.

- Actual Behavior:

  At 13:11:27 UTC the two-apostrophe folder produced F=/home/qa/work/sys021-case798/B'ongo's big day/sample.txt and P=/home/qa/work/sys021-case798/B'ongo's big day, but U=file:///home/qa/work/sys021-case798/Bongos%20big%20day/sample.txt, which omits both apostrophes and points to a nonexistent path. At 13:12:04 UTC PlainDir delivered four separate correct arguments. At 13:12:07 UTC O'Neil lost the apostrophe from U and combined U= with P= into one argv element; P also contained a backslash before Neil. The Action menu was visibly offered and selected in all three variants.

- Affected Workflow and User Impact:

  Custom Actions that pass a selected file URI to a program can target a nonexistent path or pass the wrong argument count when a parent folder contains apostrophes. The selected files were not modified.

- Reproducibility:
  Reproduced

### BUG-019: Ctrl+Z in the focused search field undoes a prior file rename

- Environment and Preconditions:

  Use fixed Nemo 6.8.3 on the English Xorg desktop. In a disposable local folder, create txt.txt containing marker-3209 plus LF. Keep Nemo's file view and Search for files field in the same window.

- Steps to Reproduce:

  1. In Nemo, rename txt.txt to text.txt with F2 and confirm that text.txt is visible.
  2. Press Ctrl+F to focus Search for files, type hello, then press Backspace so the field contains hell.
  3. With the insertion caret still in that field, press Ctrl+Z. Inspect the field and the on-disk filename.

- Expected Behavior:

  Ctrl+Z in the focused search text field should undo text editing, or do nothing if the field has no text undo history. It should not undo an unrelated file operation.

- Basis for Expected Behavior:

  Issue #3209 gives this exact search-field and rename sequence. The fixed GUI screenshot before Ctrl+Z shows the caret in the Search for files field and hell after Backspace; the preceding screenshot shows the completed text.txt rename. Focused text editing and file-operation Undo are separate user actions.

- Actual Behavior:

  At 13:15:32 UTC, Ctrl+Z left the focused search field at hell while Nemo changed the visible file back to txt.txt. A direct filesystem listing found only txt.txt, and the attached raw file retained marker-3209 plus LF. Nemo PID 135874 remained alive.

- Affected Workflow and User Impact:

  A user correcting a search query can silently reverse a previous file rename. The tested file contents remained intact.

- Reproducibility:
  Reproduced

### BUG-020: Nemo refuses to paste a file offered only as text/uri-list

- Environment and Preconditions:

  Use fixed Nemo 6.8.3 on the English Xorg desktop. Create local source/uri-source.txt containing uri-list-marker plus LF and an empty writable destination folder. Use an X11 clipboard provider such as xclip to publish the file:/// URI with CRLF under text/uri-list only; confirm TARGETS contains no x-special/gnome-copied-files. Keep Nemo focused on destination.

- Steps to Reproduce:

  1. Publish the attached file URI as CLIPBOARD text/uri-list only and verify the offered TARGETS and URI bytes.
  2. In Nemo's destination folder press Ctrl+V, inspect its items and right-click the blank area to inspect Paste.
  3. For a same-file control, navigate to source in Nemo, select uri-source.txt, press Ctrl+C, navigate back to destination and press Ctrl+V; inspect clipboard TARGETS and resulting file bytes.

- Expected Behavior:

  Nemo should accept a valid local file URI from a text/uri-list-only clipboard provider and copy that file into a writable destination, or offer Paste for that data format.

- Basis for Expected Behavior:

  Issue #3213 reports this exact third-party clipboard format and notes that Dolphin accepts it. The fixed Nemo itself advertises text/uri-list when copying the same file, and the local file URI resolves to an existing file. The same destination accepts the Nemo-origin copy and writes byte-identical content. This establishes an interoperability failure for the narrower URI-only provider, without assuming every clipboard target is equivalent.

- Actual Behavior:

  At about 13:30 UTC xclip's CLIPBOARD TARGETS were only TARGETS and text/uri-list, carrying file:///home/qa/work/sys021-case3213/source/uri-source.txt followed by CRLF. Ctrl+V left the destination at 0 items, and the right-click Paste item was disabled. At 13:33:22 UTC Nemo-origin Ctrl+C on the same file advertised text/uri-list plus x-special/gnome-copied-files and other text types; Ctrl+V into the same destination created uri-source.txt with SHA-256 7b84916fd43e42cc8f73c8983affb8415331bea7dbeddf3638f435a1d8687db0, matching source. Nemo PID 135874 remained alive.

- Affected Workflow and User Impact:

  A third-party application that supplies a valid file URI as text/uri-list alone cannot hand a local file to Nemo through Paste, even though Nemo exposes that MIME type when it copies files. The attempted paste did not modify files.

- Reproducibility:
  Reproduced

### BUG-021: A multiline Icon-view filename paints into the next row of folders

- Environment and Preconditions:

  Use fixed Nemo 6.8.3 on the English 1920x1080 Xorg desktop, Icon view at default zoom. In a fresh local folder, create a directory whose exact name is AAA-top followed by LF-separated line2, line3, line4, line5, line6, line7 and line8; create another directory named AAB-abcdefghijklmnopqrstuvwxyz-ABCDEFGHIJKLMNOPQRSTUV and 30 ordinary directories folder-01 through folder-30. The attached setup script creates these names on the same local filesystem.

- Steps to Reproduce:

  1. Open the 32-item folder in Nemo Icon view at default zoom.
  2. Compare the vertical extent of the AAA-top label with the ordinary folder icons and labels in the next row, especially folder-12.
  3. Compare the long AAB- single-line label in the adjacent cell.

- Expected Behavior:

  A long filename, including one with embedded LF characters, should be clipped or ellipsized within its icon cell so that its text does not enter or become hidden by the next icon row.

- Basis for Expected Behavior:

  Issue #3403 documents this precise multiline-name overlap and expects an ellipsis before the next row. In the fixed GUI's same-row control, an equally long single-line name is ellipsized within three displayed lines and does not enter the next row. Folder names may legally contain LF on this filesystem; the name was present and rendered by Nemo.

- Actual Behavior:

  At 13:40:21 UTC, the 32-item fresh-folder screenshot shows AAA-top through line8 rendered vertically from the first-row icon into the second-row area. The end of that label is covered where the next row's folder-12 item is drawn. The adjacent AAB- single-line control stops with an ellipsis above the second row. Nemo PID 135874 remained alive and no file was modified by viewing it.

- Affected Workflow and User Impact:

  Long multiline names can obscure or be obscured by nearby file labels in Icon view, making both names harder to read and target. The visual defect does not imply file-content loss.

- Reproducibility:
  Reproduced

### BUG-022: Duplicating a one-letter filename moves the copy suffix after its extension

- Environment and Preconditions:

  Use fixed Nemo 6.8.3 at commit 390db04056b9add0638378af7af9498ce805996f on the English Xorg desktop. In separate writable local directories create four-byte files named 1.7z and 11.7z; the attached fixture driver shows the exact creation commands. Use Nemo List view and show both Name and Type columns.

- Steps to Reproduce:

  1. Open the directory containing 1.7z, select that file, press Ctrl+C and Ctrl+V in the same directory.
  2. Inspect the duplicate's exact name and Type beside the original.
  3. Repeat in the sibling directory with 11.7z as a two-letter basename control; inspect that duplicate's name and Type.

- Expected Behavior:

  The one-letter duplicate should retain its .7z extension and be named 1 (copy).7z, just as the two-letter control becomes 11 (copy).7z. The copied content should remain unchanged.

- Basis for Expected Behavior:

  Issue #3013 and multiple commenters identify the length-dependent inconsistency. The later #3864 proposal explains that parse_previous_duplicate_name passes name + 1 to a helper that already skips its first character; the fixed source still contains this call. In the same fixed GUI, the two-letter control preserves the .7z suffix and stays classified as Archive. This report concerns one-letter extension preservation, not whether dotfiles or dotted directories should have extensions.

- Actual Behavior:

  At about 14:08:54 UTC, Nemo copied 1.7z to 1.7z (copy). The original displayed Type Archive; the copy displayed Type Text. Nemo's clipboard URI for the selected original was confirmed before paste, and original/copy SHA-256 both equal 2c8b08da5ce60398e1f19af0e5dccc744df274b826abe585eaba68c525434806. The 11.7z control copied to 11 (copy).7z; both entries displayed Archive and their bytes also matched.

- Affected Workflow and User Impact:

  Duplicating a one-letter file changes its apparent extension and MIME association, so opening or handling the copy can follow a different application path. The file's bytes were not changed in this test.

- Reproducibility:
  Reproduced

### BUG-023: List-view Shift selection starts from the second-last Ctrl-clicked file

- Environment and Preconditions:

  Use fixed Nemo 6.8.3 at commit 390db04056b9add0638378af7af9498ce805996f on an English Xorg desktop. In one writable local folder create seven regular files named Test-00, Test-05, Test-10, Test-15, Test-20, Test-25 and Test-30. The attached setup script creates these exact names. Keep them sorted by Name.

- Steps to Reproduce:

  1. Switch Nemo to List view. Click Test-00, Ctrl-click Test-10, Ctrl-click Test-20, then Shift-click Test-30. Count the highlighted rows and note the first highlighted name.
  2. Switch the same folder to Icon view, clear selection by clicking Test-00, and repeat the Ctrl-click Test-10, Ctrl-click Test-20, Shift-click Test-30 sequence. Compare the highlighted icons.

- Expected Behavior:

  The Shift-click range should start at the last Ctrl-clicked item, Test-20, and end at Test-30, matching Icon view. The selected range should not unexpectedly include Test-10 and Test-15.

- Basis for Expected Behavior:

  Issue #2773 supplies this exact sequence and documents the differing List and Icon/Compact outcomes; a later comment independently describes the same anchor error with alphabetic files. In the fixed build, the Icon-view control selects Test-20,25,30 after the same sequence, demonstrating the local interaction convention without relying solely on the reporter's preference.

- Actual Behavior:

  At 14:16:23 UTC, List view highlighted Test-10,15,20,25,30 and showed 5 items selected. At 14:17:22 UTC, the matched Icon-view sequence highlighted only Test-20,25,30 and showed 3 items selected. Test-00 and Test-05 were not selected in either final state. Nemo PID 135874 stayed alive and no files were modified.

- Affected Workflow and User Impact:

  A user extending a multi-selection in List view can unintentionally include files between the second-last and last Ctrl clicks. A subsequent batch move, copy or delete could act on more files than intended.

- Reproducibility:
  Reproduced

### BUG-024: Down after duplicating a List-view file stays on the highlighted copy

- Environment and Preconditions:

  Use fixed Nemo 6.8.3 at commit 390db04056b9add0638378af7af9498ce805996f on an English Xorg desktop. In a fresh writable local folder create aaa.txt, bbb.txt and ccc.txt with distinct short contents. Show the folder in List view sorted by Name.

- Steps to Reproduce:

  1. Select bbb.txt, press Ctrl+C then Ctrl+V in the same folder, and wait for bbb (copy).txt to be highlighted between bbb.txt and ccc.txt.
  2. Without clicking again, press Down once and record the highlighted row.
  3. As a control, click bbb (copy).txt with the mouse, press Down once and record the highlighted row.

- Expected Behavior:

  The first Down should navigate from the visibly highlighted duplicate to the next row, ccc.txt, just as it does after manually selecting that duplicate.

- Basis for Expected Behavior:

  Issue #2707 describes the highlighted duplicate and stale source-relative arrow position; another user confirms the behavior. The fixed GUI's mouse-selected copy control establishes that Down from the copy normally selects ccc.txt.

- Actual Behavior:

  At 14:21:13 UTC, Ctrl+V created bbb (copy).txt and Nemo highlighted it. The first Down left that copy highlighted. After a mouse click on the same copy, Down selected ccc.txt. The clipboard URI before paste pointed to the selected bbb.txt. At 14:23:19 UTC a second fixture, aaa.txt, again left its new highlighted copy unchanged on the first Down after paste.

- Affected Workflow and User Impact:

  Immediately after duplicating in List view, keyboard navigation can operate from the stale source position instead of the visible selection. Users may have to click again and can act on a different file than the highlighted state suggests.

- Reproducibility:
  Reproduced

### BUG-025: Keyboard context menu follows the parked pointer horizontally

- Environment and Preconditions:

  Use fixed Nemo 6.8.3 at commit 390db04056b9add0638378af7af9498ce805996f on an English 1920x1080 Xorg desktop. Open a local folder in List view and select a child folder near the left edge of the file pane. The selected filename in this test was EmptyFolder near screen x=310,y=252.

- Steps to Reproduce:

  1. Move the pointer far right, for example x=1700,y=750, without changing the keyboard selection. Press Shift+F10 or the Menu key and observe where the selected folder's context menu opens.
  2. Dismiss the menu, park the pointer near x=500,y=800 without changing selection, press Menu and compare the horizontal position.
  3. As a control, right-click the selected folder itself and compare the menu position and content.

- Expected Behavior:

  A keyboard-invoked context menu for a selected file should appear beside the selected file, regardless of where the inactive mouse pointer was last parked.

- Basis for Expected Behavior:

  Issue #2936 states that Menu/Shift+F10 should use the selected item rather than the pointer, and a later user reports persistence in Nemo 6.0.2. In the fixed GUI, the mouse right-click control opens the same selected-folder menu next to its filename. The keyboard menu's target content is correct, so this report isolates placement rather than dispatch.

- Actual Behavior:

  At 14:29:26 UTC, with EmptyFolder selected near x=310 and pointer at x=1700, both Shift+F10 and Menu opened its menu around x=1428. At 14:30:11 UTC, with the same selection but pointer at x=500, Menu opened around x=499. A right-click at the filename opened the menu around x=310. The keyboard menu remained vertically near the selected row; only horizontal dependence on pointer position is claimed.

- Affected Workflow and User Impact:

  Users navigating by keyboard can see commands appear far from the selected item, especially in wide windows, making the menu harder to find and the selected-file context less clear.

- Reproducibility:
  Reproduced

### BUG-026: Keyboard selection leaves a truncated icon filename until pointer hover

- Environment and Preconditions:

  Use fixed Nemo 6.8.3 at commit 390db04056b9add0638378af7af9498ce805996f on an English Xorg desktop. Open a local folder with several long filenames in Icon view. Use an approximately 800x600 Nemo window with labels below icons so the first filename is visibly ellipsized.

- Steps to Reproduce:

  1. Place a file named a-consectetur-adipiscing-elit-sed-do-eiusmod.txt in the folder along with enough other files to keep the icon grid narrow; move the pointer away from it.
  2. Focus the file view and press Home to select that first file by keyboard. Inspect its selected label before moving the pointer onto it.
  3. Move the pointer over the same selected file and compare the label with the keyboard-only state.

- Expected Behavior:

  Keyboard focus or selection should disclose the same complete filename that pointer hover can disclose, so the selected file can be identified without a mouse.

- Basis for Expected Behavior:

  Issue #2975 specifically contrasts ellipsized keyboard selection with full-name mouse hover. In the fixed GUI, the hover control proves the same icon label has an expansion path and enough room to reveal the full suffix; the keyboard-only selected state does not use it.

- Actual Behavior:

  At 15:23:10 UTC, Home selected the first file, but its orange label still ended in `sed-do-eiusm...`. The pointer was then moved over that same selected file without changing selection; the label expanded and showed the complete `eiusmod.txt` ending. The bottom status area contained the full filename but was itself narrow and did not make the in-grid label expand.

- Affected Workflow and User Impact:

  Keyboard users inspecting long, similarly prefixed files cannot see the selected item's distinguishing suffix in the icon grid, while pointer users can reveal it immediately.

- Reproducibility:
  Reproduced

### BUG-027: Emblem grows over a folder icon at high Icon-view zoom

- Environment and Preconditions:

  Use fixed Nemo 6.8.3 at commit 390db04056b9add0638378af7af9498ce805996f on an English Xorg desktop with the Adwaita icon theme. Create two local empty folders and give only the first a standard `emblem-important` emblem, for example `gio set -t stringv a-emblem metadata::emblems emblem-important`.

- Steps to Reproduce:

  1. Open the parent folder in Nemo Icon view at normal zoom; place the emblem folder beside the plain control folder.
  2. Observe the emblem's size and the visible base folder icon at normal zoom.
  3. Increase Icon-view zoom five steps with Ctrl+Plus and compare both folders at the same high zoom.

- Expected Behavior:

  The emblem should remain a compact corner indicator at high zoom so it does not obscure a substantial part of the folder icon.

- Basis for Expected Behavior:

  Issue #3799 reports that enlarged emblems obstruct icons and thumbnails. In its complete discussion, maintainer mtwebster acknowledges that GTK's proportional emblem drawing can cover a large portion at higher zoom and says the next implementation should improve sizing; PR #3800 describes that change. The fixed GUI's plain folder provides a same-zoom visibility control. No exact pixel cap is asserted as a fixed-version contract.

- Actual Behavior:

  At 16:02:53 UTC, the standard red important emblem appeared on the lower-right of the folder at normal zoom. After five Ctrl+Plus steps, it grew to approximately 110 pixels and covered a large lower-right portion of the roughly 225-pixel folder icon; the neighboring plain folder remained unobstructed at the same zoom.

- Affected Workflow and User Impact:

  Users enlarge icons to inspect folders or media; the enlarged status emblem hides much of the item it is supposed to annotate.

- Reproducibility:
  Reproduced

### BUG-028: A deleted saved tab prevents a new untargeted Nemo window from opening

- Environment and Preconditions:

  Use the fixed Nemo 6.8.3 build at commit 390db04056b9add0638378af7af9498ce805996f on Ubuntu 22.04.3/Xorg. Leave one ordinary Nemo window open. Enable Preferences > Behavior > Restore last window tabs on startup. Use a disposable local directory in a separate single-tab Nemo window.

- Steps to Reproduce:

  1. Open a second Nemo window, navigate its only tab to a disposable directory such as /home/qa/work/sys021-case3807/missing, then close that window while leaving the first Nemo window open. Confirm the saved tab URI points to that directory.
  2. Delete the closed window's empty directory with another process. Invoke the fixed Nemo executable with no location argument under its frozen launch environment, for example from a terminal, to request a new default window.
  3. Acknowledge the missing-path error and inspect whether the requested new Nemo window remains. As a control, repeat the same no-target launch with that saved directory present.

- Expected Behavior:

  The missing-path error may be shown, but the requested new window should remain open at a surviving location such as Home, or the stale tab should be discarded. A missing saved directory should not make a no-target window request disappear.

- Basis for Expected Behavior:

  Issue #3807's later discussion narrows the failure to the two-window case; its maintainer says the popup itself is expected and reports that a one-window case falls back to Home. The fixed source has a no-explicit-location fallback to Home when restoration fails. In the fixed GUI, the same saved URI with the directory present opened a new window normally.

- Actual Behavior:

  At 17:10:09 UTC, the closed second window had saved file:///home/qa/work/sys021-case3807/missing. After that directory was removed, a no-argument launch produced a new untitled window with a modal Could not find .../missing error. After OK, that new window was absent from the visible window list; the older Nemo window and PID 135874 survived. At 17:12:09 UTC, restoring the same directory and saved URI let the identical launch open a new window titled missing without that error.

- Affected Workflow and User Impact:

  A user with another Nemo window open cannot obtain a fresh default file browser after a remembered directory is removed; specifying a valid location or changing the saved state is needed. This observation is loss of the requested window, not a process crash or an endless loop.

- Reproducibility:
  Reproduced

### BUG-029: Undo after Duplicate during a conflicting move leaves the source files renamed

- Environment and Preconditions:

  Fixed Nemo 6.8.3 on the Ubuntu 22.04/Xorg VM. Two writable folders, dir_1 and dir_2, each contain file_1, file_2, and file_3; corresponding files have different contents.

- Steps to Reproduce:

  1. Select all three files in dir_2 and press Ctrl+X.
  2. Open dir_1 and press Ctrl+V. In the conflict dialog choose Duplicate and Apply this action to all files.
  3. After the three copies appear in dir_1, press Ctrl+Z and inspect dir_2 filenames.

- Expected Behavior:

  Undo should restore the moved files to dir_2 under their original names, file_1 through file_3; it must reverse the duplicate-name adjustment as well as the move.

- Basis for Expected Behavior:

  Nemo presents Undo as reversing the completed file operation. The conflict dialog's Duplicate choice renames moved files only to coexist with names in dir_1; those collisions do not exist in dir_2. Issue #3157 describes this exact move, Duplicate, Undo sequence, and the target's three original filenames provide the control.

- Actual Behavior:

  At 03:59 UTC, the move left original files and file_1 (copy) through file_3 (copy) in dir_1, with dir_2 empty. Ctrl+Z returned the moved files to dir_2, but they were still named file_1 (copy) through file_3 (copy); their original names were absent. Nemo remained open.

- Affected Workflow and User Impact:

  Undo changes three source filenames instead of restoring the prior folder state. Follow-on references to the original names fail even though file contents survive.

- Reproducibility:
  Consistently reproducible

### BUG-030: Returning from Open containing folder loses the search query and results

- Environment and Preconditions:

  Fixed Nemo 6.8.3 in a normal Xorg window. A local parent folder has child/needle-file.txt; the search query is needle and returns that file.

- Steps to Reproduce:

  1. Search the parent folder for needle and confirm the one result.
  2. Right-click needle-file.txt and select Open containing folder.
  3. Press Alt+Left to return to the prior Search location.

- Expected Behavior:

  Back navigation should restore the prior Search location with its needle query and matching result.

- Basis for Expected Behavior:

  Nemo's Back command returns to the previous location. Issue #3105 specifies this same Search to Open containing folder to Back route and reports loss of the prior result. The target session showed the query and its one result immediately before leaving Search.

- Actual Behavior:

  At 04:08 UTC, Alt+Left returned to a Search page with an empty query, zero results, No files found, and Not supported in this location. The previous needle result was gone. The containing folder had displayed needle-file.txt correctly before Back.

- Affected Workflow and User Impact:

  Navigating out of a search and back loses the active search state; users must re-enter the query to continue examining results.

- Reproducibility:
  Consistently reproducible

### BUG-031: Ctrl+Z does not undo text in Nemo's inline filename editor

- Environment and Preconditions:
  Open fixed Nemo on a local writable directory containing dir1 and dir2. Select dir1 in the icon view. The desktop is Xorg.

- Steps to Reproduce:

  1. Create a new disposable local directory with two empty subdirectories named dir1 and dir2, and open it with /opt/swe-gui/bin/nemo in Icon view. No prebuilt input file is required.
  2. Select dir1 and press F2; confirm that its inline filename entry is focused with dir1 selected.
  3. Replace the entry text with changed1 without pressing Enter.
  4. Press Ctrl+Z in the focused entry, inspect the text, then press Escape and inspect on-disk names. As a control outside edit mode, rename dir1 to dir3, press Enter, then Ctrl+Z.

- Expected Behavior:
  Ctrl+Z in the focused filename entry should undo the uncommitted text edit, restoring dir1 without affecting another file operation.

- Basis for Expected Behavior:
  The saved issue #621 specifically describes Ctrl+Z while editing a filename and expects the name edit to be undone. Ctrl+Z is the conventional text-undo shortcut; the same Nemo session successfully undid a committed rename outside the editor.

- Actual Behavior:
  At 05:57:53 UTC, the focused inline entry contained changed1 before Ctrl+Z and still contained changed1 afterward; the two decisive screenshots are byte-identical. Escape canceled the pending rename, leaving dir1 and dir2 intact. In the earlier control, a committed dir1-to-dir3 rename was restored to dir1 by Ctrl+Z. The old issue's further claim that another folder is renamed was not observed in this target sequence.

- Affected Workflow and User Impact:
  A user revising a filename cannot undo typed text with the usual shortcut inside Nemo's rename field and must manually restore it or cancel the whole rename. This test observed no on-disk name or content loss.

- Reproducibility:
  Consistently reproducible
