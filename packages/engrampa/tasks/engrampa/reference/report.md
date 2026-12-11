# Engrampa Bug QA Report

## Basic Information

- **Software Under Test:** Engrampa Archive Manager
- **Software Version:** 1.28.2, pinned commit bd3658c2d4a24f2841ba1cdb1fa9aeff490df74f
- **Shared Test Environment:** Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic x86_64, GNOME Shell on Xorg 1920x1080, LANG=en_US.UTF-8; guest system timezone Asia/Hong_Kong (+0800), desktop session timezone unknown (session TZ absent; observed desktop clock offset +0800 against the UTC probe). Relevant backends include p7zip 16.02 and unzip 6.0.

### BUG-001: Selected TAR member is refused when destination fits that member

**Environment and Preconditions:**

A 43 MiB TAR contained selected-18MiB.bin (18,874,368 bytes) and other-25MiB.bin (26,214,400 bytes); the destination tmpfs had 31,457,280 bytes free.

**Steps to Reproduce:**

1. In the pinned GUI selected only the 18 MiB row, chose Extract > Selected files, selected the 30 MiB destination, and invoked Extract.

**Expected Behavior:**

The selected member should extract when its own 18 MiB fits the available 30 MiB.

**Basis for Expected Behavior:**

The selected 18,874,368-byte file fits within the measured 31,457,280 free bytes; the same GUI selection extracts successfully to a roomy destination.

**Actual Behavior:**

The GUI reported 'Insufficient remaining disk space' and the selected destination remained empty. Control: The same member and GUI selection extracted at a roomy destination; SHA256 matched the original member.

**Affected Workflow and User Impact:**

A user cannot extract that chosen small member from a larger TAR to a destination that has enough room for the chosen member alone.

**Reproducibility:**
  Consistently reproducible

### BUG-002: Explicit extract-to destination still opens a folder chooser

**Environment and Preconditions:**

Engrampa 1.28.2, commit bd3658c2d4a24f2841ba1cdb1fa9aeff490df74f, on the Ubuntu/Xorg desktop. The ordinary 280-byte sample.zip contains the two entries shown by the GUI, items.csv (30 bytes) and notes.txt (36 bytes). The fresh invocation exported XDG_DATA_DIRS=/opt/swe-gui/app/share:/usr/local/share:/usr/share and GSETTINGS_SCHEMA_DIR=/opt/swe-gui/app/share/glib-2.0/schemas, and specified a fresh user-writable destination for extraction.

**Steps to Reproduce:**

1. In the schema-configured desktop session, launch the installed /opt/swe-gui/app/bin/engrampa with --extract-to=/home/qa/output/engrampa-extract-fresh --force /opt/swe-gui/materials/sample.zip.
2. After a three-second wait, inspect the process command line and window PID, then capture the Extract dialog before making another folder choice. Compare with the ordinary GUI extraction control for the same sample.zip.

**Expected Behavior:**

The documented --extract-to=FOLDER route should use the supplied destination and quit after extraction; --force should create the destination without asking for confirmation. It should not substitute the destination-selection route of --extract.

**Basis for Expected Behavior:**

At the selected pin, src/main.c:63-80 and data/engrampa.1:43-56 explicitly distinguish --extract-to (extract to the specified folder and quit) from --extract (ask for the destination), and define --force as creating the destination without confirmation. Saved issue #523 and PR #562 describe the same redundant chooser symptom. The normal GUI control establishes that this ordinary ZIP and backend could extract its two entries.

**Actual Behavior:**

The command record identified PID 24771 with the full --extract-to=...-fresh --force sample.zip command, and wmctrl identified an Extract dialog owned by that same PID. The dialog showed the chooser browsing /opt/swe-gui/materials and waiting on its Extract button instead of using the supplied destination directly. A find command printed no files after the three-second wait, but it suppressed stderr, so this does not prove that the destination existed and was empty. The earlier ordinary GUI control showed Extraction completed successfully and listed items.csv (30 bytes) and notes.txt (36 bytes).

**Affected Workflow and User Impact:**

