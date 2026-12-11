# Bug QA Report

## Basic Information

- Software Under Test: Double Commander
- Software Version: 1.3.0~1; pinned source commit 9c6ba82b55005ef32f54080bd7f7173a69651aba
- Shared Test Environment: Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic x86_64, GTK2 on Xorg at 1920x1080, Double Commander 1.3.0~1, English command locale. The command driver set TZ=UTC only for its own processes.

## Bug List

### BUG-001: Copying a symlink under a new name in its own directory raises a self-copy error

- Environment and Preconditions:

  A relative link.txt symlink pointed to target.txt in the same directory. Both panels showed that directory, and Follow links was unchecked in the copy options. Verified on the fixed-pin GTK2/Xorg desktop (desktop end-to-end). The different-directory link control retained its source basename and establishes link-copy capability, not renaming behavior.

- Steps to Reproduce:

  1. Select link.txt and use F5 Copy with the same directory in the opposite panel; enter link-copy.txt as the destination name, leave Follow links unchecked, and start.
  2. Select link.txt again and use Shift+F5 Copy in same panel; enter link-same.txt, leave Follow links unchecked, and start.

- Expected Behavior:

  Each named copy creates a second symlink under the requested distinct name, still pointing to target.txt.

- Basis for Expected Behavior:

  The copy commands accept a distinct destination name. With Follow links disabled, the operation copies the link itself; a same-directory regular-file copy to a new name worked in the control.

- Actual Behavior:

  Both commands displayed 'You can not copy/move a file .../symlink/link.txt to itself!' and neither requested link was created. Copying the link to a different directory succeeded as a symlink, and same-directory regular-file copying to target-copy.txt yielded 15 matching bytes.

- Affected Workflow and User Impact:

  The user cannot duplicate a symlink with a new name in its current directory through either copy command.

- Reproducibility:
  Consistently reproducible

### BUG-002: Synchronize directories still lists a TXT file under a PNG filename mask

- Environment and Preconditions:

  The left and right folders each contained identical 23-byte a.png and different 37/38-byte b.txt. The two Double Commander panels showed those folders. Verified on the fixed-pin GTK2/Xorg desktop (desktop end-to-end).

- Steps to Reproduce:

  1. Open Commands > Synchronize dirs and click Compare with filename mask *.
  2. Change the mask to *.png and click Compare again.

- Expected Behavior:

  The *.png comparison lists a.png and omits b.txt, which does not match the filename mask.

- Basis for Expected Behavior:

  The dialog's filename mask field restricts compared names; *.png matches a.png but not b.txt. The * comparison establishes that both fixture files are available to the comparison.

- Actual Behavior:

  The *.png result still listed a.png and b.txt, with 'Files found: 2 (Identical: 1, Different: 1, Unique left: 0, Unique right: 0)'. The preceding * control also listed both files.

- Affected Workflow and User Impact:

  A user reviewing PNG-only synchronization results still sees the unrelated TXT difference and cannot rely on the mask to narrow the list.

- Reproducibility:
  Consistently reproducible

### BUG-003: A selection mask containing a literal comma marks unrelated files

- Environment and Preconditions:

  In one local directory, create report,1.ext, report,2.ext, report.ext, and other.txt; initially leave every file unmarked. Use the GTK2 build in the shared environment. Verified on the fixed-pin GTK2/Xorg desktop (desktop end-to-end).

- Steps to Reproduce:

  1. Open Mark > Select a Group, enter the mask *,1.*, and apply it.
  2. Clear the selection with Mark > Unselect All. Repeat Select a Group with *1.ext as a control.

- Expected Behavior:

  The *,1.* mask should mark report,1.ext only, because the other names do not contain the literal comma followed by 1 and a dot.

- Basis for Expected Behavior:

  The Select mask dialog asks for a filename mask. In filename glob syntax, * is the wildcard and the comma and digit in this input are literal filename characters; the comma-free control establishes that this dialog can restrict the selected set.

- Actual Behavior:

  The *,1.* operation marked all four files, including other.txt, and the status showed files: 4 of 4. After clearing selection, the *1.ext control marked only report,1.ext and showed files: 1 of 4.

- Affected Workflow and User Impact:

  Bulk file operations after this selection can affect unrelated files; the test directly shows an overbroad four-file selection.

- Reproducibility:
  Consistently reproducible

### BUG-004: Regex content search omits a CP1250 file containing the matching ASCII text

- Environment and Preconditions:

  In a directory containing only cp1250.txt (bytes 9e 62 6c 61 0a) and utf8.txt (bytes c5 be 62 6c 61 0a), both files contain the ASCII letter a. Keep Find files Encoding at Default. Verified on the fixed-pin GTK2/Xorg desktop (desktop end-to-end). One target search and one control search were recorded.

- Steps to Reproduce:

  1. Open Find files (Alt+F7), set Start in directory to the fixture directory, enable Find text in file, enter a, enable Regular expression and click Start.
  2. Disable Regular expression without changing the directory, search text, or encoding and click Start again as a control.

- Expected Behavior:

  The regular expression a should match both files because each contains that ASCII byte.

- Basis for Expected Behavior:

  Find files labels the option Regular expression for searching text in files. A literal a is a valid regular expression matching that character; the non-regex search on the same two files confirms their content is searchable.

- Actual Behavior:

  The regex search scanned 2 but returned only utf8.txt (Found: 1). The non-regex control returned cp1250.txt and utf8.txt (Found: 2).

- Affected Workflow and User Impact:

  Regex-based content searches can silently miss a relevant file with a non-default-encoding character even when the queried ASCII text is present.

- Reproducibility:
  Consistently reproducible

### BUG-005: First Delete click on a selected toolbar button leaves the button in place

- Environment and Preconditions:

  Open Configuration > Options > Toolbar on the shared GTK2 desktop. The toolbar preview contains a Refresh button; no toolbar changes have been applied. Use the fixed-pin GTK2/Xorg desktop and compare the first and second Delete clicks on the same page.

