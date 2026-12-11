# Bug QA Report

## Basic Information

- Software Under Test: Caja
- Software Version: MATE caja 1.29.1; source commit 5382d8fcdf08ac2c833858370ac0176158e37ffe
- Shared Test Environment: Ubuntu 22.04.3 LTS, x86_64, GNOME on Xorg, 1920x1080 display; pinned Caja installed build. All listed observations used real desktop Caja windows; per-case window sizes are stated below.

## Bug List

### BUG-001: Rename fails in a barely-scrollable Icon View window

- Environment and Preconditions:
  In pinned Caja 1.29.1, an existing item-01.txt was selected among 24 files in Icon View. The 800x600 window showed a vertical content scrollbar with approximately 11 pixels of thumb travel.

- Steps to Reproduce:
  1. Select item-01.txt in the 800x600 Icon View and press F2.
  2. Open Edit and invoke Rename on the same selected file.
  3. Enlarge the same window to 800x650, reselect item-01.txt and press F2 as a control.

- Expected Behavior:
  The selected existing file should enter inline rename editing at the usable 800x600 size, regardless of the nearly unnecessary scrollbar.

- Basis for Expected Behavior:
  F2 and Edit > Rename are the application's rename commands; the same file entered inline editing when the window was enlarged without changing its permissions or name.

- Actual Behavior:
  Neither F2 nor Edit > Rename opened inline editing at 800x600. After enlargement to 800x650, the scrollbar disappeared and F2 opened an inline editor with the basename selected.

- Affected Workflow and User Impact:
  In the recorded barely-scrollable Icon View state, renaming this file required enlarging the window.

- Reproducibility:
  Consistently reproducible

### BUG-002: Deleting a user-owned symlink to a root-owned binary is unavailable in Caja

- Environment and Preconditions:
  In the pinned Caja desktop, /tmp was root-owned and writable (mode 1777). User qa owned /tmp/sys042-root-link, a symlink to root-owned /usr/bin/true. A comparable /tmp/sys042-owned-link pointed to a qa-owned regular file. The target binary was left untouched.

- Steps to Reproduce:
  1. In Caja, select sys042-owned-link in /tmp, press Shift+Delete, and confirm Delete; verify that the control link disappears.
  2. Select sys042-root-link in Caja and press Shift+Delete. Focus the selected link's window and repeat the shortcut, then inspect its context menu.
  3. Check whether sys042-root-link still exists; remove that link with an unprivileged shell rm as a permissions control, then verify that /usr/bin/true remains intact.

- Expected Behavior:
  Deleting a symlink owned by the current user from writable /tmp should remove the link itself, irrespective of the target file's ownership; it should never remove the target.

- Basis for Expected Behavior:
  Caja's permanent-delete command removes selected directory entries. The qa-owned control symlink was deleted through the same GUI command, and unprivileged rm removed the root-target symlink without changing /usr/bin/true.

- Actual Behavior:
  Caja showed a permanent-delete confirmation and removed the qa-target control link. For sys042-root-link, neither Shift+Delete action produced a confirmation, Move to Trash was disabled in its context menu, and the link remained. The same unprivileged user then removed the link with rm; /usr/bin/true remained present and root-owned.

- Affected Workflow and User Impact:
  In the tested /tmp folder, a user cannot remove this removable symlink through Caja and must use another tool. No target-file deletion or broader filesystem failure was observed.

- Reproducibility:
  Consistently reproducible

### BUG-003: List View keeps a subfolder's item count at zero after external creation

- Environment and Preconditions:
  In pinned Caja 1.29.1 on Ubuntu 22.04.3/Xorg, the parent folder sys042-list-middle-count was open in a real List View window. Its sibling-target subfolder was empty and showed 0 items; child-folder and control-folder each showed 1 item.

- Steps to Reproduce:
  1. Open sys042-list-middle-count in List View and confirm sibling-target displays 0 items.
  2. From a shell as the same user, create sibling-target/new.txt and sibling-created.txt directly in the open parent folder.
  3. Wait four seconds without reloading; inspect both the new sibling entry and sibling-target's Size value. Press F5 and inspect the value again as a control.

