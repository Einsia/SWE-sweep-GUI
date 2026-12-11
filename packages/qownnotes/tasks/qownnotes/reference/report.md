# Bug QA Report

## Basic Information

- Software Under Test: QOwnNotes
- Software Version: QOwnNotes 26.10.14, pinned commit a3e5effab39c776a22d39015c058e60cea710629
- Shared Test Environment: Ubuntu 22.04.3 LTS, kernel 5.15.0-100-generic, x86_64/Xorg, 1920x1080, en_US.UTF-8, Qt 5.15.3 and SQLite 3.37.2; guest system timezone Asia/Hong_Kong (+08:00 observed).

## Bug List

### BUG-001: Regex lookbehind replacement leaves the matched note unchanged

- Environment and Preconditions:
  Pinned QOwnNotes 26.10.14 on Ubuntu 22.04.3/Xorg, a disposable saved note containing exactly 'ab', the Replace bar in Regular expression mode, find pattern '(?<=a)b', and replacement 'X'. The find bar showed one match and selected b.

- Steps to Reproduce:
  1. In the real QOwnNotes desktop, clicked Replace for the selected regex lookbehind match; waited three seconds and read both the editor and saved note bytes.

- Expected Behavior:
  The lookbehind match is b, so replacing it with X should leave a intact and produce 'aX'.

- Basis for Expected Behavior:
  The selected regular-expression lookbehind match is b in ab; replacing b with X should produce aX, as the plain-text replacement control did.

- Actual Behavior:
  The selected b and saved note remained 'ab' after Replace. The find bar still showed 1/1 for '(?<=a)b'; no replacement was applied in this target check.

- Affected Workflow and User Impact:
  A user cannot perform this lookbehind-based replacement through the tested Replace bar action and must edit the note manually or use a different pattern.

- Reproducibility:
  Consistently reproducible

### BUG-002: PDF export places content about 30 mm from edges despite 10 mm margins

- Environment and Preconditions:
  Pinned QOwnNotes 26.10.14 on Ubuntu 22.04.3/Xorg with a disposable short note titled 'PDF margin probe' and an ASCII baseline line. Page Setup was set to A4 portrait with all four margins at 10.00 mm.

- Steps to Reproduce:
  1. In the real desktop, opened File > Export > Export current note as PDF, set the four margins in Page Setup to 10.00 mm, confirmed the dialog and saved the PDF. Inspected the resulting A4 PDF with pdfinfo, pdftotext -bbox-layout and a 72 dpi raster preview.

- Expected Behavior:
  The exported PDF's visible content should begin near the selected 10 mm (28.35 pt) page inset, allowing for only ordinary glyph positioning.

- Basis for Expected Behavior:
  The Page Setup dialog selected 10 mm margins, equivalent to 28.35 pt, so exported content should start near that inset rather than 84 pt.

- Actual Behavior:
  The exported A4 PDF placed the first heading word at x=84.30 pt and y=84.33 pt, approximately 29.74 mm from the left and top page edges. The footer was similarly about 84 pt from the right edge. This is substantially wider than the selected 10 mm.

- Affected Workflow and User Impact:
  A user selecting narrow 10 mm margins gets content placed roughly 30 mm from the page edges in this short-note export, reducing usable page width.

- Reproducibility:
  Consistently reproducible

### BUG-003: Stored attachment inserts a link into a read-only note buffer

- Environment and Preconditions:
  QOwnNotes 26.10.14 on Ubuntu 22.04.3/Xorg. A stored text attachment named off012-attachment-control.txt was available, and a fresh disposable note was set to Read-only with Edit > Disallow all note editing.

- Steps to Reproduce:
  1. Open Tools > Manage stored attachments with the read-only note selected.
  2. Double-click off012-attachment-control.txt; inspect the editor and disk bytes before re-enabling editing.

- Expected Behavior:
  The protected note should remain unchanged and the stored file should open externally.

- Basis for Expected Behavior:
  Read-only mode should prevent note editing; the dialog exposes a separate Open attachment command for opening the file.

- Actual Behavior:
  The link [off012-attachment-control](attachments/off012-attachment-control.txt) appeared in the editor while the status bar still said Read-only. The saved note SHA remained e2c8c91a07a60e5ecc593b0dfcb0a0de9549fdfaaec6ada6c2492d0c8e8cedbd until editing was re-enabled; only then did the disk file include the link.

