# Bug QA Report

## Basic Information

- Software Under Test: AppFlowy
- Software Version: AppFlowy 0.9.4, fixed commit 8d0d968e9b37e35b17fb661fa8ed294a08de6d66; installed build.
- Shared Test Environment: Ubuntu 22.04.3 LTS, x86_64; GNOME on Xorg at 1920 x 1080.

## Bug List

### BUG-001: Dragging a ranged calendar item leaves it on its original date

- Environment and Preconditions:

  The November 2026 Calendar contained Range Test, saved with Start Date November 18 and End Date November 20. A separate single-day card on November 19 supplied the drag control.

- Steps to Reproduce:

  1. Open Range Test and verify the November 18 to November 20 date range, then close the editor.
  2. Drag Range Test from the November 18 cell toward November 19 and release.
  3. Drag the single-day control card from November 19 to November 20 using the same desktop pointer route.

- Expected Behavior:

  The ranged card moves to November 19 while retaining its duration.

- Basis for Expected Behavior:

  A calendar drag to a new day should update the item's placement; the same view demonstrably permits this for a single-day card.

- Actual Behavior:

  Range Test remained on November 18 after release. The single-day control moved to November 20 and displayed November 20 as its date.

- Affected Workflow and User Impact:

  Rescheduling this ranged item by drag did not work in the tested month view; editing its dates remains a separate possible route.

- Reproducibility:
  Consistently reproducible

- Verification Method:

  execution in the test virtual machine

### BUG-002: Board card draft survives cancellation and can commit as Untitled

- Environment and Preconditions:

  A local Board view had a No Type column and a New card footer.

- Steps to Reproduce:

  1. Click New and type abc in the title editor.
  2. Press Escape to close that draft.
  3. Click New again and inspect the second title editor.
  4. Variant: in a Board column with existing cards, click New, type abc, click outside, reopen New, and press Enter while abc is selected.

- Expected Behavior:

  A cancelled Board draft should not prefill the next New editor; accepting a reopened draft should retain its typed title.

- Basis for Expected Behavior:

  Escape and blur both close the visible draft editor. A separate fresh title control committed normally; issue #8922 documents the same stale draft and empty-title guard in its complete archived timeline.

- Actual Behavior:

  After Escape, the next New editor reopened with abc selected. In a separate blur variant on this pinned build, reopening New selected abc and Enter committed an Untitled card while leaving a blank editor below it.

- Affected Workflow and User Impact:

  Cancelled title text can carry into later Board creation, and accepting the selected stale draft can silently create an Untitled card.

- Reproducibility:
  Consistently reproducible

- Verification Method:

  execution in the test virtual machine

### BUG-003: A Settings tooltip intercepts a click on the neighboring Search row

- Environment and Preconditions:

  In the AppFlowy desktop sidebar, the Settings icon sits above Search. Hovering Settings displayed an Open Settings tooltip across the right side of Search.

- Steps to Reproduce:

  1. Hover the Settings icon, then move the pointer onto the tooltip over Search.
  2. Click Search at the overlapped point x=560,y=211.
  3. Click the uncovered Search label at x=420,y=216 as a control.

- Expected Behavior:

  The tooltip hides after the pointer leaves Settings, and a click on Search opens Search without an intervening dismissal.

- Basis for Expected Behavior:

  The adjacent Search row is an interactive navigation control; tooltip content should not consume its click after Settings loses hover.

- Actual Behavior:

  The Settings tooltip remained over the right side of Search. The first overlapped click dismissed it without opening Search. The later uncovered click opened the Search dialog.

- Affected Workflow and User Impact:

  A user clicking the covered portion of Search needs another click or an uncovered point to navigate; this check does not show the entire row is blocked.

- Reproducibility:
  Consistently reproducible

- Verification Method:

  execution in the test virtual machine

### BUG-004: A three-day calendar item appears only on its start date

- Environment and Preconditions:

  Range Test was saved in the November 2026 Calendar with Start Date November 18 and End Date November 20.

- Steps to Reproduce:

  1. Open Range Test and confirm the saved November 18 to November 20 range.
  2. Close the editor and inspect the November 18, 19, and 20 month-view cells.
  3. Compare the separately placed single-day control card in the same Calendar.

