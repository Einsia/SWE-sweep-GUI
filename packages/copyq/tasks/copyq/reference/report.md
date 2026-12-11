# Bug QA Report

## Basic Information

- Software Under Test: CopyQ
- Software Version: 13.0.0; pinned commit 6c30e5cafdee7d1bae0c6a1b0d7f9bf90da89fcc
- Shared Test Environment: Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic x86_64, GNOME on Xorg at 1920 x 1080; Qt 5.15.3, SQLite 3.37.2, en_US.UTF-8 command locale. Guest system timezone Asia/Hong_Kong (+08:00) was sampled after logout. The verification command wrapper used TZ=UTC.

## Bug List

### BUG-001: FakeVim inserts literal keys instead of an X11 Compose character in the item editor

- Environment and Preconditions: CopyQ 13.0.0 at pinned commit 6c30e5cafdee7d1bae0c6a1b0d7f9bf90da89fcc on Ubuntu Xorg, with FakeVim enabled. A QA-COMPOSE text item was edited using the X11 sequence Multi_key, apostrophe, e.

- Steps to Reproduce:
  1. Open the QA-COMPOSE item with F2, select its text, send Multi_key, apostrophe, e through X11 keyboard input, save with F2, and read the saved item text.
  2. For the gedit control, send the Compose sequence and inspect clipboard readback.
  3. For the separate CopyQ control, disable FakeVim in Items preferences and verify its saved configuration is false. Reopen QA-COMPOSE, select its text, send the same Compose sequence, save and read the item.
  4. Restore FakeVim after the comparison; the saved follow-up trace records configuration true.

- Expected Behavior: The tested Compose sequence inserts and saves the single character U+00E9 in the item editor.

- Basis for Expected Behavior: The X11 Compose sequence Multi_key, apostrophe, e represents U+00E9. The saved FakeVim-disabled CopyQ control records that exact sequence and a saved U+00E9 item readback; the separate gedit control also recorded U+00E9 in clipboard readback.

- Actual Behavior: The initial target's saved QA-COMPOSE item readback was literal apostrophe followed by e. The gedit clipboard readback was a leading space followed by U+00E9. In the separate 16:44:48-16:44:51 UTC control, the log recorded itemfakevim enabled=false and a saved CopyQ item readback of U+00E9; its screenshot also shows U+00E9 in the CopyQ editor.

- Affected Workflow and User Impact: Users editing a clipboard item with FakeVim enabled cannot enter the intended accented character through this Compose sequence.

- Reproducibility: Consistently reproducible

### BUG-002: Simple items mode hides a tagged PNG item's thumbnail

- Environment and Preconditions: CopyQ 13.0.0 history contained two PNG items at rows 1 and 2. Row 1 had the QA-RED tag; row 2 was untagged. The internal editor was closed so the desktop history list was visible.

- Steps to Reproduce:
  1. View the selected tagged PNG item in the full history list.
  2. Set show_simple_items=true through CopyQ's supported config command and view the same desktop history list.
  3. Compare the tagged row with the adjacent untagged PNG row; restore show_simple_items=false afterward.

- Expected Behavior: The tagged PNG item retains a visible thumbnail in the simple history list.

- Basis for Expected Behavior: The same tagged item displayed its thumbnail in full mode, and the adjacent untagged PNG retained a thumbnail in simple mode.

- Actual Behavior: In full mode, the tagged PNG thumbnail was visible. In simple mode, row 1 showed only its selected strip and QA-RED label, with no thumbnail; untagged PNG row 2 still showed a small thumbnail.

- Affected Workflow and User Impact: A tagged image cannot be visually identified by its preview in the simple history list.

- Reproducibility: Consistently reproducible

### BUG-003: New script dialog clips its label and field at the default size

- Environment and Preconditions: CopyQ 13.0.0 on Ubuntu 22.04.3 Xorg at 1920x1080. A script dialog with a fresh title, one 166-character label and a Name field had no saved geometry or explicit width and height.

- Steps to Reproduce:
  1. Run dialog('.title','QA-DIALOG-REPRO-DEFAULT','.label','A long label for a CopyQ script dialog that requires enough horizontal space to read its entire value without clipping or horizontal scrolling: abcdefghijklmnopqrstuvwxyz 0123456789','Name','example') through CopyQ eval.
  2. Inspect the initially opened dialog before manually resizing or scrolling.
  3. For a same-content control, invoke the call again with .width=1200 and .height=240 under a fresh title.

- Expected Behavior: The initial dialog fits the label and Name field without immediate horizontal scrolling, within the available desktop width.

- Basis for Expected Behavior: The dialog() call requests a visible label and Name field. The same label and field fit within the available desktop when explicit dimensions are supplied, so their initial clipping in the default-size dialog is not caused by unavailable screen space.