- Expected Behavior:
  After recognizing the new sibling file in the open parent, the List View should refresh sibling-target's Size from 0 to 1 item without manual reload.

- Basis for Expected Behavior:
  The Size column labels folder entries by contained item count. The saved source issues #1719/#1720 specify the 0-to-1 transition. The same Caja view displays 1 item after F5, establishing that its count calculation can read the new file.

- Actual Behavior:
  The newly created sibling file appeared, but sibling-target still displayed 0 items although the filesystem contained new.txt. After F5, the same row displayed 1 item.

- Affected Workflow and User Impact:
  The parent List View presented a stale subfolder item count until the user reloaded it; no missing file or data loss was observed.

- Reproducibility:
  Consistently reproducible

### BUG-004: Cross-volume move repeats the same file-conflict dialog after Rename

- Environment and Preconditions:
  Pinned Caja 1.29.1 on Ubuntu 22.04.3/Xorg, running as qa. A user-owned source conflict.txt was on /home/qa/work (device 66307). The /dev/shm destination (device 26) already had a different 20-byte conflict.txt. Both destination windows were opened before cutting to preserve the clipboard.

- Steps to Reproduce:
  1. As a control, cut conflict.txt in Caja and paste it into a same-filesystem folder with a namesake. Expand Select a new name for the destination, enter conflict-renamed, and submit the new name with the dialog's confirmation button; observe one dialog and the new file.
  2. Recreate the source file, then cut it in Caja and paste into an already-open /dev/shm folder containing a namesake.
  3. In the File conflict dialog, expand Select a new name for the destination, enter cross-renamed, and click the button now labeled Rename. Inspect the dialog and source/destination files.

- Expected Behavior:
  The Rename choice should resolve that one conflict once, moving the source to /dev/shm under cross-renamed.txt.

- Basis for Expected Behavior:
  The dialog explicitly offers a new destination name for the current conflict. The same-filesystem control completes after one choice. Upstream fix commit 98f11f4e55be9d3a628afb0f98b7f2a45d5635df, immediately after the selected pin, describes the cross-volume fallback repeating this conflict decision.

- Actual Behavior:
  After the first cross-volume Rename choice, Caja displayed a second File conflict dialog for the same conflict.txt. The source file remained and /dev/shm still contained only the original 20-byte conflict.txt. The same-volume control had created conflict-renamed.txt after one dialog.

- Affected Workflow and User Impact:
  The move did not honor the first conflict decision without asking again.

- Reproducibility:
  Consistently reproducible

### BUG-005: Duplicate marker is inserted at the first dot of a multi-dot filename

- Environment and Preconditions:
  Pinned Caja 1.29.1 on Ubuntu 22.04.3/Xorg, running as qa. The same writable folder contains regular files example 3. part.txt and a.txt. The final .txt is the filename extension; the preceding dot and text belong to the basename.

- Steps to Reproduce:
  1. Open the folder in Caja, select example 3. part.txt, press Ctrl+C and Ctrl+V in the same window. Inspect the new filename and compare source/copy bytes.
  2. As a control, select a.txt and repeat Ctrl+C and Ctrl+V in the same folder. Inspect the generated name.

- Expected Behavior:
  Caja should place its duplicate marker after the full basename and before the final .txt extension, creating example 3. part (copy).txt.

- Basis for Expected Behavior:
  The application itself inserts a marker before .txt for the simple a.txt control, yielding a (copy).txt. Under the ordinary final-extension convention, the earlier dot in example 3. part.txt is part of the basename. Issue 1395 records the same expected/result distinction.

- Actual Behavior:
  At 05:29:30 UTC, Caja created example 3 (copy). part.txt; its SHA256 matched the source. The simple-file control at 05:29:47 UTC created a (copy).txt with bytes matching a.txt.

- Affected Workflow and User Impact:
  Duplicating a multi-dot filename inserts (copy) within the basename instead of beside its final extension, so users must rename the generated file to preserve the intended stem.

- Reproducibility:
  Consistently reproducible

### BUG-006: Trash Restore uses an internal collision suffix instead of the original filename

