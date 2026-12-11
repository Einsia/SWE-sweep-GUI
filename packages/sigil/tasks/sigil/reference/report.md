# Bug QA Report

## Basic Information

- Software Under Test: Sigil
- Software Version: Sigil 2.8.0, pinned commit 6a21ddbe124dd10d5a9d72d24e818259206e6f65
- Shared Test Environment: Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic x86_64, Xorg 1920x1080, Qt 6.7.2, English and Chinese interface sessions. Guest system zone Asia/Hong_Kong; desktop session zone unknown, observed desktop clock offset +08:00. Command wrapper TZ=UTC.

## Bug List

### BUG-001: Chinese shortcut slot 8 is labeled Plugin18

- Environment and Preconditions:
  Chinese (China) interface language was active in the installed Sigil build; garden.epub was open.

- Steps to Reproduce:
  1. Open Preferences and select Plugins > Shortcuts in the Chinese interface.
  2. Read the quick-launch assignment labels for slots 7, 8, and 9; compare the same page in English.

- Expected Behavior:
  The eighth assignment label should identify Plugin 8.

- Basis for Expected Behavior:
  The quick-launch slots are numbered 1 through 10, and the English page labels the corresponding slot Plugin 8.

- Actual Behavior:
  The Chinese page shows the localized Plugin18 label between the localized Plugin7 and Plugin9 labels. The English control reads Plugin 8.

- Affected Workflow and User Impact:
  A Chinese user can mistake the eighth quick-launch assignment for a different slot.

- Reproducibility:
  Consistently reproducible

### BUG-002: Insert File thumbnail zoom returns the image list to its start

- Environment and Preconditions:
  The 60-image EPUB was open and the Insert File dialog displayed its image list.

- Steps to Reproduce:
  1. Open Insert File and scroll until tile32.png is the first visible filename.
  2. Click the thumbnail-size + button once.

- Expected Behavior:
  The list should retain the user's browsing position when thumbnail size changes.

- Basis for Expected Behavior:
  Changing the display size of the same image list should not discard its scroll position.

- Actual Behavior:
  Before zoom the first visible row was tile32.png; after zoom it was tile00.png, with the scrollbar near the top.

- Affected Workflow and User Impact:
  A user browsing later images must find the previous position again.

- Reproducibility:
  Consistently reproducible

### BUG-003: Image Report counts an XHTML style-element image as unused

- Environment and Preconditions:
  The byte-bound target-input.epub (SHA-256 541758ecd83a8fe0830265ef87941dea517c99aeb3c463bbbc57314a32bc3ba4) has chapter.xhtml with an XHTML style-element url("inline.png"), linked style.css with url("external.png"), and an img src="direct.png". The no-CSS control-input.epub (SHA-256 2277cb6b7a649fde91c886a02006257023a80026577eef07588989f24d0a5f99) retains only the direct img reference. Both guest input hashes matched before opening.

- Steps to Reproduce:
  1. Open target-input.epub in Sigil and confirm the full XHTML style URL in the code editor before opening Reports.
  2. Choose Tools > Reports > Image Files and read Times Used for inline.png, external.png, and direct.png.
  3. Open control-input.epub through the same GUI route and compare its Image Files counts.

- Expected Behavior:
  The XHTML style-element reference to inline.png should contribute to its image usage count.

- Basis for Expected Behavior:
  The EPUB contains an explicit URL to inline.png in an XHTML style element; the report's direct image and linked CSS counts provide controls.

- Actual Behavior:
  The target source displayed the complete XHTML style-element URL before Reports. Target Times Used: inline.png 0, external.png 1, direct.png 1. The no-CSS control reported inline.png 0, external.png 0, direct.png 1. The separately saved target retained the inline and linked CSS URLs after Sigil normalized the XHTML on open. Linked external CSS was counted, while the XHTML style-element reference was omitted.

- Affected Workflow and User Impact:
  An image used by an XHTML style element can be misclassified as unused in the Image Report.

- Reproducibility:
  Consistently reproducible

### BUG-004: Renaming a MathML fallback image leaves its altimg URL stale

- Environment and Preconditions:
  The EPUB chapter contained MathML altimg='mathfallback.png' and an ordinary img src='ordinary.png'.

- Steps to Reproduce:
  1. In Sigil's Book Browser, rename mathfallback.png to mathrenamed.png and save the EPUB.
  2. Inspect the saved chapter.xhtml and manifest; compare a separate ordinary-image rename to ordinaryrenamed.png.

- Expected Behavior:
  The MathML altimg URL should follow the renamed image.

- Basis for Expected Behavior:
  The image resource is renamed in the manifest, and Sigil updates an ordinary img src under the same rename workflow.

- Actual Behavior:
  The target manifest contains mathrenamed.png, but chapter.xhtml still says altimg='mathfallback.png'. The control chapter updates its ordinary img src to ordinaryrenamed.png.