- Actual Behavior: The default dialog opened at 188x120 pixels; only the start of the label and part of the Name field were visible, with a horizontal scrollbar. The explicit-size control opened at 1600x320 pixels and displayed both completely without horizontal scrolling.

- Affected Workflow and User Impact: Users opening a new CopyQ script form must resize or scroll before reading its label and field.

- Reproducibility: Consistently reproducible

### BUG-004: A deleted tab's icon returns when a tab with the same name is recreated

- Environment and Preconditions: CopyQ 13.0.0 on Ubuntu 22.04.3 Xorg in the isolated QA-TAB-PERSIST session. QA-KEEP, QA-OLD-1 and QA-OLD-2 were created through CopyQ's tab command and given edit, copy and paste icons respectively through tabIcon().

- Steps to Reproduce:
  1. Exit and restart CopyQ after creating those three tabs, so their icon settings are saved.
  2. Run removetab QA-OLD-1 and removetab QA-OLD-2; add QA-NEW without setting an icon, then exit and restart CopyQ again.
  3. Add QA-OLD-1 without setting an icon. Compare eval tabIcon('QA-OLD-1') with eval tabIcon('QA-NEW') and inspect the saved [Tabs] settings array.

- Expected Behavior: A removed tab's saved icon is cleared. A new tab created with that name and no chosen icon uses the default empty icon, like QA-NEW.

- Basis for Expected Behavior: The removetab command removes the named tab from CopyQ's active tab list. In the saved same-session control, QA-NEW was created without assigning an icon and tabIcon('QA-NEW') returned an empty value before and after restart. Recreating another removed name without assigning an icon should follow that same default behavior.

- Actual Behavior: After deletion the active list contained only &clipboard, QA-KEEP and QA-NEW, yet the saved [Tabs] array still held QA-OLD-1/copy and QA-OLD-2/paste at size=3. After restart, newly recreated QA-OLD-1 returned copy from tabIcon() even though no icon was assigned; QA-NEW returned empty.

- Affected Workflow and User Impact: A user who deletes a customized tab and later reuses its name sees an old icon unexpectedly restored; deleted tab settings persist in the profile.

- Reproducibility: Consistently reproducible

### BUG-005: ItemSync accepts an item that disappears after a sync-file write failure

- Environment and Preconditions: CopyQ 13.0.0 at pinned commit 6c30e5cafdee7d1bae0c6a1b0d7f9bf90da89fcc on Ubuntu Xorg. The real ItemSync plugin backed tab QA-FS-SYNC with /home/qa/work/qa-fs-sync. A writable control item had persisted as one file before the target; the target directory was temporarily mode 500 for the add action.

- Steps to Reproduce:
  1. In an isolated CopyQ session, configure the ItemSync-backed QA-FS-SYNC tab and add a control item while its sync directory is writable; confirm the item and its file exist.
  2. Set the sync directory mode to 500, run `copyq -s QA-FS-SYNC tab QA-FS-SYNC add FS-WRITE-FAIL`, and record the command result, tab count and backing-file count.
  3. Restore directory mode 700, read the new item, then exit and restart the same CopyQ server and inspect the tab count and item list.

- Expected Behavior: A failed sync-file write does not report a successfully retained item that silently disappears after restart; CopyQ should keep model and persisted data consistent or report the failure.

- Basis for Expected Behavior: The writable control produced a backing file and survived a restart. A synchronized item shown as successfully added and readable in the current session should either be persisted or rejected when its backing file cannot be written.

- Actual Behavior: The target add returned exit code 0 and raised the tab count from 1 to 2; FS-WRITE-FAIL was readable immediately. Only the pre-existing 4112-byte control file was present in the sync directory. After the server restart the tab count returned to 1 and FS-WRITE-FAIL was absent.

- Affected Workflow and User Impact: An item can appear safely added to a synchronized tab and then be lost on restart when the sync directory rejects a write.

- Reproducibility: Consistently reproducible

### BUG-006: Commands dialog remains unavailable for over 30 seconds with thousands of tab icons

- Environment and Preconditions: CopyQ 13.0.0 at the fixed pin on Ubuntu Xorg in an isolated QA-FS-ICON profile. The session had 3001 real tabs, with icon-tab assigned to 3000 named tabs; the first and last icon readbacks matched. A separate 3001-tab condition without those assigned icons and smaller 101/501-tab conditions provided GUI controls.

- Steps to Reproduce:
  1. Create 3000 named tabs in an isolated CopyQ profile, assign icon-tab to each through the supported tabIcon() interface, and verify the first and last icon values.
  2. Open the real Commands dialog from the CopyQ window and watch the window list for 30 seconds; inspect the CopyQ process at 41 seconds.
  3. Repeat the Commands-dialog action with 3001 tabs lacking the assigned icons, and with 101 and 501 tabs, recording the time until the dialog appears.

