# Bug QA Report

## Basic Information

- Software Under Test: Zotero
- Software Version: 8.0.SOURCE.620d1b9 (pinned commit 620d1b96b91d2bba69feeefb6f1bdfcf4b67adf3)
- Shared Test Environment: Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic x86_64, GNOME/Xorg 1920x1080, command locale en_US.UTF-8. Guest system zone was sampled as Asia/Hong_Kong (+08:00). Desktop driver commands used TZ=UTC.

## Bug List

### BUG-001: Expanding a 2001-author item leaves Zotero unresponsive for over three minutes

- Environment and Preconditions:
  Pinned Zotero on Ubuntu/Xorg; locally generated RIS files with 2001 distinct authors and ten distinct authors were both imported through File > Import, each yielding one book item. Recorded verification used the pinned desktop GUI.

- Steps to Reproduce:
  1. Import the locally generated 2001-author RIS book through File > Import, then select it in the import-created collection.
  2. Click 1996 more... in its Info pane and attempt to select another collection while waiting beyond 120 seconds.
  3. After relaunching the test Zotero process, import the ten-author RIS control and click 5 more... in its Info pane.

- Expected Behavior:
  The long author list expands and the library remains responsive to a collection selection, as the ten-author control does.

- Basis for Expected Behavior:
  The author expansion control displays its remaining authors and preserves library navigation; the same GUI import and expansion route worked promptly with ten authors.

- Actual Behavior:
  The list stayed collapsed at '1996 more...' and the attempted collection selection was not reflected after more than three minutes; the Zotero process remained running and busy. The test process was terminated after this bounded observation, then relaunched. Control: The same GUI import route accepted the ten-author RIS. After relaunch, clicking '5 more...' displayed all ten authors in less than a second, and a collection selection responded promptly.

- Affected Workflow and User Impact:
  Expanding a very large author list blocked library interaction for at least three minutes in this observed session.

- Reproducibility:
  Consistently reproducible

### BUG-002: Everything search for foo-nope returns a PDF containing only foo

- Environment and Preconditions:
  Pinned Zotero My Library with two imported PDFs: qa-neutral-a.pdf contains only foo and qa-neutral-b.pdf contains foo-nope. Their book and attachment titles contain neither search term. Everything quick-search mode was selected. Recorded verification used the pinned desktop GUI.

- Steps to Reproduce:
  1. Generate qa-foo-only.pdf with only the text foo and qa-foo-nope.pdf with foo-nope. Copy them to qa-neutral-a.pdf and qa-neutral-b.pdf, then run fixture-neutral-content.js through Zotero's Developer JavaScript window to import them under Books with neutral titles.
  2. In My Library select Everything in the Quick Search menu and enter foo-nope. Inspect the returned parents and PDF attachments.
  3. Replace the query with foo; verify that the foo-only attachment is indexed and returned by the same Everything route.

- Expected Behavior:
  A query for foo-nope must not return the PDF whose indexed text contains only foo and whose title and filename contain neither term. The PDF with foo-nope is a matching input.

- Basis for Expected Behavior:
  Zotero maintainer dstillman filed issue #2038 as Bug and stated that a hyphen in the search string should not be split. In the linked official forum discussion, the Zotero Team explicitly called hyphenated searches that match only one word incorrect and suggested using a space as a temporary way to require both words. This contract is independent of the later FTS5 repair.

- Actual Behavior:
  The foo-nope result included QA indexed content A and its attachment even though their titles and filename were neutral and the PDF text contains only foo. The foo control also displayed this fixture. Control: The same Everything search returned QA indexed content A for foo, demonstrating the fixture was indexed and the search route could retrieve its content.

- Affected Workflow and User Impact:
  An Everything search for the longer term returned an attachment whose indexed text contains only the shorter term in this check, adding an irrelevant result.

- Reproducibility:
  Consistently reproducible

### BUG-003: Restored item's tag is missing on immediate return to My Library

- Environment and Preconditions:
  Pinned Zotero 8.0.SOURCE.620d1b9 on Ubuntu/Xorg with a My Library book named QA restore unique bearing the unique tag qa-restore-unique; the tag was visible in the My Library tag selector before deletion. Recorded verification used the pinned desktop GUI.

- Steps to Reproduce:
  1. In My Library, confirm QA restore unique and its qa-restore-unique tag are visible.
  2. Move that item to Trash, open Trash, and choose Restore to Library for it.
  3. Return directly to My Library and inspect the tag selector, then switch to QA Small and back.

- Expected Behavior:
  The restored item's qa-restore-unique tag should be present in My Library's tag selector when the item reappears there, as specified by the accepted restored-tag claim.

- Basis for Expected Behavior:
  When My Library again visibly contains the restored item, its tag selector should list that item's qa-restore-unique tag. The tag was listed before deletion and again after switching views, so the immediate missing entry contradicts the current library state.

- Actual Behavior:
  The item reappeared in My Library, but the tag selector showed only barbaz and QAcontrol. After switching to QA Small and back, the selector showed blue, green, qa-restore-unique and red. Control: Before deletion, qa-restore-unique was visible in My Library's tag selector. The restored item was visible in the library list, and the tag reappeared after a second view change.

- Affected Workflow and User Impact:
  Immediately after restoring a tagged item, its tag cannot be used from the current library's tag selector until another view refresh.

- Reproducibility:
  Consistently reproducible

### BUG-004: Re-adding an Advanced Search condition admits an item that fails Match all

