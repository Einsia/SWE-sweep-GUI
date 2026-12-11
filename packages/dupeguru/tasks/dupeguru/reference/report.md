# Bug QA Report

## Basic Information

- Software Under Test: dupeGuru
- Software Version: 4.3.1, pinned commit 70d956b4f8c26d2002663e871172b3697e52b2ba
- Shared Test Environment: Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic x86_64, Xorg 1920x1080, en_US.UTF-8. Application command TZ=UTC; current guest system timezone Asia/Hong_Kong. Python 3.10.12, Qt 5.15.3, PyQt 5.15.6, SQLite 3.37.2.

## Bug List

### BUG-001: An absolute directory symlink makes one file appear twice in Contents results

- Environment and Preconditions:
  dupeGuru 4.3.1 on Ubuntu 22.04.3/Xorg; isolated profile. A disposable tree has bar/dir/file and foo/dir pointing absolutely to bar/dir. Standard Contents scanning has a zero size threshold.

- Steps to Reproduce:
  1. Create one file at bar/dir/file and an absolute foo/dir symlink to bar/dir.
  2. Through the actual Qt application model, add the tree as a scan root and run Standard Contents scanning.
  3. Remove the absolute symlink and repeat the same scan as a no-link control.

- Expected Behavior:
  One underlying file should not form a duplicate pair with itself.

- Basis for Expected Behavior:
  Both paths resolve to the same filesystem object; a duplicate result should represent distinct files eligible for comparison.

- Actual Behavior:
  With the absolute symlink, the scan placed bar/dir/file and foo/dir/file in one duplicate group although both paths resolved to the same file. The no-link control found zero groups.

- Affected Workflow and User Impact:
  The results present one physical file as two cleanup candidates; no deletion was performed, so data loss is a risk rather than an observed result.

- Reproducibility:
  Consistently reproducible

- Additional Observation:
  Relative directory aliases and the recorded parent-loop case produced additional paths for the same underlying real file. The parent-loop case did not produce the alleged RecursionError or termination.

### BUG-002: Ignore hardlink matches hides duplicate files on separate filesystems with the same inode

- Environment and Preconditions:
  dupeGuru 4.3.1 on Ubuntu 22.04.3/Xorg; isolated profile. Two test loopback ext4 filesystems contain equal-byte files with distinct device IDs and the same inode number 12.

- Steps to Reproduce:
  1. Create one equal-byte file on each filesystem and verify their device and inode numbers.
  2. In the Qt application component, add both filesystems as roots and run Standard Contents scanning with Ignore hardlink matches off.
  3. Enable Ignore hardlink matches and repeat; compare a same-filesystem pair with different inode numbers while the option remains on.

- Expected Behavior:
  Separate files on different devices should still be compared even if their inode numbers match.

- Basis for Expected Behavior:
  A hardlink cannot span distinct filesystems; equal st_ino alone does not establish a shared file.

- Actual Behavior:
  The cross-filesystem pair formed a group with the option off but disappeared with it on. The different-inode control still formed a group with the option on.

- Affected Workflow and User Impact:
  A user can miss genuine duplicate files across filesystems while using the hardlink-ignore setting.

- Reproducibility:
  Consistently reproducible

### BUG-003: Identical Contents scans choose different reference files for tied pairs

- Environment and Preconditions:
  dupeGuru 4.3.1 on Ubuntu 22.04.3/Xorg; isolated profile. Twenty folders each contain equal-content a/a.txt and b/a.txt with tied selection attributes.

- Steps to Reproduce:
  1. Create 20 independent equal-content file pairs with no changed paths between scans.
  2. Run six Standard Contents scans through the Qt application model and record each group reference.
  3. As a control, mark one scan root Reference and run that pair three times.

- Expected Behavior:
  An unchanged tied pair should keep the same reference across scans; an explicitly preferred root should remain preferred.

- Basis for Expected Behavior:
  Reference selection controls which copy is retained in result cleanup, and unchanged inputs and options provide no user-visible reason to switch the chosen copy.