- Expected Behavior:

  The saved date range is visible or represented across November 18 through November 20.

- Basis for Expected Behavior:

  An enabled End Date denotes a multi-day item; the same Calendar renders ordinary single-day placement and its updated date.

- Actual Behavior:

  Range Test appeared only in the November 18 cell. November 19 and 20 showed no continuation, although the editor retained the November 20 End Date.

- Affected Workflow and User Impact:

  The month view conceals the remaining two days of this scheduled item in the tested view.

- Reproducibility:
  Consistently reproducible

- Verification Method:

  execution in the test virtual machine

### BUG-005: Converting a child Document block to Text sends its page to Trash

- Environment and Preconditions:

  On the pinned AppFlowy 0.9.4 Linux desktop in a local workspace, QA Source Cases contained a child Document block titled Nested QA Pag. Its child page contained the unique body text Unique nested page content 7613.

- Steps to Reproduce:

  1. In the parent page, open the six-dot grip menu for Nested QA Pag.
  2. Choose Turn into, then choose Text.
  3. Inspect the parent page and sidebar, then open the built-in Trash.
  4. As a control, create a separate ordinary Text block containing Control transform text and convert it to Heading 1 using the same menu.

- Expected Behavior:

  The conversion preserves the child title as text and keeps the child content in the document hierarchy, or warns before any removal.

- Basis for Expected Behavior:

  The command is labelled Turn into → Text rather than Delete. In the same desktop, turning an ordinary Text block into Heading 1 retained its full content. A type change should preserve user content unless removal is explicitly requested.

- Actual Behavior:

  After choosing Text, the parent became empty and the child disappeared from the sidebar. Trash listed Nested QA Pag. The ordinary Text-to-Heading 1 control retained its text.

- Affected Workflow and User Impact:

  A user can lose a child document from its parent navigation when changing its block type and must find and restore the page from Trash before using its content again.

- Reproducibility:
  Consistently reproducible

- Verification Method:

  execution in the test virtual machine

### BUG-006: A date mention heading appears as a dollar sign in the Outline

- Environment and Preconditions:

  AppFlowy 0.9.4 at the pinned commit on the Linux desktop, in a local workspace. The page Outline date QA contains an H1 with an @Today date mention; the guest showed Nov 19, 2026. The page also contains an Outline block.

- Steps to Reproduce:

  1. Create a page and insert Heading 1 through /heading.
  2. Type @ in that heading and select Today from the date suggestions.
  3. In the next block, insert Outline through /outline.
  4. Add another Heading 1 containing Control heading and compare both entries in the Outline.

- Expected Behavior:

  The Table of Contents shows the visible date heading text or date value, alongside the ordinary heading text.

- Basis for Expected Behavior:

  The Outline is labelled Table of Contents. It mirrors the same page's ordinary heading text, and the date heading visibly renders @Nov 19, 2026 rather than $.

- Actual Behavior:

  The H1 renders @Nov 19, 2026 with a date icon, but its Outline entry is only $. The ordinary Control heading appears correctly in that same Outline.

- Affected Workflow and User Impact:

  Date-based sections cannot be identified by their Outline entries; a document with multiple date headings presents indistinguishable $ links.

- Reproducibility:
  Consistently reproducible

- Verification Method:

  execution in the test virtual machine

### BUG-007: A valid LaTeX equation displays an internal CrNode build exception

- Environment and Preconditions:

  Pinned AppFlowy 0.9.4 desktop on Ubuntu/Xorg, anonymous local workspace. The page LaTeX QA contains a Math Equation block that initially rendered E = mc^2.

- Steps to Reproduce:

  1. Open the Math Equation block and choose Edit.
  2. Replace the formula with the LaTeX input from issue #7949. The exact text used in the observation is not included in this package, so exact replay requires obtaining that input from the issue.
  3. Click Done and inspect the rendered block.

- Expected Behavior:

  The equation renders without an internal exception.

- Basis for Expected Behavior:

  The same block renders E = mc^2 normally, and the issue supplies the full formula as a renderable LaTeX input.

- Actual Behavior:

  Instead of equation output, the block displays “Build Exception: Unsanitized build exception detected: Unsupported operation: Temporary node CrNode encountered..Please report this error with correponding input.”

- Affected Workflow and User Impact:

  Users see an internal error rather than their equation in a document or imported note.