This explicit-destination invocation reached an interactive destination chooser and therefore required additional user input at the observed point. The report is limited to that redundant prompt; it does not claim archive corruption, a hang, or an independently measured extraction timeout.

**Reproducibility:**
  Consistently reproducible

### BUG-003: Opening tar.zst shows only a nested TAR instead of its member

**Environment and Preconditions:**

Pinned Engrampa 1.28.2 on the owned GNOME Xorg guest. control.tar.xz and control.tar.zst each contain the same 32-byte member.txt; tar lists the member in both archives.

**Steps to Reproduce:**

1. Opened control.tar.xz in Engrampa as the normal control, then opened control.tar.zst in Engrampa and double-clicked its displayed control.tar entry.

**Expected Behavior:**

Engrampa should list member.txt directly inside the tar.zst, as it did for the same TAR payload compressed with xz.

**Basis for Expected Behavior:**

Both compressed files contain the same TAR payload and member.txt; the xz variant opens directly to that member in the same GUI.

**Actual Behavior:**

The tar.xz window listed member.txt directly. The tar.zst window listed only control.tar (122 bytes). Double-clicking control.tar opened a separate Archive Manager window that listed member.txt. Control: The matched control.tar.xz opened in Engrampa and directly listed member.txt (32 bytes) without opening a nested archive window.

**Affected Workflow and User Impact:**

Browsing the contents of this tar.zst required an extra archive-opening step and a separate window; the member was not available in the initial Engrampa listing.

**Reproducibility:**
  Consistently reproducible

- Additional Observation:
  In a separate fixed-pin desktop observation, control.tar.Z listed member.txt, while a byte-identical suffixless archive showed only one unknown-type 262-byte compressed item. uncompress and tar independently validated the contents. Exact byte-identical ordinary inputs are supplied at /opt/swe-gui/fixtures/engrampa/archives/control.tar.Z and suffixless-archive.

### BUG-004: Correct Unicode ZIP passwords fail in GUI extraction

**Environment and Preconditions:**

Pinned Engrampa 1.28.2 with p7zip 16.02 on the owned Xorg guest. Info-ZIP created three encrypted ZIPs containing the same 25-byte unicode-member.txt with passwords pass№123, pass℅123 and pass€123. unzip -t -P with each exact UTF-8 password succeeded.

**Steps to Reproduce:**

1. For each ZIP, launched Engrampa's --extract-to GUI route, selected a fresh destination, and pasted the matching password into its Password required dialog. The input driver contains the exact password strings and GUI key sequence.

**Expected Behavior:**

Each known correct password should decrypt and extract unicode-member.txt, as independently verified by unzip with the same bytes.

**Basis for Expected Behavior:**

unzip -t -P succeeded with each exact UTF-8 password on the same archive; the ASCII-password GUI control also extracted matching bytes.

**Actual Behavior:**

For each of №, ℅ and €, Engrampa displayed 'An error occurred while extracting files' with 'ERROR: Wrong password : unicode-member.txt'. Each destination contained a zero-byte member instead of the 25-byte source. Control: An Info-ZIP archive of the same 25-byte member encrypted with ASCII password pass123 was extracted through the same Engrampa GUI route; its destination member was 25 bytes and matched the source SHA256. The three Unicode archives passed unzip -t -P independently.

**Affected Workflow and User Impact:**

Users of these three UTF-8 password variants cannot extract the member through this Engrampa GUI path despite having the correct password; a failed attempt leaves a zero-byte output file.

**Reproducibility:**
  Consistently reproducible

### BUG-005: Gzip integrity result omits the test outcome

**Environment and Preconditions:**

The pinned Engrampa desktop opened a valid one-member gzip cfile, integrity-member.txt.gz. gzip -tv independently returned OK for the same file.

**Steps to Reproduce:**

1. Selected Archive > Test Integrity in the gzip archive window and inspected the resulting Test Result dialog. Ran the same menu action on a valid ZIP containing the same member as the GUI control.

**Expected Behavior:**

The Test Result dialog should state the integrity outcome for the tested gzip archive, as it does for the working ZIP control.

**Basis for Expected Behavior:**

