# Bug QA Report

## Basic Information

- Software Under Test: Back In Time
- Software Version: 2.0.0-dev, pinned commit 3782b3d88be0f65511dfa488fac6b2570bc23d62
- Shared Test Environment: Fixed Back In Time 2.0.0-dev archive at pin 3782b3d88be0f65511dfa488fac6b2570bc23d62, x86_64, bundled Python 3.13.7. BUG-001 through BUG-013: Ubuntu 22.04.3 GNOME/Xorg guest. BUG-014: Ubuntu 22.04 Xvfb container with loopback fuse.sshfs.

The findings below use the pinned build in the Ubuntu guest, GNOME/Xorg VM, and Xvfb container described for each report.

## Bug List

### BUG-001: Files View shows the live file entry with an earlier backup selected

- Environment and Preconditions: The Garden backup profile contains a local backup at 2026-11-18 12:29:50 of /opt/swe-gui/evidence/input/notes.txt. The archived file is 89 bytes and begins 'Garden notebook'. After that backup, the live file is changed to 'modified live version' (22 bytes). The actual Qt main window is open at /opt/swe-gui/evidence/input.

- Steps to Reproduce:
  1. Run the pinned Back In Time CLI backup for the Garden profile and confirm its archived notes.txt is 89 bytes.
  2. Change the live /opt/swe-gui/evidence/input/notes.txt to 'modified live version' followed by a newline, leaving a 22-byte file.
  3. In the actual main window, select Now and the Backup directories shortcut for /opt/swe-gui/evidence/input; observe the live 22-byte notes.txt control.
  4. Select the 2026-11-18 12:29:50 backup in the Timeline and inspect notes.txt in Files View.

- Expected Behavior: Files View should list the 89-byte notes.txt entry from the selected backup, rather than the changed live file.

- Basis for Expected Behavior: The bundled Back In Time main-window manual states that Timeline backups can be browsed in Files View, that Now is the live filesystem view, and that Files View displays either original files or files in the selected backup depending on the Timeline selection.

- Actual Behavior: The earlier backup was visibly selected, yet Files View still listed notes.txt as 22 bytes with the live file's 12:30:08 modification time. The archived copy was 89 bytes with a 12:29:49 modification time. Under Now, the same 22-byte entry appeared as expected. The saved archived and live copies establish the distinct file contents and sizes.

- Affected Workflow and User Impact: Browsing this selected backup presents the newer live entry, so the user cannot identify the archived version through this Files View listing.

- Reproducibility: Consistently reproducible

### BUG-002: Opening the selected backup log exits the GUI with an AttributeError

- Environment and Preconditions: The pinned 2.0.0-dev Qt GUI is running under the Garden backup profile. The 2026-11-19 04:46:04 backup is selected in the Timeline. Its takesnapshot.log.bz2 is present, 725 bytes, passes bzip2 integrity testing, and contains ordinary backup entries.

- Steps to Reproduce:
  1. Start the pinned GUI against /home/qa/.config/backintime/config and select the 2026-11-19 04:46:04 backup in the Timeline.
  2. Open the Backup menu and choose Open backup log.
  3. Observe whether the log viewer opens and whether the main GUI remains running.

- Expected Behavior: The selected backup log opens in the log viewer while the main application remains usable.

- Basis for Expected Behavior: The Backup menu explicitly offers Open backup log for the selected backup; the backup has a valid readable takesnapshot.log.bz2. The menu command therefore promises inspection of that backup log.

- Actual Behavior: Immediately after Open backup log was chosen, the GUI window and its app.py process disappeared. The captured application stderr reports AttributeError: Config object has no attribute profilesSortedByName in logviewdialog.py _update_profiles, called by app.py _slot_backup_open_log. No log viewer opened.

- Affected Workflow and User Impact: The user cannot inspect this backup log from the GUI, so the built-in troubleshooting action is unavailable. The log archive itself remained intact and readable; no backup or restore loss was observed.

- Reproducibility: Consistently reproducible

### BUG-003: The backup status tray process exits immediately with a missing context key

- Environment and Preconditions: The pinned 2.0.0-dev application runs in its Ubuntu Xorg desktop session with the installed systray plugin. The application probe reports that a system tray is available. An isolated local profile has an ordinary backup destination and input files. The main GUI can remain open, but the test invokes the installed CLI backup interface.

