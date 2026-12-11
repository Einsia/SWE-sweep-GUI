# Bug QA Report

## Basic Information

- Software Under Test: FSearch
- Software Version: FSearch 0.3, pinned source commit 4ac34625b921187e685a9da3dcb0a67e8b3cbe08; installed build.
- Shared Test Environment: Ubuntu 22.04 x86_64, Linux 5.15.0-100-generic, GNOME Xorg 1920x1080, en_US.UTF-8. Guest system timezone sampled as Asia/Hong_Kong with local UTC+08:00; GNOME session TZ was unset, so its effective named zone is unknown. Probe commands used TZ=UTC. GTK 3.24.33, GLib 2.72.4, SQLite 3.37.2, PCRE2 10.39.

## Bug List

### BUG-001: Minimize preference reverts to Nothing after saving

- Environment and Preconditions:
  FSearch 0.3 main window and its real Preferences > Interface dialog were open under the task's user profile; Behaviour after successfully opening a file initially displayed Nothing.

- Steps to Reproduce:
  1. Opened the Behaviour combo, selected Minimize, clicked OK, and immediately reopened Preferences > Interface; inspected the combo and the saved fsearch.conf setting.

- Expected Behavior:
  Minimize should remain selected after OK and immediate reopening; a preference command should save the user's chosen value.

- Basis for Expected Behavior:
  Preferences > Interface presents Minimize as a selectable Behaviour after successfully opening a file value and has an OK save command. A saved choice should be restored on reopening.

- Actual Behavior:
  The combo displayed Nothing on reopening and the saved preference file contained action_after_file_open=0, so the selected Minimize value was not saved. The source-predicted Close value was not observed. Normal control: Deliberately selected Nothing, clicked OK and reopened Preferences; Nothing remained selected. The dialog and save/reopen path worked for that value.

- Affected Workflow and User Impact:
  The user cannot retain the tested Minimize action after opening a file through this preference dialog; the observed fallback was Nothing, so no Close behavior is claimed.

- Reproducibility:
  Consistently reproducible

### BUG-002: New Window menu and Ctrl+N leave only one search window

- Environment and Preconditions:
  One real FSearch 0.3 main window (PID 13791) was open on Xorg; its sample index returned notes.txt.

- Steps to Reproduce:
  1. Invoked the real File > New Window GTK menu item through AT-SPI, then focused the main window and pressed Ctrl+N; counted FSearch windows after each action.

- Expected Behavior:
  File > New Window or Ctrl+N should open a second main window, as the visible command names and the supported --new-window action indicate.

- Basis for Expected Behavior:
  The installed GUI exposes File > New Window and Ctrl+N; the same build's --new-window option demonstrates that a second main window can be created.

- Actual Behavior:
  The FSearch window count stayed one after the menu action and after Ctrl+N; the original window remained visible and responsive. Normal control: Invoking the same installed binary with --new-window in the same desktop session created a second FSearch window (0x006022db) alongside the original (0x00600007).

- Affected Workflow and User Impact:
  The tested in-window commands could not open a second search window; the supported CLI action provided a workaround in this session.

- Reproducibility:
  Consistently reproducible

### BUG-003: First single click on second result opens the previously selected file

- Environment and Preconditions:
  The real FSearch 0.3 GUI indexed click-one.txt and click-two.txt in the task fixture. Single-click opening was enabled. Searching for click showed both rows with click-one.txt automatically selected.

- Steps to Reproduce:
  1. Clicked the click-two.txt filename row once at desktop coordinate (210,329), after searching click and before selecting that row in any other way.

- Expected Behavior:
  A single click on the second result should open click-two.txt, the file under the pointer.

- Basis for Expected Behavior:
  The visible Single click to open option promises an open action on the clicked result; the selected row and the file under the pointer should agree.

- Actual Behavior:
  FSearch highlighted click-two.txt, but gedit opened click-one.txt with its content 'file one'. The window trace identifies the opened path as click-one.txt. Normal control: After closing gedit, a second single click on the now-selected click-two.txt row opened click-two.txt in gedit with 'file two'. Thus the second file was present and its handler worked.

- Affected Workflow and User Impact:
  The initial single-click can launch the previously selected file instead of the file the user clicked.

- Reproducibility:
  Consistently reproducible

### BUG-004: Overlapping included roots duplicate the same search result

- Environment and Preconditions:
  The real FSearch Preferences > Database dialog initially had only the task fixture included, with a known file at fixture/overlap-child/overlap-target.txt. The one-root control showed one result for overlap-target.

- Steps to Reproduce:
  1. Added fixture/overlap-child as a second active included root in Preferences, clicked OK, invoked FSearch's Update Database menu item, and searched overlap-target.txt in the main window.

- Expected Behavior:
  A file with one absolute path appears once even when included roots overlap; the one-root control and filesystem identity establish the expected count.