- Affected Workflow and User Impact:
  The saved MathML fallback points to a missing image path after rename.

- Reproducibility:
  Consistently reproducible

### BUG-005: Canceling Resize Image adds an empty image Undo step

- Environment and Preconditions:
  The image-undo-input-v2.epub fixture is open in Sigil 2.8.0. OEBPS/image.png is an asymmetric 160 x 100 PNG with a red square, green triangle, and blue square. The image opened without a repair warning.

- Steps to Reproduce:
  1. In Book Browser, double-click OEBPS/image.png to open the Image tab.
  2. Click Rotate Clockwise once; confirm the image becomes 100 x 160.
  3. Open Resize Image, leave the dimensions unchanged, and click Cancel.
  4. Click the Image tab's Undo button once, then a second time. As a control, rotate the image once without opening Resize Image and click Undo once.

- Expected Behavior:
  Canceling Resize Image should leave edit history unchanged, so the first Undo should reverse the preceding rotation.

- Basis for Expected Behavior:
  Cancel commits no edit. In the same image editor, the no-dialog control reverses one rotation with one Undo; the Undo control is expected to reverse the most recent edit.

- Actual Behavior:
  After the dialog was canceled, the first Undo left the rotated 100 x 160 image unchanged and enabled Redo. The second Undo restored the 160 x 100 image. In the no-dialog control, one Undo restored 160 x 100.

- Affected Workflow and User Impact:
  The canceled resize inserts a no-op step into image history. The user must issue an extra Undo to revert the actual rotation and can mistake the first Undo for a failed command.

- Reproducibility:
  Consistently reproducible

### BUG-006: Replace All clears Undo history for an edit in a no-match XHTML file

- Environment and Preconditions:
  The byte-bound replace-all-input.epub (SHA-256 8a5b462aef3e41a0ddcfc1ac87a1003881425a5139943620f689a9f6ac27bb35) is open in pinned Sigil 2.8.0. It has a.xhtml with 'alpha target needle' and b.xhtml with 'beta no match'.

- Steps to Reproduce:
  1. Open b.xhtml in Code View and append EDIT after 'beta no match'.
  2. Open Search and Replace; set Find to needle, Replace to thread, Mode to Normal and scope to All HTML Files; run Replace All.
  3. With b.xhtml focused, press Ctrl+Z once. Compare b.xhtml with its pre-replacement state.
  4. As a control in the same editor, type CONTROL and press Ctrl+Z immediately; then save and inspect both XHTML files in the EPUB.

- Expected Behavior:
  Replacing text in a.xhtml should leave the preceding b.xhtml edit available to Undo, because b.xhtml has no search match.

- Basis for Expected Behavior:
  The Replace All command reports one replacement in a.xhtml, while b.xhtml has no needle. In the same editor, a direct new edit is removed by one Ctrl+Z, establishing that Undo and keyboard focus work. PR #877 (https://github.com/Sigil-Ebook/Sigil/pull/877) explicitly describes unchanged/no-match files losing undo/redo history during multi-file replacement and preserving that history; its existing full body is the precise secondary source for this symptom. The later PR is contextual support, while the saved fixed-build target/control records establish this observation. Original issue #551 supplies the broader workflow and concerns undoing the replacement itself. The supplied Sigil guide warns, "You cannot undo a Replace All – save first! Or create a Checkpoint"; this report does not claim that the replacement itself can be undone, or that all PR #877 comments/reviews were reviewed.

- Actual Behavior:
  Replace All changed a.xhtml from needle to thread. The first Ctrl+Z in b.xhtml left EDIT present. The same-editor control removed CONTROL with one Ctrl+Z. The saved EPUB contains 'alpha target thread' in a.xhtml and 'beta no match EDIT' in b.xhtml.

- Affected Workflow and User Impact:
  A user editing one chapter can lose the Undo path for that edit after a book-wide replacement, even when that chapter has no matching text.

- Reproducibility:
  Consistently reproducible

### BUG-007: Classes Used report matches a two-class selector to an element with only one class

- Environment and Preconditions:
  Open the valid css-classes-target.epub in pinned Sigil 2.8.0. Its chapter.xhtml has a p element with class="foo" and linked style.css has a .foo.bar selector.

- Steps to Reproduce:
  1. Open Tools > Reports > Classes Used and inspect the p row's Matched Selector.
  2. Compare css-classes-both-control.epub, whose p has both foo and bar, and css-classes-simple-control.epub, whose selector is .foo.

- Expected Behavior:
  The report should not say .foo.bar matches an element that has only class foo.

- Basis for Expected Behavior:
  A compound .foo.bar selector requires both classes on the same element. The both-class and simple-selector controls identify the report row and comparison behavior.

