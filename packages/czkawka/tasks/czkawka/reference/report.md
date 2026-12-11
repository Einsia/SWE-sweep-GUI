# Bug QA Report

## Basic Information

- Software Under Test: Czkawka GTK GUI
- Software Version: 11.0.0, fixed build commit baead759c7d0e31832062418b56de9ae9770000d
- Shared Test Environment: Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic, x86_64, GNOME/Xorg 1920 x 1080, en_US.UTF-8; GTK 4.6.9, glibc 2.35, Rust 1.92.0 build. The desktop clock and application logs displayed approximately UTC+08 relative to explicit UTC command times.

## Bug List

### BUG-001: Double-clicking an Included or Excluded folder row aborts the GTK GUI

- Environment and Preconditions:
  The GTK Duplicate Files window is open. Included Paths has /opt/swe-gui/materials/sample-folder. In a separate launch, Excluded Paths has /home/qa/work/sys003-excluded, added through Manual Add.

- Steps to Reproduce:
  1. Open Included Paths and single-click the /opt/swe-gui/materials/sample-folder row; the window remains visible.
  2. Double-click that Included row. In a fresh launch, open Excluded Paths, add /home/qa/work/sys003-excluded through Manual Add, and single-click its row; the window remains visible.
  3. Double-click the Excluded row. The desktop checks used two Xorg mouse clicks 100 ms apart on the actual row and observed the window after a 2-second wait.

- Expected Behavior:
  Double-clicking either folder row should leave Czkawka running, whether it opens/selects the folder or treats the action as a bounded no-op.

- Basis for Expected Behavior:
  The accepted folder-row action requires a live GUI; a configuration row interaction must not terminate the search session. Single clicks on the same rows left the window running.

- Actual Behavior:
  Included double-click logged a main-thread panic at 'tree_view_included_directories' with log clock 20:32:49 (paired UTC command time about 12:32:49). Excluded double-click logged 'tree_view_excluded_directories' with log clock 20:39:12 (paired UTC command time about 12:39:12). Both traces pass through opening_double_click_function_directories and end in a non-unwinding abort; the application window was absent after each 2-second wait.

- Affected Workflow and User Impact:
  The current search-path configuration session is lost before the user can continue to a duplicate search.

- Reproducibility:
  Consistently reproducible

### BUG-002: Result sorting aborts Duplicate Files and Similar Videos windows

- Environment and Preconditions:
  The GTK Duplicate Files tab has completed a Hash/Blake3 search. It displays gardenA.txt and gardenB.txt from /opt/swe-gui/materials/sample-folder as one 32.03 KiB duplicate group; the Sort button is enabled. In a separate fixed-build Similar Videos run, two identical 3.36-MiB MP4 files are displayed in one group.

- Steps to Reproduce:
  1. Search with /opt/swe-gui/materials/sample-folder included and observe the populated duplicate result list.
  2. Click Sort and observe the menu containing File name, Folder name, Size and Selection.
  3. Click File name and observe the desktop and application log after a 2-second wait.
  4. In a separate fixed-build launch with three identical 61,000-byte files, check c.bin, open Sort, and click Selection.
  5. In the separate Similar Videos run, check a.mp4, open Sort and click File name.

- Expected Behavior:
  File name sorting should keep the GUI open and display the duplicate rows in filename order. Selection sorting should keep the GUI open and place the checked row first. The Similar Videos File name action should likewise keep its result table open.

- Basis for Expected Behavior:
  The visible Sort menu offers File name and Selection for the populated result table; applying either action must not close the result-inspection workflow. The checked c.bin row gives Selection a concrete ordering target. The same named Sort action is exposed for the Similar Videos result table.

- Actual Behavior:
  The search found 1 duplicate in 1 group in 124 ms and the Sort menu opened. Clicking File name logged 'Failed to get TreeModel value: WrongValueType(ValueTypeMismatchError { actual: guint64, requested: gchararray })' in connect_popovers_sort::sort_iters with log clock 20:43:19 (paired UTC command time about 12:43:19). The GUI window was absent two seconds later. In the separate Selection trial, clicking Selection logged a main-thread type mismatch (actual guint64, requested gboolean) in the same sort_iters function at log clock 16:43:25; the GUI disappeared and aborted. In the Similar Videos run, File name logged another guint64-versus-gchararray mismatch in sort_iters at log clock 17:47:04.452 on 2026-11-19; the GUI process and window were absent at the 09:47:05Z UTC check.

- Affected Workflow and User Impact:
  Applying either tested Duplicate Files Sort option, or File name in the tested Similar Videos group, exits the GUI before the found results can be reviewed.

- Reproducibility:
  Consistently reproducible

### BUG-003: A failed Symlink clears a duplicate group whose two regular copies remain

- Environment and Preconditions:
  Czkawka GTK 11.0.0 searches /home/qa/work/issue1656 in Duplicate Files Hash/Blake3 mode. Three byte-identical 57,000-byte copy.bin files are in a/, b/ and c/; b/ has mode 0500, while a/ and c/ are writable.

- Steps to Reproduce:
  1. Search issue1656 and confirm that a/copy.bin, b/copy.bin and c/copy.bin appear in one group.
  2. Select b/copy.bin and c/copy.bin as Symlink targets, leaving a/copy.bin unselected; click Symlink and confirm.
  3. Read the message panel and current result table, inspect the three filesystem entries, then click Search again with the same included directory and Hash/Blake3 settings.

