# Bug QA Report

## Basic Information

- Software Under Test: Password Safe
- Software Version: Source build pinned to commit 34a97872cf0eececf65d2c757989cb6d97950d8d; GUI identifies itself as PasswordSafe v1.25.
- Shared Test Environment: Ubuntu 22.04.3 LTS x86_64, Xorg at 1920 by 1080, wxGTK 3.0.5.1, en_US.UTF-8. The recorded observations used the fixed build and matching executable hash.

## Bug List

### BUG-001: File > Open bypasses writable-safe lock enforcement

- Environment and Preconditions:
  Use pinned Password Safe v1.25 on Ubuntu/Xorg with two disposable safes: supplied /opt/swe-gui/materials/swe-sweep-gui-sample.psafe3 for the marker check and /home/qa/work/qa0219-second.dat for the concurrent-open check. Only synthetic entries are used.

- Steps to Reproduce:

  1. Launch the pinned Password Safe GUI without an open safe. Choose File > Open, enter /opt/swe-gui/materials/swe-sweep-gui-sample.psafe3, and unlock it.

  2. Confirm the status bar says R/W and list the material directory while the safe remains open. Close Password Safe.

  3. Launch Password Safe normally with that same safe as its startup argument, unlock it, and list the same directory while it remains open.

  4. For the concurrent-open variant, keep process A's qa0219-second.dat open R/W with its .plk file present. Start process B with the same file; decline its lock-removal prompt and confirm its explicit read-only warning and R-O status.

  5. In B, choose Close Database, then File > Open for the same path and unlock without exiting B or overriding the lock. Inspect B's status and a synthetic entry's Edit menu while A remains open. Do not commit a second writer's edits.


- Expected Behavior:
  File > Open should create a lock marker for a writable safe and continue to honor another process's existing writer lock until explicitly overridden.


- Basis for Expected Behavior:
  Normal startup-open of the identical sample safe creates a .plk marker. In the concurrent test, B's first open of the same file correctly reports A's lock and stays R-O; A's .plk remains present throughout. The later File > Open path should preserve that protection.


- Actual Behavior:
  The sample safe opened R/W through File > Open with no .plk marker, whereas startup-open created a 128-byte marker. Separately, B initially opened qa0219-second.dat R-O because A held its lock, then B's in-process Close and File > Open changed it to R/W and enabled Edit Entry while both processes and A's .plk remained present.


- Affected Workflow and User Impact:
  A second process can expose writable controls for a safe already open by a writer. No concurrent write or data collision was attempted; the confirmed failure is lock enforcement and edit access.


- Reproducibility:
  Consistently reproducible

### BUG-002: Enabling Case Sensitive search leaves a Case Insensitive tooltip

- Environment and Preconditions:
  Unlock the supplied safe, show the Find bar, and begin with its Case Sensitive control off.

- Steps to Reproduce:

  1. Hover the Case Sensitive control and note the off-state tooltip.

  2. Click the control once to turn it on, then hover the same control again without closing the Find bar.


- Expected Behavior:
  The enabled control's explanatory tooltip should identify case-sensitive search rather than case-insensitive search.


- Basis for Expected Behavior:
  The GUI presents a Case Sensitive search control whose visible enabled state changes after the click. A tooltip describing the opposite state contradicts that control's own setting; the off-state hover is the direct control.


- Actual Behavior:
  The enabled control still displayed the tooltip `Case Insensitive Search`, the same wording shown before the toggle.


- Affected Workflow and User Impact:
  The Find bar gives contradictory guidance about its active matching mode. Search matching itself was not assessed in this observation.


- Reproducibility:
  Consistently reproducible

### BUG-003: Closing an untouched Edit Entry dialog prompts to discard changes

- Environment and Preconditions:
  On the pinned Linux GUI, unlock a writable disposable safe with an existing saved entry. A separate comparison uses a two-entry synthetic safe (master password `QA0012-export-test-2026`).

- Steps to Reproduce:

  1. Open Edit Entry on a saved entry and immediately click Cancel without editing any field. Inspect the warning and choose Discard.

  2. Reopen the same entry untouched and close it with the titlebar X. Compare with a deliberately changed title before Cancel.

  3. In the second safe, repeat immediate Cancel from Basic on two saved entries, including a simple Title/Password entry; inspect the Dates and Times state separately.

- Expected Behavior:
  An untouched Edit Entry dialog should close without a discard-changes prompt. A deliberately edited dialog may legitimately ask before discarding values.

