# Bug QA Report

## Basic Information

- Software Under Test: Thunar
- Software Version: 4.21.6-dev-22054ef (commit 22054efea2d583c8101245169ca28275174d4986)
- Shared Test Environment: Ubuntu 22.04.3 LTS x86_64, Xorg 1920x1080; fixed launcher runtime. Current checks use the desktop GUI.

## Bug List

### BUG-001: File context menu disables Copy and Cut after the location entry takes focus

- Environment and Preconditions:
  In the desktop GUI, open a local folder containing a regular, readable 4-byte text file named `copy-me.txt`. Use the same file for all menu checks.

- Steps to Reproduce:
  1. Right-click `copy-me.txt` and inspect its context menu, then dismiss the menu with Escape.
  2. Press Ctrl+L to focus the location entry, then Right to place its caret at the end of the folder path.
  3. Right-click the same file without first left-clicking it and inspect Copy and Cut.
  4. Dismiss the menu, left-click the same file, and right-click it again as a focus control.

- Expected Behavior:
  Copy and Cut should remain available for the selected regular file when its context menu opens.

- Basis for Expected Behavior:
  The file's own context menu offers Copy and Cut, and both are enabled for this same file before the location-entry focus sequence and again after a single click restores file focus. Moving the text caret does not change the file or its access rights.

- Actual Behavior:
  The first menu showed enabled Copy and Cut. After Ctrl+L and Right, the location-entry caret was visible at the path end and the file remained selected, but both entries in the file's context menu were greyed out. Left-clicking the file restored both entries. The observed disabled state occurred at step 3.

- Affected Workflow and User Impact:
  The exercised context-menu route cannot copy or cut the selected file until the user clicks it again, adding an unnecessary recovery action to a normal file operation.

- Reproducibility:
  Consistently reproducible

### BUG-002: Atomic exchange hides one existing file until refresh

- Environment and Preconditions:
  In Thunar List View on Ubuntu x86_64, open a local folder containing two regular one-byte files named `a` and `b`. The files must be visible before the exchange. This check uses the desktop GUI plus an external Linux `renameat2` call to prepare the filesystem event.

- Steps to Reproduce:
  1. Create the folder and files with `mkdir -p /tmp/thunar-exchange; printf A >/tmp/thunar-exchange/a; printf B >/tmp/thunar-exchange/b`, then open `/tmp/thunar-exchange` in Thunar and confirm both rows are present.
  2. Run this command in a terminal on the same x86_64 Linux machine: `python3 -c 'import ctypes; d=b"/tmp/thunar-exchange/"; c=ctypes.CDLL(None,use_errno=True); r=c.syscall(316,-100,d+b"a",-100,d+b"b",2); print(r,ctypes.get_errno()); assert r==0'`. Here syscall 316 is `renameat2` and flag 2 is `RENAME_EXCHANGE`.
  3. Wait two seconds without refreshing Thunar. Compare its rows with `ls -li /tmp/thunar-exchange`.
  4. Press F5 in Thunar. Repeat steps 2–4 once to check the reverse exchange.

- Expected Behavior:
  Both `a` and `b` should remain listed after each successful atomic exchange.

- Basis for Expected Behavior:
  `RENAME_EXCHANGE` swaps two directory entries and does not remove either name. The directory listing confirmed both names and exchanged inodes after each call. F5 displayed both names in the same Thunar window.

- Actual Behavior:
  Each `renameat2` call returned zero. The disk still contained `a` and `b` with their inodes and one-byte contents exchanged, but within two seconds Thunar displayed only `a` and its status bar reported one file. F5 restored both rows and the two-file count. The same target and control pattern occurred on the second exchange.

- Affected Workflow and User Impact:
  An existing file becomes invisible in the file manager after an external atomic exchange. A user browsing or operating on that folder must refresh it manually to see the file again.

- Reproducibility:
  Reproduced

### BUG-003: Renaming an expanded folder hides it from List View until leaving and returning

- Environment and Preconditions:
  In the desktop GUI, use List View with View > Expandable Folders enabled. Create a disposable local `/tmp/D1` containing `D2/xxx-A` and `D3`, then open `/tmp/D1`.

- Steps to Reproduce:
  1. Expand `D2` in the file list.
  2. Select `D2`, press F2, and rename it to `xxx-D2`. The source MR's extra step of renaming `xxx-A` to `A` first also reproduces the symptom.
  3. Compare the visible rows with `ls -la /tmp/D1`; wait three seconds and press F5.
  4. Navigate away and back. As a separate control, repeat the parent rename in a fresh folder with Expandable Folders disabled.

- Expected Behavior:
  The successfully renamed directory remains visible under `xxx-D2` in the current parent list.

- Basis for Expected Behavior:
  The directory and child exist on disk. Reentering the same folder displays `xxx-D2`, and the same rename with Expandable Folders disabled displays it immediately.

- Actual Behavior:
  The current list showed only `D3` after the rename even though `xxx-D2` existed. Waiting and F5 did not restore the row; leaving and returning did. A fresh parent-only rename produced the same disappearance, while the off control kept the renamed row visible. The original MR's reported crash did not occur; this is a separate observed visibility symptom.

