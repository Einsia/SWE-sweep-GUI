# Bug QA Report

## Basic Information

- Software Under Test: Scribus
- Software Version: Scribus 1.7.4.svn, pinned source commit 29a55b66a3a262a28713b9c734ae71a4bb20d533
- Shared Test Environment: Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic x86_64, Xorg/GNOME 1920 × 1080; the pinned Scribus binary loads bundled Qt 6.7.2. Guest system timezone Asia/Hong_Kong; Scripter test commands used TZ=UTC. BUG-001 used the pinned Scribus binary on Ubuntu/Xorg. BUG-012 through BUG-015 use the same pinned binary with Ubuntu dependencies on Xvfb; no desktop guest or full GUI workflow is implied for Scripter checks.

## Bug List

### BUG-001: HTML ordered-list import ignores a nondefault start value

- Environment and Preconditions:
  In Scribus 1.7.4.svn, list-start5.html contains <ol start="5"><li>Alpha target</li><li>Beta target</li></ol>. A companion default list uses the same two-item structure without the start attribute. The check used Scribus's built-in insertHtmlText scripting interface and its PDF export.

- Steps to Reproduce:
  1. Create text frames in Scribus and import list-start5.html and list-default.html with insertHtmlText.
  2. Save the document as html-list-probe.sla, export html-list-probe.pdf, and inspect the rendered numbering and extracted PDF text.

- Expected Behavior:
  The target list should begin at 5 and continue at 6; the default control should begin at 1 and continue at 2.

- Basis for Expected Behavior:
  The HTML ordered-list start attribute supplies the first list item number; the paired control checks ordinary Scribus list numbering through the same importer.

- Actual Behavior:
  The exported target reads '1. Alpha target' and '2. Beta target'. The default control reads '1. Alpha control' and '2. Beta control'. Scribus imported both lists but applied the default start to the target.

- Affected Workflow and User Impact:
  A publisher importing an ordered list that starts mid-sequence gets incorrect numbering in the output and must repair it before publishing.

- Reproducibility:
  Consistently reproducible

### BUG-002: HTML styles imported through Scripter remain hidden in Style Manager until Edit is opened

- Environment and Preconditions:
  A new A4 Scribus document has a target text frame and a plain control frame. html-import-target.html contains an h1 heading and a p paragraph; html-import-control.html contains a plain p paragraph. The target is imported through the built-in insertHtmlText scripting interface.

- Steps to Reproduce:
  1. In Scribus Scripter, call insertHtmlText on html-import-target.html and on html-import-control.html in separate frames, then query getParagraphStyles().
  2. Open Edit > Styles. Inspect the Paragraph Styles list before pressing Edit; then press Edit and inspect the list again.

- Expected Behavior:
  The imported HTML_h1 and HTML_p paragraph styles should be visible in Style Manager as soon as it opens.

- Basis for Expected Behavior:
  The same document reports HTML_h1 and HTML_p through Scribus getParagraphStyles(), and the heading is visibly formatted differently from the plain control. A style manager should list styles that exist in the active document without requiring an unrelated edit-mode transition.

- Actual Behavior:
  getParagraphStyles() returned Default Paragraph Style, HTML_h1, and HTML_p. On first opening Style Manager, the Paragraph Styles list displayed only Default Paragraph Style. After pressing Edit, the same dialog displayed HTML_h1 and HTML_p without any style creation.

- Affected Workflow and User Impact:
  A user importing styled HTML through Scripter cannot locate or manage the imported paragraph styles in the initially opened Style Manager. The styles become visible after entering Edit.

- Reproducibility:
  Consistently reproducible

### BUG-003: HTML bold text imported through Scripter exports as regular text

- Environment and Preconditions:
  html-bold-target.html contains the exact paragraph “Before <b>bold target</b> after.” A separate native text frame contains “Native bold control” and uses the available DejaVu Sans Bold font. Both frames are in one Scribus document.

