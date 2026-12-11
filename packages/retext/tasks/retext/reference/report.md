# Bug QA Report

## Basic Information

- Software Under Test: ReText
- Software Version: 8.1.0; fixed source commit 171426dcbcbdbaca7b9ef406b77ebcd2fbd9e2e1
- Shared Test Environment: Ubuntu 22.04.3 LTS, Xorg 1920 x 1080, en_US.UTF-8; fixed ReText 8.1.0 at 171426dcbcbdbaca7b9ef406b77ebcd2fbd9e2e1; PyQt 6.12.1, Qt 6.12.0, Markups 4.1.1. Checks used the installed GUI or its real Qt components; Some component checks dispatched a widget signal or supplied a file-dialog response; each report discloses its scope.

## Bug List

### BUG-001: Opening a&b.md renders its tab as ab with b underlined

- Environment and Preconditions:
  A disposable a&b.md file containing 'ampersand fixture' and an ab.md control file were opened in the installed ReText tab widget on the Xorg desktop. The route was a real GUI-component check, not a full manual desktop sequence.

- Steps to Reproduce:
  1. Open a&b.md through ReTextWindow.openFileWrapper and inspect the rendered tab and its tabText value.
  2. Open ab.md through the same function as a normal filename control and inspect both visible tabs.

- Expected Behavior:
  The tab should visibly retain the literal ampersand, displaying a&b as the filename stem without making b a mnemonic. ReText normally omits the .md extension in tab labels.

- Basis for Expected Behavior:
  The source issue reports the underline after '&'; its repair message explicitly calls for escaping ampersands in tab titles. A tab label representing a filename must distinguish a&b.md from ab.md.

- Actual Behavior:
  The file opened and tabText returned 'a&b', but the rendered target tab displayed 'ab' with b underlined. The ab.md control also displayed 'ab' without an ampersand or unintended underline, leaving the two visible labels indistinguishable by text.

- Affected Workflow and User Impact:
  The visible tab title misidentifies the ampersand-bearing document and can confuse selection between these two open files. No file-content loss was observed.

- Reproducibility:
  Consistently reproducible

### BUG-002: Deleting and recreating an open file leaves later external edits unseen

- Environment and Preconditions:
  Fresh watch-control.md and watch-race.md files were opened in the installed ReText GUI component; an external file writer changed the paths on the same guest. The route exercised the real tab, file watcher and warning dialog.

- Steps to Reproduce:
  1. Write 'control-two' to the open watch-control.md file and confirm ReText reloads it from 'control-one'.
  2. Open watch-race.md containing 'race-one', delete its path, and dismiss ReText's deletion warning while the path is still absent.
  3. Recreate the path with 'race-recreated', then write 'race-second-change' and inspect the watcher list, editor and disk after 1.2 seconds.
  4. Additional trigger: make a separate open file read-only, edit it, attempt Save and dismiss the permission error; restore write permission, then change the file externally before saving again.

- Expected Behavior:
  ReText should restore monitoring after the path returns and detect the later external edit by refreshing the tab or prompting the user.

- Basis for Expected Behavior:
  The saved repair message describes addPath failing during an external replacement and retrying the watch so later changes are detected. The in-place control confirms this installed editor can reload a watched external edit.

- Actual Behavior:
  The in-place control reloaded 'control-two'. After deletion, ReText warned that the file had been deleted, and QFileSystemWatcher.files() no longer contained watch-race.md. The recreated disk file ended with 'race-second-change', but the open tab still showed 'race-one' after the recorded 1.2-second wait and no second-change prompt appeared. A separate fixed-runtime variant lost the same file watch after a permission-denied Save; the subsequent external edit raised no warning, and a later manual Save overwrote that external content. A successful-save control retained its watch and warned.

- Affected Workflow and User Impact:
  During the observed interval, the open tab presented stale text after a later external change, so a user could continue from an out-of-date view. The failed-save variant also permits a later manual save to overwrite an unseen external change.

- Reproducibility:
  Consistently reproducible

### BUG-003: Right alignment removes borders from second-column table cells in live preview

- Environment and Preconditions:
  ReText 8.1.0 at the fixed commit on Ubuntu 22.04/Xorg, default QTextBrowser live preview, and a three-column Markdown table. The target uses ---: to right-align column 2; the control uses --- for the same column. Both inputs have the same header and data row.