- Reproducibility:
  Consistently reproducible

- Verification Method:

  execution in the test virtual machine

### BUG-008: Editing an inline Grid in a duplicated page also changes the original Grid

- Environment and Preconditions:

  Pinned AppFlowy 0.9.4 Linux desktop in an anonymous workspace. Two separate pages with inline Grids were duplicated using the sidebar Duplicate command. In one fixture the original Grid had OriginalUnique and the copy initially had no CopyOnly row; in the other, the original Grid8432 row alpha beta had Done unchecked.

- Steps to Reproduce:

  1. Open Database duplication Q with its inline Grid and OriginalUnique row; duplicate the page from its sidebar menu.
  2. Open Database duplication Q (Copy), confirm CopyOnly is absent, add CopyOnly only in the copied Grid, then inspect the original and revisit the copy.
  3. In a separate fixture, confirm the original Link hover QA page's Grid8432 row alpha beta has Done unchecked, then duplicate that page.
  4. Check Done for alpha beta in the copied Grid8432; inspect the original immediately and again after reopening it.

- Expected Behavior:

  Adding a row or editing a cell in a duplicated page's inline Grid leaves the original Grid data unchanged.

- Basis for Expected Behavior:

  Both commands create distinct pages identified as copies. Each original Grid was captured before the copy-side edit; a duplicate should preserve independent data rather than forward edits to the source.

- Actual Behavior:

  In the first fixture, CopyOnly appeared in the original after being added only to the copied Grid and remained in the copy on revisit. In the separate checkbox fixture, checking Done only in the copied Grid also checked the original row; the change persisted after reopening the original.

- Affected Workflow and User Impact:

  Editing a copied page can unintentionally add or alter records in its source Grid.

- Reproducibility:
  Consistently reproducible

- Verification Method:

  execution in the test virtual machine

### BUG-009: Returning to a sorted Grid view hides its active Sort indicator

- Environment and Preconditions:

  Pinned AppFlowy 0.9.4 desktop on Ubuntu/Xorg, anonymous local workspace. A document has an inline Grid with rows OriginalUnique and CopyOnly and multiple Grid views.

- Steps to Reproduce:

  1. Select a Grid view and apply Name ascending through the toolbar Sort menu; confirm that the Sort chip appears and CopyOnly precedes OriginalUnique.
  2. Open another document, then return to the Grid's parent document.
  3. Select the previously sorted Grid view and inspect the sort controls and row order.
  4. Click the toolbar Sort button and open the Sort chip's rule popover.

- Expected Behavior:

  The selected view visibly indicates its persisted Name ascending sort after returning to the document.

- Basis for Expected Behavior:

  The UI initially displays a Sort chip when Name ascending is applied, and its later popover confirms that the rule still exists. Issue #7768 documents the expected visibility of active view rules.

- Actual Behavior:

  The sorted view still places CopyOnly before OriginalUnique, but the Sort chip is absent after the return. Clicking the toolbar Sort button makes the chip appear, and its popover shows the existing Name Ascending rule.

- Affected Workflow and User Impact:

  The hidden indicator makes a persistent row order change difficult to recognize when users revisit a database view.

- Reproducibility:
  Consistently reproducible

- Verification Method:

  execution in the test virtual machine

### BUG-010: Grid Tab navigation skips an editable multi-select Tags column

- Environment and Preconditions:

  Pinned AppFlowy 0.9.4 desktop on Ubuntu/Xorg in an anonymous local workspace. An inline Grid has Name (text), Tags (multi-select), Done (checkbox), and Text columns in that order.

- Steps to Reproduce:

  1. Click the first row's Name cell so its text caret is active.
  2. Press Tab once; inspect which cell receives focus.
  3. Press Tab again; inspect the next cell.
  4. As controls, click Tags directly to open its editor, then click Name, press Tab and Space.

- Expected Behavior:

  Tab from Name focuses the adjacent editable Tags cell before Done; the next Tab then advances to Done.

- Basis for Expected Behavior:

  Tags is the next visible column and direct clicking opens its editor. The Grid accepts Tab and Space in other cells. Issue #7795 describes skipped property cells in keyboard traversal.