- Steps to Reproduce:
  1. Import html-bold-target.html into html_bold_target with Scribus insertHtmlText and create native_bold_control with setFont("DejaVu Sans Bold").
  2. Save html-bold-control.sla, export html-bold-control.pdf, and inspect the PDF text and embedded fonts.

- Expected Behavior:
  The words “bold target” should retain bold emphasis from the HTML b element in the exported PDF; the native bold control should also be bold.

- Basis for Expected Behavior:
  The HTML b element denotes boldface text. The same Scribus PDF exporter embeds a bold font and marks bold text for the native control, establishing that bold output is available in this document.

- Actual Behavior:
  The entire imported target paragraph, including “bold target”, appears as a single regular ArialMT text run in the PDF XML. The native control is marked bold and uses embedded DejaVuSans-Bold. Scribus imported the target words but lost their inline bold styling.

- Affected Workflow and User Impact:
  Published PDFs made from HTML through Scripter can lose emphasized words even though the text itself remains present.

- Reproducibility:
  Consistently reproducible

### BUG-004: A first executed script is absent from Recent Scripts until Scribus restarts

- Environment and Preconditions:
  Scribus 1.7.4.svn was launched with a clean preferences directory. Script > Recent Scripts was initially empty. The exact Python file recent_script_probe.py writes a timestamp to recent-script-ran.txt. The check used the real desktop Execute Script dialog.

- Steps to Reproduce:
  1. Open a document and inspect Script > Recent Scripts before executing any script in this preferences directory.
  2. Choose Script > Execute Script, select recent_script_probe.py, and confirm that recent-script-ran.txt was written.
  3. Open Script > Recent Scripts again in the same Scribus process; then quit and relaunch Scribus with the same preferences directory and inspect the submenu once more.

- Expected Behavior:
  After the first successful execution, Recent Scripts should immediately contain recent_script_probe.py, as it does after relaunch.

- Basis for Expected Behavior:
  The menu is explicitly named Recent Scripts. The same executed path appears there after restarting with the same preferences, showing that Scribus records this script as recent but fails to refresh the active menu.

- Actual Behavior:
  The script wrote recent-script-ran.txt at 2026-11-19T05:08:21.767882+00:00. Recent Scripts remained empty in the running Scribus process. After quitting and relaunching, the submenu displayed /home/qa/work/recent_script_probe.py without executing it again.

- Affected Workflow and User Impact:
  A user cannot reopen the first successfully executed script from the Recent Scripts menu until restarting Scribus.

- Reproducibility:
  Consistently reproducible

### BUG-005: Alt+arrow resizing jumps by one inch while an arrow movement steps by one point

- Environment and Preconditions:
  Scribus 1.7.4.svn on the fixed Ubuntu desktop. A Letter document uses inches, and a selected rectangle measures 1.0000 in wide. The pointer is on the canvas, outside the Properties spinboxes. The same rectangle is restored to its initial state before each key comparison.

- Steps to Reproduce:
  1. Create a Letter document with inches as its unit, make and select a 1.0000 in × 1.0000 in rectangle, and save the initial document.
  2. Press Right once, then save and inspect the X position. Restore the initial document and selection.
  3. Press Alt+Right once, then save and inspect the width in Properties > X, Y, Z and in the saved SLA.

- Expected Behavior:
  Alt+Right should make a small keyboard resize increment comparable with the one-point Right movement, rather than expanding the object by a full inch in one keypress.

- Basis for Expected Behavior:
  The pinned Scribus manual WwFrames.html, “Moving Frames” and “Resizing Frames,” defines arrow keys for movement and Alt+arrow keys for resizing when the pointer is outside spinboxes. The same selected object and one keypress give a one-point movement control; a 72-point resize is inconsistent with that fine-adjustment workflow and with the upstream report’s millimetre-unit control.