- Steps to Reproduce:
  1. Use the isolated filter1420/config profile and run the installed Back In Time CLI with --config filter1420/config --profile 1 backup, without --debug.
  2. Inspect the CLI output for the systray child start result while the backup command runs.
  3. Compare with the separately captured actual backup run with --debug, which uses the same fixed build and also launches the systray child.

- Expected Behavior: When the installed plugin detects an available system tray and starts the tray process for a backup, that process should remain running to provide the backup status indicator. An optional tray failure should not be reported as successful status display.

- Basis for Expected Behavior: The installed systrayiconplugin explicitly checks tray availability, logs that the tray is available, starts qtsystrayicon.py, and treats a child still running after two seconds as successful. Its own failure branch calls an immediate exit unexpected. This is the application-defined contract for backup status display.

- Actual Behavior: The no-debug CLI run logged “Systray exited unexpected and immediately with RC 1” and a child traceback ending in KeyError: '--quiet' at cli.get_config_and_select_profile. The CLI backup still returned 0; this failure concerns the tray status child rather than the archived files.

- Affected Workflow and User Impact: The backup status tray process cannot provide its running-backup indicator for this CLI launch. The tested backup itself completed; no failed backup or data loss is attributed to this tray defect.

- Reproducibility: Consistently reproducible

### BUG-004: Canceling the SSH private-key file chooser discards the current key selection

- Environment and Preconditions: The pinned 2.0.0-dev Qt desktop is open with a local Garden backup profile. A temporary Ed25519 private key named sys016-qa-cancel-key exists in the test user's ~/.ssh directory. Manage profiles is open; General mode is switched to SSH only in the unsaved dialog, Private key is selected, and the combo box displays that key. The existing profile configuration is left unchanged.

- Steps to Reproduce:
  1. In Manage profiles > General, choose SSH mode and select the Private key radio option; confirm the combo box displays sys016-qa-cancel-key.
  2. Open the private-key combo box and choose <Select another file...>. Confirm that the SSH private key file chooser opens.
  3. Cancel the file chooser with Escape without choosing any file. Inspect the private-key combo box in the still-open Manage profiles dialog.

- Expected Behavior: Canceling a file chooser without selecting a replacement should retain the previously selected private key in the combo box.

- Basis for Expected Behavior: The GUI labels <Select another file...> as an action to choose a different existing key, and its file dialog was canceled without a replacement. Canceling an optional selection is a standard non-mutating GUI invariant; the current key remains available in the same combo box.

- Actual Behavior: Before the action the combo box visibly displayed sys016-qa-cancel-key. After the chooser was canceled, the Private key radio option remained selected but the combo box displayed <Select another file...> instead of the key. The fixed app stayed open; the test canceled Manage profiles without saving, and the profile config SHA256 remained 51b691d8a3b96f714f8138c1de14851bf0c531c3d25ffa5609f84200cac5cc37.

- Affected Workflow and User Impact: The unsaved SSH profile editor loses the selected key when the user backs out of browsing for another key. The user must explicitly reselect the original key before continuing.

- Reproducibility: Consistently reproducible

### BUG-005: Selecting a backup removes the configured include directory from Shortcuts

- Environment and Preconditions: The pinned 2.0.0-dev Qt GUI is open on the Garden backup profile. Its sole configured include directory is /opt/swe-gui/evidence/input. Backup 2026-11-19 05:00:03 is present and its archive contains backup/opt/swe-gui/evidence/input/notes.txt (26 bytes) and an absolute symlink; the current config SHA-256 is 51b691d8a3b96f714f8138c1de14851bf0c531c3d25ffa5609f84200cac5cc37.

- Steps to Reproduce:
  1. Open the pinned Back In Time GUI on the Garden backup profile and select Now in the Timeline.
  2. Observe that Shortcuts > Backup directories lists /opt/swe-gui/evidence/input.
  3. Select the existing 2026-11-19 05:00:03 backup in the Timeline without editing the profile; inspect the same Shortcuts pane.

- Expected Behavior: The selected backup should offer a shortcut to the included /opt/swe-gui/evidence/input directory in that backup, allowing direct browsing of its archived files.

