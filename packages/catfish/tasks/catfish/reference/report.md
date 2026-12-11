# Bug QA Report

## Basic Information

- Software Under Test: Catfish
- Software Version: 4.20.1-dev-UNKNOWN at pinned commit aeddd23ba23923a99525039275c905fd2c246611
- Shared Test Environment: Ubuntu 22.04.3 x86_64, GNOME on Xorg; fixed-pin Catfish GTK desktop or installed component as each entry specifies.

## Bug List

### BUG-001: Multi-GB PDF extraction blocks search cancellation

- Environment and Preconditions:
  Fixed Catfish GTK component on Ubuntu 22.04.3/Xorg with pdftotext. A pdfinfo-accepted 2,147,484,256-byte PDF contains catfish-pdf-probe; a small text file contains the same token.

- Steps to Reproduce:
  1. Run a fulltext query for catfish-pdf-probe against the small text control; observe control.txt returned in 0.132 seconds.
  2. Run the same query in the directory with the 2 GiB PDF.
  3. Send Escape at 3.045 seconds and watch the scheduled GTK cancel callback and pdftotext process. Stop extraction after 15.42 seconds as a bounded observation.

- Expected Behavior:
  The search window responds promptly to cancellation during PDF extraction.

- Basis for Expected Behavior:
  Catfish presents a Stop Search control while searching; the accepted claim concerns an over-10-second block during PDF extraction.

- Actual Behavior:
  pdftotext was still running at 12.406 seconds. The GTK cancel callback scheduled for 2 seconds did not run until 15.422 seconds, just after the extraction process was stopped; the query returned at 15.457 seconds. A screenshot at 3.384 seconds shows the searching window and stop icon.

- Affected Workflow and User Impact:
  The user cannot promptly cancel or interact with the GTK search loop during this observed 15.4-second extraction interval.

- Reproducibility:
  Consistently reproducible

### BUG-002: Broken symlink is absent from filename search results

- Environment and Preconditions:
  Broken symlink exists in the fixture tree; Catfish GTK window component route.

- Steps to Reproduce:
  1. Create broken-unique-probe as a symlink to a missing target.
  2. Search its containing directory for broken-unique-probe in Catfish's GTK window component.
  3. Compare with a regular-file query and the installed search engine result.

- Expected Behavior:
  The symlink filename appears

- Basis for Expected Behavior:
  A filename match should include the symlink directory entry even when its destination is missing.

- Actual Behavior:
  The GTK model showed no row; the regular file appeared, while the engine itself returned the broken-link path.

- Affected Workflow and User Impact:
  The broken link is hidden from the user-facing result model.

- Reproducibility:
  Consistently reproducible

- Additional Observation:
  A GTK component query for test omitted the existing symlink test -> . while showing test-control.txt. The finding concerns the link directory entry itself; following the loop is not required. This is an additional symlink omission condition in the same bug. Recreate the input in an empty user-owned folder with a symlink named test targeting . and a regular text file named test-control.txt; query for test.

### BUG-003: Renaming a fulltext result removes it from matching results

- Environment and Preconditions:
  Catfish GTK window component with fulltext mode and two matching text fixtures.

- Steps to Reproduce:
  1. Search catfish-rename-token in a folder with two matching text files using fulltext mode.
  2. Select alpha.txt and accept Catfish's Rename dialog with renamed-alpha.txt.
  3. Inspect the result list and filesystem.

- Expected Behavior:
  The renamed file stays in the fulltext results because its matching content has not changed.

- Basis for Expected Behavior:
  Changing only the filename does not remove the content token, so the result should remain in a content search.

- Actual Behavior:
  renamed-alpha.txt existed, but its row disappeared; control.txt remained in the results.

- Affected Workflow and User Impact:
  Users lose track of a matching result immediately after renaming it.

- Reproducibility:
  Consistently reproducible

### BUG-004: ZIP member disappears when a result filter examines the archive instead of the member

- Environment and Preconditions:
  Use the fixed Catfish GTK window component with ZIP search enabled. members.zip contains a matching .odt and report.txt, and a 2001-dated member while the archive has a 2026 timestamp. Place matching ordinary ODT, TXT and 2001-dated files beside it as controls.