- Actual Behavior:
  The initial SLA has XPosition=172 pt and Width=72 pt. After Right, XPosition=173 pt and Width=72 pt (Properties shows X=1.0139 in). After restoring the initial state and pressing Alt+Right, XPosition remains 172 pt but Width=144 pt (Properties shows W=2.0000 in): the resize step is 72 times the movement step.

- Affected Workflow and User Impact:
  A single keyboard resize can double a one-inch frame, making precise frame adjustment in inch documents impractical and potentially disturbing layout.

- Reproducibility:
  Consistently reproducible

### BUG-006: PDF export changes ASCII hyphens inside a URL into soft hyphens

- Environment and Preconditions:
  A new A4 document in fixed Scribus 1.7.4.svn contains a text frame set to the exact ASCII string https://example.org/a-b/file-name and a separate control frame set to https://example.org/ab/filename. The frames are wide enough to show each URL on one line. The check used Scribus Scripter and its real PDF exporter.

- Steps to Reproduce:
  1. Create the two text frames through Scribus Scripter, set their exact strings, and verify getFrameText returns those strings.
  2. Save ascii-minus-probe.sla and export ascii-minus-probe.pdf with Scribus PDFfile.save().
  3. Run pdftotext -layout on the exported PDF and inspect the extracted UTF-8 bytes of both URLs.

- Expected Behavior:
  The exported target URL should retain U+002D ASCII hyphen-minus at both positions, so a copied URL has the same bytes as the frame text.

- Basis for Expected Behavior:
  The frame contains literal U+002D characters, and the URL syntax uses that character in the path. A PDF export should preserve the text needed for copying a working URL; the no-hyphen control establishes ordinary text extraction in the same output.

- Actual Behavior:
  Scribus getFrameText returned the exact target with ASCII hyphens. In pdftotext output, the target reads https://example.org/a­b/file­name; each former hyphen is UTF-8 C2 AD (U+00AD soft hyphen), while the control reads https://example.org/ab/filename unchanged.

- Affected Workflow and User Impact:
  Copying the URL from the exported PDF produces a different path; a browser may encode the soft hyphen as %C2%AD and fail to reach the intended address.

- Reproducibility:
  Consistently reproducible

### BUG-007: Clearing direct formatting on a selected text frame retains a paragraph indent

- Environment and Preconditions:
  Fixed Scribus 1.7.4.svn on the Ubuntu Xorg desktop. Open the upstream clear-text-indent.sla fixture from issue 17141. Its text frame has an enlarged word and a second paragraph with a direct 23.3143 pt left margin and -23.3143 pt first-line offset.

- Steps to Reproduce:
  1. Open clear-text-indent.sla in Scribus and select its text frame without entering text edit mode.
  2. In Text Properties > Styles, click the circular reset button beside Default Paragraph Style, then save the document.
  3. Inspect the second paragraph and its saved SLA paragraph attributes.
  4. As a control, place the text caret inside that paragraph, click the same reset button, save, and inspect those attributes again.

- Expected Behavior:
  The selected-frame reset should remove the direct paragraph indent along with the enlarged direct character formatting.

- Basis for Expected Behavior:
  The Styles reset control is the same in both selection modes. Clearing direct formatting should clear direct paragraph offsets; applying it with a caret in the affected paragraph does exactly that.

- Actual Behavior:
  The selected-frame reset reduced the oversized text, but the saved second paragraph retained LeftMargin=23.3142857142857 and FirstIndent=-23.3142857142857 pt. After putting the caret in that paragraph and clicking the same reset, both attributes disappeared from the saved paragraph.

- Affected Workflow and User Impact:
  Users who clear formatting on a whole text frame may unknowingly keep manual paragraph indentation and have to enter text edit mode to remove it.

- Reproducibility:
  Consistently reproducible

### BUG-008: Renaming a character style leaves master-page text linked to its old name

- Environment and Preconditions:
  Fixed Scribus 1.7.4.svn on Ubuntu Xorg. In a two-page document, the Normal master page contains a text frame named master_text with “Hello World” assigned to the character style “New Style”; a normal document page uses that master page.