- Actual Behavior:

  The first Tab bypasses Tags and lands on Done; the second reaches Text. In the control sequence, Space after one Tab checks Done, confirming the keyboard destination.

- Affected Workflow and User Impact:

  Keyboard-only Grid editing skips a multi-select property and requires pointer input to reach it.

- Reproducibility:
  Consistently reproducible

- Verification Method:

  execution in the test virtual machine

### BUG-011: Clicking a collapsed parent page name expands its child list

- Environment and Preconditions:

  Pinned AppFlowy 0.9.4 Linux desktop, anonymous local workspace. The page Database duplication Q has a child Grid page named Untitled; the parent can be collapsed in the sidebar.

- Steps to Reproduce:

  1. Create a parent page with a child Grid page in the sidebar.
  2. Click the parent's disclosure arrow to collapse its child list, then open another page.
  3. Click the collapsed parent's name, away from its disclosure arrow, and inspect the sidebar.
  4. Collapse the parent and repeat the name click; use the arrow separately as a control.

- Expected Behavior:

  Clicking a collapsed parent's name should open the parent document while keeping its child list collapsed; the separate disclosure arrow should expand the child list.

- Basis for Expected Behavior:

  The sidebar has distinct page-name and disclosure-arrow targets. Issue #8092 records the prior and expected name-versus-arrow behavior; the arrow control in this build expands the child list directly.

- Actual Behavior:

  The child Grid row appeared beneath the parent immediately after clicking the parent's name, despite its previously collapsed state. The same expansion occurred on a repeat click.

- Affected Workflow and User Impact:

  Opening a parent page expands its hierarchy and forces users to collapse it again when navigating a sidebar with many child pages.

- Reproducibility:
  Consistently reproducible

- Verification Method:

  execution in the test virtual machine

### BUG-012: Filtering a Grid leaves its Count footer stale until the calculation is reselected

- Environment and Preconditions:

  Pinned AppFlowy 0.9.4 Linux desktop, anonymous local workspace. A Grid view has two named rows (OriginalUnique and CopyOnly), two blank-name rows, and a Name footer calculation showing COUNT 2 before filtering.

- Steps to Reproduce:

  1. In the Grid, create two named rows OriginalUnique and CopyOnly; set the Name footer calculation to Count and confirm COUNT 2.
  2. Add a Name Contains CopyOnly filter so only CopyOnly remains visible.
  3. Read the Name footer before changing any calculation settings.
  4. Switch the footer calculation to Count not empty and then back to Count as a control.

- Expected Behavior:

  A Grid footer Count should reflect the rows matching the active filter: one visible row after filtering to CopyOnly.

- Basis for Expected Behavior:

  The fixed UI presents one matching row after filtering and recalculates COUNT 1 when the calculation type is reselected. Issue #8009 requests immediate recalculation; its two comments distinguish the Web app and say a later 0.10.7 release fixes this desktop behavior.

- Actual Behavior:

  Immediately after applying the filter, the one-row Grid still displayed COUNT 2. Changing the calculation to Count not empty showed FILLED 1; switching back to Count showed COUNT 1 without changing the filter or data.

- Affected Workflow and User Impact:

  Filtered Grid summaries can display stale totals until users manually reselect a calculation, leading to incorrect counts while reviewing a subset of records.

- Reproducibility:
  Consistently reproducible

- Verification Method:

  execution in the test virtual machine

### BUG-013: An inline Grid in a row-document modal lacks its row management menu

- Environment and Preconditions:

  Pinned AppFlowy 0.9.4 Linux desktop, anonymous local workspace. A document contains an inline Grid with a row named Outer row 8097; that row is open in its document modal. A second Grid inside the modal has a named row Inner row 8097.

- Steps to Reproduce:

  1. In a document, create an inline Grid and name one row Outer row 8097.
  2. Open Outer row 8097 as a document modal and insert a new Grid in its body.
  3. Name one nested Grid row Inner row 8097. Hover its row and left gutter, then attempt to open row actions.
  4. Use the inner Grid open-as-page control. Hover Inner row 8097 and click its left row handle for a matched control.
  5. Return to Outer row 8097 modal and compare the same nested row again.

- Expected Behavior:

  A row in an inline Grid should expose its row-management actions from the row-document modal, including Delete, as it does when that same Grid is opened as a full page.

