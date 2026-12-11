# Bug QA Report

## Basic Information

**Software Under Test:** KeePassXC

**Software Version:** 2.8.0-snapshot, pinned commit f218280c07eb25d5a3b7d3419b846d0ed4de472d

**Shared Test Environment:** Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic x86_64, GNOME on Xorg :0 at 1920x1080, LANG=en_US.UTF-8. Installed target packages included Qt 6.2.4 (libqt6core6 6.2.4+dfsg-2ubuntu1.1) and Botan 2.19.1 (libbotan-2-19 2.19.1+dfsg-2ubuntu1). Guest system zone Asia/Hong_Kong. Test commands used TZ=UTC.

## Bug List

### BUG-001: Opening a 2.7.12 database with Argon2d memory 9216 MiB fails to calculate its key

**Environment and Preconditions:**

A private copy of Demo Passwords was saved by the official KeePassXC 2.7.12 AppImage as argon9216.kdbx with Argon2d, 6 rounds, 9216 MiB memory and 4 threads. The same password reopened this saved file in 2.7.12. The target was the pinned 2.8.0-snapshot GUI on an Ubuntu guest with about 30 GiB available RAM.

**Steps to Reproduce:**

1. In KeePassXC 2.7.12, open the private database copy and set Database Settings > Security > Encryption Settings > Advanced to Argon2d, 6 rounds, 9216 MiB memory and 4 threads; save argon9216.kdbx.
2. Confirm the saved file opens with the same password in 2.7.12; the recorded CLI readback listed Sample Entry and the expected groups.
3. Close 2.7.12. Open that exact saved file in the pinned KeePassXC 2.8.0-snapshot desktop GUI, enter the same password and click Unlock.

**Expected Behavior:**

The unchanged password should open the saved database and expose its entries in 2.8.0.

**Basis for Expected Behavior:**

The exact saved KDBX file opened with that password in 2.7.12 immediately after the settings change. This is a compatibility expectation for the same database and password, rather than an assumption about an arbitrary fixture.

**Actual Behavior:**

The 2.8.0 GUI stayed locked and showed 'Error while reading the database: Unable to calculate database key:' with no explanation after the colon. Its application log recorded 'Argon2 error: Invalid Argon2 M parameter in argon2:./src/lib/pbkdf/argon2/argon2.cpp'. The 2.7.12 control readback succeeded.

**Affected Workflow and User Impact:**

The saved database's entries were inaccessible through the pinned 2.8.0 GUI in the recorded check, although the file remained readable in 2.7.12.

**Reproducibility:**
  Consistently reproducible

### BUG-002: Cancelling Save Search still stores the typed search name

**Environment and Preconditions:**

The pinned 2.8.0-snapshot desktop GUI was open on an unlocked test database containing an entry titled lower. The current search term was lower and showed one result. Before the action, the exported database did not contain a saved search named sys002-unique-cancel-control.

**Steps to Reproduce:**

1. In the unlocked database, enter lower in the search bar and confirm the single lower entry is shown.
2. Click the Save Search icon; enter the unique name sys002-unique-cancel-control in the Save Search dialog.
3. Click Cancel, then save the database and export it with the pinned keepassxc-cli export command. Compare the KPXC_SavedSearch metadata with a pre-action export.

**Expected Behavior:**

Cancel should dismiss the dialog without creating a saved search under the typed name.

**Basis for Expected Behavior:**

The Save Search dialog presents distinct Save and Cancel buttons; Cancel conventionally abandons the pending creation. The pre-action export provides an exact absence control.

**Actual Behavior:**

After Cancel, the exported KPXC_SavedSearch JSON includes "sys002-unique-cancel-control": "lower", which was absent before. Screenshots show the unique name beside the Cancel button and the dismissed dialog.

**Affected Workflow and User Impact:**

A user trying to discard a named search instead leaves it stored in the database, creating unwanted search metadata and potentially persisting a sensitive search term.

**Reproducibility:**
  Consistently reproducible

### BUG-003: CLI merge restores an entry despite a later deletion marker for the same UUID

**Environment and Preconditions:**