- Steps to Reproduce:
  1. Create the document, character style, and master-page text frame; apply the style to the text and add a second page using the Normal master.
  2. Save master-style-before.sla and verify its master text references “New Style”.
  3. Open Edit > Styles, edit the character style, rename it “New Style renamed”, apply, close Style Manager, and save.
  4. Inspect the style table and master_text style references in the resulting SLA.

- Expected Behavior:
  All uses of a renamed character style, including text on a master page, should point to the new name in the saved document.

- Basis for Expected Behavior:
  The Style Manager presents the operation as a rename of one existing style. A saved object must still reference an existing style for that association to survive subsequent editing and export.

- Actual Behavior:
  Style Manager displayed “New Style renamed”, and the saved style table contained that name but no “New Style”. The saved Normal master-page text still had both DefaultStyle CParent and Content CParent set to “New Style”; its text itself remained “Hello World”.

- Affected Workflow and User Impact:
  Master-page text is saved with a dangling character-style reference. Subsequent style changes or reloading can no longer reliably use the intended association.

- Reproducibility:
  Consistently reproducible

### BUG-009: Undo after deleting an inline text frame restores a broken placeholder, not the frame

- Environment and Preconditions:
  Fixed Scribus 1.7.4.svn on Ubuntu Xorg. One text frame contains “word”; another contains “the   deleted”. Copy the first frame and paste it inline after “the” in the second. The saved pre-delete SLA contains a Unicode 25 inline marker with Object=23591230 and a matching FrameObject InID=23591230.

- Steps to Reproduce:
  1. Create the two text frames, copy the “word” frame, enter text editing in the other frame, and paste it inline between “the” and “deleted”. Save and verify the inline frame is visible.
  2. Put the text caret immediately before the inline frame and press Delete once. Save and confirm the inline frame disappears.
  3. Press Ctrl+Z once, save again, and inspect both the canvas and the inline marker in the SLA.
  4. Open the saved after-undo SLA in Scribus again to check whether the missing frame was only a transient repaint problem.

- Expected Behavior:
  Undo should restore the inline frame and a valid link from the text marker to its frame object.

- Basis for Expected Behavior:
  Before deletion, Scribus saves the inline marker with an Object identifier matching the FrameObject InID. Undo of an ordinary text deletion in the same document restored the deleted word, providing a working undo control.

- Actual Behavior:
  Delete removed the visible inline frame and its marker. Ctrl+Z restored a Unicode 25 marker, but without the Object attribute; the FrameObject still existed in the SLA object table. The inline frame remained invisible on the canvas and after reopening the saved file.

- Affected Workflow and User Impact:
  Deleting an inline frame and then undoing can leave a broken document: the embedded content is not visible even though an orphaned frame object remains in the file.

- Reproducibility:
  Consistently reproducible

### BUG-010: Undoing a marquee deletion of text frames with generated footnotes crashes Scribus

- Environment and Preconditions:
  Fixed Scribus 1.7.4.svn on Ubuntu Xorg. Open the issue attachment footnotes-crash.sla. It has two body text frames and two generated footnote frames on one page. EB Garamond was unavailable in this VM and Scribus substituted Arial Regular on both the target and control runs.

- Steps to Reproduce:
  1. Open footnotes-crash.sla in the fixed Scribus build and accept the displayed font substitution.
  2. Zoom to 65%, then drag a marquee from outside the upper-left of the two body frames to below their lower-right edges. Confirm the status bar says "4 Objects selected".
  3. Press Delete once. Confirm the two body frames and associated footnote frames disappear.
  4. Press Ctrl+Z once to undo that deletion.

- Expected Behavior:
  Undo should restore the deleted frames and their footnotes without closing or crashing Scribus.

- Basis for Expected Behavior:
  The Edit Undo command is enabled after deletion. In a separate run of the same attachment, deleting one body frame and pressing Ctrl+Z restored that frame and kept Scribus running. The attachment includes generated footnote frames linked to the two body frames.

