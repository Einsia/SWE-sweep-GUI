# Bug QA Report

## Basic Information

- Software Under Test: QDirStat
- Software Version: V1.9+, pinned commit 15ddc7c8aab1dd25a1db377fac50f84b7dbaf7fc (installed build)
- Shared Test Environment: Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic x86_64, GNOME 42.9/Xorg at 1920x1080, en_US.UTF-8, Qt 5.15.3. Guest system timezone Asia/Hong_Kong (+08:00 sampled); desktop session timezone unknown, desktop clock observed at +08:00; VM command/application TZ=UTC.

## Bug List

### BUG-001: Clicking an ignored root closes the Unpackaged Files session

- Environment and Preconditions:
  Open QDirStat's Unpackaged Files dialog with /mnt as Starting Directory and /mnt listed under Exclude Directories.

- Steps to Reproduce:
  1. Run the query and wait for the <Ignored> root with /mnt beneath it.
  2. Click the <Ignored> root row.

- Expected Behavior:
  The ignored-root result remains open

- Basis for Expected Behavior:
  Selecting a result row should leave the completed query available for inspection, as clicking the root of a nonempty control query did.

- Actual Behavior:
  The /mnt query with /mnt excluded completed with an <Ignored> root; clicking that row closed QDirStat while gedit remained open. Control: A query containing the unowned.txt file under a separate control directory under /mnt stayed open when its root was clicked.

- Affected Workflow and User Impact:
  The user loses the inspection session

- Reproducibility:
  Consistently reproducible

- Additional Observation:
  The fixed Unpackaged Files view displayed an ignored root and two empty child directories. Clicking the child row terminated the foreground process with Segmentation fault and exit 139; an ordinary-directory control stayed alive after the corresponding child click. This supplements current BUG-001 as another ignored-tree selection termination. No distinct root cause is established.

### BUG-002: Opening a directory with a malformed cache crashes QDirStat

- Environment and Preconditions:
  Use the pinned GUI build. Create two directories, cache-bad and cache-good, each containing the same one-byte file.txt. Add a 23-byte plain-text .qdirstat.cache.gz to cache-bad only (SHA256 75b5c0e90a4e7dc189588e19b372e21c1988bd126a5dbba43371e3365e7f04e2).

- Steps to Reproduce:
  1. Create `cache-bad` and `cache-good`; run `printf x > cache-bad/file.txt` and `printf x > cache-good/file.txt`; run `printf 'this is not gzip cache\n' > cache-bad/.qdirstat.cache.gz` to create the recorded 23-byte malformed cache. Run `timeout 6s /opt/swe-gui/bin/qdirstat cache-bad` and record its exit status.
  2. Run `timeout 6s /opt/swe-gui/bin/qdirstat cache-good` and inspect the application log for `readingFinished`.

- Expected Behavior:
  A malformed optional cache should be ignored or reported while the directory remains open for inspection.

- Basis for Expected Behavior:
  The cache is optional derived input; the same ordinary file is scanned successfully without it. The pinned source's cache initialization attempts to reject invalid headers, so malformed cache bytes must not terminate the GUI.

- Actual Behavior:
  The malformed-cache launch exited with status 139. The cache-free control completed its directory scan in 0.006 seconds and remained open until the six-second timeout returned 124. The only fixture difference was the malformed cache file.

- Affected Workflow and User Impact:
  Opening a directory containing a corrupt cache terminates the filesystem inspection session.

- Reproducibility:
  Consistently reproducible

- Additional Observation:
  Both disposable files were deleted. The target QDirStat process exited immediately after confirmation, while the control process remained alive with its window visible. The target confirmation named only delete-me.txt. This confirms one concrete malformed-default-cache payload and one GUI Delete route.

### BUG-003: The last line of bookmarks.txt is omitted from the Go menu

- Environment and Preconditions:
  Use the pinned GUI build with an isolated HOME. Create existing bookmark-target/alpha and bookmark-target/beta directories. Put their absolute paths on separate lines in ~/.config/QDirStat/bookmarks.txt, ending with a newline.

- Steps to Reproduce:
  1. Start QDirStat on bookmark-target and open Go > To Bookmark.
  2. As a control, start another instance with a separate HOME whose bookmarks.txt has alpha, beta, alpha on three lines, and open the same menu.

- Expected Behavior:
  Both existing paths from the two-line bookmark file should appear in the Go menu.

- Basis for Expected Behavior:
  The pinned user documentation describes bookmarks.txt as an editable text file for adding bookmarks in bulk; each listed path is a separate bookmark.

- Actual Behavior:
  The two-line file produced only alpha in Go > To Bookmark. With a third duplicate line added, both alpha and beta appeared; beta was valid and available once it was no longer the final line.

- Affected Workflow and User Impact:
  In the observed two-line file, the final saved bookmark is unavailable for navigation.

- Reproducibility:
  Consistently reproducible

### BUG-004: A cache-writer scan marks an ordinary child directory as a mount point

- Environment and Preconditions:
  Use the pinned QDirStat V1.9+ GUI on Ubuntu 22.04. Create target/a/b/b.txt (one byte), target/a/a.txt (one byte), and target/root.txt (four bytes). Copy the tree to control before generating target/.qdirstat.cache.gz with the pinned cache writer (SHA256 3347c0907cc09d263ceb24b96a2448aa935b405e950cc46e981c1eed823806a9). The generated cache in the recorded target was 277 bytes with SHA256 afa21cddb4f21823228ae520ee97bc09984ddf7415d6163d515f57e06b4f0aac. Both a/b directories are ordinary ext4 directories on /dev/nvme0n1p3, not mount points.

