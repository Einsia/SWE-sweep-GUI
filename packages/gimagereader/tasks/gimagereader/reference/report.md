# Bug QA Report

## Basic Information

- Software Under Test: gImageReader
- Software Version: 3.4.3 (source commit 43baf89546cb0f7574836e6dce6e9f6403472567)
- Shared Test Environment: Ubuntu 22.04.3, Xorg, Qt5 frontend; fixed deployment test VM.

## Bug List

### BUG-001: Adding a text block to a zero-based hOCR page does not persist

- Environment and Preconditions:
  Open the attached 005.hocr.html together with 005.jpg. Its ocr_page title contains ppageno 0. The control file 005-onebased-control.hocr.html differs only by ppageno 1.

- Steps to Reproduce:
  1. In the Qt GUI Output pane, open 005.hocr.html and expand its page in the hOCR tree.
  2. Right-click the page, select Add text block, and draw a rectangle near the lower-right blank region of the displayed page.
  3. Select another tree node and inspect the tree and rectangle. Clear output and repeat with 005-onebased-control.hocr.html.

- Expected Behavior:
  The newly drawn text block remains in the hOCR tree after selection changes for a valid zero-based page.

- Basis for Expected Behavior:
  The hOCR page number is zero-based; the application itself writes ppageno as page minus one. The Output editor offers Add text block for a page, and the 2_Usage.md hOCR editing workflow describes tree editing.

- Actual Behavior:
  With ppageno 0, a rectangle appeared temporarily, but no new Text block row was added; after selecting another node the rectangle disappeared. With the one-attribute ppageno 1 control, a new Text block row appeared in the same tree.

- Affected Workflow and User Impact:
  The tested hOCR page could not retain a newly added OCR text region in the editor; the control did retain one.

- Reproducibility:
  Consistently reproducible

### BUG-002: hOCR PDF export stalls while fetching the source image

- Environment and Preconditions:
  Open 005.hocr.html, which references the available 005.jpg image. In Export to PDF select PoDoFo, PDF with invisible text overlay, Color, and 300 DPI.

- Steps to Reproduce:
  1. In the Qt GUI Output pane, open 005.hocr.html and confirm that the source image and OCR text load.
  2. Choose Export > Export to PDF, set PDF with invisible text overlay and the settings above, and save as 753-overlay.pdf.
  3. Observe the status and saved file. For an input control, export the same hOCR document via Export to plain text.

- Expected Behavior:
  The PDF export completes and creates a renderable PDF with the page image and invisible searchable text.

- Basis for Expected Behavior:
  The Export to PDF dialog explicitly offers PDF with invisible text overlay; 2_Usage.md describes PDF output from hOCR. A 67-byte PDF header is not a completed PDF document.

- Actual Behavior:
  After 16 seconds the GUI still showed Exporting to PDF; the output was 67 bytes and not renderable. The application log reported QMetaMethod::invoke: Dead lock detected in BlockingQueuedConnection: Receiver is HOCRPdfPrinter. A separate default PDF mode attempt remained stalled after about two minutes with another 67-byte file. The same hOCR exported to a readable 164-byte text file.

- Affected Workflow and User Impact:
  The observed export attempts did not produce a usable PDF, preventing the requested searchable PDF from being saved.

- Reproducibility:
  Consistently reproducible

### BUG-003: Editing a property of selected hOCR lines silently changes only one line

- Environment and Preconditions:
  Open two-lines.hocr.html with scan.png in the Qt5 hOCR editor. Both Textline rows contain three words with x_fsize 12.

- Steps to Reproduce:
  1. Ctrl-select the two Textline rows in the Output tree; verify both rows are highlighted.
  2. Edit the enabled x_fsize field in Properties from 12 to 24 and press Enter.
  3. Select each line separately and inspect x_fsize. For a control, reload the fixture, select only the first line, set x_fsize to 30, and inspect both lines.

- Expected Behavior:
  The accepted edit applies the size to both selected lines, or the editor clearly prevents a multi-line edit.

- Basis for Expected Behavior:
  The Output tree visibly selects both lines while the shared x_fsize field remains editable. The issue report describes this precise multi-selection workflow; a property edit should not silently leave part of the selection unchanged.

- Actual Behavior:
  After the two-line edit, the first line still showed x_fsize 12 and the second showed 24. With only the first line selected in the control, its x_fsize changed from 12 to 30 while the second remained 12.

- Affected Workflow and User Impact:
  Bulk correction of OCR font size can leave selected lines with different sizes without warning, requiring users to check and edit each line separately.

- Reproducibility:
  Consistently reproducible

### BUG-004: Clicking a word on the hOCR page fails to select its tree entry

- Environment and Preconditions:
  Open 005.hocr.html with 005.jpg in the Qt5 Output editor. Expand the first Text block, Paragraph, and Textline to expose JAN and VAN. Select JAN in the tree.

- Steps to Reproduce:
  1. Click the visible VAN word on the central page image and inspect the highlighted row in the Output tree.
  2. As a control, click VAN directly in the Output tree and confirm its image region highlights.
  3. Click the visible JAN word on the page image and inspect the highlighted tree row again.

- Expected Behavior:
  Clicking a word on the hOCR page selects that OCR word in the document tree.

- Basis for Expected Behavior:
  The Output tree and page display represent the same hOCR words and bounding boxes; issue #732 states this canvas-to-tree navigation expectation. The application already highlights the page region when a tree word is selected.

- Actual Behavior:
  Clicking VAN on the page left JAN selected in the tree. Directly selecting VAN in the tree highlighted VAN on the page. Clicking JAN on the page then left VAN selected in the tree.