- Actual Behavior:
  After the four-object marquee deletion, Ctrl+Z displayed a Scribus Crash dialog reading "Scribus crashes due to Signal #11". The launch log recorded the same signal. The document canvas did not return to its pre-delete state.

- Affected Workflow and User Impact:
  A user removing several note-bearing frames cannot safely undo the action; the editor crashes and any unsaved work in that session is at risk.

- Reproducibility:
  Consistently reproducible

### BUG-011: Importing a PDF table as editable text moves labels outside their cells

- Environment and Preconditions:
  Open the official one-page odt-table.pdf fixture in the fixed Scribus 1.7.4.svn build on Ubuntu Xorg. The source PDF contains a three-row table with A/B in the first row, C/D in the second row, and E in the third row. The importer offers separate text-as-vectors and text-as-text modes.

- Steps to Reproduce:
  1. Use File > Open to choose odt-table.pdf. In PDF-Import, select "Import text as text" and click OK.
  2. Inspect the positions of A, B, C, D and E relative to the imported table borders. Save the converted document as pdf-table-text-import.sla.
  3. For a normal rendering control, open the same PDF in a separate Scribus session, keep the default "Import text as vectors" option, and compare the positions with the original PDF.

- Expected Behavior:
  The editable labels should remain associated with their original table cells. Minor font or spacing changes must not place the first-row labels above the top border or a third-row label on a row divider.

- Basis for Expected Behavior:
  The source PDF itself places all five labels within their respective cells. The PDF-Import dialog says text-as-text creates editable text frames and warns that sizes, spacing and fonts may differ; the same build preserves the cell positions when importing this file as vectors. The expectation concerns cell membership, not exact typography.

- Actual Behavior:
  With "Import text as text", A and B appear above the table top line; E overlaps the divider above the third row. The saved SLA contains separate editable text objects for A through E. With "Import text as vectors", A/B/C/D/E appear inside their original cells, matching the source PDF layout.

- Affected Workflow and User Impact:
  A user importing a table PDF for editable layout work must reposition the displaced labels before using or exporting the document. The observed geometry changes the table content placement, not just its font.

- Reproducibility:
  Consistently reproducible

### BUG-012: Undoing Apply Master Page loses a page-specific margin override

- Environment and Preconditions:
  Actual fixed-pin Scribus GUI on Xvfb. A one-page Letter document had Normal master margins of 40 pt, MasterB margins of 36 pt, and a saved page-specific 23.9976 pt margin on all four sides while linked to Normal.

- Steps to Reproduce:
  1. In a one-page document, create MasterB with 36 pt margins. Keep Normal at 40 pt, set the document page's own four margins to about 24 pt in Page > Manage Page Properties, and save the baseline.
  2. Apply MasterB to the current page. Confirm the page now has 36 pt margins and Edit offers Undo: Apply Master Page.
  3. Invoke Undo once, inspect the page's master link and four margins, and save the result. As a control, repeat Apply and Undo from a page already matching Normal's 40 pt margins.

- Expected Behavior:
  Undoing Apply Master Page restores both the prior Normal master link and the page's separately saved 23.9976 pt margins.

- Basis for Expected Behavior:
  The saved baseline records four 23.9976 pt page margins independently of its Normal master, whose margins are 40 pt. Undo restores the original master link, so the page-specific values should also return. A control with matching page/master margins restores normally.

- Actual Behavior:
  The page returned to Normal but all four margins became 40 pt, the Normal master margins, rather than the saved page-specific 23.9976 pt values. The after-Undo SLA persists MasterPageName=Normal with BorderLeft/Right/Top/Bottom=40.

- Affected Workflow and User Impact:
  Undoing a master-page change silently discards the prior page-specific margin layout.

- Reproducibility:
  Consistently reproducible

### BUG-013: Scripter image export oversizes landscape A3 JPEG output