- Steps to Reproduce:
  1. From the directory containing target and control, run `/opt/swe-gui/bin/qdirstat-cache-writer "$(realpath target)"` and preserve target/.qdirstat.cache.gz.
  2. Open target in the pinned GUI, select a, press F6, and then select b to inspect its Type and item count.
  3. Open the control tree without a cache in the same build, expand a, and select b. Compare the Type and item count.

- Expected Behavior:
  The cached a/b remains an ordinary directory containing b.txt, as in the cache-free scan.

- Basis for Expected Behavior:
  The pinned cache-file-format.txt defines `D` as a directory, and the generated cache contains a `D` entry for a/b plus an `F` entry for b.txt. Filesystem inspection also confirms a/b is not a mount point.

- Actual Behavior:
  After selecting a and pressing F6, cached a/b displayed Type: Mount Point, Total Size: [Not Read], and 0 items. The byte-matched cache-free control displayed Type: Directory and one file in a/b. The target GUI remained open.

- Affected Workflow and User Impact:
  The cached scan hides a real file and misstates the directory type during disk inspection.

- Reproducibility:
  Consistently reproducible

### BUG-005: Cleanup Output Zoom In does not reverse one Zoom Out step

- Environment and Preconditions:
  Use the pinned GUI build with a disposable one-file directory and an isolated HOME. Configure one non-destructive cleanup action, Command=printf SYS019_ZOOM_OUTPUT, OutputWindowPolicy=ShowAlways and OutputWindowAutoClose=false.

- Steps to Reproduce:
  1. Open the disposable directory, select sample.txt, and invoke the configured Print Sample cleanup action to open Cleanup Output.
  2. Click the output window's Zoom Out button once; observe the smaller text.
  3. Click Zoom In once at the same window; compare the text with the prior state. Then click Reset Zoom as a control.

- Expected Behavior:
  Zoom In restores the larger readable font after one Zoom Out step.

- Basis for Expected Behavior:
  The pinned output-window UI labels Zoom In as making the output font larger and Zoom Out as making it smaller. Reset Zoom is a separate standard-size control.

- Actual Behavior:
  The text became smaller after Zoom Out. After one Zoom In click, the text glyphs and layout remained at the smaller size; Reset Zoom visibly restored the larger default. The harmless command completed and its output remained readable throughout.

- Affected Workflow and User Impact:
  A user who shrinks cleanup diagnostics cannot restore the prior readable size with the paired Zoom In action.

- Reproducibility:
  Consistently reproducible

### BUG-006: A file named U+FEFF is shown as an unreadable directory

- Environment and Preconditions:
  Use the pinned QDirStat GUI on Ubuntu/ext4. In a disposable target directory create a one-byte regular file named with the single Unicode U+FEFF codepoint (UTF-8 basename EF BB BF); in a separate control directory create an otherwise identical one-byte file named normal.

- Steps to Reproduce:
  1. Run `mkdir -p bom-target bom-control; printf x > bom-target/$'\uFEFF'; printf x > bom-control/normal`; confirm `stat` reports both paths as one-byte regular files and the target basename bytes are EF BB BF.
  2. Open bom-target in the pinned QDirStat GUI, wait for the small scan to finish, and select its only child entry.
  3. Open bom-control in the same pinned GUI build and select normal; compare the child Type, Size and root Files count.

- Expected Behavior:
  The readable U+FEFF entry remains a one-byte regular file in the tree and contributes one file to the root count.

- Basis for Expected Behavior:
  The operating system's `stat` identifies the entry as a readable regular file with size 1, and the identical-content ordinary-name control is reported as a File of 1 Byte. A filesystem scanner's type and file count should reflect those properties.

- Actual Behavior:
  The target scan completed, but its child appeared without a visible filename as a locked Directory. File Details showed Type: Directory and Total Size: [Read Error]; the root reported Files: 0. The normal-name control showed Type: File, Size: 1 Bytes and root Files: 1.

- Affected Workflow and User Impact:
  The user cannot inspect the file's type or size correctly, and directory file totals omit it.

- Reproducibility:
  Consistently reproducible

### BUG-007: Open File Manager Here passes the selected directory twice to xdg-open in KDE mode

- Environment and Preconditions:
  Pinned QDirStat V1.9+ binary on Ubuntu 22.04.3/Xorg. Launch it with XDG_CURRENT_DESKTOP=KDE, an isolated HOME, and the disposable scan/child directory containing sample.txt. The actual desktop session is GNOME; this check exercises QDirStat's KDE environment-variable branch, not a full KDE session. The installed /usr/bin/xdg-open is used in the decisive GUI run.

- Steps to Reproduce:
  1. Launch the pinned GUI with `XDG_CURRENT_DESKTOP=KDE /opt/swe-gui/bin/qdirstat scan`; select the child directory and press Ctrl+G (Open File Manager Here).
  2. Inspect QDirStat's timestamped start-command log and the status bar after the action. In an otherwise identical probe run, put a passive shell wrapper named xdg-open first on PATH that logs its argument count and each argument without launching a file manager; repeat Ctrl+G to record exact argv.
  3. Run the installed `/usr/bin/xdg-open scan/child scan/child` and `/usr/bin/xdg-open scan/child` as argument-acceptance controls.

- Expected Behavior:
  Open File Manager Here sends the selected directory once to xdg-open and opens that location. A failed launcher command should not be reported as successful.

