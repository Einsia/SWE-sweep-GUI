# Bug QA Report

## Basic Information

- Software Under Test: BleachBit
- Software Version: BleachBit 6.0.2, source build pinned to commit 895433b0370c849f52bdda3f545bd583cfe904d9.
- Shared Test Environment: Checks on Ubuntu 22.04.3/Xorg used Python 3.10.12 (python3 metapackage 3.10.6-1~22.04.1) and GTK 3.24.33. Other checks ran on Ubuntu 22.04/Xorg. Process checks used python3-psutil 5.9.0 where specified; the process fallback check deliberately had no psutil.

## Bug List

### BUG-001: Cleaning Chromium snap Cache deletes bookmarks, preferences, and extension files

- Environment and Preconditions:
  BleachBit 6.0.2 on the recorded Ubuntu desktop. Chromium snap 157.0.8103.50 was closed. A disposable snap profile at ~/snap/chromium/common/chromium/Default held a Bookmarks file with a QA bookmark, a Preferences file, an extension manifest, and a Cache file. The route was BleachBit CLI; only chromium.cache was selected. Ubuntu python3-psutil 5.9.0 supported the application process check.

- Steps to Reproduce:
  1. Create the disposable Chromium snap profile files and record their SHA256 values.
  2. Run BleachBit --clean chromium.crash_reports as a control; verify it removes its crash-report fixture while the bookmark, preference, and extension files retain their hashes.
  3. Run BleachBit --clean chromium.cache with Sessions, Site data, and Site preferences unselected; inspect output and the same files afterward.

- Expected Behavior:
  Cache cleaning removes cache data while retaining bookmarks, extensions, and unrelated preferences.

- Basis for Expected Behavior:
  The Chromium cleaner exposes Cache separately from Sessions, Site data, and Site preferences. The selected Cache description says it deletes web cache; the other profile state is outside the selected option.

- Actual Behavior:
  The Cache command returned successfully and reported deletion of Default/Bookmarks, Default/Preferences, and Default/Extensions/test-extension/1.0/manifest.json; all were absent afterward. The crash-reports control left them unchanged.

- Affected Workflow and User Impact:
  Selecting Cache on this snap profile removed disposable bookmark, preference, and extension state. This check did not measure recovery of a real user profile.

- Reproducibility:
  Consistently reproducible

### BUG-002: Trailing spaces in saved paths are stripped from Keep List and Custom targets

- Environment and Preconditions:
  A real disposable file was named “ protected file ”, including one trailing space, under /home/qa/work/bleachbit-input. The installed Options component handled the Keep List save and reload. A separate Custom file entry used the same trailing-space filename.

- Steps to Reproduce:
  1. Call set_whitelist_paths with the exact existing file path and commit the configuration.
  2. Read the component value and saved INI, then restore the installed Options component from disk.
  3. Read get_whitelist_paths again; repeat the save/reload with plain-file as a control.
  4. Save the exact file path with set_custom_paths and commit it in the v2-custom-space profile.
  5. Restore Options from disk and compare the returned path to the original; repeat in v2-custom-plain with the plain-file control.
  6. Run --preview system.custom on those v2 target and control profiles. The v3 component save/reload route also changes the path.

- Expected Behavior:
  Saved Keep List and Custom paths must retain the exact Linux filename, including a final space; Custom Preview should include the existing selected file.

- Basis for Expected Behavior:
  A trailing space changes the filename on Linux. The saved INI and plain-file controls show the intended exact paths and normal Preview behavior.

- Actual Behavior:
  The saved component value and INI ended with the space, but get_whitelist_paths after restore returned the same path without that space. The plain-file control was unchanged. In the Custom path profile, the same space was stripped after reload, and the real CLI Preview listed zero files while its plain-path control listed one.

- Affected Workflow and User Impact:
  The Keep List points to a different filename after reload; the Custom cleaner omits an existing selected file from Preview.

- Reproducibility:
  Consistently reproducible

### BUG-003: An unreadable cookie Keep List prevents the Cookies pane from loading

- Environment and Preconditions:
  An isolated cookie_keep_list.json contained ["example.com"] and had file mode 000, making it unreadable to the ordinary qa user. The installed GTK CookieManagerPane was constructed through its actual component interface.

- Steps to Reproduce:
  1. Load the same JSON from a readable control profile and confirm the GTK pane presents one checked example.com row.
  2. Set the target cookie_keep_list.json to mode 000 and construct CookieManagerPane with that profile.
  3. Inspect the pane construction result and traceback.

- Expected Behavior:
  The Cookies pane should handle a read error and remain available for managing saved hosts.

- Basis for Expected Behavior:
  The Cookies pane is the UI for managing saved hosts. A read error in one saved file should be handled without making that management page unavailable; the readable control establishes the normal pane path.

- Actual Behavior:
  The control loaded one checked host. The unreadable target exited during CookieManagerPane construction with PermissionError from load_keep_list opening cookie_keep_list.json, so no usable pane was produced.

- Affected Workflow and User Impact:
  A user with an unreadable saved list cannot open this cookie-management pane through the tested GTK component route.

- Reproducibility:
  Consistently reproducible

### BUG-004: The Broken desktop files cleaner deletes a valid env launcher with options

- Environment and Preconditions:
  BleachBit 6.0.2 at fixed commit 895433b0370c849f52bdda3f545bd583cfe904d9 on the Ubuntu 22.04 Xorg VM. An isolated HOME contains a valid .desktop launcher with Exec=env -u GTK_IM_MODULE /bin/true and a normal Exec=/bin/true launcher. Both are ordinary disposable files.

- Steps to Reproduce:
  1. Create the two launchers under ~/.local/share/applications in the isolated HOME.
  2. Run installed BleachBit --preview system.desktop_entry, then --clean system.desktop_entry.
  3. Inspect CLI output and both files.

- Expected Behavior:
  The env launcher should remain because env -u sets an environment option before executing /bin/true; the normal launcher should also remain.

- Basis for Expected Behavior:
  The desktop entry declares a valid executable command; the Broken desktop files option is for launchers that cannot run. PR 2376 patch 03 identifies env options as valid.

- Actual Behavior:
  The installed cleaner reported executable -u missing and deleted qa-env-option.desktop. The normal launcher remained.

- Affected Workflow and User Impact:
  The installed clean deleted a valid env-option desktop-entry file; menu behavior was not separately observed.

- Reproducibility:
  Consistently reproducible

### BUG-005: The Broken desktop files cleaner deletes a Hidden=true override entry

- Environment and Preconditions:
  BleachBit 6.0.2 at fixed commit 895433b0370c849f52bdda3f545bd583cfe904d9 on the Ubuntu 22.04 Xorg VM. An isolated HOME has a valid Type=Application, Name=QA Hidden Override, Hidden=true desktop entry without Exec and a normal launcher with Exec=/bin/true.

- Steps to Reproduce:
  1. Create both .desktop entries under ~/.local/share/applications.
  2. Run BleachBit --preview and --clean system.desktop_entry against the isolated HOME.
  3. Check the target and normal launcher afterward.

- Expected Behavior:
  The Hidden=true override entry should be preserved; its absence of Exec is intentional for disabling an inherited launcher.

