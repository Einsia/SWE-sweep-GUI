# Bug QA Report

## Basic Information

- Software Under Test: Xarchiver
- Software Version: 0.5.4.26, pinned commit 9ab29503a104d0f2ca07a5c7b8d9d8c8c43ce004, installed build
- Shared Test Environment: Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic x86_64, GNOME/Xorg 1920x1080, LANG=en_US.UTF-8; guest system timezone Asia/Hong_Kong, desktop clock observed +08:00, session timezone unknown (TZ unset); GTK 3.24.33 and GLib 2.72.4. Test commands used TZ=UTC.

## Bug List

### BUG-001: Malformed URI drop is reported as a mixed archive and file drop

- Environment and Preconditions:
  Pinned Xarchiver 0.5.4.26 on the assigned Xorg desktop had plain.zip open. A test GTK 3 drag source emitted controlled text/uri-list bytes to the archive window: malformed 'not-a-uri\r\nalso-not-a-uri\r\n', empty bytes, and a valid mixed archive/file URI list.

- Steps to Reproduce:
  1. Open plain.zip in Xarchiver and use the recorded GTK 3 drag source to drop a genuine archive/file URI mix.
  2. Drop the malformed text/uri-list bytes 'not-a-uri\r\nalso-not-a-uri\r\n' on the archive content area.
  3. Drop an empty URI list through the same source and compare all three dialogs.

- Expected Behavior:
  A completely malformed URI list should receive the same invalid/empty-list operation error as an empty URI list, according to the cited fix description; the mixed-type warning applies only to a genuine archive-plus-file list.

- Basis for Expected Behavior:
  The cited fix description says a malformed URI list uses the empty-list error dialog; the genuine mixed URI list is the control for the mixed-type warning.

- Actual Behavior:
  The malformed 27-byte payload displayed 'Can't perform this action: You can drop either archives to open or files to add. It is not possible to do both at the same time.' The valid mixed list displayed that same dialog. The empty list instead displayed 'Sorry, I could not perform the operation!'. Both accepted malformed-URI atoms share this physical observation.

- Affected Workflow and User Impact:
  A malformed drag is reported as a contradictory mixed file/archive action, so the user receives the wrong reason for the rejected drop. No archive corruption or crash was observed.

- Reproducibility:
  Consistently reproducible

### BUG-002: Correct password fails to extract an AES-256 ZIP member

- Environment and Preconditions:
  Pinned Xarchiver 0.5.4.26 on Ubuntu 22.04.3/Xorg; aes.zip contains the known 13-byte secret.txt encrypted as ZIP AES-256 with password 'password'. The same source was also archived with ordinary ZIP password encryption for a GUI control.

- Steps to Reproduce:
  1. Open aes.zip in Xarchiver and select secret.txt.
  2. Choose Extract files, enter the correct password 'password', set /home/qa/work/aes-correct, and click Extract.
  3. Compare with 7z extraction of the same fixture using that password.

- Expected Behavior:
  A valid AES-256 encrypted ZIP should extract its member with the correct password, as 7z can with this exact fixture.

- Basis for Expected Behavior:
  The exact archive and password extract with 7z; the listed member is a valid AES-256 ZIP member.

- Actual Behavior:
  Xarchiver showed 'An error occurred! Please check the Store archiver output option to see it.' and produced no secret.txt in the target directory. The member had listed in the GUI before extraction.

- Affected Workflow and User Impact:
  The observed GUI route could list but could not extract this valid AES-256 ZIP member, preventing access to its content through Xarchiver in this check.

- Reproducibility:
  Consistently reproducible

### BUG-003: Containing-directory option is ignored for a tar.gz with dot root

- Environment and Preconditions:
  Pinned Xarchiver 0.5.4.26 on Xorg. bupstash-v0.11.1-man.tar.gz has stored members ./, ./bupstash.1, and ./bupstash-authors.7. A control tar.gz has the same two file payloads at archive root without a ./ member. Fresh destinations were empty.

- Steps to Reproduce:
  1. Open the tar.gz containing ./bupstash.1 and ./bupstash-authors.7 in Xarchiver.
  2. Choose Extract files, leave All files and Ensure a containing directory checked, enter an empty destination and extract.
  3. Repeat with the no-dot-root control tar.gz and compare output trees.

- Expected Behavior:
  The checked Ensure a containing directory option creates an archive-named folder around the extracted members, including when the tar has a ./ root entry.

- Basis for Expected Behavior:
  The checked GUI option promises archive-named containment; the no-dot-root control creates that containing folder.