- Environment and Preconditions:
  Pinned Zotero desktop with disposable QA alpha red, QA alpha blue, and QA beta red books. QA alpha red has a red tag; QA alpha blue has a blue tag. Advanced Search is scoped to My Library with Match all. Recorded verification used the pinned desktop GUI.

- Steps to Reproduce:
  1. In Advanced Search for My Library, choose Match all with Title contains alpha and Tag contains red, then Search.
  2. Remove the Title row, add a row again, set Title contains alpha, and Search.
  3. Clear and rebuild those same two conditions as a control.

- Expected Behavior:
  The re-added Title condition should combine with Tag contains red under Match all and return only QA alpha red, as the original and fresh two-condition searches did.

- Basis for Expected Behavior:
  Match all requires every displayed condition; the initial and freshly rebuilt identical searches return only the book with both alpha in its title and red in its tags.

- Actual Behavior:
  The original two-condition search returned only QA alpha red. After the remove/re-add sequence, the visible conditions were Tag contains red and Title contains alpha, but results showed QA alpha blue and QA alpha red. QA alpha blue lacks the required red tag. Control: Clicked Clear, rebuilt a fresh Title contains alpha AND Tag contains red search in the same dialog, and observed only QA alpha red. A separate Match any search had shown the alpha union correctly before this test.

- Affected Workflow and User Impact:
  A user who edits an Advanced Search condition can receive an extra item that does not satisfy all displayed conditions, making the result list unreliable until the search is rebuilt.

- Reproducibility:
  Consistently reproducible

### BUG-005: Edit menu Undo stays disabled after a PDF highlight edit

- Environment and Preconditions:
  Pinned Zotero reader showing page 3 of the locally generated six-page QA reader PDF; selectable text on the page. Recorded verification used the pinned desktop GUI.

- Steps to Reproduce:
  1. Open the six-page QA reader PDF on page 3 and select the word selectable.
  2. Apply a yellow highlight and open Edit immediately.
  3. Inspect Undo and Redo, dismiss the menu, then press Ctrl+Z as a control.

- Expected Behavior:
  An annotation edit should be undoable through the Edit menu's Undo command; the enabled Ctrl+Z route demonstrates an undo operation exists.

- Basis for Expected Behavior:
  The edit is undoable by the reader's Ctrl+Z route, so the disabled Edit > Undo entry does not reflect the available undo operation.

- Actual Behavior:
  The yellow highlight appeared in the PDF. Edit > Undo and Redo were greyed out immediately after the edit. Pressing Ctrl+Z removed the new highlight. Control: The same highlight was successfully reversed by Ctrl+Z, showing that an undoable reader edit had occurred.

- Affected Workflow and User Impact:
  A user relying on Edit > Undo cannot invoke it for this PDF highlight even though the keyboard shortcut reverses the edit.

- Reproducibility:
  Consistently reproducible

### BUG-006: Related-item navigation does not select an item hidden by the active tag filter

- Environment and Preconditions:
  Pinned Zotero My Library contains related books QA related A and QA related B. A has tag red, B does not, and B appears in A's Related pane. Recorded verification used the pinned desktop GUI.

- Steps to Reproduce:
  1. In My Library, create related books QA related A and QA related B; tag A red and leave B without red.
  2. Without a tag filter, select A and double-click B in A's Related pane; confirm B becomes selected.
  3. Return to A, enable the red tag filter, and double-click the same B entry in the Related pane.

- Expected Behavior:
  B becomes selected, with the incompatible tag filter cleared if necessary.

- Basis for Expected Behavior:
  Following a Related-pane item should select its destination, clearing an incompatible tag filter as needed. The unfiltered control establishes that this exact relation and double-click route work.

- Actual Behavior:
  Without filtering, B became the selected library item. Under the red filter, the list kept A selected and B stayed hidden after the same Related-pane action. Control: The unfiltered Related-pane double-click selected B, demonstrating a working follow route for this relationship.

- Affected Workflow and User Impact:
  A user following a relation to an item outside the active tag filter remains on the source item until the filter is cleared manually.

- Reproducibility:
  Consistently reproducible

### BUG-007: Shift+Space does not scroll upward after clicking PDF text

- Environment and Preconditions:
  Pinned Zotero reader on a six-page local PDF; page 3 positioned at its middle, with lines 8-17 visible and upward/downward scroll room. No text selection or annotation palette was active. Recorded verification used the pinned desktop GUI.

- Steps to Reproduce:
  1. Open the attached six-page PDF in the pinned Zotero reader and navigate to the top of page 2, leaving upward and downward scroll room.
  2. Press Esc and Shift+Space without clicking PDF text; verify the reader moves to page 1 as the same-reader shortcut control, then return to the top of page 2.
  3. Click the visible page-2 text once and press Shift+Space; compare the viewport before and after.
  4. From page 2, click text and press Space as the downward-scroll control; press Esc and Shift+Space to verify upward scrolling is restored.

- Expected Behavior:
  Shift+Space scrolls upward in the PDF reader after a simple text click, as it does after Esc; Space continues to scroll downward.

- Basis for Expected Behavior:
  The complete official forum thread linked by GitHub issue #5674 describes Shift+Space as the previous-page shortcut, says a page click disables it until Esc, includes an Ubuntu 8.0.1 confirmation, and records a later 8.0.2 fix. In the pinned reader the existing Esc+Shift+Space control actually moves from page 2 to page 1; this establishes the shortcut behavior in the tested build without relying on the later fix alone.

- Actual Behavior:
  In the existing fixed-pin confirmation, the same six-page PDF stayed at page 2 line 1 after a simple text click and Shift+Space; the target before and after screenshots are byte-identical. After the click, Space scrolled down to page 2 line 10. Esc followed by Shift+Space moved upward to page 1 in the same reader.