- Steps to Reproduce:
  1. Open aligned-table.md through the installed ReText window and enable live preview. Inspect the borders around column 2.
  2. Open plain-table.md with the same cells but an unaligned second column, and inspect the borders.
  3. Compare the two real preview screenshots and the QTextBrowser HTML emitted by the preview widgets.

- Expected Behavior:
  Specifying right alignment should align the second column text without removing the table cell borders visible in the unaligned control.

- Basis for Expected Behavior:
  Markdown table alignment syntax changes cell alignment. The paired control differs only in the delimiter colon, so border loss is unrelated to the table content. The issue describes this same 8.1.0 behavior.

- Actual Behavior:
  Only the aligned second-column cells lost their borders in the target preview; columns 1 and 3 retained borders. The unaligned control retained borders in all columns. The emitted preview HTML omitted border declarations for the aligned cells.

- Affected Workflow and User Impact:
  The second column loses its cell separation in live preview when aligned; the other columns and saved Markdown remain intact.

- Reproducibility:
  Consistently reproducible

### BUG-004: Fenced code receives inconsistent editor syntax highlighting

- Environment and Preconditions:
  ReText 8.1.0 at fixed commit 171426dcbcbdbaca7b9ef406b77ebcd2fbd9e2e1 on Ubuntu 22.04/Xorg. Use a Markdown document with a three-backtick fence, literal hash-prefixed code lines, and working prose-formatting controls outside the fence.

- Steps to Reproduce:
  1. Open a Markdown document with a three-backtick fenced code block and inspect the source editor with syntax highlighting enabled.
  2. Compare all three characters of the opening and closing fences with each other and with ordinary highlighted prose outside the fence.
  3. Inside the same kind of fence, compare a line beginning with # against adjacent ordinary code lines, then compare the editor with live preview.

- Expected Behavior:
  Fence delimiters and all literal lines inside fenced code receive consistent code styling; a hash at the start of a code line is not a Markdown heading.

- Basis for Expected Behavior:
  Issue #667 reports partial three-backtick coloring and issue #701 reports heading-style formatting inside a fence. The fixed highlighter.py applies per-line code-span and heading patterns without fenced-block state, while preview and outside-prose controls establish the intended code boundary.

- Actual Behavior:
  In the fixed GUI, only two of three backticks in each fence received the code color. In a second valid sequence, two hash-prefixed configuration lines inside a fence received full-line weight 900 while adjacent code lines did not; the preview showed uniform code. These are two manifestations of the same editor highlighter’s missing fenced-block context.

- Affected Workflow and User Impact:
  Writers editing fenced code see split delimiters and prose-style emphasis inside literal code, making code boundaries and comment lines harder to read. The saved Markdown and preview content were not shown to be corrupted.

- Reproducibility:
  Consistently reproducible

### BUG-005: Move Line cannot exchange the middle and final lines when the file lacks a final newline

- Environment and Preconditions:
  ReText 8.1.0 at the fixed commit on Ubuntu 22.04/Xorg. A disposable Markdown document contains exactly Alpha, Beta, Gamma on three lines and no final newline. A file with an added final newline is the boundary control.

- Steps to Reproduce:
  1. Open the no-final-newline document in the installed editor, put the cursor at the start of Beta, and invoke the actual moveLineDown action.
  2. Reset the document, put the cursor at the start of Gamma, and invoke moveLineUp.
  3. Repeat the middle-line action with a final newline, and move first-line Alpha down as normal controls.

- Expected Behavior:
  Moving Beta down exchanges it with Gamma, producing Alpha, Gamma, Beta; moving Gamma up has the same result regardless of final-newline presence.

- Basis for Expected Behavior:
  The ReText Move Line actions are meant to move a line to an adjacent position; PR #337 defines the Alt+Arrow behavior. Post-pin repair commit 746281b explicitly addresses moving lines to and from the document end.

- Actual Behavior:
  Both directions left Alpha/Beta/Gamma unchanged when Gamma was the final line without a newline. With a final newline, moving Beta down produced Alpha/Gamma/Beta. Moving Alpha down in the no-final-newline file produced Beta/Alpha/Gamma.

- Affected Workflow and User Impact:
  A user cannot reorder the final two lines with Move Line in a common file ending without a newline; other line movement still works.