- Basis for Expected Behavior:
  The included parent and child refer to the same one absolute file path. A search result count for paths should not count the same path twice because two configured roots overlap.

- Actual Behavior:
  The search view displayed two rows named overlap-target.txt, each 16 bytes, and a 2 Items count. The configuration trace shows both parent and child roots active; both rows correspond to the same fixture path. Normal control: Before adding the child root, the same search showed a single row; the fixture path exists only once on disk.

- Affected Workflow and User Impact:
  A user searching an item below overlapping included directories sees a duplicate result and cannot treat the result count as a count of distinct paths.

- Reproducibility:
  Consistently reproducible

### BUG-005: Clicking Add while editing an Exclude pattern discards the typed value

- Environment and Preconditions:
  FSearch 0.3, pinned source commit 4ac34625b921187e685a9da3dcb0a67e8b3cbe08, on Ubuntu 22.04/Xorg. Preferences > Database > Exclude initially contained no rows. The bottom Add (+) button and editable Pattern column were visible.

- Steps to Reproduce:
  1. Open Edit > Preferences > Database > Exclude and click the bottom Add (+) button to create a blank row.
  2. Double-click the blank Pattern cell and type .git; while .git is still visible in the inline editor, click the same Add button without pressing Enter.
  3. Inspect both rows, click OK, reopen Preferences > Database > Exclude, and inspect the saved fsearch.conf pattern keys.

- Expected Behavior:
  Clicking Add should preserve the value already visible in the Pattern editor, or require an explicit commit before adding another row. The typed .git exclusion should not disappear without warning.

- Basis for Expected Behavior:
  The Exclude table exposes an editable Pattern cell and an Add command. The same GUI accepts and saves .git when Enter commits that cell before Add; clicking Add is not a delete command for the current edit.

- Actual Behavior:
  Clicking Add while .git was still in the inline editor left two rows with empty Pattern cells. After OK and reopening, the Exclude list was empty and fsearch.conf had no exclude pattern key. Normal control: typing .git into the same cell, pressing Enter, and then clicking Add retained the .git row; the saved config contained exclude_1_pattern=.git.

- Affected Workflow and User Impact:
  Users who type a pattern and immediately use Add lose the intended exclusion, so it is not configured after saving. Pressing Enter before Add worked in this test.

- Reproducibility:
  Consistently reproducible

### BUG-006: Grouped OR size condition drops preceding search filters

- Environment and Preconditions:
  Pinned FSearch 0.3 (commit 4ac34625b921187e685a9da3dcb0a67e8b3cbe08) on Ubuntu 22.04/Xorg. The indexed parent P is a user-writable fixture directory containing 2 KiB octo-track.m3u, invoice-list.m3u and unrelated.txt. Other indexed files exist outside P; the All filter is selected.

- Steps to Reproduce:
  1. Search parent:P to confirm its three direct children.
  2. Search parent:P file:(octo OR invoice) ext:m3u, then append size:1kb..20mb and observe the same two .m3u results.
  3. Compare parent:P file:(octo OR invoice) ext:m3u (size:>1kb AND size:<20mb) with the same expression using OR instead of AND in the final parentheses.

- Expected Behavior:
  The final grouped size expression should remain ANDed with the preceding parent, filename and extension terms. The OR variant should still return only the two matching .m3u files.

- Basis for Expected Behavior:
  The fixed build's search help defines a space as AND, OR as a union of its two terms, and parentheses as grouping. Both 2 KiB files satisfy either size side, while parent:P, file:(octo OR invoice) and ext:m3u independently restrict the result set; the range and grouped AND controls show those filters work.

- Actual Behavior:
  Parent alone returned three files; the base, range and grouped AND queries each returned two matching .m3u files. The grouped OR query returned 36 indexed items, including directories, .txt files and files outside P.

- Affected Workflow and User Impact:
  A user combining a folder, name and extension filter with a grouped OR size condition receives unrelated results, so a narrow file search can become unusable.

- Reproducibility:
  Consistently reproducible

### BUG-007: Double-clicking the blank part of a result row does not open its file

- Environment and Preconditions:
  Fixed FSearch 0.3 on the Ubuntu 22.04/Xorg desktop indexed /home/qa/work/s-sample/alpha-one.txt. Single-click opening was disabled; the result row had a visible blank area right of its populated cells.

- Steps to Reproduce:
  1. Search for alpha-one.txt and double-click its filename cell; confirm gedit opens the file, then close gedit.
  2. Double-click the blank area of the same selected result row at screen coordinate (932,380) and wait five seconds.

- Expected Behavior:
  Activating any visible part of the same result row should open the file represented by that row.

- Basis for Expected Behavior:
  The blank area remains inside the row's selectable hit region; the filename-cell control on the same row opens the exact indexed file. A later targeted FSearch repair explicitly says clicks right of the last column must still activate the row.

