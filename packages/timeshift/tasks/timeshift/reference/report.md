# Bug QA Report

## Basic Information

- Software Under Test: Timeshift
- Software Version: 26.09.0, pinned build `b6060bf9b05604231417381477b39c423395bbb2`
- Shared Test Environment: Ubuntu 22.04.3 LTS x86_64, Linux 5.15.0-100-generic, GNOME/Xorg desktop and isolated Xephyr :98 checks, en_US.UTF-8; GTK 3.24.33, GLib 2.72.4, rsync 3.2.7; guest system zone Asia/Hong_Kong; command wrapper UTC; desktop session zone unknown.

## Bug List

### BUG-001: Delete confirmation uses singular wording with two snapshots selected

- Environment and Preconditions:
  Two disposable rsync snapshots named QA snapshot 1 and QA snapshot 2 were present on the ext4 test device /dev/loop45 in the pinned Timeshift GUI. No snapshot was deleted.

- Steps to Reproduce:
  1. Select both snapshot rows in the Timeshift main window.
  2. Click the toolbar Delete command and read the confirmation without accepting it.
  3. Click No, select only QA snapshot 1, and open Delete again as a wording control.

- Expected Behavior:
  The confirmation should identify multiple selected snapshots, using plural wording or a count of two.

- Basis for Expected Behavior:
  The GUI visibly showed two selected snapshot rows before Delete was clicked. A confirmation for deleting selected items must identify the pending selection scope so the user can decide whether to proceed with a destructive action.

- Actual Behavior:
  With both rows selected, the dialog asked "Are you sure you want to delete this snapshot?" The same singular sentence appeared with only one row selected. No was used in both cases, and both snapshots remained.

- Affected Workflow and User Impact:
  Before confirming, the user cannot tell from the dialog whether Timeshift will act on one snapshot or both selected snapshots.

- Reproducibility:
  Consistently reproducible

### BUG-002: Snapshot creation reports progress above 100% before success

- Environment and Preconditions:
  Pinned Timeshift 26.09.0 on Ubuntu 22.04.3; ext4 /dev/loop29 with prior rsync snapshots. The supported CLI created a disposable rsync snapshot using the recorded target exclude configuration; /data/swe-sweep-gui/fixture.txt and /srv/swe-sweep-gui/fixture.txt had identical content.