- Basis for Expected Behavior:

  The fixed UI allows creation and editing of the inner Grid within the modal. In the same fixture, opening that Grid as a page exposes the row handle and Delete menu. Issue #8097 reports that row management within a database document is unavailable.

- Actual Behavior:

  In the row-document modal, Inner row 8097 was editable but its left gutter exposed no row handle or Delete menu; right-clicking the cell offered only text-edit commands. Opening the same Grid as a page exposed the handle and a Delete menu for Inner row 8097.

- Affected Workflow and User Impact:

  Users editing a Grid inside a database row document must leave the modal and open the embedded Grid as a page to delete or manage its records.

- Reproducibility:
  Consistently reproducible

- Verification Method:

  execution in the test virtual machine

### BUG-014: Pasting into an @ page-reference search inserts only the letter v

- Environment and Preconditions:

  Pinned AppFlowy 0.9.4 Linux desktop, anonymous local workspace. A page named Mention paste QA 8118 is open; an existing page named Getting started is available. The X11 clipboard contains the exact text Getting started.

- Steps to Reproduce:

  1. Create or open a document and confirm an existing page named Getting started.
  2. Copy Getting started to the clipboard and paste it into an ordinary paragraph with Ctrl+V as a control.
  3. On a new paragraph type @, then press Ctrl+V while its page-reference menu is open.
  4. Replace the query by manually typing Getting started and compare the result.
  5. Repeat on another @ line with Control_L+v.

- Expected Behavior:

  The @ page-reference search should accept the clipboard text and offer the existing Getting started page, just as manual typing does.

- Basis for Expected Behavior:

  The same clipboard text pasted into a normal paragraph and the same search accepted the manually typed name. Issue #8118 describes this exact @ input failure on desktop version 0.9.4.

- Actual Behavior:

  Both Ctrl+V attempts in the @ menu inserted only the literal letter v, leaving the query as @v. Manually typing the full page name produced a Getting started page-reference result.

- Affected Workflow and User Impact:

  A user cannot paste a page name into the @ reference search and must type it manually, which is especially awkward for long or non-Latin titles.

- Reproducibility:
  Consistently reproducible

- Verification Method:

  execution in the test virtual machine

### BUG-015: Typing an @ identifier in a Code block opens the page-reference menu

- Environment and Preconditions:

  Pinned AppFlowy 0.9.4 Linux desktop, anonymous local workspace. Code mention QA 8137 contains an editable Code block and a normal paragraph below it.

- Steps to Reproduce:

  1. Create a document and insert a Code block with /code.
  2. In the Code block, type test@whatever and inspect the editor overlay.
  3. Type test@whatever in a normal paragraph in the same document as a control, then dismiss that menu.
  4. Return to the Code block and type a second @second token.

- Expected Behavior:

  The Code block should accept @ identifiers as literal code without opening the page-reference or sub-page creation menu.

- Basis for Expected Behavior:

  The matched normal paragraph shows that @ opens a deliberate rich-editor menu; the Code block is a literal code surface. The only comment in issue #8137, by annieappflowy, explicitly lists disabling @, +, [[, and / shortcuts in code blocks.

- Actual Behavior:

  After both test@whatever and @second in the Code block, a page-reference menu opened and offered Create sub-page. The normal paragraph opened its corresponding menu as expected.

- Affected Workflow and User Impact:

  The popup interrupts entry of code containing @ identifiers and exposes an unrelated page-creation action. No accidental page creation was tested.

- Reproducibility:
  Consistently reproducible

- Verification Method:

  execution in the test virtual machine

### BUG-016: Clicking a linked Relation row opens its selector instead of the row document

- Environment and Preconditions:

  Pinned AppFlowy 0.9.4 Linux desktop, anonymous local workspace. A Grid row Relation QA 7593 has a Relation property linked to the existing CopyOnly row in another Grid. The target row can be opened directly from its own Grid.

- Steps to Reproduce:

  1. In one Grid, create a row named CopyOnly; confirm its row-open icon opens the row document.
  2. In a second Grid, create Relation QA 7593 and add a Relation property pointing to the first Grid.
  3. Link CopyOnly to Relation QA 7593 and click the underlined CopyOnly label in the Relation cell.
  4. Open CopyOnly directly from the source Grid as a control.