- Affected Workflow and User Impact:
  After clicking PDF text, keyboard navigation loses its upward Shift+Space action until the user presses Esc, while downward Space still works.

- Reproducibility:
  Consistently reproducible

### BUG-008: Updating an attachment parent and note together silently keeps the old parent

- Environment and Preconditions:
  Pinned Zotero 8.0 on Ubuntu/Xorg, disposable local profile with sync disabled; two newly created Book items A and B and three linked-URL attachments initially under A. Recorded verification used the pinned application's supported in-process interface.

- Steps to Reproduce:
  1. In Zotero Tools > Developer > Run JavaScript, enable Run as async function and run probe.js, which creates books A and B and three linked-URL attachments under A.
  2. For the target attachment, set parentItem to B and note to "OFF-009 note combined" in one fromJSON()/saveTx() call; inspect its returned JSON and run db-probe.js to inspect itemAttachments.parentItemID.
  3. Compare with the same-run parent-only and note-only attachment controls.

- Expected Behavior:
  For the combined update, attachment 5 should be under B and contain the new note after one successful save, as each single-field control does for its own field.

- Basis for Expected Behavior:
  Zotero Item.fromJSON()/saveTx() is the application’s own item update route. The parent-only control moves an attachment to B and the note-only control saves its note; a single successful save requesting both fields should preserve both changes.

- Actual Behavior:
  Parent-only control moved attachment 3 from A (ID 1) to B (ID 2); note-only control saved the note on attachment 4 under A. Combined attachment 5 saved "OFF-009 note combined" but retained parent A: getAsync/toJSON returned parent key 7PHVH657 instead of requested WELATHU9. The real Zotero itemAttachments table likewise returned parentItemID 1 for attachment 5, versus 2 for parent-only attachment 3. No save exception appeared.

- Affected Workflow and User Impact:
  A local attachment reparenting operation combined with a note edit silently leaves the attachment under the old bibliographic item, so the intended parent organization is lost while the note appears saved.

- Reproducibility:
  Consistently reproducible

### BUG-009: A collection whose ID equals its library ID cannot be dragged to the library root

- Environment and Preconditions:
  Pinned Zotero 8.0.SOURCE.620d1b9 on Ubuntu/Xorg in a disposable local profile; preflight showed no collections. My Library has libraryID 1; newly created First, Second and Third collections received IDs 1, 2 and 3. First and Third were nested under Second before the drags. Recorded verification used the pinned desktop GUI.

- Steps to Reproduce:
  1. In a disposable profile with no collections, use fixture.js through Zotero’s Developer JavaScript dialog to create First (ID 1), Second (ID 2) and Third (ID 3), with First and Third nested under Second.
  2. Drag Third from Second onto My Library; it moves to the library root.
  3. Drag First from Second onto the same My Library row; inspect the tree and run result.js to query collection parents.

- Expected Behavior:
  First should move from under Second to the My Library root, as the distinct-ID Third collection does under the same GUI action.

- Basis for Expected Behavior:
  The frozen official forum report gives this exact fresh-profile collision and distinct-ID control. The tested GUI accepts the same root-drop action for Third, so a numeric equality between a collection ID and library ID should not change whether First can return to root.

- Actual Behavior:
  Third (ID 3) moved to root in the GUI and its parentCollectionID became null. First (ID 1, equal to libraryID 1) remained under Second after the attempted drop; the in-app database query still returned parentCollectionID 2 for First.

- Affected Workflow and User Impact:
  The first collection in a fresh library cannot be reorganized back to the library root by the normal collection-tree drag action when its numeric ID matches the library ID.

- Reproducibility:
  Consistently reproducible

### BUG-010: Merge Items discards a distinct Web Link when attachment titles match

- Environment and Preconditions:
  Pinned Zotero 8.0.SOURCE.620d1b9 on Ubuntu/Xorg in a disposable local profile. Two Book parents have the same title. Each has a Web Link attachment titled Shared title, but their URLs differ: /A/same and /B/same. Each also has one uniquely titled Web Link control, Unique A or Unique B. Recorded verification used the pinned desktop GUI.

- Steps to Reproduce:
  1. Run fixture.js in Tools > Developer > Run JavaScript with async enabled to create the two Books and four Web Links.
  2. Search My Library for the duplicate Book title, select both parents, and choose Merge Items from the context menu.
  3. Click Merge 2 items; expand the surviving Book and run result.js to inspect attachment URLs, parents, and deletion rows.

- Expected Behavior:
  All four Web Links should remain accessible under the merged parent because the two Shared title attachments point to different URLs. The two unique-title links provide an in-action transfer control.

- Basis for Expected Behavior:
  Different URL destinations are different attachments even when display titles match. In this GUI action, both uniquely titled controls survive and the frozen official forum records a maintainer acknowledgment that this same-title loss should be fixed.

- Actual Behavior:
  After the GUI merge, parent A (ID 12) remained active and parent B (ID 15) was deleted. Three links appeared under A: Shared title A (ID 13), Unique A (ID 14), and Unique B (ID 17). Shared title B (ID 16, URL ending /B/same) stayed attached to deleted parent B and was itself deleted; the raw post-merge query confirms distinct A/B URLs.

- Affected Workflow and User Impact:
  Merging duplicate references can remove access to one distinct Web Link solely because its display title matches another link.

- Reproducibility:
  Consistently reproducible

### BUG-011: RIS import places M1 author affiliation into Issue when IS is absent