- Affected Workflow and User Impact:
  Spatial navigation from the scanned page to an OCR word fails; users must locate and select words in the tree before editing them.

- Reproducibility:
  Consistently reproducible

### BUG-005: A newly inserted hOCR word is saved after the last word instead of at its page position

- Environment and Preconditions:
  In gImageReader 3.4.3 Qt5, open the attached 005-onebased-control.hocr.html and matching 005.jpg in the hOCR Output editor. The first line contains JAN, VAN, HELSING in order.

- Steps to Reproduce:
  1. Expand the first Text block, Paragraph and Textline in the Output tree.
  2. Choose Add Word from the first line's context menu. Draw a box in the gap between JAN and VAN (image coordinates approximately x=489–536, y=239–336) and enter X.
  3. Inspect the tree order, then choose Save as hOCR text and save 757-added-word.hocr.html. Inspect the first OCR line in the saved file.

- Expected Behavior:
  The new X word appears between JAN and VAN in the tree and saved hOCR reading order, matching its position on the page.

- Basis for Expected Behavior:
  The Output editor presents OCR words in a line's reading order; the original JAN, VAN, HELSING words follow their left-to-right boxes. Issue #757 identifies insertion between recognized words as a supported editing need and reports the wrong export order.

- Actual Behavior:
  The tree listed JAN, VAN, HELSING, X. The saved hOCR line also contains JAN, VAN, HELSING, X, although X's saved bounding box spans x=489–536 between JAN (306–486) and VAN (536–713). The original three words remained present and ordered.

- Affected Workflow and User Impact:
  Correcting OCR by inserting a missed word within a line produces a document with incorrect reading order; downstream extraction or search uses the wrong sequence.

- Reproducibility:
  Consistently reproducible

### BUG-006: Splitting a right-to-left hOCR word puts its halves in reversed page positions

- Environment and Preconditions:
  In gImageReader 3.4.3 Qt5, load 550-rtl2.hocr.html and matching 550-rtl.png. The first word is Hebrew שלום with paragraph language heb and bbox x=306–505. For control, use 550-ltr2.hocr.html and 550-ltr.png, where ABCD has the same box. The attached hOCR uses ppageno 1, an app-accepted page mapping that permits this editor action in the fixed build.

- Steps to Reproduce:
  1. Enable Show proofread widget, select the first word, place the caret between its second and third logical characters, and press Ctrl+D.
  2. Save the RTL hOCR as 550-rtl2-split.hocr.html and compare the two new word boxes with the original word's right-to-left visual order.
  3. Repeat the same midpoint split and save on the matched ABCD control.

- Expected Behavior:
  The first logical half of the Hebrew word, של, occupies the right half of the original box and ום the left half. In the Latin control AB belongs left and CD right.

- Basis for Expected Behavior:
  Hebrew is read right-to-left, while Latin is read left-to-right. Ctrl+D divides an OCR word at the caret; the saved child bounding boxes should cover the corresponding visible character halves. Issue #550 describes the misplaced RTL boxes.

- Actual Behavior:
  The saved RTL hOCR has של at x=306–416 (left) and ום at x=417–505 (right), reversing their visual positions. The Latin control saves AB at x=306–399 (left) and CD at x=400–505 (right). Both outputs are valid hOCR files.

- Affected Workflow and User Impact:
  When proofreading a right-to-left OCR document, splitting a merged word assigns each part to the wrong part of the image. Further box editing and saved hOCR geometry become misleading. This observation is scoped to the attached one-based page; the standard zero-based page is blocked earlier by the separate page-mapping fault.

- Reproducibility:
  Consistently reproducible

### BUG-007: Saving hOCR changes photo and separator regions into generic graphics

- Environment and Preconditions:
  In the fixed gImageReader 3.4.3 Qt5 GUI, open 005-onebased-control.hocr.html with 005.jpg. The hOCR page contains an ocr_separator region at bbox 2 619 7 2485 and an ocr_photo region at bbox 0 0 1590 2487.

- Steps to Reproduce:
  1. Open the attached hOCR file in the Output pane without editing either region.
  2. Choose Save as hOCR text and save it as 705-roundtrip.hocr.html.
  3. Compare the two region classes and bounding boxes in the input and saved hOCR.

- Expected Behavior:
  A no-edit save preserves the separator and photo region classes in the hOCR document.

- Basis for Expected Behavior:
  ocr_separator and ocr_photo are distinct hOCR layout classes. Saving an opened document without editing those regions should retain their types; the later c05e8c8 repair explicitly handles both classes.

- Actual Behavior:
  The saved 4,481-byte hOCR contains class="ocr_graphic" for both matching regions: the former separator remains at bbox 2 619 7 2485 and the former photo remains at bbox 0 0 1590 2487. The saved document still contains JAN, VAN, and HELSING with their boxes, so the save itself completed.

- Affected Workflow and User Impact:
  Photo and page-separator annotations silently lose their type when an hOCR document is opened and saved, reducing the layout information available for later editing and hOCR consumers.

- Reproducibility:
  Consistently reproducible

### BUG-008: Replace All with an empty search string corrupts every hOCR word

- Environment and Preconditions:
  In the fixed gImageReader 3.4.3 Qt5 GUI, open the attached one-page 005-onebased-control.hocr.html with 005.jpg in the hOCR Output editor. The input has 19 OCR words; the Find and Replace panel is visible.

- Steps to Reproduce:
  1. Leave the search field empty, enter QZ in the replacement field, and click Replace All.
  2. Save as empty-search-replace.hocr.html and inspect the OCR word text.
  3. For a control, reload the unchanged input, replace JAN with JUNO using the same button, and save as nonempty-search-control.hocr.html.