- Basis for Expected Behavior:
  The command is named Open File Manager Here and the pinned UI advertises Ctrl+G for it. The installed xdg-open accepts one URL or path argument; the one-path control returned 0 while the two-path invocation rejected its extra argument.

- Actual Behavior:
  At 06:04:31 UTC the real pinned GUI logged `Starting: xdg-open '.../scan/child' '.../scan/child' &`; its status bar said `Cleanup action finished successfully.` The passive probe recorded argc=2 and two identical child paths. The installed xdg-open rejected that exact two-argument shape with `unexpected argument` and exit 1; its one-path control exited 0. No new file-manager window was observed from the two-path GUI action.

- Affected Workflow and User Impact:
  On the KDE-identified launch route, navigation from a scanned folder fails and QDirStat misleadingly says the cleanup action succeeded.

- Reproducibility:
  Consistently reproducible

- Additional Observation:
  The fixed program detected KDE and mapped %filemanager to xdg-open %d, not konqueror --profile filemanagement. It executed xdg-open with the fixture path twice and received an unexpected-argument error. The failure is caused by the duplicated path argument, not a missing Konqueror command. A full KDE/Dolphin desktop was not installed, so the result is confined to QDirStat's own command selection.

- Additional Observation:
  Use the fixed-pin Ubuntu environment with real Dolphin 21.12.3 as the directory handler and an executable ffmpeg file selection. A direct single-directory xdg-open control opened Dolphin at the parent with ffmpeg visible. Ctrl+G in QDirStat with QDIRSTAT_DESKTOP=KDE emitted the parent directory twice, did not open Dolphin and reported cleanup success / Error count 0; direct xdg-open with the same two arguments returned exit 1 and unexpected argument.

### BUG-008: Refreshing a restored child leaves its parent marked as unreadable

- Environment and Preconditions:
  Pinned QDirStat V1.9+ on Ubuntu 22.04.3/Xorg as user qa. The disposable perm-refresh tree has blocked/inside.txt and an accessible control/inside.txt. The blocked directory starts with mode 000 and is then restored to mode 0700, owned by qa. Use the same open QDirStat window for both refreshes.

- Steps to Reproduce:
  1. Set blocked to mode 000, select the perm-refresh root and press F6. Observe the red, locked blocked row and the parent's red, greater-than-prefixed aggregate counts.
  2. Restore blocked to mode 0700. Select blocked and press F6. Observe that inside.txt becomes visible and blocked has normal counts, while the parent remains red with greater-than-prefixed counts.
  3. Wait 10 seconds without changing the tree, then select the parent and press F6. Compare the parent color and aggregate counts.

- Expected Behavior:
  After blocked is readable and its refresh succeeds, the parent should no longer signal an unreadable descendant or mark its aggregate counts as incomplete.

- Basis for Expected Behavior:
  QDirStat uses a red locked row and greater-than-prefixed aggregate counts while blocked is actually inaccessible. After the same child is readable and listed, that warning no longer describes the tree. A full parent refresh on the same fixture removes the red and greater-than indicators.

- Actual Behavior:
  The child refresh displayed blocked/inside.txt and normal 8.0 kB and 1-file values, yet perm-refresh stayed red and displayed >20.0 kB and >5 items. The screen was unchanged after 10 seconds. F6 on the parent changed it to normal text, 20.0 kB and 5 items without any fixture change.

- Affected Workflow and User Impact:
  Users checking whether permissions have been restored still see a false parent warning and incomplete-looking totals until they manually refresh the parent.

- Reproducibility:
  Consistently reproducible

- Additional Observation:
  The formerly denied child and inside.txt appeared after F6, and the Insufficient permissions banner disappeared. A fresh scan also had no banner. The original window retained a red greater-than-prefixed parent aggregate; that parent state is not a persistent permission banner. The saved issue describes a home scan and an empty Details view without exact fixture or screenshot. This result settles the permission-banner assertion for a controlled owner-restoration route, not the full home-scan or empty-Details variant.

### BUG-009: Treemap zoom leaves the hover status on the previous tile

- Environment and Preconditions:
  Pinned QDirStat V1.9+ on Ubuntu 22.04.3/Xorg as qa, with MainWindow/UseTreemapHover=true in an isolated HOME. Scan /home/qa/work/sys019/hover83, containing left/a.bin (7 MiB) and right/b.bin (3 MiB), both filled files. Use a 1920x1080 maximized GUI and keep the pointer at (1500,850) for the wheel step.

- Steps to Reproduce:
  1. Select left in the directory tree, move the pointer to (1500,850) over the right treemap tile, and observe the status naming hover83/right (3.0 MB).
  2. Without moving the pointer, send one wheel-up event over the treemap. Observe the status text and the tile at that position.
  3. Move the pointer one pixel to (1501,850), then click at (1500,850) to identify the tile after zoom.

- Expected Behavior:
  After zoom changes the tile under a stationary pointer, hover status identifies that tile without requiring another mouse movement.

- Basis for Expected Behavior:
  With hover enabled, the same pointer position identifies hover83/left after a one-pixel motion and clicking it selects left/a.bin. The status bar should describe the tile currently under the pointer, as it does after motion.

- Actual Behavior:
  Before wheel zoom the status named hover83/right (3.0 MB). Immediately after wheel zoom, while the pointer remained at (1500,850), it still named hover83/right. Moving one pixel changed status to hover83/left (7.0 MB); clicking at the original point selected left/a.bin (7.0 MB), confirming the tile beneath the pointer had changed.