- Environment and Preconditions:
  Pinned Zotero 8.0.SOURCE.620d1b9 on Ubuntu/Xorg in a disposable local profile, with its installed RIS.js translator. Use the attached complete synthetic Embase-style RIS target and control; both include the forum's M1 author affiliation and AD address, but the target omits IS. Recorded verification used the pinned desktop GUI.

- Steps to Reproduce:
  1. In Zotero choose File > Import > A file, import forum-134736-embase-complete-no-issue.ris, finish, and select the created journal article.
  2. Read its Issue field in the Info pane. Import forum-134736-embase-matched-with-issue.ris through the same GUI route and select that article.
  3. Compare the Issue fields. The two attached RIS files share the M1, AD, and empty issue URL parameter; the control adds IS  - 18 and has a distinct title for identification.

- Expected Behavior:
  The target has no IS tag, and its Embase M1 value is an author email and affiliation, so journal Issue should be empty. The matched control's IS 18 should produce Issue 18.

- Basis for Expected Behavior:
  The complete official forum example identifies M1 as Embase author-affiliation text and separately shows IS as the issue tag. The actual installed RIS.js maps IS to issue and AD to Author Address; its journalArticle M1-to-issue mapping is explicitly annotated as an EndNote hack. This Embase-shaped record is valid RIS with a terminating ER tag, and its URL also has an empty issue parameter. Treating an email and institution as the journal issue corrupts bibliographic metadata.

- Actual Behavior:
  After real File > Import, the target Info pane displayed '(Edelstein A., alexander@example.invalid; Lachance A.) Department of Orthopaedic Surgery, Sayre, PA, United States' in Issue. The matched control, with the same empty issue URL parameter and M1/AD text but IS 18, displayed Issue 18. Both imported as journal articles with Volume 30 and Date 2024.

- Affected Workflow and User Impact:
  The imported journal article's Issue field contains author contact and institutional text instead of an issue number.

- Reproducibility:
  Consistently reproducible

### BUG-012: Reopening the main window with a note window open hides the Linux menu

- Environment and Preconditions:
  Pinned Zotero 8.0.SOURCE.620d1b9 on Ubuntu/Xorg in a disposable profile. Main library window is maximized and displays File, Edit, View, Tools, Help. A standalone note with test text is available in the library. Recorded verification used the pinned desktop GUI.

- Steps to Reproduce:
  1. Open the test note in a tab, right-click the tab, and choose Move Tab > Move to New Window.
  2. With the independent note window still open, close only the main library window.
  3. Run the fixed build launcher again to reopen the main library window in the still-running Zotero process; inspect its top menu and window controls.
  4. For a recovery control, close the note and main windows and launch the same fixed build from a clean process.

- Expected Behavior:
  Reopening the main library window should display File/Edit/View/Tools/Help and ordinary right-aligned window controls, as before the close. A secondary note window should not alter the main window chrome.

- Basis for Expected Behavior:
  The same fixed build visibly had the standard menu and controls immediately before this action, and recovered them on a clean relaunch. The frozen Linux forum report describes exactly this sequence, with a separate Linux commenter reproducing it in Zotero 10.0.5.

- Actual Behavior:
  With note window 0x00802805 still open in Zotero PID 13325, the reopened main window 0x00802832 had no File/Edit/View/Tools/Help menu, and minimize/maximize/close controls appeared near the center of its upper bar. After all Zotero windows were closed, a fresh process PID 75744 restored the menu and normal right-aligned controls.

- Affected Workflow and User Impact:
  Users reopening the library while a note or reader window remains open lose normal menu navigation and window controls until the application is fully restarted.

- Reproducibility:
  Consistently reproducible

### BUG-013: Note search returns a note for a token present only in its hidden HTML attribute

- Environment and Preconditions:
  Pinned Zotero 8.0.SOURCE.620d1b9 on Ubuntu/Xorg in the disposable profile. Create a standalone note whose stored HTML is <div data-off009-marker="OFF009MARKUP1795072079637">OFF009VISIBLE1795072079637</div>; the first token appears only in an HTML attribute, and the second token is rendered note text. Recorded verification used the pinned desktop GUI and the pinned application's supported in-process interface.

- Steps to Reproduce:
  1. Open Tools > Developer > Run JavaScript in the real Zotero desktop application and execute issue-378-probe.js with Run as async function enabled. The script saves the standalone note above using Zotero.Item and saveTx().
  2. Using Zotero.Search on the user library, run Note contains OFF009MARKUP1795072079637 and record the returned item IDs.
  3. As a normal control, run the same Note contains search for the visible text OFF009VISIBLE1795072079637 and record the returned item IDs.
  4. In the real Zotero My Library window, enter OFF009MARKUP1795072079637 into Quick Search and observe the returned note row; clear the search, enter OFF009VISIBLE1795072079637, and observe the same row as the normal control.

- Expected Behavior:
  The note search for a token present only in the HTML attribute should not return the note; the same search for the user-visible note text should return it.

- Basis for Expected Behavior:
  GitHub issue #378, “Searching within notes should not consider markup,” gives the original attachment-note example and explains why matching HTML class or other markup words produces false search results. Zotero’s Note contains condition describes content of a note to a user; an HTML attribute is not rendered note content. The visible-text control checks the intended condition on the same saved note.

- Actual Behavior:
  The stored note has OFF009MARKUP1795072079637 only inside data-off009-marker. The real Zotero.Search Note contains query nevertheless returned item ID 37 for that markup-only token. The visible-text control also returned item ID 37. The raw application result reports version 8.0.SOURCE.620d1b9. The real My Library Quick Search also displayed the note row for the markup-only token and for the visible-text control.