The Archive > Test Integrity result must communicate success or failure; gzip -tv returns OK for the exact file and the GUI ZIP comparison displays Everything is Ok.

**Actual Behavior:**

The gzip Test Result dialog displayed only '/home/qa/output/verification/integrity-member.txt.gz:' and no success or failure status. The ZIP control dialog displayed the 7-Zip test output ending 'Everything is Ok'. Control: The ZIP GUI integrity dialog showed a clear successful outcome; gzip -tv printed OK for the exact gzip fixture and its member appeared in Engrampa.

**Affected Workflow and User Impact:**

The user cannot tell from Engrampa's gzip Test Result dialog whether this gzip integrity test succeeded; this does not imply that the archive is corrupt.

**Reproducibility:**
  Consistently reproducible

### BUG-006: AR members with different leading spaces display the same name

**Environment and Preconditions:**

A GNU ar archive contained two one-byte members named ' test' and '  test'; ar t preserved the different counts of leading spaces.

**Steps to Reproduce:**

1. Opened ar-spaces.a in the pinned Engrampa desktop binary and inspected both listed member names.

**Expected Behavior:**

The Name column should show the exact distinct AR member names, including one versus two leading spaces.

**Basis for Expected Behavior:**

GNU ar lists ' test' and '  test' as distinct member names in the exact fixture; the archive list must distinguish them.

**Actual Behavior:**

Engrampa displayed two one-byte rows, but both Name cells read test with no visible leading blanks. Control: GNU ar t on the same archive printed ' test' and '  test' as separate names; both members were present in Engrampa's two-row listing.

**Affected Workflow and User Impact:**

A user cannot distinguish these different archive member names from the displayed Name cells in this check.

**Reproducibility:**
  Consistently reproducible

### BUG-007: Full-disk ZIP creation reports an invalid archive instead of disk space

**Environment and Preconditions:**

A task-only 30 MiB tmpfs was filled with a 30 MiB file and had zero available bytes according to df. The pinned GUI New dialog targeted that mount.

**Steps to Reproduce:**

1. Used Engrampa New to create a ZIP on the full mount, then used the GUI Add chooser for source file A.

**Expected Behavior:**

The failure should identify insufficient free space on the target filesystem.

**Basis for Expected Behavior:**

A zero-free-byte destination cannot store the new ZIP; the roomy destination successfully creates one through the same GUI path, so a capacity failure should be identified as such.

**Actual Behavior:**

The GUI showed 'An error occurred while loading the archive.' Its command output said 'Can not open the file as [zip] archive' and 'Is not archive'; it did not identify disk-full. The saved ZIP was 151 bytes, occupied zero blocks, and failed unzip integrity. Control: A GUI-created ZIP on the roomy root filesystem contained new.txt and passed unzip -t, demonstrating the New/Add path works with capacity.

**Affected Workflow and User Impact:**

The user sees an invalid-archive explanation instead of the full-destination cause and is left with an unusable ZIP path.

**Reproducibility:**
  Consistently reproducible

### BUG-008: Newline-bearing filename sets fail to produce TAR and 7z archives

**Environment and Preconditions:**

TAR variant: The issue #497 case-1 directory contained a, b, b~, c through f, a newline-bearing g\n.txt, and h through j, exactly as the source recipe. The pinned Engrampa 1.28.2 launcher environment was set.

7z variant: The exact issue #497 case-2 source tree contained a newline-bearing root file and a folder with nine named files including b~ and ~. The pinned Engrampa GUI and p7zip-full 16.02 were available.

**Steps to Reproduce:**

1. TAR variant: From that directory, ran ordinary tar -cf with the shell-expanded file set as control, then invoked the pinned Engrampa --add-to=/home/qa/output/issue497-case1-target.tar -- * route and inspected its GUI result and saved target path.
2. 7z variant: Used Engrampa New to create issue497-case2-gui.7z, added the newline-bearing root file, added folder a, then enabled backup-name visibility and added b~ and ~ inside the archive's a folder. Inspected the full virtual GUI listing and the output path after the completed action.

**Expected Behavior:**