- Environment and Preconditions:
  Pinned Caja 1.29.1 on Ubuntu 22.04.3/Xorg, running as qa. Separate writable folders a and b each contained a regular foobar.txt, with 5-byte and 6-byte contents respectively. Trashing both through gio created a valid 6-byte internal foobar.2.txt with .trashinfo Path ending /b/foobar.txt; its original directory was empty.

- Steps to Reproduce:
  1. Create a/foobar.txt containing first and b/foobar.txt containing second. Invoke gio trash on each path. Confirm the second Trash storage name is foobar.2.txt and its matching .trashinfo records the original path b/foobar.txt.
  2. Open Trash in Caja, select the displayed foobar.txt whose status shows 6 bytes, click Restore Selected Items, and inspect b and the Trash contents.
  3. As a control, select the remaining 5-byte nonsuffixed foobar.txt in Trash, click Restore Selected Items, and inspect a.

- Expected Behavior:
  The second item should restore to b/foobar.txt, following its .trashinfo Path regardless of its internal Trash storage name.

- Basis for Expected Behavior:
  The Trash specification excerpt preserved in Caja issue #1854 says a filename in $trash/files must never be used to recover the original filename; the matching info file supplies it. The target .trashinfo Path explicitly ended in b/foobar.txt.

- Actual Behavior:
  At about 05:51 UTC, Caja removed the 6-byte Trash item but created b/foobar.2.txt, not b/foobar.txt. The 5-byte nonsuffixed control restored normally as a/foobar.txt. The two restored content hashes matched the original fixtures.

- Affected Workflow and User Impact:
  A user restoring a name-collision Trash entry gets a different filename and must rename it manually. The observed file bytes were intact.

- Reproducibility:
  Consistently reproducible

### BUG-007: Ctrl+Z in the filename editor invokes undo of the previous file copy

- Environment and Preconditions:
  Pinned Caja 1.29.1 on Ubuntu 22.04.3/Xorg. In a writable disposable folder, beta.txt was copied through Caja's Ctrl+C/Ctrl+V in List View, creating and selecting beta (copy).txt.

- Steps to Reproduce:
  1. Open the folder in Caja List View, select beta.txt, press Ctrl+C and Ctrl+V, and verify that beta (copy).txt appears selected.
  2. Press F2 on beta (copy).txt, type X into the selected filename stem, and verify the inline editor shows X.txt before committing.
  3. While the inline editor still has focus, press Ctrl+Z and inspect the resulting dialog and file state. Cancel the dialog to preserve the fixture.

- Expected Behavior:
  Ctrl+Z in the active filename editor should not undo the earlier file copy or prompt to delete beta (copy).txt. It may undo the uncommitted text change or leave the editor unchanged.

- Basis for Expected Behavior:
  The inline filename field held an uncommitted X edit. In that same editor, Ctrl+C copied selected filename text; outside it, Ctrl+C copied a file URI. A keystroke in the focused editor should not initiate destructive undo of the separate, completed file copy. Issue #1353 describes that routing as unintended. No successful Ctrl+Z text-undo control was observed, so this report does not claim that the editor must support text undo or that deletion completed.

- Actual Behavior:
  At about 06:22 UTC, Ctrl+Z closed the editor and displayed 'Are you sure you want to permanently delete beta (copy).txt?' The copied file still existed while the dialog awaited a decision; the dialog was canceled. No completed deletion or data loss was observed.

- Affected Workflow and User Impact:
  Undoing a filename edit can instead target the previous file copy. A user who accepts the unexpected permanent-delete prompt can remove the copy; this run establishes the dangerous modal, not actual deletion.

- Reproducibility:
  Consistently reproducible

### BUG-008: Enter does not submit a typed name in the file-conflict dialog

- Environment and Preconditions:
  Pinned Caja 1.29.1 on Ubuntu 22.04.3/Xorg as qa. Separate writable source and destination folders on the same filesystem contained distinct conflict.txt files (24 and 21 bytes). The source was cut in Caja and pasted into the destination; the focused File conflict dialog had its new-name entry expanded. The original binary SHA256 was 716ce9b03abbfefc0454040cc431e56804276c39993dc93387d7c0b642ac7e0e.