- Actual Behavior:
  The target Classes Used row lists the p element's Class as foo and Matched Selector as .foo.bar. The both-class and .foo controls also list their respective selectors as matched.

- Affected Workflow and User Impact:
  An editor checking class usage can mistake an unmatched CSS selector for one used by the XHTML element.

- Reproducibility:
  Consistently reproducible

### BUG-008: Image Files report ignores the second image URL in one linked CSS declaration

- Environment and Preconditions:
  Open valid css-urls-target.epub in pinned Sigil 2.8.0. Its linked CSS has one declaration containing url(first.png) and url(second.png); both images are manifest resources.

- Steps to Reproduce:
  1. Open Tools > Reports > Image Files and read Times Used for first.png and second.png.
  2. Compare css-urls-reversed.epub, which reverses the two URLs in that declaration, and css-urls-separate-control.epub, which places them in separate declarations.

- Expected Behavior:
  Both referenced images should have a nonzero Times Used count regardless of their order within a CSS declaration.

- Basis for Expected Behavior:
  The target CSS explicitly references both images. Reversing the URLs and splitting them into separate declarations isolate the parser's handling of the second URL.

- Actual Behavior:
  The target report counts first.png once and second.png zero times. Reversing the URL order swaps which image receives the count; separate declarations count both images.

- Affected Workflow and User Impact:
  The report can label a linked-CSS image unused solely because it is the second URL in a declaration.

- Reproducibility:
  Consistently reproducible

### BUG-009: Resize Image dialog remains in English with the Chinese interface selected

- Environment and Preconditions:
  Set Sigil's User Interface Language to Chinese - China and restart the application on the fixed Ubuntu/Xorg build; open a PNG in the Image tab.

- Steps to Reproduce:
  1. Confirm the main menus and the image resize control's tooltip are Chinese.
  2. Open Resize Image and read its title, field labels, checkbox and buttons; then cancel without modifying the image.

- Expected Behavior:
  The Resize Image dialog should use the selected Chinese interface language, as the surrounding image controls do.

- Basis for Expected Behavior:
  The application's selected language is active in the main interface and the resize control tooltip; the dialog belongs to that same operation.

- Actual Behavior:
  The main interface and resize tooltip are Chinese, but the dialog shows Resize Image, Width, Height, Keep Aspect Ratio, OK and Cancel in English. English was restored after the check.

- Affected Workflow and User Impact:
  A Chinese-language user must interpret the image dimension and aspect-ratio controls in English.

- Reproducibility:
  Consistently reproducible

### BUG-010: Plugin readfile returns bytes for application/javascript but text for identical text/javascript

- Environment and Preconditions:
  Open valid plugin-readfile-types.epub in the pinned Sigil 2.8.0 GUI. It has byte-identical 46-byte app.js and text.js manifest items with application/javascript and text/javascript media types. The test OFF015LocalCheck edit plugin is installed.

- Steps to Reproduce:
  1. Run OFF015LocalCheck from Sigil's Plugins menu; it calls bk.readfile for each manifest item and prints the Python return type and length in Plugin Runner.
  2. Compare the app.js and text.js rows in the same run.

- Expected Behavior:
  The two JavaScript text resources should both be returned as text strings by bk.readfile.

- Basis for Expected Behavior:
  The resources have identical bytes and differ only by their JavaScript media type. Sigil's plugin text-MIME list includes both adjacent JavaScript type names, and text/javascript is decoded to str in the same run.

- Actual Behavior:
  Plugin Runner reported js-application application/javascript bytes 46 and js-text text/javascript str 46. The plugin completed successfully; no downstream plugin exception was tested.

- Affected Workflow and User Impact:
  An edit plugin handling JavaScript text through bk.readfile receives inconsistent Python types for equivalent content and must account for a media-type-specific exception.

- Reproducibility:
  Consistently reproducible

### BUG-011: Double-clicking a Clip inserts text but leaves subsequent typing in the Clips pane

- Environment and Preconditions:
  Sigil 2.8.0 at pin 6a21ddbe124dd10d5a9d72d24e818259206e6f65, Ubuntu 22.04/Xorg, test VM. A disposable EPUB is open in Code View and the Clips pane contains OFF015-Group/OFF015-Clip with text QA_CLIP.

- Steps to Reproduce:

  1. Click in Code View and place the insertion cursor in the disposable XHTML.
  2. Double-click OFF015-Group/OFF015-Clip in the visible Clips pane; observe QA_CLIP inserted into Code View.
  3. Immediately type AFTER_CLIP without clicking back into Code View.
  4. Compare the Clip Bar insertion route using an ungrouped clip, after which ordinary typing reached Code View.

- Expected Behavior:
  After inserting a Clip into the active editor by double-click, continued typing should reach that editor.

- Basis for Expected Behavior:
  The clip operation inserts at the editor cursor and naturally continues text editing; the recorded toolbar insertion permits that continuation. No special pane-navigation command was requested.