- Affected Workflow and User Impact:
  A stored-attachment action can alter a protected note's editor buffer. Immediate saved-file mutation during read-only mode was not observed.

- Reproducibility:
  Consistently reproducible

### BUG-004: Media symlink outside the note root is followed by copy and HTML export

- Environment and Preconditions:
  Pinned QOwnNotes 26.10.14 on Ubuntu 22.04.3/Xorg. A disposable note referenced media/escape.png, a symlink to an outside harmless text sentinel, and media/valid-image.png, an in-folder PNG control. The copy destination was /home/qa/work/off012-copy-destination.

- Steps to Reproduce:
  1. Select the fixture note and use Copy notes to...; confirm the destination and inspect copied media bytes.
  2. With the same media symlink and control in the real desktop, use Note > Export > Export note as HTML; save the file and decode its image data URIs.

- Expected Behavior:
  Copy and HTML export should reject the media link resolving outside the note root while retaining the in-folder PNG control.

- Basis for Expected Behavior:
  Both operations consume note media. The target link resolves outside the note media root, whereas the regular PNG stays inside it.

- Actual Behavior:
  Copy reported one note copied and materialized media/escape.png as a regular 46-byte file matching the outside sentinel (SHA-256 1001824bde0a621eb34a5c4bdc69ccab495de9e7f87d79fdd0b370049adddf99). The HTML export embedded the same outside bytes in an alt="outside" image/png data URI. Both operations also handled the in-folder PNG control.

- Affected Workflow and User Impact:
  The tested note-media operations included bytes from a linked outside file in the copied destination and exported HTML. The target was a harmless text sentinel.

- Reproducibility:
  Consistently reproducible

### BUG-005: Wiki-link note creation writes through an outside subfolder symlink

- Environment and Preconditions:
  QOwnNotes 26.10.14 on Ubuntu 22.04.3/Xorg with wiki-link support enabled. The note root contained escape-dir, a symlink to /home/qa/work/off012-wiki-outside. That outside directory held only sentinel.txt before the check. A disposable note contained [[escape-dir/CreatedNote]].

- Steps to Reproduce:
  1. Ctrl-click the wiki link in the real desktop.
  2. In the 'Note was not found' dialog, confirm creation of CreatedNote in escape-dir; compare outside-directory contents before and after.

- Expected Behavior:
  The escaping subfolder link should be rejected and no note file should be created outside the note root.

- Basis for Expected Behavior:
  The captured guest stat output identifies escape-dir as a symlink to the outside directory; ordinary note creation in this profile worked.

- Actual Behavior:
  The GUI asked to create CreatedNote in escape-dir. After Yes, CreatedNote appeared in the note list, and the outside directory gained CreatedNote.md (15 bytes) alongside its unchanged sentinel.txt.

- Affected Workflow and User Impact:
  Activating this wiki link created a note file outside the configured note root.

- Reproducibility:
  Consistently reproducible

### BUG-006: HTML export embeds a text file as a PNG image data URI

- Environment and Preconditions:
  Pinned QOwnNotes 26.10.14 on Ubuntu 22.04.3/Xorg. An open disposable note linked media/fake-image.png, a plain-text file with a PNG extension containing OFF012_TEXT_SENTINEL_NOT_AN_IMAGE, and media/valid-image.png, an actual PNG control.

- Steps to Reproduce:
  1. Opened Note > Export > Export note as HTML in the real desktop and saved off012-image-validation.html. Parsed the resulting HTML img src attributes and compared them with both fixture files.

- Expected Behavior:
  The HTML export should embed actual image content and reject the text sentinel despite its .png filename.

- Basis for Expected Behavior:
  An image/png data URI represents PNG image bytes; a .png filename on a text sentinel does not make its content an image.

- Actual Behavior:
  The exported HTML contains <img src="data:image/png;base64,T0ZGMDEyX1RFWFRfU0VOVElORUxfTk9UX0FOX0lNQUdFCg==" alt="bad">. That base64 value is the non-image sentinel bytes. The valid PNG control is also embedded as a data:image/png URI.