- Basis for Expected Behavior:
  The warning asserts `One or more values have been changed`, although no value was edited in the target routes. The deliberate title edit produces the expected legitimate warning. In the second safe, the file hash stayed unchanged after Discard and the simple-entry route did not depend on the old issue #935 Recurring-checkbox premise.

- Actual Behavior:
  Immediate Cancel and titlebar X on the first untouched entry both showed `One or more values have been changed. Do you want to discard the changes?` Immediate Cancel on both saved entries in the second safe showed the same warning. The inspected Dates and Times tab showed Never selected and Recurring unchecked.

- Affected Workflow and User Impact:
  Routine entry inspection produces a false data-loss prompt, making it harder to distinguish a real pending edit. No stored change or credential loss was observed.

- Reproducibility:
  Consistently reproducible

### BUG-004: Moving an entry into an empty group leaves the Properties empty count stale

- Environment and Preconditions:
  On the pinned Password Safe v1.25 Ubuntu 22.04.3 Xorg desktop, unlock the writable disposable sample safe. It has two entries at the root before this test.

- Steps to Reproduce:

  1. Right-click blank space in Tree View, choose Add Group, name the group `qa-group-0355`, and press Enter.

  2. Choose File > Properties and note `Number of Groups: 1 (1 of which is empty)`; close Properties.

  3. Select an existing root entry, open Edit Entry with Ctrl+Enter, set Group to `qa-group-0355`, and click OK.

  4. Expand `qa-group-0355` to confirm the entry is nested under it, then reopen File > Properties.


- Expected Behavior:
  Properties should show one group with zero empty groups once the entry is inside it.


- Basis for Expected Behavior:
  The Tree View visibly contains an entry under `qa-group-0355`; an empty group has no entries. Properties correctly reported the group as empty before the entry was assigned. Upstream issue #1667 describes the same inconsistent count.


- Actual Behavior:
  The tree showed the entry nested under `qa-group-0355`, but Properties continued to display `Number of Groups: 1 (1 of which is empty)`. Its last-saved timestamp advanced after the edit. The safe was not reopened in this observation. In a separate Add Entry control on a new empty group, the count correctly changed from one empty group to zero.


- Affected Workflow and User Impact:
  After moving an existing entry into an empty group, the Properties summary overstates the number of empty groups. The separate Add Entry route updated correctly; no entry loss or saved-data corruption was observed.


- Reproducibility:
  Consistently reproducible

### BUG-005: Browse to URL ignores the configured Firefox private-window argument

- Environment and Preconditions:
  On the pinned Password Safe v1.25 Ubuntu 22.04.3 Xorg desktop, unlock the disposable safe. In Options > Miscellaneous set Alternate Browser to `/usr/bin/firefox` and Browser Command Line parameters to `--private-window`, then click OK. The test entry has URL `http://127.0.0.1:8765/qa0331`; the local page need not be available to inspect browser privacy mode.

- Steps to Reproduce:

  1. Select the test entry and invoke Browse to URL from Password Safe.

  2. Inspect the Firefox window's privacy indicator and the main Firefox process command line.

  3. As a control on the same desktop, invoke `/usr/bin/firefox --private-window about:blank` directly and compare the new window's privacy indicator.


- Expected Behavior:
  Browse to URL should use the configured browser argument and open the entry URL in a Firefox Private Browsing window.


- Basis for Expected Behavior:
  The accepted Options dialog explicitly associates `--private-window` with Browser Command Line parameters. Direct invocation of the same executable with that argument opens a visibly marked Private Browsing window on this VM; upstream issue #1411 reports this precise setting being ignored on Linux.


- Actual Behavior:
  The Password Safe action opened `http://127.0.0.1:8765/qa0331` in an ordinary Firefox window. Its main process command line contained the URL without `--private-window`. The direct control opened a second window titled `Mozilla Firefox Private Browsing` with the purple Private browsing indicator. The test URL was unavailable, so the ordinary window displayed a connection error; that page error is not the reported defect.


- Affected Workflow and User Impact:
  A user who configures private browsing for stored URLs can unintentionally open them in an ordinary browser session. This observation establishes the missing private mode for this launch; it does not assess browsing-history persistence or other browser executables.


- Reproducibility:
  Consistently reproducible

### BUG-006: v2 export of a fresh one-entry safe reopens as four malformed entries

- Environment and Preconditions:
  On the pinned Password Safe v1.25 Ubuntu 22.04.3 Xorg desktop, create a new writable safe using a disposable master password. Add and save one entry with Title `QA0012-alpha`, Username `user0012`, a nonempty password, URL `https://example.invalid/qa0012`, Email `qa0012@example.invalid`, and notes. The retained synthetic fixture uses master password `QA0012-export-test-2026`.