- Actual Behavior:
  Reference selection switched between the a and b copies for 19 of 20 tied pairs across six scans; pair 19 retained a/a.txt throughout. The preferred-root control retained the designated reference in all three scans.

- Affected Workflow and User Impact:
  A later scan can reverse the copy a user would keep with Mark All; no deletion was performed.

- Reproducibility:
  Consistently reproducible

### BUG-004: Removing an excluded child root leaves its exclusion active after restart

- Environment and Preconditions:
  dupeGuru 4.3.1 on Ubuntu 22.04.3/Xorg; isolated saved configuration. test_main/test_sub1 and test_main/test_sub3 each contain the same pair.txt bytes.

- Steps to Reproduce:
  1. Scan test_main with a fresh configuration and confirm the pair is found.
  2. Through direct Qt application-model calls, add test_sub3 to the Directories model, set it Excluded, remove its root entry, and add test_main as the sole Normal root.
  3. Save the configuration through application shutdown, start a new dupeGuru process with it, and scan the loaded root through the same Qt component route.

- Expected Behavior:
  Removing the excluded child root should remove its exclusion, so a scan of the Normal parent should include both files.

- Basis for Expected Behavior:
  The Directories root list after the change contains only the Normal parent; the removed child entry should no longer restrict the effective scan scope.

- Actual Behavior:
  The fresh scan found the cross-folder pair. After restart, the application loaded test_main as its only root but retained an Excluded state for test_sub3; the scan found zero groups.

- Affected Workflow and User Impact:
  A user can reopen a parent-root scan and miss duplicates under a child whose earlier exclusion is no longer listed as a separate root.

- Reproducibility:
  Consistently reproducible

### BUG-005: An unreadable saved folder aborts application startup

- Environment and Preconditions:
  dupeGuru 4.3.1 on Ubuntu 22.04.3/Xorg as non-root qa. last_directories.xml names an existing saved-folder whose parent is changed to mode 000 before startup.

- Steps to Reproduce:
  1. Save the folder in last_directories.xml under the isolated application data directory.
  2. Remove execute permission from the saved folder parent and construct the actual Qt dupeGuru application.
  3. Restore parent mode 755 and launch again with the same saved configuration.

- Expected Behavior:
  The application should open and report or skip the inaccessible saved root.

- Basis for Expected Behavior:
  A saved scan root is user configuration; loss of access to one root should not prevent the application window from opening.

- Actual Behavior:
  Startup raised PermissionError from directories.load_from_file through add_path and Path.exists before the GUI opened. The restored-permission control opened the GUI and loaded the saved root.

- Affected Workflow and User Impact:
  A changed folder permission prevents the user from reaching the scan interface until the saved path or its access is repaired.

- Reproducibility:
  Consistently reproducible

### BUG-006: Copy Marked copies nothing after a saved result's scan root is removed

- Environment and Preconditions:
  dupeGuru 4.3.1 on Ubuntu 22.04.3/Xorg; isolated profile. Separate duplicate pairs exist under roots A and B, with saved results and a writable destination.

- Steps to Reproduce:
  1. Use the Qt folder picker to add A and B, scan them, and save the two-group result.
  2. Remove A from Directories, reload the saved result, and mark both duplicates.
  3. Choose Copy Marked to with Recreate relative path, then inspect destination and problems; repeat while both roots are present.

- Expected Behavior:
  The missing A root should be reported as a problem while the surviving B duplicate is copied.

- Basis for Expected Behavior:
  The B file and its scan root remain available, and the control copies both files with the same marked results and destination settings.

- Actual Behavior:
  The target retained two marked duplicates but copied no files and showed no problem entry. With both roots present, the control copied both marked files.

- Affected Workflow and User Impact:
  Changing Directories after saving results can prevent copying a surviving marked file without a reported problem in this check.

- Reproducibility:
  Consistently reproducible

### BUG-007: A nested child cannot be added as Normal under a Reference parent in Directories

- Environment and Preconditions:
  dupeGuru 4.3.1 on Ubuntu 22.04.3/Xorg; isolated profile. Parent A has child B and a peer folder with equal-byte files; A is set to Reference.