- Affected Workflow and User Impact:
  A saved or advanced note search can include notes that do not contain the searched word in their visible text, so users cannot reliably isolate notes by readable content.

- Reproducibility:
  Consistently reproducible

### BUG-014: Changing an Advanced Search condition erases the entered value

- Environment and Preconditions:
  Pinned Zotero 8.0.SOURCE.620d1b9 on Ubuntu/Xorg. A disposable library contains a standalone note with visible text OFF009VISIBLE1795072079637 and several unrelated items. Recorded verification used the pinned desktop GUI.

- Steps to Reproduce:
  1. In the real desktop GUI, open Edit > Advanced Search. Set the first condition to Title contains and type OFF009VISIBLE1795072079637 into its value box.
  2. Open the condition menu and change Title to Creator without clearing or editing the value box.
  3. Click Search and inspect the condition value and result list.

- Expected Behavior:
  The entered query value remains in the value box when switching between these text conditions; changing the field alone should not silently turn the query into an empty one.

- Basis for Expected Behavior:
  The original Zotero forum report names this exact Title-to-Author transition. A Zotero maintainer replies "We'll fix" to the value-clearing complaint, and GitHub issue #4894 is titled "Preserve search value when switching search condition".

- Actual Behavior:
  Immediately before switching, the Title contains value box held OFF009VISIBLE1795072079637. After choosing Creator, the value box was empty. Searching then displayed four unrelated RIS items with Creator Edelstein, consistent with an empty Creator condition.

- Affected Workflow and User Impact:
  Changing a search field during query construction silently discards a typed term and can produce broad, misleading results; the user must re-enter the term.

- Reproducibility:
  Consistently reproducible

### BUG-015: Pasting comma-separated tags discards existing tag-input text

- Environment and Preconditions:
  Pinned Zotero 8.0.SOURCE.620d1b9 on Ubuntu 22.04/Xorg. A local Book item is selected with its right Tags pane open and an empty new-tag input. Recorded verification used the pinned desktop GUI.

- Steps to Reproduce:
  1. Click + in the Tags pane and type foo without submitting the tag.
  2. Place the caret after foo and paste the literal clipboard text bar,baz using Ctrl+V.
  3. Inspect the Split Tags dialog. As a matched control, cancel it, open a fresh tag input, type foo, and paste bar without a comma.

- Expected Behavior:
  Pasting delimited text into a nonempty tag input preserves the existing foo, either in the splitter choices or in the input after the dialog.

- Basis for Expected Behavior:
  The complete issue #5872 states this exact foo plus bar,baz sequence and identifies the lost input as the failure. Its linked PR is titled “Fix tag paste to include existing field text at cursor position.” The fixed-pin plain-text control shows that the same field normally retains foo when pasted into.

- Actual Behavior:
  The Split Tags dialog opened with only bar and baz selected; foo was absent from its choices. Behind the dialog, the tag input had been replaced by bar,baz. The plain-text paste control instead produced foobar in the same field.

- Affected Workflow and User Impact:
  A user preparing a tag can silently lose the text already typed when pasting a comma-separated tag list.

- Reproducibility:
  Consistently reproducible

### BUG-016: Long search condition dialogs hide lower rows and action buttons

- Environment and Preconditions:
  Pinned Zotero 8.0.SOURCE.620d1b9 on Ubuntu 22.04/Xorg at 1920x1080. The tested routes are the Advanced Search composer and Edit Saved Search for a 45-condition search. Recorded verification used the pinned desktop GUI.

- Steps to Reproduce:
  1. Open Advanced Search with Ctrl+Shift+F; verify Search, Clear, Save Search and the single condition are visible.
  2. Click the plus button on the first condition 25 times, then click the first-row plus button another 20 times to grow the list.
  3. Observe the lower condition rows and bottom action buttons relative to the 1080-pixel screen edge.
  4. Move the pointer over the condition list and scroll downward eight wheel steps; inspect whether the lower rows or action buttons become visible.
  5. Saved-search variant: execute the archived 45-condition Zotero.Search fixture, edit the saved search, try twelve wheel-down events and Page Down, and compare with a one-condition saved search.

- Expected Behavior:
  A long search condition list remains scrollable within a bounded dialog, so lower conditions and action buttons remain reachable while composing or editing a query.

- Basis for Expected Behavior:
  The full #5682 issue states that the condition list needs a bounded height and scrollbar. Linked official forum 128720 reports a saved Advanced Search with over 40 conditions whose bottom options and buttons cannot be reached; forum 120163 documents a related Linux no-scroll complaint. The short-list control and fixed-pin long-list wheel test establish the precise local failure.

- Actual Behavior:
  With the long list, the dialog reached the top screen edge and lower conditions plus Search/Save Search fell below the bottom screen edge. Eight downward wheel events over the list did not move any row or reveal those controls; the only screenshot difference is the first plus-button hover state. With one condition, the controls were visible. The saved-search edit variant likewise showed only about 28 of 45 conditions, with OK/Cancel below the screen edge; twelve wheel events and Page Down did not move the list. Its one-condition edit control showed the footer.

- Affected Workflow and User Impact:
  A user composing or editing a long search cannot visually reach lower conditions or normal action buttons with the mouse at this display size.

- Reproducibility:
  Consistently reproducible

### BUG-017: Copying Arabic PDF text drops the space after punctuation