- Expected Behavior:
  Replace All rejects an empty search expression or leaves the OCR text unchanged. A nonempty search only changes matching text.

- Basis for Expected Behavior:
  An empty search string identifies no user-selected text to replace. The Find and Replace control is for substituting matches, while the fixed source passes the empty string into per-word contains/replace without a guard.

- Actual Behavior:
  The blank-query action changed all 19 words and inserted QZ 159 times in the saved hOCR, including JAN becoming QZJQZAQZNQZ and VAN becoming QZVQZAQZNQZ. The nonempty JAN→JUNO control changed only the first word; VAN remained VAN. Both saved files parse as hOCR.

- Affected Workflow and User Impact:
  An accidental Replace All with a blank search field silently alters every OCR word, and saving persists the corrupted transcription. The observation is limited to the tested hOCR editor.

- Reproducibility:
  Consistently reproducible

### BUG-009: Closing an earlier plain-text tab marks the wrong tab as unsaved

- Environment and Preconditions:
  Use the fixed gImageReader 3.4.3 Qt5 GUI on Ubuntu 22.04.3/Xorg. Select Plain text OCR mode, show Output, and create three empty tabs named Untitled 1, Untitled 2, and Untitled 3.

- Steps to Reproduce:
  1. Close the empty Untitled 1 tab.
  2. Select Untitled 2 and type TAB2_ONLY_CHANGED_025; do not edit Untitled 3.
  3. Inspect both tab labels, then switch OCR mode to display the list of unsaved documents.

- Expected Behavior:
  Untitled 2 alone shows an unsaved-change asterisk, matching the document that the save prompt identifies. Untouched Untitled 3 remains unmarked.

- Basis for Expected Behavior:
  The asterisk is the editor's modified-document indicator. The fixed source attaches the indicator to QTextDocument::modificationChanged and contentsChanged, while the save prompt checks each document's modified flag directly.

- Actual Behavior:
  The text appeared in Untitled 2 but its label had no asterisk; untouched Untitled 3 showed an asterisk. The mode-switch save prompt listed only Untitled 2 as unsaved. In the fixed source, the callback captures the tab's creation index, which becomes stale after a prior tab is removed.

- Affected Workflow and User Impact:
  With multiple plain-text OCR results open, closing an earlier tab makes unsaved indicators point at the wrong result. A user can overlook changes in the edited tab or act on the wrong tab when deciding what to save.

- Reproducibility:
  Reproduced

### BUG-010: Saving hOCR with an ampersand in the image filename makes the document unopenable

- Environment and Preconditions:
  In the fixed gImageReader 3.4.3 Qt5 GUI on Ubuntu 22.04.3/Xorg, open the attached valid one-page 005-ampersand.hocr.html alongside its source image A&B.jpg. The input contains 19 OCR words and encodes the filename ampersand as &amp; in its title attribute. The control uses byte-identical 005.jpg and otherwise identical hOCR.

- Steps to Reproduce:
  1. Open 005-ampersand.hocr.html and confirm A&B.jpg and its OCR page are displayed.
  2. Click Save as hOCR text and save to a new file named amp-saved.hocr.html. Clear the Output pane, then open that saved file.
  3. Repeat opening, saving, clearing, and reopening with 005-onebased-control.hocr.html and 005.jpg; save the control as amp-control-saved.hocr.html.

- Expected Behavior:
  Both valid inputs save as valid hOCR that the same application can reopen. The image filename should remain intact and escaped in the serialized attribute.

- Basis for Expected Behavior:
  The application successfully opens the target input and offers Save as hOCR text. Ampersand is a valid filename character, and the original hOCR has a properly encoded attribute. A save operation must not turn an openable document into invalid markup.

- Actual Behavior:
  The target saved file contains raw image './fixtures/A&B.jpg' in a double-quoted title attribute. XML parsing fails at line 10 column 58, and the GUI reports that the file is not valid hOCR HTML. The ordinary-filename control saves, parses, and reopens with all 19 OCR words.

- Affected Workflow and User Impact:
  Saving a proofreading project tied to an image named with & destroys the saved hOCR's reopenability. The confirmed trigger is the source-image attribute; this report does not assert all attribute characters or all exporters are affected.

- Reproducibility:
  Reproduced

### BUG-011: A quoted semicolon in an hOCR image filename prevents the page image from loading

- Environment and Preconditions:
  Use the installed fixed gImageReader 3.4.3 Qt5 binary on Ubuntu 22.04.3/Xorg. The attached 005-semicolon.hocr.html is valid XML/hOCR and points to the existing A;B.jpg in its quoted image attribute. Its 005-onebased-control.hocr.html control points to byte-identical 005.jpg. Both have 19 OCR words.

- Steps to Reproduce:
  1. Start a fresh gImageReader Qt5 process with 005-semicolon.hocr.html and select the page in the hOCR Output tree.
  2. Inspect the page label, image property, Sources list, and canvas.
  3. Start another fresh process with 005-onebased-control.hocr.html, select its page, and compare the same UI elements.

- Expected Behavior:
  The quoted image value A;B.jpg is treated as one filename. Its existing source image loads in the Sources list and canvas, as the ordinary-name control does.

- Basis for Expected Behavior:
  The path A;B.jpg is a valid filename and is enclosed in quotes within a valid XML title attribute. The application supports opening hOCR files with their referenced source images. Separators inside a quoted value must remain part of that value.