- Expected Behavior:

  Clicking the linked CopyOnly label in the Relation cell opens that row's document, as the source Grid's row-open control does.

- Basis for Expected Behavior:

  Issues #7593 and #6534 explicitly expect a linked Relation item to open on click. The target row exists and opens normally by its own Grid control; the issue's sole comment says a later 0.10.7 release would include a fix, without proving behavior of this fixed build.

- Actual Behavior:

  Clicking CopyOnly in the Relation cell reopened the relation selection popup with linked-row choices and left the current Grid in place. Directly opening CopyOnly from its source Grid showed its row-document modal. The linked OriginalUnique label also opens the Relation selector.


- Affected Workflow and User Impact:

  The Relation label does not navigate to the linked row through the tested click path, forcing the user to find and open it in the source Grid.

- Reproducibility:
  Consistently reproducible

- Verification Method:

  execution in the test virtual machine

### BUG-017: Enter does not split text in the middle of a Callout's first line

- Environment and Preconditions:

  Pinned AppFlowy 0.9.4 Linux desktop in an anonymous local workspace. Callout QA 8156 contains a Callout first line with the text Alpha beta gamma delta and an ordinary paragraph below it.

- Steps to Reproduce:

  1. Create a document and insert a Callout with /callout.
  2. Type Alpha beta gamma delta into its first line, place the caret inside beta, and press Enter.
  3. Repeat the mid-line Enter, then type X to confirm the caret is still in that line.
  4. Type Alpha beta gamma delta in a normal paragraph on the same page and press Enter inside gamma as a control.

- Expected Behavior:

  Enter in the middle of the Callout's first sentence creates a line break at the caret, as it does in an ordinary paragraph.

- Basis for Expected Behavior:

  Issue #8156 specifies this exact first-line mid-sentence Enter failure; its only public comment says a later 0.9.7 release fixes it. The same input splits a normal paragraph in this fixed build.

- Actual Behavior:

  Both mid-line Enter presses left Alpha beta gamma delta on one line in the Callout. Typing X immediately afterward inserted X inside the original first line. The normal paragraph split into two lines at its mid-sentence Enter.

- Affected Workflow and User Impact:

  A user cannot insert a line break in the middle of the Callout's first sentence with Enter in this tested editor state, so restructuring an existing callout sentence requires another editing route.

- Reproducibility:
  Consistently reproducible

- Verification Method:

  execution in the test virtual machine

### BUG-018: Backspace on an empty Callout line moves the caret outside the Callout

- Environment and Preconditions:

  Pinned AppFlowy 0.9.4 Linux desktop, anonymous local workspace. A Callout contains First line 7710 and Second line 7710 on separate lines.

- Steps to Reproduce:

  1. Create a Callout and type First line 7710, press Enter, then type Second line 7710.
  2. Press Enter at the end of the second line; verify the caret is on an empty third line inside the gray Callout.
  3. Press Backspace once, then type OUTSIDE 7710 at the resulting caret.
  4. As a control, press Enter after that ordinary paragraph, press Backspace on its empty next line, and type CONTROL.

- Expected Behavior:

  Backspace removes the empty third line and moves the caret to the end of Second line 7710, inside the same Callout.

- Basis for Expected Behavior:

  Maintainer LucasXu0 explicitly gives this two-step expected behavior in the complete six-comment issue #7710 timeline. A normal paragraph on the same page returns to its previous line after the same empty-line Backspace.

- Actual Behavior:

  The empty line disappeared, but the caret moved below the gray Callout container. OUTSIDE 7710 was inserted in an ordinary paragraph, leaving the two Callout lines unchanged.

- Affected Workflow and User Impact:

  Deleting an empty Callout line unexpectedly exits the Callout, so subsequent text is added outside the intended container.

- Reproducibility:
  Consistently reproducible

- Verification Method:

  execution in the test virtual machine

### BUG-019: End jumps to the end of a multi-line block instead of the current line

- Environment and Preconditions:

  Pinned AppFlowy 0.9.4 Linux desktop, anonymous local workspace. A Code block contains three lines: Line one, Line two, Line three.

- Steps to Reproduce:

  1. Create the three-line Code block and place the caret at the beginning of Line one.
  2. Press End once and type X8446 at the resulting caret.
  3. Repeat End from the first visual line of an ordinary soft-wrapped multi-line block.
  4. For a control, press End in a separate single-line paragraph and type C8446.