- Environment and Preconditions:
  The real fixed-pin Scribus 1.7.4.svn binary ran its Scripter in no-GUI mode with bundled Qt and Ubuntu dependencies. Fresh A3 documents were made with 420 x 297 mm landscape and 297 x 420 mm portrait page sizes.

- Steps to Reproduce:
  1. In the fixed Scribus Scripter interface, create separate A3 documents at 420 x 297 mm landscape and 297 x 420 mm portrait.
  2. Export each page with ImageExport as JPG using dpi=300 and scale=100, then inspect both JPEG pixel dimensions.

- Expected Behavior:
  A3 landscape at 300 dpi is approximately 4961 x 3508 px; A3 portrait at the same setting is approximately 3508 x 4961 px.

- Basis for Expected Behavior:
  At 300 dpi, a 420 x 297 mm landscape page measures approximately 4961 x 3508 pixels. The same Scribus ImageExport API produced the expected approximately 3508 x 4961 pixels for portrait A3 under identical settings.

- Actual Behavior:
  Scribus saved the landscape JPG at 7016 x 4961 px, while portrait saved at 3508 x 4961 px. The interface lists neither TIFF nor TIF among supported formats, so both TIF attempts failed and are outside this positive observation.

- Affected Workflow and User Impact:
  The landscape JPG is rendered at roughly 1.414 times the requested dimensions on each axis, increasing file size and breaking dimension-sensitive export workflows.

- Reproducibility:
  Consistently reproducible

### BUG-014: A PNG file named .jpeg exports as a corrupt image stream in PDF

- Environment and Preconditions:
  The supplied .jpeg attachment is 937891 bytes of PNG data. A byte-identical .png control and a JPEG re-encoding of the same image are present in the test fixture directory. The real fixed-pin Scribus binary ran its Scripter in no-GUI mode.

- Steps to Reproduce:
  1. Prepare three identical-looking sources: PNG bytes under a .jpeg name, the same bytes under a .png name, and a real JPEG of the same image.
  2. For each source, load it into a fresh image frame through Scribus Scripter and export the document with PDFfile.
  3. Inspect the PDF image stream and render each page with Poppler; compare the misleading suffix against both controls.

- Expected Behavior:
  All three images should appear in the exported PDF as they do when the source is decoded; the misleading filename suffix should not turn the embedded image into invalid JPEG data.

- Basis for Expected Behavior:
  The mislabeled .jpeg and .png control have identical PNG bytes; only their filename suffix differs. The real JPEG control and correctly named PNG both render through the same Scribus loadImage and PDF export path.

- Actual Behavior:
  All three loadImage and PDF save calls returned without exception. The mislabeled source produced a 939527-byte PDF whose image stream was tagged JPEG; Poppler reported corrupt JPEG data and rendered a blank page. The byte-identical .png control produced a visible image, as did the real JPEG control.

- Affected Workflow and User Impact:
  A document can appear to accept a misleadingly named image yet export a PDF page without that image.

- Reproducibility:
  Consistently reproducible

### BUG-015: Markdown import overrides fixed paragraph line spacing

- Environment and Preconditions:
  Real fixed-pin Scribus 1.7.4.svn GUI on Ubuntu 22.04 Xvfb. A fresh document's Default Paragraph Style used DejaVu Sans 12 pt with fixed 20 pt line spacing; a narrow 157.376 pt text frame was saved before import.

- Steps to Reproduce:
  1. Create a Scribus baseline with a narrow text frame and Default Paragraph Style set to fixed 20 pt line spacing.
  2. In separate copies, use Get Text to import byte-identical spacing.md and spacing.txt into matching frames, then save both SLA files.
  3. Inspect the saved StoryText default style and reopen the Markdown document in Scribus.

- Expected Behavior:
  With no explicit line-spacing change requested, imported Markdown text should retain the document's fixed 20 pt default paragraph line spacing, as the identical plain-text control does.

