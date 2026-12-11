# Bug QA Report

## Basic Information

- Software Under Test: PDF Arranger
- Software Version: 1.14.0, commit 594f7d91a7e63483b312f831514ec8c89bf36522
- Shared Test Environment: Ubuntu 22.04.3 LTS, x86_64, kernel 5.15.0-100-generic, GNOME/Xorg 1920x1080, en_US.UTF-8 command locale. Guest system timezone was Asia/Hong_Kong (+08:00); desktop session timezone was not directly sampled, and the clock displayed +08:00 relative to UTC evidence times. pikepdf 9.11.0, GTK 3.24.


## Bug List

### BUG-001: Import rejects a valid PDF with no filename extension

- Environment and Preconditions: Pinned PDF Arranger 1.14.0 running on Ubuntu 22.04.3/Xorg; one.pdf and extensionless are byte-identical valid one-page PDFs (SHA256 8a1ad4ed008212627c69d225db2e6ba9cb03f9da3c54a46b3e3889b34b57541d). A populated app window contained one page before the control import.

- Steps to Reproduce:
  1. With a populated PDF Arranger window, press Ctrl+I and select one.pdf in the GTK chooser.
  2. Press Ctrl+I again and select the byte-identical file named extensionless in the same chooser.

- Expected Behavior: A valid PDF should import regardless of its filename extension.

- Basis for Expected Behavior: PDF Arranger's Import action accepts PDF documents. The target and working control have identical valid PDF bytes and SHA256, so the filename suffix alone cannot make the target an unknown PDF format.

- Actual Behavior: one.pdf added a page; the extensionless copy showed 'Unknown file format' and added no page.

- Affected Workflow and User Impact: A valid PDF without a filename extension cannot be inserted through the tested GUI import route.

- Reproducibility: Consistently reproducible

- Verification Method: VM runtime (desktop end-to-end)

### BUG-002: Fit one page highlights an unselected page that Delete cannot remove

- Environment and Preconditions: Pinned PDF Arranger 1.14.0 on Ubuntu 22.04/Xorg; open the supplied one-page Letter edit.pdf fixture. The status bar initially reads Selected pages: / 1.

- Steps to Reproduce:
  1. Open edit.pdf in PDF Arranger with no page selected.
  2. Press f (Fit one page), then press Delete.
  3. Click the same page thumbnail and press Delete as a control.

- Expected Behavior: A page highlighted as selected should be the selected target for Delete, or the fit action should leave it visually unselected.

- Basis for Expected Behavior: The app's selection highlight and Selected pages status should agree about which page keyboard actions target. The original issue #1414 explicitly describes this 1.14.0 state mismatch.

- Actual Behavior: Fit highlighted the page orange, but the status bar remained Selected pages: / 1 and Delete left it in place. A manual click changed the status to 1 / 1; Delete then removed it.

- Affected Workflow and User Impact: The highlighted state misleads users about whether the page is selected, and Delete requires an extra manual selection.

- Reproducibility: Consistently reproducible

- Verification Method: VM runtime (desktop end-to-end)

### BUG-003: Two A5 pages printed on one landscape A4 sheet are rotated and shrunk

- Environment and Preconditions: Pinned PDF Arranger 1.14.0 on Ubuntu 22.04/Xorg; open the supplied two-page A5 portrait PDF (419.528 x 595.276 pt pages). Print to File/PDF is available. This test covers the app's GTK 3 Print to File route.

- Steps to Reproduce:
  1. Open two-a5.pdf, containing two portrait A5 pages.
  2. Open Print and select Print to File/PDF, A4 paper, Landscape, Pages per side: 2 and Scale: 100%.
  3. Print and inspect two-a5-two-up-landscape.pdf or its rendered preview.

- Expected Behavior: Two portrait A5 pages fit side by side on one landscape A4 sheet without a large size reduction or a 90-degree page rotation.

- Basis for Expected Behavior: Two A5 portrait pages geometrically fill the halves of an A4 landscape sheet at approximately full size. Issue #1475 gives this exact arrangement as the expected print result. The full issue discussion identifies the GTK print interface as a possible cause; component ownership is not isolated by this experiment.

- Actual Behavior: The printed output is one A4 landscape page, but both A5 page contents are rotated sideways and shrunk into two wide, shallow rectangles with large blank top and bottom margins. The dialog's 2-up schematic also still showed a portrait sheet after Landscape was selected.

- Affected Workflow and User Impact: A5 sheets printed two-up consume only a strip of the A4 landscape sheet, making text smaller and changing reading orientation.

- Reproducibility: Consistently reproducible

- Verification Method: VM runtime (desktop end-to-end)

- Additional Observation:
  A separate fixed-pin GUI check on 2026-11-20T11:39:51Z printed four A4 input pages at 100% scale, two pages per A4 sheet. Portrait output showed two sideways pages stacked vertically; Landscape showed two sideways pages side by side with broad blank margins. Both outputs contained two sheets. This extends the input-size coverage of the existing two-up layout finding. It does not isolate the application from GTK print layout.