Two real KDBX databases were prepared on the pinned build. The destination was imported by keepassxc-cli from a KeePass XML fixture with a DeletedObject marker at 2026-11-19T04:53:07Z for UUID uYLYWYwnRUOn6BphmBKRZA==. Its source counterpart held the lower entry with that UUID and LastModificationTime 2026-11-19T04:39:39Z. Both used the test password qa-fixture.

**Steps to Reproduce:**

1. Import the supplied deleted-merge-deleted.xml with the pinned CLI, then export and confirm the destination has a DeletedObject marker but no active lower entry for the UUID.
2. Confirm the source database still finds lower, while the destination does not; run keepassxc-cli merge --dry-run -s destination.kdbx source.kdbx.
3. Run keepassxc-cli merge -s destination.kdbx source.kdbx, then export the destination and compare active Entry and DeletedObject UUIDs with the pre-merge export.

**Expected Behavior:**

A merge should honor the destination deletion made later than the source entry modification and must not produce the same UUID as both active and deleted.

**Basis for Expected Behavior:**

The KDBX DeletedObjects marker records deletion by UUID and time; the fixture and real pre-merge export show its deletion time is later than the source entry modification. The same UUID cannot consistently be active and deleted in a merged database.

**Actual Behavior:**

Before merge, lower was absent and its UUID appeared only in DeletedObjects. The real CLI merge reported Added lower; afterward, export shows lower active with UUID uYLYWYwnRUOn6BphmBKRZA== while the same UUID remains in DeletedObjects. A post-merge CLI search also finds lower.

**Affected Workflow and User Impact:**

A deleted credential can reappear in the merged database, and the conflicting deletion marker leaves synchronization state ambiguous.

**Reproducibility:**
  Consistently reproducible

- Additional Observation:
  KeePassXC Remote Sync using only local cp download/upload commands reported success, but ExternalAdded reappeared in the local GUI and XML after sync. This is the permanent-deletion branch of the same entry-resurrection observation. Before deletion, the same-origin shared KDBX contained ExternalAdded; after disabling the recycle bin and permanently deleting it locally, the local XML had a DeletedObject timestamp and no ExternalAdded while shared XML retained the entry.

### BUG-004: Saving a database backup makes the next save of the original trigger a false external-modification warning

**Environment and Preconditions:**

The pinned KeePassXC 2.8.0-snapshot desktop GUI had controlled.kdbx open with two dummy entries. The original file was 2,190 bytes with mtime 1795064609. A separate writable backup path, backup-sys002.kdbx, did not yet exist.

**Steps to Reproduce:**

1. Open controlled.kdbx in the pinned GUI and use Database > Save Database Backup to save a distinct backup-sys002.kdbx in the same directory.
2. Confirm the original file remains 2,190 bytes at mtime 1795064609 while the new backup exists; keep the original database tab open.
3. Add a dummy entry titled backup-test-entry to the original and press Ctrl+S to save it.

**Expected Behavior:**

Saving a separate backup should not mark the unchanged original database as externally modified; the new entry should save to the original without a reload/conflict prompt.

**Basis for Expected Behavior:**

The dialog labels the action Save Database Backup and writes a distinct path. The original file size and mtime remained unchanged, and the database continued displaying its original entries immediately after the backup.

**Actual Behavior:**

The GUI displayed a Reload database dialog stating that controlled.kdbx was modified externally, offering Overwrite, Merge, Discard, and Cancel. A post-warning stat still showed the original at 2,190 bytes and mtime 1795064609, while the separate backup was 2,206 bytes with a later mtime.

**Affected Workflow and User Impact:**

A routine backup creates a false conflict on the next save. The user must make an unnecessary overwrite/merge/discard choice before the original database can be saved, risking confusion or discarded edits.

**Reproducibility:**
  Consistently reproducible

### BUG-005: Bitwarden passkey import changes a non-UUID credential ID

**Environment and Preconditions:**

The pinned GUI imported a disposable Bitwarden JSON with one UUID credentialId and one b64.YWJjZGVmZ2g credentialId. The resulting database was saved and exported for field comparison.

**Steps to Reproduce:**

1. Import the two-passkey Bitwarden JSON in the pinned GUI and save the database.
2. Export the database and inspect KPEX_PASSKEY_CREDENTIAL_ID for each imported entry.