- Steps to Reproduce:
  1. Open two writable local folders in pinned Caja, each with a different conflict.txt, and cut the source file into the destination folder to open File conflict.
  2. Expand Select a new name for the destination, enter enter-renamed in the focused text field, press Enter twice, and inspect the dialog and both files after each press.
  3. Click Rename in that same dialog and inspect the moved file. In a fresh default Replace conflict, press Enter as a keyboard delivery control.

- Expected Behavior:
  Enter in the focused new-name field should confirm the noncolliding name and finish the move, as clicking Rename does.

- Basis for Expected Behavior:
  The conflict dialog explicitly offers a new destination name and a Rename confirmation. Clicking Rename in the same dialog completed the move. In a fresh default conflict, Enter activated Replace, showing that Caja received the keyboard confirmation key. Issue #325 describes this exact keyboard interaction; the observed GUI and file-state contrast is the independent basis for this report.

- Actual Behavior:
  After typing enter-renamed, each of two Enter presses left the File conflict dialog open; the source remained 24 bytes and the original destination remained 21 bytes. The before/first-Enter screenshots are byte-identical. Clicking Rename then closed the dialog, removed the source entry, and created destination/enter-renamed.txt with 24 bytes while preserving the original destination file.

- Affected Workflow and User Impact:
  A keyboard user cannot finish this file-conflict rename by pressing Enter in the name field and must move focus or use the pointer. The observed move completed normally after clicking Rename; no data loss or cross-volume behavior is claimed.

- Reproducibility:
  Consistently reproducible

### BUG-009: List View middle-click does not open a folder tab

- Environment and Preconditions:
  Pinned Caja 1.29.1 displayed the same user-owned child folder in a populated parent folder, first in List View and then in Icon View.

- Steps to Reproduce:
  1. Middle-click the child row once in List View and inspect the tab bar.
  2. Middle-click the same row again and inspect the tab bar.
  3. Switch to Icon View and middle-click the same child folder as a control.

- Expected Behavior:
  One middle-click on a folder should open it in a new tab in either view.

- Basis for Expected Behavior:
  Caja's Icon View opened a child tab on the first middle-click of the same folder; issue #153 describes the List View discrepancy.

- Actual Behavior:
  Neither of two List View middle-clicks opened a tab. The Icon View control opened a child tab on its first middle-click.

- Affected Workflow and User Impact:
  A List View user cannot use the observed middle-click action to open this folder in a background tab, while the Icon View route works.

- Reproducibility:
  Consistently reproducible

### BUG-010: Already-open Preferences buttons fall below a 600-pixel display after resolution change

- Environment and Preconditions:
  Pinned Caja Preferences was already open on a 1920x1080 Xorg desktop. The display was changed live to 800x600, then 1024x768, with the dialog kept open at its tested position.

- Steps to Reproduce:
  1. Open Edit > Preferences while the display is 1920x1080 and leave the dialog open.
  2. Change the Xorg display to 800x600 while the dialog remains open; inspect its bottom buttons at the resulting position.
  3. Change the display to 1024x768 without reopening the dialog and inspect the same buttons as a control.

- Expected Behavior:
  The already-open dialog should keep its Help and Close actions reachable after a switch to a 600-pixel-high display.

- Basis for Expected Behavior:
  Both controls are offered at the bottom of the same dialog and became visible at 1024x768 without changing its content.

- Actual Behavior:
  At the tested position after the live change to 800x600, the lower part of the open dialog fell below the display and Help and Close were not visible. At 1024x768 they were visible.

- Affected Workflow and User Impact:
  A user keeping Preferences open through this resolution change cannot reach its bottom buttons by ordinary pointer interaction at the tested position.

- Reproducibility:
  Consistently reproducible

### BUG-011: Manual default sort setting leaves new Icon View folders sorted by name

- Environment and Preconditions:
  Pinned Caja 1.29.1 used a fresh two-file Icon View folder while org.mate.caja.preferences default-sort-order was set to manually; the preference was restored to name after the check.

- Steps to Reproduce:
  1. Set the default-sort-order preference to manually and open a newly created folder containing alpha and zulu.
  2. Inspect View > Arrange Items and try to reposition zulu; leave and return.
  3. Choose Manually explicitly in the same menu, reposition zulu, then leave and return as a control.