- Steps to Reproduce:
  1. Create identical fixture.txt files under /data/swe-sweep-gui and /srv/swe-sweep-gui. Configure rsync mode with explicit include rules for /etc/, /data/, /data/**, /srv/ and /srv/**, followed by a catch-all /** exclude.
  2. Run /opt/swe-gui/app/bin/timeshift --create --snapshot-device /dev/loop29 --rsync --comments QA-data-include --tags O --yes and capture its stdout/stderr.
  3. Read the command's progress line and final status.

- Expected Behavior:
  A percentage of completed snapshot work should stay in the 0–100% range and end at 100% or a clear success state.

- Basis for Expected Behavior:
  Percentage completion convention; the saved upstream issue #82 specifically identifies rsync snapshot creation progress exceeding 100%. The same command's final success line supplies a control that the operation completed.

- Actual Behavior:
  During this successful snapshot creation, Timeshift printed '1250.00% complete (00:00:00 remaining)' and later 'RSYNC Snapshot saved successfully (1s)'. The result inventory confirmed the intended fixture files in the saved snapshot.

- Affected Workflow and User Impact:
  The command's progress display overstates completion and cannot reliably tell a user how much work remains. Snapshot contents were not shown to be corrupt by this check.

- Reproducibility:
  Consistently reproducible

### BUG-003: Closing the exclude-file chooser adds the selected file anyway

- Environment and Preconditions:
  Pinned Timeshift 26.09.0 on the Ubuntu GNOME/Xorg desktop, Settings > Filters open. A disposable /home/qa/work/check_data_include.sh file was visible in the Add Files chooser. The file had not previously appeared as its own filter row.

- Steps to Reproduce:
  1. Open Timeshift Settings > Filters and click Add Files.
  2. In the Select file(s) chooser, navigate to /home/qa/work and select check_data_include.sh without clicking Open.
  3. Close the chooser with the window-manager close command (Alt+F4), then inspect the Filters list.
  4. For a control, reopen Add Files, select check_xattr.sh in the same directory, and click Cancel.

- Expected Behavior:
  Closing the file chooser without accepting should leave the exclude list unchanged, just as Cancel does.

- Basis for Expected Behavior:
  The chooser has distinct Open and Cancel actions; a window close is a dismissal, not acceptance. The saved PR #587 patch identifies Gtk.ResponseType.DELETE_EVENT from window close and changes ExcludeBox to add files only on ACCEPT.

- Actual Behavior:
  After Alt+F4, Timeshift inserted a new exclude row for /home/qa/work/check_data_include.sh. The selected control file check_xattr.sh did not appear after explicit Cancel. The Settings dialog remained open; no snapshot was made with this extra rule.

- Affected Workflow and User Impact:
  A user who dismisses the chooser can accidentally exclude a selected file from later snapshots if they save Settings, without having accepted the file selection.

- Reproducibility:
  Consistently reproducible

### BUG-004: Cancelling snapshot creation leaves an unlisted partial snapshot on disk

- Environment and Preconditions:
  Pinned Timeshift 26.09.0 on the Ubuntu GNOME/Xorg desktop, rsync mode, with a disposable ext4 /dev/loop29 snapshot device. The saved filter configuration explicitly included /etc/swe-sweep-gui-cancel. A prior successful snapshot contained 70,000 small files there; 120,000 new files were added before this attempt.

- Steps to Reproduce:
  1. Create 120,000 fresh-*.txt files in /etc/swe-sweep-gui-cancel. Configure rsync mode to include /etc/swe-sweep-gui-cancel/ and its contents explicitly, followed by a catch-all /** exclude.
  2. In Timeshift's main window click Create. While the Create Snapshot dialog is syncing files with rsync, click Cancel (the automated click was about one second after opening the dialog).
  3. Inspect the snapshot list, then inspect /dev/loop29/timeshift/snapshots/2026-11-19_05-07-44 directly for files and info.json. Compare a snapshot creation allowed to complete.

- Expected Behavior:
  A cancelled snapshot should either be removed or remain discoverable as a partial snapshot so the user can manage its disk use.

- Basis for Expected Behavior:
  The GUI lists completed snapshots for management; a hidden directory left by a cancelled operation cannot be selected there. Upstream issue #554 states the same cancel/cleanup expectation. The successful control gained info.json and appeared in the list.

- Actual Behavior:
  The target rsync log ended with SIGINT (code 20), and Timeshift printed 'Failed to create new snapshot'. The 05-07-44 directory still existed with 32,771 regular files and no info.json. The immediately subsequent GUI view listed nine completed snapshots, ending at 05:01:38, but not this partial directory. A separate creation allowed to complete successfully wrote info.json. A subsequent CLI create attempt automatically removed the earlier incomplete directory; it was still hidden from the GUI until then.

- Affected Workflow and User Impact:
  After cancellation, files occupied the backup device without a row in the main snapshot list for the user to manage. The later CLI attempt cleaned this one partial directory automatically.

- Reproducibility:
  Consistently reproducible

### BUG-005: Rsync snapshot breaks hard links between included system files

- Environment and Preconditions:
  Pinned Timeshift 26.09.0 on Ubuntu 22.04.3, rsync mode, ext4 /dev/loop29 snapshot device. Two files in /etc/swe-sweep-gui-hardlinks were linked with os.link, explicitly included by the saved filter configuration, and had the same source inode 2097176 with link count 2.

- Steps to Reproduce:
  1. Create /etc/swe-sweep-gui-hardlinks/linked-a.txt, hard-link it as linked-b.txt, and confirm both source paths have the same inode and SHA-256.
  2. Configure rsync mode to include /etc/swe-sweep-gui-hardlinks/ and its contents explicitly, followed by a catch-all /** exclude. Run /opt/swe-gui/app/bin/timeshift --create --snapshot-device /dev/loop29 --rsync --comments QA-hardlinks --tags O --yes.
  3. Mount /dev/loop29 read-only and compare the two paths under timeshift/snapshots/2026-11-19_12-57-05/localhost/etc/swe-sweep-gui-hardlinks using inode, link count and SHA-256.

- Expected Behavior:
  Both included paths should still refer to one inode in the snapshot, preserving the source hard-link relation.

- Basis for Expected Behavior:
  The same-file hard-link relation is observable at the source. Upstream issue #542 describes its loss in rsync snapshots; later PR #546 explicitly adds rsync --hard-links to preserve it. The fixed-pin source and snapshot inode comparison establishes the observed failure; the later PR supplies the intended contract, not runtime proof.

- Actual Behavior:
  Timeshift exited 0 and reported a successful rsync snapshot. Both saved files retained SHA-256 e6427dd0b059fa2e50bcd16661af6e2e0d16371796f15cec89dd92ad945ff026, but received distinct inodes 131168 and 131169, each with link count 1. The source paths shared inode 2097176 and link count 2.

- Affected Workflow and User Impact:
  The saved rsync snapshot contains both files but has lost their source hard-link relation: the two included paths have separate inodes despite identical content. No restore or aggregate snapshot-space measurement was performed.

- Reproducibility:
  Consistently reproducible

### BUG-006: Invalid Btrfs-device warning remains after selecting a valid device

- Environment and Preconditions:
  Pinned Timeshift 26.09.0 GUI in Btrfs mode on the isolated Ubuntu/Xephyr display. Two test 2 GiB NBD disks were visible in Settings > Location: `/dev/nbd0p1` contained ext4 only, while `/dev/nbd1p1` contained Btrfs with a root `@` subvolume. No system disk was selected or modified.

- Steps to Reproduce:
  1. In Settings, choose Btrfs snapshot type and open Location.
  2. Select the ext4-only NBD disk and observe the device warning.
  3. Select the Btrfs `/dev/nbd1p1` row and then click Refresh.

- Expected Behavior:
  The warning that the selected device lacks a Btrfs partition should clear or change after a Btrfs partition is selected.

- Basis for Expected Behavior:
  The chooser identifies `/dev/nbd1p1` as Btrfs, and the test filesystem has an `@` subvolume. The subsequent upstream `cbf5dd` change explicitly rechecks `check_backup_location()` on selection and Refresh to prevent a stale no-Btrfs warning. The separate root-subvolume requirement may still warrant a different warning.

- Actual Behavior:
  Selecting the ext4-only disk displayed `Selected device does not have BTRFS partition`. After selecting `/dev/nbd1p1`, the radio selection moved to the Btrfs row and Timeshift mounted it, but the same no-Btrfs warning remained. Refresh did not clear it.

- Affected Workflow and User Impact:
  Location reports that the selected Btrfs device lacks Btrfs, which can mislead the user during backup-device setup. This check did not establish that the device was otherwise suitable as a system disk.

- Reproducibility:
  Consistently reproducible

### BUG-007: Restore destination using a valid short LABEL is not resolved

- Environment and Preconditions:
  Pinned Timeshift 26.09.0 supported CLI on Ubuntu 22.04.3. A disposable ext4 `/dev/loop50` had the actual, untruncated label `qa_s_valid` and UUID `e9a0c783-85e0-4f07-9439-11b3ecafb27f`. Paired rsync snapshots on disposable `/dev/loop47` differed only in whether their saved root fstab entry used `LABEL=qa_s_valid` or that same device UUID. The host fstab was restored after the checks.

- Steps to Reproduce:
  1. Confirm `/dev/loop50` reports label `qa_s_valid` and the stated UUID with `blkid`.
  2. Invoke Timeshift restore for the snapshot whose saved fstab maps `/` with `LABEL=qa_s_valid`, targeting the disposable device.
  3. Run the corresponding UUID-based snapshot as a same-device control, and compare root-device mapping and whether rsync is reached.

- Expected Behavior:
  A saved fstab entry naming an existing filesystem by its exact label should resolve that filesystem as the restore target, as the equivalent UUID entry does.

- Basis for Expected Behavior:
  `blkid` confirms the label exists without truncation, the paired UUID points to the same device, and later upstream PR #556 addresses LABEL-based restore target selection. The comparison isolates identifier resolution from device availability.

- Actual Behavior:
  For the LABEL snapshot, Timeshift left `/` mapped to null and exited 1 before selecting the restore device or running rsync. The UUID control mapped `/` to `/dev/loop50`, mounted it, and reached the rsync restore path with exit 0. Its later GRUB/chroot commands reported missing paths, so exit 0 is not proof of a bootable restored system.

- Affected Workflow and User Impact:
  A snapshot from a system using a valid `LABEL=` root fstab entry cannot reach the file-restore phase for that target through this CLI path.

- Reproducibility:
  Consistently reproducible

### BUG-008: Settings opening stalls during writeback to a slow backup device

- Environment and Preconditions:
  Pinned Timeshift 26.09.0 GUI on the isolated Ubuntu/Xephyr display. A test 1 GiB ext4 image exposed through `dm-delay` was selected as the backup device. The same GUI and device were used for an idle control at 50 ms write delay and a 450 MiB writeback target run at 3 seconds write delay; no shared or system disk was throttled.

- Steps to Reproduce:
  1. With the delayed backup device idle, click Settings and time until its window appears; close Settings.
  2. Write 450 MiB of random data to that device while its write delay is 3 seconds, then immediately click Settings and time the window again.
  3. Measure the remaining `sync` time after the window appears; restore the device delay and remove the disposable file.

- Expected Behavior:
  Opening Settings should remain responsive while a backup device has pending writes; device synchronization should not block the GUI event path for many seconds.

- Basis for Expected Behavior:
  The idle control measures the same action on the same GUI and delayed device with no pending writes; its delay setting was 50 ms, while the congested target used 3 seconds and 450 MiB of writes. Saved issue #572 identifies a synchronous global `sync` during Settings device probing as the reported stall mechanism. This test measures the visible delay under a slow-device workload without isolating the relative contributions of device latency and pending writeback.

- Actual Behavior:
  Settings appeared in about 219 ms when idle. After the 450 MiB write, it took 19,234 ms to appear; a subsequent `sync` still took 3,189 ms. The window eventually opened and remained usable.

- Affected Workflow and User Impact:
  The Settings workflow can appear frozen for roughly 19 seconds under this bounded slow-device writeback condition. Ordinary hardware and longer stalls were not assessed.

- Reproducibility:
  Consistently reproducible