### BUG-004: Oversized JPEG import fails silently instead of showing a warning

- Environment and Preconditions: Pinned PDF Arranger 1.14.0 on Ubuntu 22.04/Xorg with isolated img2pdf 0.6.3 optional dependency. Supplied solid-color JPEGs have valid 5400x2700 and 21600x10800 dimensions.

- Steps to Reproduce:
  1. Launch PDF Arranger with solid-5400x2700.jpg and confirm that one page appears.
  2. Launch another PDF Arranger window with solid-21600x10800.jpg and wait for import.
  3. Inspect the page count, visible warning state and captured stderr.

- Expected Behavior: An image rejected for excessive dimensions should produce a visible warning that explains why it was not imported.

- Basis for Expected Behavior: The same fixed GUI opens the smaller valid JPEG, while issue #1436 describes no feedback for a 21600x10800 JPEG on 1.14.0. The post-pin change explicitly handles this exception by showing a warning, supporting the user-facing error handling boundary; the large image need not be accepted.

- Actual Behavior: The large-image window stayed blank at /0 pages without a visible warning. Its stderr shows an uncaught PIL.Image.DecompressionBombError for 233280000 pixels; the small-image control showed one page.

- Affected Workflow and User Impact: A user receives no explanation for the failed import and cannot tell whether the file is unsupported, too large or still processing.

- Reproducibility: Consistently reproducible

- Verification Method: VM runtime (desktop end-to-end)

### BUG-005: Copying a page pastes internal page serialization into a text editor

- Environment and Preconditions: Pinned PDF Arranger 1.14.0 on Ubuntu 22.04/Xorg; one page selected in a populated window and gedit open as an unrelated plain-text target.

- Steps to Reproduce:
  1. Select a page in PDF Arranger and press Ctrl+C.
  2. Open a blank gedit text document and press Ctrl+V.
  3. Inspect the pasted text; for the control, put OFF004_CONTROL_TEXT on the clipboard and paste it into another gedit document.

- Expected Behavior: Copying a PDF page should not paste PDF Arranger internal serialization or temporary paths into an unrelated text editor.

- Basis for Expected Behavior: Issue #1136 reports the proprietary page protocol appearing in plain-text apps. Its sole comment explains GTK 3 binding constraints on richer formats, but does not establish that internal protocol text is intended user-facing text. The normal gedit paste control verifies that the target editor accepts plain text.

- Actual Behavior: Gedit pasted and saved four lines beginning pdfarranger-clipboard, followed by a hash, an internal /tmp/...pdf path and page transformation values. Clipboard targets included UTF8_STRING and text/plain. The control pasted only OFF004_CONTROL_TEXT.

- Affected Workflow and User Impact: Copying pages into notes, email or other plain-text apps exposes confusing internal paths and serialization instead of useful page content or an empty paste.

- Reproducibility: Consistently reproducible

- Verification Method: VM runtime (desktop end-to-end)

### BUG-006: Shift-click cannot narrow a Select All page range

- Environment and Preconditions: Pinned PDF Arranger 1.14.0 on Ubuntu 22.04/Xorg; a three-page PDF open in a clean app window.

- Steps to Reproduce:
  1. Press Ctrl+A to select all three pages.
  2. Hold Shift and click the first thumbnail.
  3. Compare with clicking first, Shift-clicking last, then Shift-clicking first in the same window.

- Expected Behavior: Shift-clicking first after Select All should narrow the range to page 1, matching a mouse-created range.

- Basis for Expected Behavior: Issue #489 explicitly describes this route; its final reporter comment clarifies that all pages remain selected after Ctrl+A→Shift-click first, whereas a mouse-created range should narrow to the clicked endpoint. The same-window mouse control demonstrates that Shift-click can perform this narrowing.

- Actual Behavior: All three pages stayed highlighted and status stayed Selected pages: 1-3 / 3 after the target action. The mouse-anchor control finished with only page 1 selected and status Selected pages: 1 / 3.

- Affected Workflow and User Impact: A user trying to narrow a selection may inadvertently apply later page operations to every page.

- Reproducibility: Consistently reproducible

- Verification Method: VM runtime (desktop end-to-end)

### BUG-007: Undo restores page order but leaves a false unsaved-changes warning

- Environment and Preconditions: Pinned PDF Arranger 1.14.0 on Ubuntu 22.04/Xorg; open the supplied three-page PDF in a fresh window with no unsaved asterisk.

- Steps to Reproduce:
  1. Drag page 1 after page 3 and verify the order is 2,3,1.
  2. Press Ctrl+Z and verify the original 1,2,3 order returns.
  3. Close the window and compare with closing a fresh unchanged window of the same PDF.

- Expected Behavior: Undoing the only page move should restore the clean document state, and closing should not ask to save changes.

- Basis for Expected Behavior: A maintainer in the complete #1363 discussion explicitly observed that Undo does not correctly clear the unsaved state. The fresh unchanged window is a matched close control.