- Affected Workflow and User Impact:
  An HTML export can include arbitrary text file contents inside an image data URI when the note references a misleading .png filename; the observed output mislabels non-image bytes as PNG.

- Reproducibility:
  Consistently reproducible

### BUG-007: Autosave overwrites an external edit while a conflict dialog is pending

- Environment and Preconditions:
  Pinned QOwnNotes 26.10.14 on Ubuntu 22.04.3/Xorg with a disposable saved note containing 'conflict baseline'. General settings showed 'Use checksums to detect external modifications to unsaved notes' unchecked and a 10-second note save interval.

- Steps to Reproduce:
  1. While the note remained open, replaced 'conflict baseline' with 'external replacement' directly in its saved Markdown file. Left QOwnNotes' 'Note was modified externally!' dialog open for 12 seconds, copied the disk bytes, then clicked Yes to accept/reload external changes.

- Expected Behavior:
  The external edit should remain on disk while the conflict dialog is pending, and choosing Yes should load that edit.

- Basis for Expected Behavior:
  A conflict dialog asks the user to choose how to handle the external edit; before that choice the external bytes should not be replaced by the stale editor copy.

- Actual Behavior:
  The disk initially contained 'external replacement' while the dialog was open. After the 12-second wait, before any dialog choice, the same file contained 'conflict baseline'. The dialog was still visible. Clicking Yes subsequently left the editor and disk at 'conflict baseline', because the external edit had already been overwritten.

- Affected Workflow and User Impact:
  An external edit to an open note can be lost while the user is still deciding how to resolve QOwnNotes' conflict prompt at the tested 10-second autosave interval.

- Reproducibility:
  Consistently reproducible

### BUG-008: Link title request keeps consuming slow responses after its title or custom name is available

- Environment and Preconditions:
  Pinned QOwnNotes 26.10.14 on Ubuntu 22.04.3/Xorg with the real Link to a URL or note dialog and loopback HTTP fixtures. The /slow response put its complete title in the first 53 bytes before delayed body chunks; the /stream response put its title in the first 52 bytes before a longer delayed stream.

- Steps to Reproduce:
  1. Paste the complete /slow URL into a fresh link dialog; inspect title progress after one and five seconds and read the server transfer log.
  2. In a fresh dialog, paste the /stream URL; while its response is active, type CustomName and leave the dialog open while observing progress and server writes.

- Expected Behavior:
  The title request should stop consuming the delayed body once the early title can be used, and should stop when the user supplies a custom link name.

- Basis for Expected Behavior:
  Each response supplied the title in its first chunk. A supplied custom name also removes the need to finish the title request.

- Actual Behavior:
  With /slow, the dialog still showed 30% progress and no name after one second; it displayed Fixture title only after all 65,603 bytes arrived. With /stream, CustomName stayed visible but progress continued to about 96%; the server wrote 16,252,980 bytes and saw BrokenPipeError only after the dialog was closed.

- Affected Workflow and User Impact:
  The tested link dialog waits for or continues a long response even after an early title or a user-supplied name is available, consuming time and transfer.

- Reproducibility:
  Consistently reproducible

### BUG-009: A search with no match jumps a long note back to its beginning

- Environment and Preconditions:
  Pinned QOwnNotes 26.10.14 on Ubuntu 22.04.3/Xorg. A disposable note contained 240 numbered lines. The editor cursor was at line 115, with lines 52-112 visible before opening Find. The search term OFF012_NO_MATCH_3799 does not occur in the note.

- Steps to Reproduce:
  1. Create the 240-line note in the real desktop, place the editor cursor at line 115, and capture the visible middle section.
  2. Press Ctrl+F and type OFF012_NO_MATCH_3799 into the Find field; inspect the editor before closing Find.
  3. As a search control, replace the query with Line 120 and inspect the selected match.

- Expected Behavior:
  When no match exists, the editor should retain its current cursor and scroll position; the matching control should navigate to Line 120.

- Basis for Expected Behavior:
  Find is a navigation action. With no matching text, there is no destination that would justify moving away from the current position. The same Find field navigated to the existing Line 120 control.

