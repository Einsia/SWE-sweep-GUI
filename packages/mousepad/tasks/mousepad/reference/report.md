# Bug QA Report

## Basic Information

**Software Under Test:** Mousepad

**Software Version:** Mousepad 0.7.0-dev-a42ae98 (commit a42ae98d10a0d26bdaff6481ac143e32784445b7)

**Shared Test Environment:** Ubuntu 22.04.3 LTS (Jammy Jellyfish); kernel 5.15.0-100-generic; x86_64; GNOME Shell session on Xorg at :0, 1920x1080 at 60 Hz; locale en_US.UTF-8. Guest system zone Asia/Hong_Kong (+08:00); desktop session zone unknown, with observed clock offset +08:00; driver commands used TZ=UTC. GTK 3.24.33-1ubuntu2.2; GtkSourceView 4.8.3-1.

## Bug List

### BUG-001: A colon in a relative filename is treated as an unsupported location

**Verification Method:** `execution in the test virtual machine`

**Environment and Preconditions:**

In the working directory, readable file xfce4-session-box:0 contains COLON-NAME-CONTENT; a hyphen-named control file is also present.

**Steps to Reproduce:**

1. Launch the installed Mousepad executable with --disable-server xfce4-session-box:0 from that directory.
2. Inspect the dialog, then launch the same executable with xfce4-session-box-0 as a control.

**Expected Behavior:**

The existing colon-named local file should open as a relative filename.

**Basis for Expected Behavior:**

The file exists and is readable; the hyphen-named control follows the same relative-path launch route.

**Actual Behavior:**

Mousepad displayed 'Failed to open the document. The specified location is not supported.' The hyphen control opened and showed HYPHEN-NAME-CONTENT.

**Affected Workflow and User Impact:**

Opening a local file whose name contains a colon through a relative command-line argument fails.

**Reproducibility:**
  Consistently reproducible

### BUG-002: Regex Find crashes the editor on a long repeated-character line

**Verification Method:** `execution in the test virtual machine`

**Environment and Preconditions:**

A local UTF-8 file contains exactly 8,182 ASCII a characters with no newline. Regular expression is checked in Find and Replace. A 100-character file is used as a control.

**Steps to Reproduce:**

1. Open the 8,182-character file in the installed Mousepad build and press Ctrl+R.
2. Check Regular expression, enter (a)* in Search for, and click Find.
3. Repeat the same search and Find action on a 100-character a file as a control.

**Expected Behavior:**

Find should search the document or show a bounded error while keeping the editor open.

**Basis for Expected Behavior:**

The expression is valid and the same Find operation works on the short control; a document-length change should not terminate the editor.

**Actual Behavior:**

On the 8,182-character file, Mousepad and its Find dialog disappeared after Find; the launched process exited with SIGSEGV (-11). On the 100-character control, both windows remained open after the same action.

**Affected Workflow and User Impact:**

Searching a long repeated-character line can close the editor abruptly, risking unsaved edits.

**Reproducibility:**
  Consistently reproducible

### BUG-003: External log updates repeatedly reopen the modal reload prompt

**Verification Method:** `execution in the test virtual machine`

**Environment and Preconditions:**

Mousepad 0.7.0-dev-a42ae98 runs on Ubuntu 22.04.3/Xorg with an isolated profile. A local UTF-8 log file is open. An external process appends and fsyncs a line every 50 ms.

**Steps to Reproduce:**

1. Open a local log file in Mousepad, then change its contents once outside Mousepad; confirm the Externally Modified prompt appears.
2. Start the 50 ms append writer while the prompt is open. Press Escape to cancel the prompt, then press Ctrl+W to close the document.
3. Stop the writer, press Escape again, wait one second, and press Ctrl+W as a control.

**Expected Behavior:**

Cancelling the reload prompt should allow the user to close the document while the log continues to update.

**Basis for Expected Behavior:**