- Reproducibility:
  Consistently reproducible

### BUG-006: Autosave replaces an existing document after its text fails to decode

- Environment and Preconditions:
  ReText 8.1.0 at the fixed commit on Ubuntu 22.04/Xorg; auto-save enabled, encoding detection disabled, default codec UTF-8, and a disposable Markdown file with one non-UTF-8 byte (0xe9) in otherwise ordinary text. The original file was 60 bytes and its SHA256 was 5d63a457176f5444130c22dab09688a3e064355d985651c72f2c83458be7262c. A valid UTF-8 document was the normal control.

- Steps to Reproduce:
  1. Open decode-failure.md in the installed ReText window and dismiss the actual decoding-error dialog.
  2. Observe the blank editor and that autoSaveActive remains true, then type exactly New note in the editor.
  3. Invoke the window’s actual saveAll auto-save path and compare the file bytes and SHA256 before and after.
  4. Open a valid UTF-8 control file, append Added text, save through the same path, and compare its bytes.

- Expected Behavior:
  A failed decode must leave the existing file untouched; auto-save should be disabled for that tab until the user resolves the encoding. Normal auto-save should preserve loaded content and add the user’s change.

- Basis for Expected Behavior:
  ReText issue #678 describes original-file loss after a charmap error, and post-pin repair commit 3b6dcfd explicitly disables auto-save when decoding fails. The valid UTF-8 control confirms the normal load, edit and save path.

- Actual Behavior:
  ReText displayed a UTF-8 decoding warning, kept the tab bound to the original file, showed an empty editor and returned autoSaveActive=true. After typing New note, saveAll replaced the original bytes with exactly 4e6577206e6f7465 (eight bytes; SHA256 76ea482f843e76e4f8f5d85d75fce91f4821bd5e97eda19cfd6192c9b684c35e). In the control, the original two lines remained and Added text was appended.

- Affected Workflow and User Impact:
  A user who types after a failed open can lose the entire original document on the next auto-save. The original data was lost from the disposable file in this check.

- Reproducibility:
  Consistently reproducible

### BUG-007: Footnote return arrows in an exported PDF target destinations that do not exist

- Environment and Preconditions:
  ReText 8.1.0 at the fixed commit on Ubuntu 22.04/Xorg, with the Python-Markdown footnotes extension enabled through local markdown-extensions.txt. A disposable document contains two footnote references and definitions. The actual ReText PDF print path was used; the resulting PDF was inspected with pypdf 7.1.1.

- Steps to Reproduce:
  1. Open footnotes.md containing "blabla [^1] and Bloblo [^2]." followed by definitions for [^1] and [^2].
  2. Export using ReText’s getDocumentForExport, getDocumentForPrint and QPrinter PDF path.
  3. Inspect the PDF link annotations and named destinations, comparing forward links from text to notes with the return arrows from notes to text.

- Expected Behavior:
  Each footnote return arrow should target a destination at its reference in the body, allowing a PDF reader to navigate back after reading the note.

- Basis for Expected Behavior:
  ReText issue #651 requests working footnote return navigation in PDF export. The generated HTML has ids fnref:1/fnref:2 and hrefs to them, and the PDF forward footnote links provide a normal internal-link control.

- Actual Behavior:
  The PDF has four link annotations. The two body-to-note links target named destinations fn:1 and fn:2, which exist. The two return arrows target fnref:1 and fnref:2, but neither name exists in the PDF named-destination map. Thus the return links cannot resolve to the body references.

- Affected Workflow and User Impact:
  A reader of the exported PDF can jump to a footnote but cannot use its return arrow to navigate back to the referring sentence. The source Markdown and HTML export retained the links.

- Reproducibility:
  Consistently reproducible

### BUG-008: A reStructuredText contents directive turns a section heading black in dark preview

- Environment and Preconditions:
  ReText 8.1.0 at the fixed commit on Ubuntu 22.04/Xorg; a Fusion dark palette with #222222 preview base and #eeeeee text, default QTextBrowser preview, and a reStructuredText document with Title, Description, Section and Body text. The target adds .. contents:: before Section; the control omits only that directive.

- Steps to Reproduce:
  1. Open with-contents.rst in the installed ReText window under the dark palette and enable live preview.
  2. Inspect the Section heading and save the preview screenshot and QTextBrowser HTML.
  3. Open without-contents.rst under the same palette and compare the same heading; inspect the paired screenshot and HTML.