- Actual Behavior:
  After the absent query was entered, the editor jumped to the top and showed the heading and first numbered lines; its status was Ln 3, Col 7 rather than the pre-search Ln 115, Col 1. The matching control selected Line 120 and displayed 1/1.

- Affected Workflow and User Impact:
  Searching for absent text in a long note loses the reader's current position, so they must navigate back manually.

- Reproducibility:
  Consistently reproducible

### BUG-010: An emoji at the start of a note switches its list label away from the filename

- Environment and Preconditions:
  Pinned QOwnNotes 26.10.14 on Ubuntu 22.04.3/Xorg. In Settings > Note folders, “Allow note file name to be different from headline” was enabled. Four disposable .txt notes were added to the active note folder: off012-3851-emoji.txt starts with “😀 Emoji title”; off012-3851-plain.txt starts with “Plain title”; off012-3851-space.txt starts with a space then an emoji; off012-3851-late.txt starts with “ASCII before 😀 emoji”.

- Steps to Reproduce:
  1. Open Settings > Note folders and enable “Allow note file name to be different from headline”.
  2. Add the four named fixture files to the active note folder and wait three seconds for the list to refresh.
  3. Compare the four note-list labels, then select the emoji-leading and ASCII notes and inspect the unchanged filenames and window titles.

- Expected Behavior:
  With filename/headline separation enabled, the note list should consistently identify these existing files by their distinct filenames; a leading emoji should not switch only those entries to the headline label.

- Basis for Expected Behavior:
  The enabled Settings control explicitly permits the note filename to differ from its headline. The ASCII and later-emoji files in the same list display the filename, establishing the local behavior for this condition.

- Actual Behavior:
  After QOwnNotes detected the added files, the note list displayed “Emoji title” and “Spaced emoji title” for the two emoji-leading notes, while the ASCII and later-emoji controls displayed off012-3851-plain and off012-3851-late. Selecting the first emoji note showed its content but the window title remained off012-3851-emoji. The four file paths and SHA-256 values remained unchanged at the 04:46 UTC check.

- Affected Workflow and User Impact:
  The list hides the stable filename for emoji-leading notes even when this setting is enabled, making those entries inconsistent with the same folder’s other notes and harder to identify by filename. No file rename or content loss was observed.

- Reproducibility:
  Consistently reproducible

### BUG-011: Inserting an extensionless PNG attachment drops its MIME-detected suffix

- Environment and Preconditions:
  Pinned QOwnNotes 26.10.14 on Ubuntu 22.04.3/Xorg. A 68-byte PNG file named screenshot (without an extension) was in /home/qa/work. The active note was editable. A second file control.png contained identical PNG bytes.

- Steps to Reproduce:
  1. In the real QOwnNotes desktop, open Insert > Insert attachment, enter /home/qa/work/screenshot and accept.
  2. Inspect the inserted Markdown link and the copied file in the active note folder's attachments directory.
  3. Repeat with identical PNG bytes named /home/qa/work/control.png and inspect that copied control.

- Expected Behavior:
  Insert attachment should copy the PNG with the MIME-detected .png suffix, producing attachments/screenshot.png, even though the source path has no suffix.

- Basis for Expected Behavior:
  The source PNG was identified as image/png, and the Insert attachment action copies it into a named attachment path. The source issue specifies MIME-detected suffix use for extensionless inputs; the same-byte .png control establishes the normal file naming route.

- Actual Behavior:
  After the real Insert > Insert attachment action, the note contained [screenshot](attachments/screenshot), and the guest attachment directory contained a 68-byte file named screenshot with no extension. The file utility identified both source and copied file as image/png, with matching SHA-256 431ced6916a2a21a156e38701afe55bbd7f88969fbbfc56d7fe099d47f265460. In the same desktop, inserting the identical control.png produced attachments/control.png.

- Affected Workflow and User Impact:
  An attachment copied from an extensionless PNG stays extensionless, so file associations based on suffix cannot recognize the saved attachment by its name. The copied bytes were intact.

- Reproducibility:
  Consistently reproducible

### BUG-012: Files navigation lists an attachment symlink escaping its folder

- Environment and Preconditions:
  Pinned QOwnNotes 26.10.14 desktop on Ubuntu 22.04.3/Xorg. In the active note folder, attachments/inside-0039.txt is a regular in-folder text file. attachments/escape-0039.txt is a symlink to /home/qa/work/off012-0039-outside/escape.txt, a harmless outside text sentinel. A disposable note links to both files.