- Actual Behavior:
  QA_CLIP appeared in Code View, but AFTER_CLIP did not enter the XHTML. Instead the Clips tree scrolled or selected an a href item, demonstrating that it retained keyboard focus.

- Affected Workflow and User Impact:
  Continuing a clip-assisted edit requires an extra refocus click; immediate typed text is consumed by pane navigation instead of being inserted. No saved-content loss is claimed.

- Reproducibility:
  Consistently reproducible

### BUG-012: Regex Find reports End of search for zero-width patterns in a document with matching positions

- Environment and Preconditions:
  Same fixed Sigil 2.8.0 Ubuntu/Xorg instance. chapter.xhtml in spellcheck-period.epub contains the visible word zzqvrr. The Find bar is in Regex / Current File / Down mode with Wrap checked.

- Steps to Reproduce:

  1. Find zzqvrr in Regex mode and observe the six-character selection.
  2. Replace the Find pattern with (?=zzqvrr) and invoke Find.
  3. Replace the pattern with ^ and invoke Find.
  4. Click Code View, press Ctrl+Home to reach line 1 column 1, and invoke Find again with ^.

- Expected Behavior:
  Regex Find should recognize a matching zero-width position, or clearly distinguish an unsupported zero-length pattern from exhaustion of the search.

- Basis for Expected Behavior:
  Both the start anchor and a lookahead before the demonstrated matching word are ordinary valid zero-width regular expressions. The consuming control establishes searchable content, and Wrap is on.

- Actual Behavior:
  The consuming pattern selected zzqvrr. The lookahead and ^ reported End of search without a new zero-width match; ^ did the same after moving to line 1 column 1.

- Affected Workflow and User Impact:
  The tested Find route cannot locate these zero-width regular-expression positions and presents the same status as no match. No replacement failure is asserted.

- Reproducibility:
  Consistently reproducible

### BUG-013: Saving an EPUB leaves recent Code View text edits unavailable to Undo

- Environment and Preconditions:
  Same fixed Sigil 2.8.0 Ubuntu/Xorg instance. s28-case-saved.epub is open with cover.xhtml in Code View. A separate workflows.epub supplies the unsaved-edit control.

- Steps to Reproduce:

  1. In Code View, type EDITONE and then EDITTWO at the end of the displayed heading line.
  2. Save the existing EPUB with Ctrl+S, then invoke Ctrl+Z.
  3. For the control, open workflows.epub, type UNSAVED in Code View and invoke Ctrl+Z before saving.

- Expected Behavior:
  Saving should persist the document while retaining the ability to undo recent ordinary text edits in the open editor.

- Basis for Expected Behavior:
  Undo is described in the bundled UI guide as reversing inserted/deleted/replaced text, and the direct unsaved-edit control works. An ordinary Save does not request discarding edit history.

- Actual Behavior:
  After Save followed by Ctrl+Z, EDITONEEDITTWO remained visible in cover.xhtml. In the separate unsaved-edit control, Ctrl+Z removed UNSAVED.

- Affected Workflow and User Impact:
  A user who saves during ordinary editing cannot undo the recent typed change through the tested shortcut and must repair it manually or restore another copy.

- Reproducibility:
  Consistently reproducible

### BUG-014: A custom identifier Scheme accepted with Enter disappears after Metadata Editor is reopened

- Environment and Preconditions:
  Fixed Sigil 2.8.0, pin 6a21ddbe124dd10d5a9d72d24e818259206e6f65 on the existing Ubuntu 22.04/Xorg test VM. identifier-secondary-no-id.epub is open and a custom identifier qaCustomValue has been added.

- Steps to Reproduce:

  1. In Metadata Editor, select the custom identifier and add its Scheme property.
  2. Type qaNovelScheme, press Return to commit the cell and observe the selected Scheme row displaying that value.
  3. Click the Metadata Editor OK button, reopen it with F8 and inspect the custom identifier.
  4. Save the EPUB as s19-custom-saved.epub and inspect OEBPS/content.opf; compare the retained qaCustomValue identifier.

- Expected Behavior:
  A Scheme value accepted by the metadata table with Enter and the dialog OK action should survive reopening, or the editor should visibly reject an unsupported value instead of silently removing it.

- Basis for Expected Behavior:
  The actual driver committed with Return before clicking OK, and the table displayed the value after that action. The neighboring custom identifier survived both dialog and book reopen, establishing a working save route.

- Actual Behavior:
  The Scheme row disappeared after the dialog reopened. The saved OPF retained dc:identifier id=uid with qaCustomValue but no qaNovelScheme or scheme property.

- Affected Workflow and User Impact:
  The entered Scheme metadata is silently discarded in this tested custom-identifier route.

- Reproducibility:
  Consistently reproducible