- Environment and Preconditions:
  Pinned Zotero 8.0.SOURCE.620d1b9 on Ubuntu 22.04.3/Xorg at 1920x1080. Import fixture.pdf, a two-page LibreOffice-generated PDF from fixture.html, and open page 2 in the actual PDF reader. Recorded verification used the pinned desktop GUI.

- Steps to Reproduce:
  1. On page 2, locate the Arabic line الجذر. يُقاس and verify the visible gap after the period.
  2. Triple-click near the middle of that line to select text spanning the period and first character of the following word; press Ctrl+C and inspect the clipboard text.
  3. In the same PDF, triple-click the plain Arabic line كلمة ثانية, press Ctrl+C and compare its clipboard text.

- Expected Behavior:
  Copying selected Arabic PDF text preserves the space after punctuation, as the source and visible line do, just as it preserves the space in the plain Arabic control.

- Basis for Expected Behavior:
  The complete official forum topic reports the same punctuation-boundary loss in Zotero 10.0.8. The fixture HTML contains a literal space in `الجذر. يُقاس`; the pinned-reader screenshot shows that gap, and the same-PDF plain Arabic control retains its space. The current fixed-pin observation establishes the narrower Zotero 8.0 claim directly; the forum version alone is not the pin contract.

- Actual Behavior:
  The selected target span crosses the period and beginning of the next word, but the clipboard contains `الجذر.ي` with no space. The same action on `كلمة ثانية` copies `كلمة ثانية` with its space intact.

- Affected Workflow and User Impact:
  Copied quotations and notes from Arabic PDFs can join words across punctuation, corrupting text used in research and citation workflows.

- Reproducibility:
  Consistently reproducible

### BUG-018: Changing a parent item type leaves its automatically renamed PDF filename stale

- Environment and Preconditions:
  Pinned Zotero 8.0.SOURCE.620d1b9 on Ubuntu/Xorg in a disposable user library. The metadata-change auto-rename preference is true. Temporarily set the library attachment rename template to `{{ itemType suffix=" - " }}{{ title truncate="100" }}`; the script restores the prior template in finally. Use one ordinary Book with a stored PDF as target and another as control. Recorded verification used the pinned desktop GUI and the pinned application's supported in-process interface.

- Steps to Reproduce:
  1. In Tools > Developer > Run JavaScript with async enabled, run issue-5963-type-control.js. It creates two Books, imports the same local PDF under each, and explicitly normalizes each starting filename using the installed renameFileFromParent interface.
  2. Change only the target parent from Book to Journal Article with setType()/saveTx(); change only the control Book title with setField()/saveTx(). Wait for the application rename observer, then inspect the returned parent types, filenames, computed template names and eligibility.
  3. After the script restores the template, run issue-5963-check.js and select each PDF child in My Library to compare the persisted filename in Attachment Info.

- Expected Behavior:
  With the configured itemType template, the target PDF should change its prefix from `book -` to `journalArticle -` after the parent type changes. The Book control should update its filename when its title changes.

- Basis for Expected Behavior:
  The full Zotero forum discussion has a Zotero Team confirmation that changing item type can stop automatic renaming until restart; the public issue names the same failure. The pinned renameFiles.mjs registers a metadata-change observer when the preference is true and calculates a new filename from parent metadata. The same-run Book control proves that the observer and template can rename a stored PDF in this build. A later repair patch identifies the type-change handling order and adds corresponding regression tests, but is not the sole basis.

- Actual Behavior:
  Target parent ID 176 became journalArticle, but attachment ID 177 stayed `book - OFF0095963TYPE 1795096502175 target.pdf` instead of the computed `journalArticle - OFF0095963TYPE 1795096502175 target.pdf`. Control parent ID 178 stayed Book and attachment ID 179 changed from `book - OFF0095963TYPE 1795096502175 control before.pdf` to `book - OFF0095963TYPE 1795096502175 control after.pdf`. A later read-only query and both real GUI Attachment Info panes confirmed the persisted filenames; the old template was restored to null.

- Affected Workflow and User Impact:
  A user who changes an item type can retain a misleading filename based on the previous type even though automatic renaming is enabled, leaving stored PDFs inconsistent with current metadata.

- Reproducibility:
  Consistently reproducible

### BUG-019: Pasting HTML paragraphs into a PDF annotation comment removes their boundary

- Environment and Preconditions:
  Pinned Zotero 8.0.SOURCE.620d1b9 on Ubuntu 22.04.3/Xorg in the disposable user library. Open a PDF in Zotero Reader, create a highlight, and focus its left-sidebar Add comment editor. In Firefox, open issue-4794-clipboard.html and select/copy both paragraphs. The actual clipboard offers text/html with two <p> elements and text/plain with paragraph breaks. Recorded verification used the pinned desktop GUI.

- Steps to Reproduce:
  1. Copy both visible paragraphs, 'Alpha beta' and 'Gamma delta', from the local Firefox page with Ctrl+A, Ctrl+C; confirm both clipboard formats are available.
  2. In the Zotero Reader highlight annotation comment editor, press Ctrl+V and inspect the inserted text.
  3. Control: select the inserted comment, retain the same Firefox clipboard, press Ctrl+Shift+V, and inspect the paragraph separation.

- Expected Behavior:
  Pasting two source paragraphs into an annotation comment should preserve a line or paragraph boundary, as the same clipboard's plain-text representation does.

- Basis for Expected Behavior:
  GitHub issue #4794 explicitly identifies HTML clipboard paste into annotation text/comments and loss of all newlines without spaces. The linked original forum report documents the same failure and the plain-paste contrast. The Firefox source and its actual text/html and text/plain clipboard targets both contain distinct paragraphs; the pinned Reader's plain-paste path retains them in the identical comment editor.