- Affected Workflow and User Impact:
  The renamed folder cannot be accessed through the current List View until the user leaves and returns.

- Reproducibility:
  Reproduced

### BUG-004: Changing the default view does not affect new navigation or tabs in an existing window until a new window opens

- Environment and Preconditions:
  Use an already open desktop Thunar window in Icon View. Keep Display > Remember view settings for each folder unchecked. Prepare three disposable local folders `one`, `two`, and `three`, each containing two ordinary files; do not open `two` or `three` before the test.

- Steps to Reproduce:
  1. Open `one` in the existing window and select Icon View.
  2. In Edit > Preferences > Display, change View new folders using from Last Active View to Compact View and close Preferences.
  3. In the same window navigate to `two`, then open a new tab; inspect their layouts.
  4. Open a new window and inspect the same folder, then return to the original window, open another new tab and navigate to `three`.

- Expected Behavior:
  New folder navigation and tabs created after the preference change use Compact View, including in the already open window.

- Basis for Expected Behavior:
  The preference explicitly says View new folders using Compact View, per-folder memory is off, and the new window immediately uses Compact View for the same folder.

- Actual Behavior:
  The original window navigated to fresh `two` and opened its first new tab in Icon View despite `/default-view=ThunarCompactView`. A new window used Compact View. Only after that did a subsequent tab and fresh `three` in the old window use Compact View. The layout of `one` while already open is outside this report.

- Affected Workflow and User Impact:
  The user must open an extra window before the newly chosen default applies to new navigation or tabs in the existing window.

- Reproducibility:
  Reproduced

### BUG-005: Expanded Tree side pane suppresses permission errors when opening an inaccessible directory

- Environment and Preconditions:
  Use a local Thunar window with the Tree side pane. In a disposable parent folder, create blocked/inside.txt and allowed/inside.txt. Make blocked inaccessible to the desktop user; this test used chmod 000 on a qa-owned directory. Keep allowed readable. The source used a root-owned 0700 directory; both fixtures deny access to the user.

- Steps to Reproduce:
  1. With the parent branch collapsed in Tree, navigate to the parent and double-click blocked in the main file list. Record the error.
  2. Expand the parent branch in Tree so blocked is visible; click blocked in Tree and inspect the path, item count and any error.
  3. Return to the parent and double-click blocked in the main list while the Tree branch remains expanded.
  4. Open allowed to confirm ordinary navigation, then collapse the parent branch, navigate explicitly back to the parent and double-click blocked again.

- Expected Behavior:
  Opening blocked reports Permission denied in every Tree expansion state.

- Basis for Expected Behavior:
  The same path is genuinely unreadable: guest test -r failed and ls returned Permission denied. Thunar itself displayed the permission error for the identical folder when the Tree branch was collapsed; the readable sibling opened normally.

- Actual Behavior:
  With the Tree parent expanded, both selecting blocked in Tree and opening it from the main list changed the window path to blocked and showed an empty 0-item view without an error. With the Tree parent collapsed, the main-list action displayed “Failed to open directory blocked: Permission denied” before and after the expanded-state checks.

- Affected Workflow and User Impact:
  A user can mistake a denied folder for an empty accessible folder and receive no explanation for missing files when navigating through an expanded Tree branch.

- Reproducibility:
  Reproduced

### BUG-006: Undo after a stopped two-file copy leaves the partially copied second file

- Environment and Preconditions:
  On a local filesystem with enough free space, create two disposable regular files named bigfile1 and bigfile2, each 8 GiB, in one folder. The copy must run long enough to stop after the first output is complete and while the second output is still partial. This check used fallocate and the same-folder Copy/Paste route; the source used two 1-GiB files.

- Steps to Reproduce:
  1. Open the folder in Thunar, select both big files, press Ctrl+C and Ctrl+V to make same-folder copies.
  2. When the first copied file is complete and the second has started but is incomplete, click Stop in File Operation Progress. Inspect the copied file sizes.
  3. Press Ctrl+Z; inspect the deletion confirmation, then confirm deletion and inspect the two copied paths on disk.
  4. For a matched control, copy two small regular files in another folder without stopping, press Ctrl+Z, confirm deletion and inspect both copied paths.

- Expected Behavior:
  Undo removes every output created by the stopped copy, including its incomplete second file.

- Basis for Expected Behavior:
  The incomplete file is an output of the same stopped copy operation, not an original input. A normally completed two-file copy offered Undo for both copied outputs and removed both on confirmation. The source issue #1897 describes the same residual partial-file consequence.

- Actual Behavior:
  At Stop, the first copied path was 8,589,934,592 bytes and the second was partial; the second stabilized at 8,305,770,496 bytes. Ctrl+Z offered deletion of only bigfile1 (copy 1). After confirmation, that complete output was gone but bigfile2 (copy 1) remained at 8,305,770,496 bytes. The originals remained intact.

- Affected Workflow and User Impact:
  A user who invokes Undo after stopping a copy can unknowingly retain an incomplete file and later treat it as a valid copy.

- Reproducibility:
  Reproduced