- Expected Behavior:
  A new folder should start in a movable manual layout when the default preference is manually.

- Basis for Expected Behavior:
  The exposed preference accepts manually, and explicit View > Arrange Items > Manually allowed the same icon to move and retain its position.

- Actual Behavior:
  The fresh folder still selected By Name and did not retain the initial drag. After explicit Manually selection, the same icon moved and retained its new position on revisit.

- Affected Workflow and User Impact:
  Users who set manual sorting as the default still have to enable it for a fresh folder before positioning icons.

- Reproducibility:
  Consistently reproducible

### BUG-012: Icon View shows a generic icon for a Python file with a known type icon

- Environment and Preconditions:
  A user-owned example.py and example.txt were displayed in pinned Caja 1.29.1 under the guest's installed icon theme. The same Python file was inspected in Icon View, List View and Properties.

- Steps to Reproduce:
  1. Open the folder in Icon View and inspect the example.py icon.
  2. Switch to List View and inspect example.py, then open its Properties dialog.
  3. Inspect the file's GIO standard icon as a type control.

- Expected Behavior:
  The Python file's Icon View representation should use its recognized file-type icon, consistently with List View and Properties.

- Basis for Expected Behavior:
  List View and Properties displayed Python branding for the same path, and GIO identified its standard icon as text-x-python.

- Actual Behavior:
  Icon View displayed example.py as a generic blank document; List View and Properties displayed a Python icon.

- Affected Workflow and User Impact:
  The tested Icon View loses a useful visual file-type distinction that remains available in the other Caja views.

- Reproducibility:
  Consistently reproducible

### BUG-013: Tab focus in Icon View has no visible focus marker

- Environment and Preconditions:
  Pinned Caja 1.29.1 showed a populated folder in Icon View with no selected file. AT-SPI focus state and a List View of the same folder were used as controls.

- Steps to Reproduce:
  1. Click blank space in Icon View, press Shift+Tab into the sidebar and Tab back into the file pane.
  2. Inspect the pane and AT-SPI focused state, then press Right to confirm keyboard navigation reaches an icon.
  3. Switch to List View and Tab into its file pane as a visible-focus control.

- Expected Behavior:
  Keyboard focus in the file pane should have a visible marker before the user moves among files.

- Basis for Expected Behavior:
  AT-SPI reported focus in Icon View and the Right key selected a folder; List View displayed an orange focus outline on its first row under Tab focus.

- Actual Behavior:
  The focused Icon View pane showed no visible focus outline or focused item before Right was pressed. List View displayed a focused-row outline.

- Affected Workflow and User Impact:
  Keyboard users cannot see where focus has landed in the tested Icon View state until they take another navigation action.

- Reproducibility:
  Consistently reproducible

### BUG-014: A second folder double-click is ignored within GTK's double-click interval

- Environment and Preconditions:
  Pinned Caja 1.29.1 ran in Icon View on Ubuntu 22.04.3/Xorg. Two disposable folders, double-A and double-B, were visible in the same parent window. GTK reported an effective 400 ms double-click interval and 5-pixel distance.

- Steps to Reproduce:
  1. In a pinned Caja Icon View folder containing double-A and double-B, read GTK's effective 400 ms double-click time and 5-pixel distance.
  2. Double-click double-A with a 60 ms click gap, return to the parent, and start a double-click on double-B 218 ms after A's double-click ended.
  3. Confirm B remains selected in the parent; after waiting beyond 400 ms, double-click the same B icon as a control.

- Expected Behavior:
  Each completed double-click on a different folder icon should open that folder, including a second double-click made shortly after returning from the first folder.

- Basis for Expected Behavior:
  The same B icon opened after the GTK interval elapsed; the upstream fix for the double-click counter identifies suppression during the interval, and the user's two 60 ms-spaced clicks were a valid double-click.

- Actual Behavior:
  A's double-click ended at guest time 1795185383584 ms. B's started 218 ms later and ended at 1795185383931 ms, but Caja only selected B and remained in the parent. After a longer delay, an identical B double-click opened B.

- Affected Workflow and User Impact:
  Rapid navigation between folders can require the user to wait and double-click the second folder again.

- Reproducibility:
  Consistently reproducible