TAR variant: Engrampa should create a TAR containing the named input set without an adding-files error, as ordinary tar does.

7z variant: A 7z archive containing the complete named set should be saved, or a visible error should explain a failed operation.

**Basis for Expected Behavior:**

TAR variant: The same shell-expanded filenames create a readable TAR with GNU tar; Engrampa's add-to action should either create that archive or report a specific input problem.

7z variant: The installed 7z backend saves and verifies the same source tree through its command-line control; a completed GUI add action should save an archive or expose a failure.

**Actual Behavior:**

TAR variant: Engrampa displayed 'An error occurred while adding files to the archive.' The target TAR path was absent after the action, while the ordinary tar control archive existed and listed the members. Control: tar -cf created issue497-case1-control.tar from the same shell-expanded set; tar -tvf listed its contents, including the newline-bearing member.

7z variant: The GUI's virtual archive listing displayed all nine folder members and the root newline file. The saved-path check found no issue497-case2-gui.7z on disk after the Add action; the screenshot alone does not establish a saved archive. No failure message was visible. Control: The same source tree was compressed with the installed 7z command into issue497-case2-control.7z; 7z t passed and reported one folder and ten files.

**Affected Workflow and User Impact:**

The tested filename sets do not produce the intended saved archive. The TAR route reports an adding-files error; the 7z route shows a populated virtual listing without a saved archive or visible failure message.

**Reproducibility:**
  Consistently reproducible

### BUG-009: Dragging one DEB member also extracts unselected metadata

**Environment and Preconditions:**

The actual .deb displayed DEBIAN/control and payload.txt in pinned Engrampa. A separate Caja destination was empty.

**Steps to Reproduce:**

1. Selected only payload.txt in Engrampa and dragged it to the Caja destination.

**Expected Behavior:**

Only the selected payload.txt should appear at the destination.

**Basis for Expected Behavior:**

A drag of one selected archive member should extract that member alone; the ZIP GUI drag control follows this selection behavior.

**Actual Behavior:**

The destination contained payload.txt (16 bytes) and an unselected DEBIAN directory with control (124 bytes). Control: Dragging the selected C from a ZIP into Caja created only C (17 bytes) in a separate destination, establishing the same desktop drag route.

**Affected Workflow and User Impact:**

A user dragging one payload file from a .deb also receives package metadata files not selected for extraction.

**Reproducibility:**
  Consistently reproducible

### BUG-010: Selecting the first same-name ZIP member extracts the second member instead

**Environment and Preconditions:**

Pinned Engrampa 1.28.2 on the Ubuntu 22.04 Xorg guest. The issue #494 ZIP attachment has two file.txt entries: first 7 bytes (content), then 12 bytes (more content). The destination directory is empty.

**Steps to Reproduce:**

1. Open duplicate_file_inside.zip in Engrampa.
2. Select only the first file.txt row, whose Size column reads 7 bytes.
3. Choose Archive > Extract, keep Selected files selected, choose the empty dup-selected destination, and click Extract.
4. Inspect the extracted file.txt bytes.

**Expected Behavior:**

The selected first row should extract its 7-byte content; the unselected 12-byte member should not replace it.

**Basis for Expected Behavior:**

The GUI identifies the selected row as 7 bytes. A byte-level ZIP inspection confirms its content is content; selecting the first 7-byte member of a matched ZIP with distinct names extracts those 7 bytes through the same GUI route.

**Actual Behavior:**

Engrampa reported “Extraction completed successfully,” but dup-selected/file.txt was 12 bytes with SHA256 2c2316737c9313956dfc0083da3a2a62ce259f66484f3e26440f0d1b02dd4128, matching the unselected second member. Control: selecting first.txt (7 bytes) from the matched unique-name ZIP extracted first.txt as 7 bytes with SHA256 ed7002b439e9ac845f22357d822bac1444730fbdb6016d3ec9432297b9ec9f73.

**Affected Workflow and User Impact:**

A user selecting a specific same-name archive entry can silently receive the other entry’s content while Engrampa reports success.

**Reproducibility:**
  Consistently reproducible