- Steps to Reproduce:
  1. Search for unique-archive-document; confirm both ordinary-unique-archive-document.odt and the .odt child in members.zip appear, then enable Documents.
  2. Search for report; confirm report.txt inside members.zip and regular-report.txt appear, then enable the .txt Extension filter.
  3. Search for old-entry-probe; confirm the 2001-dated member appears unfiltered, then apply the 2001 Modified interval and compare with the regular 2001-dated file.

- Expected Behavior:
  Each matching ZIP member remains visible when its own type, extension or stored modification date satisfies the selected filter.

- Basis for Expected Behavior:
  The Documents, Extension and Modified controls describe attributes of search results. The same matching ZIP members appeared before filtering, and ordinary files with equivalent attributes remained visible. GitLab issue #57 explicitly records ZIP member filter failures.

- Actual Behavior:
  Documents hid the .odt child but kept the ordinary ODT. The .txt Extension filter hid the report.txt child but kept regular-report.txt. The 2001 Modified interval hid the 2001-dated member but kept an ordinary 2001-dated file; the archive carried a 2026 timestamp.

- Affected Workflow and User Impact:
  Users narrowing search results by document type, extension or member date can lose matching files stored inside ZIP archives.

- Reproducibility:
  Consistently reproducible

### BUG-005: Fulltext search misses UTF-16 text inside a ZIP archive

- Environment and Preconditions:
  Fixed Catfish GTK window component with Fulltext enabled. sample.txt is UTF-16 with a BOM and contains utf16-needle; members.zip contains a sample.txt member with identical bytes.

- Steps to Reproduce:
  1. Search utf16-needle in the fixture folder with compressed-file search disabled; inspect the result model.
  2. Enable compressed-file search and repeat the same query in the same folder.
  3. Compare the ordinary sample.txt row with any members.zip child row.

- Expected Behavior:
  The UTF-16 member in members.zip appears as a content match when ZIP search is enabled.

- Basis for Expected Behavior:
  Catfish offers Fulltext and compressed-file search controls. The byte-identical extracted UTF-16 sample.txt is found by the same fulltext query, so placing it in a ZIP should not make its matching text undiscoverable.

- Actual Behavior:
  The ordinary sample.txt appeared in both runs; the ZIP-enabled GTK result model contained no members.zip child for utf16-needle.

- Affected Workflow and User Impact:
  Users cannot find matching UTF-16 text while it is stored inside a ZIP, even though the same extracted file is found.

- Reproducibility:
  Consistently reproducible

### BUG-006: An encrypted ZIP member hides a later readable content match

- Environment and Preconditions:
  Fixed Catfish GTK window component, Fulltext and compressed-file search enabled. Each ZIP has an unrelated private.txt and a readable matching.txt containing clear-member-needle; the protected entry is placed before or after the clear entry.

- Steps to Reproduce:
  1. Create three ZIP fixtures: all clear; private.txt encrypted before matching.txt; and the same encrypted member after matching.txt. Keep matching.txt bytes identical.
  2. Place an ordinary-control.txt containing clear-member-needle beside each ZIP.
  3. Search clear-member-needle in each folder using Catfish Fulltext with compressed-file search enabled. Compare ZIP child rows and the ordinary text control.

- Expected Behavior:
  The readable matching.txt member appears in all three searches.

- Basis for Expected Behavior:
  Fulltext and compressed-file search should find a readable member regardless of an unrelated protected member. The same clear member is found when the encrypted member is later in the ZIP.

- Actual Behavior:
  All three ordinary controls appear. matching.txt appears inside the all-clear and encrypted-last ZIPs, but not the encrypted-first ZIP. Catfish logs a password-required exception for private.txt before reaching the clear member.

- Affected Workflow and User Impact:
  Readable content in a mixed ZIP can be omitted solely because an unrelated encrypted member comes first.

- Reproducibility:
  Consistently reproducible

### BUG-007: Documents filter hides valid spreadsheets with WPS MIME associations

- Environment and Preconditions:
  Fixed Catfish GTK window component on Ubuntu 22.04.3/Xorg. LibreOffice-created ledger-probe.xls and ledger-probe.xlsx are valid spreadsheets; this guest resolves their names to application/wps-office.xls and application/wps-office.xlsx.