- Expected Behavior: The Commands dialog becomes available without a tens-of-seconds UI stall when tab icon settings are present; the same tab count without assigned icons opens promptly.

- Basis for Expected Behavior: The real same-size no-icon control opened the Commands dialog in about one second, and the 101/501-tab controls also opened promptly. Assigned icons should not make the same dialog action unusable for tens of seconds.

- Actual Behavior: With 3000 assigned icons, no Commands window was present within 30 seconds. At 41 seconds the CopyQ service was still running and the client was still waiting. The no-icon 3001-tab condition and smaller controls showed the Commands dialog in about one second.

- Affected Workflow and User Impact: Users with a large icon-customized tab collection cannot promptly open the Commands dialog for routine editing.

- Reproducibility: Consistently reproducible

### BUG-007: A fresh profile defaults to a missing gedit command and Ctrl+E fails

- Environment and Preconditions:
  CopyQ 13.0.0 at 6c30e5c on Ubuntu/Xorg. New QA-FS-EDITOR profile; PATH contains a working gnome-text-editor symlink and the packaged app binaries, but no gedit. The runtime needs a working /usr/bin/gnome-text-editor.

- Steps to Reproduce:

  1. Use a new QA-FS-EDITOR profile on the Xorg desktop. A working /usr/bin/gnome-text-editor must exist first (observed in the package default-image guest; the app installer itself does not add it). Create a new /home/qa/work/qa-edit-path directory and put a symlink named gnome-text-editor to /usr/bin/gnome-text-editor in it. Start /opt/swe-gui/apps/copyq/bin/copyq -s QA-FS-EDITOR --start-server tab under PATH=/home/qa/work/qa-edit-path:/opt/swe-gui/apps/copyq/bin. Inspect the editor with the same PATH and executable using -s QA-FS-EDITOR config editor. This intentionally restricted PATH includes no gedit.
  2. Using the same isolated profile, add a plain text item with -s QA-FS-EDITOR add EDITOR-TEST, show the window, select that item and press Ctrl+E. Inspect the session log and whether a real editor opens.
  3. Change only the configured editor via /opt/swe-gui/apps/copyq/bin/copyq -s QA-FS-EDITOR config editor "gnome-text-editor %1" and repeat Ctrl+E on the same item.

- Expected Behavior:
  The default external editing action should use an available editor or provide a usable configuration path instead of attempting an absent executable.

- Basis for Expected Behavior:
  The ordinary Ctrl+E action fails in a new profile, while the same action and item work after a single editor-command setting change.

- Actual Behavior:
  The new profile returned gedit --standalone -- %1. Ctrl+E opened no editor and logged execve: No such file or directory. With only the command changed to gnome-text-editor %1, the temporary item file opened in the real editor.

- Affected Workflow and User Impact:
  The default external editing workflow is unusable in this environment until the user manually changes the command.

- Reproducibility:
  Consistently reproducible

### BUG-008: Explicit Show leaves another application focused and CopyQ hides again

- Environment and Preconditions:
  Fixed CopyQ 13.0.0 QA-FS-FOCUS profile on Ubuntu/Xorg, one item; an external editor has focus. Close When Unfocused is enabled with 500 ms delay and 2000 ms extra delay. The runtime needs a working /usr/bin/gnome-text-editor.

- Steps to Reproduce:

  1. Start a new profile with /opt/swe-gui/apps/copyq/bin/copyq -s QA-FS-FOCUS --start-server tab. Use that executable/session for: add FOCUS-ITEM; config close_on_unfocus true; config close_on_unfocus_delay_ms 500; config close_on_unfocus_extra_delay_ms 2000. Open a real external editor on the same Xorg desktop and leave its window focused before the Show call.
  2. Call copyq show while the editor holds focus.
  3. Inspect CopyQ WM_STATE and the focused window immediately and at 100 and 600 ms, then after the combined delay.
  4. Disable only close_on_unfocus and perform the same Show action.

- Expected Behavior:
  An explicit request to show CopyQ should make its window available for interaction rather than leaving focus elsewhere and immediately invoking the unfocused-hide path.

- Basis for Expected Behavior:
  The same explicit Show activates and preserves the window when only the close-on-unfocus setting is disabled.

- Actual Behavior:
  With close_on_unfocus enabled CopyQ was Normal initially and at 100 and 600 ms while the editor remained focused; a later sample found it Withdrawn. A repeated Show did not leave it visible. With the setting disabled the same Show left CopyQ visible and focused.

- Affected Workflow and User Impact:
  The user-requested window becomes unavailable again before focus moves to it.

- Reproducibility:
  Consistently reproducible