The editor normally closes a tab with Ctrl+W; the same document closed after updates stopped. Issue #292 describes the recurring prompt and blocked close workflow.

**Actual Behavior:**

During updates, Escape removed one Externally Modified dialog but a new dialog appeared immediately with a different window ID; Ctrl+W left the file open. Once updates stopped, Escape dismissed the prompt and Ctrl+W closed Mousepad normally.

**Affected Workflow and User Impact:**

Users monitoring an actively written log can become stuck in modal prompts and must stop the external writer before closing the document through the normal shortcut.

**Reproducibility:**
  Consistently reproducible

### BUG-004: Scrolling a wrapped 50 KB line saturates one CPU core and delays navigation

**Verification Method:** `execution in the test virtual machine`

**Environment and Preconditions:**

Mousepad 0.7.0-dev-a42ae98 on Ubuntu 22.04.3/Xorg, 640x480 editor window, Word Wrap enabled. Create a UTF-8 target file containing 50,000 ASCII X characters on one line followed by an END line. For the control, use 500 lines of 100 X characters followed by END. The files are 50,005 and 50,504 bytes respectively.

**Steps to Reproduce:**

1. Open the target in an isolated Mousepad process. Wait until its CPU use is idle in two successive two-second intervals, then return to the document start.
2. Send 50 Page Down presses with about 15 ms between presses; wait three seconds and observe the process CPU time and viewport.
3. Repeat the target in a fresh isolated process, then perform the identical action on the split-line control.

**Expected Behavior:**

Page scrolling should make timely progress without keeping a CPU core busy merely because the same amount of text occupies one wrapped line.

**Basis for Expected Behavior:**

Issue #166 describes slow scrolling of wrapped long lines. Under the same fixed build, settings, window and key sequence, the similarly sized split-line control reached END with much lower CPU use.

**Actual Behavior:**

Idle-target CPU measurements were 378 CPU ticks in 4.16 seconds and 351 ticks in 3.83 seconds (100 ticks per CPU second), about 91% of one core; the visible text had not reached END. The split-line control consumed 31 ticks in 3.95 seconds and showed END.

**Affected Workflow and User Impact:**

Scrolling generated or pasted long lines can tie up a core and leave navigation visibly behind repeated Page Down input.

**Reproducibility:**
  Consistently reproducible

### BUG-005: A second save on a CIFS file falsely warns that it was externally modified

**Verification Method:** `execution in the test virtual machine`

**Environment and Preconditions:**

Mousepad 0.7.0-dev-a42ae98 on Ubuntu 22.04.3/Xorg. Mount a writable Samba share through the Linux CIFS client (the recorded test used a loopback Samba server on 127.0.0.1:1445 with SMB 3.0). Place a UTF-8 file containing `first\n` on the share, wait at least five seconds, and open it through the mounted path in a fresh Mousepad profile. Use an identical local ext4 file as a control.

**Steps to Reproduce:**

1. In the CIFS file, go to the end, type `second`, press Ctrl+S, and wait about two seconds. Confirm that the mounted file and share backend now contain `first\nsecond`.
2. Type `third` without any external writer and press Ctrl+S again. Inspect the dialog and the mounted and backend file bytes.
3. Repeat from a fresh profile and seed file; perform the same two edits and saves on the local ext4 control.

**Expected Behavior:**

With no change outside Mousepad after the first save, the second save should write the new text without warning that external changes will be lost.

**Basis for Expected Behavior:**

Both the mounted file and independently read Samba backend had identical bytes, mtime and inode immediately before and after the second-save warning; the ext4 control completed both saves under the same editor actions. Issue #330 reports this exact two-save CIFS warning.

**Actual Behavior:**

On CIFS, the first save wrote `first\nsecond` normally. The second Ctrl+S opened an `Externally Modified` dialog claiming external changes would be lost, while the backend remained `first\nsecond` with unchanged mtime and inode; `third` remained unsaved. The ext4 control saved `first\nsecondthird` without a dialog.