- Actual Behavior:
  The target page tree label became A [1] and its image property was cut to '/home/qa/output/verification/fixtures/A'; the Sources list stayed empty and the canvas blank. The ordinary-name control loaded 005.jpg and displayed the page. The fixed source splits the title attribute on every semicolon, including the one inside the quoted filename.

- Affected Workflow and User Impact:
  A valid hOCR project whose source image has a semicolon in its name cannot display the image during proofreading. This occurs on import before a save operation.

- Reproducibility:
  Reproduced

### BUG-012: A failed plain-text write silently marks output as saved

- Environment and Preconditions:
  Use the installed fixed gImageReader 3.4.3 Qt5 GUI on Ubuntu 22.04.3/Xorg in Plain text mode. In a guest-local test directory, create full.txt as a symbolic link to Linux /dev/full. This device permits open but rejects writes with ENOSPC. Use control.txt as a regular file in the same directory.

- Steps to Reproduce:
  1. Type WRITE_CHECK_OFF025_20261119 into a new plain-text Output tab; confirm its label has an unsaved asterisk.
  2. Click Save Output, enter the path of full.txt, and confirm the overwrite prompt. Observe the resulting tab label and any error message.
  3. In a fresh blank tab, type the same text and save it to regular control.txt using the same Save Output command. Inspect the saved control file and tab label.

- Expected Behavior:
  The failed-write target reports an error and keeps the document marked unsaved. The regular control writes the exact text and clears the unsaved indicator.

- Basis for Expected Behavior:
  Save Output promises to persist the editor text. A successful file open does not guarantee a successful write; QFile::write reports failure separately. The normal control demonstrates that the same GUI save workflow can persist this input.

- Actual Behavior:
  After saving to full.txt, the dialog closed without an error and the tab became full.txt without an asterisk, although full.txt still pointed to /dev/full and no text was persisted. The control created a 27-byte regular file containing WRITE_CHECK_OFF025_20261119. The fixed source discards QFile::write's return before clearing the modified flag and returning success.

- Affected Workflow and User Impact:
  A late write failure, including a full destination filesystem, can make gImageReader indicate that plain-text OCR results were saved when they were not. The user can then close the tab without an unsaved warning and lose the only copy. This report covers the plain-text writer and one deterministic ENOSPC surrogate.

- Reproducibility:
  Reproduced

### BUG-013: Plain-text Replace all changes text outside the selected region

- Environment and Preconditions:
  Use the installed fixed gImageReader 3.4.3 Qt5 GUI on Ubuntu 22.04.3/Xorg in Plain text mode. Enter two lines in the Output editor: target target, then needle. Select only the first line, including its space but excluding the newline and second line.

- Steps to Reproduce:
  1. Open Find and Replace with the first line selected. Enter needle as the search text and target target as the replacement text; click Replace all.
  2. Inspect the two lines and occurrence tooltip.
  3. Reset the same two-line content and first-line selection. Keep search needle, change the replacement only to OTHER, click Replace all, and compare.

- Expected Behavior:
  Replace all respects the selected text region. Needle is outside that region, so neither the target nor control should alter the second line.

- Basis for Expected Behavior:
  The plain-text editor visibly retains the first-line selection. Its fixed implementation uses regionBounds to limit search and replacement, and the control shows zero replacements with the same selection and search term. Replacement text should not change the search scope.

- Actual Behavior:
  With replacement target target, the unselected second line changed from needle to target target and the GUI reported one occurrence replaced. With replacement OTHER, the second line stayed needle and the GUI reported zero. The fixed source resets regionBounds to the entire document when selectedText equals the replacement string.

- Affected Workflow and User Impact:
  A user replacing text within a selected OCR passage can unexpectedly alter other passages if the replacement matches the selected passage. This report covers the exact-match replacement condition in the plain-text editor.

- Reproducibility:
  Reproduced

### BUG-014: Two-axis hOCR scan resolution makes ODT export render as a blank page

- Environment and Preconditions:
  Use the installed fixed gImageReader 3.4.3 Qt5 GUI on Ubuntu 22.04.3/Xorg. The attached 005.hocr.html and 005.jpg form a valid image-bearing hOCR page whose title includes scan_res 300 300. The attached 005-scanres-control.hocr.html differs only by using scan_res 300.

- Steps to Reproduce:
  1. Open 005.hocr.html in the hOCR Output editor and choose Export to ODT; save the result as 614-test.odt.
  2. Open 005-scanres-control.hocr.html in the same installed GUI and export it as scanres-control.odt.
  3. Inspect each ODT's content.xml page width and height. Open or render both ODTs with LibreOffice; compare first-page content and page size.

- Expected Behavior:
  A valid two-axis scan_res value of 300 300 should yield finite page dimensions of about 5.30 by 8.29 inches for the 1590 by 2487 pixel page, preserving its visible image in the ODT output.

- Basis for Expected Behavior:
  The hOCR page supplies horizontal and vertical scan resolution at 300 DPI. The fixed GUI offers Export to ODT for this page. With only the resolution title shortened to a single 300 value, that same exporter writes the expected finite dimensions and LibreOffice renders the page image.

- Actual Behavior:
  The original target ODT writes fo:page-width="infin" and fo:page-height="infin". LibreOffice converts it to an A4 PDF whose first page renders blank. The one-token control ODT writes 5.30333in by 8.29333in, and its converted page visibly contains the scanned image. The fixed source calls toInt on the entire '300 300' string, then divides page dimensions by the resulting zero.

- Affected Workflow and User Impact:
  An ODT export can appear to finish while its page geometry is invalid and the source image disappears in a common viewer. The observed failure occurs when the hOCR scan resolution contains two axis values.