- Expected Behavior:

  End positions the caret at the end of the current visual line, Line one, without skipping to a later line.

- Basis for Expected Behavior:

  Issue #8446 specifies line-local Home/End behavior. A separate single-line paragraph behaves normally; the ordinary multi-line block also fails, so this report covers multi-line navigation generally.

- Actual Behavior:

  End placed the Code-block caret after Line three, and X8446 appeared there. The ordinary multi-line block also jumped to its block end.

- Affected Workflow and User Impact:

  A keyboard user cannot reliably position the caret at the end of an intermediate line while editing a multi-line block.

- Reproducibility:
  Consistently reproducible

- Verification Method:

  execution in the test virtual machine

### BUG-020: Ctrl+Left cannot move from a paragraph start into the previous paragraph

- Environment and Preconditions:

  Pinned AppFlowy 0.9.4 Linux desktop, anonymous local workspace; a document has two ordinary paragraph blocks, "alpha beta gamma" and "delta epsilon zeta".

- Steps to Reproduce:

  1. Create two ordinary paragraph blocks containing alpha beta gamma and delta epsilon zeta.
  2. Click inside the second paragraph, press Home, then Ctrl+Left, and type X to reveal the caret location.
  3. Undo X; click inside the second paragraph again, press Home, then plain Left, and type Y as a control.

- Expected Behavior:

  Ctrl+Left at the beginning of the second paragraph moves the caret to the end of the previous paragraph.

- Basis for Expected Behavior:

  Issue #8192 item 5 states this expected cross-block movement. In the same pinned editor, plain Left from that exact position does cross to the prior paragraph.

- Actual Behavior:

  After Home then Ctrl+Left in the second paragraph, typing X inserted "Xdelta epsilon zeta". After undoing X, Home then plain Left followed by Y produced "alpha beta gammaY" in the first paragraph.

- Affected Workflow and User Impact:

  Keyboard word-navigation cannot cross this paragraph boundary, interrupting editing across blocks.

- Reproducibility:
  Consistently reproducible

- Verification Method:

  execution in the test virtual machine

### BUG-021: Grid date input interprets an ambiguous D/M/Y value as M/D/Y

- Environment and Preconditions:

  Pinned AppFlowy 0.9.4 Linux desktop, anonymous local workspace; an inline Grid has a Date property set to Day/Month/Year.

- Steps to Reproduce:

  1. Open the first Date cell, select Day/Month/Year under Date format & Time format, and verify the selected option.
  2. Type 02/09/2025 into that Date field and press Enter.
  3. Open the resulting picker and inspect its month and selected day.
  4. As a control, type 14/09/2025 into the next Date cell and inspect its picker.

- Expected Behavior:

  02/09/2025 is parsed as September 2, 2025, following the configured Day/Month/Year order.

- Basis for Expected Behavior:

  The field explicitly offers Day/Month/Year, issue #8310 identifies the ambiguity, and the unambiguous control follows the chosen format.

- Actual Behavior:

  The first cell changed to 09/02/2025 and its picker selected February 9, 2025. The control cell retained 14/09/2025 and selected September 14, 2025.

- Affected Workflow and User Impact:

  Dates with both day and month at most 12 can silently be stored as a different calendar day.

- Reproducibility:
  Consistently reproducible

- Verification Method:

  execution in the test virtual machine

### BUG-022: Grid Date rejects valid dates before 1970

- Environment and Preconditions:

  Pinned AppFlowy 0.9.4 Linux desktop, anonymous local workspace; an inline Grid Date property uses Day/Month/Year and a row holds 25/01/1971.

- Steps to Reproduce:

  1. Open that row's Date picker and replace the text with 25/01/1958.
  2. Press Enter and inspect the validation border, displayed month and saved cell.
  3. Replace it with 25/01/1971 as a matched control and press Enter.

- Expected Behavior:

  The valid 25 January 1958 date is accepted and saved in the cell.

- Basis for Expected Behavior:

  The Date property presents a calendar and does not state a 1970 lower bound. January 1958 is a valid Gregorian date; issue #8681 describes the same boundary.