- Steps to Reproduce:

  1. Click the Refresh icon in the toolbar preview to select it; verify the editor shows cm_refresh and tooltip Refresh.
  2. Click Delete once and inspect the preview and editor fields.
  3. Click Delete again without changing the selection.

- Expected Behavior:

  The selected Refresh button should disappear from the preview after the first Delete click.

- Basis for Expected Behavior:

  The Options > Toolbar page provides a Delete command for the selected preview button. The second click on the same command demonstrates that it can remove the selected item.

- Actual Behavior:

  After the first click, Refresh remained visible in the preview and the editor still showed cm_refresh/Refresh. After the second click, the preview shifted to remove Refresh and the editor changed to cm_runterm/Run Terminal.

- Affected Workflow and User Impact:

  The first delete action is lost during toolbar customization, forcing another click and making the first command appear ineffective. The test observed only the preview; no persistent toolbar change was applied.

- Reproducibility:
  Consistently reproducible

### BUG-006: Page Down does not move filtered results while the filter input has focus

- Environment and Preconditions:

  In a local directory, create item00e.txt through item59e.txt. Open Quick Search with Ctrl+S, switch it to Filter, and enter item*e*. The panel displays 60 matching files and the filter field has focus. Verified on the fixed-pin GTK2/Xorg desktop (desktop end-to-end). Only PgDown was validated. Home and End were not classified because those keys also move the caret within the filter input.

- Steps to Reproduce:

  1. With item00e.txt selected and the caret in the Filter input, press PgDown and observe the selected row and scrollbar.
  2. Click item00e.txt in the same filtered list, then press PgDown as a control.

- Expected Behavior:

  PgDown from the one-line filter input pages through the matching file list, selecting a later visible result.

- Basis for Expected Behavior:

  PgDown navigates the same filtered file list once that list has focus. The filter input is a one-line field, so PgDown has no multi-line text to traverse; the file list is the visible page target.

- Actual Behavior:

  Input-focused PgDown left item00e.txt selected and the scrollbar at the top. After clicking that row, PgDown selected item20e.txt in the same 60-file filtered list.

- Affected Workflow and User Impact:

  A keyboard user cannot page through filtered results while typing in the filter field; they must switch focus to the file list.

- Reproducibility:
  Consistently reproducible

### BUG-007: Search result pane keeps a moved file until a later refresh

- Environment and Preconditions:

  Use the shared GTK2 desktop. Create alpha.txt and beta.txt in a source directory and leave the opposite destination directory empty. Find *.txt and feed the results to the Search result pane. Verified on the fixed-pin GTK2/Xorg desktop (desktop end-to-end). This establishes the behavior on GTK2.

- Steps to Reproduce:

  1. Select alpha.txt in the Search result pane, press F6, and accept the destination in the opposite panel.
  2. Inspect the source and destination directories and the Search result pane.
  3. Select beta.txt in the same result pane, press F8, confirm deletion, and inspect the pane again as a refresh control.

- Expected Behavior:

  After alpha.txt moves successfully, its row disappears from Search result because the source path no longer exists.

- Basis for Expected Behavior:

  Issue #3116 explicitly expects Move To to remove the moved item from this virtual pane; F8 on the same pane demonstrates that file operations can update it.

- Actual Behavior:

  F6 moved alpha.txt into the destination and removed it from the source, but Search result still displayed alpha.txt. After F8 deleted beta.txt, the pane refreshed to no file rows.

- Affected Workflow and User Impact:

  A user can act on an obsolete search result and must manually refresh before trusting the list.

- Reproducibility:
  Consistently reproducible

### BUG-008: Image viewer cannot advance through multiple Find results

- Environment and Preconditions:

  Use the shared GTK2 desktop and a directory containing three valid 160x120 images: blue.png, green.png, and red.png. Find files with mask *.png from that directory; the Results tab lists all three. Verified on the fixed-pin GTK2/Xorg desktop (desktop end-to-end). N was checked. The original issue used Qt5, while this result is on the fixed GTK2 build.

- Steps to Reproduce:

  1. In Find Results, select blue.png and click View; press N in the image viewer.
  2. Close the viewer and Find dialog. In the ordinary file panel, select the same blue.png and press F3; press N as a control.

- Expected Behavior:

  N advances from blue.png to another image among the three found files, as it does when the same image is opened from the file panel.

- Basis for Expected Behavior:

  The viewer's next-image navigation works for these three files from the normal directory, and Find Results visibly contains all three. Issue #2985 describes the same workflow.

- Actual Behavior:

  The Find-launched viewer showed blue.png with counter 1/1 and stayed on blue.png after N. The ordinary-panel viewer changed to green.png with counter 2/3 after the same N key.

- Affected Workflow and User Impact:

  Users inspecting multiple image search hits must open each result separately instead of browsing with the viewer's next-image command.

- Reproducibility:
  Consistently reproducible

### BUG-009: Moving a directory produces no entry in the enabled operation log

- Environment and Preconditions:

  Use the shared fixed GTK2 build. In Configuration > Options > Log, enable Create a log file at /home/qa/output/verification/round26/fileops.log, Copy/Move/Create link/symlink, Create/Delete directories, and Log successful operations. Create a source directory containing fileB.txt and dirA/sub/nested.txt, and an empty destination directory in the opposite panel. Verified on the fixed-pin GTK2/Xorg desktop (desktop end-to-end). The source report used Windows; this result is for the pinned Linux GTK2 build and the tested F6 move only.

- Steps to Reproduce:

  1. Select fileB.txt and press F6; accept the destination and Start. Read the operation log as a normal control.
  2. Select dirA and press F6; accept the destination and Start. Inspect both directories and read the same log file again.

- Expected Behavior:

  Both successful moves are recorded in the operation log, including the move of dirA.