- Actual Behavior:
  Ctrl+V inserts 'Alpha betaGamma delta' as one uninterrupted line. With the same Firefox clipboard and comment editor, Ctrl+Shift+V inserts 'Alpha beta' and 'Gamma delta' on separate lines with the source paragraph gap. No caret-jump or undo failure is claimed in this test.

- Affected Workflow and User Impact:
  Pasting multi-paragraph research notes or web text into PDF annotation comments silently joins sentences and damages readability.

- Reproducibility:
  Consistently reproducible

### BUG-020: Malformed multipart import leaves the connector HTTP server unresponsive

- Environment and Preconditions:
  Pinned Zotero 8.0.SOURCE.620d1b9, installed from the task package and running on Ubuntu 22.04.3/Xorg. The local connector HTTP server responds on 127.0.0.1:23119. A five-line RIS fixture is sent with Content-Type: multipart/form-data;charset=utf-8 and no boundary. Recorded verification used the pinned application's supported in-process interface.

- Steps to Reproduce:
  1. Start the packaged Zotero build and confirm GET http://127.0.0.1:23119/connector/ping returns HTTP 200.
  2. POST the archived multipart-ris.ris to /connector/import with Content-Type: multipart/form-data;charset=utf-8, X-Zotero-Version: 5.0.211, X-Zotero-Connector-API-Version: 3, and the archived Origin header; use a six-second client timeout.
  3. Immediately request /connector/ping again with a six-second timeout, then restart Zotero and repeat the ping as a recovery control.

- Expected Behavior:
  A malformed import request may be rejected, but it should receive a bounded error response and leave the independent /connector/ping endpoint responsive.

- Basis for Expected Behavior:
  HTTP request isolation and the connector ping endpoint’s observed HTTP 200 behavior before the malformed request and after a Zotero restart establish the control. The upstream issue #6009 identifies this exact missing-boundary request and expects a single 400 response without continuing endpoint processing.

- Actual Behavior:
  The baseline ping returned HTTP 200 in 0.003 seconds. The malformed import returned no bytes and curl timed out after 6.001 seconds. The subsequent ping also returned no bytes and timed out after 6.001 seconds while zotero-bin remained running and listening on 23119. After terminating and restarting the same packaged build, ping again returned HTTP 200 in 0.002 seconds. This check did not establish whether the GUI was responsive.

- Affected Workflow and User Impact:
  A single malformed connector import prevented subsequent connector requests in the observed session until Zotero was restarted.

- Reproducibility:
  Consistently reproducible

### BUG-021: Note editor Redo works by keyboard while Edit menu Redo remains disabled

- Environment and Preconditions:
  Pinned Zotero 8.0.SOURCE.620d1b9 on Ubuntu 22.04.3/Xorg. A standalone note is open in the right-side note editor; no PDF annotation is involved. Recorded verification used the pinned desktop GUI.

- Steps to Reproduce:
  1. Create a standalone note and type 'OFF009 redo alpha' in its body.
  2. With the note editor focused, press Ctrl+Z to remove the text, then open Edit and inspect Redo.
  3. Return focus to the note editor and press Ctrl+Shift+Z as a control.

- Expected Behavior:
  After undoing note text, Edit > Redo should be enabled and invoke the same available redo operation as the displayed Ctrl+Shift+Z shortcut.

- Basis for Expected Behavior:
  The Edit menu labels Redo with Ctrl+Shift+Z. The same note editor restores the removed text when that shortcut is used, proving a redo operation exists after this undo. Issue #5880 describes this note-editor menu state and links the older #3398 report of the same problem.

- Actual Behavior:
  After Ctrl+Z, the note body is empty and Edit > Redo is gray and unavailable. Returning to the editor and pressing Ctrl+Shift+Z restores the entire 'OFF009 redo alpha' text. The Edit menu also showed Redo disabled immediately after typing, before the undo.

- Affected Workflow and User Impact:
  A user operating the standalone note editor through the application menu cannot access an available redo operation after undoing text.

- Reproducibility:
  Consistently reproducible

- Additional Observation:
  Typing QA3398, undoing with Ctrl+Z and using Ctrl+Shift+Z shows working keyboard Undo/Redo while Edit > Redo stays disabled. The source forum acknowledges that Edit > Redo remains disabled for technical reasons while its keyboard shortcut works.

- Additional Observation:
  Menu Undo and Ctrl+Z both remove entered text; Edit > Redo stays disabled after Undo.

### BUG-022: Connector HTTP server stays unavailable after its startup port becomes free

- Environment and Preconditions:
  Pinned Zotero 8.0.SOURCE.620d1b9 installed from the task package on Ubuntu 22.04.3/Xorg. The original profile's /connector/ping responds on 127.0.0.1:23119. A copied temporary profile is launched while a local Python socket holds 127.0.0.1:23119; the original profile is restored after the test. Recorded verification used the pinned application's supported in-process interface.

- Steps to Reproduce:
  1. Confirm the original Zotero profile returns HTTP 200 from /connector/ping on 23119, then close Zotero and copy its profile to a temporary path.
  2. Bind a local socket to 127.0.0.1:23119, launch the packaged Zotero with the temporary profile, and retain the blocker for at least 15 seconds after Zotero opens its other local listeners.
  3. Release the socket, wait 20 more seconds, inspect Zotero-owned listening ports, and request /connector/ping on 23119 and adjacent 23120-23124 ports.
  4. Restart the same temporary profile without a blocker and repeat the listener and ping controls; finally restore the original profile.