- Affected Workflow and User Impact:
  During treemap navigation, the status bar can identify the previous directory instead of the item now under the pointer, misleading users until they move the mouse.

- Reproducibility:
  Consistently reproducible

- Additional Observation:
  At the fixed pointer, the initial status bar names large/<Files>/two.bin. One wheel zoom changes the treemap boundary so the same coordinate lies in large/deep, but the status bar still names two.bin. Moving the pointer to (952,551) updates the status bar to large/deep. The stale label is a GUI hover-refresh defect; no destructive action was taken.

### BUG-010: Switching from an ordinary file to Package View hides the member's package name

- Environment and Preconditions:
  Pinned QDirStat V1.9+ on Ubuntu 22.04.3/Xorg as qa. In an isolated HOME, scan /home/qa/work/sys019/pkg258 with a one-byte outside.txt. The guest's dpkg database identifies /usr/bin/clear_console as belonging to bash. Keep File Details visible and use the same QDirStat process for the target transition.

- Steps to Reproduce:
  1. Select outside.txt in the ordinary directory scan and confirm File Details shows the file without a Package field.
  2. In the same window choose File > Show Installed Packages, enter =bash, and accept the package query.
  3. Expand bash > usr > bin and select clear_console. Compare File Details with a fresh control window opened directly on the same =bash package view and the same member.

- Expected Behavior:
  File Details for clear_console in Package View displays Package: bash after the ordinary-file transition, as it does on a direct package view.

- Basis for Expected Behavior:
  The selected member is under the bash package node, dpkg identifies /usr/bin/clear_console as bash-owned, and a fresh direct package-view control displays Package: bash for that same member. The later upstream fix 427fdb4 specifically changes the package branch to make this block visible.

- Actual Behavior:
  In the target window, File Details for clear_console displayed System File but no Package caption or bash label. The direct package-view control for the same clear_console displayed System File and Package: bash. The selected file and package tree were otherwise the same.

- Affected Workflow and User Impact:
  After switching from a non-system file to Package View, users cannot see the owning package in File Details even though the package query found it.

- Reproducibility:
  Consistently reproducible

### BUG-011: A relative cache-writer directory produces a cache for its parent

- Environment and Preconditions:
  Use the pinned QDirStat V1.9+ build and its installed qdirstat-cache-writer (SHA256 3347c0907cc09d263ceb24b96a2448aa935b405e950cc46e981c1eed823806a9). Under relative-cache/, create target/only-in-target.txt and sibling/only-in-sibling.txt.

- Steps to Reproduce:
  1. From the relative-cache directory run `/opt/swe-gui/bin/qdirstat-cache-writer target` with no output filename.
  2. Inspect the generated `.qdirstat.cache.gz` location and decompressed root and entries; open it with `/opt/swe-gui/bin/qdirstat -c .qdirstat.cache.gz` from the same relative-cache directory.
  3. As a control, run `/opt/swe-gui/bin/qdirstat-cache-writer "$(pwd)/target" "$(pwd)/target/absolute-control.cache.gz"`; inspect that cache and open it with `/opt/swe-gui/bin/qdirstat -c target/absolute-control.cache.gz`.

- Expected Behavior:
  The relative `target` argument resolves to target, so the generated cache describes target and excludes sibling.

- Basis for Expected Behavior:
  The installed writer's usage defines the directory argument as the directory to cache and defaults the output file inside that directory. The later fix 3d40d3937a7b66b0717ea0f5fc2bb246c9c2fc3a replaces its custom absolute_path() with Cwd::abs_path().

- Actual Behavior:
  The relative invocation wrote the cache in relative-cache/ rather than target/; its root record was relative-cache and included sibling/only-in-sibling.txt. The pinned GUI showed relative-cache and sibling. The absolute-path control encoded and displayed only target with only-in-target.txt.

- Affected Workflow and User Impact:
  Scheduled or interactive cache generation with a relative directory silently describes the wrong tree; subsequent GUI inspection includes unrelated folders and wrong totals.

- Reproducibility:
  Consistently reproducible

### BUG-012: A treemap click leaves Shift-selection anchored to an earlier tree row

- Environment and Preconditions:
  Use the pinned QDirStat GUI with twenty distinct 1 MiB files in one directory and a visible treemap. Keep the file tree sorted so file01, file10 and file20 can be identified.

- Steps to Reproduce:
  1. Click file01 and then file10 in the directory tree.
  2. Click file20's treemap tile, scroll the tree if needed, and Shift-click file01 in the tree.
  3. Compare the selected file count with a fresh tree-only control that clicks file20 and Shift-clicks file01.

- Expected Behavior:
  After file20 becomes the current selection, Shift-clicking file01 selects files 01 through 20.

- Basis for Expected Behavior:
  The treemap click visibly selects file20, and the tree-only control produces the expected twenty-file range from that same current item.

- Actual Behavior:
  The cross-view sequence selected only file01 through file10 (ten files, 10.0 MiB); the tree-only control selected file01 through file20 (twenty files, 20.0 MiB).

- Affected Workflow and User Impact:
  Bulk selection after switching from treemap to tree can omit intended files and affect subsequent cleanup actions.

- Reproducibility:
  Consistently reproducible

### BUG-013: Zoom In stops when the selected treemap tile disappears at the parent level

- Environment and Preconditions:
  Use the pinned GUI on a directory with A containing a 1 MiB file and a 4 KiB file, beside B containing a 100 MiB file. The small file must have a visible tile while zoomed into A.