- Basis for Expected Behavior:

  The enabled Log options explicitly include Copy/Move/Create link/symlink, Create/Delete directories, and successful operations. The same F6 action on fileB.txt wrote a Move file line to this log.

- Actual Behavior:

  fileB.txt moved to dst and produced a Done: Move file entry. dirA/sub/nested.txt also moved to dst, leaving src empty, but the log remained 142 bytes with only the file move entry; no directory move was recorded.

- Affected Workflow and User Impact:

  An enabled operation log omits successful directory relocations, leaving an incomplete audit trail for file management work.

- Reproducibility:
  Consistently reproducible

### BUG-010: Viewer ignores the configured CP1250 default for short text files

- Environment and Preconditions:

  Use the shared pinned GTK2 desktop. Set <DefaultTextEncoding>cp1250</DefaultTextEncoding> in doublecmd.xml and start Double Commander. In one folder create CP1250 short.txt with bytes ec 9a, long.txt with bytes ec 9a e8 f8 9e, and multiline.txt with bytes ec 0a 9a. Verified on the fixed-pin GTK2/Xorg desktop (desktop end-to-end). This check establishes the fixed Linux GTK2 viewer behavior, not every encoding or file size threshold.

- Steps to Reproduce:

  1. Select short.txt and press F3. Read the text and Encoding status; close and repeat the same action.
  2. Open long.txt and multiline.txt with F3 under the same configuration. For short.txt and multiline.txt, choose Encoding > CP1250 manually as a control.

- Expected Behavior:

  The configured CP1250 default renders short.txt as ěš, long.txt as ěščřž, and multiline.txt as ě followed by š on the next line.

- Basis for Expected Behavior:

  The active XML specifies CP1250 as DefaultTextEncoding. The five-byte file works under that setting, and manually choosing CP1250 renders the exact same short-file bytes correctly.

- Actual Behavior:

  Opening short.txt with F3 showed ? and Encoding: UTF-8. Multiline.txt also showed two question marks and UTF-8. Long.txt showed ěščřž and CP1250. Manually choosing CP1250 restored the expected text in both short files.

- Affected Workflow and User Impact:

  A user viewing short CP1250 files sees corrupted text and must correct the encoding for each file despite the saved default.

- Reproducibility:
  Consistently reproducible

### BUG-011: Keypad Home and End cannot extend a selection in the F4 editor

- Environment and Preconditions:

  Use Double Commander 1.3.0~1 from pinned commit 9c6ba82b55005ef32f54080bd7f7173a69651aba on the Linux GTK2 desktop with Num Lock off. Create a UTF-8 text file containing exactly 0123456789ABCDEFGHIJ and LF, then open it with F4. Verified on the fixed-pin GTK2/Xorg desktop (desktop end-to-end). The result covers the observed Linux X11 keymap with Num Lock off. The source issue comments could not be fetched (HTTP 403).

- Steps to Reproduce:

  1. Place the caret at column 12 by pressing Ctrl+Home, then Right eleven times. Press Shift+Home and observe the selection. Reset to column 12 in the same way and press Shift+KP_Home.
  2. Reset again to column 12. Press Shift+End and observe the selection. Reset again and press Shift+KP_End.

- Expected Behavior:

  From column 12, either Home key with Shift should select 0123456789A, and either End key with Shift should select BCDEFGHIJ.

- Basis for Expected Behavior:

  The ordinary Home and End keys perform those text-selection operations in the same editor, file and caret position. The extended keyboard keypad has Home/End keysyms with Num Lock off, and the source issue specifically reports the discrepancy on GTK2.

- Actual Behavior:

  Shift+Home selected 0123456789A and Shift+End selected BCDEFGHIJ. Shift+KP_Home and Shift+KP_End both left the caret at column 12 with no highlighted text. The fixture SHA-256 remained unchanged.

- Affected Workflow and User Impact:

  A user editing text with an extended keyboard cannot select part of a line using the keypad navigation keys, interrupting a normal edit workflow.

- Reproducibility:
  Consistently reproducible

### BUG-012: Spaces in a 7z password change the archive name, truncate the password and include an unselected file

- Environment and Preconditions:

  Double Commander 1.3.0~1 from pinned commit 9c6ba82b55005ef32f54080bd7f7173a69651aba on Linux GTK2. The external MultiArc 7z packer uses installed 7zz 21.07. In one directory create file1.txt (13 bytes), file2.txt (13 bytes) and word3 (18 bytes); select only file1.txt and file2.txt. Verified on the fixed-pin GTK2/Xorg desktop (desktop end-to-end). Verified with the configured external 7z/7zz packer and this synthetic fixture.

- Steps to Reproduce:

  1. Open Files > Pack Files, choose the external 7z packer, check Encrypt, and request test5.7z in that directory.
  2. Enter and verify the password word1 word2 word3; finish the operation. Inspect the generated archive name, members and password using 7zz.
  3. With the same two files selected, repeat the GUI workflow with requested name control.7z and the single-word password word1.

- Expected Behavior:

  The target operation creates test5.7z, protected by the full three-word password and containing only the two selected files.

- Basis for Expected Behavior:

  The Pack Files dialog accepts a requested archive name and password separately, and the panel selection identifies the two files to pack. The same GUI and 7z packer with a one-word password creates control.7z containing precisely those files. The source issue explicitly documents this three-word trigger.

- Actual Behavior:

  The GUI reported "Pack to file test5.7z - Exit status: 256"; test5.7z was absent. It created word2.7z containing file1.txt, file2.txt and the unselected word3. 7zz successfully tested this encrypted archive with word1, while the full three-word password produced three data errors. The one-word control created control.7z with only file1.txt and file2.txt and no error.

- Affected Workflow and User Impact:

  An unselected readable file can be included in an encrypted archive, and the user may share an archive protected only by the first password word under an unintended filename.

- Reproducibility:
  Consistently reproducible

### BUG-013: A comment for a quoted filename is lost from its file and appears on another file