**Affected Workflow and User Impact:**

Repeated edits to files on a CIFS share interrupt saving with a false conflict warning and require the user to override it or choose another save path.

**Reproducibility:**
  Consistently reproducible

### BUG-006: The active line becomes unreadable under dark GTK themes with the default color scheme

**Verification Method:** `execution in the test virtual machine`

**Environment and Preconditions:**

Mousepad 0.7.0-dev-a42ae98 on Ubuntu 22.04.3/Xorg. Use a fresh profile, `GTK_THEME=Adwaita:dark` or `Yaru-dark`, View > Color Scheme > None (the default), Show Line Numbers and Highlight Current Line enabled. Open a UTF-8 file with 20 short lines, including `Hello XFCE` on line 6.

**Steps to Reproduce:**

1. Open the file in the dark-theme Mousepad profile and move the caret to line 6.
2. Compare the same file and caret line under light Adwaita, with Highlight Current Line disabled, and with Solarized Dark as the color scheme.

**Expected Behavior:**

The current line highlight should leave the line's text legible under the dark theme.

**Basis for Expected Behavior:**

Issue #300's original screenshot shows the unreadable active line and states that the current-line text cannot be read. The same fixed-build file and caret position are legible in all three control settings.

**Actual Behavior:**

Adwaita:dark and Yaru-dark show pale `Hello XFCE` text on a near-white current-line highlight. It is almost invisible; the light-theme, highlight-off, and Solarized Dark controls render the same text legibly.

**Affected Workflow and User Impact:**

Reading or editing the active line is impaired when a dark GTK theme is paired with Mousepad's default None color scheme and current-line highlighting.

**Reproducibility:**
  Consistently reproducible

- Additional Observation:
  With GTK_THEME=Adwaita-dark, a 50-line file, line numbers and Highlight current line, None, Classic and Tango all made the active row background near white while its text and number remained light. The unreadable band followed the caret from line 1 to line 2; disabling highlighting under Tango restored readable text and number. Other line numbers remained legible.

### BUG-007: Alt does not temporarily show the hidden menubar in a newly opened second window

**Verification Method:** `execution in the test virtual machine`

**Environment and Preconditions:**

Mousepad 0.7.0-dev-a42ae98 on Ubuntu 22.04.3/GNOME Xorg. Use an isolated profile, one ordinary document window, and the default visible menubar before hiding it with Ctrl+M.

**Steps to Reproduce:**

1. In the first window, press Ctrl+M to hide the menubar, then press and release Alt. Confirm the menu appears temporarily; press Escape to dismiss it.
2. Press Ctrl+Shift+N to open a second Mousepad window in the same process. Focus that new window and press and release Alt while the menubar-visible setting is false.
3. In the same second window, press Ctrl+M as a control and compare its menubar.

**Expected Behavior:**

Releasing Alt should temporarily reveal the hidden menubar in the active second window without changing the saved menubar visibility setting.

**Basis for Expected Behavior:**

The saved MR !42 feature contract explicitly says Alt release temporarily shows the hidden menubar without changing settings. The same fixed build does so in the single-window control, and Ctrl+M shows the second window's menu normally.

**Actual Behavior:**

Alt revealed the menu in the original one-window control. In the active second window, Alt left the menu hidden and menubar-visible remained false. Ctrl+M displayed that second window's menu and changed the setting to true.

**Affected Workflow and User Impact:**

A user editing in a second window cannot use Alt to temporarily access its hidden menu, although the permanent Ctrl+M toggle remains available.

**Reproducibility:**
  Consistently reproducible

### BUG-008: Crash recovery omits a saved-file window from a two-window session

**Verification Method:** `execution in the test virtual machine`

**Environment and Preconditions:**