- Steps to Reproduce:
  1. Create valid ledger-probe.xls and ledger-probe.xlsx files from the same CSV data using LibreOffice.
  2. In Catfish, search ledger-probe in their parent folder with no type filter; confirm both spreadsheet rows.
  3. Select the Documents file-type filter and repeat the same search.

- Expected Behavior:
  Both spreadsheet files remain in the Documents results.

- Basis for Expected Behavior:
  XLS and XLSX are spreadsheet documents, independently confirmed by file magic. The same real files match the query without the type filter.

- Actual Behavior:
  Both spreadsheets appear without a type filter. Under Documents, neither appears; only the CSV control remains. Catfish reports application/wps-office.* for the spreadsheets in this environment.

- Affected Workflow and User Impact:
  Users with these MIME associations cannot find valid Excel spreadsheets through the Documents category.

- Reproducibility:
  Consistently reproducible

### BUG-008: Enabled result actions fail on ZIP member pseudo-paths

- Environment and Preconditions:
  Fixed Catfish GTK component on Ubuntu 22.04.3/Xorg, compressed-file search enabled. members.zip contains member-target.txt with the same bytes as an ordinary-target.txt control. The Copy selected items to folder action is visible and enabled for both rows. A separate ordinary directory containing inside.txt is also selected as a result.

- Steps to Reproduce:
  1. Search target so the ordinary file and ZIP member appear in the result model.
  2. Select ordinary-target.txt, choose Copy selected items to folder and an empty destination; inspect the copied file.
  3. Select member-target.txt inside members.zip, choose the same action and another empty destination; inspect the error and destination.
  4. Repeat Copy selected items to folder with a real directory result and an empty destination; compare with a regular-file result.
  5. Select a ZIP member result, choose its enabled Rename action and enter a new name; compare with the same action on an ordinary file.

- Expected Behavior:
  The enabled action copies the selected ZIP member or ordinary directory to the destination.

- Basis for Expected Behavior:
  The menu action says Copy selected items to folder and is enabled for both ZIP child and ordinary directory results; regular-file controls copy successfully.

- Actual Behavior:
  The ordinary copy succeeds. The ZIP member action shows a Not a directory error for the internal members.zip//ARCHIVE//member-target.txt path and copies nothing. A real directory result also produces an Is a directory error and copies nothing, while a regular-file control copies successfully. The enabled Rename action also raises NotADirectoryError on the ZIP pseudo-path while the ordinary-file control succeeds.

- Affected Workflow and User Impact:
  The enabled Copy selected items to folder action cannot copy ZIP members or ordinary directories. Rename is likewise unusable for the ZIP member.

- Reproducibility:
  Consistently reproducible

### BUG-009: Renaming a result silently overwrites an existing file

- Environment and Preconditions:
  Fixed Catfish GTK component on Ubuntu 22.04.3/Xorg. source-probe.txt and existing-probe.txt are different ordinary files in the same folder; their original bytes are preserved as fixtures.

- Steps to Reproduce:
  1. Search for source-probe.txt, select it and choose Rename.
  2. In the real Rename dialog, enter existing-probe.txt, which already exists with different content, and accept.
  3. Check both file paths and content hashes; compare with a separate rename to a previously unused filename.

- Expected Behavior:
  Catfish refuses the collision or requests explicit confirmation before replacing existing-probe.txt.

- Basis for Expected Behavior:
  A rename action should preserve a different existing file unless replacement was expressly approved; the destination was present before the action.

- Actual Behavior:
  The dialog completed without overwrite confirmation. source-probe.txt disappeared, and existing-probe.txt now has the source bytes instead of its original bytes. Renaming to an unused filename worked normally.

- Affected Workflow and User Impact:
  Renaming a search result to an existing filename can silently destroy that file’s prior contents.

- Reproducibility:
  Consistently reproducible

### BUG-010: Filename search omits a file whose name ends with a space

- Environment and Preconditions:
  Fixed Catfish GTK component on Ubuntu 22.04.3/Xorg. One search folder contains existing files named "space-needle " (trailing space), " space-needle" (leading space), and "space-needle-control.txt".

- Steps to Reproduce:
  1. Create the three files with the exact names above in one folder; verify all exist.
  2. Search space-needle in Catfish filename mode in that folder.
  3. Compare the completed result rows with the three names on disk.

- Expected Behavior:
  All three filenames are returned, including the one with a trailing space.