- Environment and Preconditions:

  Double Commander 1.3.0~1 from pinned commit 9c6ba82b55005ef32f54080bd7f7173a69651aba on Linux GTK2, with file comments enabled. In one directory create empty files named `aaa`, `aaa" "ccc.txt`, and `aaa bbb ccc.txt`. Verified on the fixed-pin GTK2/Xorg desktop (desktop end-to-end). The issue's sole comment notes that descript.ion is a legacy format. This report claims the observed GUI misassociation for one valid Linux filename, not general support for every filename or format compatibility.

- Steps to Reproduce:

  1. Select `aaa" "ccc.txt`, open File/Folder comment with Ctrl+Z, enter `quoted-target-38`, and save with F2.
  2. Refresh the panel, reopen the quoted filename's comment, then open the comment for `aaa`.
  3. As a control, save `space-control-38` for `aaa bbb ccc.txt`, refresh, and reopen its comment. Inspect the resulting `descript.ion` bytes.

- Expected Behavior:

  The quoted filename retains its own comment after reopening; the distinct `aaa` file does not acquire that comment.

- Basis for Expected Behavior:

  The comment dialog identifies the selected full path, and saving a file comment should associate it with that selected filename. The same feature retains the comment for a space-containing filename without quotes. The source issue reports wrong-file assignment with this exact filename class.

- Actual Behavior:

  The quoted filename's comment is empty on reopening. The separate `aaa` file shows `"ccc.txt" quoted-target-38`. The generated `descript.ion` stores `"aaa" "ccc.txt" quoted-target-38`; the space-only control stores `"aaa bbb ccc.txt" space-control-38` and reopens correctly.

- Affected Workflow and User Impact:

  File comments can silently disappear from the selected file and be shown for an unrelated file, causing metadata loss and misidentification.

- Reproducibility:
  Consistently reproducible

### BUG-014: Duplicate-group leave-one selection counts six files while marking only three

- Environment and Preconditions:

  Double Commander 1.3.0~1 from pinned commit 9c6ba82b55005ef32f54080bd7f7173a69651aba on Linux GTK2. Create six regular text files as three distinct equal-content pairs: pair-1-a.txt/b.txt (6 bytes each), pair-2-a.txt/b.txt (7 bytes each), and pair-3-a.txt/b.txt (7 bytes each). Exact fixture bytes are in round44-3169-fixture.tar.gz. In Commands > Search, use Advanced > Find duplicate files with same content, Start, then Feed to listbox. The Search result pane must show all six files in groups 1, 2 and 3. Verified on the fixed-pin GTK2/Xorg desktop (desktop end-to-end). The source report used Windows revision 13586; this report claims the observed fixed revision 13585 Linux GTK2 behavior. The control uses a narrower filename mask to mark the same three rows without the leave-one branch.

- Steps to Reproduce:

  1. In the Search result pane, clear all marks. Use Mark > Select a Group with mask *-b.txt and Leave at least one file in each group unselected OFF; note the marked rows and status count.
  2. Clear all marks again. Use Mark > Select a Group with mask *.txt and Leave at least one file in each group unselected ON; note the marked rows and status count.

- Expected Behavior:

  The leave-one command marks one member of each duplicate pair and reports three selected files and 20 selected bytes out of six files and 40 bytes.

- Basis for Expected Behavior:

  The option explicitly leaves at least one file in each group unselected. The same Search result pane correctly counts the identical three marked -b rows as files: 3 of 6, Selected: 20 of 40 when selected with the leave-one checkbox off.

- Actual Behavior:

  The leave-one target marks only pair-2-b.txt, pair-1-b.txt and pair-3-b.txt red, yet its status reads files: 6 of 6 and Selected: 40 of 40. The normal control shows those same three red rows with files: 3 of 6 and Selected: 20 of 40.

- Affected Workflow and User Impact:

  The status bar overstates how many duplicate files and bytes are selected, making it unreliable before a bulk copy or deletion.

- Reproducibility:
  Consistently reproducible

### BUG-015: Quick Filter changes its status label to Search after Down navigation while filtering stays active

- Environment and Preconditions:

  Double Commander 1.3.0~1 from pinned commit 9c6ba82b55005ef32f54080bd7f7173a69651aba on Linux GTK2. In one directory create WORK (containing an 8-byte item.txt), symlinks Work and work pointing to WORK, and a zero-byte other.txt. All four entries are visible before filtering; exact fixture is in round46-fixture.tar. Verified on the fixed-pin GTK2/Xorg desktop (desktop end-to-end). The source issue used Linux Qt5; this report claims only the independently observed fixed GTK2 behavior. The fault is the mode label, not the filter predicate or Down cursor movement.

- Steps to Reproduce:

  1. Focus that directory in a file pane. Press Ctrl+F to open Quick Filter and enter wo. Observe that other.txt disappears and the status reads FILTER: wo.
  2. With the Quick Filter field still active, press Down once. Observe the selected row and the status label. Click a visible row and observe whether the label recovers.
  3. For comparison, close Quick Filter and press Ctrl+S to Quick Search for wo in the same directory; note that other.txt remains visible while SEARCH: wo is displayed.

- Expected Behavior:

  Quick Filter should remain labeled FILTER: wo while it is still hiding nonmatching entries; cursor navigation should not relabel it as Search.

- Basis for Expected Behavior:

  The Ctrl+F filter initially labels itself FILTER: wo and hides other.txt. The separate Ctrl+S Quick Search labels itself SEARCH: wo and leaves other.txt visible in the same pane.

- Actual Behavior:

  Pressing Down moved the highlighted row, but changed the status to SEARCH: wo while other.txt remained hidden and the Quick Filter field still contained wo. Clicking a visible row left the wrong Search label displayed.

- Affected Workflow and User Impact:

  A user is told the pane is in Search while it is still hiding files by filter, which can mislead subsequent file selection or navigation.

- Reproducibility:
  Consistently reproducible