- Reproducibility:
  Reproduced

### BUG-015: ODT export shrinks hOCR words without x_fsize to an unreadable size

- Environment and Preconditions:
  Use the installed fixed gImageReader 3.4.3 Qt5 GUI on Ubuntu 22.04.3/Xorg. Open the attached odt-font-missing.hocr.html and its white odt-font-blank.png source image. It has one HELLO word with DejaVu Sans but no optional x_fsize. The control hOCR differs only by adding x_fsize 24 to that word.

- Steps to Reproduce:
  1. In the hOCR Output editor, open odt-font-missing.hocr.html and export it as odt-font-missing.odt.
  2. Open odt-font-control.hocr.html in the same GUI and export it as odt-font-control.odt.
  3. Inspect each ODT's content.xml font size and render the first page in LibreOffice at the same scale.

- Expected Behavior:
  The word remains legible in the ODT when an optional hOCR font-size field is absent; the exporter should use a nonzero fallback size.

- Basis for Expected Behavior:
  Both valid hOCR files load in the fixed editor with the same word, image, page geometry, resolution and font family. The one-attribute control produces normal 24-point output. The ODT export action promises a readable document and no error is shown.

- Actual Behavior:
  The target ODT contains HELLO but writes fo:font-size="0pt". LibreOffice renders it only a few pixels wide. The control ODT writes 24pt and renders HELLO at a normal readable size. Fixed source converts the absent x_fsize to 0 and writes that value directly to the ODT style.

- Affected Workflow and User Impact:
  Users exporting hOCR that lacks optional x_fsize receive text that appears nearly absent in an ODT viewer despite a successful export. The test uses finite 300 DPI resolution.

- Reproducibility:
  Reproduced

### BUG-016: ODT export omits graphics nested inside an hOCR content area

- Environment and Preconditions:
  Use the fixed gImageReader 3.4.3 Qt5 GUI on Ubuntu 22.04.3/Xorg. Both attached hOCR files use the same odt-graphic-source.png with a red square, a HELLO word, scan_res 300 and ppageno 1. In odt-graphic-nested.hocr.html the graphic is inside a text-containing ocr_carea; the control moves only that graphic to page level.

- Steps to Reproduce:
  1. Open odt-graphic-nested.hocr.html in the hOCR Output editor and export it as odt-graphic-nested.odt.
  2. Open odt-graphic-control.hocr.html in the same GUI and export it as odt-graphic-control.odt.
  3. Compare each ODT's Pictures entries and content.xml image reference, then render both first pages at the same scale.

- Expected Behavior:
  The graphic region remains embedded and visible in ODT output under either accepted hOCR hierarchy.

- Basis for Expected Behavior:
  Both valid XML hOCR files load in the fixed editor and point to the same available image and graphic bounding box. The page-level control embeds and renders that same graphic. A text-containing carea can include a graphic alongside its OCR text without changing the source image.

- Actual Behavior:
  The nested target ODT contains no Pictures entry and writes xlink:href="" for its image; the red block is absent from the rendered page. The page-level control contains one Pictures PNG, a nonempty image href and a visible red block. HELLO remains in both. The fixed exporter collects images only from direct page children while its later ODT writer descends into the nested graphic.

- Affected Workflow and User Impact:
  ODT export silently drops nontext content inside an OCR content area. Users can lose diagrams or photos in an editable copy despite a successful export. The test uses finite resolution and explicit font size.

- Reproducibility:
  Reproduced

### BUG-017: A dotted image filename opens another image's hOCR companion

- Environment and Preconditions:
  Use the fixed gImageReader 3.4.3 Qt5 GUI on Ubuntu 22.04.3/Xorg. Place the attached byte-identical scan.jpg and scan.page.jpg images with their separate valid scan.html and scan.page.html hOCR companions in one directory, then add both images as Sources.

- Steps to Reproduce:
  1. Select scan.page.jpg in the Sources list and click the small output-link icon at the right of its row; inspect the loaded hOCR page label.
  2. Click the output-link icon for scan.jpg as a normal control and inspect its hOCR page label.
  3. Use Open hOCR File to load scan.page.html directly; verify the page then identifies scan.page.jpg.

- Expected Behavior:
  The link beside scan.page.jpg opens scan.page.html and the link beside scan.jpg opens scan.html. The complete image stem before the final .jpg extension identifies each companion.

- Basis for Expected Behavior:
  The app's hOCR Save dialog derives its suggested output stem with completeBaseName. Each supplied hOCR file is valid and points to its matching JPEG; direct opening of scan.page.html works. A source-row link should not select a different image's OCR output.

- Actual Behavior:
  Clicking scan.page.jpg's link loaded an hOCR page labelled scan.jpg [1], the same file opened by the scan.jpg control link. Directly opening scan.page.html then displayed scan.page.jpg [1] and its correct image attribute. Fixed SourceManager uses QFileInfo::baseName, truncating scan.page.jpg to scan before looking for .html.

- Affected Workflow and User Impact:
  Two images whose names share the text before a dot can be paired with the same OCR document through the Sources list. Users may edit or save text against the wrong image without an error. The observed case is wrong companion selection; no separate missing-link case is counted.

- Reproducibility:
  Reproduced

### BUG-018: Exported ODT is classified as ZIP because its mimetype entry is compressed

- Environment and Preconditions:
  Use the fixed gImageReader 3.4.3 Qt5 GUI on Ubuntu 22.04.3/Xorg. The attached odt-font-control.hocr.html and source PNG have one HELLO word, finite 300 DPI and explicit 24pt font. The GUI-generated odt-font-control.odt is the target. A payload-identical control archive stores its mimetype entry without compression.