- Basis for Expected Behavior:
  A trailing space is valid in a Linux filename. Each name contains the literal query, and the two control files are returned in the same search.

- Actual Behavior:
  The leading-space file and ordinary control appear; the trailing-space file does not. Catfish completes the search and reports two files.

- Affected Workflow and User Impact:
  Files with trailing spaces can be invisible to filename search despite matching the query.

- Reproducibility:
  Consistently reproducible

### BUG-011: Today modified-time filter includes yesterday’s files

- Environment and Preconditions:
  Fixed Catfish GTK component on Ubuntu 22.04.3/Xorg; local date November 19, 2026. In one search folder, day-probe-today.txt, day-probe-yesterday.txt, and day-probe-two-days.txt have local modification dates November 19, 18, and 17 respectively.

- Steps to Reproduce:
  1. Create those three files in one folder with the stated local modification dates.
  2. Search day-probe in filename mode with the modified-time filter set to Any and note all three results.
  3. Set the modified-time filter to Today and run the same search; compare names and file mtimes.

- Expected Behavior:
  Today returns only day-probe-today.txt, modified on the current local date.

- Basis for Expected Behavior:
  The installed filter is labelled Today. November 18 is Yesterday relative to the observed local date, November 19.

- Actual Behavior:
  Today returns day-probe-today.txt and day-probe-yesterday.txt. The filter starts at midnight November 18, and excludes the November 17 control.

- Affected Workflow and User Impact:
  A search limited to files modified Today includes files from Yesterday, so the date filter gives misleading results.

- Reproducibility:
  Consistently reproducible

### BUG-012: Delete fails for a symbolic link to a directory

- Environment and Preconditions:
  Fixed Catfish GTK component on Ubuntu 22.04.3/Xorg. A result folder contains link-probe-folder, a symbolic link to a real directory with inside.txt, and link-probe-file, a symbolic link to an ordinary file.

- Steps to Reproduce:
  1. Search link-probe in that folder so both symlink results appear.
  2. Select link-probe-folder, choose the visible enabled Delete action and confirm deletion.
  3. Inspect the error and whether the link and target remain. Repeat on link-probe-file as a control.

- Expected Behavior:
  The selected directory symbolic link is removed while its target directory remains intact.

- Basis for Expected Behavior:
  Delete acts on the selected result path. The same handler removes the file symlink without deleting its target; a directory symlink should likewise be unlinked.

- Actual Behavior:
  Catfish reports “Cannot call rmtree on a symbolic link”; link-probe-folder remains. The file symlink control is removed successfully and its target remains.

- Affected Workflow and User Impact:
  Users cannot delete directory symbolic links from Catfish results even though Delete is enabled.

- Reproducibility:
  Consistently reproducible

### BUG-013: Archives filter includes an ordinary text file ending in .archive

- Environment and Preconditions:
  Fixed Catfish GTK component on Ubuntu 22.04.3/Xorg. In one folder, archive-probe.archive and archive-probe.txt contain ordinary text; archive-probe.zip is a valid ZIP. All three filenames match archive-probe.

- Steps to Reproduce:
  1. Create the three exact files described above and search archive-probe in filename mode with no type filter.
  2. Enable the Archives result filter and compare the remaining rows and their file types.

- Expected Behavior:
  Only the valid archive-probe.zip remains; both ordinary text files are excluded.

- Basis for Expected Behavior:
  The filter is labelled Archives. The .archive file is ordinary text with text/plain MIME and no valid ZIP structure; the ZIP is a positive control.

- Actual Behavior:
  archive-probe.archive remains alongside archive-probe.zip under Archives despite being shown as text/plain. archive-probe.txt is excluded.

- Affected Workflow and User Impact:
  The Archives filter returns nonarchive text files whose extension happens to start with a recognized archive suffix.

- Reproducibility:
  Consistently reproducible

### BUG-014: Filename search omits a valid standalone .gz file

- Environment and Preconditions:
  Fixed Catfish GTK component on Ubuntu 22.04.3/Xorg. One folder contains valid gzip-probe-alone.gz, valid gzip-probe-bundle.tar.gz, and gzip-probe-control.txt. All filenames contain gzip-probe; compressed-content search and type filters are off.