### BUG-016: Ctrl+End needs three presses to reach the end of a long wrapped line in the text viewer

- Environment and Preconditions:

  Double Commander 1.3.0~1 from pinned commit 9c6ba82b55005ef32f54080bd7f7173a69651aba on Linux GTK2. Download issue #2009's new.zip attachment (SHA256 8e29d56205bbc7c6baf87df64e9c9c2562124b2857965e933cc521ca6db96b80), extract its 1,801,824-byte new.cuda-pic, and enable View > Wrap text in the F3 viewer. Verified on the fixed-pin GTK2/Xorg desktop (desktop end-to-end). Verified on the pinned Linux GTK2 viewer with this attached file and window size; other files and window sizes are not claimed.

- Steps to Reproduce:

  1. Open new.cuda-pic with F3, verify Wrap text is checked in View, and press Ctrl+Home.
  2. Press Ctrl+End once and inspect whether the final `]` is visible. Press it a second and third time, inspecting after each press.
  3. As a normal control, open a separate 100-line UTF-8 text file ending in `line 100 END` and press Ctrl+End once.

- Expected Behavior:

  One Ctrl+End press from the top of the wrapped attachment reveals its final closing square bracket.

- Basis for Expected Behavior:

  Ctrl+End is the viewer's Go to file end command; the original issue supplies this exact file and wrap setting. The 100-line control reaches its final line with one press in the same viewer.

- Actual Behavior:

  On the fixed GTK2 build, the first Ctrl+End remained above the final closing brace and `]`; the second showed the closing brace but still omitted `]`; the third revealed `]`. In the 100-line control, the first press showed `line 100 END`.

- Affected Workflow and User Impact:

  A user seeking the end of a large wrapped text file can overlook the last content and mistakenly treat an incomplete view as the file end.

- Reproducibility:
  Consistently reproducible

### BUG-017: Refreshing a pane resets the mouse range anchor and selects files before the clicked start

- Environment and Preconditions:

  Double Commander 1.3.0~1 from pinned commit 9c6ba82b55005ef32f54080bd7f7173a69651aba on Linux GTK2. In one folder create ten 8-byte files named file01.txt through file10.txt. Keep Mouse > Selection by mouse > Left button enabled and begin with no files marked. Verified on the fixed-pin GTK2/Xorg desktop (desktop end-to-end). The source issue used macOS; this report claims the independently reproduced fixed Linux GTK2 behavior. No bulk delete or move was performed.

- Steps to Reproduce:

  1. Click file04.txt, then Shift-click file06.txt without refreshing. Observe the three marked names as the control.
  2. Use Mark > Unselect All, click file04.txt, and press Ctrl+R to refresh. Confirm 0 of 10 files are marked and file04.txt remains highlighted.
  3. Shift-click file06.txt and inspect marked names and count; repeat the refreshed sequence after clearing the marks.

- Expected Behavior:

  Both sequences mark only file04.txt, file05.txt and file06.txt; refreshing should preserve the range start at file04.txt.

- Basis for Expected Behavior:

  The no-refresh control in the same file pane marks exactly the contiguous file04-file06 range. Ctrl+R refreshes the listing and should not move the user's visible starting row to file01.

- Actual Behavior:

  The control marked 3 of 10: file04.txt through file06.txt. After Ctrl+R, Shift-clicking file06.txt marked 6 of 10: file01.txt through file06.txt. The same over-selection occurred on a repeat. The post-refresh pre-click screenshot showed 0 of 10 marked and file04.txt highlighted.

- Affected Workflow and User Impact:

  After a refresh, a bulk operation can affect three unintended earlier files in this fixture.

- Reproducibility:
  Consistently reproducible

### BUG-018: Wrapped text viewer inserts empty display rows before indented long lines

- Environment and Preconditions:

  Double Commander 1.3.0~1 from pinned commit 9c6ba82b55005ef32f54080bd7f7173a69651aba on Linux GTK2/Xorg at 1920x1080. Use the original 722-byte v.txt attachment from issue #2344 (SHA-256 fe6195c3b8bb9e008f2ea797f488e1002accb682420b66ce6ee0153a9cfdbc02): it has three lines with 9, 5 and 157 leading spaces. F3 viewer is in Show as Text with Wrap text checked; its window is about 850 pixels wide. Verified on the fixed-pin GTK2/Xorg desktop (desktop end-to-end). This report concerns visual wrapping only; it does not claim that the file bytes or line endings change. The unrelated comment in the frozen source does not establish an intentional viewer contract.

- Steps to Reproduce:

  1. Open the original v.txt with F3 and inspect where the visible characters start on each wrapped source line.
  2. Confirm View > Wrap text is checked.
  3. Create v-control.txt by removing only leading spaces from each source line. Open it with F3 in the same viewer size and setting; compare the visual rows. Reopen v.txt to repeat the target.

- Expected Behavior:

  Indentation should remain associated with its nonempty line. In this window, the letters after the leading spaces should not be pushed below an empty display row when they fit on a line.

- Basis for Expected Behavior:

  The source file contains exactly three nonempty lines and no blank lines. The no-indent control keeps all non-space characters and renders its lines continuously in the same viewer.

- Actual Behavior:

  The original attachment shows empty wrapped display rows before the first visible letters of its source lines, most obvious before the third line's w characters. Removing only the 171 leading spaces eliminates those empty rows. Reopening the original reproduces the layout.

- Affected Workflow and User Impact:

  Long indented text becomes visually fragmented; readers can mistake inserted display gaps for actual blank lines.

- Reproducibility:
  Consistently reproducible

### BUG-019: Multi-Rename inserts a second generated name segment before the existing mask

- Environment and Preconditions:

  Double Commander 1.3.0~1 from pinned commit 9c6ba82b55005ef32f54080bd7f7173a69651aba on Linux GTK2/Xorg. Select one local file named something_251126.txt. Open Multi-Rename Tool (Ctrl+M), Reset All, then clear the File Name mask. Keep Extension [E]. Verified on the fixed-pin GTK2/Xorg desktop (desktop end-to-end). The source example uses longer fragment ranges; this test uses [N1:2] and [N4:6] to isolate the same insertion order.