- Steps to Reproduce:
  1. Create attachments/inside-0039.txt as a regular text file in the active note folder and /home/qa/work/off012-0039-outside/escape.txt as an outside text sentinel.
  2. Create attachments/escape-0039.txt as a symbolic link to the outside sentinel. Add [inside](attachments/inside-0039.txt) and [escape](attachments/escape-0039.txt) to a disposable note.
  3. Select that note in the real desktop, open the Files navigation tab, expand Attachments, and compare the entries.

- Expected Behavior:
  The Files navigation panel should list the in-folder attachment and ignore the link resolving outside the attachments folder.

- Basis for Expected Behavior:
  QOwnNotes release v26.11.3 explicitly states that the Files navigation panel ignores media and attachment links escaping their folders. The regular in-folder attachment is the control for ordinary enumeration.

- Actual Behavior:
  The Files pane listed both inside-0039.txt and escape-0039.txt under Attachments. The latter resolves outside the note's attachment directory. No external file opening was tested.

- Affected Workflow and User Impact:
  The navigation list exposes an attachment entry whose target lies outside the note folder; users cannot rely on the Files pane to omit such links in this version.

- Reproducibility:
  Consistently reproducible

### BUG-013: PDF exports render an emoji but omit it from extractable text

- Environment and Preconditions:
  Pinned QOwnNotes 26.10.14 on Ubuntu 22.04.3/Xorg, with a disposable note containing LEFT U+263A RIGHT, LEFT U+1F600 RIGHT, and LEFT A RIGHT. Both symbols rendered in the note editor.

- Steps to Reproduce:
  1. Use Note > Export > Export note as PDF (preview) on the disposable note and save the PDF; repeat with Export note as PDF (text).
  2. Render each PDF page to inspect the visible glyphs, then extract text using pdftotext -raw or -layout and inspect each marker pair.

- Expected Behavior:
  The exported PDF text layer should retain U+1F600 between LEFT and RIGHT, as it retains the adjacent U+263A and ASCII A controls.

- Basis for Expected Behavior:
  The PDF pages visibly render U+1F600 and the same exports preserve adjacent glyphs in their extractable text. Copyable and searchable PDF text should represent rendered note content.

- Actual Behavior:
  The preview and text PDF pages both visibly rendered U+1F600. In both files, pdftotext -raw and -layout returned the LEFT and RIGHT markers without U+1F600; U+263A and A survived in the same extraction.

- Affected Workflow and User Impact:
  Text extraction, indexing and text-based copying cannot recover this emoji from the tested PDF exports, despite the visible page showing it.

- Reproducibility:
  Consistently reproducible

### BUG-014: Typing a URL sends title requests for intermediate paths

- Environment and Preconditions:
  Pinned QOwnNotes 26.10.14 on Ubuntu 22.04.3/Xorg. Real Link to a URL or note dialog; local title endpoint 127.0.0.1:8771 logged each request and delayed each response five seconds.

- Steps to Reproduce:
  1. Open a fresh link dialog with Ctrl+L; type http://127.0.0.1:8771/abcde character by character at about 220 ms per xdotool key delay.
  2. Inspect the endpoint request log. Cancel; open a fresh dialog and paste the same final URL once. Inspect the log again.

- Expected Behavior:
  URL typing should not fetch the title for each intermediate path after a valid origin exists.

- Basis for Expected Behavior:
  Release v26.11.4 explicitly describes stopping requests on every URL keystroke. Pasting the same final URL once is a working control for one title lookup.

- Actual Behavior:
  The typed target logged seven requests, including /a, /ab, /abc, /abcd and /abcde. Pasting the same complete URL logged only one /abcde request. Both routes displayed Slow URL title.

- Affected Workflow and User Impact:
  Typing an unfinished URL sends redundant requests to intermediate paths, adding traffic and hitting endpoints before the user finishes the link.

- Reproducibility:
  Consistently reproducible

### BUG-015: Rejected CalDAV task rename remains visible after server reload