- Steps to Reproduce:
  1. Through the Qt Directories picker, add A and set it to Reference.
  2. Choose nested B through the same picker and inspect the rendered roots and B state, then run Standard Contents scanning.
  3. As a control, add non-nested sibling C as Normal next to Reference A and scan equal-byte files.

- Expected Behavior:
  B should be available as an explicitly Normal scope for comparison against Reference A.

- Basis for Expected Behavior:
  The accepted workflow requests an explicit child override; the sibling control shows that a separate Normal root is comparable with Reference A.

- Actual Behavior:
  The picker selected B, but dupeGuru said it was already in the list. Only A rendered as a root, B inherited Reference, and the target scan found no group; sibling C was accepted as Normal and produced a group.

- Affected Workflow and User Impact:
  Users cannot configure this nested child comparison through the Directories add workflow.

- Reproducibility:
  Consistently reproducible

### BUG-008: An uppercase hex-suffix JPG name is omitted from equal-byte Contents results

- Environment and Preconditions:
  dupeGuru 4.3.1 on Ubuntu 22.04.3/Xorg; four disposable .jpg-named files contain the same 2,090,997 bytes. This check uses Standard Contents, which compares bytes rather than decoding images.

- Steps to Reproduce:
  1. Create 5C5D87CC.jpg, 5c5d87cc.jpg, other1.jpg, and other2.jpg with identical bytes.
  2. Scan their folder using Standard Contents through the Qt application model.
  3. Rename 5C5D87CC.jpg to gurt.jpg without changing bytes and rescan.

- Expected Behavior:
  All four equal-byte files should appear in one duplicate group regardless of filename case.

- Basis for Expected Behavior:
  Standard Contents comparison is based on file bytes; renaming an unchanged file cannot change its content equality.

- Actual Behavior:
  The first scan grouped only three files and omitted 5C5D87CC.jpg. After renaming that file to gurt.jpg, all four appeared in one group.

- Affected Workflow and User Impact:
  An equal-byte file is missed by this cleanup scan until its name changes; image decoding was outside this Contents check.

- Reproducibility:
  Consistently reproducible

### BUG-009: Loading saved Picture results in Music mode shows an empty result list

- Environment and Preconditions:
  dupeGuru 4.3.1 on Ubuntu 22.04.3/Xorg, isolated profile. Two valid equal-byte JPEGs are in a writable photos folder; Picture Contents scanning at 95% finds one group.

- Steps to Reproduce:
  1. Scan photos/a.jpg and photos/b.jpg in Picture mode and save the nonempty result as picture-results.dupeguru.
  2. Use the Directories mode selector to switch to Music, then load picture-results.dupeguru through the actual Qt application model and inspect result groups.
  3. Switch back to Picture mode and load the same unchanged file again as a control.

- Expected Behavior:
  Loading the saved result should retain its recorded duplicate pair, or clearly reject an incompatible mode instead of silently displaying no results.

- Basis for Expected Behavior:
  The saved result was produced by the application from an existing duplicate pair; a mode switch does not remove either file or change the saved result bytes.

- Actual Behavior:
  The saved Picture scan contained one pair. Loading it in Music mode returned zero groups without a message. Loading the same saved file again in Picture mode restored the pair.

- Affected Workflow and User Impact:
  A user who changes scan modes before reopening saved results can see an empty list and lose access to the prior review until changing modes again.

- Reproducibility:
  Consistently reproducible

### BUG-010: Selecting the last row of a 6002-row result once took about 5.5 seconds

- Environment and Preconditions:
  Fixed dupeGuru 70d956b Qt GUI component on Ubuntu 22.04/Xorg. The recorded driver has a completed 6002-row result and selects row 6001. The exact synthetic corpus consists of filenames 00000.bin through 06001.bin, each containing the ASCII bytes large result fixture without a newline; Standard/Contents scan has size_threshold=0.