- Steps to Reproduce:

  1. Click the File Name ... button, choose Name > [Nxy] Characters from position x to y, select the first two characters of something_251126, and confirm. The mask becomes [N1:2].
  2. Click the File Name mask and press End. Confirm the caret is after [N1:2].
  3. Use the same ... > Name > [Nxy] dialog to select characters 4-6 and confirm; inspect the mask and New File Name preview. Repeat this generated sequence after Reset All.
  4. As a control, type [N1:2][N4:6] directly into the same field and inspect the preview.

- Expected Behavior:

  The second segment is inserted at the caret, producing [N1:2][N4:6] and the preview soeth.txt.

- Basis for Expected Behavior:

  The user placed the caret after the first segment, and the same GUI evaluates the intended manually typed mask to soeth.txt. The source discussion explicitly describes composing multiple name fragments in this order.

- Actual Behavior:

  The dialog displays Result: [N4:6], but confirming prepends it: [N4:6][N1:2]. The preview becomes ethso.txt. A repeated generated sequence gives the same reversed mask and preview; the manual-order control gives soeth.txt.

- Affected Workflow and User Impact:

  Users assembling masks through the menu can prepare a batch rename with filename fragments in the wrong order.

- Reproducibility:
  Consistently reproducible

### BUG-020: Quick Filter Enter leaves panel-switching Tab inactive after a locked tab opens a directory

- Environment and Preconditions:

  Double Commander 1.3.0~1 from pinned commit 9c6ba82b55005ef32f54080bd7f7173a69651aba on Linux GTK2/Xorg. In the right panel, show /home/qa/output/check111/round55-3055 with its contents subdirectory. Keep only one right-panel tab and set Tabs > Tab Options > Locked with Directories Opened in New Tabs. Verified on the fixed-pin GTK2/Xorg desktop (desktop end-to-end). The source was reported on Windows; this report claims the reproduced Linux GTK2 behavior.

- Steps to Reproduce:

  1. Click the right file list, press Ctrl+F and type contents in Quick Filter.
  2. Press Enter to enter the matching directory; confirm that contents opens in a new tab.
  3. Press Tab once and inspect which panel is active.
  4. Close the new tab and repeat. For a normal control, click the right file list and press Tab.

- Expected Behavior:

  Tab switches active focus to the left file panel after the new directory tab opens, as it does from a normally focused right file list.

- Basis for Expected Behavior:

  Tab is the panel-switch shortcut in this build, demonstrated by the same-session control. The source's exact one-locked-tab workflow expects file-panel shortcuts to remain usable after Enter.

- Actual Behavior:

  Enter opens the contents tab, but Tab leaves the right panel active. The behavior repeated after resetting to the sole locked tab. Clicking the right list then pressing Tab switches to the left panel.

- Affected Workflow and User Impact:

  Users navigating filtered folders from locked tabs cannot continue switching panels by keyboard until they restore file-list focus.

- Reproducibility:
  Consistently reproducible

### BUG-021: Default editor highlighter treats .bashrc and .profile as plain text

- Environment and Preconditions:

  Double Commander 1.3.0~1 from pinned commit 9c6ba82b55005ef32f54080bd7f7173a69651aba on Linux GTK2/Xorg. Use the built-in F4 editor with default highlighter mappings. In one local folder create byte-identical 48-byte files control.sh, .bashrc and .profile containing `if [ -n "$HOME" ]; then`, `echo "shell-ready"`, and `fi`, with no shebang. Enable Show Hidden/System Files. Verified on the fixed-pin GTK2/Xorg desktop (desktop end-to-end). This report concerns default highlighter selection in the built-in editor.

- Steps to Reproduce:

  1. Open control.sh with F4 and note the syntax colors and bottom-right highlighter name.
  2. Close it and open .bashrc, then .profile with F4; compare the same lines and highlighter names.
  3. In .profile, select Syntax highlight > UNIX Shell Script manually and compare the rendering again.

- Expected Behavior:

  Common shell startup filenames .bashrc and .profile receive the UNIX Shell Script highlighter by default, matching the identical .sh control.

- Basis for Expected Behavior:

  All three files contain identical shell syntax and hashes. The source specifically identifies .bashrc and .profile as missing defaults in Editor > Highlighters > UNIX Shell Script; manual selection verifies that this highlighter handles their content.

- Actual Behavior:

  control.sh defaults to UNIX Shell Script with colored shell keywords and strings. .bashrc and .profile both default to Plain text with uncolored shell tokens. Choosing UNIX Shell Script manually colors .profile correctly.

- Affected Workflow and User Impact:

  Editing common shell startup files in the built-in editor loses syntax cues unless the user manually changes the highlighter.

- Reproducibility:
  Consistently reproducible

### BUG-022: Insert file path selects the entire focused command line

- Environment and Preconditions:

  Double Commander 1.3.0~1 from pinned commit 9c6ba82b55005ef32f54080bd7f7173a69651aba on Linux GTK2/Xorg. In the left file panel, select `/home/qa/output/check111/round61-highlighter/control.sh`; show the bottom command line. Verified on the fixed-pin GTK2/Xorg desktop (desktop end-to-end). The source reporter used Linux Qt5; this report is based on the pinned Linux GTK2 build.

- Steps to Reproduce:

  1. Press Shift+F2 to focus the command line, then type `echo ` with the caret at the end.
  2. Press Ctrl+Shift+Enter to insert the selected file's full path; observe the command-line selection before typing anything else.
  3. Clear the command line, click the same file in the file panel to move focus there, and press Ctrl+Shift+Enter as a control.

- Expected Behavior:

  The shortcut appends the file path at the caret and leaves the command line ready for further typing, regardless of whether focus started in the command line or file panel.