**Expected Behavior:**

Both credential IDs should retain their represented bytes after import; the UUID item should provide a control for field mapping.

**Basis for Expected Behavior:**

The source JSON supplies the exact two credentialId values, and the UUID control was preserved as its expected base64url representation.

**Actual Behavior:**

The b64.YWJjZGVmZ2g item was imported without an error, but its saved KPEX_PASSKEY_CREDENTIAL_ID was tkI rather than the encoded abcdefgh payload YWJjZGVmZ2g. The source issue's all-zero value was not observed.

**Affected Workflow and User Impact:**

An imported passkey entry can hold a different credential ID from the source export, risking later authentication failure.

**Reproducibility:**
  Consistently reproducible

### BUG-006: Remote Sync removes a client's saved synchronization configuration

**Environment and Preconditions:**

The pinned GUI used disposable same-origin client and shared KDBX copies. The client had a saved Local Sync A2 configuration using only local cp commands; the shared copy had no Remote Sync entry.

**Steps to Reproduce:**

1. Save Local Sync A2 in the client and reopen Remote Sync settings to confirm it is present.
2. Save a later metadata description in the shared copy while its Remote Sync list is empty.
3. Run Local Sync A2 in the client, then reopen its Remote Sync settings immediately and again after saving.

**Expected Behavior:**

Synchronizing database content should retain the client's local Remote Sync configuration.

**Basis for Expected Behavior:**

The client configuration existed before sync and the shared copy's empty list was a separate local state; the sync command was a normal local-file transfer.

**Actual Behavior:**

KeePassXC reported successful synchronization, but the client's Remote Sync list became empty and stayed empty after save and reopen.

**Affected Workflow and User Impact:**

A user loses the saved sync configuration after synchronizing and must recreate it to continue using the workflow.

**Reproducibility:**
  Consistently reproducible

### BUG-007: Accepting unchanged Database Settings marks the database dirty

**Environment and Preconditions:**

A disposable database was open and saved in the pinned KeePassXC GUI, with the Save action disabled.

**Steps to Reproduce:**

1. Open Database Settings and press OK without changing a visible field.
2. Observe the database dirty marker and Save action.
3. Save, reopen Database Settings, press Cancel without edits, and compare the same indicators.

**Expected Behavior:**

Accepting settings with no changes should leave the saved database clean.

**Basis for Expected Behavior:**

The before state was clean, and the otherwise equivalent Cancel control left Save disabled.

**Actual Behavior:**

The no-edit OK marked the database dirty and enabled Save; the no-edit Cancel control did not.

**Affected Workflow and User Impact:**

A no-op settings visit prompts an unnecessary database save and can interfere with users tracking real changes.

**Reproducibility:**
  Consistently reproducible

### BUG-008: Removing a tag from the sidebar changes an entry without adding history

**Environment and Preconditions:**

A disposable entry had a test-tag and recorded history in the pinned GUI. Editing the tag through the entry editor had already produced a new history row at 14:04:06.

**Steps to Reproduce:**

1. Confirm the entry history contains the 14:04:06 editor change and earlier rows.
2. Remove test-tag through the Searches and Tags sidebar context menu, confirm, and reopen the entry's history.

**Expected Behavior:**

A tag removal that changes the entry should preserve a history version of the prior tag state.

**Basis for Expected Behavior:**

The editor-based tag change made such a version, and the pre-removal history provides the exact comparison state.

**Actual Behavior:**

The current row changed to 14:06:42, but no 14:04:06 stored history row was added; only the two older rows remained.

**Affected Workflow and User Impact:**

A user cannot restore the immediately previous tag state from entry history after this sidebar action.

**Reproducibility:**
  Consistently reproducible

- Additional Observation:
  After deleting the active custom icon through database settings and saving, the current entry lost CustomIconUUID but still had only four stored history entries. This verifies the deletion branch's missing history snapshot, not the separate favicon-download branch. Before the database-settings icon deletion, the saved Baseline entry had a custom icon and four stored history entries.

### BUG-009: Health Check shows raw entry placeholders instead of resolved values