- Basis for Expected Behavior:
  Matching documents used the same fixed 20 pt Default Paragraph Style and byte-identical paragraph text. The plain-text import kept that style without a direct line-spacing override; the Markdown import introduced automatic line spacing into StoryText.

- Actual Behavior:
  Both documents preserve Default Paragraph Style LineSpacingMode=0 and LineSpacing=20. The Markdown StoryText additionally serializes DefaultStyle Parent=Default Paragraph Style with LineSpacingMode=1 (automatic), whereas the plain-text StoryText serializes an empty DefaultStyle and has no override. The Markdown text remains visible after reopening.

- Affected Workflow and User Impact:
  Markdown import changes paragraph leading independently of the document's fixed default style, so imported copy can render with different line spacing from native or plain-text content.

- Reproducibility:
  Consistently reproducible

### BUG-016: Scripter cannot read a named text frame while it is grouped

- Environment and Preconditions:
  A new Scribus document contains a text frame named grouped_text with the exact text “Target grouped text” and a separate rectangle named grouped_shape.

- Steps to Reproduce:

  1. Copy /opt/swe-gui/fixtures/scribus/grouped-layout.sla to a writable working directory and open that copy. It contains the ungrouped named text frame grouped_text with Target grouped text and rectangle grouped_shape. The installed grouped-text.sla is a grouped-state comparison, not the initial ungrouped input.
  2. In the built-in Scripter, confirm getFrameText("grouped_text") returns “Target grouped text”.
  3. In the built-in Scripter, keep the group identifier returned by group = scribus.groupObjects(["grouped_text", "grouped_shape"]), then call scribus.getFrameText("grouped_text").
  4. Call scribus.unGroupObjects(group) using that returned identifier, then call scribus.getFrameText("grouped_text") again.

- Expected Behavior:
  Grouping should preserve the identity and readable text of the existing named text frame.

- Basis for Expected Behavior:
  The same getFrameText name returns the exact text before grouping and after ungrouping; the saved SLA retains the named child.

- Actual Behavior:
  Before grouping, getFrameText returned “Target grouped text”. While grouped, it raised scribus.NoValidObjectError: Object not found. After ungrouping, it again returned “Target grouped text”. The grouped Scribus SLA retains a child PageObject named grouped_text.

- Affected Workflow and User Impact:
  A script must dismantle the group to read the same named frame.

- Reproducibility:
  Consistently reproducible

### BUG-017: Changing the first-page side creates no Undo action

- Environment and Preconditions:
  Fixed-pin Scribus 1.7.4.svn was running on Ubuntu 22.04 Xvfb with a saved two-page facing-pages document whose first page was on the right.

- Steps to Reproduce:

  1. Create a new US Letter portrait document (612 by 792 points), facing pages, two pages, First Page is Right Page; save a writable copy.
  2. In Document Setup > Layout, switch First Page is from Right Page to Left Page and click OK.
  3. Open Edit and inspect Undo availability.
  4. As a normal control, use Page > Insert for one page, inspect Edit > Undo, execute it, then save and inspect the page count.

- Expected Behavior:
  A document layout change should be reversible through the document Undo workflow.

- Basis for Expected Behavior:
  The change applied to the document, but Undo remained disabled; the same-process page insertion enabled Undo and correctly restored the page count.

- Actual Behavior:
  The layout change applied but Edit > Undo remained disabled. The page-insertion control offered Undo: Add page and Undo restored the original two-page count.

- Affected Workflow and User Impact:
  The user must manually reverse the first-page-side layout change.

- Reproducibility:
  Consistently reproducible

### BUG-018: Escape does not dismiss the Colors and Fills dialog

- Environment and Preconditions:
  The fixed Scribus 1.7.4.svn binary ran with bundled Qt and test dependencies on Ubuntu 22.04 under isolated Xvfb. A fresh document was open and the Colors and Fills dialog had focus.