- Basis for Expected Behavior:

  The same shortcut with file-panel focus inserts the selected file path without selecting the whole line. The source issue also describes this as the working control.

- Actual Behavior:

  With command-line focus, the path is appended but the entire `echo /home/qa/output/check111/round61-highlighter/control.sh` line becomes selected. With file-panel focus, the path is inserted without selecting the whole line.

- Affected Workflow and User Impact:

  Typing the next argument can replace the entire prepared command; users must first move the caret with End or Right.

- Reproducibility:
  Consistently reproducible

### BUG-023: Mark menu omits the active Invert Selection shortcut

- Environment and Preconditions:

  Double Commander 1.3.0~1 from pinned commit 9c6ba82b55005ef32f54080bd7f7173a69651aba on Linux GTK2/Xorg. Open a directory containing five regular files, with none marked. Use a numeric keypad Multiply key (or send KP_Multiply). Verified on the fixed-pin GTK2/Xorg desktop (desktop end-to-end). The source reporter used Windows; this report documents the pinned Linux GTK2 menu. The reversal by a second keypress was performed but only the first keypress was screenshot-archived.

- Steps to Reproduce:

  1. Open the Mark menu and inspect the shortcut column beside Invert Selection.
  2. In the same menu, note that Copy Filename(s) with Full Path displays Ctrl+Shift+C.
  3. Close the menu, focus the file list, and press numeric keypad Multiply; observe the marked-file count.

- Expected Behavior:

  Mark > Invert Selection shows its active Num* shortcut in the menu, consistent with other shortcut-bearing Mark commands.

- Basis for Expected Behavior:

  KP_Multiply actually invokes Invert Selection on the fixed build, changing zero of five files to five of five; the same menu renders another command's shortcut normally. The source report names cm_MarkInvert/Num*.

- Actual Behavior:

  The Invert Selection row has no shortcut text, although KP_Multiply inverts the selection. The neighboring Copy Filename(s) with Full Path row shows Ctrl+Shift+C.

- Affected Workflow and User Impact:

  The menu hides a working shortcut from users who are trying to discover keyboard selection commands.

- Reproducibility:
  Consistently reproducible

### BUG-024: Options search omits Quick search/filter despite a matching setting

- Environment and Preconditions:

  Double Commander 1.3.0~1 from pinned commit 9c6ba82b55005ef32f54080bd7f7173a69651aba on Linux GTK2/Xorg. Open Configuration > Options. Leave the Options tree filter empty initially. Verified on the fixed-pin GTK2/Xorg desktop (desktop end-to-end). The source reporter used Linux Qt5; this report documents the pinned Linux GTK2 build. This report concerns discoverability in Options, not the operation of Quick Filter in file panels.

- Steps to Reproduce:

  1. Select Quick search/filter in the unfiltered Options tree and confirm the visible checkbox Hide filter panel when not focused.
  2. Type `filter` into the Options tree filter box and inspect the remaining pages.
  3. Select File search, which remains in the results, and note its When launching file search, clear file mask filter option.

- Expected Behavior:

  Searching the visible word `filter` includes Quick search/filter because that page contains a setting with the word in its label.

- Basis for Expected Behavior:

  The same Options search includes File search under the identical query because a setting on that page contains file mask filter. The omitted Quick search/filter page visibly contains Hide filter panel when not focused when unfiltered.

- Actual Behavior:

  The filtered tree contains File search but omits Quick search/filter, so the matching Hide filter panel setting cannot be found with `filter`.

- Affected Workflow and User Impact:

  Users looking for filter panel settings by the natural keyword cannot discover the relevant Options page.

- Reproducibility:
  Consistently reproducible

### BUG-025: Ctrl+click cannot remove a selected synchronization result

- Environment and Preconditions:

  Double Commander 1.3.0~1 from pinned commit 9c6ba82b55005ef32f54080bd7f7173a69651aba on Linux GTK2/Xorg. Use two different local folders with at least two files in the left folder, open Commands > Synchronize dirs, and press Compare so the result list has several rows. Do not run Synchronize. Verified on the fixed-pin GTK2/Xorg desktop (desktop end-to-end). The source reporter used Windows; this report documents the pinned Linux GTK2 result list. The test covers list selection only, not whether Synchronize honors the selected subset.

- Steps to Reproduce:

  1. Hold Ctrl and click two result rows, such as .bashrc and .profile, to select both.
  2. Still holding Ctrl, click the already-selected .bashrc row again and inspect the selected rows.
  3. As a control, plain-click another row to make it the sole selection; Ctrl+click that same row once more.

- Expected Behavior:

  Ctrl+click toggles the clicked result row, removing an already-selected row while leaving other selections intact.

- Basis for Expected Behavior:

  The result list accepts Ctrl+click to add rows, and plain click can clear and replace a selection. Standard multiselection and the source issue both require the same modifier click to remove a row selected by mistake.

- Actual Behavior:

  A Ctrl+click on selected .bashrc leaves both .bashrc and .profile highlighted. It also leaves a sole selected control.sh highlighted. Plain-clicking another row works, but requires replacing the selection.

- Affected Workflow and User Impact:

  Selecting the wrong file for a synchronization subset cannot be corrected in place with the expected toggle action.

- Reproducibility:
  Consistently reproducible

### BUG-026: The Actions context submenu ignores its A mnemonic

- Environment and Preconditions:

  Double Commander 1.3.0~1 from pinned commit 9c6ba82b55005ef32f54080bd7f7173a69651aba on Linux GTK2/Xorg. Focus a regular file in a local file panel. Verified on the fixed-pin GTK2/Xorg desktop (desktop end-to-end). The source reported Qt5; this report covers the pinned GTK2 menu and does not assert the reporter's translation-workaround mechanism.

- Steps to Reproduce:

  1. Press Shift+F10 to open the selected file's context menu.
  2. Press A and inspect whether the Actions submenu opens.
  3. In the still-open menu press Down twice and Right as a control.