- Steps to Reproduce:
  1. Open the hOCR fixture in the fixed GUI and choose Export to ODT, saving odt-font-control.odt.
  2. Inspect the first ZIP entry's compression method and run file --mime-type on the exported ODT.
  3. Repeat file --mime-type on odt-package-stored-control.odt, whose entry names and uncompressed bytes match the target and whose mimetype entry alone is stored uncompressed.

- Expected Behavior:
  An ODT package stores its leading mimetype entry uncompressed, allowing a content-based detector to report application/vnd.oasis.opendocument.text without relying on the .odt suffix.

- Basis for Expected Behavior:
  The OpenDocument package convention reserves an uncompressed leading mimetype entry for format identification. The packaging-only control has the same document payload and is identified as ODT. The fixed export code writes mimetype through QuaZip with default compression.

- Actual Behavior:
  The fixed GUI ODT's first mimetype entry is deflated, and file --mime-type reports application/zip. The identical-payload control has a stored mimetype entry and reports application/vnd.oasis.opendocument.text. Both open in LibreOffice and retain HELLO.

- Affected Workflow and User Impact:
  Content-based file handlers and upload validators can route the exported document as a ZIP archive instead of an ODT document. This claim is limited to classification; it does not assert that LibreOffice cannot open the file or that OCR content is lost.

- Reproducibility:
  Reproduced

### BUG-019: Importing a substitutions list without a final newline truncates its last replacement

- Environment and Preconditions:
  Use the fixed gImageReader 3.4.3 Qt5 GUI on Ubuntu 22.04.3/Xorg in Plain text mode. The attached UTF-8 substitution lists both contain the single tab-separated rule ALPHA to BETA; subst-no-newline.txt ends immediately after BETA, while subst-with-newline.txt has one final LF. Enter ALPHA ALPHA in a plain-text Output tab.

- Steps to Reproduce:
  1. Open Substitutions and import subst-with-newline.txt. Confirm that its Replace with cell reads BETA; click Apply and inspect the Output text.
  2. Restore ALPHA ALPHA, open Substitutions and import subst-no-newline.txt. Confirm that its Replace with cell reads BET; click Apply and save the Output text to subst-no-newline-output.txt.
  3. Compare the two input byte sequences, the table cells, and the target saved text.

- Expected Behavior:
  Both files import the complete BETA value, because a text file's last line need not end in LF. Applying either rule produces BETA BETA.

- Basis for Expected Behavior:
  The Substitutions dialog promises to import the two tab-separated fields. The only control difference is a final LF, which is a line terminator rather than part of the replacement value. The fixed parser removes one character unconditionally after readLine.

- Actual Behavior:
  The LF-terminated control displayed BETA and changed ALPHA ALPHA to BETA BETA. The no-LF target displayed BET and changed the same text to BET BET; the saved target file is exactly BET BET. The target replacement lost its final A during import, before Apply.

- Affected Workflow and User Impact:
  Importing a valid final substitution rule can silently alter its replacement value. Users who apply the list to OCR text may persist unintended changes across every matching occurrence.

- Reproducibility:
  Reproduced

### BUG-020: Removing multiple selected substitution rules leaves one selected rule behind

- Environment and Preconditions:
  Use the fixed gImageReader 3.4.3 Qt5 GUI on Ubuntu 22.04.3/Xorg in Plain text mode. Import the attached subst-three-rows.txt into Substitutions; it contains FIRST to one, MIDDLE to two, and LAST to three as three distinct LF-terminated rows.

- Steps to Reproduce:
  1. In the Substitutions table, select FIRST and Ctrl-select LAST. Confirm both nonadjacent rows are highlighted, then click Remove.
  2. Inspect the remaining rows. Reimport the same three-row file, select only LAST and click Remove as a control.

- Expected Behavior:
  Removing the two selected rows leaves only MIDDLE. The single-row control removes LAST and leaves FIRST and MIDDLE.

- Basis for Expected Behavior:
  The dialog offers multiselection and an enabled Remove action. Only highlighted rows should be deleted. The single-row control establishes that Remove can delete LAST from the same imported table.

- Actual Behavior:
  The multiselection action removed FIRST but left LAST alongside MIDDLE, although LAST had been selected. Reimporting the fixture and removing only LAST worked. The fixed source deletes selected row numbers in place; the first deletion shifts later rows before their saved indexes are used.

- Affected Workflow and User Impact:
  A substitution rule the user selected for deletion can remain active and later alter OCR text when the list is applied. Users must inspect or remove rows one at a time to avoid this case.

- Reproducibility:
  Reproduced

### BUG-021: Delete Image hides a source even when the disk file could not be deleted

- Environment and Preconditions:
  Use fixed gImageReader 3.4.3 Qt5 on Ubuntu 22.04.3/Xorg. The attached delete-target.jpg and delete-control.jpg are byte-identical. Place the target in a qa-owned directory with mode 0555 and the control in a qa-owned directory with mode 0755; both files are readable and load in the GUI.

- Steps to Reproduce:
  1. Add delete-target.jpg from the non-writable directory, select its Sources row, click Delete Image, and confirm Yes in the Delete Files dialog.
  2. Check the Sources list and whether the original target JPEG still exists on disk.
  3. Add the byte-identical control JPEG from the writable directory, repeat Delete Image and Yes, and check the control path on disk.

- Expected Behavior:
  A failed disk deletion is reported and not presented as a successful Delete Image action. The writable control should be removed from both the source list and the filesystem.