- Steps to Reproduce:

  1. Close and reopen the source .psafe3 with its master password. Confirm it lists one entry and its Edit Entry dialog retains the basic fields.

  2. Choose File > Export To > v2 format, save as a new .dat file, and provide the same master password for the export.

  3. Close the source safe and open the exported .dat in the same Password Safe GUI with that password. Inspect the entry count and open the first exported entry's Edit Entry dialog.


- Expected Behavior:
  The v2 file should reopen with the one source entry and its supported basic fields intact; exporting a database format should preserve the records it claims to export.


- Basis for Expected Behavior:
  The GUI explicitly offers `Export To > v2 format`, then accepts the exported file and password as a database. The saved source safe reopens correctly in the same build. Upstream issue #1438 described a similar symptom but its reporter later withdrew the old-database claim; this fresh-safe result is supported by its own source/export comparison, not by that withdrawn claim.


- Actual Behavior:
  The exported .dat opened as four entries instead of one. Three rows had empty titles and the fourth was titled `user0012` rather than `QA0012-alpha`. In the first exported row, Title, Username, URL and Email were blank and Password showed one mask character. Reopening the source .psafe3 showed one intact `QA0012-alpha [user0012]` entry with its original fields. Other fields of the remaining exported rows were not inspected.


- Affected Workflow and User Impact:
  Users exporting to v2 for another client may receive a database with extra malformed entries and missing or misassigned visible fields. The retained files are synthetic and do not contain real credentials.


- Reproducibility:
  Consistently reproducible

### BUG-007: Add Entry saves duplicate group/title/username keys that Edit Entry rejects

- Environment and Preconditions:
  On the pinned Password Safe v1.25 Ubuntu 22.04.3 Xorg desktop, open a writable disposable safe with one entry titled QA0205-control in the empty group and with an empty username. The retained synthetic fixture uses master password `QA0012-export-test-2026`.

- Steps to Reproduce:

  1. Confirm the safe initially contains one QA0205-control [] row; use Add Entry to add another entry with empty Group, Title QA0205-control, empty Username, and a valid Password.

  2. Save the safe and observe two QA0205-control [] rows. In Edit Entry for a different entry, enter the same empty Group, QA0205-control Title and empty Username, then choose OK.

  3. Dismiss the duplicate-key error, close Password Safe, reopen the saved safe, and confirm the two QA0205-control [] rows remain.


- Expected Behavior:
  Add Entry should reject a duplicate group/title/username key under the same uniqueness rule applied by Edit Entry.


- Basis for Expected Behavior:
  The same pinned GUI's Edit Entry route explicitly rejects the key with `An entry or shortcut with the same Group, Title and Username already exists`. Upstream issue #1209 documents the Add/Edit inconsistency. The identical key is the relevant comparison; entry passwords are not part of the error's uniqueness rule.


- Actual Behavior:
  Add Entry accepted a second QA0205-control [] entry, changing the status from R/W 2 to R/W 3. Edit Entry rejected the same key with the `Duplicate entry` dialog. Both same-key rows remained visible after closing and reopening the safe; the retained encrypted file hashes to `97f2892587bd9d9ffbde6fa651afeeeac15d40720cd461ce7ba83d4eadee2209`.


- Affected Workflow and User Impact:
  The Add Entry route can persist entries that the editor considers duplicates, leaving two rows with indistinguishable group/title/username labels. No overwrite or credential loss was observed.


- Reproducibility:
  Consistently reproducible

### BUG-008: Clicking a Custom Field's Sensitive cell does not toggle it

- Environment and Preconditions:
  On the pinned Password Safe v1.25 Ubuntu 22.04 Xorg/GNOME desktop, open the writable synthetic sys027-full-s.psafe3 safe. Edit its SWESweepGUI Demo entry and add Custom Field Field015 with value value015 and Sensitive unchecked.

- Steps to Reproduce:

  1. In Edit Entry > Custom Fields, click the Sensitive cell in Field015's row and inspect its checkbox and displayed value.
  2. Select the same field, choose Edit, check Sensitive in Edit Custom Field, confirm, then save and reopen the entry as a control.

- Expected Behavior:
  Clicking the visible Sensitive cell should toggle the same field state that the Edit Custom Field checkbox changes.