**Environment and Preconditions:**

The pinned GUI held two disposable entries titled {URL:HOST}: {USERNAME}, with different URLs and usernames. The ordinary entry list showed resolved values.

**Steps to Reproduce:**

1. Confirm the two ordinary list titles show each entry's URL host and username.
2. Open Database Reports > Health Check and inspect the same entries and the reused-password hover explanation.

**Expected Behavior:**

Health Check should display the same resolved entry titles shown in the normal entry list.

**Basis for Expected Behavior:**

The normal list resolves the placeholders for those exact entries, establishing their expected display text.

**Actual Behavior:**

Health Check displayed literal {URL:HOST}: {USERNAME} for both entries and repeated those literals in the hover explanation.

**Affected Workflow and User Impact:**

A user cannot distinguish affected entries by the report's displayed title when reviewing password-health findings.

**Reproducibility:**
  Consistently reproducible

### BUG-010: Configured Ctrl+M fails to toggle the menubar

**Environment and Preconditions:**

In the pinned Ubuntu/Xorg GUI, Shortcuts settings showed Toggle Show Menubar bound to Ctrl+M. The menu could be shown or hidden through ordinary controls.

**Steps to Reproduce:**

1. Verify Ctrl+M is assigned to Toggle Show Menubar in settings.
2. Press Ctrl+M while the menubar is visible, then while it is hidden; compare with pressing Alt in the hidden state.

**Expected Behavior:**

The configured shortcut should toggle the menubar visibility in either state.

**Basis for Expected Behavior:**

The GUI lists the action and shortcut explicitly, and Alt demonstrates that the hidden menu remains available.

**Actual Behavior:**

Ctrl+M did not change the menubar in either state; Alt opened the Database menu after hiding.

**Affected Workflow and User Impact:**

Keyboard users cannot use the configured toggle to restore or hide the menubar.

**Reproducibility:**
  Consistently reproducible

### BUG-011: Restoring entry history loses a custom Auto-Type sequence

**Environment and Preconditions:**

A disposable entry in the pinned GUI had a saved custom Auto-Type sequence {USERNAME}{TAB}{PASSWORD}{ENTER}. A later Notes edit created a distinct history row.

**Steps to Reproduce:**

1. Save and reopen the entry to verify the custom sequence is selected and populated.
2. Make a Notes edit, then restore the earlier history version containing the custom sequence.
3. Inspect the Auto-Type tab before OK, accept the restore, and reopen the entry.

**Expected Behavior:**

Restoring the earlier version should restore its custom Auto-Type sequence as well as its other fields.

**Basis for Expected Behavior:**

The initial saved/reopened version had the exact custom sequence, and the history row represents that version.

**Actual Behavior:**

After restore the custom radio remained selected but the sequence field was empty; after OK and reopen, the entry inherited the group default instead.

**Affected Workflow and User Impact:**

Restoring an entry can silently discard its intended Auto-Type keystroke sequence.

**Reproducibility:**
  Consistently reproducible

### BUG-012: KeeShare re-import reports success but leaves a recreated group empty

**Environment and Preconditions:**

The pinned GUI used an independent one-entry local KDBX source containing SharedEntry and a disposable receiving database. KeeShare used the same local file and password in both attempts.

**Steps to Reproduce:**

1. Import the local source into a KeeShare group named ShareTrial2 and verify SharedEntry appears.
2. Permanently delete ShareTrial2, recreate it, and import the identical source with the same local password.
3. Inspect the recreated group and independently confirm SharedEntry still exists in the source.

**Expected Behavior:**

Re-importing the unchanged source into a newly recreated group should restore SharedEntry.

**Basis for Expected Behavior:**

The first import succeeded with the exact same KDBX and password, and the source retained the entry.

**Actual Behavior:**

KeePassXC displayed Imported from the file after the second import, but the recreated group contained zero entries.

**Affected Workflow and User Impact:**

A user can be told a local shared file imported successfully while its entries remain absent.

**Reproducibility:**
  Consistently reproducible

### BUG-013: Typing over selected search text and pressing Enter opens a stale entry

**Environment and Preconditions:**