- Expected Behavior:
  If one Symlink replacement fails and two ordinary byte-identical files remain, the still-duplicated pair should stay visible for review in the current result table.

- Basis for Expected Behavior:
  The Duplicate Files search displayed the same a/b files as one group on immediate rescan. The failed b/copy.bin remained a regular file with exactly the same bytes as a/copy.bin; no file or setting change between the action and rescan removed that duplicate relation.

- Actual Behavior:
  The message panel reported Permission denied while replacing b/copy.bin, and the result table became empty. A filesystem check found a/copy.bin and b/copy.bin still ordinary 57,000-byte files with equal SHA-256; c/copy.bin had become a symlink to a/copy.bin. A rescan immediately restored a/copy.bin and b/copy.bin as one duplicate group.

- Affected Workflow and User Impact:
  The failed duplicate pair disappears from the active review list until the user reruns the search, interrupting follow-up action on the failed target.

- Reproducibility:
  Consistently reproducible

### BUG-004: Move resets a duplicate file's modification time on the same filesystem

- Environment and Preconditions:
  On the fixed Czkawka GTK 11.0.0 Ubuntu/Xorg build, source and dest are on the same ext4 device (66307). source/original.bin and source/copy.bin are identical 57,344-byte files with mtime 2020-01-02 03:04:05 UTC; dest is empty.

- Steps to Reproduce:
  1. Search source with Duplicate Files, Hash/Blake3, and confirm copy.bin and original.bin appear in one group with the original timestamp.
  2. Check only copy.bin, click Move, and choose dest in the GTK folder chooser.
  3. After the GUI reports success, compare stat modification times and inodes of dest/copy.bin and source/original.bin. As a control, copy original.bin with preserved metadata and move that control with ordinary shell mv between the same folders.

- Expected Behavior:
  Moving copy.bin within the same filesystem should preserve its existing modification time.

- Basis for Expected Behavior:
  The source issue asks for an atomic same-filesystem move or preservation of mtime. The ordinary mv control on the exact same ext4 device kept both its mtime and inode, showing the fixture and filesystem support the expected operation.

- Actual Behavior:
  The GUI displayed 'Properly moved 1/1 items', and dest/copy.bin retained the original content SHA-256 but changed mtime from 2020-01-02 03:04:05 UTC to 2026-11-19 07:08:54 UTC; its inode changed from 2108781 to 2108785. source/original.bin retained the 2020 mtime. The shell mv control retained its 2020 mtime and inode.

- Affected Workflow and User Impact:
  Organizing duplicates with Move changes file chronology used for later sorting, backup decisions or photo review, even when the move succeeds.

- Reproducibility:
  Consistently reproducible

### BUG-005: Similar Images skips a 16,000-pixel JPEG pair with a decoder memory-limit error

- Environment and Preconditions:
  The fixed GTK 11.0.0 build runs on Ubuntu/Xorg with 30 GiB guest RAM. Two byte-identical, baseline JPEG files are 16,000 x 16,000 pixels and 1.5 MiB each. A separate pair of byte-identical 2,000 x 2,000 JPEGs is the successful control. The chosen Similar Images options are Lanczos3, hash size 16 and Gradient with the similarity slider at Very High.

- Steps to Reproduce:
  1. Create large-a.jpg from a 16,000 x 16,000 red frame with ffmpeg, copy it to large-b.jpg, and put both under one included folder.
  2. Open Similar Images, choose Lanczos3 / 16 / Gradient, and run Search; inspect the result table and message panel.
  3. In a separate included folder, search the 2,000 x 2,000 byte-identical JPEG control pair with the same settings.

- Expected Behavior:
  Both valid JPEGs should be decoded and compared, yielding one similar-image group just as the smaller pair does.

- Basis for Expected Behavior:
  Issue #1500 describes large valid JPEGs under 2 GiB decoded size being omitted after a memory-limit error. The 16,000 x 16,000 RGB input is about 768 MB decoded, and the same GUI/settings group the smaller control pair.

- Actual Behavior:
  The 16,000-pixel search completed in 41 ms with zero similar images and displayed two 'Cannot open image file ... Memory limit exceeded' errors, one per JPEG. The 2,000-pixel control search found one similar-image group containing both JPEGs.

- Affected Workflow and User Impact:
  Large photos can be silently absent from the similar-image results apart from errors in the message pane, leaving duplicates undiscovered.

- Reproducibility:
  Consistently reproducible

### BUG-006: Select all except shortest path selects the shortest duplicate file

- Environment and Preconditions:
  The fixed GTK 11.0.0 Duplicate Files Hash/Blake3 results show a single group of three byte-identical 50,000-byte files in /home/qa/work/issue1911: IMG_0001.JPG, IMG_0001-1.JPG and IMG_0001-2.JPG. All have the same parent directory, so IMG_0001.JPG has the uniquely shortest full path.

- Steps to Reproduce:
  1. Search the included issue1911 folder and confirm all three files appear in one duplicate group with no rows selected.
  2. Open Select and choose 'Select all except shortest path'.
  3. Observe the checked rows. Open Select again and choose 'Select all except longest path' as a menu-action control.

- Expected Behavior:
  The uniquely shortest path, IMG_0001.JPG, should remain unchecked when the menu command says to select all except that path.