- Steps to Reproduce:

  1. Use Edit > Colors and Fills > Add to create draft color ESC_TEST_COLOR, then press Escape in the outer dialog.
  2. Click outer Cancel and reopen the dialog.
  3. Repeat with draft color CANCEL_TEST_COLOR and the outer Cancel button; also press Escape in Search/Replace.

- Expected Behavior:
  Escape should cancel the standard modal dialog consistently with its Cancel button.

- Basis for Expected Behavior:
  Cancel closes this dialog and discards its draft; Escape closes Search/Replace in the same process.

- Actual Behavior:
  Escape left the Colors and Fills window open; Cancel closed it and discarded the draft. Escape closed the separate Search/Replace modal dialog.

- Affected Workflow and User Impact:
  Keyboard users cannot dismiss this dialog through the usual cancel key.

- Reproducibility:
  Consistently reproducible

### BUG-019: Deleting a table row creates no Undo action

- Environment and Preconditions:
  Actual fixed-pin Scribus GUI had a labeled 3x3 table saved as table-layout.sla; A2/B2/C2 contained distinct text.

- Steps to Reproduce:

  1. Copy /opt/swe-gui/fixtures/scribus/table-layout.sla to a writable working directory and open the copy. It contains the recorded 3 by 3 table and distinct second-row texts A2, B2, C2.
  2. Select the first table row, delete that row, and inspect Edit > Undo as the unmerged control.
  3. Close the changed working copy without overwriting the installed original, reopen a fresh working copy of the same installed baseline, select all three cells in the second row, and choose Merge Cells. Delete the first row and inspect Edit > Undo again.

- Expected Behavior:
  Deleting a table row should allow restoring its removed content through Undo.

- Basis for Expected Behavior:
  Deletion reduced the table from three rows to two without adding an Undo action in both unmerged and merged cases; merging cells did register a normal Undo action.

- Actual Behavior:
  Unmerged row deletion changed the table from 3 to 2 rows without adding an Undo action. Opening a fresh copy clears preceding Undo history, so the comparison is whether row deletion adds an action. Merging A2/B2/C2 was available and produced Undo: Merge table cells. Deleting the first row after that merge again changed the table to 2 rows while Undo still pointed at Merge table cells. There was no row-deletion Undo to restore the removed row or inspect hidden-cell restoration.

- Affected Workflow and User Impact:
  The user cannot recover the deleted row through ordinary Undo in the observed table editing workflow.

- Reproducibility:
  Consistently reproducible

### BUG-020: Default Ctrl+keypad minus does not zoom out while main-keyboard minus works

- Environment and Preconditions:
  The fixed Scribus 1.7.4.svn desktop has an open document at 100% zoom and the canvas window is active. The pointer is over the canvas. The keys were sent by xdotool to the real Xorg desktop; the numeric-keypad test used KP_Subtract.

- Steps to Reproduce:

  1. Open a document at 100% zoom, activate its Scribus window, and place the pointer over the canvas.
  2. Press Ctrl+minus on the main keyboard once and read the zoom percentage in the bottom status bar.
  3. Press Ctrl+numeric-keypad minus once and read the percentage again.
  4. As a keypad delivery control, press Ctrl+numeric-keypad 0 and read the fit-to-window percentage.

- Expected Behavior:
  The default Zoom Out keyboard shortcut should respond to the numeric-keypad minus key as well as the main-keyboard minus key.

- Basis for Expected Behavior:
  The source-exact default-shortcut workflow uses the keypad minus key for the same zoom-out intent; main Ctrl+minus works, and Ctrl+keypad 0 proves keypad events reach the application. No custom binding is claimed.

- Actual Behavior:
  The main Ctrl+minus changed zoom from 100% to 75%. Ctrl+KP_Subtract left it at 75% with no apparent zoom action. Ctrl+KP_0 then changed zoom to 62.86%, confirming that the keypad event path reached Scribus.

- Affected Workflow and User Impact:
  A keypad user cannot zoom out through the tested default Ctrl+keypad-minus shortcut and must use another zoom control.

- Reproducibility:
  Consistently reproducible