- Basis for Expected Behavior:
  The XDG Hidden key is the desktop-entry override mechanism. PR 2376 patch 02 specifically preserves this entry; the normal launcher is the control.

- Actual Behavior:
  Preview marked the hidden entry broken for missing Exec; Clean deleted it. The normal launcher remained.

- Affected Workflow and User Impact:
  The installed clean deleted the Hidden=true override file.

- Reproducibility:
  Consistently reproducible

### BUG-006: A doubled slash bypasses a matching Keep List file and deletes it

- Environment and Preconditions:
  BleachBit 6.0.2 at fixed commit 895433b0370c849f52bdda3f545bd583cfe904d9 on the Ubuntu 22.04 Xorg VM. A disposable existing file is Keep Listed as an ordinary absolute path; Custom selects the same path spelled with // between the last directory and filename.

- Steps to Reproduce:
  1. Create protected.txt and save it as both Custom and Keep List with the same normalized spelling. Run --clean system.custom and confirm Skip.
  2. Recreate the file; change only the Custom spelling to target//protected.txt while retaining the Keep List path.
  3. Run the same installed --clean system.custom and inspect output and file state.

- Expected Behavior:
  Equivalent POSIX spellings must match the Keep List, and the protected file must remain.

- Basis for Expected Behavior:
  On Linux an internal doubled slash names the same file. The app Keep List claims to protect its exact selected file; PR 2375 patch 03 normalizes both sides.

- Actual Behavior:
  The normalized control printed Skip and retained the file. With //, the cleaner printed Delete and removed that same real file.

- Affected Workflow and User Impact:
  A protected file can be deleted when a cleaner supplies an equivalent path with doubled separators.

- Reproducibility:
  Consistently reproducible

### BUG-007: Protected-path warning misses descendants inside a .git directory

- Environment and Preconditions:
  BleachBit 6.0.2 at fixed commit 895433b0370c849f52bdda3f545bd583cfe904d9 on the Ubuntu 22.04 Xorg VM. A disposable sample-repo/.git/objects/pack directory exists. The installed protected_path.xml rules are loaded by bleachbit.ProtectedPath.check_protected_path.

- Steps to Reproduce:
  1. Create the disposable .git directory and child directories.
  2. Call the installed check_protected_path on .git, .git/objects, and .git/objects/pack.
  3. Compare an unrelated .github/workflows path.

- Expected Behavior:
  The .git protection rule should cover its descendants, not only the directory root.

- Basis for Expected Behavior:
  The installed rule for .git has depth=any; PR 2375 patch 07 states descendants must match while .github does not.

- Actual Behavior:
  The real .git root returned the protection rule, but both child paths returned null; .github also returned null.

- Affected Workflow and User Impact:
  A path chosen inside a Git metadata directory may miss the protected-path warning.

- Reproducibility:
  Consistently reproducible

### BUG-008: CLI reports success after failed Preview or Clean

- Environment and Preconditions:
  BleachBit 6.0.2 at the fixed commit on the Ubuntu VM. Two isolated Custom fixtures separately exercise an unknown cleaner operand and a deletion denied by directory permissions.

- Steps to Reproduce:
  1. Preview system.custom alone and confirm that its disposable file is listed.
  2. Preview system.custom nonexistent.foo; record the traceback and exit code.
  3. In a separate disposable profile, preview a Custom file, make its parent mode 0555, then clean it; record Errors, file state, and exit code.

- Expected Behavior:
  A CLI invocation that fails before Preview or reports a failed Clean should return a nonzero exit status.

- Basis for Expected Behavior:
  Shell exit status zero signifies successful completion; the CLI exposes Preview and Clean for automation. PR 2372 corrects failure exits.

- Actual Behavior:
  The unknown operand produced a KeyError traceback and no preview listing yet exited zero. The denied Clean printed Access denied and Errors: 1, left the file in place, and also exited zero.

- Affected Workflow and User Impact:
  Scripts relying on the process exit status cannot detect these failed preview and cleaning runs.

- Reproducibility:
  Consistently reproducible

### BUG-009: Shredding a directory symlink deletes files in its real target

- Environment and Preconditions:
  BleachBit 6.0.2 at fixed commit 895433b0370c849f52bdda3f545bd583cfe904d9 on the Ubuntu 22.04 Xorg VM. A disposable link-dir symlink points to real-dir with target.txt. The installed create_simple_cleaner route used for shredding arbitrary paths receives only link-dir.

- Steps to Reproduce:
  1. Directly call installed create_simple_cleaner and Command.execute on a plain disposable file; verify its sibling survives.
  2. Create the directory symlink and a target file under its real directory.
  3. Directly call the same installed component on the symlink; inspect generated commands and remaining fixture files.

- Expected Behavior:
  Only the selected link should be removed; the real directory and its file should remain.

- Basis for Expected Behavior:
  A symlink is a separate filesystem entry, and a shred request for it should not traverse into its target. PR 2391 patch 06 explicitly corrects this behavior.

- Actual Behavior:
  The cleaner generated a Shred command for link-dir/target.txt and deleted the real target file before removing the link; real-dir remained empty.

- Affected Workflow and User Impact:
  A user shredding a directory shortcut can irreversibly erase content in the linked directory. Only disposable fixture data was used.

- Reproducibility:
  Consistently reproducible

### BUG-010: VLC Memory dump cleaner targets a literal backslash path on Linux

- Environment and Preconditions:
  BleachBit 6.0.2 at fixed commit 895433b0370c849f52bdda3f545bd583cfe904d9 on the Ubuntu 22.04 Xorg VM. An isolated XDG_CONFIG_HOME has the real VLC crashdump at .config/vlc/crashdump and a separate literal-backslash filename .config/vlc\crashdump.

- Steps to Reproduce:
  1. Create both disposable files in the isolated profile.
  2. Run installed BleachBit --preview and --clean vlc.memory_dump with Ubuntu python3-psutil 5.9.0 present.
  3. Inspect which path was listed/deleted and which remained.

- Expected Behavior:
  The VLC Memory dump cleaner should delete .config/vlc/crashdump on Linux.

- Basis for Expected Behavior:
  The cleaner variable Profile resolves to $XDG_CONFIG_HOME/vlc; Linux path separators are /. PR 2201 patch 03 corrects the XML action.

- Actual Behavior:
  Preview and Clean selected only the literal-backslash filename; that file was deleted while the real VLC crashdump remained.

- Affected Workflow and User Impact:
  The selected VLC crash dump stays on disk after a successful-looking clean.

- Reproducibility:
  Consistently reproducible

### BUG-011: Claude Logs cleaner leaves top-level .log files behind

- Environment and Preconditions:
  BleachBit 6.0.2 at fixed commit 895433b0370c849f52bdda3f545bd583cfe904d9 on the Ubuntu 22.04 Xorg VM. An isolated HOME has ~/.claude/current.log, ~/.claude/logs/nested.log, and unrelated ~/.claude/notes.txt.

- Steps to Reproduce:
  1. Create the three disposable files.
  2. Run installed BleachBit --preview and --clean claude.logs with Ubuntu python3-psutil 5.9.0 present.
  3. Inspect all files after cleaning.

- Expected Behavior:
  Both .log files should be included by the Logs option, while notes.txt stays.