- Basis for Expected Behavior:
  The visible command explicitly promises to exclude the shortest path, and the three files have the same parent folder with an unambiguous shortest full path. Issue #1911 describes the same filename fixture.

- Actual Behavior:
  After 'Select all except shortest path', the GUI checked IMG_0001-2.JPG and IMG_0001.JPG and left IMG_0001-1.JPG unchecked. Thus it checked the uniquely shortest path. Choosing 'Select all except longest path' produced the identical checked-row state in this fixture.

- Affected Workflow and User Impact:
  A user trying to retain the shortest-named original can instead include it in a later Delete or Move operation, risking action on the intended keeper.

- Reproducibility:
  Consistently reproducible

### BUG-007: Save exports a deleted duplicate that the current result table no longer shows

- Environment and Preconditions:
  Czkawka GTK 11.0.0 at the fixed commit on Ubuntu 22.04 scans three separate identical 50,000-byte files a.bin, b.bin and c.bin under /home/qa/work/issue2002 with Duplicate Files, Hash/Blake3. The preserved fixture can be copied to recreate all three files.

- Steps to Reproduce:
  1. Search the three files and confirm that the result table shows a.bin, b.bin and c.bin in one group.
  2. Check c.bin and use Delete in the GUI; confirm the deletion. Verify that c.bin is absent from the directory and the table now shows only a.bin and b.bin.
  3. Click Save without searching again and inspect results_duplicates.txt and results_duplicates_pretty.json. Then run Search again, Save again and compare the files.

- Expected Behavior:
  Saving the current duplicate results after the successful deletion should include only the two existing rows a.bin and b.bin.

- Basis for Expected Behavior:
  The GUI removed c.bin from the current result table and filesystem, and a fresh Search plus Save in the same build serialized only the two remaining rows. Save is presented as exporting search results.

- Actual Behavior:
  The immediate Save still wrote a three-file group including deleted c.bin in both TXT and JSON. After a fresh Search, Save wrote the correct two-file group. The file remained absent throughout.

- Affected Workflow and User Impact:
  Exported results contain stale deleted paths, misleading later review or scripts that consume the saved list.

- Reproducibility:
  Consistently reproducible

### BUG-008: Bad Extensions recommends an MSI extension for a Microsoft Publisher document

- Environment and Preconditions:
  The fixed Czkawka GTK 11.0.0 build scans /home/qa/work/issue1953 in Bad Extensions on Ubuntu 22.04. The directory initially contains the original 97,280-byte Publication1.pub from issue #1953's public attachment. Its compound document has Microsoft Publisher 3.0 identity strings; SHA-256 is 245082f8d75fac78b13d0df4a16922dd2361b9493e0e61948c9b155a6a818634.

- Steps to Reproduce:
  1. Extract Publication1.pub from the preserved source ZIP into an otherwise empty included directory and run Bad Extensions.
  2. Read the result row and save the TXT/JSON result.
  3. Make a byte-identical copy called Publication1.msi in the same directory and search again; inspect which file is reported.

- Expected Behavior:
  The valid Publisher .pub sample should not be flagged as having a bad extension, and an installer .msi extension should not be recommended for it.

- Basis for Expected Behavior:
  The original attachment is explicitly a Publisher file and its internal compound-document strings include 'Microsoft Publisher 3.0' and 'MSPublisher.3'. Renaming it does not turn its contents into an installer.

- Actual Behavior:
  Bad Extensions reported Publication1.pub as one invalid file and led its proposed extensions with '(msi)'; pub was absent from the full suggestion list. After adding byte-identical Publication1.msi, the result still flagged only the .pub copy and accepted the .msi copy.

- Affected Workflow and User Impact:
  A user reviewing extension errors may rename a genuine Publisher document as an MSI installer and lose a trustworthy document association.

- Reproducibility:
  Consistently reproducible

### BUG-009: Music Duplicates hangs when Length is added to tag matching

- Environment and Preconditions:
  Czkawka GTK 11.0.0 at fixed commit baead759c7d0e31832062418b56de9ae9770000d runs on Ubuntu 22.04. The included directory holds four valid tagged, approximately eight-second audio files: byte-identical a.m4a/b.m4a with Title=SameSong and Artist=SameArtist, and byte-identical c.mp3/d.mp3 with Title=ControlSong and Artist=ControlArtist. Each pair has equal duration. The preserved issue697-fixture.tar.gz recreates the files. Music Duplicates uses Tags, with Title, Artist and Length checked, and Approximate Comparison off.

- Steps to Reproduce:
  1. Extract the four files from issue697-fixture.tar.gz into one included directory and open Music Duplicates.
  2. Select Tags, check Title, Artist and Length, and leave Approximate Comparison off. In a fresh launch with an empty isolated config/cache, these settings can be applied before the first search.
  3. Click Search, wait at least ten seconds, and inspect the progress dialog and application log. For a matched control, repeat with the same four files and only Length unchecked.

- Expected Behavior:
  The scan should complete and present the two same-title, same-artist, same-duration pairs, as the Title/Artist-only control does.

- Basis for Expected Behavior:
  Both pairs have equal embedded durations and identical tags within each pair; the same fixed GUI groups both pairs when only Length is unchecked. The visible Length checkbox is a matching criterion, not a request to leave the scan unfinished.