- Basis for Expected Behavior: The bundled main-window manual says Shortcuts can jump directly to include directories while the Timeline selection controls browsing of a backup. The profile has this include entry and the selected archive contains it.

- Actual Behavior: With Now selected, Shortcuts displayed /opt/swe-gui/evidence/input. After the backup was selected, Backup directories disappeared and only a qa entry remained under Places; the path field reset to /. The GUI process stayed running, and the config hash remained unchanged.

- Affected Workflow and User Impact: The user loses the direct shortcut to the backed-up include directory when browsing that snapshot and must navigate through the filesystem tree manually. No archive deletion or restore failure was observed.

- Reproducibility: Consistently reproducible

### BUG-006: Saving a profile on an exhausted destination aborts the GUI

- Environment and Preconditions: Pinned 2.0.0-dev Qt desktop on Ubuntu 22.04.3, Garden backup local profile, host user-virtual-machine, user qa, profile 1. The selected destination is /home/qa/output/verification/enospc/full, an isolated 1 MiB tmpfs. Its byte capacity is 1,048,576/1,048,576 and its inode capacity is 6/6; the existing destination tree ends in backintime/user-virtual-machine/qa/1.

- Steps to Reproduce:
  1. As an administrator, mount a test-only tmpfs at /home/qa/output/verification/enospc/full with size=1m,mode=0777. Prepare its backintime/user-virtual-machine/qa/1 directory, create a 1,048,576-byte fill file, then remount with nr_inodes=6. Confirm df -B1 and df -i both report zero available and that mkdir <destination>/backintime/user-virtual-machine/qa/1/check fails.
  2. In the actual Back In Time GUI, open Manage profiles > General. Select that full directory as Where to save backups. The test profile was already saved to this path during a byte-full, inode-available control; reopening Manage profiles shows the full path.
  3. Click OK in Manage profiles while both byte and inode capacity are exhausted; inspect the GUI process and its captured stderr.

- Expected Behavior: If the destination cannot create the validation directory because space is exhausted, profile validation should report a useful error and keep the GUI running.

- Basis for Expected Behavior: The GUI presents OK as profile validation/save, and the fixed application itself runs validate_and_prepare_snapshots_path and is_writeable before accepting the directory. A failed destination write test should be handled as a recoverable validation error; issue #2569 documents the same user-facing expectation.

- Actual Behavior: Clicking OK removed GUI PID 35090 immediately. No application error dialog was visible. The fixed runtime stderr ended in OSError: [Errno 28] No space left on device at common/tools.py:546, where is_writeable attempted to mkdir the destination check directory. A control with byte capacity full but inodes available saved the same destination and kept the GUI running.

- Affected Workflow and User Impact: A user whose backup destination is exhausted loses the profile editor and main GUI instead of receiving a recoverable explanation. Subsequent backup success and data loss were not tested.

- Reproducibility: Consistently reproducible

- Additional Observation:
  An independent guest-local SSHFS mount was placed at a disposable backup destination's backintime child. With its loopback SSH server running, the installed fixed tools.validate_and_prepare_snapshots_path returned True. After stopping only that fixture's SSH server and connection, the same installed function, arguments and mount raised uncaught OSError [Errno 5] from full_path.mkdir at common/tools.py:447. A separate installed fixed Qt SSH profile saved successfully against a healthy, correctly configured loopback destination. This is a path-validator component EIO observation; it does not show that the GUI aborted. The healthy GUI-save control is a separate route.

### BUG-007: The active Restore progress window closes through the window-manager X

- Environment and Preconditions: Pinned Back In Time 2.0.0-dev Qt GUI on Ubuntu 22.04.3 GNOME/Xorg. Garden backup 20261119-050003-268 contains a 6,442,450,944-byte slow-restore.bin file. Restore to /home/qa/output/restore-slow has started and three rsync processes are active. The Restore window is visible with its in-dialog Close button disabled.

- Steps to Reproduce:
  1. Select slow-restore.bin in the 2026-11-19 05:00:03 backup and start Restore to /home/qa/output/restore-slow.
  2. While the Restore progress window displays live rsync output and its Close button is disabled, use the window-manager X in the title bar.
  3. Observe whether the progress window stays available while the restore is active; compare the restored file with the archived file after completion.