- Actual Behavior:
  The filename-cell control opened alpha-one.txt in gedit with its content visible. The blank-area double-click left the row selected in FSearch; no editor or other file window appeared during the five-second observation, and FSearch remained responsive.

- Affected Workflow and User Impact:
  A user double-clicking the empty part of a wide result row cannot open the selected file in this tested layout, despite the same row opening from its filename cell.

- Reproducibility:
  Consistently reproducible

### BUG-008: Bulk deletion errors extend below the screen without a reachable dialog button

- Environment and Preconditions:
  Fixed FSearch 0.3 on a 1920x1080 Ubuntu 22.04/Xorg desktop indexed 100 disposable s42-item text files. The files were moved outside the indexed root without a rescan, leaving 100 stale results.

- Steps to Reproduce:
  1. Search s42-item, select the result list until its status shows 100/100, and press Delete.
  2. Confirm the 100-file trash prompt and inspect the resulting error dialog and its screen bounds.

- Expected Behavior:
  The error details should remain scrollable or constrained to the display so the user can reach the dismissal control.

- Basis for Expected Behavior:
  The error dialog is a modal response to the app's Delete command. Its OK control must remain reachable to finish that command; a one-file stale-result control displayed a normal-sized error prompt with visible OK.

- Actual Behavior:
  The aggregate error dialog measured 667x3565 at screen y=34 on the 1920x1080 desktop. Its repeated missing-file messages ran beyond the bottom edge and the dismissal control was not visible. The one-file control produced a 449x165 prompt with reachable OK.

- Affected Workflow and User Impact:
  After deleting many stale results, users cannot reach the modal dialog's normal dismissal button on the tested desktop; the error list also cannot be reviewed through an apparent scrollbar.

- Reproducibility:
  Consistently reproducible

### BUG-009: Open Folder gives no feedback for a file on an unmounted indexed volume

- Environment and Preconditions:
  Fixed FSearch 0.3 on Ubuntu 22.04/Xorg indexed s49-document.txt on a disposable ext4 loopback volume mounted at /home/qa/work/s-sample/s49-mounted. File monitoring was disabled and the indexed result remained visible after a clean unmount.

- Steps to Reproduce:
  1. Unmount the disposable volume without updating the FSearch index; search s49-document and invoke File > Open Folder for its still-listed result.
  2. Observe the desktop, then remount the same image and invoke the same command for the same result as a control.

- Expected Behavior:
  When the containing folder is unavailable, Open Folder should report that navigation failed rather than silently leaving the user in the search window.

- Basis for Expected Behavior:
  The visible Open Folder command requests navigation to the result's containing directory. The remount control demonstrates the command and file manager work for that same result when its directory exists; a failed user command requires visible feedback.

- Actual Behavior:
  While the volume was unmounted, the Open Folder action created no new file-manager window and displayed no visible error. After remounting the same volume, the same action opened s49-mounted in the file manager with s49-document.txt visible.

- Affected Workflow and User Impact:
  For an indexed file on a disconnected or unmounted volume, users get no indication why Open Folder failed and cannot distinguish the unavailable folder from an ignored command.

- Reproducibility:
  Consistently reproducible

### BUG-010: Existing result windows keep stale icons after a desktop display or theme change

- Environment and Preconditions:
  Fixed FSearch 0.3 with indexed local files. For the theme check, the GNOME Xorg desktop switched from Adwaita to HighContrast with beta-image.png and two text results visible. For the display check, the same guest hosted a nested GNOME Wayland desktop reporting two outputs with scale factors 2 and 1; FSearch used Breeze Dark and displayed two indexed results, including a folder, on the left output.

- Steps to Reproduce:
  1. With results visible, switch the desktop icon theme to HighContrast and compare the existing FSearch window with a fresh window showing the same beta results.
  2. Separately, move the same Breeze Dark FSearch result window from the nested desktop's left output to its right output, then compare its folder icon with a fresh same-target FSearch window on the right.

- Expected Behavior:
  An existing result window should update its displayed icons to match the active destination theme or output, as a fresh FSearch result window does under the same current desktop state.

- Basis for Expected Behavior:
  The desktop theme and output are current rendering conditions, and a new FSearch window in each target state shows the same files with current icons. The saved post-pin repair descriptions separately identify icon refresh after theme change and wrong icon size when the scale factor changes.

- Actual Behavior:
  After the theme switch, the existing window kept its Adwaita orange image and white text icons while the fresh window showed HighContrast black-outline icons for the same results. After the left-to-right move, the existing folder icon appeared enlarged on the right compared with the left view and with a fresh same-target window on the right, whose folder icon was smaller.

- Affected Workflow and User Impact:
  An already open search view can show icons inconsistent with its current desktop rendering state; reopening a window corrects the tested visual mismatch.

- Reproducibility:
  Consistently reproducible