- Steps to Reproduce:
  1. Create the three named files in one folder; verify that gzip-probe-alone.gz decompresses successfully and gzip-probe-bundle.tar.gz is a valid tar archive.
  2. Search gzip-probe in Catfish filename mode in that folder and wait for completion.
  3. Compare the result rows with the three files on disk.

- Expected Behavior:
  All three matching filenames are returned, including the standalone .gz file.

- Basis for Expected Behavior:
  A valid existing file whose filename contains the query belongs in filename results regardless of whether its MIME type has a primary media type; the .tar.gz and .txt controls are returned.

- Actual Behavior:
  The completed search returns gzip-probe-bundle.tar.gz and gzip-probe-control.txt, but omits gzip-probe-alone.gz and says two files found.

- Affected Workflow and User Impact:
  Standalone gzip files can be invisible in filename searches even when their names match.

- Reproducibility:
  Consistently reproducible

### BUG-015: Modified column labels a future-dated file as Today

- Environment and Preconditions:
  Fixed Catfish GTK component on Ubuntu 22.04.3/Xorg; local date November 19, 2026. date-probe-future.txt has local modification time November 20 at noon, while date-probe-today.txt has November 19 at noon.

- Steps to Reproduce:
  1. Create the two files with the exact modification times above in one search folder.
  2. Search date-probe in filename mode and read each row’s Modified column.

- Expected Behavior:
  Only the November 19 file is labelled Today; the November 20 file shows its future date or a clear future indication.

- Basis for Expected Behavior:
  Today denotes the current local calendar date. The future file’s actual mtime is on November 20, a day after the observed November 19 date.

- Actual Behavior:
  The real GTK Modified cells label both files Today, including the November 20 file.

- Affected Workflow and User Impact:
  A future-dated file appears indistinguishable from a file modified today in the result list.

- Reproducibility:
  Consistently reproducible

### BUG-016: Filename search omits a file with a non-UTF8 byte in its name

- Environment and Preconditions:
  Fixed Catfish GTK component on Ubuntu 22.04.3/Xorg. One folder contains utf8-probe-control.txt and a valid POSIX file with basename bytes 75 74 66 38 2d 70 72 6f 62 65 2d ff 2e 74 78 74 (utf8-probe- + FF + .txt). Both contain the ASCII query utf8-probe.

- Steps to Reproduce:
  1. Create the two files in one folder, using the exact basename bytes above for the non-UTF8 file; verify both exist.
  2. Search utf8-probe in Catfish filename mode in that folder and wait for completion.
  3. Compare the result rows with the two names on disk.

- Expected Behavior:
  Both matching filenames appear, with escaped or replacement display for the non-UTF8 byte if necessary.

- Basis for Expected Behavior:
  The file is valid on this POSIX filesystem and its ASCII prefix matches the query. An invalid display byte should not make the file unsearchable.

- Actual Behavior:
  Only utf8-probe-control.txt appears; the non-UTF8 file is omitted although it exists with the recorded bytes.

- Affected Workflow and User Impact:
  Files with non-UTF8 name bytes can be invisible to searches for their valid ASCII prefix.

- Reproducibility:
  Consistently reproducible

### BUG-017: Hidden ZIP members remain visible when Show Hidden Files is off

- Environment and Preconditions:
  Fixed Catfish GTK component on Ubuntu 22.04.3/Xorg, with Search within compressed files enabled. One folder contains ordinary .hidden-target.txt and visible-target.txt, plus members.zip with members of those same names.

- Steps to Reproduce:
  1. Search target in that folder with Show Hidden Files off and inspect completed result rows.
  2. Turn Show Hidden Files on and repeat the same query.
  3. Compare ordinary and ZIP-member rows across the two results.

- Expected Behavior:
  The leading-dot ZIP member is hidden while Show Hidden Files is off and appears when it is on, matching the ordinary hidden file.

- Basis for Expected Behavior:
  Catfish offers a Show Hidden Files option. The same-name ordinary file is hidden when that option is off, establishing the installed behavior for this name.

- Actual Behavior:
  With the option off, .hidden-target.txt inside members.zip still appears as a child row; the ordinary .hidden-target.txt does not. Both appear with the option on.

- Affected Workflow and User Impact:
  A user choosing to hide dotfiles still sees hidden names from compressed archives in search results.

- Reproducibility:
  Consistently reproducible