- Actual Behavior:
  The ./ target wrote bupstash.1 and bupstash-authors.7 directly into the destination with no bupstash-v0.11.1-man/ folder. The no-./ control created bupstash-no-dot-root/ containing both members.

- Affected Workflow and User Impact:
  Tar archives whose root is ./ can scatter extracted files directly into the selected destination despite the user's checked grouping option.

- Reproducibility:
  Consistently reproducible

### BUG-004: Selected extraction ignores visibly checked containing-directory option

- Environment and Preconditions:
  Pinned Xarchiver 0.5.4.26 on the assigned Xorg desktop with nav.zip open. The ZIP contains nested/inside.txt and other top-level entries. The nested row was selected; two fresh destination directories were empty.

- Steps to Reproduce:
  1. Open nav.zip, select nested, and open Extract files.
  2. Leave Selected files and the visibly checked Ensure a containing directory setting, set /home/qa/work/selected-containing-test, and extract.
  3. Repeat with All files and the same checked setting into /home/qa/work/all-containing-control.

- Expected Behavior:
  A visibly checked Ensure a containing directory setting creates an archive-named containing folder for the selected extraction, as it does for All files.

- Basis for Expected Behavior:
  The visible checked option states that output should be grouped in an archive-named folder; All files mode confirms the expected grouping.

- Actual Behavior:
  Selected mode showed Ensure a containing directory checked but disabled. The target destination contained nested/inside.txt directly and no nav/ folder. All-files mode showed the same setting checked and enabled, and produced nav/nested/inside.txt under its destination.

- Affected Workflow and User Impact:
  A user extracting selected entries can place them directly in the chosen destination despite the visible checkmark, mixing them with existing files instead of grouping them under the archive name.

- Reproducibility:
  Consistently reproducible

### BUG-005: Tilde extraction destination is treated as a literal directory name

- Environment and Preconditions:
  Pinned Xarchiver 0.5.4.26 on the assigned Xorg desktop with plain.zip open. The ZIP contains plain/its.txt. Fresh /home/qa/foo, /home/qa/work/~/foo, and /home/qa/qa-tilde-review-control directories were empty before extraction.

- Steps to Reproduce:
  1. Open plain.zip and choose Extract files with All files and Without any path selected.
  2. Enter ~/foo as the destination, move focus out of the field, confirm ~/foo remains displayed, and click Extract.
  3. Inspect /home/qa/foo and /home/qa/work/~/foo; repeat with the absolute destination /home/qa/qa-tilde-review-control.

- Expected Behavior:
  The tilde-prefixed destination resolves to the current user's home directory, so the member appears beneath /home/qa/foo.

- Basis for Expected Behavior:
  A home-relative ~/foo path denotes the current user's /home/qa/foo; the same archive and GUI settings extract into an absolute-path control directory.

- Actual Behavior:
  The fresh target dialog displayed ~/foo. From empty destinations, the target extraction left /home/qa/foo empty and created a 13-byte its.txt under the literal /home/qa/work/~/foo directory. The absolute-path control created byte-identical its.txt in its intended destination.

- Affected Workflow and User Impact:
  Entering ~/foo places the extracted file in an unintended literal tilde directory in the observed All files / Without any path workflow; an absolute destination works.

- Reproducibility:
  Consistently reproducible

### BUG-006: Extract-to command silently forwards to an open Xarchiver instance

- Environment and Preconditions:
  Pinned Xarchiver 0.5.4.26 was running with dated.zip open. plain.zip was a valid ZIP with plain/its.txt. Two initially empty destination directories were prepared.

- Steps to Reproduce:
  1. Keep one Xarchiver window open and invoke /opt/swe-gui/app/bin/xarchiver /home/qa/work/fixtures/plain.zip --extract-to=/home/qa/work/cli-while-running.
  2. Inspect the requested destination and the existing GUI after the command exits.
  3. Close Xarchiver and repeat with --extract-to=/home/qa/work/cli-alone.

- Expected Behavior:
  The second invocation should extract plain/its.txt into its requested destination even when an Xarchiver instance is already open.

- Basis for Expected Behavior:
  The same binary and archive extract to the requested directory when run without an existing instance.

- Actual Behavior:
  The second invocation exited with status 0 and forwarded plain.zip into the existing Xarchiver window, but /home/qa/work/cli-while-running contained no files after a two-second wait. The standalone control extracted plain/its.txt into /home/qa/work/cli-alone.

- Affected Workflow and User Impact:
  A file-manager or script extraction command issued while Xarchiver is already open can leave the requested destination empty despite a successful command exit.

- Reproducibility:
  Consistently reproducible

### BUG-007: ZIP files with leading markers are rejected despite readable members