- Expected Behavior: The progress window should remain available during an active restore when its in-dialog Close button is disabled, or the X action should be guarded so it cannot silently dismiss the only live progress display.

- Basis for Expected Behavior: The fixed-pin Restore dialog explicitly disables its Close button until the restore thread finishes (qt/restoredialog.py:56-68,106-107). Issue #2503 identifies the window-manager X as the remaining unguarded close action. Keeping the active progress display available is the same lifecycle invariant expressed by the disabled button.

- Actual Behavior: The window-manager X dismissed the Restore progress window while rsync was still active. The application did not terminate the transfer: three rsync processes remained immediately afterward, and the completed 6,442,450,944-byte restored file matched the archived SHA256 5c32c2b28999325bc5ad39d6530bcb46fbdf1f86375a991b7269764c50b0d109. The main GUI menu opened after completion.

- Affected Workflow and User Impact: The user loses the live restore progress display before the transfer finishes, despite the disabled Close control. This run did not show transfer interruption, data loss, or GUI freezing during the transfer.

- Reproducibility: Consistently reproducible

### BUG-008: Deleting the only changed source file creates no new backup

- Environment and Preconditions: Pinned Back In Time 2.0.0-dev installed CLI on Ubuntu 22.04, using an isolated local profile with one archived input directory containing alpha.txt and beta.txt. The baseline snapshot contains both files.

- Steps to Reproduce:
  1. Create a baseline backup with alpha.txt and beta.txt and confirm both archived files.
  2. Run backup again unchanged; confirm the no-change control creates no new snapshot.
  3. Delete only beta.txt from the source, leave alpha.txt unchanged, and run the same installed CLI backup.
  4. Inspect the CLI result and snapshot list.

- Expected Behavior: Removing a source file is a backup-relevant change. A new snapshot should record the state without beta.txt while preserving the earlier snapshot that contains it.

- Basis for Expected Behavior: Back In Time snapshots represent successive source-directory states; the application's backup command compares source changes and the previous archived state. A deletion changes that state even when no surviving file's bytes change.

- Actual Behavior: The deletion-only backup exited 0, logged 'Nothing changed, no new backup necessary', and created no new snapshot. The unchanged control also created no snapshot, whereas the baseline had archived both files.

- Affected Workflow and User Impact: The user cannot select a post-deletion snapshot, so the backup timeline does not represent the current source state after a deletion-only change. The earlier archived beta.txt remained available; data loss was not observed.

- Reproducibility: Consistently reproducible

### BUG-009: First GUI launch fails when XDG application parent directories do not exist

- Environment and Preconditions: Pinned Back In Time 2.0.0-dev Qt entry point on the Ubuntu Xorg guest. Fresh XDG_CONFIG_HOME and XDG_DATA_HOME point to nested writable directories with no Back In Time application parents.

- Steps to Reproduce:
  1. Set fresh nested XDG configuration and data roots for the test account, without precreating their Back In Time subdirectories.
  2. Launch the installed fixed Qt application and inspect its exit and stderr.
  3. As a control, precreate the required Back In Time parent directories under the same XDG roots and relaunch the same entry point.

- Expected Behavior: On first launch, the application should create its own writable configuration and data subdirectories and open the GUI.

- Basis for Expected Behavior: The application uses XDG locations for first-run data, and its password-cache initialization calls a directory creation helper. Users are not asked to prepare application-specific internal directories before first launch.

- Actual Behavior: The fresh launch exited 1 with FileNotFoundError while creating the nested password_cache directory. With the application parent directories precreated, the fixed application initialized its Main profile and survived the bounded ten-second control (timeout exit 124).

- Affected Workflow and User Impact: Users with a fresh nested XDG directory layout cannot open Back In Time until they manually create internal application parent directories.

- Reproducibility: Consistently reproducible

### BUG-010: One-day automatic retention uses the wrong cutoff and keeps an old snapshot

- Environment and Preconditions: Pinned installed CLI with an isolated local profile and real snapshots. A real snapshot directory was renamed to the valid older ID 20260101-121530-534; the profile was configured to remove backups older than one day using the application's numeric day unit 20.