- Steps to Reproduce:
  1. Select A and zoom into it, then select the 4 KiB file tile.
  2. Zoom out to the parent; verify the file remains selected in the tree while its tile is no longer drawn.
  3. Invoke Zoom In without changing selection; then select the still-visible A tile and invoke Zoom In as control.

- Expected Behavior:
  Zoom In remains usable to return to the selected item's directory, or the UI provides an equivalent route without requiring a new selection.

- Basis for Expected Behavior:
  The selected item remains selected in the tree, and the same parent view allows Zoom In after selecting its visible parent tile.

- Actual Behavior:
  After zooming out, the selected small file had no tile in the parent treemap, Zoom In was disabled and Ctrl++ did nothing. Selecting the visible A tile re-enabled Zoom In and entered A.

- Affected Workflow and User Impact:
  A user loses direct treemap zoom navigation after a small selected item falls below the display threshold.

- Reproducibility:
  Consistently reproducible

### BUG-014: An empty Unpackaged Files root is moved under a synthetic ignored root

- Environment and Preconditions:
  Use the pinned GUI's Unpackaged Files mode on a test empty directory. Keep a sibling directory containing one ordinary visible file as control.

- Steps to Reproduce:
  1. Open the empty directory in Unpackaged Files mode and inspect the completed tree root.
  2. Open the sibling nonempty directory in the same mode and compare its completed root.
  3. Optionally open a directory with one empty child and one visible file to check the empty-child placement.

- Expected Behavior:
  The selected scan directory remains the visible top-level path, with any ignored content represented beneath it.

- Basis for Expected Behavior:
  The nonempty and mixed controls retain their selected path as the root; only the all-empty target changes the hierarchy.

- Actual Behavior:
  The empty target appeared beneath a new top-level <Ignored> node and its selected path was no longer the visible root. The nonempty and mixed controls kept their path root.

- Affected Workflow and User Impact:
  The Unpackaged Files tree loses the selected path as its navigable root when the query contains only ignored content.

- Reproducibility:
  Consistently reproducible

### BUG-015: A Btrfs child subvolume is skipped as an unread mount point

- Environment and Preconditions:
  Use a test Btrfs filesystem containing an ordinary child directory and a child subvolume, each with an 8-byte test file. The subvolume is not separately mounted.

- Steps to Reproduce:
  1. Scan their common parent in the pinned QDirStat GUI and compare the ordinary child with the subvolume row.
  2. Check that mountpoint/findmnt do not identify the child subvolume as a separate mount, then scan that child directly.
  3. Use Continue Reading at Mount Point in the parent view, and repeat the parent scan with CrossFilesystems enabled as a scope control.

- Expected Behavior:
  A directly accessible child subvolume with no separate mount is traversed in the parent scan, like its ordinary sibling.

- Basis for Expected Behavior:
  The same 8-byte file is visible on a direct scan and after Continue Reading, while an equal ordinary sibling is traversed in the parent scan.

- Actual Behavior:
  The parent scan showed the ordinary sibling at 4.0 KiB but classified the child subvolume as Mount Point / [Not Read] at 0 Bytes. Direct scan and Continue Reading showed its test file; CrossFilesystems=true still left it unread in the parent scan.

- Affected Workflow and User Impact:
  The parent scan omits data inside an accessible Btrfs child subvolume and understates where disk space is used.

- Reproducibility:
  Consistently reproducible

### BUG-016: Continuing a mount scan collapses an unrelated expanded branch

- Environment and Preconditions:
  In the pinned GUI, scan a test parent with local/a/b and a separate tmpfs mount. Keep local/a expanded and local/a/b visible while the mount is [Not Read].

- Steps to Reproduce:
  1. Select the unread tmpfs mount and choose File > Continue Reading at Mount Point.
  2. After the mounted file appears, inspect whether the unrelated local/a branch remains expanded.
  3. For scope comparison, refresh local with F6 in a separate same-tree process.

- Expected Behavior:
  Reading the selected mount leaves the unrelated local/a expansion state intact.

- Basis for Expected Behavior:
  The expanded local/a branch is outside the selected mount; a refresh of local itself may rebuild that branch, but continuing a different mount should not collapse it.

- Actual Behavior:
  Continue Reading displayed mounted.bin, but local/a folded and local/a/b disappeared from the visible tree. The separate F6 control also folded the branch that was itself refreshed, which does not account for the unrelated-branch collapse.

- Affected Workflow and User Impact:
  Users lose their place in an expanded scan tree and must navigate back after reading a mount point.

- Reproducibility:
  Consistently reproducible

### BUG-017: A package-owned usr-merged library appears in Unpackaged Files

- Environment and Preconditions:
  Use the pinned QDirStat GUI on Ubuntu 22.04 with /lib symlinked to usr/lib. The installed libc6:amd64 package owns /lib/x86_64-linux-gnu/libc.so.6, which resolves to /usr/lib/x86_64-linux-gnu/libc.so.6.

- Steps to Reproduce:
  1. Confirm the /lib symlink, the resolved libc.so.6 path and package ownership with readlink and dpkg-query -S.
  2. Open QDirStat's Unpackaged Files view at /usr/lib/x86_64-linux-gnu and expand <Files>; locate libc.so.6.
  3. Compare with libacl.so.1, which dpkg-query -S records directly under /usr/lib/x86_64-linux-gnu, using the same Unpackaged Files view.

- Expected Behavior:
  A file owned by an installed package is absent from the Unpackaged Files result regardless of its /lib or /usr/lib spelling.