- Actual Behavior:
  Three Length-enabled scans, including one first scan under a fresh isolated config/cache, logged a ProgressData::validate panic: 'Entries checked: 5, entries to check: 4, stage SameMusicComparingTags'. A progress-thread join panic followed. The Scanning dialog remained at 40% / 'Saving cache' and did not return results after ten seconds, while the process remained alive. The Title/Artist-only control completed in 84-87 ms and showed both groups.

- Affected Workflow and User Impact:
  Users who add track length to avoid false music matches cannot finish the duplicate scan or review its results, even with four small valid files.

- Reproducibility:
  Consistently reproducible

### BUG-010: Bad Extensions recommends video-only extensions for valid WMA audio and H.264 Matroska files

- Environment and Preconditions:
  Czkawka GTK 11.0.0 at fixed commit baead759c7d0e31832062418b56de9ae9770000d runs on Ubuntu 22.04. In one included folder, the preserved fixture contains audio.wma (54,944 bytes, ASF with one WMAV2 audio stream), video.mkv (34,398 bytes, Matroska with H.264 video), audio.m4a (33,391 bytes, AAC audio), and byte-identical copies named control.wmv and control.webm. The WMA and MKV files are valid at their original extensions.

- Steps to Reproduce:
  1. Extract mediaext-fixture.tar.gz, include its mediaext directory, choose Bad Extensions, and click Search.
  2. Read the Current Extension and Proper Extension columns for audio.wma and video.mkv. Use the supplied ffprobe metadata files or run ffprobe on both originals to verify stream types and codecs.
  3. Compare byte-identical control.wmv/control.webm and the valid audio.m4a, then check the deliberately misnamed audio-misnamed.mp3 detection control.

- Expected Behavior:
  Valid audio-only WMA should not be directed to .wmv. H.264 video in a Matroska .mkv container should not be directed to .webm, whose codec subset excludes H.264. Intentionally misnamed AAC-as-MP3 should be detected.

- Basis for Expected Behavior:
  ffprobe confirms WMAV2 audio with no video in the .wma file, and H.264 video in the Matroska .mkv file. Those types are valid for the supplied names; .wmv and .webm are broader or more restrictive video-oriented alternatives. A Bad Extensions action should not recommend a less correct filename for valid media.

- Actual Behavior:
  The fixed GUI listed audio.wma as invalid with only '(wmv) - wmv' suggested and listed video.mkv as invalid with only '(webm) - webm' suggested. The byte-identical files already named .wmv/.webm were not listed. Correct audio.m4a was not listed, while the same AAC bytes misnamed .mp3 were correctly reported with m4a as the proposed extension.

- Affected Workflow and User Impact:
  Users following the suggestions can rename valid music to a video extension or H.264 Matroska to a WebM extension that strict consumers cannot decode as WebM.

- Reproducibility:
  Consistently reproducible

### BUG-011: Empty Files can delete a file from a marked reference folder

- Environment and Preconditions:
  Czkawka GTK 11.0.0 at commit baead759c7d0e31832062418b56de9ae9770000d runs on Ubuntu 22.04/Xorg. Create two disposable zero-byte files: /home/qa/work/issue1990/ref/ref-empty.txt and /home/qa/work/issue1990/ordinary/ordinary-empty.txt. Add both parent folders to Included Paths; check Reference Folders only for the ref row. Open Empty Files and search. Both rows appear.

- Steps to Reproduce:
  1. Click the checkbox beside ref-empty.txt in the completed Empty Files results; leave ordinary-empty.txt unchecked.
  2. Click Delete. The confirmation dialog says one file will be deleted; click OK.
  3. Check the result table and both absolute file paths on disk.

- Expected Behavior:
  The reference-path file should remain on disk and should not be eligible for automatic GUI deletion.

- Basis for Expected Behavior:
  The selected source-revision Instruction.md explicitly says that reference paths are used for comparison but cannot be modified, moved or deleted by automatic UI actions. Its Working with Reference Paths section repeats that marked reference paths are protected from deletion. This applies to the fixed source revision's shared terminology; the reference checkbox is visibly checked in the target GUI.

- Actual Behavior:
  The marked reference file was selectable in Empty Files. After the one-file Delete confirmation, ref/ref-empty.txt was missing from disk and from the result table. The unchecked ordinary/ordinary-empty.txt remained present at zero bytes; the GTK process stayed alive.

- Affected Workflow and User Impact:
  An Empty Files cleanup can remove an item from a folder the user designated as a protected master or backup, defeating the safety purpose of reference paths.

- Reproducibility:
  Consistently reproducible

### BUG-012: Hide hard links shows linked images, while turning it off hides one

- Environment and Preconditions:
  Czkawka GTK 11.0.0 at fixed commit baead759c7d0e31832062418b56de9ae9770000d on Ubuntu 22.04/Xorg. In one included folder, place three valid 2048 x 2048 PNG paths of 34,339 bytes each: create base.png, make hard.png a hard link to it, and copy the bytes to independent copy.png. base.png and hard.png share inode and link count 2; copy.png has a different inode. Similar Images is set to Lanczos3, hash size 16, Gradient and similarity 0, with Ignore same size off.

- Steps to Reproduce:
  1. Open Settings > Duplicates and confirm Hide hard links is checked; close Settings.
  2. Run Similar Images Search on the included folder and note every result path.
  3. Reopen Settings > Duplicates, uncheck Hide hard links, close Settings, and run the same search again without changing the files or Similar Images options.