- Expected Behavior:
  When 23119 becomes free, the connector server should become reachable, or Zotero should present a recoverable binding failure; a brief startup conflict should not silently leave the connector unavailable for the session.

- Basis for Expected Behavior:
  The same packaged build returned HTTP 200 from /connector/ping before the conflict and after restarting the temporary profile. Issue #5999 documents connector loss after temporary port occupation, although its Zotero 9 report observed fallback-port persistence rather than this pinned build's no-listener outcome.

- Actual Behavior:
  At 06:07:54 UTC the original profile returned HTTP 200. With the blocker active, Zotero pid 66717 listened on 19876 and 23116 but not 23119; the blocker held 23119. After the blocker exited at 06:08:18, Zotero still had no connector listener 20 seconds later. Requests to 23119 and 23120-23124 were refused. After restarting the same temporary profile without the blocker, pid 67012 listened on 23119 and /connector/ping returned HTTP 200. No fallback port or persisted httpServer.port preference was observed, and the original profile was restored with HTTP 200.

- Affected Workflow and User Impact:
  A transient local port conflict at startup left the observed Zotero session unable to answer connector requests until restart, even after the port was free.

- Reproducibility:
  Consistently reproducible

### BUG-023: Toggling an unrelated group loses the selected feed

- Environment and Preconditions:
  Pinned Zotero 8.0.SOURCE.620d1b9 on Ubuntu 22.04.5 with a test 1920x1080 Xvfb display and isolated synthetic profile. The real application has Group B above two local feed rows. Group B and the feeds are unsynced local fixtures. Zotero's in-app Run JavaScript interface sets focus to Group B while a feed stays selected; the disclosure control is then clicked with the real mouse. This is a GUI component check, not a complete keyboard navigation trial.

- Steps to Reproduce:
  1. In the isolated profile, expand Group B above the feeds and select Feed 1 (row ID L5). In Tools > Developer > Run JavaScript, set collectionsView.selection.focused to collectionsView.getRowIndexByID('L3') without changing the selected feed. Confirm the selected row resolves to L5 and the focused row to L3.
  2. Click Group B's disclosure control with the mouse to collapse it, then inspect the selected row identity and the visible tree.
  3. For the other variant, collapse Group B, select Feed 0 (L4), and again focus Group B (L3) through the in-app interface while retaining the feed selection.
  4. Click Group B's disclosure control with the mouse to expand it, then inspect the selected row identity and the active library shown in the top navigation.

- Expected Behavior:
  Toggling an unrelated group above a selected feed should preserve that feed's selection and active library, even when keyboard focus is on the group row.

- Basis for Expected Behavior:
  The tree shows a separate selected feed and focused group before each click. Expanding or collapsing Group B changes rows above the feed, not the feed itself. Issue #5974 expressly describes selection loss after focus moves away and includes a mouse-toggle variant.

- Actual Behavior:
  Before collapse, Feed 1 was selected at index 55 (L5) while Group B was focused at index 47 (L3). After the mouse collapse, selected index stayed 55 but no visible row resolved at that index, and the selected feed row disappeared. Before expansion, Feed 0 was selected at index 50 (L4) with Group B focused at 47. After the mouse expansion, selected index stayed 50 but resolved to Group B row U3; top navigation switched from Feed 0 to Group B. The before states are matched controls for each variant.

- Affected Workflow and User Impact:
  Changing an unrelated group can lose the selected feed or switch the active library, interrupting feed navigation in the tested focus-away state. The app-internal focus setup limits this finding to the real GUI component route.

- Reproducibility:
  Consistently reproducible

### BUG-024: Pressing Enter after double-clicking a citation adds the same item twice

- Environment and Preconditions:
  Real fixed Zotero 8.0.SOURCE.620d1b9 from the existing runtime bundle; Ubuntu 22.04.5 host, Xvfb without a window manager, isolated Zotero and Writer profiles, Corretto 11.0.31. LibreOffice 7.3.7.2 and bundled Zotero OXT 7.0.6 with registered Java component. One selectable untitled book in My Library.

- Steps to Reproduce:

  1. Use Writer 7.3.7.2 with Java 11 enabled and the bundled Zotero OXT 7.0.6 registered for the same qa Writer profile. The package installer must provide Writer plus matching UNO Java packages and register /opt/swe-gui/apps/zotero/integration/libreoffice/Zotero_LibreOffice_Integration.oxt. Start a blank Writer document and the fixed Zotero profile with one selectable local Book item; no account or synchronization is required.
  2. In Writer 7.3 with the bundled Zotero OXT, open Add/Edit Citation, choose Chicago author-date, and switch to Library mode.
  3. Double-click the sole selectable book to add one citation bubble.
  4. Explicitly focus the Citation Dialog and press Enter; inspect its bubbles and whether the dialog closes.
  5. In a fresh dialog, single-click that book and press Enter to add it, then press Enter again; observe the single inserted citation and closed dialog.

- Expected Behavior:
  Focus is in bubble input and Enter accepts the citation without duplication.

- Basis for Expected Behavior:
  After an item is already added, the submission action should not add it again. The fresh single-click/Enter control distinguishes selection from submission.

- Actual Behavior:
  Double-click added one bubble; subsequent Enter added a second bubble for the same sole library item and left the dialog open.

- Affected Workflow and User Impact:
  The user attempting to submit the chosen citation instead gets a duplicate selection and an open dialog.

- Reproducibility:
  Consistently reproducible