- Steps to Reproduce:
  1. With automatic removal disabled, create two real local snapshots using the installed CLI, then rename the first snapshot directory to the valid older ID 20260101-121530-534.
  2. After renaming the first of the two completed retention-disabled baseline snapshots, confirm the older ID exists before enabling removal.
  3. Enable remove_old_snapshots for one day (unit 20), run the target real backup, and inspect the debug cutoff, snapshot list, and directories.

- Expected Behavior: A one-day age rule applied on 2026-11-20 should use a cutoff near 2026-11-19 and remove an eligible 2026-01-01 snapshot during automatic cleanup.

- Basis for Expected Behavior: The profile option explicitly says to remove backups older than one day. Comparing a 2026-01-01 snapshot identifier with a one-day age boundary on 2026-11-20 has an unambiguous ordering under the application's dated snapshot-ID format.

- Actual Behavior: After the target backup, the older ID remained in the CLI snapshot list and on disk. The fixed program's debug log calculated 'Removing backups older than: 10101-000000-71', a cutoff that does not correspond to the configured 2026 one-day boundary.

- Affected Workflow and User Impact: Automatic age retention leaves old snapshots present, so the configured cleanup does not free their storage in this dated-ID fixture.

- Reproducibility: Consistently reproducible

### BUG-011: Opening Manage Profiles aborts the GUI for a mounted local encrypted profile

- Environment and Preconditions: Pinned Qt GUI with a real initialized local gocryptfs repository and an isolated encrypted profile. The encryption password stays on the guest. The profile mounts successfully and the main window is visible.

- Steps to Reproduce:
  1. Initialize the local gocryptfs repository and save an isolated encrypted profile.
  2. Launch the pinned GUI, enter the local encryption password, and confirm the encrypted directory mounts and the main window opens.
  3. Click Manage Profiles in the actual GUI.

- Expected Behavior: Manage Profiles should open the current encrypted profile settings without terminating the main application.

- Basis for Expected Behavior: Manage Profiles is the GUI command for editing the active profile, and the same profile has already mounted successfully. Its backup-path field should accept the profile path as displayed text.

- Actual Behavior: Clicking Manage Profiles closed the GUI. The captured traceback ends at GeneralTab.load_values: QLineEdit.setText rejected a PosixPath returned by Config.localGocryptfsPath instead of a string.

- Affected Workflow and User Impact: A user of a working local encrypted profile cannot open its settings from the GUI; the application exits before any edit can be made.

- Reproducibility: Consistently reproducible

### BUG-012: GUI reports no backup needed while its encrypted backup is still active

- Environment and Preconditions: Pinned Qt GUI on the Ubuntu Xorg guest with a working local gocryptfs profile. A new 512 MiB source file was added before an incremental backup. A Python 3.13 CLI wrapper is on PATH.

- Steps to Reproduce:
  1. Open the local encrypted profile in the pinned GUI after adding the new file.
  2. Start a backup with Ctrl+S.
  3. While the GUI-started CLI child remains active, inspect the GUI status line and subsequent backup result.

- Expected Behavior: During an active backup that will create a snapshot, the GUI should show an in-progress state rather than a completed no-backup-needed result.

- Basis for Expected Behavior: The status text 'Done, no backup needed' asserts that backup work finished without a required snapshot. That state conflicts with a still-active backup command that later creates a new archive.

- Actual Behavior: At 15:05:52 UTC, the GUI displayed 'Working: Done, no backup needed'. An immediately following check found its CLI child PID 81320 active. A later observation confirmed that a new snapshot existed. Its 15:05:55.935 directory modification time does not establish creation or first-appearance time; simultaneous byte transfer was not observed.

- Affected Workflow and User Impact: The user can be told that no backup was needed while a real encrypted backup is still in progress, obscuring whether the new data has been protected yet.

- Reproducibility: Consistently reproducible

### BUG-013: SSH known-hosts validation rejects a working Host alias

- Environment and Preconditions: Pinned SSHSetupValidator component on the Ubuntu guest, backed by a real SSH server listening only on loopback port 2229. OpenSSH configuration maps sys016alias to 127.0.0.1, and known_hosts contains the effective [127.0.0.1]:2229 endpoint. The same key connects normally through OpenSSH.