- Expected Behavior:
  When Hide hard links is checked, only one of base.png and hard.png should appear alongside independent copy.png. When it is unchecked, both linked names may appear.

- Basis for Expected Behavior:
  The fixed GUI labels the setting 'Hide hard links'. The pinned Similar Images core groups input paths by inode but applies the choice backward: when get_hide_hard_links() is true it keeps every path, while false takes one path per inode (czkawka_core/src/tools/similar_images/core.rs, check_for_similar_images). PR #1952 later describes this reversal; the report relies on the direct fixed-build comparison.

- Actual Behavior:
  With Hide hard links checked, the completed result listed base.png, hard.png and copy.png in one group. With the setting unchecked, it listed only base.png and copy.png; hard.png disappeared. Stat after both scans confirmed the first two paths still shared one inode and all three files still existed with identical hashes.

- Affected Workflow and User Impact:
  The enabled hiding option adds a second name for the same physical image to the review table, inflating matches and making a user inspect or select a redundant hardlink entry.

- Reproducibility:
  Consistently reproducible

### BUG-013: Cached unique prehashes trigger full hashing of every nonduplicate file on a repeat scan

- Environment and Preconditions:
  Czkawka GTK 11.0.0 at commit baead759c7d0e31832062418b56de9ae9770000d on Ubuntu 22.04/Xorg, launched with an isolated XDG cache and RUST_LOG=debug. Put three separate 8 MiB files with different contents but identical byte lengths in one included directory. In Settings > Duplicates enable Use prehash cache and set its minimum cache size to 0. Duplicate Files uses Hash/Blake3.

- Steps to Reproduce:
  1. Start with an empty isolated Czkawka cache and Search the three-file directory once; record the first scan's debug stages and cache entries.
  2. Without changing any file or setting, click Search again and inspect the second scan's loaded cache count and full-hashing debug stage.
  3. Confirm both GUI result tables show 0 duplicate groups and the saved prehash cache names only the three fixture paths.

- Expected Behavior:
  Unique prehash values for same-size files should stop those entries before full hashing on a repeat scan. Reusing a prehash cache should not make all nonduplicates undergo a full-content hash when a fresh scan correctly skips that stage.

- Basis for Expected Behavior:
  The pinned duplicate/core.rs filters newly calculated prehash buckets with len() > 1 before full hashing, but appends all cached prehash entries without the collision filter. PR #1907 later identifies this exact performance path; the report is supported by direct first/second fixed-build log evidence.

- Actual Behavior:
  First search produced 0 groups and saved three prehash cache entries without a full-hashing stage. Second search loaded those three cached entries (24 MiB already cached, 0 non-cached) and logged 'Starting full hashing of 3 files' before again displaying 0 groups. The observed second scan was 128.90 ms versus 61.92 ms first, but no performance ratio is claimed beyond this one small trial.

- Affected Workflow and User Impact:
  Repeated scans can read and hash the entire contents of many nonduplicate files, increasing I/O and wait time despite a warm prehash cache.

- Reproducibility:
  Consistently reproducible

### BUG-014: Circular symlinks are reported as missing destinations

- Environment and Preconditions:
  Czkawka GTK 11.0.0 at commit baead759c7d0e31832062418b56de9ae9770000d on Ubuntu 22.04/Xorg. Make an included directory containing relative symlinks a -> b and b -> a; add a separate control c -> missing. Leave reference and exclusion settings unset.

- Steps to Reproduce:
  1. Create the links with `ln -s b a`, `ln -s a b`, and `ln -s missing c` inside an empty directory. Confirm `stat -L a` and `stat -L b` fail with 'Too many levels of symbolic links', while `stat -L c` fails with 'No such file or directory'.
  2. Launch the pinned GTK GUI with that directory included; choose Invalid Symlinks and click Search.
  3. Read the Type Of Error column for a, b, and c.

- Expected Behavior:
  a and b should be classified as Infinite recursion because they form a circular chain. Only c should be classified as Non-existent destination file.

- Basis for Expected Behavior:
  The pinned source-revision Instruction.md, Invalid Symlinks section, explicitly distinguishes a non-existent target from infinite recursion caused by a circular symlink chain. Linux reports ELOOP for a and b and ENOENT for c.

- Actual Behavior:
  The fixed GTK listed all three links but labeled a, b, and c 'Non-existent destination file'. Before c was added, a and b alone already had that label. The pinned detector checks `!current_path.exists()` before the jump-limit branch, so ELOOP is treated as non-existence.

- Affected Workflow and User Impact:
  Users receive the wrong diagnosis for circular links and may look for a missing target rather than repairing the cycle.

- Reproducibility:
  Consistently reproducible

### BUG-015: Similar Images silently skips PNG files with non-UTF-8 filename bytes

- Environment and Preconditions:
  Czkawka GTK 11.0.0 at commit baead759c7d0e31832062418b56de9ae9770000d on Ubuntu 22.04/Xorg. Two separately stored, byte-identical 34,339-byte PNGs have raw names `a\376.png` and `a\377.png` (octal byte escapes). A matched control directory has the same PNG data under `a1.png` and `a2.png`. Similar Images uses Lanczos3, hash size 16, Gradient, similarity 0 and a fresh cache.