- Environment and Preconditions:
  Pinned Xarchiver was running; two copies of a valid multi-member ZIP were prefixed with bytes 50 4b 07 08 and ASCII PK00 respectively. Unzip tested all members of both marked copies successfully.

- Steps to Reproduce:
  1. Open unmarked marker-base.zip in Xarchiver as a control.
  2. Open marker-0708.zip and marker-00.zip through the same GUI chooser.
  3. Compare the archive tabs and unzip-readable members.

- Expected Behavior:
  Both marked ZIPs should be recognized and show the known archive members, as the valid ZIP control does.

- Basis for Expected Behavior:
  The marker ZIPs remain readable with unzip, and the unmarked control opens with the same members.

- Actual Behavior:
  Each marked ZIP produced an Archive format is not recognized! error dialog; neither added a member tab. The unmarked ZIP displayed top.txt and three folders.

- Affected Workflow and User Impact:
  A user cannot inspect either marked but unzip-readable ZIP through Xarchiver's archive explorer.

- Reproducibility:
  Consistently reproducible

### BUG-008: BusyBox gzip backend prevents a valid gzip archive from opening

- Environment and Preconditions:
  Xarchiver 0.5.4.26 on Ubuntu 22.04.3/Xorg. sample.txt.gz contains a 21-byte sample.txt member. A test PATH directory supplies a gzip symlink to BusyBox 1.30.1; the control uses GNU gzip. The installed Xarchiver binary is the pinned build.

- Steps to Reproduce:
  1. Close Xarchiver, prepend the test directory containing a gzip symlink to /usr/bin/busybox to PATH, and open sample.txt.gz with the pinned Xarchiver binary.
  2. Observe the archive list after five seconds and record the dialog. Trace the Xarchiver child commands if the backend cause must be checked.
  3. Close Xarchiver and reopen the same file with the ordinary GNU gzip PATH; compare the listed member.

- Expected Behavior:
  The valid gzip archive lists sample.txt with its 21-byte original size, or handles the backend's unsupported listing option without rejecting the readable archive.

- Basis for Expected Behavior:
  The exact fixture decompresses successfully with BusyBox -d, and the same fixed Xarchiver binary lists it with GNU gzip. Issue #144 describes the gzip -l compatibility problem.

- Actual Behavior:
  With BusyBox selected, Xarchiver showed 'An error occurred! Please check the Store archiver output option to see it.' and no member. The execve trace recorded its gzip -l invocation exiting 1; BusyBox reported 'invalid option -- l'. With GNU gzip, Xarchiver listed sample.txt, original size 21 and compressed size 52.

- Affected Workflow and User Impact:
  The observed BusyBox-backed workflow cannot inspect a readable gzip member in Xarchiver.

- Reproducibility:
  Consistently reproducible

### BUG-009: Failed archive open leaves the preferred temporary directory full until Xarchiver exits

- Environment and Preconditions:
  Pinned Xarchiver 0.5.4.26 on Ubuntu 22.04/Xorg. A valid gzip contains a 33,554,432-byte large.txt member. In a test configuration, preferred_temp_dir points to a private 8 MiB tmpfs; the control points to a roomy task directory. The same binary and archive are used for both.

- Steps to Reproduce:
  1. Set Xarchiver's preferred temporary directory to the private 8 MiB tmpfs, then open large.txt.gz in the GUI.
  2. Dismiss the error dialog but keep Xarchiver open; inspect the selected temporary directory and its free space.
  3. Close Xarchiver and inspect that directory again. Reopen the same gzip with a roomy preferred temporary directory as a control.

- Expected Behavior:
  After the failed archive open exhausts the selected temporary directory, Xarchiver releases its partial decompressed work file without requiring the user to quit the application.

- Basis for Expected Behavior:
  The temporary file is Xarchiver's own xa-tmp.decompressed, not user output. Issue #100 identifies cleanup after a temporary-space failure; the roomy-directory control confirms the archive is valid and opens normally.

- Actual Behavior:
  The GUI displayed 'An error occurred!' and no archive member. After dismissing the dialog, while Xarchiver remained open, the 8 MiB tmpfs was 100% full and xa-tmp.decompressed remained at 8,388,608 bytes. Closing the application removed the file. With a roomy preferred directory, the same gzip opened and listed large.txt at original size 33,554,432 bytes.

- Affected Workflow and User Impact:
  One failed archive open consumes the selected temporary area for the rest of the live Xarchiver session; further operations needing that space require application exit or manual cleanup. This check did not find a file persisting after exit.

- Reproducibility:
  Consistently reproducible