- Expected Behavior:

  Pressing A while the context menu is open enters the Actions submenu.

- Basis for Expected Behavior:

  The source issue documents Actions as the intended context-menu mnemonic target; the pinned menu shows an Actions row that is reachable by keyboard arrows.

- Actual Behavior:

  Pressing A leaves the context menu unchanged. Down twice and Right opens Actions and shows View and Edit.

- Affected Workflow and User Impact:

  Keyboard-only navigation to file actions takes multiple arrow presses instead of the expected mnemonic.

- Reproducibility:
  Consistently reproducible

### BUG-027: Copy destination tabs disappear beyond the dialog width

- Environment and Preconditions:

  Double Commander 1.3.0~1 from pinned commit 9c6ba82b55005ef32f54080bd7f7173a69651aba on Linux GTK2/Xorg. In Options > File operations, enable Show tab select panel in copy/move dialog. Open at least ten right-panel folder tabs with long names such as destination-01-long-name through destination-10-long-name; place a regular file in the left panel. Verified on the fixed-pin GTK2/Xorg desktop (desktop end-to-end). The source reporter used Windows; this report documents the pinned Linux GTK2 dialog. Keyboard shortcuts for hidden tabs were not evaluated; the observed defect is the missing visible access and clipped labels.

- Steps to Reproduce:

  1. Focus the left-panel file and press F5 Copy while the right panel contains the ten long destination tabs.
  2. Inspect the copy dialog's destination-tab row at its default width and note which tab labels are visible.
  3. Widen the same dialog to roughly 1200 pixels and inspect the row again, without starting the copy.

- Expected Behavior:

  All destination tabs are discoverable and selectable in the copy dialog, through wrapping, scrolling, or a visible overflow control.

- Basis for Expected Behavior:

  The option explicitly offers a tab selection panel in the copy dialog. Every open target tab should remain discoverable there, and the enlarged dialog provides a direct control showing more of the same tabs.

- Actual Behavior:

  At the default width the row shows only the first four destinations and clips the fourth label; no tab-row scrollbar or overflow arrow is visible. At 1200 pixels it shows seven and clips the seventh, leaving the later tabs hidden. The path field still names destination-10-long-name.

- Affected Workflow and User Impact:

  A user with many destination tabs cannot inspect or click later destinations in the copy dialog without repeatedly widening it; the current target tab may be invisible.

- Reproducibility:
  Consistently reproducible

### BUG-028: Title-case batch rename capitalizes the letter after an apostrophe in a contraction

- Environment and Preconditions:

  Double Commander 1.3.0~1 from pinned commit 9c6ba82b55005ef32f54080bd7f7173a69651aba on Linux GTK2/Xorg. Create two empty local files named there's my apple.txt and there-is my apple.txt; select both in one panel. The case mode must be the File Name setting, not the extension setting. Verified on the fixed-pin GTK2/Xorg desktop (desktop end-to-end). Only the ASCII apostrophe contraction is a positive here. The source's separate curved-quote example did not reproduce its stated result on this build and is not claimed as another bug.

- Steps to Reproduce:

  1. Press Ctrl+M to open Multi-Rename Tool and click Reset All. Set File Name mask to [N] and leave Extension at [E].
  2. Set File Name case to First Char Of Every Word Uppercase and compare the two preview rows.
  3. Click Rename and list the actual directory entries to confirm the committed names.

- Expected Behavior:

  The contraction remains a word: There's My Apple.txt. The hyphen control becomes There-Is My Apple.txt.

- Basis for Expected Behavior:

  The source issue gives the exact desired contraction result There's My Apple.txt and notes that hyphenated names work. An apostrophe inside there's does not start a new word; the same batch's hyphen control confirms that the selected case mode is applied.

- Actual Behavior:

  The preview and committed disk filename are There'S My Apple.txt: the s after the apostrophe is incorrectly capitalized. The hyphen control becomes There-Is My Apple.txt.

- Affected Workflow and User Impact:

  Batch title casing can produce unintended capitalization in ordinary contractions, requiring manual repair of renamed files.

- Reproducibility:
  Consistently reproducible

### BUG-029: Unpack and execute loses the folder path of a nested ZIP file in Flat View

- Environment and Preconditions:

  Double Commander 1.3.0~1 from pinned commit 9c6ba82b55005ef32f54080bd7f7173a69651aba on Ubuntu 22.04 GTK2/Xorg. The ZIP WCX backend is the Ubuntu doublecmd-plugins 1.0.5-1 binary. Use the attached test.zip with folder/test/inside.txt and root.txt. The optional ZIP WCX backend is separately versioned; its fixed binary ships with the task package.

- Steps to Reproduce:

  1. Open test.zip in a Double Commander panel and press Ctrl+B to enable Flat View. Confirm that inside.txt and root.txt appear together.
  2. Select inside.txt (the nested folder/test entry), press Enter, and click Unpack and execute in Properties of packed file.
  3. Record the error and inspect the extracted temporary directory. Close the error and wait dialog; repeat Unpack and execute for root.txt as a normal control.

- Expected Behavior:

  Unpack and execute opens the selected file from its actual extracted path, including folder/test for inside.txt.

- Basis for Expected Behavior:

  The dialog names the selected archive entry as /folder/test/inside.txt. The WCX backend extracts it at that relative path, and the same command successfully opens root.txt when its archive path has no subdirectories.

- Actual Behavior:

  Double Commander reports File /tmp/_dc/888231842.tmp/inside.txt not found, while the 48-byte file exists at /tmp/_dc/888231842.tmp/folder/test/inside.txt. The root.txt control extracts to /tmp/_dc/1506721262.tmp/root.txt and opens normally in gedit.

- Affected Workflow and User Impact:

  Opening a nested archived file from Flat View fails even though extraction succeeds; users must navigate into the archive's directory hierarchy or extract manually.

- Reproducibility:
  Consistently reproducible