- Environment and Preconditions:
  Pinned QOwnNotes 26.10.14 on Ubuntu 22.04.3/Xorg. Its real Todo editor used a disposable local CalDAV collection through a loopback fixture that forwarded reads and returned HTTP 404 for item PUT. The selected item initially had SUMMARY:OFF012 Server and ETag 910591fe2c45104c5fc1e72b1896b778ba47057b8407e7da465e2f3b42bf6aa7.

- Steps to Reproduce:
  1. Select the existing item, replace its summary with OFF012_Rejected_404, and click Save.
  2. Choose Reload from server twice, then compare the selected GUI name with the CalDAV GET body and ETag.
  3. For control, send a valid update to the same local collection, clear QOwnNotes' item cache, reload and select the item again.

- Expected Behavior:
  After a 404 rejects the rename, the editor should show the server-authoritative old name or report that the write failed. A successful server update should become visible on reload.

- Basis for Expected Behavior:
  A 404 means the write was not accepted. The unchanged GET body and ETag prove that the old task remained authoritative; the successful control proves the editor can show a changed server task.

- Actual Behavior:
  The GUI kept OFF012_Rejected_404 through two server reloads without a visible save error, while the fixture logged the 404 and GET still returned OFF012 Server with the same ETag. A control PUT returned 201, changed the ETag and summary to OFF012 Control 200, and the GUI showed that name after clear-cache reload.

- Affected Workflow and User Impact:
  A user can mistake a rejected CalDAV task rename for a saved change in the tested Todo editor until the item cache is cleared.

- Reproducibility:
  Consistently reproducible

### BUG-016: Date autocomplete inserts an unwanted trailing space

- Environment and Preconditions:
  Pinned QOwnNotes 26.10.14 on Ubuntu 22.04.3/Xorg, a disposable editable note, and editor whitespace markers enabled.

- Steps to Reproduce:
  1. Type backslash-today in the note editor, press Ctrl-Space and select a date completion.
  2. Repeat with another date completion, save the note and inspect the bytes after each expansion.
  3. Type 2026-11-20 manually on a separate line and compare its line ending.

- Expected Behavior:
  Choosing a completion should insert only its displayed replacement text, without an extra trailing space.

- Basis for Expected Behavior:
  The completion substitutes a chosen date string. The manual-date control has no trailing space, and the saved issue body describes replacement-only output as the intended behavior.

- Actual Behavior:
  The saved note contains two completed 20-11 lines, each followed by a literal U+0020 space (one before X and one before Y). The manually typed 2026-11-20 line ends directly at newline. The completion menu and selected date were visible in the real GUI.

- Affected Workflow and User Impact:
  Unexpected whitespace changes note text after date completion and can affect subsequent typing or formatting.

- Reproducibility:
  Consistently reproducible

### BUG-017: Welcome setup creates a separate Notes folder beside existing localized notes

- Environment and Preconditions:
  Pinned QOwnNotes 26.10.14 on Ubuntu 22.04.3/Xorg. A fresh disposable session saw /home/qa/Nextcloud/Notizen/Existing.md; /home/qa/Nextcloud/Notes did not yet exist. A separate fresh-session control used an empty disposable directory.

- Steps to Reproduce:
  1. Open the target fresh-session welcome dialog with the existing Notizen note present and inspect its note-folder choice page.
  2. Finish with the offered default Notes path; inspect both directories and the resulting session notesPath.
  3. In the control fresh session, explicitly choose an empty folder and inspect its saved notesPath and initialized files.

- Expected Behavior:
  Setup should list the existing localized folder or warn before creating another note folder beside it, while an explicitly chosen empty folder should initialize normally.

- Basis for Expected Behavior:
  The existing Notizen folder already contained a Markdown note in the local sync root. The later v26.11.9 release describes detecting such localized folders and asking before creating a new Notes folder; the empty-folder control establishes ordinary setup behavior.

- Actual Behavior:
  The target welcome page offered only /home/qa/Nextcloud/Notes, with no existing-folder list/count or warning. Finishing created Notes beside untouched Notizen and set notesPath to the new folder. The control initialized its explicitly chosen empty directory normally.

- Affected Workflow and User Impact:
  A first-time user can end up with notes split between an existing localized folder and a new empty Notes folder.

- Reproducibility:
  Consistently reproducible