The pinned GUI was reopened on a disposable database. The search field held selected text is:expired-3; ExpiredTarget was the only visible result.

**Steps to Reproduce:**

1. Reopen and unlock the database, leaving the existing search text selected and ExpiredTarget as the only result.
2. Without clicking the field, type Test and press Enter immediately.

**Expected Behavior:**

The typed text should update the search; Enter should not open the entry from the previous result set.

**Basis for Expected Behavior:**

The selected search text provides an active keyboard-edit context, while ExpiredTarget was only the prior query's result.

**Actual Behavior:**

The ExpiredTarget entry editor opened instead of keeping focus on the updated search.

**Affected Workflow and User Impact:**

A keyboard search can open an unrelated previously selected entry, interrupting search and exposing the wrong record.

**Reproducibility:**
  Consistently reproducible

- Additional Observation:
  Typing the unique jsmith-eu query with 1 ms key delay and immediately pressing Enter opened previously selected alpha while the query showed one beta result. Bounded timing-sensitive positive. The same unique username search jsmith-eu showed one result, beta, and Enter after a two-second wait opened beta.

### BUG-014: A hyphen in a search query acts as an undocumented exclusion operator

**Environment and Preconditions:**

A disposable two-entry database contained usernames jsmith-na and jsmith-eu in the pinned GUI. Built-in search help documented ! but not - as an exclusion modifier.

**Steps to Reproduce:**

1. Search for na and confirm both usernames appear in the controlled database.
2. Search for -na and compare the result with the built-in search help.

**Expected Behavior:**

A literal hyphenated search term should follow the documented query syntax, or the help should disclose its exclusion meaning.

**Basis for Expected Behavior:**

The built-in help lists the exclusion modifier as ! and provides no meaning for -; the control query establishes the matching entries.

**Actual Behavior:**

The -na query excluded jsmith-na and left only jsmith-eu, behaving as an undocumented exclusion command.

**Affected Workflow and User Impact:**

Searching for ordinary hyphenated text can silently omit matching credentials.

**Reproducibility:**
  Consistently reproducible

### BUG-015: Reset settings leaves a custom Auto-Type shortcut visible in memory

**Environment and Preconditions:**

The pinned Linux GUI initially showed an empty Global Auto-Type shortcut. A disposable configuration then set Ctrl+Alt+V; keepassxc.ini recorded the corresponding key and modifiers.

**Steps to Reproduce:**

1. Set Global Auto-Type to Ctrl+Alt+V and confirm the field and configuration contain it.
2. Accept Reset settings to default and inspect the Auto-Type shortcut field and resulting configuration.

**Expected Behavior:**

After reset, the shortcut field should reflect the reset configuration's default, which was empty on this Linux build.

**Basis for Expected Behavior:**

The pre-change GUI was empty, and the reset configuration omitted GlobalAutoTypeKey and GlobalAutoTypeModifiers.

**Actual Behavior:**

The GUI still displayed Ctrl+Alt+V after the accepted reset, although the reset configuration no longer contained that shortcut.

**Affected Workflow and User Impact:**

The settings screen misstates which Auto-Type shortcut is configured until the stale state is refreshed.

**Reproducibility:**
  Consistently reproducible

### BUG-016: Unlock and Close buttons fall outside the minimum-height window

- Environment and Preconditions:
  Pinned KeePassXC f218280c on Ubuntu 22.04/Xorg. The password-and-key-file unlock view has multiple database tabs and the visible snapshot warning bar.

- Steps to Reproduce:
  1. Inspect the unlock form at its normal window height.
  2. Resize the same window to the allowed 1030 by 500 size and inspect its lower controls.

- Expected Behavior:
  The primary Unlock and Close actions remain visible or reachable within the allowed minimum-size window.

- Basis for Expected Behavior:
  The normal-height control displays both actions. A supported minimum window size should keep the primary unlock actions accessible.

- Actual Behavior:
  At normal height the Unlock and Close buttons were visible. At 1030 by 500 the password and key-file fields remained about 28 pixels high but the action buttons fell below the visible area.

- Affected Workflow and User Impact:
  The user loses visible access to the primary unlock and close actions in this window layout.

- Reproducibility:
  Consistently reproducible