- Actual Behavior:

  Entering 25/01/1958 produces a red error border. The picker stays on January 1971 and the cell retains 25/01/1971. Re-entering 25/01/1971 succeeds without an error border.

- Affected Workflow and User Impact:

  Users cannot record dates of birth or historical events before 1970 in this Grid Date property.

- Reproducibility:
  Consistently reproducible

- Verification Method:

  execution in the test virtual machine

### BUG-023: Undo of selected-text Code conversion is lost after page navigation

- Environment and Preconditions:

  Pinned AppFlowy 0.9.4 Linux desktop, anonymous local workspace; a document contains a paragraph with the exact text Code target 7854.

- Steps to Reproduce:

  1. Select the entire Code target 7854 paragraph and press the grave key three times to convert it to Code.
  2. Observe the empty Code block, then press Ctrl+Z and observe the restored selected text.
  3. Open another document and return to Code conversion QA.
  4. As a control, enter an ordinary paragraph on the same page and repeat the away/back navigation.

- Expected Behavior:

  The restored text remains present after the page is reopened.

- Basis for Expected Behavior:

  Ctrl+Z visibly restores the text. An ordinary paragraph in the same document persists across the same navigation, so the restored state should also persist.

- Actual Behavior:

  The three-grave conversion produced an empty Code block. Ctrl+Z temporarily restored Code target 7854; after leaving and returning, that text was gone and the empty Code block was shown again. The ordinary control paragraph persisted.

- Affected Workflow and User Impact:

  A user can believe an accidental conversion was undone, then lose the restored paragraph after navigating away.

- Reproducibility:
  Consistently reproducible

- Verification Method:

  execution in the test virtual machine

### BUG-024: Document created inside a Grid row loses its parent location

- Environment and Preconditions:

  Pinned AppFlowy 0.9.4 Linux desktop, anonymous local workspace. Link hover QA contains the named Grid8432 database with row alpha beta.

- Steps to Reproduce:

  1. Open alpha beta row detail in Grid8432. In its empty document area, type /page and choose Document.
  2. Name the new document Nested8432; search for Nested8432, inspect the location, and open the result.
  3. For a control, use the same slash Document action directly in the ordinary Link popup QA page, name it Control8432, and inspect its search result and opened breadcrumb.

- Expected Behavior:

  The database-row child identifies its row or database parent in search and navigation, just as the ordinary child identifies Link popup QA.

- Basis for Expected Behavior:

  AppFlowy's ordinary nested Document displays its actual parent in both the breadcrumb and search location. The same document creation action within a named database row should retain a navigable parent identity.

- Actual Behavior:

  Nested8432 appears with location Untitled in search after the database is named Grid8432; opening it displays only Nested8432 at the top, with no parent breadcrumb. Control8432 instead shows Link popup QA in search and the open breadcrumb.

- Affected Workflow and User Impact:

  A document inside a database record loses useful location context, making search results ambiguous and navigation back to its row difficult.

- Reproducibility:
  Consistently reproducible

- Verification Method:

  execution in the test virtual machine

### BUG-025: A link hover popup intercepts Backspace in another paragraph

- Environment and Preconditions:

  Pinned AppFlowy 0.9.4 Linux desktop, anonymous local workspace. Link popup QA has an example.com hyperlink and a separate EDITABLE paragraph.

- Steps to Reproduce:

  1. Click within EDITABLE and type Z at the caret, producing EDITZABLE.
  2. Hover the hyperlink until the URL popup appears; keep the pointer there and press Backspace.
  3. Move the pointer away until the popup disappears and press Backspace again at the same caret.

- Expected Behavior:

  Backspace removes Z from the focused paragraph even while the unrelated hyperlink popup is visible.

- Basis for Expected Behavior:

  The text caret remains in EDITZABLE, and Backspace removes the same Z as soon as the pointer leaves the link and its popup closes. A hover preview has no reason to take the focused editor's deletion key.

- Actual Behavior:

  With the example.com popup visible, Backspace left EDITZABLE unchanged. After moving off the link, the popup closed and Backspace changed it to EDITABLE.

- Affected Workflow and User Impact:

  An editor user cannot delete text while a pointer rests on an unrelated hyperlink; moving the pointer away restores the key.

- Reproducibility:
  Consistently reproducible

- Verification Method:

  execution in the test virtual machine