- Basis for Expected Behavior:
  Both spellings resolve to the same installed file; the direct-/usr/lib owned control is correctly excluded from the Unpackaged Files result.

- Actual Behavior:
  The fixed GUI listed libc.so.6 in <Files> as unpackaged even though dpkg owns it through /lib. The direct-/usr/lib owned libacl.so.1 control was absent from the result.

- Affected Workflow and User Impact:
  A cleanup view can misidentify an installed system library as unowned, creating a risk of deleting a package-managed file.

- Reproducibility:
  Consistently reproducible

### BUG-018: Size descending sorts larger hardlinks below smaller ordinary files

- Environment and Preconditions:
  Use the pinned GUI on a directory with two hardlink names for one 2,346-byte inode plus independent 1,200-byte and 1,500-byte files. Compare with ordinary independent 2,346-byte copies under the same scan conditions.

- Steps to Reproduce:
  1. Scan the hardlink target and click the Size column until its descending arrow is shown.
  2. Record the visible Size values and order of the 2.3 KiB / 2 Links rows versus the 1.5 KiB and 1.2 KiB ordinary rows.
  3. Repeat the descending Size sort with independent 2,346-byte copies as control.

- Expected Behavior:
  Size descending orders entries by the displayed byte size, so 2.3 KiB rows precede 1.5 KiB and 1.2 KiB rows.

- Basis for Expected Behavior:
  The column is labeled Size and displays 2.3 KiB for the hardlinks; the ordinary-copy control sorts by those displayed sizes. The source issue notes that the earlier release sorted by total size and the changed allocated-size precedence was likely unintended for files.

- Actual Behavior:
  The 1.5 KiB and 1.2 KiB ordinary rows appeared above both displayed 2.3 KiB / 2 Links rows. Independent 2.3 KiB copies sorted above the smaller files in the control.

- Affected Workflow and User Impact:
  Users sorting by Size cannot reliably find the largest displayed files when some entries have multiple hardlinks.

- Reproducibility:
  Consistently reproducible

### BUG-019: Selecting a package Files child ends the QDirStat session

- Environment and Preconditions:
  QDirStat fixed pin 15ddc7c8aab1dd25a1db377fac50f84b7dbaf7fc on the Ubuntu/Xorg runtime. On fixed-pin QDirStat, run all-installed-packages, stop reading after acl appears incomplete, expand acl and click its visible 0-byte <Files> child; then in a fresh process complete a matching acl-only package query, expand acl and click its populated <Files> child.

- Steps to Reproduce:

  1. On disposable Ubuntu 22.04, prepare the ordinary repository acl package using the package-provided apt wrapper as administrator: /opt/swe-gui/bin/apt-build update, then /opt/swe-gui/bin/apt-build install -y --no-install-recommends acl. This is input preparation, not a modification to QDirStat. Verify dpkg-query -W -f="${Status} ${Version}\n" acl reports install ok installed; record its package version.
  2. Open the fixed QDirStat GUI and use Ctrl+P (Select Packages). For the target choose the all-installed-packages query, start reading and use Ctrl+S (Stop Reading) while acl is still incomplete. Expand acl and click its visible 0-byte <Files> child. Record the window/process state. If reading has already completed, that attempt is not the observed aborted-query condition.
  3. In a fresh fixed-build process, use Ctrl+P to query only package acl and wait for Finished. Expand acl. The recorded tree showed acl with 17 items, 5 files and 7 subdirectories and a direct <Files> pseudochild with 28 Bytes, 4 items, 0 files and 0 subdirectories; the 28 Bytes is the displayed pseudochild size, not a supplied data-file length. Click that populated <Files> row and record the process state. This completed-query variant also exited, so the report does not attribute the failure specifically to aborting the query.
  4. Compare the target and completed-query outcome. The recorded initial package root occupied 24.1 kB allocated; use the attached screenshot to distinguish the acl package and direct <Files> pseudochild from a normal directory row.

- Expected Behavior:
  Clicking a displayed package Files child should leave the inspection application running.

- Basis for Expected Behavior:
  Both incomplete and ordinary completed package results expose selectable children; normal selection should not terminate the application.

- Actual Behavior:
  The aborted query showed Reading aborted and acl/<Files> with question-mark metadata; clicking the child ended the QDirStat process. The completed acl-only query showed Finished and a 28-byte acl/<Files> child; clicking that child also ended QDirStat. The control rules out attributing the exit specifically to aborting the query.

- Affected Workflow and User Impact:
  The package inspection session disappears on the child selection.

- Reproducibility:
  Consistently reproducible

### BUG-020: Disabling cushion shading leaves treemap tile interiors unpainted

- Environment and Preconditions:
  QDirStat fixed pin 15ddc7c8aab1dd25a1db377fac50f84b7dbaf7fc on the Ubuntu/Xorg runtime. Run two fresh fixed-pin QDirStat processes sequentially on the same test directory containing two 1 MiB files, using saved configs with Treemaps/CushionShading=true and false. In each, toggle F9 off and on to force the initially blank treemap to paint; in the false case select a.bin and toggle F9 again. Compare visible filled tiles against the tree and saved config values.