- Basis for Expected Behavior:
  The option says Delete the logs; PR 2201 patch 04 changes the top-level action to a glob that includes ~/.claude/*.log.

- Actual Behavior:
  The nested log was previewed and deleted. The top-level current.log was never listed and remained; notes.txt remained.

- Affected Workflow and User Impact:
  Top-level Claude log data remains despite a successful Logs clean.

- Reproducibility:
  Consistently reproducible

### BUG-012: Temporary-files X-lock recognition selects a display lock and skips an unrelated lookalike

- Environment and Preconditions:
  BleachBit 6.0.2 at the fixed commit on the Ubuntu VM. Disposable /tmp/.X1-lock, /tmp/aX0-lock, and ordinary temp controls were examined by the installed System cleaner component.

- Steps to Reproduce:
  1. Create disposable .X1-lock and ordinary temporary files; inspect System.whitelisted and generated tmp commands.
  2. Create disposable aX0-lock and ordinary temporary files; inspect the same installed component and generated commands.

- Expected Behavior:
  A real X display lock should be protected; an unrelated temporary filename should remain selectable.

- Basis for Expected Behavior:
  The lock convention is /tmp/.X<number>-lock. The built-in Keep List is meant to protect actual locks; PR 2391 and PR 2222 correct the two recognizer boundaries.

- Actual Behavior:
  The component selected .X1-lock for deletion but marked aX0-lock protected and omitted it. Ordinary temporary controls were selected.

- Affected Workflow and User Impact:
  The generated Temporary files command set can include an X lock and leave an unrelated temp file. No real X lock was deleted.

- Reproducibility:
  Consistently reproducible

### BUG-013: Without psutil, process checking fails on /proc/self and blocks cleaner execution

- Environment and Preconditions:
  BleachBit 6.0.2 at fixed commit 895433b0370c849f52bdda3f545bd583cfe904d9 on Ubuntu 22.04 Xorg. The packaged /opt/swe-gui/bin/bleachbit-no-psutil CLI runs the unchanged fixed application under Python -S, excluding optional system site-packages while retaining the fixed application path. A disposable Claude nested log and separate Custom file exist in an isolated HOME. The normal packaged launcher retains python3-psutil 5.9.0.

- Steps to Reproduce:
  1. Verify `python3 -S -c 'import psutil'` fails and `/opt/swe-gui/bin/bleachbit-no-psutil --version` reports 6.0.2.
  2. Run `/opt/swe-gui/bin/bleachbit-no-psutil --clean system.custom` as a control and confirm it deletes its selected file.
  3. Run `/opt/swe-gui/bin/bleachbit-no-psutil --clean claude.logs` and inspect the traceback, exit code, and log file.

- Expected Behavior:
  The /proc fallback should ignore nonnumeric entries and complete the cleaner process check.

- Basis for Expected Behavior:
  Linux /proc contains self and thread-self symlinks besides numeric PIDs. PR 2215 patch 04 adds numeric-entry filtering; the Custom control shows ordinary clean works.

- Actual Behavior:
  The Claude clean raised ValueError while converting self to a PID, reported Errors: 1 and zero deletions, left its log in place, and still exited 0.

- Affected Workflow and User Impact:
  On a system without optional psutil, application cleaners that check running processes can fail before cleaning.

- Reproducibility:
  Consistently reproducible

### BUG-014: Paths containing an equals sign lose saved hash and warning preferences

- Environment and Preconditions:
  BleachBit 6.0.2 at fixed commit 895433b0370c849f52bdda3f545bd583cfe904d9 on Ubuntu 22.04 Xorg test VM. An isolated profile has normal.xml and file=a.xml; their hashpath and protected-path warning preferences are saved through the installed Options component.

- Steps to Reproduce:
  1. Set hashpath and protected-path warning preferences for both paths using installed Options.
  2. Commit bleachbit.ini, close Options, and load it again.
  3. Compare each saved value before and after reload.

- Expected Behavior:
  Both path keys should retain their values after a restart.

- Basis for Expected Behavior:
  An equals sign is legal in a POSIX filename. PR 2374 patch 01 prevents path-derived INI keys containing it because ConfigParser splits them.

- Actual Behavior:
  The normal path retained its hash and warning preference; file=a.xml returned no hash and a false warning preference after reload.

- Affected Workflow and User Impact:
  Saved cleaner hashes or warning decisions for paths containing = disappear after restarting BleachBit.

- Reproducibility:
  Consistently reproducible

### BUG-015: A live process represented by a dangling lock symlink is missed

- Environment and Preconditions:
  BleachBit 6.0.2 at fixed commit 895433b0370c849f52bdda3f545bd583cfe904d9 on Ubuntu 22.04 Xorg test VM. The installed Cleaner running check receives a lock symlink whose target encodes the current live PID, in the format used by application lock files.

- Steps to Reproduce:
  1. Create a regular lock and a symlink to 127.0.0.1:+<current PID>.
  2. Call the installed Cleaner.is_process_running for each lock path.
  3. Replace the symlink target with an absent PID and compare.

- Expected Behavior:
  The live-PID symlink should indicate the application is running, while the absent-PID symlink should not.

- Basis for Expected Behavior:
  POSIX lock symlinks can intentionally be dangling while their target text carries the host and PID; PR 2376 patch 06 handles this form.

- Actual Behavior:
  The live-PID symlink returned false, identical to the stale-PID control; only the regular lock returned true.

- Affected Workflow and User Impact:
  A cleaner may proceed while an application using this lock format is still running.

- Reproducibility:
  Consistently reproducible

### BUG-016: Firefox crash reports are cleaned while a default-release profile has a lock

- Environment and Preconditions:
  BleachBit 6.0.2 at fixed commit 895433b0370c849f52bdda3f545bd583cfe904d9 on Ubuntu 22.04 Xorg test VM. Two isolated HOME profiles each contain a Firefox lock and a disposable crash report; one profile ends in .default and the other in .default-release.

- Steps to Reproduce:
  1. Run installed bleachbit --clean firefox.crash_reports with a qa.default profile lock.
  2. Repeat in a separate HOME with a qa.default-release profile lock.
  3. Inspect each crash report and CLI output.

- Expected Behavior:
  Either active profile lock should prevent Firefox cleaning until the browser closes.

- Basis for Expected Behavior:
  Firefox names current profiles with suffixes beyond .default; PR 2376 patch 07 checks every profile lock.

- Actual Behavior:
  The .default control blocked cleaning and kept its crash report; the .default-release target deleted its crash report despite the lock.

- Affected Workflow and User Impact:
  BleachBit can clean a Firefox profile while that profile is in use; this fixture verifies lock gating and deletion, not a live Firefox process.

- Reproducibility:
  Consistently reproducible

### BUG-017: same_user=false incorrectly hides a running process owned by another user

- Environment and Preconditions:
  BleachBit 6.0.2 at fixed commit 895433b0370c849f52bdda3f545bd583cfe904d9 on Ubuntu 22.04 Xorg. The installer starts swe-sweep-gui-cross-uid-fixture.service, leaving one observable root-owned qasleep13 process alive while qa loads two valid CleanerML fixtures with the same running rule. The qa account needs no privilege to inspect it.

- Steps to Reproduce:
  1. As qa, confirm the preprovisioned qasleep13 process is active and record its PID and root UID.
  2. Load a cleaner with a running exe rule and no same_user attribute, then check it as qa.
  3. Load the same rule with same_user="false" and compare.

- Expected Behavior:
  Explicit false should have the same cross-user process visibility as the omitted default false.

- Basis for Expected Behavior:
  CleanerML boolean attributes should be parsed as booleans; PR 2214 patch 02 fixes this attribute.

- Actual Behavior:
  The omitted-attribute control detected the root process; explicit same_user="false" stored the string "false" and failed to detect it.

- Affected Workflow and User Impact:
  A cleaner can run while a matching process owned by another user remains active.

- Reproducibility:
  Consistently reproducible

### BUG-018: Temporary files cleaner selects a memory-mapped file still in use

- Environment and Preconditions:
  BleachBit 6.0.2 at fixed commit 895433b0370c849f52bdda3f545bd583cfe904d9 on Ubuntu 22.04 Xorg test VM. A real child process memory-maps a disposable /tmp file and closes its file descriptor; a second /tmp file stays open by descriptor.

- Steps to Reproduce:
  1. Start the child and confirm the mapped file appears in /proc/PID/maps but not /proc/PID/fd.
  2. Ask the installed System tmp cleaner for its commands.
  3. Compare the mapped file, open-descriptor file, and closed file.

- Expected Behavior:
  An in-use memory-mapped file should be protected as an open file.

- Basis for Expected Behavior:
  The process actively maps the file. PR 2391 patch 07 adds memory maps to open-file detection.

- Actual Behavior:
  The mapped file was selected for deletion; the open-descriptor file was protected and the closed file was selected.

- Affected Workflow and User Impact:
  Temporary file cleaning can schedule an active memory-mapped file for deletion; actual deletion was not performed in this component check.

- Reproducibility:
  Consistently reproducible

### BUG-019: Trash discovery follows a symlink to files outside Trash

- Environment and Preconditions:
  BleachBit 6.0.2 at fixed commit 895433b0370c849f52bdda3f545bd583cfe904d9 on Ubuntu 22.04 Xorg test VM. An isolated HOME has a normal Snap Trash and a second Snap Trash path symlinked to a separate external-data directory.

- Steps to Reproduce:
  1. Create a normal disposable trash file and a separate nontrash private.txt file.
  2. Symlink the second Snap Trash path to external-data.
  3. Call installed Unix.get_trash_paths and inspect selected commands.

- Expected Behavior:
  Trash discovery should include the normal Trash file and refuse to traverse the symlinked Trash directory.

- Basis for Expected Behavior:
  The second path points outside the Trash area; PR 2391 patch 05 rejects symlinked mount trash directories.

- Actual Behavior:
  The installed component selected both the normal Trash file and the external file through the symlink path.

- Affected Workflow and User Impact:
  A Trash clean may schedule files outside Trash when a discovered Trash directory is a link; no deletion was performed here.

- Reproducibility:
  Consistently reproducible

### BUG-020: Orphaned wipe files with dots in their random suffix are not detected

- Environment and Preconditions:
  BleachBit 6.0.2 at fixed commit 895433b0370c849f52bdda3f545bd583cfe904d9 on Ubuntu 22.04 Xorg test VM. The installed Wipe detector scans an isolated selected drive directory containing four disposable files: long zero-filled names with and without a dot, a short zero-filled name, and a nonzero file.

- Steps to Reproduce:
  1. Set shred_drives to the isolated directory.
  2. Create the four named fixture files.
  3. Run installed detect_orphaned_wipe_files and inspect exact returned paths.

- Expected Behavior:
  A long empty_ zero-filled wipe name should be detected even when the generated suffix includes a dot.

- Basis for Expected Behavior:
  A dot is valid in a random wipe-file suffix; PR 2411 patch 06 removes the rejection of every dotted name.

- Actual Behavior:
  The plain long zero-filled name was detected; the otherwise equivalent dotted name was omitted.

- Affected Workflow and User Impact:
  Interrupted free-space wipe files with dots can remain undiscovered and continue consuming disk space.

- Reproducibility:
  Consistently reproducible

### BUG-021: Overwrite mode replaces a symlinked INI and leaves the real file uncleaned

- Environment and Preconditions:
  BleachBit 6.0.2 at fixed commit 895433b0370c849f52bdda3f545bd583cfe904d9 on Ubuntu 22.04 Xorg test VM. Two disposable INI symlinks point to separate real files containing a secret parameter; installed clean_ini is run with Overwrite off and on.

- Steps to Reproduce:
  1. Create the two symlinks and their real INI targets.
  2. Run installed clean_ini on one with shred=false and one with shred=true.
  3. Inspect link type, real target content, and new path content.

- Expected Behavior:
  INI cleaning should refuse a symlink in Overwrite mode rather than replace the link and report a cleaned path while the real file remains unchanged.

- Basis for Expected Behavior:
  PR 2391 patch 09 explicitly refuses symlinked INI/JSON paths with Overwrite enabled; the real target is the data the link named.

- Actual Behavior:
  Without Overwrite the real target lost the secret and the link remained. With Overwrite the link was replaced by a regular cleaned file while the original real target still held the secret.

- Affected Workflow and User Impact:
  Overwrite cleaning can report apparent INI cleanup while leaving sensitive content in the actual linked target.

- Reproducibility:
  Consistently reproducible

### BUG-022: Rotated logs Preview selects a log still being written

- Environment and Preconditions:
  BleachBit 6.0.2 at fixed commit 895433b0370c849f52bdda3f545bd583cfe904d9 on Ubuntu 22.04 Xorg test VM. A disposable /var/log/qa-bleachbit-input2 directory contains an archived service.log.1 and an actively written service-v1.0.log. The latter is held open by the driver across Preview.

- Steps to Reproduce:
  1. Create service.log.1 as the old-log control and open service-v1.0.log for writing in the isolated directory.
  2. Keep the active file descriptor open and run installed BleachBit --preview system.rotated_logs.
  3. Write another line through the same descriptor after Preview and compare the two selected fixture paths.

- Expected Behavior:
  Select the archived .1 log but leave the active versioned .log unselected.

- Basis for Expected Behavior:
  The System option is named Rotated logs and describes Delete old system logs. The versioned .log file is still open and writing; PR 2376 anchors the rotation suffix to the filename end.

- Actual Behavior:
  Preview selected both service.log.1 and service-v1.0.log for Delete. The latter remained open and grew from 27 to 53 bytes when its writer continued after Preview.

- Affected Workflow and User Impact:
  The Rotated logs operation schedules a current, actively written versioned log for removal. Only Preview was run.

- Reproducibility:
  Consistently reproducible

### BUG-023: An empty stable feed entry hides a valid beta update in GTK

- Environment and Preconditions:
  BleachBit 6.0.2 at fixed commit 895433b0370c849f52bdda3f545bd583cfe904d9 on Ubuntu 22.04 Xorg test VM. A visible real GTK BleachBit window checks a disposable localhost HTTP update feed. The valid control has usable stable and beta entries; the mixed target has an empty stable entry followed by the same valid beta entry. Beta checking is enabled.

- Steps to Reproduce:
  1. Start the real BleachBit GTK window with an isolated HOME and check_beta enabled.
  2. Point its update URL at the valid local XML response and run the window update check; observe the Update button.
  3. Point the same window at XML with an empty stable entry and valid beta entry, repeat the check, and inspect the button and available-updates state.

- Expected Behavior:
  Ignore the empty stable entry and still offer the valid beta update.

- Basis for Expected Behavior:
  The Update button presents usable version links. The valid beta URL is unchanged between responses; PR 2202 explicitly skips empty update entries instead of dereferencing firstChild.data.

- Actual Behavior:
  The valid feed produced stable 9.9 and beta 10.0 links and showed the Update button. The mixed feed left available_updates=None and hid the button even though its beta 10.0 URL was valid.

- Affected Workflow and User Impact:
  A malformed stable feed entry suppresses the usable beta update in the actual GTK update workflow. This was a localhost fixture, not a claim about the public feed.

- Reproducibility:
  Consistently reproducible

### BUG-024: A saved dot-prefixed cookie host reopens unchecked

- Environment and Preconditions:
  BleachBit 6.0.2 at fixed commit 895433b0370c849f52bdda3f545bd583cfe904d9 on the Ubuntu 22.04 Xorg test VM. In the installed GTK CookieManagerPane, the test replaced only GuiCookie.threading.Thread with IdleThread, whose start() does nothing, to suppress asynchronous browser discovery. It directly called the real _finish_populate with reachable raw host inputs ['.example.com', 'normal.test']; Cookie.list_unique_cookies can return raw database hosts. Real GTK checkbox, save_changes, destroy, and new-pane reopen paths then ran against an isolated cookie_keep_list.json. No browser SQLite discovery or cookie deletion was executed.

- Steps to Reproduce:
  1. Construct the installed GTK CookieManagerPane with IdleThread suppressing its discovery thread; directly call _finish_populate(['.example.com', 'normal.test']).
  2. Use real widget checkboxes to select both rows, save with save_changes, and verify the isolated JSON.
  3. Destroy and reconstruct the pane under the same controlled discovery input; inspect both displayed rows.

- Expected Behavior:
  A saved .example.com selection should remain checked as that discovered host on reopening.

- Basis for Expected Behavior:
  The fixed widget instructs users to select cookies to keep, so a saved selection should display consistently on reopening. Cookie.list_unique_cookies returns raw host strings including dot-prefixed hosts. Later PR 2455 supports reachability but is not the sole contract.

- Actual Behavior:
  After reopening, .example.com was unchecked and a separate example.com row was checked. The normal.test control remained checked. The JSON written by the widget held .example.com and normal.test.

- Affected Workflow and User Impact:
  In this controlled GTK component state, the discovered .example.com row reopens unchecked while a separate normalized example.com row is checked, misleading review of saved keep choices.

- Reproducibility:
  Consistently reproducible

### BUG-025: Trash cleaning leaves emptied folders behind

- Environment and Preconditions:
  BleachBit 6.0.2 at fixed commit 895433b0370c849f52bdda3f545bd583cfe904d9 on Ubuntu 22.04 Xorg test VM. An isolated HOME contains a ~/.Trash/folder-in-trash/inside.txt file and a separate ~/.Trash/loose.txt file. Both files and the folder are disposable.

- Steps to Reproduce:
  1. Create the folder and both files under the isolated ~/.Trash.
  2. Run the installed BleachBit CLI --preview system.trash, then --clean system.trash.
  3. Inspect the folder and files; run Preview again to determine whether the remaining folder can be cleaned.

- Expected Behavior:
  Both files and the trashed folder are removed by the Trash cleaner.

- Basis for Expected Behavior:
  The System option is Trash and should empty a folder sent to Trash, not only its contents. PR 2319 documents and fixes the flat ~/.Trash directory omission.

- Actual Behavior:
  Clean deleted inside.txt and loose.txt and returned 0, but folder-in-trash remained. A second Preview reported zero files and zero recoverable bytes, so the leftover folder is no longer selectable by the same cleaner.

- Affected Workflow and User Impact:
  Cleaning Trash leaves a formerly nonempty folder behind indefinitely in the isolated flat Trash path. Only the disposable fixture was cleaned.

- Reproducibility:
  Consistently reproducible

### BUG-026: Overlapping deep scans count one file three times

- Environment and Preconditions:
  BleachBit 6.0.2 at fixed commit 895433b0370c849f52bdda3f545bd583cfe904d9 on Ubuntu 22.04 Xorg test VM. An isolated directory contains one disposable foo.bbtestbak file. The installed DeepScan component receives either one matching delete search (control) or two overlapping searches plus a nested search for the same file (target).

- Steps to Reproduce:
  1. Create the disposable file below a parent and child directory in the isolated test area.
  2. Run the installed DeepScan with one matching delete regex and preview its returned commands.
  3. Run the same DeepScan component with two overlapping parent regexes and one nested-top regex; preview every returned command.

- Expected Behavior:
  The same matched file should produce one Delete command and one preview record.

- Basis for Expected Behavior:
  A file matched by several search rules remains one deletion target. PR 2372 adds a matched-path set for overlapping DeepScan searches and nested tops.

- Actual Behavior:
  The single-search control returned one Delete command and one 4096-byte preview record. The overlapping target returned three Delete commands and three 4096-byte preview records for the identical path.

- Affected Workflow and User Impact:
  Overlapping deep-scan rules triple-count the same file in component preview and schedule duplicate delete attempts. This check did not run the full desktop cleaner.

- Reproducibility:
  Consistently reproducible

### BUG-027: A protected Claude option leaves its parent cleaner falsely checked

- Environment and Preconditions:
  BleachBit 6.0.2 at fixed commit 895433b0370c849f52bdda3f545bd583cfe904d9 on Ubuntu 22.04 Xorg test VM. The installed Claude CleanerML has a warned Session option and an unwarned Cache option. Expert mode is off in an isolated profile. The real GTK TreeDisplayModel receives one Claude parent with one child option at a time.

- Steps to Reproduce:
  1. Load the installed claude.xml into the real cleaner backend and create its GTK option tree.
  2. Toggle the unwarned Cache child and record parent and child checkbox states.
  3. Toggle the warned Session child with expert mode off and record the same states and warning icon.

- Expected Behavior:
  When Session is blocked and remains unchecked, its parent Claude cleaner must remain unchecked.

- Basis for Expected Behavior:
  The parent checkbox represents enabled child operations. PR 2369 fixes the parent toggle to require the child to have actually become active.

- Actual Behavior:
  The normal Cache control checked both parent and child. The protected Session child stayed unchecked and showed a warning icon, yet the parent Claude row became checked.

- Affected Workflow and User Impact:
  The cleaner tree presents Claude as selected while its sole protected option is not active. The test exercised GTK model behavior; it did not run cleaning.

- Reproducibility:
  Consistently reproducible

### BUG-028: A second walk.files preview reuses a path deleted in the first run

- Environment and Preconditions:
  BleachBit 6.0.2 at fixed commit 895433b0370c849f52bdda3f545bd583cfe904d9 on Ubuntu 22.04 test VM. Two isolated valid CleanerML fixtures each contain one test file: search="walk.files" target and search="file" control. For each, two actual installed bleachbit.Worker.Worker instances run sequentially in one Python process.

- Steps to Reproduce:
  1. Load each test CleanerML fixture into the installed backend registry without changing Worker or cache code.
  2. Run a real Clean Worker to completion and record callback text, worker_done totals, logs, and absence of its target file.
  3. In the same process, instantiate a new real Preview Worker for the same cleaner, run it to completion, and compare walk.files with search=file.

- Expected Behavior:
  The new Preview Worker should reflect the already-deleted file: zero pending files and zero errors, as the search=file control does.

- Basis for Expected Behavior:
  A new user Preview after a completed Clean should reflect current disk state. The fixed installed Worker calls get_commands on each run; later PR 2372 identifies the missing walk.files cache invalidation.

- Actual Behavior:
  Clean Worker deleted the sole target file with zero errors in both cases. The next walk.files Preview Worker logged File not found for that deleted path, invoked worker_done with errors=1, and displayed Errors: 1. The search=file Preview Worker invoked worker_done with errors=0 and no file-not-found log.

- Affected Workflow and User Impact:
  A normal second Worker Preview after Clean surfaces a false error for an already cleaned test file. This is a real installed Worker component lifecycle; no full desktop click path is claimed.

- Reproducibility:
  Consistently reproducible

### BUG-029: Overlapping localization rules preview one language file twice

- Environment and Preconditions:
  BleachBit 6.0.2 at fixed commit 895433b0370c849f52bdda3f545bd583cfe904d9 on Ubuntu 22.04 Xorg test VM. An isolated translations directory holds one real qt_de.qm fixture. The installed Unix.Locales component parses either one matching XML regexfilter or two overlapping regexfilters; English is kept and German is purgeable.

- Steps to Reproduce:
  1. Create the disposable qt_de.qm localization fixture.
  2. Run the installed Locales component with one matching rule and preview each returned Delete command.
  3. Run it with two overlapping matching rules and compare exact paths and preview records.

- Expected Behavior:
  A single language file should be emitted once even when more than one rule matches it.

- Basis for Expected Behavior:
  The localization cleaner selects files by locale, not by the number of matching XML regexes. PR 2376 adds a seen-path guard specifically in Unix.Locales.localization_paths.

- Actual Behavior:
  One rule emitted one Delete preview for qt_de.qm. Two overlapping rules emitted the same path twice and two identical Delete previews.

- Affected Workflow and User Impact:
  Overlapping localization rules double-count the same language file and schedule duplicate Delete operations. This component check stopped at Preview; it did not run the full localization cleaner.

- Reproducibility:
  Consistently reproducible

### BUG-030: Equivalent CleanerML variable paths double Preview counts and bytes

- Environment and Preconditions:
  BleachBit 6.0.2 at fixed commit 895433b0370c849f52bdda3f545bd583cfe904d9 on Ubuntu 22.04 test VM. In the fixed installed BleachBit 6.0.2 CleanerML, one test file is addressed by $XDG_CONFIG_HOME/aliasapp and ~/.config/aliasapp in a multi-value <var>; XDG_CONFIG_HOME is the same isolated home/.config. A one-value cleaner targets an equivalent separate file as control.

- Steps to Reproduce:
  1. Create one disposable file in isolated home/.config/aliasapp and one equivalent control file.
  2. Load a valid CleanerML cleaner whose multi-value base expands $XDG_CONFIG_HOME/aliasapp and ~/.config/aliasapp; load a one-value control cleaner.
  3. Run each through the installed Preview Worker, compare callback paths/counts/bytes, then run real Clean Workers only on these test files.

- Expected Behavior:
  One existing file should appear once in Preview, with one file worth of recoverable bytes.

- Basis for Expected Behavior:
  CleanerML multi-value variables are supported; both ordinary configuration-path spellings resolve to the same file. Preview should describe distinct files and recoverable bytes once each. Later PR 2372 adds action-path deduplication, but the fixed Preview totals and normal control establish the impact independently.

- Actual Behavior:
  The installed Preview Worker listed the same aliasapp/file.txt twice, reported Files to be deleted: 2 and 8.2kB, although exactly one file existed. The one-value control reported one file and 4.1kB. Actual Clean removed one file in each case with no errors.

- Affected Workflow and User Impact:
  A custom cleaner using equivalent XDG and home configuration paths doubles its Preview file count and estimated recoverable space, misleading the user before Clean. The duplicate paths arise during action expansion within one run.

- Reproducibility:
  Consistently reproducible

### BUG-031: APT autoremove size parsing rejects PB and understates EB completion values

- Environment and Preconditions:
  BleachBit 6.0.2 fixed at commit 895433b0370c849f52bdda3f545bd583cfe904d9. This is a bounded component check of the original apt.autoremove action and Command.Function clean path, using the packaged fixed-version definitions and synthetic APT stdout. No real APT transaction, package removal, GUI, or disk cleanup occurred in these component checks.

- Steps to Reproduce:
  1. Use the BleachBit 6.0.2 guest prepared by this task's software/install.sh. Its fixed runtime is installed under /opt/swe-gui/apps/bleachbit/; the original Python sources are in /opt/swe-gui/apps/bleachbit/local/lib/python3.10/dist-packages/bleachbit/. Use Python 3.10 or newer as the ordinary qa user. The installed receipt and five complete-file hashes in the command bind its seven unmodified AST definitions and apt.autoremove XML action to the fixed pin.
  2. From any working directory, run the following complete Python standard-library command. It intercepts only apt-get --yes autoremove with a strict FakeSubprocess, supplies the complete synthetic 'Reading package lists...\nAfter this operation, {amount} disk space will be freed.\n' stdout, rejects process launches, and fails unexpected path-dependent target helpers.

   ```bash
   python3 -B - <<'PY'
   #!/usr/bin/env python3
   # This recipe has been checked for syntax but has not been executed.
   import ast
   import builtins
   import hashlib
   import json
   from pathlib import Path
   import re
   import sys
   import types
   import xml.etree.ElementTree as ET

   APP = Path('/opt/swe-gui/apps/bleachbit')
   SOURCE = APP / 'local/lib/python3.10/dist-packages/bleachbit'
   PIN = '895433b0370c849f52bdda3f545bd583cfe904d9'
   ARCHIVE_SHA = '8dfd4513a6ef8ddf6a0e200ee1020f020f02dffead4fcfb3828e189167bc48bb'
   EXPECTED = {
       'Action.py': '877154aafabed0c77e48c731aa9ee61298f1f46bf1bcd1d81f45a40f0af6a957',
       'Command.py': 'fe807cc8772d7a75bcec6a49a0c33d0ed7a48c7b85313fbdf5d7301878593b85',
       'Unix.py': '693df4bdfd729544c2311337e6f444199a8544897952439a99a9a610e32fa67a',
       'FileUtilities.py': '7ffc25eec1dbcceea6267bea025e853a8950329c213ac250ad5da4b561c4a895',
       'cleaners/apt.xml': '19a48d63d5cd3ad83e2e629a94a86385ee4269d28918e39baf1aa18e4a0569b1',
   }

   def sha(data):
       return hashlib.sha256(data).hexdigest()

   # No subprocess module is imported. Reject any process-launch audit event as a
   # second guard; the target receives only the FakeSubprocess object below.
   forbidden_events = []
   def audit_guard(event, args):
       if event.startswith(('subprocess.', 'os.exec', 'os.spawn', 'os.posix_spawn')) or event in ('os.system', 'os.fork', 'os.forkpty'):
           forbidden_events.append(event)
           raise RuntimeError('Process launch forbidden in this component test: ' + event)
   sys.addaudithook(audit_guard)

   # The packaged installer copies archive opt/swe-gui/app into APP.
   # Read only the five pinned files and the install receipt; do not import BleachBit.
   receipt = json.loads((APP / 'install-receipt.json').read_text())
   assert receipt['app'] == 'bleachbit'
   assert receipt['version'] == '6.0.2'
   assert receipt['source_commit'] == PIN
   assert receipt['runtime_archive_sha256'] == ARCHIVE_SHA
   for rel, expected_sha in EXPECTED.items():
       assert sha((SOURCE / rel).read_bytes()) == expected_sha, (rel, 'source changed')

   safe_builtins = {n: getattr(builtins, n) for n in ['__build_class__', 'type', 'hasattr', 'isinstance', 'str', 'int', 'float', 'tuple', 'ValueError', 'RuntimeError', 'TypeError', 'StopIteration', 'Exception', 'AssertionError']}
   def namespace(name, **kwargs):
       return {'__name__': name, '__builtins__': safe_builtins, **kwargs}

   extracted = []
   def load_exact(rel, names, ns):
       path = SOURCE / rel
       text = path.read_text()
       parsed = ast.parse(text, filename=str(path))
       nodes = []
       for name in names:
           selected = [n for n in parsed.body if isinstance(n, (ast.FunctionDef, ast.ClassDef)) and n.name == name]
           assert len(selected) == 1
           node = selected[0]
           assert not node.decorator_list
           exact = ''.join(text.splitlines(keepends=True)[node.lineno - 1:node.end_lineno])
           extracted.append({'file': rel, 'symbol': name, 'start_line': node.lineno, 'end_line': node.end_lineno, 'exact_source_sha256': sha(exact.encode()), 'method': 'original unmodified AST node; module imports and other top-level code excluded'})
           nodes.append(node)
       # No body rewrite, instrumentation, monkeypatch of target algorithms, or
       # copied/reimplemented parser: compile the original AST nodes unchanged.
       exec(compile(ast.Module(body=nodes, type_ignores=[]), str(path), 'exec'), ns)

   lookup_calls = []
   def fake_exe_exists(name):
       assert name == 'apt-get'
       lookup_calls.append(name)
       return True

   def unexpected(*args, **kwargs):
       raise AssertionError('Unexpected filesystem, logger, or path-dependent operation')

   file_ns = namespace('pinned.FileUtilities', re=re)
   load_exact('FileUtilities.py', ['human_to_bytes'], file_ns)
   file_utilities = types.SimpleNamespace(human_to_bytes=file_ns['human_to_bytes'], exe_exists=fake_exe_exists, whitelisted=unexpected, getsize=unexpected)

   class FakeCalledProcessError(Exception):
       pass

   class FakeSubprocess:
       STDOUT = 'MOCK_STDOUT_SENTINEL'
       CalledProcessError = FakeCalledProcessError
       def __init__(self):
           self.output = None
           self.calls = []
       def check_output(self, args, *, stderr, universal_newlines, env):
           assert args == ['apt-get', '--yes', 'autoremove']
           assert stderr == self.STDOUT and universal_newlines is True
           assert env == {'LC_ALL': 'C', 'PATH': '/mock/bin'}
           assert self.output is not None
           self.calls.append({'argv': args, 'stderr': stderr, 'universal_newlines': universal_newlines, 'env': env, 'synthetic_stdout': self.output, 'real_process_started': False})
           return self.output

   fake_subprocess = FakeSubprocess()
   safe_os = types.SimpleNamespace(getenv=lambda key: '/mock/bin' if key == 'PATH' else unexpected(), path=types.SimpleNamespace(isdir=unexpected))
   unix_ns = namespace('pinned.Unix', re=re, os=safe_os, subprocess=fake_subprocess, FileUtilities=file_utilities, _=lambda x:x)
   load_exact('Unix.py', ['run_cleaner_cmd', 'apt_autoremove'], unix_ns)
   command_ns = namespace('pinned.Command', types=types, os=safe_os, FileUtilities=file_utilities, logger=types.SimpleNamespace(warning=unexpected))
   load_exact('Command.py', ['Function'], command_ns)
   action_ns = namespace('pinned.Action', FileUtilities=file_utilities, Command=types.SimpleNamespace(Function=command_ns['Function']), Unix=types.SimpleNamespace(apt_autoremove=unix_ns['apt_autoremove']))
   load_exact('Action.py', ['PluginMount', 'ActionProvider', 'AptAutoremove'], action_ns)
   root = ET.parse(SOURCE / 'cleaners/apt.xml').getroot()
   action_element = root.find("./option[@id='autoremove']/action")
   assert action_element is not None
   assert action_element.attrib['command'] == action_ns['AptAutoremove'].action_key == 'apt.autoremove'

   traces = []
   source_paths = {str(SOURCE / rel) for rel in EXPECTED}
   def profile(frame, event, arg):
       if event == 'call' and frame.f_code.co_filename in source_paths:
           traces.append({'file': frame.f_code.co_filename, 'function': frame.f_code.co_name, 'line': frame.f_code.co_firstlineno})

   def invoke(really_delete, synthetic_stdout):
       traces.clear()
       before = len(fake_subprocess.calls)
       lookup_before = len(lookup_calls)
       fake_subprocess.output = synthetic_stdout
       result = {}
       sys.setprofile(profile)
       try:
           action = action_ns['AptAutoremove'](action_element)
           commands = list(action.get_commands())
           assert len(commands) == 1
           command = commands[0]
           assert command.func is unix_ns['apt_autoremove'] and command.preview_func is None and command.path is None
           result['command'] = str(command)
           result['result_rows'] = list(command.execute(really_delete))
           result['outcome'] = 'returned'
       except Exception as exc:
           result['outcome'] = 'exception'
           result['exception'] = {'type': type(exc).__name__, 'message': str(exc)}
       finally:
           sys.setprofile(None)
       result['trace'] = list(traces)
       result['mock_check_output_calls'] = fake_subprocess.calls[before:]
       result['mock_executable_lookups'] = lookup_calls[lookup_before:]
       return result

   cases = []
   for amount, expected, outcome in [
       ('44.0 kB', 44000, 'control'),
       ('1.0 MB', 1000000, 'control'),
       ('1.0 TB', 1000000000000, 'control'),
       ('1.0 PB', 1000000000000000, 'pb_exception'),
       ('1.0PB', 1000000000000000, 'pb_exception'),
       ('1.0 EB', 1000000000000000000, 'eb_undercount'),
       ('1.0EB', 1000000000000000000, 'eb_undercount'),
   ]:
       stdout = 'Reading package lists...\nAfter this operation, ' + amount + ' disk space will be freed.\n'
       observed = invoke(True, stdout)
       assert len(observed['mock_check_output_calls']) == 1
       functions = [item['function'] for item in observed['trace']]
       for name in ['get_commands', 'execute', 'apt_autoremove', 'run_cleaner_cmd', 'human_to_bytes']:
           assert name in functions, (amount, name, functions)
       if outcome == 'pb_exception':
           assert observed['outcome'] == 'exception' and observed['exception']['type'] == 'ValueError'
           assert 'Invalid input' in observed['exception']['message']
       else:
           assert observed['outcome'] == 'returned' and len(observed['result_rows']) == 1
           actual = observed['result_rows'][0]['size']
           assert actual == (expected if outcome == 'control' else expected // 1000)
           observed['actual_reported_freed_bytes'] = actual
           observed['expected_over_actual_ratio'] = expected // actual
       cases.append({'synthetic_amount': amount, 'expected_si_bytes': expected, 'expected_observation': outcome, 'observed': observed, 'assertions_passed': True})

   preview = invoke(False, 'After this operation, 1.0 PB disk space will be freed.\n')
   assert preview['outcome'] == 'returned' and preview['result_rows'][0]['size'] is None
   assert not preview['mock_check_output_calls']
   assert not any(item['function'] in ['apt_autoremove', 'run_cleaner_cmd', 'human_to_bytes'] for item in preview['trace'])
   assert not forbidden_events
   print(json.dumps({
       'all_assertions_passed': True,
       'source_root': str(SOURCE),
       'target_pin': PIN,
       'source_archive_sha256': ARCHIVE_SHA,
       'cases': cases,
       'preview_control': preview,
       'process_launch_audit_events': forbidden_events,
       'real_process_calls': 0,
   }, indent=2))
   PY
   ```

  3. Inspect the printed JSON: 44.0 kB, 1.0 MB, and 1.0 TB controls return 44000, 1000000, and 1000000000000 bytes. Both 1.0 PB spellings raise ValueError; both 1.0 EB spellings return 1000000000000000 bytes instead of 1000000000000000000. Each clean-mode case records exactly one intercepted call and passes its assertion. The preview control returns size=None without calling the parser or fake subprocess. No real APT transaction, package removal, filesystem cleanup, or GUI runs.

- Expected Behavior:
  The supported APT autoremove size parser should convert 1.0 PB to 1000000000000000 bytes and 1.0 EB to 1000000000000000000 bytes, as SI units require.

- Basis for Expected Behavior:
  The APT autoremove cleaner is a supported action. Its completion-line parser accepts two-letter units and calls the fixed application's human_to_bytes function, whose documented default is SI base 1000. PB and EB are SI units; the fixed parser's suffix ladder omits P while the normal smaller-unit controls demonstrate the intended conversion route.

- Actual Behavior:
  With synthetic APT stdout, both spaced and unspaced PB values propagated ValueError from the original clean-mode component chain. Both EB variants returned 1000000000000000 bytes, 1000 times below the SI value. kB, MB, and TB controls returned correctly. Preview bypassed the parser. The direct installed-module probe likewise raised for PB and returned 1000000000000000 for EB.

- Affected Workflow and User Impact:
  For an APT autoremove completion line in PB, the component cannot return its freed-space result; for EB, it reports one-thousandth of the stated amount. This demonstrates conditional component accounting behavior only.

- Reproducibility:
  Consistently reproducible

### BUG-032: A duplicate configuration key leaves the Options component with list-valued booleans and an uncaught type error

- Environment and Preconditions:
  BleachBit 6.0.2, fixed commit 895433b0370c849f52bdda3f545bd583cfe904d9, installed Python Options component on the recorded Ubuntu 22.04.3 Xorg environment with Python 3.10.12. The isolated test INI deliberately contains dark_mode=False followed by dark_mode=True in [bleachbit], then a valid [whitelist/paths] entry. This is a component test of malformed-input handling, not a manually executed Preferences workflow.

- Steps to Reproduce:

  1. ````text
     As qa, prepare the isolated input profiles below. The directory must be new; do not replace an existing user profile. The supplied INI bytes are the original valid and duplicate-key inputs. No cleanup action is run.
     ```bash
     mkdir /home/qa/work/bleachbit-input
     mkdir /home/qa/work/bleachbit-input/duplicate-control /home/qa/work/bleachbit-input/duplicate-target
     cp /opt/swe-gui/fixtures/bleachbit/profiles/plain-file /home/qa/work/bleachbit-input/plain-file
     cp /opt/swe-gui/fixtures/bleachbit/profiles/control.ini /home/qa/work/bleachbit-input/duplicate-control/bleachbit.ini
     cp /opt/swe-gui/fixtures/bleachbit/profiles/target.ini /home/qa/work/bleachbit-input/duplicate-target/bleachbit.ini
     ```
     ````
  2. ````text
     Run the same Options inspection separately for each profile and capture stdout, stderr and the immediate Python exit status. The only deployment adaptation is the installed package prefix; the component call sequence is the original one:
     ```bash
     for qa_profile in duplicate-control duplicate-target; do
       BLEACHBIT_TEST_OPTIONS_DIR=/home/qa/work/bleachbit-input/"$qa_profile" PYTHONPATH=/opt/swe-gui/apps/bleachbit/local/lib/python3.10/dist-packages python3 -c 'import json; from bleachbit.Options import Options; o=Options(); print(json.dumps({"sections":o.config.sections(),"keep":o.get_whitelist_paths(),"dark_mode":str(o.get("dark_mode"))})); o.close()'
       qa_component_status=$?
       printf "%s component_exit=%s\n" "$qa_profile" "$qa_component_status"
       cat /home/qa/work/bleachbit-input/"$qa_profile"/bleachbit.ini
     done
     ```
     ````
  3. Compare the control and target INI after component exit. The target contains the second dark_mode key before the Keep List section; all remaining initial profile fields are identical.

- Expected Behavior:
  The component may reject the duplicate-key INI, but after reporting that parse error it should not expose partially parsed list objects as boolean preference values, fail with an unrelated list.lower AttributeError, or serialize those internal list representations as boolean settings.

- Basis for Expected Behavior:
  The installed Options.get boolean interface and the valid control both operate on boolean-compatible values. A malformed-input error should leave either a usable safe state or a clear controlled rejection. This expectation does not require last-duplicate-wins, continuation past malformed input, or any upstream promise.

- Actual Behavior:
  The target logged DuplicateOptionError for the duplicate dark_mode key, then the follow-up process exited 1 when Options.get("dark_mode") reached ConfigParser boolean conversion: AttributeError: list object has no attribute lower. Its saved INI contained check_online_updates = ['False'] and dark_mode = ['False'], and the later whitelist/paths section was absent. The independent retained probe also recorded an empty whitelist and the same list-type boolean error. The no-duplicate control exited 0, returned dark_mode False and the Keep List path, and preserved ordinary boolean values and that section in its saved INI.

- Affected Workflow and User Impact:
  The Options component cannot deliver the requested setting after encountering this duplicate-key input, and the persisted configuration is additionally rewritten with internal list representations. The observed Keep List omission is reported as saved-state loss only; no subsequent cleaning or user-file deletion was executed.

- Reproducibility:
  Consistently reproducible