- Steps to Reproduce:
  1. Create two files with raw filename bytes b'a\xfe.png' and b'a\xff.png' using a bytes-capable Linux API, copy the same valid PNG content into each, and verify both names with `ls -lb` and both hashes.
  2. Scan the ordinary-name control directory in Similar Images with Lanczos3/16/Gradient/0; observe its two-row group.
  3. Scan only the byte-name directory with the same settings and a fresh cache. Compare the result and debug file count; optionally use Duplicate Files/Hash on that directory as a presence control.

- Expected Behavior:
  The ASCII .png suffix is a supported image extension regardless of an earlier non-UTF-8 filename byte, so the two readable, identical PNGs should enter Similar Images and group like the control pair.

- Basis for Expected Behavior:
  The pinned Instruction.md says Similar Images collects image files by extension. The files have an unchanged .png suffix and readable PNG content; the fixed GUI itself finds the two files in Duplicate Files mode. The relevant parser only needs the suffix bytes to decide eligibility.

- Actual Behavior:
  The control pair grouped as two rows, with 'Found 2 image files' in the log. The non-UTF-8 pair yielded 0 Similar Images rows and 'Found 0 image files', although both files were present and Duplicate Files listed them together. Pinned common/extensions.rs returns false when `file_name.to_str()` fails before examining the suffix.

- Affected Workflow and User Impact:
  Users with Linux filenames containing legacy or damaged byte sequences can miss image duplicates without a warning or obvious input error.

- Reproducibility:
  Consistently reproducible

### BUG-016: Name matching groups distinct non-UTF-8 filenames as duplicates

- Environment and Preconditions:
  Czkawka GTK 11.0.0 at commit baead759c7d0e31832062418b56de9ae9770000d on Ubuntu 22.04/Xorg. In one directory create two separate 30,000-byte files named with raw bytes `a\376.txt` and `a\377.txt` (octal escapes). Give them different contents and SHA-256 hashes. Use `a1.txt`/`a2.txt` with the same respective contents and sizes as an ordinary-name control directory.

- Steps to Reproduce:
  1. Create the raw byte names with a bytes-capable Linux file API, verify distinct names using `ls -lb` and distinct contents using SHA-256; place the ordinary-name controls in a separate directory.
  2. In the fixed GTK Duplicate Files view choose Check method Name and Search only the control directory; note zero groups.
  3. Search only the raw-name directory in Name mode; then repeat with Size and Name. Inspect whether both distinct files appear in one result group.

- Expected Behavior:
  Actual filename identity should be compared in both modes. The raw byte names differ, so neither pair should be grouped as a same-name duplicate; Name mode is not a content-hash check.

- Basis for Expected Behavior:
  The two filesystem entries have different raw names and different SHA-256 hashes. The ordinary-name pair of otherwise matched input stays ungrouped. Pinned Duplicate Files grouping intends to group equal names, and raw Linux filename identity must not collapse through display conversion.

- Actual Behavior:
  The fixed GTK showed zero Name groups for `a1.txt`/`a2.txt` but one two-row group for `a\376.txt`/`a\377.txt` in Name and Size and Name. Both rows render with a replacement glyph. Pinned duplicate/core.rs uses `to_string_lossy()` as the grouping key, turning both invalid bytes into the same replacement character.

- Affected Workflow and User Impact:
  Users can be offered deletion or linking actions for different-content files that merely collide after lossy filename conversion.

- Reproducibility:
  Consistently reproducible

### BUG-017: A default exclusion silently empties an explicitly included hidden directory

- Environment and Preconditions:
  Czkawka GTK 11.0.0 at commit baead759c7d0e31832062418b56de9ae9770000d on Ubuntu 22.04/Xorg with fresh default settings. Make `/home/qa/work/hidden-scan/.hidden` contain two 32 KiB byte-identical files `a.bin` and `b.bin`; make a sibling `plain` directory with copies. Use Duplicate Files/Hash/Blake3, no reference path, and the default 16 KiB minimum.

- Steps to Reproduce:
  1. Include only the ordinary `plain` directory under a fresh default configuration and Search; confirm its two files form a duplicate group.
  2. Launch the same pinned GUI with a fresh default configuration, explicitly include only the `.hidden` directory, keep the default Excluded Items field (including `/home/*/.*`), and Search.
  3. Without changing the included path or files, clear Excluded Items and Search again. Compare the rows and debug collected-file counts.

- Expected Behavior:
  The explicitly included hidden folder's eligible duplicate files should be scanned, or the GUI should clearly explain that a default exclusion overrides the chosen path. An unrelated broad hidden-home pattern should not silently remove all files from that user-selected directory.

- Basis for Expected Behavior:
  The fixed GTK accepts the hidden directory as an Included Path. Both files are above the shown minimum and byte-identical. The pinned Linux default rule `/home/*/.*` is documented by the later PR #1851 as matching descendants because `*` crosses separators; direct control shows its effect in this build.

- Actual Behavior:
  The ordinary directory produced one two-row group. With `.hidden` visibly included, default Excluded Items produced zero rows and log `Collected 0 files`. Clearing that field in the same GUI produced one two-row group and log `Collected 2 files` for the unchanged hidden directory.

- Affected Workflow and User Impact:
  Users can get false empty searches for explicitly chosen hidden directories and assume there are no duplicates.

- Reproducibility:
  Consistently reproducible