### BUG-018: Two rapid Copy To actions collide on the generated destination folder

- Environment and Preconditions:
  Fixed Catfish GTK component on Ubuntu 22.04.3/Xorg. A search result selects one ordinary repeat-target.txt. The chosen destination is a nonempty folder.

- Steps to Reproduce:
  1. Select the ordinary result and use Copy selected items to folder, choosing the nonempty destination.
  2. Within the same clock second, use the same enabled action again with the same selection and destination.
  3. Inspect any error and the destination copies.

- Expected Behavior:
  Both available copy actions succeed, with uniquely named destinations or other collision handling.

- Basis for Expected Behavior:
  The first action confirms the file and destination are valid. The second invocation should not fail because Catfish reuses its own generated subfolder name.

- Actual Behavior:
  The first action copies successfully; the second reports File exists for catfish_search_results_2026-11-19_06:17:12 and adds no copy.

- Affected Workflow and User Impact:
  Users copying to a nonempty folder twice in quick succession receive an error and lose the second requested copy.

- Reproducibility:
  Consistently reproducible

### BUG-019: Filename wildcard misses a repeated substring in a matching file

- Environment and Preconditions:
  Fixed Catfish GTK component on Ubuntu 22.04.3/Xorg, with plocate 1.1.15 and LOCATE_PATH set to the attached fixture database. The searched folder contains ordinary files aaaa, aabb and abbb.

- Steps to Reproduce:
  1. Search aaaa in Catfish filename mode and note its result.
  2. Search aa*aa in the same folder and inspect completed results.
  3. Search aa*bb as a wildcard control, and run locate against the same fixture index for aa*aa.

- Expected Behavior:
  aa*aa finds aaaa; its wildcard may match zero characters between the repeated aa parts.

- Basis for Expected Behavior:
  Catfish accepts * in filename searches and the same plocate index returns aaaa for aa*aa. Plain aaaa in Catfish and aa*bb finding aabb confirm the fixture and search route.

- Actual Behavior:
  Catfish returns no row for aa*aa, while it returns aaaa for the plain query and aabb for aa*bb; raw plocate returns aaaa for aa*aa.

- Affected Workflow and User Impact:
  Wildcard filename searches with a repeated part can omit valid files.

- Reproducibility:
  Consistently reproducible

### BUG-020: Content search misses a Latin-1 text file containing the ASCII query

- Environment and Preconditions:
  Fixed build aeddd23ba23923a99525039275c905fd2c246611. Pinned Catfish GTK component on Ubuntu 22.04.3/Xorg. Same folder contains Latin-1 Café latin1-needle, UTF-8 Café latin1-needle and a UTF-8 unmatched control, all with valid ASCII filenames.

- Steps to Reproduce:

  1. For evaluator replay, copy materials/inspect-content.py from this reference directory to /home/qa/work/inspect-content.py in the fixed-build Xorg desktop session. As qa, run python3 /home/qa/work/inspect-content.py. The driver creates /home/qa/output/verification/latin1-fulltext/latin1-document.txt with bytes 436166e9206c6174696e312d6e6565646c650a, utf8-control.txt with bytes 436166c3a9206c6174696e312d6e6565646c650a, and unmatched-control.txt with bytes 436166c3a9206e6f206d61746368696e6720776f72640a.
  2. The driver constructs the pinned Catfish GTK window, sets this folder, disables other format filters, enables fulltext and disables compressed-file searching, then exhausts perform_query("latin1-needle") while processing GTK events. Inspect completed model rows and exact input bytes in result.json written in that directory. This exercises the GTK component directly; no desktop click sequence was tested.
  3. Compare the matching UTF-8 file, matching Latin-1 file and unmatched UTF-8 control. The observed result contained only utf8-control.txt.

- Expected Behavior:
  A text-content search should find the literal ASCII token in both matching text documents.

- Basis for Expected Behavior:
  The equivalent UTF-8 file is found, the unmatched control is omitted, and exact bytes establish the ASCII token in the Latin-1 file.

- Actual Behavior:
  Only utf8-control.txt appears; latin1-document.txt is omitted despite containing the query bytes.

- Affected Workflow and User Impact:
  Matching legacy text documents are absent from the completed content results.

- Reproducibility:
  Consistently reproducible