- Actual Behavior: After Undo restored the original order, the title still carried an asterisk and closing displayed Save changes before quitting. The unchanged control closed without a prompt.

- Affected Workflow and User Impact: Users are asked to save or discard an edit that has already been undone, creating a misleading warning and unnecessary risk of overwriting the file.

- Reproducibility: Consistently reproducible

- Verification Method: VM runtime (desktop end-to-end)

### BUG-008: Paper size resets after a print job in the same session

- Environment and Preconditions: Pinned PDF Arranger 1.14.0 on Ubuntu 22.04/Xorg. Configure a CUPS PDF virtual printer with default A4 paper, and open the supplied four-a4.pdf.

- Steps to Reproduce:
  1. Open Print, select the CUPS PDF destination and confirm Page Setup initially shows its A4 default.
  2. Change Paper size to A5 and click Print; verify the resulting PDF is A5 (421 x 595 pt).
  3. Without closing PDF Arranger, open Print again in the same window and inspect Page Setup.
  4. For comparison, print A5 from gedit to that same destination and reopen its Print dialog in the same gedit session.

- Expected Behavior: A non-default paper size used for a completed print job should remain selected for the next print job in the same session.

- Basis for Expected Behavior: Issue #1446 explicitly requests same-session paper-size retention on PDF Arranger 1.14.0. The same CUPS destination and GTK print UI in gedit retain A5 across a real print and reopening, establishing a local behavior control.

- Actual Behavior: The PDF Arranger job produced a two-page A5 PDF, but the next print dialog reverted to A4. Gedit retained A5 after its A5 job. The initial A4 printer default was correctly honored in PDF Arranger.

- Affected Workflow and User Impact: Repeated jobs on non-default paper require manual correction and may use the wrong paper size when the reset is missed.

- Reproducibility: Consistently reproducible

- Verification Method: VM runtime (desktop end-to-end)

### BUG-009: Merging outlines drops an external website bookmark on Save As

- Environment and Preconditions: Pinned PDF Arranger 1.14.0 (commit 594f7d91a7e63483b312f831514ec8c89bf36522) on Ubuntu 22.04/Xorg with pikepdf 9.11.0. Open the supplied one-page PDF with an internal bookmark and an external https://example.org/ bookmark.

- Steps to Reproduce:
  1. With Preserve document information from the first file opened checked, use Save As to create gui-default.pdf.
  2. Open Preferences, uncheck that option, and Save As gui-merged.pdf without editing the page.
  3. Inspect the two PDF outline lists and compare them to the supplied source.

- Expected Behavior: The unchecked preference's documented merge-outlines mode should retain both bookmarks from the sole input document.

- Basis for Expected Behavior: The archived PDF Arranger User Manual says unchecked merges outlines from all documents. No page operation listed in its outline-loss caveat was performed. The checked same-input GUI control preserves both bookmarks.

- Actual Behavior: The checked GUI save retains both Internal page and External website; the unchecked GUI save retains only Internal page. Its external /URI-action bookmark is missing.

- Affected Workflow and User Impact: The resulting PDF silently loses an external navigation bookmark.

- Reproducibility: Consistently reproducible

- Verification Method: VM runtime (desktop end-to-end)

### BUG-010: Editing unequal split widths through zero leaves an underfilled total and creates a full page plus a half-page

- Environment and Preconditions:
  Pinned PDF Arranger 1.14.0 on Ubuntu 22.04/Xorg. The same valid one-page Letter edit.pdf was opened in separate target and control GUI windows; a direct installed-component probe supplied code-path confirmation.

- Steps to Reproduce:
  1. Open the same valid one-page Letter PDF in the fixed GUI and select its page.
  2. Open Edit > Split Pages and uncheck Equal column width.
  3. Change the first column width to 100%, then change it back to 50%; observe the second column remain at 0%.
  4. Accept the dialog, save the resulting PDF and inspect its page boxes.
  5. In a fresh window with the same input, directly set the first unequal column width to 75%, confirm the displayed 75%/25% split, save and inspect the output boxes.

- Expected Behavior:
  Unequal-column editing should maintain the intended 100% total, or reject an inconsistent split before creating output; it should not silently turn a zero-width column into an uncropped full page.

- Basis for Expected Behavior:
  The actual installed splitter.py states at line 120: Unevenly sized tiles. Fix the sum to match 100. The normal 75% edit also automatically gives 25% for the other column and produces complementary output.

- Actual Behavior:
  Target GUI displayed 50%/0%, then showed two pages. Its saved PDF contains a full 612x792 pt first page and a right-half 306x792 pt second page. The installed component calculates only [.5,1] in this state, leaving the original page uncropped.

- Affected Workflow and User Impact:
  Changing split sizes back from a boundary value creates overlapping full-plus-half page output instead of a complementary split. The user must repair the column values or redo the split.

- Reproducibility:
  Consistently reproducible