- Additional Observation:
  With default Excluded Items, Invalid Symlinks found the normal/broken link but omitted the same broken link under .hidden. Clearing exclusions made both appear. This establishes exclusion behavior, not a violated default contract.

### BUG-018: Empty Directories misses an empty folder when raw names collide after lossy decoding

- Environment and Preconditions:
  Czkawka GTK 11.0.0 at commit baead759c7d0e31832062418b56de9ae9770000d on Ubuntu 22.04/Xorg. Under an included `raw` directory, make distinct Linux subdirectories with name bytes `a\376` (empty) and `a\377` (containing `data.bin`). Enable Recursive in Empty Directories. A matched `control` directory has ordinary names `a1` (empty) and `a2` (containing the same file).

- Steps to Reproduce:
  1. Create the two directory trees using a bytes-capable Linux API; verify their distinct raw names and contents with the supplied state listing or tar archive.
  2. Include only `control` in Empty Directories and Search; note that `a1` is listed.
  3. Replace the included path with `raw` and Search. Move the nonempty `a\377` sibling outside `raw`, search again, then restore it and search once more. Compare GUI rows and the debug `Found ... empty folders` counts.

- Expected Behavior:
  The empty `a\376` directory should remain discoverable when the distinct `a\377` sibling contains a file. Different raw filesystem names must not share the same empty/nonempty state.

- Basis for Expected Behavior:
  The pinned manual describes Empty Directories as finding empty folders. Both directories exist and are readable; the ordinary-name control has the same topology. Linux byte names are distinct even when a Unicode lossy conversion prints the same replacement glyph.

- Actual Behavior:
  The ordinary control listed `a1` and core logged one empty folder. With both raw-name children present, the fixed GUI showed no rows and core logged zero, including after restoring the pair. Removing only the nonempty colliding sibling made core log two recursively empty folders; the GUI showed the `raw` parent but still omitted the invalid-name child. Pinned core code uses `to_string_lossy()` as the folder-state map key.

- Affected Workflow and User Impact:
  Users can miss real empty directories under Linux paths containing invalid UTF-8 bytes.

- Reproducibility:
  Consistently reproducible

### BUG-019: Similar Videos drops a valid video when raw directory names share a lossy path key

- Environment and Preconditions:
  Czkawka GTK GUI 11.0.0, fixed commit baead759c7d0e31832062418b56de9ae9770000d, on Linux with byte-addressable filenames. The observed input was placed beneath /home/qa/work/lossy-video (or another ordinary included parent). Its normal/b1 and normal/b2 controls contain clip.mov; its raw/b\376 and raw/b\377 directories each contain an independent clip.mov with the same 3,526,298 bytes (MPEG-4, 640x360, 8 seconds). Use Similar Videos with same-size exclusion disabled, no reference folders, and no user exclusion matching these paths. The exact media archive is not included in this package.

- Steps to Reproduce:
  1. Prepare equivalent target and control directories on Linux with the raw-byte names described above. Verify that raw/b\376 and raw/b\377 are distinct directory entries, that all four clip.mov files contain identical valid video bytes, and that the two raw copies have different inodes.
  2. Launch the selected GTK 11.0.0 binary with only the normal fixture directory included. Choose the named tool and Search; observe the one group in the normal-result screenshot.
  3. Relaunch the same binary with only the raw fixture directory included, keep the same tool options, and Search; observe zero groups in the target-result screenshot.

- Expected Behavior:
  Both separately stored valid MOV files should reach Similar Videos comparison and form a matching pair, regardless of distinct Linux directory bytes that render with the same replacement glyph.

- Basis for Expected Behavior:
  The fixed Similar Videos workflow compares video content and groups the normal-name, byte-identical MOV control pair. Both raw files are valid videos with different inodes, ASCII .mov filenames, identical bytes and no declared exclusion. Filesystem path identity is based on raw bytes, not lossy display text.

- Actual Behavior:
  Fixed GTK 11.0.0 found one Similar Videos group for the normal-name MOV pair and zero groups for the byte-distinct raw-name pair under the same settings. The two target files had equal SHA-256 and different inodes.

- Affected Workflow and User Impact:
  Similar Videos can omit a real matching video pair under valid Linux directories whose raw names differ but stringify identically.

- Reproducibility:
  Consistently reproducible

### BUG-020: Music Duplicates drops a tagged Ogg pair when raw directory names share a lossy path key

- Environment and Preconditions:
  Czkawka GTK 11.0.0 at fixed commit baead759c7d0e31832062418b56de9ae9770000d on Linux. The observed input was placed under an ordinary included parent. The normal/c1 and normal/c2 control and the raw/c\376 and raw/c\377 pair each contain separate 215180-byte track.ogg files with identical Opus-in-Ogg bytes, title Song943 and artist Tester943. Select Music Duplicates, Tags, Title and Artist; no exclusion matches the parent. The exact media archive is not included in this package.

- Steps to Reproduce:
  1. Prepare equivalent target and control directories with the byte-valued names described above. Verify that c\376 and c\377 are distinct raw Linux names and that the four .ogg files have distinct inodes, identical bytes and matching title/artist tags.
  2. Launch the selected GTK 11.0.0 binary with only the normal fixture directory included. Choose the named tool and Search; observe the one group in the normal-result screenshot.
  3. Relaunch the same binary with only the raw fixture directory included, keep the same tool options, and Search; observe zero groups in the target-result screenshot.