- Basis for Expected Behavior:
  Delete Image and its confirmation dialog explicitly promise to delete the listed file. The target directory denies qa write access, while the control differs only in parent-directory permission. The fixed source calls QFile::remove but ignores its success result.

- Actual Behavior:
  The target Sources row disappeared without an error, but its 66894-byte JPEG remained at the confirmed guest path. The control row disappeared and its JPEG no longer existed. The target GUI gave no indication that disk deletion had failed.

- Affected Workflow and User Impact:
  Users can mistakenly believe an unwanted or sensitive scanned image has been removed from disk. Because the row disappears, the failed deletion is hidden from the current worklist.

- Reproducibility:
  Reproduced

### BUG-022: ODT export left-aligns a second OCR line inside one paragraph

- Environment and Preconditions:
  Use fixed gImageReader 3.4.3 Qt5 on Ubuntu 22.04.3/Xorg. The two attached hOCR files reference the same odt-font-blank.png. They contain LEFT at x=40 and RIGHT at x=320 on a lower line, both at 8pt; only paragraph grouping differs.

- Steps to Reproduce:
  1. Open odt-lines-one-paragraph.hocr.html in the hOCR Output editor and export it to ODT.
  2. Open odt-lines-two-paragraphs.hocr.html in the same GUI and export it to a second ODT.
  3. Render both ODT first pages at the same scale, or inspect their content.xml frame coordinates and text.

- Expected Behavior:
  Both exports place RIGHT near its hOCR x=320 position on the lower line while LEFT remains near x=40. The two-line paragraph should retain both lines' page positions.

- Basis for Expected Behavior:
  Both legal hOCR inputs give distinct line and word bounding boxes, and the only structural change in the control is paragraph grouping. The fixed exporter writes each paragraph as a positioned frame but writes a line merely as text and a line break, without its own horizontal coordinate.

- Actual Behavior:
  The one-paragraph target has a single frame at x=0.133333in with LEFT and RIGHT separated by a line break; the rendered RIGHT starts at the left edge below LEFT. The two-paragraph control has frames at x=0.133333in and x=1.06667in, and RIGHT renders on the right. Both render without word wrapping.

- Affected Workflow and User Impact:
  ODT export distorts OCR content with indented or differently aligned lines inside one paragraph. Users editing or sharing the exported document receive a layout that differs from the scanned page.

- Reproducibility:
  Reproduced

### BUG-023: Canceling a substitutions file chooser loses the current rules

- Environment and Preconditions:
  Use fixed gImageReader 3.4.3 Qt5 on Ubuntu 22.04.3/Xorg in Plain text mode. In Substitutions, have two current in-memory rules, FIRST -> one and MIDDLE -> two (the attached three-row fixture can be imported and its LAST row removed).

- Steps to Reproduce:
  1. Click Open in Substitutions. At Save List?, click Cancel and verify both current rows remain as a control.
  2. Click Open again, choose Discard at Save List?, then click Cancel in the Open Substitutions List chooser without selecting a file.
  3. Inspect the Substitutions table.

- Expected Behavior:
  Canceling the file chooser without opening a replacement list leaves the current rules available, or explicitly warns that the cancellation will not restore them.

- Basis for Expected Behavior:
  No replacement list was selected. The earlier Cancel control preserves both rules. The file chooser itself offers Cancel, which conventionally abandons the pending Open action; losing current rules at that later point is not disclosed.

- Actual Behavior:
  After the first prompt's Cancel, FIRST and MIDDLE remained. After Discard followed by file-chooser Cancel, the table was empty. Fixed openList calls clearList before showing the chooser, and clearList removes all rows immediately after Discard.

- Affected Workflow and User Impact:
  Users who begin switching substitution lists and then back out of the file chooser lose their unsaved in-memory rules, so later OCR text processing cannot use them unless they reconstruct or reimport the list.

- Reproducibility:
  Reproduced

### BUG-024: A source modified once remains listed after its image file is deleted

- Environment and Preconditions:
  Use fixed gImageReader 3.4.3 Qt5 on Ubuntu 22.04.3/Xorg. Make control.jpg and target.jpg as byte-identical copies of the attached lower.jpg in one writable folder, then add both as sources in the GUI.

- Steps to Reproduce:
  1. Delete the unmodified control.jpg outside gImageReader. Observe and dismiss the Missing File warning; its source row disappears.
  2. Update only target.jpg's modification time outside gImageReader while it remains on disk, then wait for the application to process the change.
  3. Delete target.jpg outside gImageReader, wait again, and compare the source tree with disk file existence.

- Expected Behavior:
  Deleting the modified source also triggers Missing File and removes its row, as the otherwise identical unmodified control does.

- Basis for Expected Behavior:
  Both files are sources in the same folder. The application demonstrated that it detects external deletion of the unmodified control. A harmless prior mtime change does not make a later missing source valid.

- Actual Behavior:
  control.jpg produced a Missing File dialog and disappeared from the source tree. target.jpg received an mtime-only change, was then deleted, and remained as the selected source row without a warning after a further two-second wait. Both disk files were absent. Fixed fileChanged unconditionally removes the file watch after any first change.

- Affected Workflow and User Impact:
  The source list can falsely show an image that has been deleted, so users may navigate to or try to OCR a source that no longer exists.

- Reproducibility:
  Reproduced

### BUG-025: Clear List stops newly created output companions from appearing after a folder is re-added

- Environment and Preconditions:
  Use fixed gImageReader 3.4.3 Qt5 on Ubuntu 22.04.3/Xorg. Prepare two folders, each with the attached identical page.jpg; do not create page.txt until instructed. Keep the application in one session.