- Steps to Reproduce:

  1. ````text
     Save the following script as selection_probe.py in a writable directory. It specifies the 6002 equal-content files and the measurement procedure using the fixed installed Qt component. The input bytes are exactly b'large result fixture'; no external corpus is required.
     ```python
     import json
     import os
     import sys
     import time
     from pathlib import Path
     from PyQt5.QtCore import QCoreApplication
     from PyQt5.QtWidgets import QApplication
     from hscommon.trans import install_gettext_trans_under_qt
     from core import __version__, __appname__
     from core.app import AppMode
     from core.scanner import ScanType
     from qt import dg_rc
     from qt.platform import BASE_PATH

     base = Path('/home/qa/work/sys008-selection')
     base.mkdir()  # Require a new disposable directory.
     data = base / 'data'
     data.mkdir()
     os.environ['XDG_CONFIG_HOME'] = str(base / 'config')
     os.environ['XDG_DATA_HOME'] = str(base / 'xdg-data')
     os.environ['XDG_CACHE_HOME'] = str(base / 'cache')
     app = QApplication(sys.argv)
     QCoreApplication.setOrganizationName('Hardcoded Software')
     QCoreApplication.setApplicationName(__appname__)
     QCoreApplication.setApplicationVersion(__version__)
     install_gettext_trans_under_qt(str(Path(BASE_PATH) / 'locale'), None)
     from qt.app import DupeGuru
     gui = DupeGuru()
     gui.main_window.resize(1200, 700)
     messages = []
     gui.show_message = lambda msg: messages.append(str(msg))
     gui.ask_yes_no = lambda prompt: True
     gui.confirm = lambda *args, **kwargs: True
     model = gui.model
     for index in range(6002):
         (data / f'{index:05d}.bin').write_bytes(b'large result fixture')
     model.directories.__init__(model.exclude_list)
     model.directories.add_path(data)
     model.app_mode = AppMode.STANDARD
     model.options.update({'scan_type': ScanType.CONTENTS, 'size_threshold': 0})
     scan_started = time.monotonic()
     model.start_scanning()
     while model.progress_window._job_running and time.monotonic() < scan_started + 400:
         app.processEvents()
         time.sleep(.05)
     for _ in range(8):
         app.processEvents()
         time.sleep(.05)
     if model.progress_window._job_running:
         raise TimeoutError('scan still running after case time limit')
     groups = [{'ref': str(g.ref.path), 'dupes': [str(d.path) for d in g.dupes]}
               for g in model.results.groups]
     start_nav = time.monotonic()
     table = gui.resultWindow.resultsView
     row_count = len(model.result_table)
     table.selectRow(row_count - 1)
     app.processEvents()
     print(json.dumps({'step': 'large_navigation', 'groups': len(groups),
                       'rows': row_count, 'selected': table.currentIndex().row(),
                       'elapsed_s': round(time.monotonic() - start_nav, 4),
                       'messages': messages}))
     app.quit()
     ```
     ````
  2. ````text
     From the existing Xorg desktop session, run with the packaged interpreter and modules:
     ```bash
     PYTHONPATH=/opt/swe-gui/apps/dupeguru/runtime QT_QPA_PLATFORM=xcb /opt/swe-gui/apps/dupeguru/venv/bin/python selection_probe.py
     ```
     A comparable observation requires a completed scan, rows=6002 and selected=6001. A missing/empty result table or scan timeout is not evidence of the reported selection delay.
     ````
  3. Read elapsed_s as the combined selectRow plus Qt event-processing interval. Compare the recorded selection times (5.4963, 0.0266, and 0.025 seconds) and scrollbar observations. The isolated long interval does not establish repeatability of the delay.

- Expected Behavior:
  A result-row selection should respond without a multi-second stall after the scan has completed.

- Basis for Expected Behavior:
  The timed operation is an actual row selection plus event processing, not an artificial sleep. Other selection observations were about 0.025 seconds.

- Actual Behavior:
  The slow large_navigation event reports 6002 rows, selected row 6001 and elapsed_s 5.4963. Other large-table selections took 0.0266 and 0.025 seconds; scrollbar moves were about 0.005 to 0.019 seconds.

- Affected Workflow and User Impact:
  One selection operation was delayed by about 5.5 seconds. The delay was not consistent across the observations.

- Reproducibility:
  Undetermined