- Steps to Reproduce:
  1. Configure sys016alias for the guest-local SSH server and confirm OpenSSH connects with the test key.
  2. Initialize the fixed application's translation layer and invoke its installed SSHSetupValidator._check_known_hosts for sys016alias.
  3. Invoke the same validator for the effective 127.0.0.1 address as a control.

- Expected Behavior: The application's host-key precheck should accept an OpenSSH Host alias whose effective endpoint and key are already present in known_hosts.

- Basis for Expected Behavior: The profile uses OpenSSH Host configuration for connection, and a successful SSH connection with the same key demonstrates that the effective endpoint is known. The app's preliminary check should follow the configured host resolution used by the connection.

- Actual Behavior: The fixed validator raised SSHSetupError: sys016alias is not a known hosts. The effective-address control returned successfully, although OpenSSH itself connected using the alias.

- Affected Workflow and User Impact: The component's precheck blocks a valid SSH profile alias before backup setup can proceed.

- Reproducibility: Consistently reproducible

### BUG-014: Selecting an SSHFS snapshot with an inaccessible HOME symlink exits the GUI

- Environment and Preconditions: Pinned Back In Time 2.0.0-dev with bundled Python 3.13.7 on a Ubuntu 22.04 Xvfb desktop. The fixed CLI created a snapshot on a real loopback SSHFS mount. Its archived /home/qa directory directly contains .steampid, an absolute symlink to /home/qa/target/inner, and an accessible control symlink.

- Steps to Reproduce:
  1. Create the actual SSHFS snapshot while /home/qa/target is accessible (mode 755) and confirm the archived .steampid link sits directly under backup/home/qa.
  2. Select the snapshot in the fixed Qt GUI; confirm Places lists .steampid and the GUI remains alive.
  3. Make /home/qa/target inaccessible to the test user (mode 000), choose Now, then select the same snapshot again.

- Expected Behavior: An inaccessible entry in a selected remote snapshot should be skipped or reported without terminating the backup browser.

- Basis for Expected Behavior: The Timeline and Places UI offer browsing of a selected snapshot; an unreadable item is a filesystem condition that should not abort the entire GUI. The same snapshot is browsable when the link target is accessible.

- Actual Behavior: The accessible-link control displayed .steampid under Backup directories and kept the GUI running. With its target parent mode 000, bundled Python Path.is_dir on that exact archived link raised PermissionError. Selecting the same snapshot in the GUI exited app.py; the traceback runs from Timeline selection through Places.do_update to placeswidget.py:129 on .steampid.

- Affected Workflow and User Impact: A user can lose the backup browser when a remote snapshot contains an inaccessible HOME-level symlink. The snapshot data remains on SSHFS; backup loss was not observed.

- Reproducibility: Consistently reproducible

### BUG-015: Broad exclusion silently omits explicitly included configuration files

- Environment and Preconditions:
  The fixed CLI used regular-file include type=1 for .bashrc and .gitconfig, an included parent and .ssh directory, and a broad dotfile exclusion.

- Steps to Reproduce:
  1. In a disposable guest work directory /home/qa/work/sys016-filter-1125, create input/.ssh, control-backups and target-backups. Write shell-dotfile followed by a newline into input/.bashrc, git-dotfile plus newline into input/.gitconfig, directory-control plus newline into input/.ssh/key.txt, and ordinary-control plus newline into input/ordinary.txt.
  2. Write control.config with these exact newline-separated settings:
profile1.name=Filter order control
profile1.snapshots.mode=local
profile1.snapshots.path=/home/qa/work/sys016-filter-1125/control-backups
profile1.snapshots.include.1.value=/home/qa/work/sys016-filter-1125/input
profile1.snapshots.include.1.type=0
profile1.snapshots.include.2.value=/home/qa/work/sys016-filter-1125/input/.ssh
profile1.snapshots.include.2.type=0
profile1.snapshots.include.3.value=/home/qa/work/sys016-filter-1125/input/.bashrc
profile1.snapshots.include.3.type=1
profile1.snapshots.include.4.value=/home/qa/work/sys016-filter-1125/input/.gitconfig
profile1.snapshots.include.4.type=1
profile1.snapshots.notify.enabled=false
global.systray=false

  3. Write target.config with these exact newline-separated settings:
profile1.name=Filter order target
profile1.snapshots.mode=local
profile1.snapshots.path=/home/qa/work/sys016-filter-1125/target-backups
profile1.snapshots.include.1.value=/home/qa/work/sys016-filter-1125/input
profile1.snapshots.include.1.type=0
profile1.snapshots.include.2.value=/home/qa/work/sys016-filter-1125/input/.ssh
profile1.snapshots.include.2.type=0
profile1.snapshots.include.3.value=/home/qa/work/sys016-filter-1125/input/.bashrc
profile1.snapshots.include.3.type=1
profile1.snapshots.include.4.value=/home/qa/work/sys016-filter-1125/input/.gitconfig
profile1.snapshots.include.4.type=1
profile1.snapshots.notify.enabled=false
global.systray=false
profile1.snapshots.exclude.1.value=/home/qa/work/sys016-filter-1125/input/.*

  4. For each config separately, set PYTHONPATH=/opt/swe-gui/app/runtime/common and run /opt/swe-gui/app/venv/bin/python /opt/swe-gui/app/runtime/common/backintime.py --config /home/qa/work/sys016-filter-1125/control.config --debug backup, replacing control.config with target.config for the target. Inspect the created snapshot under the corresponding backup destination and compare the four input files with the archive contents. Both recorded commands exited 0.

- Expected Behavior:
  Explicitly selected configuration files should either be retained or the conflicting include/exclude settings should be clearly rejected.

- Basis for Expected Behavior:
  Explicit file selections and the successful no-exclusion control establish a reasonable backup expectation; no requirement to reproduce the old wrong-type fixture is imposed.

- Actual Behavior:
  Two fixed CLI backups used regular-file include type=1 for .bashrc and .gitconfig. No-exclusion control archived both; broad dotfile exclusion target omitted both while retaining ordinary.txt and .ssh/key.txt.

- Affected Workflow and User Impact:
  The successful backup omits the explicitly selected configuration files; no restore or downstream loss was executed.

- Reproducibility:
  Consistently reproducible

### BUG-016: An unavailable installed KWallet backend prevents the version command from starting

- Environment and Preconditions:
  The fixed Qt entry point uses the genuinely installed KWallet keyring backend with an unavailable D-Bus socket; the control selects the installed null backend.

- Steps to Reproduce:
  1. Create disposable /home/qa/work/sys016-keyring-1142/config/backintime and /home/qa/work/sys016-keyring-1142/data/backintime/mnt. Set PYTHONPATH=/opt/swe-gui/app/runtime/common, XDG_CONFIG_HOME=/home/qa/work/sys016-keyring-1142/config and XDG_DATA_HOME=/home/qa/work/sys016-keyring-1142/data.
  2. Run the installed version entry point with the null backend control: env PYTHON_KEYRING_BACKEND=keyring.backends.null.Keyring /opt/swe-gui/app/venv/bin/python /opt/swe-gui/app/runtime/qt/app.py --version. Record its output and exit status.
  3. Confirm /tmp/nonexistent-keyring-bus does not exist. Run the same version entry point with the real KWallet backend and unavailable session address: env PYTHON_KEYRING_BACKEND=keyring.backends.kwallet.DBusKeyring DBUS_SESSION_BUS_ADDRESS=unix:path=/tmp/nonexistent-keyring-bus /opt/swe-gui/app/venv/bin/python /opt/swe-gui/app/runtime/qt/app.py --version. Record its traceback and exit status.

- Expected Behavior:
  A version-only invocation should print the version or a controlled diagnostic without failing during optional keyring initialization.

- Basis for Expected Behavior:
  The same installed entry point prints 2.0.0-dev with the null backend; requesting the version does not require access to a password wallet.

- Actual Behavior:
  Installed fixed Qt entry point with real installed KWallet keyring backend and an unavailable D-Bus socket exited 1 during tools.py import; the same --version entry point with installed null backend exited 0 and printed 2.0.0-dev.

- Affected Workflow and User Impact:
  A diagnostic version invocation exits before normal entry-point processing. No scheduled backup failure is inferred.

- Reproducibility:
  Consistently reproducible