Mousepad 0.7.0-dev-a42ae98 on Ubuntu 22.04.3/GNOME Xorg with an isolated profile and Session Restore set to After a crash. Open `recover-one.txt` containing `WINDOW-ONE` in one window and unsaved `RECOVER-SECOND-WINDOW` text in another; enable one-second autosave.

**Steps to Reproduce:**

1. Confirm that two Mousepad windows are visible and the application session key has separate entries for the saved file URI and the autosaved unsaved text.
2. Terminate only that isolated Mousepad process to simulate a process crash, then restart the fixed build with the same profile.
3. Accept the recovery prompt and compare the restored windows and session key with the pre-crash inventory; verify the saved file is still readable on disk.

**Expected Behavior:**

Crash recovery should reopen both windows recorded in the pre-crash session, including the saved-file window.

**Basis for Expected Behavior:**

The pinned GSettings session key describes per-window URI entries, and the pre-crash key contained both windows. The saved file remained readable after recovery, so its absence was not caused by a missing file.

**Actual Behavior:**

Before termination, the session key had two window entries: one for `recover-one.txt` and one for the autosaved unsaved text. After accepting recovery, one Mousepad window returned with `RECOVER-SECOND-WINDOW`; `recover-one.txt` did not reopen and its entry disappeared from the session key.

**Affected Workflow and User Impact:**

A user may believe the prior editing workspace was restored while a saved document window is silently omitted.

**Reproducibility:**
  Consistently reproducible

### BUG-009: Saving a text edit removes the existing user.tags extended attribute

- Environment and Preconditions:
  Installed pinned Mousepad on Ubuntu 22.04.3/Xorg. Two local ext4 files began with 'first line\n' and Python os.setxattr confirmed user.tags='my|tag|list' on both.

- Steps to Reproduce:
  1. Prepare two local ext4 text files containing first line and assign user.tags=my|tag|list to each.
  2. Open the target in the installed pinned Mousepad, append second line in the GUI and press Ctrl+S.
  3. Read the saved bytes and user.tags with the filesystem xattr API.
  4. Append the same text to the same-filesystem control with an ordinary file write and compare its bytes and attribute.

- Expected Behavior:
  An ordinary text edit should preserve an existing user.tags attribute on the file.

- Basis for Expected Behavior:
  The tag is independent user metadata; saving text does not request deleting it. The filesystem supports the attribute and the same-content append control retains it.

- Actual Behavior:
  The GUI-saved file contains 'first line\nsecond line\n' but os.listxattr found no user.tags after the save; it had been 'my|tag|list' before editing.

- Affected Workflow and User Impact:
  The saved target silently loses its existing user tag.

- Reproducibility:
  Consistently reproducible

### BUG-010: Opening Replace after selecting text clears the range and leaves Selection replacement with zero matches

- Environment and Preconditions:
  Pinned Mousepad 0.7.0-dev-a42ae98 on Ubuntu 22.04.3/Xorg. The UTF-8 target contains alpha beta alpha followed by a newline; the first alpha beta is selected before opening Replace.

- Steps to Reproduce:
  1. Open the target text and select the first alpha beta.
  2. Open Replace with Ctrl+R.
  3. Explicitly select Replace all in Selection, set Find to alpha and replacement to ZZZ, then invoke Replace All and save.
  4. Run the document-wide control on the same initial text and save its result.

- Expected Behavior:
  Opening the replacement dialog should retain the already selected range so Selection replacement can act on the selected alpha.

- Basis for Expected Behavior:
  Selecting text and then invoking an editing command is an ordinary selection-based workflow. The Selection mode is explicit; discarding the selected range makes that sequence ineffective.

- Actual Behavior:
  The pre-dialog range was cleared. Selection showed zero matches and saved alpha beta alpha unchanged; Document control saved ZZZ beta ZZZ. No replacement outside the intended range is claimed.

- Affected Workflow and User Impact:
  A user following select-then-replace cannot replace within the chosen range and must select it again after the dialog is open.

- Reproducibility:
  Consistently reproducible