- Steps to Reproduce:

  1. Create a disposable directory with a.bin and b.bin each containing exactly 1,048,576 zero bytes. Use separate temporary XDG_CONFIG_HOME directories for the two process runs. In each create QDirStat/QDirStat.conf with the corresponding exact saved config below.
  2. ```text
     Control configuration:
     [DetailsPanel]
     DirReadErrColor=#ff0000

     [DirectoryTree]
     CrossFilesystems=false
     IgnoreHardLinks=false
     SlowUpdateMillisec=3000
     TreeIconDir=:/icons/tree-medium/
     UpdateTimerMillisec=333
     UseBoldForDominant=true

     [MainWindow]
     Layout=L2
     ShowTreemap=true
     StatusBarTimeoutMillisec=3000
     TreemapOnSide=false
     UrlInWindowTitle=false
     UseTreemapHover=false
     VerboseSelection=false
     WindowPos=@Point(315 272)
     WindowSize=@Size(1157 650)

     [MainWindow-Subwindows]
     MainSplitter=@ByteArray(\0\0\0\xff\0\0\0\x1\0\0\0\x2\0\0\x1h\0\0\0\xc0\x1\0\0\0\b\x1\0\0\0\x2\0)
     TopSplitter="@ByteArray(\0\0\0\xff\0\0\0\x1\0\0\0\x2\0\0\x1\0\0\0\x1,\x1\0\0\0\b\x1\0\0\0\x1\0)"

     [PercentBar]
     Background=#a0a0a0
     Colors=#0000ff, #800080, #e7932b, #047100, #b00000, #ccbb00, #a2621e, #009492, #d95e00, #00c241, #c26cbb, #00b3ff
     PercentBarColumnWidth=180

     [Pkg]
     GetRpmPkgListWarningSec=7

     [TreeTheme-light]
     DirReadErrColor=#ff0000
     SubtreeReadErrColor=#a00000

     [TreeViewColumns]
     Width_GroupCol=auto
     Width_LatestMTimeCol=auto
     Width_NameCol=auto
     Width_OctalPermissionsCol=auto
     Width_OldestFileMTimeCol=auto
     Width_PercentBarCol=auto
     Width_PercentNumCol=auto
     Width_PermissionsCol=auto
     Width_SizeCol=auto
     Width_TotalFilesCol=auto
     Width_TotalItemsCol=auto
     Width_TotalSubDirsCol=auto
     Width_UserCol=auto

     [TreeViewLayout_L1]
     Columns=NameCol, PercentBarCol, PercentNumCol, SizeCol, LatestMTimeCol
     ShowDetailsPanel=true

     [TreeViewLayout_L2]
     Columns=NameCol, PercentBarCol, PercentNumCol, SizeCol, TotalItemsCol, TotalFilesCol, TotalSubDirsCol, LatestMTimeCol
     ShowDetailsPanel=true

     [TreeViewLayout_L3]
     Columns=NameCol, PercentBarCol, PercentNumCol, SizeCol, TotalItemsCol, TotalFilesCol, TotalSubDirsCol, LatestMTimeCol, OldestFileMTimeCol, UserCol, GroupCol, PermissionsCol, OctalPermissionsCol
     ShowDetailsPanel=false

     [Treemaps]
     AmbientLight=40
     CurrentItemColor=#ff0000
     CushionGridColor=#808080
     CushionShading=true
     DirFillColor=#107db4
     DirGradientEnd=#707080
     DirGradientStart=#606070
     EnforceContrast=false
     FileFillColor=#de8d53
     ForceCushionGrid=false
     MinTileSize=3
     OutlineColor=#000000
     SelectedItemsColor=#ffff00
     Squarify=true
     UseDirGradient=true

     ```
  3. ```text
     Target configuration:
     [DetailsPanel]
     DirReadErrColor=#ff0000

     [DirectoryTree]
     CrossFilesystems=false
     IgnoreHardLinks=false
     SlowUpdateMillisec=3000
     TreeIconDir=:/icons/tree-medium/
     UpdateTimerMillisec=333
     UseBoldForDominant=true

     [MainWindow]
     Layout=L2
     ShowTreemap=true
     StatusBarTimeoutMillisec=3000
     TreemapOnSide=false
     UrlInWindowTitle=false
     UseTreemapHover=false
     VerboseSelection=false
     WindowPos=@Point(70 27)
     WindowSize=@Size(1157 650)

     [MainWindow-Subwindows]
     MainSplitter=@ByteArray(\0\0\0\xff\0\0\0\x1\0\0\0\x2\0\0\x1h\0\0\0\xc0\x1\0\0\0\b\x1\0\0\0\x2\0)
     TopSplitter="@ByteArray(\0\0\0\xff\0\0\0\x1\0\0\0\x2\0\0\x1\0\0\0\x1,\x1\0\0\0\b\x1\0\0\0\x1\0)"

     [OpenDirDialog]
     MainSplitter=@ByteArray(\0\0\0\xff\0\0\0\x1\0\0\0\x2\0\0\x1\0\0\0\x1\t\0\0\0\0\b\x1\0\0\0\x1\0)
     WindowPos=@Point(328 142)
     WindowSize=@Size(640 420)

     [OutputWindow]
     CommandTextColor=#ffffff
     DefaultShowTimeoutMillisec=500
     StdErrTextColor=#ff0000
     StdoutTextColor=#ffaa00
     TerminalBackground=#000000
     TerminalFont="DejaVu Sans Mono,9,-1,5,50,0,0,0,0,0"
     WindowPos=@Point(0 0)
     WindowSize=@Size(660 400)

     [PercentBar]
     Background=#a0a0a0
     Colors=#0000ff, #800080, #e7932b, #047100, #b00000, #ccbb00, #a2621e, #009492, #d95e00, #00c241, #c26cbb, #00b3ff
     PercentBarColumnWidth=180

     [Pkg]
     GetRpmPkgListWarningSec=7
     MaxParallelProcesses=6
     MinCachePkgListSize=200
     VerboseMissingPkgFiles=false

     [TreeTheme-light]
     DirReadErrColor=#ff0000
     SubtreeReadErrColor=#a00000

     [TreeViewColumns]
     Width_GroupCol=auto
     Width_LatestMTimeCol=auto
     Width_NameCol=auto
     Width_OctalPermissionsCol=auto
     Width_OldestFileMTimeCol=auto
     Width_PercentBarCol=auto
     Width_PercentNumCol=auto
     Width_PermissionsCol=auto
     Width_SizeCol=auto
     Width_TotalFilesCol=auto
     Width_TotalItemsCol=auto
     Width_TotalSubDirsCol=auto
     Width_UserCol=auto

     [TreeViewLayout_L1]
     Columns=NameCol, PercentBarCol, PercentNumCol, SizeCol, LatestMTimeCol
     ShowDetailsPanel=true

     [TreeViewLayout_L2]
     Columns=NameCol, PercentBarCol, PercentNumCol, SizeCol, TotalItemsCol, TotalFilesCol, TotalSubDirsCol, LatestMTimeCol
     ShowDetailsPanel=true

     [TreeViewLayout_L3]
     Columns=NameCol, PercentBarCol, PercentNumCol, SizeCol, TotalItemsCol, TotalFilesCol, TotalSubDirsCol, LatestMTimeCol, OldestFileMTimeCol, UserCol, GroupCol, PermissionsCol, OctalPermissionsCol
     ShowDetailsPanel=false

     [Treemaps]
     AmbientLight=40
     CurrentItemColor=#ff0000
     CushionGridColor=#808080
     CushionShading=false
     DirFillColor=#107db4
     DirGradientEnd=#707080
     DirGradientStart=#606070
     EnforceContrast=false
     FileFillColor=#de8d53
     ForceCushionGrid=false
     MinTileSize=3
     OutlineColor=#000000
     SelectedItemsColor=#ffff00
     Squarify=true
     UseDirGradient=true

     ```
  4. Run the installed pinned QDirStat on the two-file directory sequentially with each XDG_CONFIG_HOME. Press F9 off and on after the initial blank panel. In the false-shading run select a.bin and toggle F9 again, matching the recorded repaint sequence. Compare the file tree, colored selection border and tile interiors.