- Expected Behavior:
  Both separately stored tagged .ogg files should enter Music Duplicates tag comparison and form a pair, as ordinary-name copies of the same tagged stream do.

- Basis for Expected Behavior:
  The fixed audio extension list admits ogg, the earlier fixed GTK .ogg-only control grouped copies of the same source bytes under Title+Artist, and filesystem identity distinguishes the raw directory names and inodes.

- Actual Behavior:
  Fixed GTK 11.0.0 found one Music Duplicates Title+Artist group for the normal-name tagged Ogg pair and zero groups for the byte-distinct raw-name pair under the same settings.

- Affected Workflow and User Impact:
  Music Duplicates can omit a matching tagged audio pair stored in valid, distinct Linux directories.

- Reproducibility:
  Consistently reproducible

### BUG-021: Similar Images cannot open valid PNGs beneath a non-UTF-8 parent directory

- Environment and Preconditions:
  Czkawka GTK GUI 11.0.0 at fixed commit baead759c7d0e31832062418b56de9ae9770000d on Ubuntu 22.04/Xorg. The observed input was placed beneath /home/qa/work/rawpaths/image on a Linux byte-addressable filesystem. The four PNGs are independent 788083-byte copies of one valid 512x512 RGB image (SHA-256 d420c6bc65acd517722a755f29e849d667de75b781c7cfe84efd2e70f09034a4). The target has only one non-UTF-8 directory, with raw name bytes 61fe; its two filenames are ordinary one.png and two.png. Use Similar Images, Gradient, hash size 16, similarity 0; no reference or exclusion paths. The exact media archive is not included in this package.

- Steps to Reproduce:
    1. Prepare equivalent target and control directories preserving raw Linux directory bytes; confirm single/a\376 is one directory with one.png and two.png, and verify that both PNG files contain the same valid image bytes.
  2. Launch the fixed GTK binary with only the normal directory included. Choose Similar Images and Search; observe one group containing picture.png from a1 and a2.
  3. Relaunch the same binary with only the single directory included, keep the same Similar Images options and Search. Observe zero groups and two Cannot open image file errors for one.png and two.png.

- Expected Behavior:
  Both valid, separately stored PNG copies beneath one readable Linux directory should be opened and grouped by Similar Images, as the ordinary-path control is.

- Basis for Expected Behavior:
  The fixed GUI's Similar Images control grouped byte-identical PNGs with ASCII directory names. The target images have the same valid bytes, ASCII filenames, distinct file entries and no exclusion; the sole changed condition is one byte-valued parent directory name.

- Actual Behavior:
  The ordinary-path run found one similar-image group. The single raw-byte parent run found zero groups and reported Cannot open image file for both PNGs, even though the directory and files exist and their bytes match the control. The fixed source passes file_entry.path.to_string_lossy() to get_dynamic_image_from_path, replacing the non-UTF-8 byte before opening.

- Affected Workflow and User Impact:
  Similar Images silently omits valid Linux photos stored under a directory whose name contains non-UTF-8 bytes; the scan result can look complete despite two unread files.

- Reproducibility:
  Consistently reproducible

### BUG-022: Broken Files fails to save its cache for a non-UTF-8 directory

- Environment and Preconditions:
  Czkawka GTK GUI 11.0.0, commit baead759c7d0e31832062418b56de9ae9770000d, Ubuntu 22.04/Xorg. The observed input was placed beneath /home/qa/work/rawpaths/broken on a Linux filesystem preserving raw names. Each broken.png is 40,000 bytes and has SHA-256 0830995eef25ffdddb8ed5985b01aa32cc3e5345fda9935450949b56efded919. normal/a1 and normal/a2 are ordinary-path controls; rawbytes/a\376 and rawbytes/a\377 are byte-distinct directories. Enable Image in Broken Files and use a writable cache directory; no reference or exclusion path matches the fixture. The exact media archive is not included in this package.

- Steps to Reproduce:
    1. With only normal included, search Broken Files for the two ordinary-path broken.png copies. Observe two invalid-PNG rows and the message Properly saved to file 2 cache entries.
  2. With only rawbytes included, repeat Broken Files on the byte-valued directories. Observe a detected invalid-PNG row and Cannot write data to cache file, reason path contains invalid UTF-8 characters.
  3. For the ablation, include a parent containing only one of the raw-byte directories and its broken.png. Search again; the cache-write error persists and the previously truncated cache also reports failed to fill whole buffer on load.

- Expected Behavior:
  Broken Files should persist valid scan metadata for a readable file in a Linux directory with non-UTF-8 name bytes, as it does for the byte-identical ordinary-path control; one bad path must not corrupt the shared cache.

- Basis for Expected Behavior:
  The app reports cache saving as part of this workflow, and the ordinary-name control successfully saves the same 40,000-byte malformed PNG input. Linux paths are byte-valued; the raw target remains readable and is listed as a broken image by the app itself.

- Actual Behavior:
  The ordinary-path scan saved two cache entries. The raw-path scan found a broken file but reported that it could not write cache data because the path contains invalid UTF-8 characters. A one-raw-directory scan retained the write failure and reported that the existing cache could not be loaded because the file ended early.

- Affected Workflow and User Impact:
  Broken Files cannot cache scans containing such Linux paths; a failed save can leave its shared cache unreadable, forcing subsequent rescans and warning users.

- Reproducibility:
  Consistently reproducible