- Expected Behavior:
  The Section heading remains light against the dark preview background in both documents; adding a table of contents should not make the heading unreadable.

- Basis for Expected Behavior:
  ReText issue #698 reports black headings only when .. contents:: is present in dark mode. The paired control has identical Section text and palette, isolating the directive as the trigger.

- Actual Behavior:
  With .. contents::, the Section heading was black (#000000) against #222222. The target preview HTML explicitly gave the linked heading color:#000000; a sampled heading crop had 124 black and zero #eeeeee pixels. Without the directive, the same heading was light (#eeeeee), with 106 sampled light pixels and zero black pixels.

- Affected Workflow and User Impact:
  The section heading becomes difficult to read in dark mode when the document includes a contents directive. Body text and the title remained visible; the saved RST was unchanged.

- Reproducibility:
  Consistently reproducible

### BUG-009: Saving an edited CRLF document changes its existing line endings to LF

- Environment and Preconditions:
  ReText 8.1.0 at fixed commit 171426dcbcbdbaca7b9ef406b77ebcd2fbd9e2e1 on Ubuntu 22.04/Xorg. A disposable crlf.md contains the exact bytes 41 6c 70 68 61 0d 0a 42 65 74 61 0d 0a (Alpha and Beta with CRLF after each line). A matching lf-control.md uses LF after each line.

- Steps to Reproduce:
  1. Open crlf.md in the installed ReText editor and move the caret to the end.
  2. Type a single ! character and save through the actual tab save path.
  3. Inspect the saved bytes; repeat the same edit and save with lf-control.md.

- Expected Behavior:
  Saving a one-character edit preserves the existing CRLF line endings of the CRLF document, or offers an explicit conversion choice; only the added ! changes its content.

- Basis for Expected Behavior:
  ReText issue #670 reports that forced LF conversion makes shared CRLF documents unusable for other users. Preserving unrelated existing bytes on an ordinary edit is a text-editor workflow invariant; the same operation on the LF control isolates the line-ending behavior.

- Actual Behavior:
  crlf.md began as hex 416c7068610d0a426574610d0a. After typing ! and saving successfully, its bytes were 416c7068610a426574610a21: both original CRLF sequences became LF. The LF control saved as 416c7068610a426574610a21, retaining its original LF endings. The editor displayed the same normalized text before saving.

- Affected Workflow and User Impact:
  Editing an existing CRLF Markdown file in ReText changes every line ending on save, creating unrelated file diffs and breaking a workflow that requires CRLF. No downstream application was run in this check.

- Reproducibility:
  Consistently reproducible

### BUG-010: External append moves the preview away from the section being read

- Environment and Preconditions:
  ReText 8.1.0 at fixed commit 171426dcbcbdbaca7b9ef406b77ebcd2fbd9e2e1 on Ubuntu 22.04/Xorg. Use the default QTextBrowser renderer in preview-only mode with synchronized scrolling disabled. The disposable external-append.md initially contains 50 numbered sections, each with a paragraph; the file is watched by ReText.

- Steps to Reproduce:
  1. Open external-append.md in the installed ReText preview and scroll until Section 20 is at the top of the visible page.
  2. From an external process, append Sections 51 through 80 to the end of the same file without changing Sections 1 through 50.
  3. Wait for ReText to reload the file, inspect the top visible section and scrollbar values, then manually restore the pre-update scrollbar value as a control.

- Expected Behavior:
  An update that only appends content below the reading position leaves the preview at Section 20, so the current reading context is retained.

- Basis for Expected Behavior:
  ReText issue #544 describes losing preview position when an external editor saves an open file. The append operation leaves Section 20 and everything before it unchanged; preserving visible reading context is the relevant preview invariant. Manual restoration shows the original section remains available.

- Actual Behavior:
  Before the external append, the preview was at scroll value 1460/2920 with Section 20 at the top. ReText reloaded the expanded 80-section file, then moved automatically to 3770/5230 with Section 50 at the top. Manually setting the scrollbar back to 1460 on the reloaded document immediately restored Section 20.

- Affected Workflow and User Impact:
  A user who reads a long document in ReText while editing it externally loses the current reading location after content is appended elsewhere and must navigate back manually. This check used preview-only mode with synchronization off.

- Reproducibility:
  Consistently reproducible

### BUG-011: An external file refresh resets the visible preview zoom

- Environment and Preconditions:
  ReText 8.1.0 at fixed commit 171426dcbcbdbaca7b9ef406b77ebcd2fbd9e2e1 on Ubuntu 22.04/Xorg, using the default QTextBrowser preview-only mode with syncScroll=False. Open a disposable Markdown file that another process can edit. The recorded zoom steps invoke the preview widget zoomIn component method.

- Steps to Reproduce:
  1. Open the file in default QTextBrowser preview-only mode (syncScroll=False) and note the default preview text size.
  2. Invoke the preview widget zoomIn method four times, modify the same file externally, and wait for ReText to refresh it.
  3. Compare rendered text size with the pre-refresh size, then invoke zoomIn once more.

- Expected Behavior:
  The updated preview retains the user-selected zoom size when the external edit is rendered.

- Basis for Expected Behavior:
  Issue #383 describes exactly this refresh and zoom workflow. The preview exposes a persistent zoom level to the user, and a content refresh should not silently discard the visible size.

- Actual Behavior:
  The preview initially rendered at 9pt and reached 13pt after four zoom steps. The external edit appeared, but the document font returned to 9pt while the preview widget still reported 13pt. One more zoom step jumped the document to 14pt.

- Affected Workflow and User Impact:
  Writers monitoring an externally edited file lose their chosen reading size on every refresh and must zoom again to restore it.

- Reproducibility:
  Consistently reproducible

### BUG-012: Canceling ODT export silently writes a hidden document

- Environment and Preconditions:
  ReText 8.1.0 at fixed commit 171426dcbcbdbaca7b9ef406b77ebcd2fbd9e2e1 on Ubuntu 22.04/Xorg. Both probes started with process cwd equal to the disposable document directory. A saved Markdown document was open; ODT export used a real QFileDialog.

- Steps to Reproduce:
  1. With cwd set to the document directory, call the real saveOdf handler through the installed ReText GUI component.
  2. A timer rejects the real Export document to ODT file QFileDialog without selecting a destination; inspect cwd for .odt.
  3. Separately supply an empty file-dialog result to the PDF export handler as a branch control, and inspect cwd for new PDF output.

- Expected Behavior:
  Cancel closes the export dialog without writing an ODT file.

- Basis for Expected Behavior:
  Cancel explicitly returns no destination. The same window checks for a nonempty filename before PDF export, while fixed saveOdf() proceeds to QTextDocumentWriter even after an empty filename.

- Actual Behavior:
  The timer-rejected real ODT dialog was followed by a 988-byte hidden .odt in the process cwd containing the document. A separate direct saveOdf branch probe with an empty dialog result also wrote .odt. The separately supplied-empty-result PDF export produced no PDF; it was not a real PDF-dialog cancellation.

- Affected Workflow and User Impact:
  A canceled export silently leaves an unintended document copy on disk, potentially exposing content in hidden files and confusing later export or cleanup.

- Reproducibility:
  Consistently reproducible

### BUG-013: Deleting a configured application stylesheet prevents ReText from starting

- Environment and Preconditions:
  ReText 8.1.0 at fixed commit 171426dcbcbdbaca7b9ef406b77ebcd2fbd9e2e1 on Ubuntu 22.04/Xorg. Use a separate XDG_CONFIG_HOME for each run. In ReText.conf set the documented appStyleSheet option to an absolute path to a valid Qt .qss file.

- Steps to Reproduce:
  1. Create a .qss file and set appStyleSheet in the task-specific ReText.conf to its absolute path. Start ReText with --new-window and confirm its window opens.
  2. Close that test process. Keep the setting but remove the .qss file.
  3. Start ReText again with --new-window using the same configuration pattern and observe whether a window opens.

- Expected Behavior:
  A missing optional application stylesheet should not prevent the editor from opening; ReText should warn or fall back to its default appearance.

- Basis for Expected Behavior:
  The fixed configuration manual documents appStyleSheet as a file path for Qt styling. Issue #312 records the user impact of a missing CSS file preventing startup; this report checks the distinct current appStyleSheet path with an existing-file control.

- Actual Behavior:
  The valid-file control remained running and displayed a ReText window. With the stylesheet deleted, the real entrypoint exited with status 1 before showing a window; its traceback ends in FileNotFoundError at ReText/__main__.py:100 while opening globalSettings.appStyleSheet.

- Affected Workflow and User Impact:
  A writer who removes or moves a configured theme file cannot launch ReText to edit documents until they manually repair the configuration file.

- Reproducibility:
  Consistently reproducible

### BUG-014: Formatting Code Block excludes the second selected line

- Environment and Preconditions:
  ReText 8.1.0 at fixed commit 171426dcbcbdbaca7b9ef406b77ebcd2fbd9e2e1 on Ubuntu 22.04/Xorg, editing a Markdown document. The widget signal for the visible Formatting drop-down was invoked in the real Qt window; no mouse pointer click was simulated.

- Steps to Reproduce:
  1. Type two lines: alpha and beta. Select both lines, including their line break.
  2. Choose Code Block from the Formatting drop-down and inspect the edited Markdown and live preview or HTML export.
  3. As a control, repeat the same action with only alpha selected in a new document.

- Expected Behavior:
  Both selected lines become one code block; each selected source line receives the indentation needed for Markdown code rendering.

- Basis for Expected Behavior:
  The Formatting Code Block action applies to a text selection, and the one-line control confirms it is intended to create Markdown code. Markdown indented code blocks require each line to be indented. Issue #667 identifies the same menu action but its fence-highlight discussion is separate from this selected-span behavior.

- Actual Behavior:
  The two-line action produced `    alpha\nbeta\n`: only alpha was indented. The real HTML export rendered alpha inside `<pre><code>` and beta as a normal `<p>`; the one-line control rendered entirely as code.

- Affected Workflow and User Impact:
  Writers formatting copied multi-line snippets can unintentionally publish the later lines as ordinary prose, losing code layout and potentially changing the meaning of examples.

- Reproducibility:
  Consistently reproducible

### BUG-015: Background reload drops a document stylesheet from HTML export

- Environment and Preconditions:
  ReText 8.1.0 at fixed commit 171426dcbcbdbaca7b9ef406b77ebcd2fbd9e2e1 on Ubuntu 22.04/Xorg. One ordinary ReTextWindow has two normal tabs: a/main.md beside a/main.css and b/other.md. The actual file watcher reloads external edits; Save HTML runs through the real handler with only the file chooser destination supplied programmatically.

- Steps to Reproduce:
  1. Open a/main.md and export it to HTML; confirm the adjacent main.css link. Externally edit a while its tab is active, wait for watcher reload, and confirm a second linked export.
  2. Open b/other.md as a second tab in the same window and leave b active. Externally edit a/main.md; wait until its background tab displays the new text.
  3. Select the a/main.md tab and export HTML. Check that main.css still exists beside a/main.md and compare the stylesheet link with the foreground control.
  4. Externally edit a/main.md again while its tab is active and export a final foreground recovery control.

- Expected Behavior:
  Background reload of a/main.md should retain its adjacent main.css stylesheet reference, just as foreground reload does.

- Basis for Expected Behavior:
  The fixed tab.py explicitly detects a same-basename CSS file during readTextFromFile. The same-document foreground watcher reload and HTML export establish the supported route; b/other.md is a normal second tab, not a hand-built second window.

- Actual Behavior:
  Initial and foreground-control exports linked main.css. While b was active, a changed externally and its background tab reloaded the new text, but cssFileExists became false. After selecting a, cwd returned to a and main.css existed beside it, yet the exported HTML omitted the link. A subsequent foreground reload restored the link.

- Affected Workflow and User Impact:
  A writer working across two tabs can publish unstyled HTML after a background external edit even though the source CSS remains in place.

- Reproducibility:
  Consistently reproducible

### BUG-016: Find and Replace apply inconsistent case semantics

- Environment and Preconditions:
  ReText 8.1.0 at fixed commit 171426dcbcbdbaca7b9ef406b77ebcd2fbd9e2e1 on Ubuntu 22.04/Xorg. Open a Markdown document containing `cat Cat cAt`. The real Qt search bar and Replace All QAction were used; the action was triggered programmatically after setting the visible fields.

- Steps to Reproduce:
  1. Open the search/replace bar, enter cat in Search and dog in Replace, then check Case sensitively.
  2. Activate Replace All and inspect the three words in the editor.
  3. Repeat in a fresh identical document with Case sensitively unchecked as a control.
  4. In a separate document containing `Cat cat`, leave Case sensitively unchecked, use Find to select Cat at 0-3, then activate single Replace.
  5. Compare with the exact-case `cat cat` control, whose first selected match changes to dog.

- Expected Behavior:
  With Case sensitively checked, only the lowercase cat becomes dog; Cat and cAt remain. With it unchecked, all three forms may change.

- Basis for Expected Behavior:
  The search bar presents an explicit Case sensitively option that normal Find reads in the fixed window.py. Issue #150 establishes the Find & Replace workflow; the checkbox should govern the same query in Replace All.

- Actual Behavior:
  The checked target and unchecked control both became `dog dog dog`. Replace All replaced Cat and cAt despite the checked case-sensitive option. In the single-replacement variant, Find selected Cat at 0-3, but Replace left it intact and changed the later cat at 4-7, yielding `Cat dog`; the exact-case control changed its first match and yielded `dog cat`.

- Affected Workflow and User Impact:
  Writers performing a case-sensitive bulk edit can unintentionally alter differently cased names or identifiers throughout a document. The same case-option inconsistency can also redirect a single replacement away from the visibly selected match.

- Reproducibility:
  Consistently reproducible

### BUG-017: Table editing mode treats a math equation bar as a table separator on Return

- Environment and Preconditions:
  ReText 8.1.0 at fixed commit 171426dcbcbdbaca7b9ef406b77ebcd2fbd9e2e1 on Ubuntu 22.04/Xorg. Open a Markdown document containing `$$\Pr(a | b)=$$` and enable the real Edit > Table editing mode QAction. The recorded route uses Qt key events on the installed editor component.

- Steps to Reproduce:
  1. Place the caret immediately after = and before the closing $$ (position 13); verify Table editing mode is checked.
  2. Press Return once and inspect the editor source and caret.
  3. Repeat with `$$\Pr(a b)=$$` under the same table mode as a no-bar control.

- Expected Behavior:
  Return at the caret inside the math equation inserts a newline there; a vertical bar inside math should not generate a Markdown table row.

- Basis for Expected Behavior:
  Issue #542 gives this exact equation and Return trigger. The checked Table editing mode action is a supported editor mode; the no-bar control shows that ordinary Return inserts a newline at the caret.

- Actual Behavior:
  The target changed from `$$\Pr(a | b)=$$` to `$$\Pr(a | b)=$$\n        |`: the caret jumped to a generated table row after the closing delimiters. The no-bar control changed to `$$\Pr(a b)=\n$$`, a newline at the intended caret.

- Affected Workflow and User Impact:
  A writer entering conditional probability or similar math with a vertical bar can be moved out of the equation and given an unwanted table separator when pressing Return.

- Reproducibility:
  Consistently reproducible

### BUG-018: ODT export converts a document heading into an ordinary paragraph

- Environment and Preconditions:
  Pinned ReText 8.1.0 commit 171426dcbcbdbaca7b9ef406b77ebcd2fbd9e2e1; use the recorded default Qt preview/editor and saved fixture.

- Steps to Reproduce:

  1. In the pinned ReTextWindow component, open heading.md containing "# Heading one", a blank line, "Paragraph text.", a blank line, and "> Quoted text." using openFileWrapper.
  2. Obtain the actual export HTML through currentTab.getDocumentForExport, then invoke the real saveOdf method. The recorded driver substitutes only QFileDialog.getSaveFileName to choose a disposable ODT path; it does not replace the export implementation.
  3. Open the generated ODT ZIP and inspect content.xml for heading elements and paragraph styling.
  4. Repeat the same component export with plain.md containing the same words without the heading and blockquote markers, and compare its ODT structure with the target and the target HTML.

- Expected Behavior:
  Export to an editable document format should retain a heading as a heading rather than only bold paragraph text.

- Basis for Expected Behavior:
  The same Markdown exports an h1 in HTML, while the actual ODT content.xml contains only text:p with bold spans and no text:h.

- Actual Behavior:
  HTML export retained h1, while the ODT content.xml represented the heading as a bold text:span in text:p and had no text:h. The plain document control also used text:p.

- Affected Workflow and User Impact:
  Heading structure is absent from the output document.

- Reproducibility:
  Consistently reproducible