- Expected Behavior:
  Flat treemap mode should render the file tiles rather than leave their interiors blank.

- Basis for Expected Behavior:
  The identical tree and repaint sequence draws two filled tiles with cushion shading enabled.

- Actual Behavior:
  The cushioned control paints two filled treemap tiles. With CushionShading=false, the tree still lists both files and the selected a.bin tile gets a red border, but both tile interiors remain white after the same repaint action. The missing flat-mode fills are a visible rendering defect.

- Affected Workflow and User Impact:
  The non-cushioned view loses its tile fill display despite the files remaining in the tree.

- Reproducibility:
  Consistently reproducible

### BUG-021: Deleting one cached directory leaves the survivor hidden and reading pending

- Environment and Preconditions:
  QDirStat fixed pin 15ddc7c8aab1dd25a1db377fac50f84b7dbaf7fc on the Ubuntu/Xorg runtime. Open the test two-sibling directory from a cache in the pinned GUI, delete only one via its confirmation, inspect the surviving sibling after the cached view remains at [1 Read jobs], press F6 to reveal it, and compare the same on-disk directory in a fresh cache-free QDirStat scan. Confirm the surviving child is an ordinary same-device directory and not a mount point.

- Steps to Reproduce:

  1. Create disposable /home/qa/work/sys019/current-s/cache-icon-0067/one/delete-me.txt containing disposable (no newline) and sibling two/keep.txt containing retained (no newline).
  2. Run the delivered fixed cache writer with absolute arguments: /opt/swe-gui/bin/qdirstat-cache-writer /home/qa/work/sys019/current-s/cache-icon-0067 /home/qa/work/sys019/current-s/cache-icon-0067.cache.gz. Open that cache using /opt/swe-gui/bin/qdirstat -c /home/qa/work/sys019/current-s/cache-icon-0067.cache.gz. These delivered binaries correspond to the observed /opt/swe-gui/app/bin paths.
  3. Select only directory one in the GUI and confirm Clean Up > Delete. Verify the confirmation names one and inspect whether surviving two remains visible and reading finishes. The recorded target remained at [1 Read jobs] for about 45 minutes.
  4. Press F6 in that cached view to reveal two. Compare its drive icon against a fresh cache-free scan of the same on-disk parent, where two has a folder icon. Confirm with stat and mountpoint that parent and two share a device and two is not mounted.

- Expected Behavior:
  After a completed delete, the surviving directory should remain available and the scan should settle.

- Basis for Expected Behavior:
  The surviving path remained on disk and a fresh cache-free scan displayed it normally.

- Actual Behavior:
  Before deletion both siblings had ordinary folder icons. After the confirmed deletion the cached view remained at [1 Read jobs] for about 45 minutes and hid the surviving row. F6 then displayed surviving two with a drive icon; the fresh cache-free scan displayed two with a folder icon. stat showed parent and two on device 66307, and mountpoint reported two is not mounted.

- Affected Workflow and User Impact:
  The view stayed at one read job for about 45 minutes and hid a surviving directory; refresh was needed to expose it.

- Reproducibility:
  Consistently reproducible