- Basis for Expected Behavior:
  The pinned GUI displays a Sensitive column with a checkbox for each custom field, and its Edit Custom Field dialog exposes the same named checkbox. The working Edit control shows that the state is available for this field. Upstream issue #1793 reports the wx list-cell hit-test failure; the fixed build uses wx 3.0.5.1, within the issue's affected pre-3.2.7 range.

- Actual Behavior:
  Clicking Field015's Sensitive cell left its checkbox empty and value015 visible. The Edit Custom Field checkbox did change the state; after saving and reopening, the list showed Sensitive checked and the value masked.

- Affected Workflow and User Impact:
  The direct list-cell control does not protect an existing custom-field value. Users must open the field editor to set Sensitive; the tested value was synthetic and no disclosure beyond the visible field was demonstrated.

- Reproducibility:
  Consistently reproducible

### BUG-009: Quit commands leave Password Safe running while Unlock Database is modal

- Environment and Preconditions:
  On the pinned Password Safe v1.25 Ubuntu 22.04 Xorg/GNOME desktop, open a disposable safe, enable the one-minute idle database lock, wait for it to lock, and restore Password Safe from its Dock icon until the modal Unlock Password Database dialog is visible. The tests used synthetic safes only.

- Steps to Reproduce:

  1. With Unlock Database visible and its password field focused, press Ctrl+Q. Check the dialog, main window and process. Unlock the same process, inspect File > Exit's Ctrl+Q label, then press Ctrl+Q again as a control.
  2. In a fresh fixed-pin process, lock the disposable safe and restore Unlock Database. Right-click the Password Safe Dock icon and select its visible Quit command. Check the windows and process; cancel Unlock and select the same Dock Quit command as a control.

- Expected Behavior:
  A visible application Quit command should close Password Safe or present a deliberate confirmation while its Unlock dialog is modal, as the same commands do after that dialog is removed.

- Basis for Expected Behavior:
  The pinned File menu advertises Exit Ctrl+Q, and the desktop Dock menu advertises Quit. In each same-process control, the identical command ended Password Safe after the modal Unlock state was removed. Upstream issues #358 and #1221 describe the locked-dialog exit routes.

- Actual Behavior:
  With Unlock Database modal, Ctrl+Q left the dialog, main window and PID 21405 present. After unlock, Ctrl+Q ended that PID. In a separate process, Dock Quit with Unlock modal left both windows and PID 24834 present; after Cancel, the same Dock Quit ended PID 24834.

- Affected Workflow and User Impact:
  Users cannot exit the locked application through the tested keyboard or Dock Quit route until they first unlock or dismiss the password dialog. No database change, credential exposure or data loss was observed.

- Reproducibility:
  Consistently reproducible

- Additional Observation:
  On 2026-11-19T14:58:41Z, enable the tray icon in the pinned v1.25 Ubuntu22.04 Xorg/GNOME safe, press Ctrl+J, select tray Unlock, reopen the tray menu and click its visibly enabled Quit. With Unlock Database modal, the visibly enabled tray Quit command left the dialog and PID 201874 alive. After Cancel dismissed Unlock, selecting the same tray Quit exited PID 201874. The enabled Quit command is ineffective while Unlock Database is modal. No database change or credential exposure was observed.

### BUG-010: A filtered entry list stays empty after Undo restores a matching title

- Environment and Preconditions:
  Pinned Password Safe v1.25 on Ubuntu22.04 Xorg/GNOME, disposable qa0068-switch.psafe3 in Flattened List/Grid, with a Session filter matching Group/Title contains QA0205 (case insensitive) and QA0205-control initially matching.

- Steps to Reproduce:

  1. With the recorded Session filter active, edit the matching title to QANOMATCH-0185 and commit the edit.
  2. Inspect the filter and the nonmatching title with the filter temporarily disabled, then reapply the same filter and press Ctrl+Z.
  3. Observe the empty filtered list; disable the filter to inspect the restored title and reapply the same filter to check its matching row.

- Expected Behavior:
  After Undo restores a title matching the active filter, the filtered list should display that entry without requiring the filter to be reapplied.

- Basis for Expected Behavior:
  The title is visibly restored, and the same unchanged filter displays the row when reapplied. These in-run controls establish that the data matches the filter.

- Actual Behavior:
  Undo can restore the entry title to QA0205-control while the active filtered grid remains empty. Turning the filter off exposes the restored title; reapplying the same filter displays the matching row. The matching row also restored normally in other observations, so the stale-grid outcome is intermittent.

- Affected Workflow and User Impact:
  The observed list hides an entry whose restored title matches the active filter, leaving the user to refresh the filter manually. No saved-data loss was observed.

- Reproducibility:
  Intermittent