- Steps to Reproduce:
  1. Use Sources > Add folder to load the target folder, click Clear List, then add that same folder again.
  2. Create page.txt beside target page.jpg using the attached TXT content. Wait and inspect the source row's output-link column.
  3. Add the fresh control folder once, create its identical page.txt beside its identical page.jpg, then compare the two source rows in the same GUI.

- Expected Behavior:
  After a folder is re-added, creating a matching TXT output should enable the source row's output link, as it does for a newly added folder.

- Basis for Expected Behavior:
  The source list supports clicking a companion output link when a matching TXT or hOCR file exists. Clear List removes the listed sources; re-adding the folder should restore the same monitored workflow. An identically populated fresh-folder control acquired the link.

- Actual Behavior:
  The re-added target page.jpg row stayed without a pencil link after page.txt was created. The fresh control page.jpg row gained its pencil link. Fixed SourceManager.cc removes watched directory paths in clearSources() without clearing m_watchedDirectories; addSources() reinstalls a directory watch only when that retained count becomes one.

- Affected Workflow and User Impact:
  Users who clear and re-add sources cannot access later-created companion output through the source link for that folder in the current session.

- Reproducibility:
  Reproduced

### BUG-026: Plain-text export adds a space before a punctuation-only hOCR word

- Environment and Preconditions:
  Use fixed gImageReader 3.4.3 Qt5 on Ubuntu 22.04.3/Xorg. Place the attached page image beside the two hOCR fixtures. The target separates HELLO, comma, WORLD into adjacent word nodes; the control joins HELLO and comma.

- Steps to Reproduce:
  1. Open punctuation-separate.hocr.html in the hOCR Output pane and use Export > Export to plain text; save the resulting TXT file.
  2. Open punctuation-joined.hocr.html in the same GUI, export it with the same command, and compare the two saved TXT files.

- Expected Behavior:
  Both versions of the same sentence export as HELLO, WORLD without a space before the comma.

- Basis for Expected Behavior:
  The punctuation-only word's bounding box immediately follows HELLO, and the attached-word control exports the intended sentence. Plain-text export should retain readable punctuation placement from legal hOCR word nodes.

- Actual Behavior:
  The target export contains HELLO , WORLD, while the control contains HELLO, WORLD. The fixed exporter inserts a space after every non-last word node, including one preceding a punctuation-only node.

- Affected Workflow and User Impact:
  Users exporting hOCR documents with separately recognized or edited punctuation get altered copyable text and may need manual cleanup before search or downstream processing.

- Reproducibility:
  Reproduced

### BUG-027: Batch ODT export saves an OpenDocument file with a .pdf extension

- Environment and Preconditions:
  Use fixed gImageReader 3.4.3 Qt5 on Ubuntu 22.04.3/Xorg. Put attached example.html and odt-font-blank.png together in a source folder.

- Steps to Reproduce:
  1. Open HOCR Batch Export, choose that source folder, set Format to ODT and leave Group outputs of N lowest levels at 0.
  2. Observe the output preview, click Apply, then inspect the generated .pdf file with a ZIP reader and read its mimetype entry.
  3. As a control, change Format to Plain text with the same folder and group setting; observe its preview and apply it.

- Expected Behavior:
  ODT batch mode should preview and create an .odt file containing an OpenDocument document. Plain text mode should use .txt.

- Basis for Expected Behavior:
  The dialog explicitly labels the target format ODT, and its exporter writes an OpenDocument package. The same dialog correctly gives Plain text output a .txt extension.

- Actual Behavior:
  ODT mode previewed batch-odt-case.pdf and produced that file, but its ZIP mimetype is application/vnd.oasis.opendocument.text. Plain text mode previewed and produced batch-odt-case.txt. The fixed batch dialog's ExportOdt branch assigns .pdf as exportSuffix.

- Affected Workflow and User Impact:
  Batch ODT outputs appear to be PDF files; double-click or downstream extension-based processing may choose a PDF reader and reject the actual ODT content.

- Reproducibility:
  Reproduced

### BUG-028: hOCR plain-text export silently accepts a failed output write

- Environment and Preconditions:
  Use fixed gImageReader 3.4.3 Qt5 on Ubuntu 22.04.3/Xorg. Open attached example.html with its PNG. Disable Open after export. Create a writable symlink named hocr-export-full.txt pointing to /dev/full and keep another ordinary writable output path.

- Steps to Reproduce:
  1. Choose Export to plain text, select hocr-export-full.txt, and confirm replacement of the existing symlink.
  2. Observe whether the GUI reports any write failure after returning to the hOCR editor.
  3. Repeat the same export to a regular hocr-export-control.txt and inspect its bytes. Verify that a seven-byte write to /dev/full fails with ENOSPC.

- Expected Behavior:
  The hOCR text exporter reports a failed write and does not present the operation as successful.

- Basis for Expected Behavior:
  The action is an explicit Export to plain text command. The existing-file dialog accepted the target, but successful open does not guarantee that the text bytes were written; the exporter is responsible for reporting I/O failure.

- Actual Behavior:
  After choosing the /dev/full target, the GUI returned to the editor without an error. The ordinary-file control contained HELLO followed by two newlines (seven bytes); /dev/full rejected a write of those seven bytes. The fixed HOCRTextExporter::run ignores QFile::write's return and returns true.

- Affected Workflow and User Impact:
  When the destination fills or rejects writes, users may believe a text export succeeded even though its output is absent or incomplete.

- Reproducibility:
  Reproduced
