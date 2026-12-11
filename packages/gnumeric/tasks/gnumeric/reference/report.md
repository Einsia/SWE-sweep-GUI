# Bug QA Report

## Basic Information

- Software Under Test: Gnumeric
- Software Version: 1.12.58; pinned commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e.
- Shared Test Environment: Fixed Gnumeric 1.12.58 on Ubuntu 22.04/Xorg or Xvfb, as each report specifies.

- Original test fixtures and screenshots are not bundled. The entries describe their relevant input properties and recorded controls; cases without a complete input specification require the original material for exact replay.

## Bug List

### BUG-001: Insert Formula to the Side silently overwrites adjacent text cells

- Environment and Preconditions:

  Create the native workbook described here. A1=1 and A2=2; the immediately adjacent cells B1=KEEP_A and B2=KEEP_B contain ordinary text. The four input cells are already saved.

- Steps to Reproduce:

  1. Select A1:A2, leaving the populated B column untouched.
  2. Right-click the status-bar statistics area, which initially shows Sum = 3.
  3. Choose Insert Formula to Side and inspect B1:B2. No overwrite dialog appears.
  4. Save and convert the workbook to CSV, then compare it with the unmodified control workbook and CSV.

- Expected Behavior:

  The command should preserve existing B1:B2 data or warn and require confirmation before overwriting it.

- Basis for Expected Behavior:

  The public Gnumeric issue 313 identifies this command and explicitly reports that “the column to the right is overwritten without warning.” The normal spreadsheet expectation is that existing cells cannot be silently discarded by an insertion command. The control file proves B1:B2 contained user data before the action.

- Actual Behavior:

  After choosing the menu item, B1 and B2 displayed 1 and 2. No confirmation or warning appeared. The saved target CSV is “1,1\n2,2\n,3”, whereas the untouched control CSV is “1,KEEP_A\n2,KEEP_B”.

- Affected Workflow and User Impact:

  A user adding a quick formula beside selected data can silently replace neighboring text. Saving commits the replacement, so the original adjacent values are lost from the workbook.

- Reproducibility:
  Consistently reproducible

### BUG-002: CELL sheetname stays stale after renaming its sheet

- Environment and Preconditions:

  Open a new native Gnumeric workbook on the desktop. Its first tab is named Sheet1 and A1 contains =CELL("sheetname",$A$1), visibly evaluating to Sheet1.

- Steps to Reproduce:

  1. Right-click the Sheet1 tab and choose Rename.
  2. In the Rename Sheet dialog replace Sheet1 with Renamed and confirm.
  3. Inspect both the tab name and the displayed value in A1.
  4. Press F9 to recalculate and inspect A1 again.

- Expected Behavior:

  The displayed CELL("sheetname",$A$1) result should update to Renamed when the sheet is renamed.

- Basis for Expected Behavior:

  The CELL sheetname function is defined by its observed pre-rename value and its F9 result: it returns the referenced cell’s sheet name. The rename command changes that name, and the F9 control shows the formula can compute the new value. The source issue 556 describes the same stale dependency.

- Actual Behavior:

  The Rename Sheet dialog accepted Renamed and the tab immediately displayed Renamed, but A1 still displayed Sheet1. After F9, A1 changed to Renamed without another edit.

- Affected Workflow and User Impact:

  Workbooks that display or use CELL sheetname can show or calculate with the previous sheet name after a rename until the user manually recalculates.

- Reproducibility:
  Consistently reproducible

### BUG-003: Cutting a formula to another sheet changes its referenced cells

- Environment and Preconditions:

  In a new workbook, Sheet1 contains A1=10, A2=20, and A3 =A1+A2, which displays 30. Sheet2 A1:A3 is blank.

- Steps to Reproduce:

  1. Select Sheet1 A3 and use Ctrl+X to cut the formula cell.
  2. Switch to Sheet2, select A3 and use Ctrl+V.
  3. Inspect the displayed result and formula in Sheet2 A3.
  4. As a control, enter =Sheet1!A1+Sheet1!A2 in Sheet2 B3 and compare the values. Save the workbook and inspect the native file.

- Expected Behavior:

  Moving the formula by Cut and Paste should preserve its references to the original Sheet1 A1 and A2, yielding 30 at the new location.

- Basis for Expected Behavior:

  The cut operation moves the existing formula cell. The source issue 285 states that a moved formula should keep the original referenced cells. The same workbook’s explicit Sheet1 reference control evaluates to 30, establishing that those inputs remain available after the move.

- Actual Behavior:

  After the move, Sheet2 A3 displayed 0 and its formula bar and saved native file retained =A1+A2. Those references now resolve against blank Sheet2 A1:A2. Sheet2 B3 with explicit Sheet1 references displayed 30, and the saved Sheet2 CSV contained 0,30.

- Affected Workflow and User Impact:

  Moving formulas between sheets can silently change calculated results without changing the visible formula text. Downstream values based on the moved formula may become wrong.

- Reproducibility:
  Consistently reproducible

### BUG-004: Paste Special transpose breaks relative references inside the copied range

- Environment and Preconditions:

  A native workbook has A1 =1, B1 =A1+1, A2 =A1/2 and empty B2, evaluating to 1, 2 and 0.5. C1:D2 is empty. The workbook is open on the desktop.

- Steps to Reproduce:

  1. Select A1:B2 and press Ctrl+C.
  2. Select C1, press Ctrl+Shift+V to open Paste Special, choose Transpose under Region operation, and click OK.
  3. Inspect C1:D2 and save the workbook; inspect its formulas and exported CSV.
  4. In a separate control workbook with the same source cells, enter =1 in C1, =C1/2 in D1 and =C1+1 in C2, then compare the evaluated results.

- Expected Behavior:

  The transposed copied formulas should refer to the corresponding copied cell: D1 should be =C1/2 and display 0.5, while C2 should be =C1+1 and display 2.

- Basis for Expected Behavior:

  The source issue 77 gives this exact four-cell input and expected transposed formulas. Paste Special explicitly offers a Transpose region operation. The control workbook evaluates the expected formulas to 0.5 and 2, confirming that both referenced values are available.

- Actual Behavior:

  After Transpose, C1 displayed 1, D1 displayed #REF!, and C2 displayed 1. The saved native file contains =#REF!/2 in D1 and reuses =A1+1 as a shared expression in C2 (equivalent to =B2+1 at C2); its exported CSV contains 1,2,1,#REF! on row 1 and 0.5,,1 on row 2. The explicit-formula control exported 0.5 in D1 and 2 in C2.

- Affected Workflow and User Impact:

  Transposing a small calculation block can introduce invalid references and change results. A user who copies an analysis layout across axes can save a workbook with broken or incorrect formulas.

- Reproducibility:
  Consistently reproducible

### BUG-005: Auto Filter leaves SUBTOTAL stale until manual recalculation

- Environment and Preconditions:

  A native workbook has the header Name, Value in A1:B1; row 2 has keep, 10 and row 3 has hide, 20. B4 contains =SUBTOTAL(9,B2:B3), initially displaying 30. A1:B3 is selected on the desktop.

- Steps to Reproduce:

  1. Choose Data > Filter > Add Auto Filter for A1:B3.
  2. Open the Value column dropdown and select only 10, hiding the row with 20.
  3. Inspect B4 immediately after the filter action; row 3 is hidden.
  4. Press F9 and inspect B4 again without changing the filter or formula.

- Expected Behavior:

  B4 should update to 10 as soon as the filter hides the row containing 20.

- Basis for Expected Behavior:

  The source issue 96 names this exact SUBTOTAL(9,B2:B3) and Auto Filter workflow. A subtotal over visible rows should reflect the active filter; the same fixed-build formula returned 10 after F9 with the filter unchanged, establishing its correct value for these inputs.

- Actual Behavior:

  Applying the Value=10 filter hid row 3 but B4 continued to display 30, the old total of 10+20. Pressing F9 changed B4 to 10. The input uses a correctly quoted CSV and saved native workbook; before filtering, after filtering and after F9, B4 shows 30, 30 and 10 respectively.

- Affected Workflow and User Impact:

  Users filtering a table can read an outdated subtotal and use the wrong aggregate in subsequent analysis until they manually recalculate.

- Reproducibility:
  Consistently reproducible

### BUG-006: Changing a border resets a mixed-range currency format

- Environment and Preconditions:

  Open a native workbook with A1=A2=1.25. Apply Currency to A1 only, leaving A2 in its imported 0.00 number format. Before the target action, A1 displays $1.25 and A2 displays 1.25.

- Steps to Reproduce:

  1. Select A1:A2 and open Format Cells with Ctrl+1.
  2. Choose the Border tab, select a visible line and the outline border, then confirm without changing the Number tab.
  3. Inspect A1 and A2, save the native workbook, and inspect the stored style formats.
  4. For a control, apply a border through Format Cells to only currency-formatted A1 in a separate copy and inspect its display and saved style.

- Expected Behavior:

  Changing only borders should preserve the existing number format of each selected cell; A1 should continue to show $1.25.

- Basis for Expected Behavior:

  Format Cells separates Border and Number settings. The public issue 706 describes this mixed-format trigger and reports that an unrelated tab resets the number formats. The same fixed-build single-cell control preserves the currency format when a border is applied.

- Actual Behavior:

  Before the mixed-range border edit, A1 displayed $1.25 and A2 displayed 1.25. After the border edit, both displayed 1.25. The saved target native file has borders on A1:A2 but Format="General" for A1. The single-cell control retained $1.25 and saved Format="$#,##0.00" with a border.

- Affected Workflow and User Impact:

  A user formatting a table border can silently lose existing currency presentation on mixed-format cells, making monetary values harder to identify and misrepresenting the intended number format in saved workbooks.

- Reproducibility:
  Consistently reproducible

### BUG-007: Inserting a column leaves a working hyperlink on the new blank cell

- Environment and Preconditions:

  In a native Gnumeric workbook, A1 contains the text LINK with a Web Link to https://example.com/off032-a1. Column B is initially empty.

- Steps to Reproduce:

  1. Select the A column header and choose Insert 1 Column from its context menu.
  2. Confirm that LINK moves from A1 to B1 and that the new A1 is blank.
  3. Click the blank A1 and inspect the URL opened by the browser.
  4. Save the target workbook and inspect its cell coordinates and hyperlink style region. Undo the insertion and save a control workbook for comparison.

- Expected Behavior:

  The hyperlink should move with the LINK cell to B1; the newly inserted blank A1 should have no hyperlink.

- Basis for Expected Behavior:

  Column insertion moves the existing cell content to the right. The source issue 221 reports that hyperlinks remain behind on the newly empty cell. In the control native file before insertion, A1 alone contains LINK and its hyperlink, so the URL is attached to that existing cell content.

- Actual Behavior:

  The target GUI showed LINK in B1 and an empty A1. Clicking empty A1 opened Firefox at example.com/off032-a1. The saved target native file stores LINK at Col=1 (B1), but its hyperlink style region spans startCol=0 through endCol=1 (A1:B1). The saved undo control stores LINK at Col=0 and limits that hyperlink style to startCol=0/endCol=0.

- Affected Workflow and User Impact:

  After inserting a column, users can activate an unintended URL by clicking an apparently empty cell; the hyperlink is also retained in the saved workbook.

- Reproducibility:
  Consistently reproducible

### BUG-008: Undoing a spanning HTML paste erases the second original cell

- Environment and Preconditions:

  Open the input.csv as a native Gnumeric workbook. A1 is BEFORE_A and B1 is BEFORE_B. The table.html is the issue example: a one-row HTML table with a qwerty header spanning two columns (colspan="2").

- Steps to Reproduce:

  1. Open the native workbook on the desktop and select A1.
  2. Place table.html on the X11 clipboard as text/html, then press Ctrl+V. Verify that the qwerty header replaces A1:B1.
  3. Press Ctrl+Z once and inspect both A1 and B1.
  4. Save and inspect the native workbook and its CSV conversion. Compare with a control that pastes tab-separated AFTER_A and AFTER_B over the same cells, completes the text-import dialog, and undoes once.

- Expected Behavior:

  Undo should restore both original cells: A1=BEFORE_A and B1=BEFORE_B.

- Basis for Expected Behavior:

  Undo reverses the preceding paste operation. The public Gnumeric issue 259 provides this exact spanning qwerty HTML header and reports that only the first original cell is restored. The plain-text two-column paste and Undo control restores both original values on the same build.

- Actual Behavior:

  The HTML paste displayed qwerty across A1:B1. After one Undo, A1 displayed BEFORE_A and B1 was blank. The saved target native XML contains only the A1 cell and its CSV conversion is "BEFORE_A". Before the paste both original values were visible, and the plain-text control saved "BEFORE_A,BEFORE_B" after Undo.

- Affected Workflow and User Impact:

  Undoing a rich-text paste can silently delete existing data from the second destination cell; saving commits that data loss.

- Reproducibility:
  Consistently reproducible

### BUG-009: Widening an overflowed column renders values smaller than the selected zoom

- Environment and Preconditions:

  On the fixed Gnumeric desktop, start a blank workbook at 150% zoom. Enter 1234 in A1 and =1234*567 in A2. The formula evaluates to 699678.

- Steps to Reproduce:

  1. Drag the right boundary of column A left until A1 still displays 1234 but A2 shows overflow hashes.
  2. Drag the same boundary right until 699678 fits, keeping the zoom control at 150%. Compare the size of both cell values with their appearance before the column change.
  3. Change the zoom control to 100% and then back to 150% without changing the cells or column width. Compare the same two values again.

- Expected Behavior:

  After widening the column, both values should continue rendering at the selected 150% zoom scale.

- Basis for Expected Behavior:

  The zoom control continues to display 150% after the width change, and the same values become larger after resetting that control to 100% and back. Public issue 707 describes the exact 1234/699678 overflow and reset sequence.

- Actual Behavior:

  With column A narrow, A1 showed 1234 and A2 showed hashes. Widening A made both numbers visible but visibly smaller while the control still said 150%. After resetting zoom to 100% and back to 150%, the same values in the unchanged widened column were visibly larger. The widened and reset screenshots capture the differing text size in the same workbook.

- Affected Workflow and User Impact:

  Column resizing during normal spreadsheet editing can silently reduce text readability despite the selected 150% zoom, forcing a manual zoom reset.

- Reproducibility:
  Consistently reproducible

### BUG-010: PDF chart export hides existing PDF files under the default image filter

- Environment and Preconditions:

  Open the native workbook containing a three-point XY chart. The same /home/qa/work directory contains chart-auto.svg and existing-chart.pdf. The PDF is a small test file; this issue concerns the chooser's file listing, not PDF rendering.

- Steps to Reproduce:

  1. Right-click the chart and choose Save As Image.
  2. In the /home/qa/work directory choose PDF (portable document format) as File type; leave the chooser's default Images file filter in place.
  3. Observe which existing files are listed. Change only the chooser file filter from Images to All Files, keeping PDF as the export type and the directory unchanged.

- Expected Behavior:

  When PDF is selected as the chart export type, existing PDF files in the destination directory should be visible under the normal chooser filter.

- Basis for Expected Behavior:

  The selector explicitly offers PDF export. The same chooser immediately lists existing-chart.pdf when only its Images filter changes to All Files, proving the file and directory are present. Public issue 298 reports the same PDF visibility problem.

- Actual Behavior:

  With File type PDF and filter Images, the chooser listed chart-auto.svg but not existing-chart.pdf. Switching just the filter to All Files displayed existing-chart.pdf in the same directory while File type remained PDF.

- Affected Workflow and User Impact:

  When exporting a chart as PDF, users cannot see existing PDF filenames under the default filter and may choose an unintended name or overlook a file they intended to replace.

- Reproducibility:
  Consistently reproducible

### BUG-011: SUMPRODUCT returns VALUE for SIN of an inline array

- Environment and Preconditions:

  On fixed Gnumeric 1.12.58 with en_US.UTF-8, open the native workbook or a blank worksheet. The native workbook records the exact formulas and controls in row 2; E2/E3 were entered directly in the desktop GUI.

- Steps to Reproduce:

  1. Enter =SUMPRODUCT({1,2,3},SIN({1,3,5})) in E2 and commit the entry.
  2. Enter =SUMPRODUCT({1,2,3},10^({1,3,5})) in E3 as a same-shape array control.
  3. Compare E2/E3 with =SIN(1)+2*SIN(3)+3*SIN(5) in B2, then save and inspect the saved after-gui.csv.

- Expected Behavior:

  The SUMPRODUCT/SIN formula should return the scalar expansion's numeric value, approximately -1.7530618230617843.

- Basis for Expected Behavior:

  SUMPRODUCT multiplies corresponding array entries and sums them. Applying SIN elementwise to {1,3,5} gives SIN(1)+2*SIN(3)+3*SIN(5). The same array shape works with 10^ in the control. The complete saved public issue 194 body gives both exact formulas and reports #VALUE! for the SIN variant; its comment coverage is unknown.

- Actual Behavior:

  The fixed desktop returned #VALUE! in both imported A2 and directly entered E2. The scalar expansion in B2 returned -1.7530618230617843; the 10^ array control returned 302010 in C2 and directly entered E3. The saved native workbook and CSV conversion preserve these results.

- Affected Workflow and User Impact:

  A spreadsheet using elementwise trigonometric functions inside SUMPRODUCT cannot calculate this ordinary array result; downstream formulas receive an error instead of a number.

- Reproducibility:
  Consistently reproducible

### BUG-012: LINEST treats a missing X value as a zero-valued observation

- Environment and Preconditions:

  On fixed Gnumeric 1.12.58, create the native workbook described here. A1:A4 contain numeric X values 1,2,3,4; A5 is blank. B1:B5 contain Y values 2,4,6,8,10. D1:D5 provide the explicit-zero control 1,2,3,4,0.

- Steps to Reproduce:

  1. Calculate =INDEX(LINEST(B1:B5,A1:A5,TRUE,TRUE),4,2), which extracts degrees of freedom from the regression statistics.
  2. Calculate =INDEX(LINEST(B1:B4,A1:A4,TRUE,TRUE),4,2) with only the four complete pairs.
  3. Calculate =INDEX(LINEST(B1:B5,D1:D5,TRUE,TRUE),4,2) with an intentional zero X in the fifth pair. Compare all three results; C6/C7 repeat the target and complete-pair control by direct GUI entry.

- Expected Behavior:

  The missing-X fifth pair should be omitted, so the first degrees-of-freedom result should equal the four-complete-pair result 2, rather than the explicit-zero result 3.

- Basis for Expected Behavior:

  A blank X is not a measured zero. The same-sheet explicit-zero control distinguishes those inputs, and the saved public Gnumeric issue 105 specifically says LINEST should ignore a point with a missing X or Y value. The observed statistic is the second column of LINEST's fourth row, as that issue specifies; comment coverage is unknown.

- Actual Behavior:

  The fixed desktop showed 3 for the missing-X five-row target (C1 and direct GUI entry C6), 2 for the four-complete-pair control (C2 and direct GUI entry C7), and 3 for the explicit-zero fifth-X control (C3). The native workbook and CSV conversion preserve these values.

- Affected Workflow and User Impact:

  Regression output silently includes an absent measurement as zero, changing coefficients and statistical degrees of freedom for datasets with gaps.

- Reproducibility:
  Consistently reproducible

### BUG-013: N of an empty cell returns NUM instead of zero

- Environment and Preconditions:

  On the fixed Gnumeric 1.12.58 desktop, A1 is empty and A2 contains numeric 2. Open the native workbook; B1/B2 hold the target formulas and D1/E1 repeat them by direct GUI entry.

- Steps to Reproduce:

  1. Leave A1 empty and enter =N(A1) in B1; enter =N(0) in C1 as a zero control.
  2. Enter 2 in A2 and =N(A2) in B2; compare with =N(2) in C2.
  3. Enter =N(A1) and =N(A2) directly in D1/E1 in the desktop GUI, then inspect the saved workbook and after-gui.csv.

- Expected Behavior:

  N of the empty A1 reference should return numeric 0, as N(0) does, while N(A2) should return 2.

- Basis for Expected Behavior:

  A blank referenced cell has no numeric value to preserve; the same workbook shows that N(0) returns 0 and N(2) returns 2. The later upstream commit b0706479 says exactly 'N of an empty cell returns 0 instead of #NUM!'. That commit is not an ancestor of the fixed 2024 pin and is used to clarify the function contract, not to substitute for this runtime observation.

- Actual Behavior:

  B1 and directly entered D1 displayed #NUM! for =N(A1), while C1 displayed 0 for =N(0). B2 and directly entered E1 displayed 2 for =N(A2). The saved native workbook contains all target and control formulas, and the after-gui.csv preserves the same results.

- Affected Workflow and User Impact:

  Sheets that use N to coerce optional numeric cells fail with a numeric error when an input is blank, so dependent arithmetic can fail instead of treating the missing entry as zero.

- Reproducibility:
  Consistently reproducible

### BUG-014: GEOMEAN masks a negative input when a zero precedes it

- Environment and Preconditions:

  On the fixed Gnumeric 1.12.58 desktop, use a blank worksheet. The native file holds GEOMEAN(0,-1) and a positive-input control; C1/D1 repeat both through direct GUI entry. A second saved workbook reverses the target arguments.

- Steps to Reproduce:

  1. Enter =GEOMEAN(0,-1) in A1 and =GEOMEAN(1,4) in B1; commit both formulas.
  2. Enter the same target and positive control directly in C1/D1 in the desktop GUI.
  3. Compare =GEOMEAN(0,-1), =GEOMEAN(-1,0), and =GEOMEAN(1,4) in the order-control workbook and CSV result.

- Expected Behavior:

  A negative argument should produce a numeric-domain error regardless of argument order; the positive-only control should return 2.

- Basis for Expected Behavior:

  The later upstream commit c0ec191 states 'a negative number even after zero is an error'. The fixed-pin order control independently confirms that the same negative value produces #NUM! when first. The later commit is not an ancestor of the fixed pin; the observed target/control discrepancy is established by this desktop run and saved files.

- Actual Behavior:

  The desktop displayed 0 for GEOMEAN(0,-1) in A1 and the directly entered C1, while GEOMEAN(1,4) displayed 2 in B1/D1. The separate fixed-runtime order control produced 0 for GEOMEAN(0,-1), #NUM! for GEOMEAN(-1,0), and 2 for GEOMEAN(1,4).

- Affected Workflow and User Impact:

  A statistical formula can silently return a plausible zero when its data contains a negative measurement after a zero, hiding invalid input and changing downstream results.

- Reproducibility:
  Consistently reproducible

### BUG-015: CHOOSE replaces a division-by-zero index error with VALUE

- Environment and Preconditions:

  On the fixed Gnumeric 1.12.58 desktop, open the workbook or a blank sheet. The target index expression is 1/0; its valid-index control is 1.

- Steps to Reproduce:

  1. Enter =CHOOSE(1/0,"a","b") in A1 and commit it.
  2. Enter =CHOOSE(1,"a","b") in B1 as a valid-index control.
  3. Enter the same formulas directly in C1/D1 in the GUI and compare the saved native file and CSV output.

- Expected Behavior:

  The target should propagate the #DIV/0! error raised by its index expression; the valid-index control should return a.

- Basis for Expected Behavior:

  The index 1/0 has a specific division-by-zero error before CHOOSE selects any branch. The later upstream commit b0706479 says 'CHOOSE propagates an error index instead of returning #VALUE!'. That commit is not an ancestor of the fixed 2024 pin; the target and control were independently observed in the fixed desktop.

- Actual Behavior:

  A1 and directly entered C1 displayed #VALUE!, while B1 and directly entered D1 displayed a. The saved native formulas and after-GUI CSV preserve those results, so the index's division-by-zero cause is lost.

- Affected Workflow and User Impact:

  A workbook using CHOOSE to select from computed indexes reports the wrong error category when the index calculation fails, misleading diagnosis and formulas that handle specific errors.

- Reproducibility:
  Consistently reproducible

### BUG-016: IFS returns VALUE instead of N/A when no condition matches

- Environment and Preconditions:

  On the fixed Gnumeric 1.12.58 desktop, use a blank worksheet and two Boolean condition/result pairs. The target has FALSE for both conditions; the control changes only the first condition to TRUE.

- Steps to Reproduce:

  1. Enter =IFS(FALSE,"first",FALSE,"second") in A1.
  2. Enter =IFS(TRUE,"first",FALSE,"second") in B1 as a matching-branch control.
  3. Enter the target and control directly in C1/D1 in the GUI; inspect the saved workbook and after-GUI CSV.

- Expected Behavior:

  The no-match target should return #N/A, while the matching control should return first.

- Basis for Expected Behavior:

  With valid Boolean conditions and no matching pair, IFS has no selected result; #N/A identifies that situation. The later upstream commit f87bb698 states 'The correct error on missing all conditions is N/A'. It is not an ancestor of the fixed 2024 pin. The same-shape TRUE control isolates the no-match path from formula parsing or result selection.

- Actual Behavior:

  A1 and directly entered C1 displayed #VALUE! rather than #N/A; B1 and directly entered D1 displayed first. The saved native formulas and after-GUI CSV preserve the same result. An additional E1 target entry also displayed #VALUE!.

- Affected Workflow and User Impact:

  A spreadsheet that expects #N/A for an unselected IFS branch instead gets #VALUE!, so error-specific handling and troubleshooting identify the wrong condition.

- Reproducibility:
  Consistently reproducible

### BUG-017: Number display and TEXT round a decimal tie differently from ROUND

- Environment and Preconditions:

  On fixed Gnumeric 1.12.58 with en_US.UTF-8, use a blank sheet. The native workbook contains exact formulas in row 3; D3/E3 were entered directly in the desktop GUI.

- Steps to Reproduce:

  1. Enter =ROUND(0.02965,4) in A3 and =TEXT(0.02965,"0.0000") in B3.
  2. Enter =TEXT(0.02966,"0.0000") in C3 as a nearby-value control.
  3. Repeat the target pair directly in D3/E3 in the GUI, save, and inspect the native formulas and after-gui.csv.
  4. In a blank GUI workbook, enter 0.02965 in A1 and =ROUND(A1,4) in B1; reduce displayed decimals to four. Compare A1 with B1 and the exact A1 edit-bar value.
  5. Undo the explicit format change and narrow column A until the automatic display shows four decimals. Compare again with B1.

- Expected Behavior:

  With the same decimal input and four displayed places, TEXT should agree with the sheet's ROUND result 0.0297.

- Basis for Expected Behavior:

  The fixed sheet's ROUND function gives 0.0297 for the exact stated decimal input. Public issue 705 gives the same pair, explains that 0.02965 is slightly below the decimal tie in binary64, and identifies consistent ties-away-from-zero behavior and Excel compatibility as the expectation. The nearby 0.02966 control returns 0.0297. The fixed desktop's same-input ROUND control supplies the direct comparison.

- Actual Behavior:

  A3 and directly entered D3 displayed 0.0297, but B3 and directly entered E3 displayed 0.0296. C3 displayed 0.0297. The saved native file contains both formulas and after-GUI CSV preserves this disagreement. In a separate fixed GUI session, A1 displayed 0.0296 after four-decimal formatting while B1=ROUND(A1,4) displayed 0.0297; the edit bar retained 0.02965. After undoing the explicit formatting and narrowing column A, A1 again displayed 0.0296 while B1 stayed 0.0297.

- Affected Workflow and User Impact:

  A user exporting rounded figures through TEXT can get a different fourth decimal from the same workbook's ROUND calculation, making displayed or exported numbers disagree. Direct cell display can also disagree with the corresponding rounded formula, including when a user narrows the column.

- Reproducibility:
  Consistently reproducible

### BUG-018: Switching outline side while collapsed leaves the expand control ineffective

- Environment and Preconditions:

  On fixed Gnumeric 1.12.58, open the native workbook with C4:D5 populated as LEFT/RIGHT and L2/R2. The selected C4:D5 range is grouped as columns with Data > Group and Outline > Group; Outlines Right is initially checked.

- Steps to Reproduce:

  1. Click the minus control above grouped columns C:D so they are hidden.
  2. While C:D remain collapsed, open Data > Group and Outline and uncheck Outlines Right.
  3. Click the now-visible plus control above the hidden group and inspect whether C:D and their values return.
  4. As a same-workbook control, check Outlines Right again and click the plus control; compare the resulting columns and saved native files.

- Expected Behavior:

  The plus control should reveal grouped columns C:D after changing the outline-control side, just as it does before or after restoring that setting.

- Basis for Expected Behavior:

  A plus sign is the outline expansion affordance, and the same workbook's control proves it can reveal C:D without altering the group data. The complete public issue 168 body gives this exact order and notes that the setting change must occur while details are hidden. Comment coverage is unknown.

- Actual Behavior:

  After unchecking Outlines Right during collapse, clicking the visible plus left C:D hidden; A, B, E remained adjacent in the desktop screenshot. The saved target file records OutlineSymbolsRight=0 and C:D Hidden=1, OutlineLevel=1. After checking Outlines Right again and clicking plus in the same workbook, C:D and all four values reappeared; the saved control has OutlineSymbolsRight=1 and no hidden C:D columns.

- Affected Workflow and User Impact:

  Users who move the outline controls while a group is collapsed cannot reopen that group's data through the visible plus sign until they restore the previous outline-side preference.

- Reproducibility:
  Consistently reproducible

### BUG-019: INT returns a value larger than a fractional input

- Environment and Preconditions:

  On fixed Gnumeric 1.12.58 with en_US.UTF-8, use a blank worksheet. The exact large fractional input 2251799813685247.75 is representable at this magnitude; the GUI direct-entry sheet and saved numeric-screen workbook both contain the target and controls.

- Steps to Reproduce:

  1. Enter =INT(2251799813685247.75) in A1 and the unrounded input =2251799813685247.75 in B1.
  2. Enter =A1>B1 in C1 and inspect whether INT is larger than its input.
  3. Compare =INT(2251799813685247.50) and ordinary =INT(3.75); inspect the saved native numeric-screen fixture and CSV result for the same target formula.

- Expected Behavior:

  INT should return the largest integer not greater than the input, 2251799813685247, so A1>B1 should be FALSE.

- Basis for Expected Behavior:

  The floor definition of INT rules out any result larger than its argument. Public issue 673 gives this exact input and contrasts the nearby .50 value, while discussing the suspected fake-floor snap. The same fixed sheet computes the comparison TRUE, which makes the violation independent of scientific-display rounding.

- Actual Behavior:

  The direct GUI A1 displayed 2.252E+15 and C1 displayed TRUE for A1>B1. The saved numeric-screen workbook contains the exact formula and its CSV result is 2251799813685248; the input literal remains 2251799813685247.75 in the direct GUI test. INT(2251799813685247.50) yielded 2251799813685247 and INT(3.75) yielded 3.

- Affected Workflow and User Impact:

  Using INT to form integer bounds or buckets near large exact values can return a bound above the source value, reversing comparisons and assigning records to the wrong range.

- Reproducibility:
  Consistently reproducible

### BUG-020: TRUNC returns NUM for zero at a large positive digit count

- Environment and Preconditions:

  On fixed Gnumeric 1.12.58 with en_US.UTF-8, use a blank worksheet. The target input is exactly zero; the only extreme parameter is the digit count 309.

- Steps to Reproduce:

  1. Enter =TRUNC(0,309) in A3 and commit the formula.
  2. Enter =TRUNC(0,2) in B3 and literal 0 in D3 as controls; compare their results.
  3. Inspect the saved native numeric-screen fixture and CSV result for the same formula and nearby controls.

- Expected Behavior:

  Truncating zero to any nonnegative number of decimal places should return zero, including 309 places.

- Basis for Expected Behavior:

  Zero has no nonzero digits to discard, so scaling precision cannot change its value or make the result undefined. Public issue 770 explicitly identifies TRUNC(0,309) returning an error as one of the full-range rounding defects. This report isolates the zero case and does not infer that all huge-precision inputs work.

- Actual Behavior:

  The direct desktop entry displayed #NUM! for TRUNC(0,309), while TRUNC(0,2) and literal 0 displayed 0. The saved native numeric-screen fixture contains the exact target and control formulas, and its after-GUI CSV also returns #NUM! versus 0.

- Affected Workflow and User Impact:

  A spreadsheet that requests high decimal precision can produce a numeric error even for a zero input, causing otherwise valid dependent formulas to fail.

- Reproducibility:
  Consistently reproducible

### BUG-021: Odd-argument IFS formula crashes spreadsheet conversion

- Environment and Preconditions:

  Use the bundled ssconvert from the fixed Gnumeric 1.12.58 build on the Ubuntu 22.04 VM. The target CSV has =IFS(FALSE,1,TRUE) in A1, leaving the final condition unpaired; a separate control CSV contains two complete condition/value pairs.

- Steps to Reproduce:

  1. Run ssconvert logic-ifs-even-control.csv logic-ifs-even-control.gnumeric; convert that native control to CSV and note its results 2,1.
  2. Run ssconvert logic-ifs-odd.csv logic-ifs-odd-replay.gnumeric in an isolated process with core dumps disabled.
  3. Inspect the process exit code, target output file, and resulting status/log files; repeat only in a disposable work directory.

- Expected Behavior:

  A malformed IFS argument list should produce a handled formula or argument-count error without terminating the conversion process.

- Basis for Expected Behavior:

  IFS consumes condition/value pairs; the final TRUE in the target has no result. The later upstream commit c2d607b states 'IFS: return error for odd argument count'. It is not an ancestor of the fixed 2024 pin. The even-argument control shows the same function parses and evaluates when the final condition is paired.

- Actual Behavior:

  The fixed-build ssconvert process exited 139 on the exact odd-argument target and created no native workbook. The even-argument control exited 0, produced a native workbook, and its CSV result was 2,1.

- Affected Workflow and User Impact:

  Importing or converting a spreadsheet containing a malformed IFS formula can terminate the process instead of reporting a cell error, interrupting batch conversion and potentially preventing access to other workbook data.

- Reproducibility:
  Consistently reproducible

### BUG-022: CSV export moves data to the origin by dropping empty leading rows and columns

- Environment and Preconditions:

  Use bundled ssconvert from the fixed Gnumeric 1.12.58 build. The target CSV has two empty rows and two empty columns before ANCHOR and SECOND; the native workbook preserves those cells at C3 and C4. A control CSV places the same values at A1 and A2.

- Steps to Reproduce:

  1. Convert csv-leading-fixture.csv to csv-leading-fixture.gnumeric with ssconvert and inspect the native cell Row/Col attributes for ANCHOR and SECOND.
  2. Export that native workbook to csv-leading-roundtrip.csv with bundled ssconvert.
  3. Convert and export csv-origin-control.csv in the same way, then compare both output CSV files and the native cell coordinates.

- Expected Behavior:

  CSV export should preserve leading empty rows and columns so the output positions match the source sheet coordinates.

- Basis for Expected Behavior:

  The imported native sheet stores ANCHOR at C3 and SECOND at C4, while the control stores those values at A1 and A2. Upstream merge request !23 explicitly identifies removal of leading rows and columns as a coordinate discrepancy. This report relies on the fixed-build export result rather than the later change alone.

- Actual Behavior:

  The target native sheet stored ANCHOR at C3 and SECOND at C4, yet its exported CSV contained only two unprefixed lines, ANCHOR and SECOND. It was byte-equivalent in cell layout to the A1/A2 control export. The leading two rows and columns disappeared.

- Affected Workflow and User Impact:

  A downstream CSV consumer that uses row and column positions receives values at A1/A2 instead of C3/C4; repeated conversion silently changes the coordinates of the data.

- Reproducibility:
  Consistently reproducible

### BUG-023: Saving an opened CSV proposes a .csv name for Gnumeric XML

- Environment and Preconditions:

  Use the fixed Gnumeric 1.12.58 desktop on the Ubuntu 22.04 VM. Open the two-column fixture.csv as a CSV workbook. No default save settings were changed.

- Steps to Reproduce:

  1. Open fixture.csv in Gnumeric and press Ctrl+S to reach Save As.
  2. Observe the proposed name and selected File type before changing either field.
  3. Click Save with the proposed values and inspect the resulting prompt.

- Expected Behavior:

  When the selected output type is Gnumeric XML, the proposed filename should use .gnumeric or offer a direct way to apply that extension.

- Basis for Expected Behavior:

  The selected File type is Gnumeric XML (*.gnumeric), so a .csv name conflicts with the chosen format. Issue #817 describes the same extra rename step and the later upstream aec808c change explicitly adjusts the proposed extension for the chosen format. The fixed-build dialog and warning are the direct oracle.

- Actual Behavior:

  Save As selected Gnumeric XML (*.gnumeric) but proposed fixture.csv. Clicking Save opened a warning that the given extension did not match the chosen file type, offering only No and Yes; neither action corrected the proposed extension in the dialog.

- Affected Workflow and User Impact:

  Users opening CSV files for analysis must manually rename the proposed file or accept a misleading extension when saving a native Gnumeric workbook.

- Reproducibility:
  Consistently reproducible

### BUG-024: XLSX cells without explicit addresses disappear during CSV conversion

- Environment and Preconditions:

  Use the bundled ssconvert from fixed Gnumeric 1.12.58 on the Ubuntu VM. The two XLSX fixtures have identical ALPHA_804/BETA_804 cells; the only relevant worksheet difference is that issue804-implied.xlsx omits the optional cell r address attributes. The original generator and XLSX bytes are unavailable here; the worksheet difference is specified above.

- Steps to Reproduce:

  1. Run bundled ssconvert on issue804-explicit.xlsx to explicit.csv.
  2. Run the same command on issue804-implied.xlsx to implied.csv.
  3. Compare both outputs and the implied import log; independently open the implied XLSX with LibreOffice and export CSV.

- Expected Behavior:

  Both XLSX variants should import the same two cells and export ALPHA_804,BETA_804.

- Basis for Expected Behavior:

  The XLSX worksheet has one row and two inline-string cells in both files; omitted c@r implies successive cell positions. The full public issue #804 reports that a PowerBI XLSX without addresses opens in Excel but fixed-era ssconvert loses all values. An independent LibreOffice conversion of this exact implied-address fixture returned both strings.

- Actual Behavior:

  Fixed ssconvert exited 0 for both inputs, but the explicit-address CSV was 19 bytes and contained ALPHA_804,BETA_804, whereas the implied-address CSV was only a newline (1 byte). The target log recorded sheet_cell_create: assertion 'col >= 0' failed and Invalid cell [C-1]0. LibreOffice exported the same target as ALPHA_804,BETA_804.

- Affected Workflow and User Impact:

  Automated conversion of valid XLSX files that rely on implied cell addresses silently produces an empty CSV with a success exit code, losing imported data in downstream jobs.

- Reproducibility:
  Consistently reproducible

### BUG-025: ODS named whole-column ranges import as NAME errors

- Environment and Preconditions:

  Use the public ODS attachment linked by Gnumeric issue #797, included as issue797-source.ods. Its named ranges amounts_column and taxes_column refer to Sheet1 whole columns A:A and B:B. It also contains direct cell and direct whole-column formulas for comparison.

- Steps to Reproduce:

  1. Convert issue797-source.ods to CSV using the fixed bundled ssconvert.
  2. Inspect rows 2-5, comparing the direct whole-column formula in column F with the named whole-column formula in column G.
  3. Convert the same original ODS with LibreOffice and compare column G; inspect the ODS named-range definitions.

- Expected Behavior:

  Column G should calculate the same row totals as the direct whole-column formula in F, beginning 11.5, 13.8, 16.1, 12.65.

- Basis for Expected Behavior:

  The public #797 attachment defines amounts_column as A:A and taxes_column as B:B, and the row formulas add those names. The same file's direct whole-column formula and independent LibreOffice conversion both calculate the totals. The full issue body reports named whole-column references as broken, while the current fixed build's narrower failure is confirmed by the actual target/control outputs.

- Actual Behavior:

  Fixed ssconvert returned the numeric totals in F but #NAME? in G for rows 2-5. Its native import and CSV output preserve that discrepancy. LibreOffice converted the identical ODS to CSV with equal numeric totals in both F and G.

- Affected Workflow and User Impact:

  A user opening ODS spreadsheets with named whole-column ranges sees formula errors in dependent cells even though the data and equivalent direct references are available; exported results are unusable.

- Reproducibility:
  Consistently reproducible

### BUG-026: Configurable CSV export concatenates all sheets instead of the active sheet

- Environment and Preconditions:

  Use the fixed Gnumeric 1.12.58 bundled ssconvert. The native workbook has three sheets: active Sheet1 contains ACTIVE_396, Sheet2 contains OTHER_396_B, and Sheet3 contains OTHER_396_C. The original generator and workbook bytes are unavailable here; the sheet contents are specified above.

- Steps to Reproduce:

  1. Run ssconvert --export-type=Gnumeric_stf:stf_assistant issue396-multisheet.gnumeric configurable.csv.
  2. Inspect every row of configurable.csv.
  3. Run ordinary ssconvert issue396-multisheet.gnumeric default.csv as a same-input sheet-selection control.

- Expected Behavior:

  Without a sheet option, the configurable text exporter should write only the active Sheet1, producing ACTIVE_396 and no other sheet markers.

- Basis for Expected Behavior:

  The full public issue #396 quotes the ssconvert configurable-text manual: when no sheet option is given, the active sheet is used. The same input's ordinary CSV exporter also selects only active Sheet1. The source issue explicitly reports the concatenation regression.

- Actual Behavior:

  The fixed configurable exporter wrote three lines: ACTIVE_396, OTHER_396_B, OTHER_396_C. The ordinary CSV exporter wrote only ACTIVE_396. Both commands completed without a reported error; raw outputs and logs are archived.

- Affected Workflow and User Impact:

  Automated exports that request configurable text settings silently include records from unrelated sheets, contaminating the expected single-sheet CSV.

- Reproducibility:
  Consistently reproducible

### BUG-027: Rapid internal-link clicks edit A3 while committing the text to selected A1

- Environment and Preconditions:

  Use the fixed Gnumeric 1.12.58 Xorg desktop. The native workbook has a working internal hyperlink in A3 that targets A1; A1 is initially empty. The original fixture generator is unavailable here; construct a working internal hyperlink with that target and selection state.

- Steps to Reproduce:

  1. Open the pristine workbook described above and click A3 once; confirm A1 becomes selected as the normal-link control.
  2. With the same window focused, click A3 five times with approximately 200 ms between clicks.
  3. Inspect the selection border and name/edit box, type OFF032_CLEAN_FAST, press Enter, then save and inspect A1 and A3 in the exported CSV.

- Expected Behavior:

  The active edit destination and visible selected cell should agree; typing after following the link should not silently commit edited A3 text to A1.

- Basis for Expected Behavior:

  The full public issue #254 describes the same A3-to-A1 internal-link sequence and explicitly reports the cursor/selection mismatch. A normal single click on this fixed-build fixture selects A1 without entering A3 edit mode.

- Actual Behavior:

  After five 200 ms clicks on A3, the cell border selected A1 while the name box and edit line still showed A3/GO_A1. Typing OFF032_CLEAN_FAST visibly edited A3. Enter committed the resulting GO_AOFF032_CLEAN_FAST1 string to A1; the saved CSV still contained the original GO_A1 in A3. A normal single click on the same link selected A1 without entering A3 edit mode.

- Affected Workflow and User Impact:

  Rapid navigation through internal links can write content into a different cell than the one the user was editing, risking silent spreadsheet data corruption.

- Reproducibility:
  Consistently reproducible

### BUG-028: Boolean arguments silently change GCD and MULTINOMIAL results

- Environment and Preconditions:

  Use the fixed 1.12.58 build on Ubuntu 22.04.3/Xorg. The 0984.csv has three boolean-argument formulas in column A and the corresponding numeric-1 controls in column B. The fixed ssconvert imports it into 0984.gnumeric; the same fixed GUI opens that native workbook.

- Steps to Reproduce:

  1. Import the described 0984.csv with the fixed ssconvert and open the resulting 0984.gnumeric in fixed Gnumeric.
  2. Compare A1 =LCM(TRUE,2) with B1 =LCM(1,2); compare A2 =GCD(TRUE,2) with B2 =GCD(1,2).
  3. Compare A3 =MULTINOMIAL(TRUE,2) with B3 =MULTINOMIAL(1,2), then inspect the CSV result and GUI state.

- Expected Behavior:

  The boolean-argument formulas should report an argument error instead of silently treating TRUE as numeric input; numeric-1 controls should compute normally.

- Basis for Expected Behavior:

  The complete later maintainer commit message for 6960505 explicitly says these functions should error on booleans and acknowledges they do not yet. This is a contract clue, not runtime proof. The fixed-pin target and numeric controls demonstrate the consequence: GCD and MULTINOMIAL produce different numbers for TRUE and 1.

- Actual Behavior:

  The fixed build returned LCM(TRUE,2)=2, GCD(TRUE,2)=2, and MULTINOMIAL(TRUE,2)=1, with no argument errors. Numeric-1 controls returned 2, 1, and 3. The archived import and export produced the native workbook and CSV; the fixed GUI displayed the same values in the saved native workbook.

- Affected Workflow and User Impact:

  Boolean values passed to these numeric functions can silently change computed results instead of alerting the user to an invalid argument.

- Reproducibility:
  Consistently reproducible

### BUG-029: IFS accepts numeric 1 as a Boolean condition

- Environment and Preconditions:

  Use the fixed 1.12.58 build on Ubuntu 22.04.3/Xorg. The input.csv contains an IFS formula with numeric condition 1 and an otherwise matching Boolean-condition control. The exact formulas are specified in the steps below; the fixed GUI was used to inspect the native workbook.

- Steps to Reproduce:

  1. Import input.csv using the fixed ssconvert or open the described input.gnumeric in the fixed Gnumeric GUI.
  2. Inspect A1 =IFS(1,"chosen",TRUE,"fallback") and B1 =IFS(TRUE,"chosen",FALSE,"fallback").
  3. Compare the visible values with result.csv and the original conversion-status.txt.

- Expected Behavior:

  A1 should report an invalid-condition type error because 1 is numeric; B1 should evaluate to chosen because TRUE is Boolean.

- Basis for Expected Behavior:

  The complete later maintainer commit f87bb698 explicitly states that IFS conditions are required to be Boolean, not merely interpretable as Boolean. That statement establishes the expected condition type; the fixed-build workbook and GUI establish the actual behavior.

- Actual Behavior:

  The original fixed conversion and current fixed GUI both displayed chosen for numeric-condition A1 and Boolean-control B1. The original isolated conversion completed with exit code 0. Numeric 1 was accepted as true without an argument error.

- Affected Workflow and User Impact:

  An IFS condition that is accidentally numeric can select a branch silently rather than alerting the user to the invalid type, making conditional spreadsheet results harder to trust.

- Reproducibility:
  Consistently reproducible

### BUG-030: CELL(format) remains stale after referenced cell format changes

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e, Ubuntu 22.04.3/Xorg, a blank Sheet1 in General format.

- Steps to Reproduce:

  1. Enter =CELL("format",Sheet1!A3) in A1, then enter 2 in A3. Confirm A1 shows G.
  2. Select A3 and click the Percent toolbar action. Confirm A3 shows 200% while A1 still shows G.
  3. Enter 3 in A4, format it as Percent, then enter =CELL("format",Sheet1!A4) in B1. Confirm B1 shows P0.
  4. Press F9 and confirm A1 changes to P0; the saved native workbook and screenshots show the exact formulas and format state.

- Expected Behavior:

  A1 should update to P0 when the referenced A3 changes from General to Percent format, without requiring F9.

- Basis for Expected Behavior:

  The source work item #110 specifies the same formula and expected automatic update. The fixed desktop's newly created B1 control returns P0 for percent formatting, and F9 changes A1 to P0, demonstrating that the function can compute the correct result. The source has five notes, but the public notes API returned HTTP 401, so their full content was not inferred.

- Actual Behavior:

  After the Percent action A3 displayed 200%, but A1 stayed G. B1 returned P0 for another percent-formatted cell. Only F9 caused A1 to change to P0. The saved native file contains both exact CELL formulas.

- Affected Workflow and User Impact:

  A formula that reports a cell's number format can show stale information after users format the referenced cell, potentially misleading dependent checks or workbook guidance until a manual recalculation.

- Reproducibility:
  Consistently reproducible

### BUG-031: UTC-Z CSV timestamp is stored five hours ahead of its EST equivalent

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e, Ubuntu 22.04.3/Xorg, TZ=EST, clean default profile. Use the one-row CSV with 2020-10-13T16:22:39Z and 2020-10-13 11:22:39.

- Steps to Reproduce:

  1. Set TZ=EST and open the CSV described above in the fixed Gnumeric GUI; C1 contains =A1-B1.
  2. Convert the same CSV with bundled ssconvert to native Gnumeric, then export it to CSV and inspect native A1/B1 serials and C1.
  3. Compare the UTC-Z and EST-local fields, which identify the same instant.

- Expected Behavior:

  The two timestamps represent the same instant and should have equal numeric serials, so C1 should be zero.

- Basis for Expected Behavior:

  UTC 16:22:39 is EST 11:22:39 on this fixed date. The issue describes the same five-hour comparison, and the same imported sheet provides both sides of the control.

- Actual Behavior:

  A1 stored 44117.682395833333 and B1 stored 44117.474062499998. The fixed GUI and returned CSV showed C1 about 0.2083333333 days, a five-hour difference.

- Affected Workflow and User Impact:

  Calculations mixing UTC-tagged CSV times with local timestamps can be off by five hours despite the displayed date looking plausible.

- Reproducibility:
  Consistently reproducible

### BUG-032: Later HTML tables import below the preceding tables on their own sheets

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e on Ubuntu 22.04.3. Use the HTML with three independent four-row tables and distinct captions.

- Steps to Reproduce:

  1. Convert input.html with bundled ssconvert to a native .gnumeric workbook.
  2. Open or inspect the native workbook and locate ONE1, TWO1 and THREE1 on sheets First, Second and Third.
  3. Compare the first data row on each sheet; the source tables have identical four-row structure.

- Expected Behavior:

  Each new sheet should place its corresponding table at the same top position (with the same caption offset), so the three first data cells should have the same row number.

- Basis for Expected Behavior:

  The issue describes independent tables producing separate sheets and identifies preceding table heights as the unintended shift. The described tables differ only in caption and cell text, and each contains four rows.

- Actual Behavior:

  Conversion exited 0, but native XML places ONE1 at First!A2, TWO1 at Second!A7 and THREE1 at Third!A12. The second and third table starts are displaced by five and ten rows, including the caption row.

- Affected Workflow and User Impact:

  Importing multi-table HTML leaves later sheets with leading blank rows, so expected cell addresses and downstream formulas or exports shift.

- Reproducibility:
  Consistently reproducible

### BUG-033: Saving an encrypted XLS removes its password without warning

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e in Ubuntu 22.04.5 test bubblewrap/Xvfb. Copy an encrypted XLS workbook to a writable XLS path. The test fixture password is qa032test. Fixed ssconvert rejects the untouched original without a password, and Gnumeric prompts for the password on opening the copy.

- Steps to Reproduce:

  1. Open the writable encrypted XLS in fixed-pin Gnumeric and enter qa032test.
  2. Enter directsave in B2, press Enter to commit, then press Ctrl+S to save that same file.
  3. Check whether a warning asks for consent before discarding password protection.
  4. Run fixed-pin ssconvert on the saved XLS without a password and compare it with the untouched encrypted original and an unencrypted control.

- Expected Behavior:

  Saving should preserve the workbook open-password protection, or clearly warn and obtain confirmation before removing it.

- Basis for Expected Behavior:

  The untouched file is demonstrably encrypted: Gnumeric requests its password and fixed ssconvert rejects it without one. Silently removing an existing access restriction changes the saved document protection. The reviewed public Gnumeric issue 112 describes loss of password protection on subsequent Save without warning.

- Actual Behavior:

  After the committed B2 edit and Ctrl+S, no protection warning appeared. Fixed ssconvert converted the saved XLS without a password and produced CSV containing 123,directsave. It rejected the untouched encrypted fixture without a password. This finding covers Gnumeric Direct Save only.

- Affected Workflow and User Impact:

  A user editing and saving a password-protected XLS can unknowingly leave the saved file readable without its original open password.

- Reproducibility:
  Consistently reproducible

### BUG-034: Search and replace removes underline on replaced text

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Create a Gnumeric workbook with A2 containing 123a plus U+0308 plus 456, and apply an underline only to the accented glyph. The saved native rich-text ValueFormat loses the underline. The control also normalizes Unicode; the defect described here is loss of character formatting.

- Steps to Reproduce:

  1. Create the partially underlined A2 text, replace a with b through GUI Search and Replace, and save. As a control, reopen the formatted source, replace unformatted digit 4 with 5, and compare the saved ValueFormat spans.

- Expected Behavior:

  replacement preserves the selected character formatting

- Basis for Expected Behavior:

  The source A2 has an underline span on the accented glyph, while the unformatted-digit replacement control also loses that span. Search and Replace should change matched text without discarding unrelated rich-text formatting.

- Actual Behavior:

  The GUI-saved source A2 was 123a+U+0308+456 with ValueFormat @[underline=single:3:6], covering only the accented glyph. Search and Replace changed a to b, leaving the combining mark, but the saved 123b+U+0308+456 cell had no ValueFormat or underline span. Matched control: Reopening the preserved formatted source and replacing only the unformatted digit 4 with 5 produced 123ä556 and also removed ValueFormat. Thus the control confirms that the replace action discarded the rich-text formatting even when the target match lay outside the underline span; it additionally normalized the accented character.

- Affected Workflow and User Impact:

  Search and Replace alters document formatting beyond the requested text change.

- Reproducibility:
  Consistently reproducible

### BUG-035: Saved relative cross-workbook reference climbs too far up directories

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state. Saved path has two extra parent traversals. Corrected relative path resolves with the source workbook open. This scope does not assert automatic source-workbook opening.

- Steps to Reproduce:

  1. Preserve the relative directory layout: thisyear/dependent.gnumeric and lastyear/january/weekfour/source.gnumeric with source A1=413. In the fixed-pin GUI, copy source A1 and Paste Link into dependent B1; save dependent.gnumeric, then reopen it with the source workbook already open. Inspect B1 and its saved path. Compare the control that changes only B1's path from ../../../lastyear/january/weekfour/source.gnumeric to ../lastyear/january/weekfour/source.gnumeric.

- Expected Behavior:

  the saved reference continues to resolve to the source workbook

- Basis for Expected Behavior:

  The source A1 is 413 and Paste Link resolves before saving. A relative path with one parent traversal reaches the source; the control using that path reopens with B1=413.

- Actual Behavior:

  GUI Paste Link resolved to 413 before save. The saved dependent B1 formula used ../../../lastyear/january/weekfour/source.gnumeric although the real relative route is ../lastyear/january/weekfour/source.gnumeric. A fresh fixed-pin open reported Unparsable expression for B1 and displayed the formula as text, including when the source workbook was already open. Matched control: The same native workbook with only B1's path changed to ../lastyear/january/weekfour/source.gnumeric reopened with B1=413 when the source workbook was opened first. The test source workbook itself displayed A1=413.

- Affected Workflow and User Impact:

  Cross-workbook formulas become unusable after save and reopen.

- Reproducibility:
  Consistently reproducible

### BUG-036: Chart resize handle drifts away from the dragging pointer after edge scrolling

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state.

- Steps to Reproduce:

  1. Open the chart workbook and drag its lower-right handle from (858,620) to (1000,740) inside the sheet as control. While holding the button, move beyond the right and bottom edges to (1480,790), wait two seconds, return through (900,650) and (500,400) to (858,620), release, and inspect the saved chart size.

- Expected Behavior:

  The grabbed handle should remain aligned with the pointer through sheet scrolling.

- Basis for Expected Behavior:

  Dragging the same chart within the sheet keeps the handle aligned with the pointer. Crossing the sheet boundary and returning changes the handle position and saved chart dimensions.

- Actual Behavior:

  The in-sheet drag kept the resize handle at the pointer and showed a 582x440-pixel outline. After crossing the sheet edge, the viewport autoscrolled from columns A-P/rows 1-30 to AV-BL/95-125 and then CS-DI/193-223; the resize outline/handle was no longer visible at the returned pointer positions. Releasing at the original pointer location left a narrow chart about 28x209 pixels. Native ObjectOffset changed from 330x240 points to 21x157 points. Matched control: The same selected chart and handle tracked the pointer normally before the edge crossing. The initial native workbook had a 330x240-point graph; no other chart or window was involved.

- Affected Workflow and User Impact:

  Chart sizing and placement become inaccurate during an ongoing drag.

- Reproducibility:
  Consistently reproducible

### BUG-037: Scientific-format action uses Percentage undo label

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use the Scientific and Percentage UI actions described in the reproduction steps. GUI screenshots show Scientific output 1.23E+04 with Undo Format as Percentage, while the separate Percentage action produces 1234500% and the same label. The exposed entry invokes the existing fixed-build action; this is not replacement logic.

The original menu customization for the Scientific and Percentage actions is not bundled.

- Steps to Reproduce:

  1. Use a test UI merge that exposes the fixed build's existing Scientific and Percentage actions without replacing their implementation. Set A1 and B1 to 12345. Apply Scientific to A1 and inspect the displayed number and Edit > Undo label; apply the separate Percentage action to B1 and inspect the same fields as control.

- Expected Behavior:

  Applying the Scientific formatting action should give the Undo entry a Scientific-format label; applying Percentage should give it a Percentage-format label.

- Basis for Expected Behavior:

  The Scientific action produces 1.23E+04 while its Undo label says Percentage. The separate Percentage action produces 1234500% and legitimately uses that label. The menu entry exposes the existing fixed-build action without replacing its implementation.

- Actual Behavior:

  A1=12345 changed to 1.23E+04 after the Scientific menu action; Edit displayed Undo: Format as Percentage. Matched control: B1=12345 changed to 1234500% after the separate Percentage menu action; Edit displayed Undo: Format as Percentage.

- Affected Workflow and User Impact:

  A Scientific-format edit appears in Undo as Percentage, making the undo history misidentify the operation.

- Reproducibility:
  Consistently reproducible

### BUG-038: ODS repeated dash pattern loses dot counts

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state. Independently parsed accepted native dash-dot-dot-dot and ODS draw:dots2=1. Serialized repeated-dot count defect is reproduced; no visual renderer claim.

- Steps to Reproduce:

  1. Reserialize the native chart with ssconvert, export it to ODS, and compare the native dash-dot-dot-dot style with draw:stroke-dash and draw:dots2 in the ODS chart XML.

- Expected Behavior:

  ODS export should preserve the accepted dash-dot-dot-dot pattern by encoding three repeated dots, rather than one.

- Basis for Expected Behavior:

  The fixed-pin loader preserves the native dash-dot-dot-dot pattern. Its ODS representation must encode the same repeated-dot count; the observed draw:dots2=1 differs from that accepted input. This is a serialized-style contract, without a renderer claim.

- Actual Behavior:

  The native chart retained dash-dot-dot-dot, but the fixed-pin ODS export emitted draw:dots2=1 instead of the three repeated dots. The ODS chart XML was well formed. Matched control: The fixed writer obtains the full dash sequence and the ODS reader defaults absent dots2 to 2. The writer must encode the sequence it received so round-trip style identity is retained; the later complete fix message confirms both mismatches.

- Affected Workflow and User Impact:

  ODS export records only one repeated dot for the accepted dash-dot-dot-dot chart style, so the saved style no longer matches the native chart.

- Reproducibility:
  Consistently reproducible

### BUG-039: ODS chart compass value can be replaced by position text

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state. Native left/right compass controls differ, but ODS gnm:compass serializes position text 0 0 1 1. Standard legend-position start/end remains; the gnm:compass extension value is corrupted.

- Steps to Reproduce:

  1. Create the left-position legend in the GUI and export it to ODS. Change only the native compass to right for the control, export again, and compare chart:legend-position and gnm:compass.

- Expected Behavior:

  The ODS gnm:compass extension should preserve the native legend compass value, so left and right remain distinct.

- Basis for Expected Behavior:

  The native left/right legend controls differ only in compass. Their standard legend-position values correctly differ as start/end, but their gnm:compass values both contain position text 0 0 1 1. The expectation is limited to preserving the compass extension value.

- Actual Behavior:

  The GUI-created left legend saved with native compass=left. Fixed-pin ODS export wrote chart:legend-position=start but gnm:compass='0 0 1 1'. Matched control: Changing only the validated native compass to right made the fixed-pin ODS export write chart:legend-position=end, while gnm:compass remained the identical '0 0 1 1'. The distinct native compass values were not represented by the extension attribute.

- Affected Workflow and User Impact:

  The exported gnm:compass value is identical for left and right legends, losing their distinct native compass settings.

- Reproducibility:
  Consistently reproducible

### BUG-040: ODS row page breaks can use column-break data

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state. Native hPageBreaks pos=3/vPageBreaks pos=7 produce row soft break at the latter index; removing only vPageBreaks removes the row break. Writer-only observation, no print-preview claim.

- Steps to Reproduce:

  1. Export native hPageBreaks pos=3 and vPageBreaks pos=7 to ODS; compare a copy with only vPageBreaks removed.

- Expected Behavior:

  ODS row soft page breaks should follow native horizontal page-break positions, independently of the column-break collection.

- Basis for Expected Behavior:

  The target has hPageBreaks pos=3 and vPageBreaks pos=7. Removing only vPageBreaks leaves the row-break input unchanged; a row-break writer should therefore retain the horizontal break rather than lose it. The result concerns writer XML only.

- Actual Behavior:

  Fixed-pin ssconvert exported a native workbook with hPageBreaks pos=3 and vPageBreaks pos=7 to ODS. The ODS content.xml placed its sole text:soft-page-break before row 8, corresponding to position 7 from the column-break collection rather than the horizontal position 3. Matched control: In a derived native control, only vPageBreaks was removed while hPageBreaks pos=3 stayed. Fixed-pin ODS export then contained zero text:soft-page-break elements. This isolates the row-break writer's dependence on the vertical collection. No print-preview behavior is claimed.

- Affected Workflow and User Impact:

  ODS row-break markup follows the column-break position; removing the column break also removes the exported row break despite the unchanged horizontal break.

- Reproducibility:
  Consistently reproducible

### BUG-041: ODS tab-color import writes zero alpha in the native workbook

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use an ODS spreadsheet configured as described in the reproduction steps and observed input state. Target ODS TabColor integer 16711680 imports as native FFFF:0:0:0, while default control lacks TabColor. The actual native representation has zero alpha; GUI appearance is outside the result.

- Steps to Reproduce:

  1. Import the ODS with the red TabColor setting to native format using ssconvert. Compare the native TabColor with an otherwise identical ODS lacking that setting.

- Expected Behavior:

  Importing the ODS red tab-color setting should preserve an opaque red native color rather than introduce zero alpha.

- Basis for Expected Behavior:

  The target adds TabColor integer 16711680 to the matched ODS settings. The imported native RGB is red but its alpha is zero; the control has no TabColor. This expectation concerns native color representation, without claiming a GUI appearance test.

- Actual Behavior:

  The target imported successfully and its native Sheet1 has TabColor=FFFF:0:0:0: red RGB with zero alpha. This establishes the ODS import and native serialization behavior, not a separately observed GUI appearance. Matched control: The matched control imported successfully and its native Sheet1 has no TabColor attribute. The sole settings.xml difference was the target's TabColor integer.

- Affected Workflow and User Impact:

  ODS import stores the red tab color with zero alpha in the native workbook.

- Reproducibility:
  Consistently reproducible

### BUG-042: ODS round trip replaces a logarithmic-fit trendline with linear regression

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state. Native GogLogFitCurve becomes GogLinRegCurve on actual ODS reopen, while linear control remains linear. This is loss/replacement of trendline type, not complete disappearance of every trendline.

- Steps to Reproduce:

  1. Create and save the logarithmic-fit chart in the GUI, export it to ODS, and reimport it. Compare its trendline type with a linear-regression control through the same round trip.

- Expected Behavior:

  An ODS round trip should retain the logarithmic-fit trendline type; the linear-regression control should remain linear.

- Basis for Expected Behavior:

  The accepted native target is GogLogFitCurve and its export identifies gnm:log-fit, but reimport yields GogLinRegCurve. The one-type-change linear control stays GogLinRegCurve. The defect is replacement of the fit type, not disappearance of every trendline.

- Actual Behavior:

  The GUI-created log-fit chart saved as GogLogFitCurve and exported chart:regression-type='gnm:log-fit'. Fixed-pin ODS reimport produced GogLinRegCurve, losing the logarithmic fit type. Matched control: The one-type-change linear regression control exported chart:regression-type='linear' and reimported as GogLinRegCurve. Thus the round-trip machinery retained a supported trend line while the log-fit extension spelling failed.

- Affected Workflow and User Impact:

  Reopening the ODS changes the logarithmic trendline to linear regression, while the linear control stays linear.

- Reproducibility:
  Consistently reproducible

### BUG-043: ODS external range second endpoint can refer to wrong sheet

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use an ODS spreadsheet configured as described in the reproduction steps and observed input state. Input cross-sheet external range names ExtA and ExtB. With external workbook open, screenshot formula collapses A1 to ExtA and value 10; independent ExtB control remains 20. Standalone #REF conversion is excluded.

- Steps to Reproduce:

  1. Build the external workbook with ExtA!A1=10 and ExtB!A1=20 and the formula workbook with their cross-sheet SUM in A1 and single-sheet controls in B1:C1. Open both in one Gnumeric GUI process and inspect the recalculated formulas and values.

- Expected Behavior:

  Importing an external range should preserve both its ExtA and ExtB sheet endpoints when the referenced workbook is open.

- Basis for Expected Behavior:

  The input range names ExtA!A1 and ExtB!A1. Independent controls resolve those cells to 10 and 20 in the same GUI process, but the imported target retains only ExtA. The expected contract is endpoint preservation, not automatic opening of external workbooks.

- Actual Behavior:

  The imported cross-sheet A1 formula became sum([0934-external.ods]ExtA!$A$1) and recalculated to 10. Its ExtB endpoint was absent. The target therefore collapsed to the first external sheet endpoint. Matched control: The ExtA-only B1 formula recalculated to 10; the ExtB-only C1 formula retained ExtB!$A$1 and recalculated to 20. Independent fixed-pin CSV exports of the external ODS sheets contained 10 and 20 respectively. A standalone ssconvert import of the formula ODS produced #REF because it did not open the external workbook first; the GUI result is the qualified observation.

- Affected Workflow and User Impact:

  The imported external-range formula drops its ExtB endpoint and calculates 10 from ExtA alone instead of including both sheet endpoints.

- Reproducibility:
  Consistently reproducible

### BUG-044: ODS XYZ contour export reuses X category references for Y

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state. Accepted native dimensions 0/1/2 differ. ODS both X/Y categories follow dimension 0, and swapping dimensions moves both together. Bounded XYZ contour writer observation, not all surface types.

- Steps to Reproduce:

  1. Load the native XYZ contour chart with X=A2:A4, Y=B2:B4 and Z=C2:C4, export to ODS, and compare axis category references with a control that swaps only X and Y.

- Expected Behavior:

  ODS export of the tested XYZ contour plot should preserve distinct X- and Y-axis category references instead of using the X vector for both.

- Basis for Expected Behavior:

  The accepted native plot has distinct dimensions X=A2:A4, Y=B2:B4 and Z=C2:C4. Swapping only X and Y makes both exported category references move together, demonstrating that Y incorrectly follows dimension 0. This establishes the serialized X/Y mapping for this contour plot, without a Z-axis or general surface-chart claim.

- Actual Behavior:

  The fixed-pin loader retained GogXYZContourPlot with X=A2:A4, Y=B2:B4 and Z=C2:C4. ODS Graph1-0/content.xml wrote both x- and y-axis chart:categories from A2:A4, reusing series dimension 0 for Y. Matched control: Swapping only X and Y native dimensions made both exported axis categories reference B2:B4. Both ODS packages passed ZIP integrity checks. The fixture emitted nonfatal go_data_vector_get_str assertions during chart rendering, so this disposition is limited to the serialized axis-category references, not visual contour placement.

- Affected Workflow and User Impact:

  ODS export assigns the X vector to both contour category axes; the observed error concerns serialized X/Y references.

- Reproducibility:
  Consistently reproducible

### BUG-045: ODS filled-radar export omits circular and radial axis markup

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state. Accepted filled-radar native has Circular/Radial axes; exported ODS has no chart:axis nodes while ordinary radar has both. Reimport reconstructs axes, so claim is export markup loss, not irreversible GUI axis loss.

- Steps to Reproduce:

  1. Export the native filled-radar and ordinary-radar charts to ODS, then compare their chart:axis declarations with the native circular and radial axes.

- Expected Behavior:

  ODS export of the filled-radar chart should include its circular and radial axis declarations, as the ordinary-radar control does.

- Basis for Expected Behavior:

  Both accepted native charts contain circular and radial axes. Ordinary radar exports two chart:axis elements; filled radar exports none. Reimport reconstructs axes, so the expectation concerns preservation of ODS axis markup only.

- Actual Behavior:

  Both native charts contained circular and radial axes. The fixed-pin ordinary radar ODS had two chart:axis elements, while the filled-radar ODS had none. Reimport regenerated the filled-radar native axes, so the observed loss is specific to ODS markup. Matched control: The adjacent pinned GogRadarPlot entry uses Circular-Axis and Radial-Axis. The same axis roles apply to the filled radar variant; the later fix changes only the radar-area role names.

- Affected Workflow and User Impact:

  The filled-radar ODS omits both axis elements present in its native chart and ordinary-radar control; reimport reconstructs them.

- Reproducibility:
  Consistently reproducible

### BUG-046: ODS round trip changes silent validation None to Information

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state. A2 invalid actionNONE exports display=true/information and reimportsINFO; adjacentB2 actionSTOP retainsSTOP under same1..10rule.

- Steps to Reproduce:

  1. Open the native workbook with A2 using whole-number validation 1..10 and invalid-input action None; B2 has the same rule with action Stop. Export it to ODS with the fixed-pin ssconvert, then reimport to native format. Compare A2 and B2's native validation styles and the ODS error-message display and message-type attributes. This procedure checks state preservation, not an invalid-entry popup.

- Expected Behavior:

  ODS export and reimport should preserve validation action None as silent validation, while the Stop control remains Stop.

- Basis for Expected Behavior:

  A2 and B2 share the same whole-number 1..10 rule but use None and Stop respectively. Export changes the None setting to display=true/information and reimport changes it to INFO, while Stop remains STOP. The contract is validation-state preservation; no separately observed invalid-entry popup is required or claimed.

- Actual Behavior:

  A2 was configured in the fixed-pin GUI for whole numbers between 1 and 10 with invalid-input action None. The saved native file has GNM_VALIDATION_STYLE_NONE. Fixed-pin ODS export emitted table:error-message with table:display=true and message-type=information for A2. Reimporting that ODS in the same pin changed A2 to GNM_VALIDATION_STYLE_INFO, reproducing loss of silent validation. Matched control: Adjacent B2 used the same whole-number 1..10 rule with action Stop and a visible message. Its ODS error-message was display=true/message-type=stop, and reimport preserved GNM_VALIDATION_STYLE_STOP.

- Affected Workflow and User Impact:

  An ODS round trip changes A2 validation from silent None to Information, while the Stop control stays Stop. No invalid-entry popup was tested.

- Reproducibility:
  Consistently reproducible

### BUG-047: ODS percent auto-filter can select wrong rows

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e in Ubuntu 22.04.5 test bubblewrap with Xvfb and the fixed-pin ODS writer. Use a Sheet1 native workbook with values 10, 20, and 100 and a top 50% of data range filter.

- Steps to Reproduce:

  1. In the GUI, apply the native top-50%-of-data-range filter to 10, 20 and 100, export to ODS, reopen it, and compare visible rows with the native filter control.

- Expected Behavior:

  The native top-50%-of-data-range filter should retain its range-relative meaning after ODS export and reopen, leaving only 100 visible for values 10, 20 and 100.

- Basis for Expected Behavior:

  The Sheet1 fixture's native dialog identifies a range-relative filter and shows only 100. Direct ODS reopen instead shows 20 and 100; reapplying the same native range filter restores only 100. This comparison isolates the observed change in filter meaning.

- Actual Behavior:

  Sheet1 fixture: native top50%-of-data-range filter shows only100; actual ODS direct reopen shows20 and100, matching count-relative interpretation. Matched control: Native dialog identifies top50% of data range; reapplying it shows only100 against the same values10,20,100.

- Affected Workflow and User Impact:

  Reopening the exported ODS applies the top-50% filter to the wrong rows for the tested 10, 20 and 100 values.

- Reproducibility:
  Consistently reproducible

### BUG-048: ODS export omits the input-message reference on a populated cell

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state. Both nativeInputMessage definitions exist; exported populatedA1 has no content-validation-name while emptyC1referencesVAL-IM-1. NoGUItooltipclaim.

- Steps to Reproduce:

  1. Open the native workbook with the same enabled input message, Help title / Input note, applied without a value restriction to populated A1 and empty C1. Export to ODS with fixed-pin ssconvert. Inspect the two input-message definitions and each cell's table:content-validation-name reference; compare populated A1 with empty C1.

- Expected Behavior:

  ODS export should attach the configured input-message reference to populated A1 as well as to the empty C1 control.

- Basis for Expected Behavior:

  Both native cells retain the same enabled Help title / Input note message without a value restriction. The exporter defines both messages, but only empty C1 references its definition through table:content-validation-name. The expected contract is writer-reference preservation, without a GUI tooltip claim.

- Actual Behavior:

  In the fixed-pin GUI, the same enabled input message (Help title / Input note) was applied without a value restriction to populated A1 and empty C1. The saved native workbook retained both InputMessage records. Fixed-pin ODS export defined both messages as VAL-IM-0 and VAL-IM-1, but populated A1 had no table:content-validation-name attribute, leaving its message unreferenced. Matched control: Empty C1 in the same exported row references VAL-IM-1 through table:content-validation-name. The target and control had the same native message setting, isolating the populated-cell writer path.

- Affected Workflow and User Impact:

  The exported ODS lacks the input-message reference on the populated cell, although its validation message definition is present.

- Reproducibility:
  Consistently reproducible

### BUG-049: Unsupported XLSX filter operator leaves worksheet XML unclosed

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state. Independently parsing target sheet1.xml fails because worksheet is unclosed and page settings are nested in autoFilter; filterColumn itself self-closes. TOP_N control XML parses.

- Steps to Reproduce:

  1. Export the native workbook containing the unsupported filter operator to XLSX and inspect whether the worksheet XML closes and parses, alongside the supported-filter control.

- Expected Behavior:

  Exporting the unsupported filter should still produce well-formed worksheet XML, with autoFilter closed before page settings and worksheet properly closed.

- Basis for Expected Behavior:

  The matched TOP_N export closes filterColumn, autoFilter and worksheet in the proper structure and parses successfully. The unsupported target self-closes filterColumn but places page settings inside autoFilter and omits the worksheet closing tag. The required expectation concerns the actual XML nesting and closure.

- Actual Behavior:

  The target XLSX sheet1.xml has self-closed filterColumn, then nests printOptions/pageMargins/pageSetup/headerFooter inside autoFilter and ends at </autoFilter> without </worksheet>. Python ElementTree raises ParseError: no element found at line 67. The observed corruption is the unclosed worksheet/incorrect autoFilter nesting, not a literally unclosed filterColumn in the serialized XML. Matched control: The matched TOP_N control writes top10 inside filterColumn, closes autoFilter before page settings, ends with </worksheet>, and parses successfully.

- Affected Workflow and User Impact:

  Exporting the unsupported XLSX filter operator leaves worksheet XML unclosed, preventing that worksheet part from being parsed normally.

- Reproducibility:
  Consistently reproducible

### BUG-050: XLSX comment without author can violate schema

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state. Authorless writer output contains an empty authors list and comment without authorId; authored control has author and authorId=0. Bounded OOXML required-attribute result, no Excel compatibility execution claimed.

- Steps to Reproduce:

  1. Export the native authorless comment to XLSX and inspect xl/comments1.xml for authors and authorId; compare an authored-comment control.

- Expected Behavior:

  An exported XLSX comment should include an authorId that refers to an authors entry, including when the native comment has no author.

- Basis for Expected Behavior:

  OOXML requires a comment author reference. The authored control contains QA_AUTHOR_032 and authorId=0; the authorless target contains an empty authors list and no authorId. This is a required-attribute output observation, without an Excel GUI compatibility claim.

- Actual Behavior:

  The authorless export's xl/comments1.xml has an empty authors element and <comment ref="A1"> without authorId. The file was produced by the fixed-pin writer; this is an OOXML output-contract observation, not an Excel GUI compatibility test. Matched control: The matched authored export's xl/comments1.xml includes <author>QA_AUTHOR_032</author> and <comment ref="A1" authorId="0">.

- Affected Workflow and User Impact:

  The authorless comment export omits authorId and has an empty author list; this is an OOXML output defect, without an Excel GUI compatibility claim.

- Reproducibility:
  Consistently reproducible

### BUG-051: XLSX rich-text fractional font size is truncated

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use an XLSX spreadsheet configured as described in the reproduction steps and observed input state. Source rich run10.5pt survives native import as Pango10752 but exports10pt;10pt control stays10pt. Loss is localized to the fixed XLSX writer.

- Steps to Reproduce:

  1. Import the inline-rich XLSX with Half=10.5 pt and Whole=10 pt, then export native to XLSX and inspect both run sizes.

- Expected Behavior:

  XLSX export should preserve the 10.5-point rich-text run size while retaining the 10-point control run.

- Basis for Expected Behavior:

  The valid input's 10.5-point Half run survives fixed-pin import as native Pango size 10752. The Whole run stays at 10 points. Export should preserve those distinct accepted sizes rather than write 10 for both.

- Actual Behavior:

  Fixed-pin ssconvert 1.12.58 imported a valid inline-rich-text XLSX cell with a 10.5 pt Half run and 10 pt Whole run. The intermediate native .gnumeric retained Half at Pango size 10752 (10.5 pt), but exporting it back to XLSX wrote sz val=10 for Half, losing the half point. Matched control: The same cell's Whole run began at 10 pt (Pango size 10240) and exported at sz val=10. The native intermediate proves that the target fractional size survived import and was lost specifically on export.

- Affected Workflow and User Impact:

  Export truncates the tested fractional rich-text font size, changing the saved XLSX text formatting.

- Reproducibility:
  Consistently reproducible

### BUG-052: XLSX horizontal and vertical page breaks can be exchanged

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use an XLSX spreadsheet configured as described in the reproduction steps and observed input state. Distinct source rowBreak7 and colBreak3 become native vertical7/horizontal3. Writer's reverse swap cancels on file round trip but does not repair imported orientation. No GUI print claim.

- Steps to Reproduce:

  1. Import the XLSX with rowBreaks id=7 and colBreaks id=3; inspect native horizontal and vertical page-break positions.

- Expected Behavior:

  XLSX rowBreaks id=7 should import as horizontal page break position 7, and colBreaks id=3 as vertical page break position 3.

- Basis for Expected Behavior:

  Distinct source row and column break IDs make their native axis mapping unambiguous. A second swap during export can cancel in the output file but does not correct the imported workbook's orientation. No GUI print-preview result is claimed.

- Actual Behavior:

  A fixed-pin ssconvert 1.12.58 import of an XLSX with rowBreaks id=7 and colBreaks id=3 stored the former as native vPageBreaks pos=7 and the latter as native hPageBreaks pos=3. Thus horizontal and vertical break axes were exchanged in the live imported workbook. Matched control: The input OOXML used distinct row and column IDs, so the mapping is unambiguous. Export of this same native workbook emitted rowBreaks id=7 and colBreaks id=3 again because the writer swaps the labels too; that round-trip cancellation does not restore the native workbook's break orientation. No GUI print-preview claim is made.

- Affected Workflow and User Impact:

  The imported native workbook stores rowBreaks id=7 as a vertical break and colBreaks id=3 as a horizontal break. Exporting that workbook to XLSX swaps the labels again and reproduces the original OOXML IDs; it does not correct the imported workbook's orientation.

- Reproducibility:
  Consistently reproducible

### BUG-053: XLSX default column width can use point units

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use an XLSX spreadsheet configured as described in the reproduction steps and observed input state. No-cols derived fixtures isolate defaultColWidth60.75 versus11.57; native import treats either as points and external-reader FODS differs5.3575in versus1.0201in. This qualification is narrower than impact on the original file with explicit full-sheet columns.

- Steps to Reproduce:

  1. Export the 60.75 pt default-width native workbook, remove explicit full-sheet cols in a derived copy, and compare defaultColWidth with the 11.57 control in Gnumeric and LibreOffice.

- Expected Behavior:

  XLSX defaultColWidth should use character-width units, with conversion to and from native point units rather than treating the numeric values as interchangeable.

- Basis for Expected Behavior:

  The native default width is 60.75 points, while the corresponding explicit XLSX column width is about 11.57 characters. Derived fixtures without explicit cols isolate defaultColWidth: values 60.75 and 11.57 produce different external-reader widths, while fixed-pin import treats each as points. The expectation is restricted to this default-width unit conversion.

- Actual Behavior:

  On the fixed ssconvert 1.12.58 build, the native default column size of 60.75 pt was exported as XLSX sheetFormatPr defaultColWidth=60.75, although that XLSX field is in characters. With explicit full-sheet cols removed solely to isolate the default, LibreOffice read this exported value as a 5.3575in column. Fixed-pin reimport of that XLSX stored DefaultSizePts=60.75, treating the character count as points. Matched control: An otherwise identical XLSX with only defaultColWidth changed to 11.57 was read by LibreOffice as 1.0201in and by fixed-pin Gnumeric as DefaultSizePts=11.57. The original XLSX had explicit per-column width 11.570733173076924 covering all 256 columns, so the external-reader impact was isolated with a derived no-cols fixture rather than claimed for that original file.

- Affected Workflow and User Impact:

  The exported defaultColWidth uses a point value in a character-width field. The external-reader width effect was isolated with a derived no-cols fixture.

- Reproducibility:
  Consistently reproducible

### BUG-054: XLSX sheet protection permissions can invert

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use an XLSX spreadsheet configured as described in the reproduction steps and observed input state. Viewed formatCells=1 target allowing Bold, plus selection controls: prohibit-locked allows A1, allow-locked leaves B1 selected.

- Steps to Reproduce:

  1. Open the protected formatCells=1 target and matched formatCells=0 control in the fixed-pin GUI, select locked A1 and click Bold in each. Compare the visible formatting, Bold state and modified marker. Separately open the selection-control workbooks, start at unlocked B1 and attempt to select locked A1 in the prohibit-locked, allow-locked and unprotected cases; compare the selected cells. These are import/GUI checks.

- Expected Behavior:

  Imported protected-sheet permissions should block formatting when formatCells=1 and allow it when formatCells=0; the tested locked-cell selection permissions should likewise retain their allowed or prohibited meaning.

- Basis for Expected Behavior:

  The protected formatCells=1 target and formatCells=0 control both allow Bold on A1, although the former locks formatting. The selection controls also show prohibited locked-cell selection being allowed and the allowed case failing to select A1. This is a reader/GUI permission contract, not an XLSX-writer result.

- Actual Behavior:

  The protected formatCells=1 target opened in fixed-pin Gnumeric. Clicking Bold on locked A1 changed the displayed label to bold, enabled the Bold button, and added the unsaved-change marker to the window title, even though the XLSX attribute marks cell formatting as locked. Matched control: The otherwise identical protected formatCells=0 workbook also allowed Bold on A1, which is the expected permission for that control. Both imported native sheets had Protected=1. This run establishes the reader/GUI permission failure for formatCells=1; it does not independently test the XLSX writer.

- Affected Workflow and User Impact:

  The protected XLSX allows a locked formatting action and reverses the tested selection permissions in the imported GUI state.

- Reproducibility:
  Consistently reproducible

### BUG-055: XLSX custom grid color can revert to default

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state. Native red GridColor exports defaultGridColor=1 with no custom color and reimports black.

- Steps to Reproduce:

  1. Export the native red-grid workbook to XLSX, reimport it, and compare GridColor with the default-grid control.

- Expected Behavior:

  Export the native custom red grid color with defaultGridColor=0 and the matching indexed colorId, so the custom color survives XLSX reimport.

- Basis for Expected Behavior:

  The XLSX grid settings use defaultGridColor=0 for a custom grid color and colorId for its indexed palette entry. The red-grid workbook and otherwise identical default-grid control establish the tested color-preservation contract.

- Actual Behavior:

  Fixed-pin ssconvert exported the red-grid native workbook to XLSX with sheetView defaultGridColor=1 and no colorId. Reimporting this XLSX with the same fixed binary produced native GridColor=0:0:0; the red setting was lost. Matched control: An otherwise identical native workbook with default GridColor=0:0:0 exported without a custom grid-color declaration. The first concurrent transfer of this control did not reach the guest, was detected by an exact remote file check, then the control was transferred and exported once; no missing output was treated as a software result.

- Affected Workflow and User Impact:

  Exporting the native red-grid workbook writes defaultGridColor=1 without a colorId; reimport then returns the grid to black instead of preserving red.

- Reproducibility:
  Consistently reproducible

### BUG-056: XLSX conditional-format rules can share priority

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state. Native distinct predicates4/5 export two cfRule entries each priority1. Serialized nonunique priorities are sufficient for this writer claim; no downstream visual equivalence is asserted.

- Steps to Reproduce:

  1. Create the distinct conditional-format rules in the GUI, export to XLSX, and inspect their cfRule priority attributes in the worksheet XML.

- Expected Behavior:

  Assign each exported cfRule a unique priority; the two distinct rules on A1 must not both have priority=1.

- Basis for Expected Behavior:

  Each cfRule requires a unique priority. The native workbook and GUI capture establish two distinct predicates and fills; the observed result concerns serialized priorities, without a downstream appearance claim.

- Actual Behavior:

  The fixed-pin GUI saved two distinct conditional rules on A1: greater than 0 with pink fill and less than 20000 with green fill. Native XML contains both gnm:Condition entries. Fixed-pin ssconvert exported both to XLSX, but each cfRule has priority=1. Matched control: The native file and GUI screenshot establish two rules with distinct predicates and fills. A prior external XLSX control had unique priorities 1 and 2; the exported two-rule target does not.

- Affected Workflow and User Impact:

  Distinct conditional-format rules receive the same priority in the exported XLSX, leaving their ordering ambiguous in the saved file.

- Reproducibility:
  Consistently reproducible

### BUG-057: XLSX text conditional format can lose operator or search text

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state. Native begins-with operator18 and search text export beginsWith rule without operator/text while neighboring ordinary rules include operator. Bounded serialized text-rule omission.

- Steps to Reproduce:

  1. Create the text conditional-format rule in the GUI, export to XLSX, and inspect its cfRule operator, text and formula attributes alongside the ordinary-rule control.

- Expected Behavior:

  Export the begins-with Al conditional-format rule with its operator and text attributes as well as its formula.

- Basis for Expected Behavior:

  An XLSX text rule needs operator and text fields. The native rule contains Operator=18 and Expression0=Al; the neighboring ordinary cellIs rule supplies the same-export operator control. The result is limited to these missing serialized attributes.

- Actual Behavior:

  The fixed-pin GUI saved a begins-with Al conditional rule on D1:D2. Native XML has Condition Operator=18 and Expression0=Al. Fixed-pin XLSX export emitted cfRule type=beginsWith with LEFT(D1,2)=Al formula but omitted operator and text attributes. Matched control: D1=Alpha and D2=Beta provide matching and nonmatching cells. The same export emits an operator attribute on an adjacent ordinary cellIs rule, confirming the text-rule omission is specific to this rule branch.

- Affected Workflow and User Impact:

  The exported text conditional-format rule omits its operator and search-text attributes, so its saved rule does not fully describe the authored condition.

- Reproducibility:
  Consistently reproducible

### BUG-058: XLSX shared-string export omits whitespace-preservation markup

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a CSV input configured as described in the reproduction steps and observed input state. Actual shared-string round trip emits padded text without xml:space=preserve; fixed Gnumeric preserves the values. Positive is only missing preservation markup; actual stripping in Excel or another reader was not observed.

- Steps to Reproduce:

  1. Import the padded and unpadded XLSX strings, save in native format, export to XLSX, and inspect sharedStrings.xml for xml:space markup; compare the no-space row.

- Expected Behavior:

  Write xml:space="preserve" on shared-string text containing leading or trailing spaces.

- Basis for Expected Behavior:

  Boundary whitespace in XLSX shared strings requires xml:space preservation markup. The padded strings lack that attribute; all values survived Gnumeric reimport and CSV export, and stripping by Excel or another reader was not observed.

- Actual Behavior:

  Two '  label  ' cells map to sharedStrings.xml <t>  label  </t> without xml:space=preserve. Matched control: The 'label' control was emitted as an unchanged inline string and all three values survived Gnumeric reimport and CSV export.

- Affected Workflow and User Impact:

  The padded shared strings lack xml:space preservation markup in XLSX; Gnumeric reimport retained their spaces.

- Reproducibility:
  Consistently reproducible

### BUG-059: ODS merged range with empty corner can be lost

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use an ODS spreadsheet configured as described in the reproduction steps and observed input state. Both native imports retain A1:B2; exported empty-corner sheet loses spans while filled-corner control retains2x2. Original writer target is directly met.

- Steps to Reproduce:

  1. Import the two-sheet ODS with A1:B2 merges on EmptyCorner and FilledCorner, export it again, and compare spans in the two sheets.

- Expected Behavior:

  Preserve the A1:B2 merged range when exporting EmptyCorner to ODS, including its two-column and two-row spans even though A1 is empty.

- Basis for Expected Behavior:

  Both native-imported sheets retain A1:B2. The filled-corner control retains both spans after ODS export, establishing the same merge-preservation expectation for the empty-corner target.

- Actual Behavior:

  The fixed ssconvert 1.12.58 imported the controlled ODS workbook and its native output retained A1:B2 merges on both sheets. Re-exporting that native workbook to ODS replaced EmptyCorner with 128 repeated blank rows and no column/row span, losing its A1:B2 merge. Matched control: The same native import and ODS export retained table:number-columns-spanned=2 and table:number-rows-spanned=2 on FilledCorner, whose A1 contains 'control'. Both sheets' original ODS input carried the same A1:B2 merge; only the corner value differed.

- Affected Workflow and User Impact:

  ODS re-export drops the A1:B2 merge when its corner is empty, while the filled-corner control retains both spans.

- Reproducibility:
  Consistently reproducible

### BUG-060: ODS absolute multi-chart frame can shift position

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state. Native absolute graph offset100,60,400,300 is accepted. Multi-chart export uses0,0 while single-chart control uses100,60. The failure affects absolute multi-chart frame placement.

- Steps to Reproduce:

  1. Load the native absolute frame at x=100pt,y=60pt with two charts and export to ODS. Remove only the second chart for the control and compare frame coordinates.

- Expected Behavior:

  Preserve the absolute frame position x=100pt and y=60pt when exporting the two-chart frame to ODS, using the real absolute x/y base.

- Basis for Expected Behavior:

  Absolutely anchored frames require their actual x/y base on export. The fixed loader accepts the target anchor, and removing only the second chart yields the correctly positioned single-chart export.

- Actual Behavior:

  The pinned loader retained an absolute frame at x=100pt,y=60pt with width=400pt,height=300pt and two chart children. ODS export wrote both draw:frames at svg:x=0pt,svg:y=0pt with table:end-x=-25.25pt and table:end-y=3pt, shifting both frames away from the source position. Matched control: Removing only the second chart left the identical absolute anchor and dimensions. Its ODS export wrote svg:x=100pt,svg:y=60pt,width=400pt,height=300pt with no table:end-* coordinates. Both ZIP archives passed integrity checks.

- Affected Workflow and User Impact:

  The two-chart ODS export shifts both absolute frames from x=100pt,y=60pt to x=0pt,y=0pt; the one-chart control retains the source position.

- Reproducibility:
  Consistently reproducible

### BUG-061: ODS chart title can lose marked-up color or font size

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state. Marked title produces four NS style references absent from all exported definitions; plain title has none. Actual writer output establishes markup-style loss without requiring a renderer-specific appearance gate.

- Steps to Reproduce:

  1. Create the chart title with distinct color and font-size runs in Graph Guru, save natively and export to ODS. Compare title span-style references and definitions with a plain-title control.

- Expected Behavior:

  Define the NS-font-size20, NS-colour-dd3344, NS-font-size10 and NS-colour-1166cc styles referenced by the exported marked-up chart title.

- Basis for Expected Behavior:

  Referenced NS color and font-size span styles require definitions. The native marked title and GUI preview establish distinct runs; the plain-title control has no span-style references. This is a serialized-style defect without a renderer-specific appearance claim.

- Actual Behavior:

  The GUI preview displayed large red Big and smaller blue Small runs. The pinned ODS chart title retained the text but referenced NS-font-size20, NS-colour-dd3344, NS-font-size10 and NS-colour-1166cc; none was defined in the chart's automatic styles or styles.xml. Matched control: A matched title with markup disabled exported Big Small with no span-style references. Both ODS archives passed ZIP integrity checks. The missing definitions are specific to the marked title path.

- Affected Workflow and User Impact:

  ODS title spans reference four color and font-size styles that the export never defines.

- Reproducibility:
  Consistently reproducible

### BUG-062: ODS arrow marker viewBox can be malformed

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state. Accepted native oval arrow dimensions8,10 produce viewBox -8 -8 8 8 for path bounds requiring -8,-10,16,20; no-arrow control emits no marker. Serialized viewBox defect is reproduced.

- Steps to Reproduce:

  1. Export the native non-square oval arrow marker to ODS and compare its viewBox with the marker path bounds; use the no-arrow line as control.

- Expected Behavior:

  Serialize the oval marker viewBox as min-x, min-y, width and height covering its path: -8 -10 16 20 for the tested A=8, B=10 oval.

- Basis for Expected Behavior:

  An SVG viewBox specifies minimum coordinates followed by width and height. The accepted native oval and parsed path bounds establish the required -8 -10 16 20 rectangle; the matched no-arrow control emits no marker.

- Actual Behavior:

  The fixed-pin native loader retained EndArrowType=oval, A=8 and B=10. Its ODS draw:marker used svg:viewBox='-8 -8 8 8' for an oval path with x bounds -8..8 and y bounds -10..10; the viewBox should cover -8 -10 16 20, so it clips the marker. Matched control: The matched no-arrow native line was accepted and its ODS export had no draw:marker. The original GUI-authored kite line also exported a distinct marker, confirming the oval variant exercised the marker writer.

- Affected Workflow and User Impact:

  The exported oval marker viewBox does not cover its path bounds, so the saved marker geometry can clip the oval.

- Reproducibility:
  Consistently reproducible

### BUG-063: ODS center-across setting can widen real merge

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state. Native vertical A3:A5 merge plus center-across expands to4columnsx3rows with fake-span marker; alignment control remains1x3. Initial horizontal merge was nondiscriminating and is not the positive.

- Steps to Reproduce:

  1. Open the native workbook with the A3:A5 vertical merge and center-across A3:D3, export to ODS, and compare the merge spans with the general-alignment control.

- Expected Behavior:

  Preserve the real A3:A5 merge as one column by three rows on ODS export; center-across A3:D3 must not widen that existing merge with a fake span.

- Basis for Expected Behavior:

  The general-alignment control preserves the native A3:A5 merge as one column by three rows. The center-across setting must not widen that real merge with a fake span; the tested defect concerns the vertical merge.

- Actual Behavior:

  A fixed-pin GUI-created A1:B1 merge with A1:D1 center-across exported as a two-column ODS merge. Adding a native A3:A5 vertical merge and center-across A3:D3 produced an ODS VERTICAL cell with table:number-columns-spanned=4, table:number-rows-spanned=3, and gnm:columns-spanned-fake=true, widening the real one-column merge. Matched control: The same A3:A5 native vertical merge with general alignment across A3:D3 exported as one column by three rows. A separate C1:D1 center-across cell exported as a two-column fake span, confirming the feature operates without a merge.

- Affected Workflow and User Impact:

  ODS export widens the actual A3:A5 one-column merge to four columns when center-across is set; general alignment preserves the merge.

- Reproducibility:
  Consistently reproducible

### BUG-064: Absolute checkbox ODS export misorders forms and loses the object on reopen

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state. The accepted absolute checkbox becomes Missing Framed Sheet Object on export/reimport; the ordinary anchored checkbox remains SheetWidgetCheckbox. No unsupported object substitution is used. The absolute-checkbox export places table:shapes before office:forms. Other extension schema errors occur in both outputs, so they do not distinguish the target from its control.

- Steps to Reproduce:

  1. Export the GUI-authored absolute-anchor checkbox to ODS, validate office:forms and table:shapes order against ODF 1.2, then reimport it. Compare the ordinary-anchor checkbox control.

- Expected Behavior:

  Preserve the accepted absolute checkbox through ODS export and reimport, and place office:forms before table:shapes as required by the tested ODF 1.2 schema.

- Basis for Expected Behavior:

  The absolute-checkbox target loses its object on ODS reimport, and its office:forms placement after table:shapes fails ODF 1.2 validation. The ordinary-anchor control retains its checkbox and lacks that placement error. Other extension-schema errors appear in both outputs and do not establish this difference.

- Actual Behavior:

  Absolute checkbox lost; placeholder object appeared on reimport. Absolute form export: office:forms rejected after table:shapes at content.xml line 260. Matched control: Ordinary anchored checkbox reimported as SheetWidgetCheckbox; native absolute variant was accepted before ODS export. Ordinary form export: no office:forms/table:shapes placement error under the same schema validator.

- Affected Workflow and User Impact:

  ODS export places office:forms after table:shapes for the absolute checkbox, and reopening loses that checkbox; the ordinary-anchor control survives.

- Reproducibility:
  Consistently reproducible

### BUG-065: ODS power trendline loses the forced-intercept setting on round trip

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state. Power affine=FALSE survives native admission but is omitted from ODS and absent on reopened curve; linear forced-intercept control writes the fields and preserves FALSE. The target is the power curve described above.

- Steps to Reproduce:

  1. Save the GUI-created power trendline with forced intercept, export to ODS and reimport it. Compare affine and intercept settings with the affine-on power and affine-off linear controls.

- Expected Behavior:

  Preserve the tested power regression's affine=FALSE forced-intercept setting through ODS export and reimport.

- Basis for Expected Behavior:

  ODS should preserve affine and forced-intercept settings. The accepted native power target has affine=FALSE, while the linear affine-off control writes the corresponding fields and preserves FALSE on reimport. The result covers the tested power curve.

- Actual Behavior:

  The GUI power regression saved native affine=FALSE. Its fixed-pin ODS chart:regression-type=power style omitted gnm:regression-affine and loext:regression-force-intercept; reimported GogPowerRegCurve omitted the affine property. Matched control: The otherwise matching affine-on power control exported the same absent affine attributes. A linear affine-off control exported gnm:regression-affine=false, loext:regression-force-intercept=true, loext:regression-intercept-value=0, and reimported with affine=FALSE.

- Affected Workflow and User Impact:

  The power trendline loses its forced-intercept setting during ODS round trip; the tested linear control retains the corresponding setting.

- Reproducibility:
  Consistently reproducible

### BUG-066: ODS double border can have zero width

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use an ODS spreadsheet configured as described in the reproduction steps and observed input state. The same ODS input contains A1 double border and B1 solid border. Fixed-pin import yields native A1 Style=6 and B1 Style=1. Re-exported A1 has zero total border width despite positive component widths; B1 remains a solid border with width 0.035cm. The B1 result in the same files is the matched runtime control. A source patch is source context only.

- Steps to Reproduce:

  1. Import the described border-input.ods using fixed-pin ssconvert to native Gnumeric, then export the native workbook to ODS. Inspect all four A1 border widths and line-width components in content.xml, comparing them with adjacent single-border B1; the native workbook has Styles 6 and 1 respectively.

- Expected Behavior:

  Export the native double border with a nonzero overall width consistent with its three-point double-border style and positive line-width components.

- Basis for Expected Behavior:

  The native DOUBLE border has a three-point width. The same imported workbook retains native double Style=6 on A1 and single Style=1 on B1; B1 exports a positive solid width, while A1 has positive component widths but a zero overall double-border width.

- Actual Behavior:

  A controlled ODS with adjacent double-border A1 and single-border B1 was imported through fixed-pin ssconvert to native Gnumeric. Native A1 retained border Style=6 (double) on all four sides, and B1 retained Style=1 (single). Exporting that native workbook to ODS wrote fo:border-top/bottom/left/right='0.000cm double #000000' for A1, with positive style:border-line-width components. The zero outer width reproduces the writer claim. Matched control: The adjacent single-border B1 exported each side as '0.035cm solid #000000'. Both cells and styles survived the same import/export path, isolating the double-border zero-width output.

- Affected Workflow and User Impact:

  All four exported double-border edges have zero overall width despite positive component widths; the adjacent single-border control has nonzero width.

- Reproducibility:
  Consistently reproducible

### BUG-067: Paste redo prevents later undo from restoring comments

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use the GUI setup described in the reproduction steps. Viewed first Undo restoring comment indicator and second Undo losing it with Add Comment menu. The first-cycle restoration is a direct control for the redo-cycle defect.

- Steps to Reproduce:

  1. Paste over the commented B2, Undo, Redo, and Undo again; inspect the comment indicator and Add Comment menu state after each step.

- Expected Behavior:

  After paste, Undo, Redo and Undo again, restore B2's original comment as well as its original cell contents, as the first Undo does.

- Basis for Expected Behavior:

  The first Undo in the same paste sequence restores B2's original comment. Undo after Redo should restore that same original comment.

- Actual Behavior:

  B2's red comment indicator was present initially, absent after paste, and restored by the first Ctrl+Z. Ctrl+Shift+Z repasted text and cleared the indicator. A second Ctrl+Z restored blank B2 but not the comment; B2's context menu then offered Add Comment. Matched control: The first undo in the same sequence restored the comment, confirming that the original paste undo path could restore it before the redo cycle.

- Affected Workflow and User Impact:

  After Paste, Undo, Redo and Undo, B2 regains its cell contents but loses its original comment.

- Reproducibility:
  Consistently reproducible

### BUG-068: Search and Replace undo restores a rounded numeric value

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state. Viewed formula bar full precision before and1.23 after Undo; saved native numeric1.23 independently confirms loss. Numeric target completed; date/time variant remains outside this bounded positive.

- Steps to Reproduce:

  1. Open the native workbook, use GUI Search and Replace on A1, Undo, save, and compare its native numeric value with the pre-replacement value.

- Expected Behavior:

  Undo Search and Replace by restoring A1's exact original numeric value 1.23456789012345, even though its cell format displays 1.23.

- Basis for Expected Behavior:

  Undo should restore the exact old numeric value rather than its displayed text. Before replacement, the formula bar and native reserialization preserve 1.23456789012345; after Undo, the saved value is only 1.23. The result covers numeric precision.

- Actual Behavior:

  Search & Replace changed A1 to 9.00; one Undo restored the displayed 1.23, but the formula bar showed only 1.23. After saving, the fixed-pin native file contained numeric A1=1.23, proving loss of the original hidden digits. Matched control: Before replacement, the same selected A1 displayed 1.23 while the formula bar and fixed-pin native reserialization contained 1.23456789012345.

- Affected Workflow and User Impact:

  Undo after Search and Replace restores only the displayed 1.23, permanently losing the hidden digits of 1.23456789012345 in the saved cell.

- Reproducibility:
  Consistently reproducible

### BUG-069: Undo of object deletion restores wrong stacking order

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state. Viewed blue-over-red before and red-over-blue after delete/Undo; native object order reverses. Both objects remain, so this is stacking-order restoration.

- Steps to Reproduce:

  1. Delete the red drawing object in the GUI and Undo; compare its overlap with the blue object and saved native stack order against the original.

- Expected Behavior:

  Undo deletion by restoring the red object to its original stacking position behind the blue object, preserving the original overlap.

- Basis for Expected Behavior:

  Undo should return deleted objects to their prior stack positions. The baseline shows blue covering red; both objects remain after Undo, but their native order and visible overlap reverse, isolating stacking-order restoration.

- Actual Behavior:

  In the fixed-pin GUI, blue covered red in the overlapping C2:D4 area. Deleting the red object left only blue. Undo restored red in front of blue, visibly reversing the overlap. The saved native object order changed from red, blue to blue, red. Matched control: The two-object baseline showed blue in front of red at the shared area, with the red rectangle still visible to the left. After Undo, both objects remained but red covered blue over the shared area.

- Affected Workflow and User Impact:

  Undo restores the deleted red object in front of blue instead of behind it, reversing the chart-object overlap.

- Reproducibility:
  Consistently reproducible

### BUG-070: Document property edits fail to mark workbook modified

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state. Viewed property value retained in dialog while title lacks modified marker, contrasting another edited workbook's asterisk. Saved baseline lacks the new creator marker. The missing dirty-state signal leaves the property change unsaved.

- Steps to Reproduce:

  1. Save Book4, set Document Properties > Description > Author to OFF032-QA-Author, close the dialog, and compare the title marker and saved metadata with a cell-edit control.

- Expected Behavior:

  Changing the saved workbook's Author property must mark the workbook modified so the unsaved metadata change is signaled.

- Basis for Expected Behavior:

  Document-property edits should mark the workbook modified. The new Author value remains in the dialog while Book4 lacks a modified marker; the separate cell-edited Book3 shows the marker. The observation concerns dirty-state signaling.

- Actual Behavior:

  In the fixed-pin GUI, Book4.gnumeric was saved with no modified marker. Setting Document Properties > Description > Author to OFF032-QA-Author and closing the dialog left its title without a modified marker. Reopening the properties dialog in the same session showed the new value, while the saved native workbook XML still had no dc:creator or that marker. The metadata remained unsaved without a dirty-state signal. Matched control: The same desktop showed the separate Book3.gnumeric title with a modified marker after ordinary cell changes, while Book4.gnumeric had none after its property change. Book4's saved native file contains the baseline metadata and no new Author value.

- Affected Workflow and User Impact:

  An Author metadata edit leaves the workbook title unmarked and the saved file unchanged.

- Reproducibility:
  Consistently reproducible

### BUG-071: Sort redo leaves dependent formulas stale

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use the GUI setup described in the reproduction steps. Viewed A2=1,C2 formula=A2*10 displaying20, then10 after F9; the saved native trace binds repeated sort/undo/redo and recalculation. First redo capture was correct, so preserve timing limitation.

- Steps to Reproduce:

  1. Use the described sort/Undo/Redo sequence on A2 with B2 and C2 dependent formulas; select C2, inspect values, then press F9 as control.

- Expected Behavior:

  After the repeated sort/Undo/Redo sequence, recalculate dependent formulas automatically so C2=A2*10 displays 10 when A2 is 1, without requiring F9.

- Basis for Expected Behavior:

  Sort Redo should recalculate dependent formulas. In the repeated sequence, C2=A2*10 displays 20 with A2=1 and changes to 10 after F9. The defect occurs in that repeated sequence after later cell selection; the first immediate Redo displayed the correct value.

- Actual Behavior:

  After the repeated sort/undo/redo sequence and selecting C2, A2 was 1 but B2 and C2 displayed 20. The formula bar showed C2 =A2*10. F9 changed B2 and C2 to 10. The first immediate redo capture had displayed the correct value, so the observed delay is specific to this repeated sequence and later cell selection. Matched control: The pre-sort sheet showed A2=2 with dependent values 20; after F9, A2=1 with dependent values 10. The initial redo screenshot showed 10 before the later stale display, limiting the timing claim.

- Affected Workflow and User Impact:

  Redoing the sort leaves formulas dependent on the sorted cells stale until recalculation.

- Reproducibility:
  Consistently reproducible

### BUG-072: Undo of cell merge deletes the corner comment

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use the GUI setup described in the reproduction steps. Viewed missing comment after merge Undo and Add Comment menu, versus re-added comment control with Edit/Remove Comment. Actual source target completed.

- Steps to Reproduce:

  1. Add a comment to B2, select B2:C3 and merge the range, then press Ctrl+Z. Inspect B2's comment indicator and single-cell context menu; add a fresh comment to B2 and compare the indicator and Edit Comment / Remove 1 Comment menu state.

- Expected Behavior:

  Undo the B2:C3 merge while preserving the original comment on merge-corner B2.

- Basis for Expected Behavior:

  Undo of the merge should restore B2's corner comment. B2 has its comment before and during merge; after Undo the indicator is absent and the menu offers Add Comment, whereas re-adding a comment restores the indicator and Edit/Remove Comment controls.

- Actual Behavior:

  The comment indicator was present before and during merge. After Ctrl+Z, B2's red comment indicator disappeared and its single-cell context menu offered Add Comment instead of Edit Comment. Matched control: Adding a fresh comment to the now unmerged B2 immediately restored its red indicator and changed the context menu to Edit Comment / Remove 1 Comment, confirming the menu distinguishes a present comment.

- Affected Workflow and User Impact:

  Undoing the tested cell merge deletes the corner-cell comment instead of restoring the original cell state.

- Reproducibility:
  Consistently reproducible

### BUG-073: List widget dialog silently clears mistyped link

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use the GUI setup described in the reproduction steps. Viewed valid Link=$B$1 before and blank Link after accepted B1z typo while Content remains. Actual dialog target/control support silent link clearing.

- Steps to Reproduce:

  1. Open Properties for the list widget over E1:F4 with Content=A3:A8 and Link=B1. Confirm the valid link, replace it with B1z, accept, and reopen Properties to inspect Link.

- Expected Behavior:

  Reject the invalid B1z Link entry with a visible error and keep the dialog open without silently clearing the existing valid B1 link.

- Basis for Expected Behavior:

  An invalid Link reference should produce an error in the List dialog. The valid control has Link=$B$1 and Content=$A$3:$A$8; accepting B1z silently clears only Link, establishing the bounded link-validation failure.

- Actual Behavior:

  The invalid B1z entry was accepted without a visible error. Reopened Properties showed an empty Link field; the previously configured Content=$A$3:$A$8 remained and the list options stayed visible. Matched control: Before the typo, reopened Properties showed Link=$B$1 and Content=$A$3:$A$8, and the list displayed red, blue, and green from the source range.

- Affected Workflow and User Impact:

  The list-widget dialog accepts a mistyped link but silently clears its Link field instead of reporting the invalid reference.

- Reproducibility:
  Consistently reproducible

### BUG-074: Search and Replace overwrites protected locked cells

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state. Viewed both cells changed by replacement, then locked A1 resisting direct input and unlocked B1 accepting open-control. Active protection is discriminated, so bypass is reproduced.

- Steps to Reproduce:

  1. On the protected workbook, use GUI Search and Replace on locked A1 and unlocked B1, then compare with direct-edit permission and Undo controls.

- Expected Behavior:

  Search and Replace must leave locked A1 unchanged on the protected sheet while allowing replacement in unlocked B1, and report skipped protected matches.

- Basis for Expected Behavior:

  Search and Replace should respect locked cells on a protected sheet. Direct typing leaves A1 unchanged but edits B1, proving protection is active in the same workbook where Search and Replace changes both cells.

- Actual Behavior:

  Search & Replace of 'target' with 'changed' on the Protected=1 sheet changed both locked A1 and unlocked B1; the title gained an unsaved marker. Matched control: Undo restored both cells to 'target'. Direct typing into locked A1 left it unchanged; direct typing into unlocked B1 changed it to 'open-control'. Thus the replacement bypassed an active lock on A1.

- Affected Workflow and User Impact:

  Search and Replace changes locked cells on a protected sheet even though direct edits to those cells are blocked.

- Reproducibility:
  Consistently reproducible

### BUG-075: MPS equality RANGES second constraint loses its own row

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use an MPS model configured as described in the reproduction steps and observed input state. Independently parsed native EQ/RANGES constraints both E10/G10 and only limit7; MIN/LE control has separate E10/G10,E11/G11 with limits3/5. The observation concerns the imported native result.

- Steps to Reproduce:

  1. Import the MPS EQ RANGES input with lower 5 and upper 7; compare its solver rows with the valid MIN/LE RANGES control.

- Expected Behavior:

  Import the EQ RANGES lower and upper bounds as separate solver rows, retaining both limits 5 and 7 rather than binding both constraints to E10/G10.

- Basis for Expected Behavior:

  The second EQ RANGES constraint requires its own row. The imported target retains only upper limit 7 on the shared row, while the valid MIN/LE RANGES control has separate E10/G10 and E11/G11 constraints.

- Actual Behavior:

  In the recorded fixed-pin ssconvert execution, an EQ row with RANGES 2 imported with two solver constraints both bound to E10/G10, while the worksheet contained only the upper limit 7 at G10. The lower limit 5 had no separate row. This is a supported-interface observation, not a GUI claim. Matched control: A valid MIN/LE RANGES control imported with separate E10/G10 and E11/G11 constraints and limits 3 and 5; the missing second row is specific to the EQ target path.

- Affected Workflow and User Impact:

  The second equality RANGES constraint does not get its own row in the imported MPS, losing one of the tested bounds.

- Reproducibility:
  Consistently reproducible

### BUG-076: Duplicate MPS ROWS section causes ssconvert to exit with a segmentation fault

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use an MPS model configured as described in the reproduction steps and observed input state. Importing duplicate ROWS exits 139 with a segmentation fault; the valid control exits 0.

- Steps to Reproduce:

  1. Import the test MPS with a duplicate ROWS section through fixed ssconvert; compare its exit and diagnostics with the valid MIN/LE RANGES control. The crash frame remains unknown.

- Expected Behavior:

  Reject the duplicate ROWS section with a handled format error instead of terminating with a segmentation fault.

- Basis for Expected Behavior:

  Duplicate ROWS sections should be rejected as invalid MPS input. The target exits 139 with a segmentation fault and the valid control exits 0.

- Actual Behavior:

  In the recorded fixed-pin ssconvert execution, importing the locally created MPS with a duplicate ROWS section exited 139 (segmentation fault), instead of returning a handled format error. The run also emitted configuration assertions, so the exact crash frame is not proven. Matched control: The valid MIN/LE RANGES MPS control completed conversion with exit 0 using the same fixed ssconvert binary. This bounds the observed failure to the duplicate-section input path, without proving the precise internal NULL-row mechanism.

- Affected Workflow and User Impact:

  Importing an MPS with a duplicate ROWS section exits with a segmentation fault, while the valid control imports; the internal crash frame is unknown.

- Reproducibility:
  Consistently reproducible

### BUG-077: MPS OBJSENSE MAX is treated as minimization

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use an MPS model configured as described in the reproduction steps and observed input state. MPS MAX target imports native ProblemType0 matching MIN control, as original source qualification defines minimization. No solver run or optimization outcome claimed.

- Steps to Reproduce:

  1. Import the MPS OBJSENSE MAX input and inspect native ProblemType against the otherwise valid MIN control; do not infer a solved optimum.

- Expected Behavior:

  Importing OBJSENSE MAX preserves the model's maximization direction, while the MIN control remains minimization. This expectation concerns the imported model setting, not a solved optimum.

- Basis for Expected Behavior:

  OBJSENSE MAX declares a maximization objective. The MAX and MIN fixtures isolate the declared objective direction. The expected result is limited to the native model setting; no solver run or optimization result is claimed.

- Actual Behavior:

  In the recorded fixed-pin ssconvert execution, the target MPS declared OBJSENSE MAX, but the imported native solver recorded ProblemType=0 (minimize). The target was not solved; the proven observation is the imported model setting. Matched control: The otherwise valid MIN control also recorded ProblemType=0. The MAX input token did not change the imported solver direction.

- Affected Workflow and User Impact:

  The imported MPS maximization setting is treated as minimization, changing the optimization objective.

- Reproducibility:
  Consistently reproducible

### BUG-078: Oleo precision format loses decimal point

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use an Oleo worksheet configured as described in the reproduction steps and observed input state. Parsed Oleo GF2 input and native Format000 versus GF0 Format0 while numeric value1.25 remains. This is loss of decimal-point format, not numeric-value corruption.

- Steps to Reproduce:

  1. Import Oleo A1=1.25 with GF2 and B1=1.25 with GF0; compare native formats and CSV values.

- Expected Behavior:

  The Oleo GF2 precision imports as a two-decimal format such as 0.00, preserving the decimal point; the GF0 control retains its zero-decimal format and both numeric values remain 1.25.

- Basis for Expected Behavior:

  GF2 should retain its decimal-point format as '0.00', distinct from GF0's '000'. The GF2/GF0 fixture and preserved 1.25 values isolate the imported number-format defect.

- Actual Behavior:

  The fixed ssconvert 1.12.58 imported A1=1.25 with Oleo GF2 precision as native Format=000, omitting the decimal point that the two-decimal input requests. Matched control: The adjacent B1=1.25 with Oleo GF0 precision imported as native Format=0. Both values survived in CSV as 1.25, isolating the formatting defect from numeric parsing.

- Affected Workflow and User Impact:

  Importing the tested Oleo precision format drops its decimal point, changing the displayed number format.

- Reproducibility:
  Consistently reproducible

### BUG-079: Oleo formula string containing semicolon is truncated

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use an Oleo worksheet configured as described in the reproduction steps and observed input state. Semicolon-containing Oleo string formula produces no C1, while semicolon-free D1 retains formula and leftright output. Bounded importer field-parsing target.

- Steps to Reproduce:

  1. Import Oleo C1 formula E"left;right" and adjacent D1 E"leftright"; compare native expressions and CSV fields.

- Expected Behavior:

  The quoted Oleo formula E"left;right" imports intact and yields left;right in C1, just as the semicolon-free control imports intact into D1.

- Basis for Expected Behavior:

  A semicolon enclosed by the formula's string quotes must remain part of that string. The adjacent E"leftright" control isolates the quoted-semicolon parsing case.

- Actual Behavior:

  The fixed importer produced no C1 cell or formula for E"left;right"; the resulting CSV has an empty third field. The quoted semicolon split the formula before its valid trailing text. Matched control: The adjacent D1 Oleo formula E"leftright" imported as a native expression and exported the text leftright to CSV.

- Affected Workflow and User Impact:

  The Oleo importer loses the C1 formula and value when its quoted string contains a semicolon; the adjacent formula without a semicolon imports.

- Reproducibility:
  Consistently reproducible

### BUG-080: Unknown Oleo C-line field discards subsequent fields

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use an Oleo worksheet configured as described in the reproduction steps and observed input state. Unknown Zignored before K99 removes E1 while ordinary F1 remains99. Same-row subsequent-field loss observed in actual native/CSV outputs.

- Steps to Reproduce:

  1. Import Oleo C;c5;r1;Zignored;K99 and adjacent C;c6;r1;K99; compare E1 and F1 after native and CSV conversion.

- Expected Behavior:

  The importer skips the unknown Zignored field and still imports the following K99 value into E1, matching the numeric 99 in the F1 control.

- Basis for Expected Behavior:

  An unknown C-line field should leave subsequent valid fields available for import. The target and control differ only by Zignored before K99, so the valid trailing numeric field should survive.

- Actual Behavior:

  The fixed importer produced no E1 cell for C;c5;r1;Zignored;K99; the resulting CSV has an empty fifth field. Matched control: The adjacent F1 line C;c6;r1;K99 imported a numeric 99 cell and exported 99 to CSV; the only added target field before K99 was Zignored.

- Affected Workflow and User Impact:

  An unknown Oleo C-line field prevents the later K99 value on that line from being imported; the numeric control retains 99.

- Reproducibility:
  Consistently reproducible

### BUG-081: XLSX gradient cell fill is flattened to a solid color on import

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use an XLSX spreadsheet configured as described in the reproduction steps and observed input state. Input gradient target becomes native solid blue Shade1 while solid-red control stays red. The observed result is imported fill flattening, not a separate GUI renderer claim.

- Steps to Reproduce:

  1. Import the gradient-fill XLSX using ssconvert and inspect the resulting native cell style against the source gradient.

- Expected Behavior:

  Importing A1 preserves its red-to-blue gradient definition instead of reducing it to a solid fill, while the B1 solid-red control remains solid red.

- Basis for Expected Behavior:

  The source fixture explicitly encodes distinct red and blue gradient stops, whereas B1 has a solid red fill. The native import stores A1 as a solid color, losing that gradient definition. The result concerns native style serialization; it makes no separate GUI-rendering claim.

- Actual Behavior:

  A1 imported successfully but native style stores Shade=1 and Back=0:0:FFFF (solid blue), with no gradient geometry. The source A1 has distinct red and blue OOXML gradient stops. This is a supported-interface import/style observation, not a separate GUI visual claim. Matched control: B1's source solid red fill imported as native Shade=1 and Back=FFFF:0:0, so the control fill survived normally.

- Affected Workflow and User Impact:

  Importing the XLSX gradient flattens its cell fill to a solid color, losing the authored gradient.

- Reproducibility:
  Consistently reproducible

### BUG-082: Spanish Print menu label reads Omprimir

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use the GUI setup described in the reproduction steps. Viewed Archivo>Omprimir and the corresponding working Print dialog, with other Spanish labels intact. Exact locale process is qualified; no print job was needed.

- Steps to Reproduce:

  1. Launch the fixed GUI with LANGUAGE=es and LC_ALL=C.UTF-8; inspect Archivo > Print and use Ctrl+P to confirm the working command.

- Expected Behavior:

  With LANGUAGE=es, the Archivo menu labels the Print command Imprimir.

- Basis for Expected Behavior:

  The Spanish Print label should read Imprimir, but the menu shows Omprimir. The working Ctrl+P dialog identifies the affected command, while other Spanish menu labels and the English Print label provide controls. The defect is the Spanish label.

- Actual Behavior:

  A separate fixed-pin Gnumeric desktop process launched with LANGUAGE=es and LC_ALL=C.UTF-8 displayed Archivo > Omprimir for the Print action. The same process's Ctrl+P opened the Print dialog, confirming the label belongs to the working print command. Matched control: The same Archivo menu translated other commands normally, including Guardar and Guardar como; the independent Print dialog opened from Ctrl+P. The earlier English process showed File > Print, so the defect is limited to Spanish translation.

- Affected Workflow and User Impact:

  The Spanish Print command appears as Omprimir in the tested menu, making that command label incorrect.

- Reproducibility:
  Consistently reproducible

### BUG-083: Duplicating sheet can lose frozen-pane state

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state. Viewed duplicated sheet lacking frozen boundaries and independently parsed original FreezePanes versus duplicate noFreezePanes. Duplicate CONTROL cell confirms actual sheet duplication.

- Steps to Reproduce:

  1. Duplicate the sheet from its GUI tab, compare original and copy visually, save natively, and inspect both FreezePanes settings.

- Expected Behavior:

  Duplicating Sheet1 preserves its freeze boundary at B2 in Sheet1(2), including the frozen first row and first column.

- Basis for Expected Behavior:

  Duplicating a sheet should preserve its freeze state. The original sheet retains its B2 freeze boundary and the duplicate receives the CONTROL cell, establishing that the sheet content was copied while its freeze state was lost.

- Actual Behavior:

  The new Sheet1(2) showed no frozen row/column boundaries. After the fixed-pin GUI saved the workbook, Sheet1(2) serialized SheetLayout TopLeft=A1 without FreezePanes. Matched control: The original Sheet1 visibly retained the B2 freeze boundaries and serialized SheetLayout TopLeft=B2 with FreezePanes FrozenTopLeft=A1, UnfrozenTopLeft=B2 in the same saved file. Sheet1(2) copied the CONTROL cell, confirming that sheet duplication itself occurred.

- Affected Workflow and User Impact:

  Duplicating the sheet loses its frozen-pane setting in the copy, even though the original retains it.

- Reproducibility:
  Consistently reproducible

### BUG-084: Scrollbars remain compressed after deleting the farthest used cell

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use the GUI setup described in the reproduction steps. Actual distant AZ100 clear and return to A1 retain the compressed scrollbar; new and far-cell-present screenshots provide state controls.

- Steps to Reproduce:

  1. Populate A1, B1, and AZ100, return to the origin, delete AZ100, and compare both scrollbar thumb lengths with the initial empty sheet.

- Expected Behavior:

  The scrollbar thumbs expand to reflect the reduced used area.

- Basis for Expected Behavior:

  AZ100 is blank after deletion, so the used-area extent should shrink. The initial empty-workbook control has longer scrollbar thumbs than the populated state.

- Actual Behavior:

  At the top-left after AZ100 was deleted, the horizontal thumb still ended around x=597 (starting x=182), and the vertical thumb still ended around y=425 (starting y=258), matching their compressed lengths while AZ100 was populated. Re-selecting AZ100 showed a blank cell and formula entry. Matched control: The new empty workbook initially had a horizontal thumb spanning about x=182..1545 and a vertical thumb spanning about y=258..815. Populating AZ100 compressed both thumbs as expected; clearing it did not expand them.

- Affected Workflow and User Impact:

  Deleting AZ100 leaves both scrollbar thumbs at their compressed lengths, obscuring the reduced used area.

- Reproducibility:
  Consistently reproducible

### BUG-085: Frozen-pane navigation leaves unfrozen rows out of view

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. The target uses Gnumeric on Ubuntu 22.04.5 with Xvfb. Use a 50-row CSV input for the freeze, scroll, and unfreeze sequence.

- Steps to Reproduce:

  1. With 50 numbered rows at 100% zoom, freeze below row 3, select A50, press Page Up twice, and compare the lower pane after unfreezing.
  2. Freeze row 1, Page Down to A242, then Ctrl+Home; compare the lower-pane origin with a subsequent Down key.

- Expected Behavior:

  Frozen rows 1:3 are followed by row 4 at the top page. Ctrl+Home brings the scrollable viewport back to the first rows.

- Basis for Expected Behavior:

  Rows 1:3 are frozen, leaving row 4 as the first scrollable row at the origin. Unfreezing restores the continuous rows 1..35 in the same workbook.

- Actual Behavior:

  After A50 the frozen rows 1..3 were followed by row 19. The first Page Up selected A19; the second selected A1 but the viewport still showed rows 1..3 followed by row 19 after settling, omitting rows 4..18. Unfreezing restored continuous rows 1..35. Target reproduced in this bounded state; older nonreproducing capture lacked a verified scrolled starting position. With row 1 frozen, Page Down moved the selection to A242 while the visible lower pane began at row 213. Ctrl+Home selected A1 but left row 213 as the first visible unfrozen row, so row 2 remained off-screen. Matched control: After unfreezing, screenshot 0068-unfrozen-control.png shows continuous rows1..35; before/after fresh screenshots verify actual freeze boundary and scrolled starting state. Pressing Down after Ctrl+Home selected A2 and returned the lower pane to row 2. Before freezing, A2 was visible directly under row 1.

- Affected Workflow and User Impact:

  After navigation with frozen rows, the viewport omits unfrozen rows 4..18 even when the selection returns to A1.

- Reproducibility:
  Consistently reproducible

### BUG-086: Zoom box shows 50 percent while the sheet remains at 100 percent

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use the GUI setup described in the reproduction steps. Typed zoom50 followed by focus-out leaves 100% grid geometry; dropdown/Enter controls change the actual geometry. The text-only value is not itself proof of zoom.

- Steps to Reproduce:

  1. Type 50 in the zoom field and click the sheet; compare column width with Enter and dropdown 50% controls.

- Expected Behavior:

  The indicator reflects actual zoom, whether focus loss commits or cancels.

- Basis for Expected Behavior:

  Entering 50 with Enter or choosing 50% from the dropdown narrows column A from about 81 to 41 pixels. Clicking away after typing 50 leaves the width at about 81 pixels.

- Actual Behavior:

  After typing 50 and clicking the sheet, the zoom field retained 50 while column A remained about 81 pixels wide, the same as its 100% baseline. The displayed sheet did not zoom. Matched control: Choosing 50% from the dropdown or pressing Enter in the typed field changed column A to about 41 pixels and displayed 50% in the field; returning to 100% restored about 81 pixels.

- Affected Workflow and User Impact:

  Typing 50 and leaving the zoom field makes it display 50 while the sheet remains at 100%, so the shown setting disagrees with the view.

- Reproducibility:
  Consistently reproducible

### BUG-087: XLS validation list import drops all but the first choice

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use an XLS spreadsheet configured as described in the reproduction steps and observed input state. Independently probed BIFF8 source contains Alpha/Beta/Gamma versus single-Alpha control; imported native Validation contains only Alpha and the GUI list confirms truncation.

- Steps to Reproduce:

  1. Import the BIFF8 workbook with the three-choice validation list using ssconvert, open it in Gnumeric, and inspect the dropdown beside the one-choice control.

- Expected Behavior:

  All three choices appear and are accepted.

- Basis for Expected Behavior:

  The saved XLS contains the list Alpha, Beta, Gamma, while its one-choice control contains only Alpha. The import should retain all source choices in A1.

- Actual Behavior:

  The fixed-pin importer opened an XLS whose A1 dropdown source contained Alpha, Beta, Gamma and whose B1 control contained Alpha only. Its native serialization gave both cells GNM_VALIDATION_TYPE_IN_LIST with Expression0='Alpha'. In the fixed-pin GUI, opening A1's dropdown displayed only Alpha. Beta and Gamma were lost on import. Matched control: LibreOffice reopened the exact saved XLS and reported A1 list formula "Alpha";"Beta";"Gamma", B1 formula "Alpha", ShowList=1 and IgnoreBlankCells=true for both. The single-choice B1 imported as Alpha, confirming the same validation route could retain a one-item list.

- Affected Workflow and User Impact:

  The imported XLS validation dropdown offers only Alpha, losing Beta and Gamma from the three-choice source.

- Reproducibility:
  Consistently reproducible

### BUG-088: Inserted cells use application font instead of sheet font

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use the GUI setup described in the reproduction steps. Set the sheet font through Format Cells and use the insert-cells operation. B2 and untouched E2 change from Serif12 to Sans10; moved B4 retains Serif12; Undo/Redo establishes the transition.

- Steps to Reproduce:

  1. Apply Serif 12 sheet-wide, insert B2:C3 with shift-down, and inspect blank B2 and untouched E2 before, after, and after Undo/Redo.

- Expected Behavior:

  Newly inserted cells and untouched E2 retain the sheet-wide Serif 12 formatting.

- Basis for Expected Behavior:

  The sheet-wide setting and pre-insertion B2/E2 controls show Serif 12. Undo restores it; the inserted state changes both cells to Sans 10.

- Actual Behavior:

  After inserting B2:C3 with shift-down, new empty B2 showed Sans 10 instead of the sheet's Serif 12. Undo restored B2 to Serif 12; Redo returned it to Sans 10. The moved B4 text retained Serif 12. Untouched E2 also switched to Sans 10 on insertion, so the formatting impact extends beyond the new block. Matched control: Before insertion and after Undo, both blank B2 and untouched E2 showed Serif 12 under the sheet-wide Format Cells setting. After insertion and after Redo, both showed Sans 10. The first toolbar-only setup lacked this baseline and was not scored.

- Affected Workflow and User Impact:

  Inserting cells changes new B2 and untouched E2 from the sheet-wide Serif 12 to Sans 10; Undo restores the formatting.

- Reproducibility:
  Consistently reproducible

### BUG-089: Auto-fit row height hides the second line of a merged cell

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use the GUI setup described in the reproduction steps. Double-click autofit collapses the merged two-line cell to one line; manual enlargement reveals the second line and the unmerged control autofits. The observation is bounded to this actual merged-cell fixture.

- Steps to Reproduce:

  1. Auto-size the row holding merged two-line A1:B1 text, then compare a manually enlarged row and an unmerged two-line A2 control.

- Expected Behavior:

  The auto-fit row shows both lines.

- Basis for Expected Behavior:

  The merged A1:B1 contains two lines, revealed by manual enlargement. The unmerged two-line A2 control expands on auto-fit, establishing the required height for visible content.

- Actual Behavior:

  The merged A1:B1 row stayed at one-line height after both auto-fit paths, displaying only 'first line'. Manually enlarging row 1 revealed 'second line' below it. Matched control: The unmerged A2 control, containing 'third line' and 'fourth line', expanded from one-line height after double-clicking its row boundary and displayed both lines.

- Affected Workflow and User Impact:

  Auto-fit leaves the merged A1:B1 row one line tall, hiding its second line until the row is enlarged manually.

- Reproducibility:
  Consistently reproducible

### BUG-090: Top alignment cannot be applied to mixed-alignment cell selection

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a CSV input configured as described in the reproduction steps and observed input state. Mixed vertical-alignment selection and toolbar Top action were exercised; A2 remains bottom-aligned while single-cell Top control works.

- Steps to Reproduce:

  1. Give A1 top and A2 bottom alignment in 80-pixel rows, select A1:A2 and click Top alignment; compare the single-cell Top control.

- Expected Behavior:

  Both A1 and A2 become top-aligned.

- Basis for Expected Behavior:

  The selected A1:A2 range includes a bottom-aligned A2. Applying Top to A1 alone works, so the same action should set the requested alignment on both selected cells.

- Actual Behavior:

  With multiline A1 top-aligned and A2 bottom-aligned in 80-pixel rows, selecting A1:A2 and applying the toolbar Top vertical-alignment action left A2's text against the bottom of row 2. The mixed-selection command did not set both cells to Top. Matched control: Applying the same Top action to A1 alone moved its two text lines to the top of row 1; the mixed-selection before/after images retain A2's bottom placement.

- Affected Workflow and User Impact:

  Applying Top alignment to mixed A1:A2 leaves A2 bottom-aligned, so the selected cells do not receive the requested alignment.

- Reproducibility:
  Consistently reproducible

### BUG-091: CSV launch omits data-loss warning for oversized sheet

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a CSV input configured as described in the reproduction steps and observed input state. A nonempty 16385-column CSV drops the beyond-XFD sentinel on command-line GUI launch without the GUI File/Open warning; at-limit16384 control retains its sentinel.

- Steps to Reproduce:

  1. Prepare the 16,384-column control and 16,385-column target CSV, inspect their native imports, then compare opening the oversized target by command line and File > Open.

- Expected Behavior:

  Both GUI routes warn clearly when data outside sheet limits is dropped.

- Basis for Expected Behavior:

  The 16,385th CSV column lies beyond XFD and is absent after import. File > Open warns about this loss for the same target, while the command-line route does not.

- Actual Behavior:

  The 16,385-column CSV's final SENTINEL lies beyond XFD. Fixed-pin native import retained x at XFD and no SENTINEL, confirming loss. Launching Gnumeric with this CSV as the command-line argument displayed the sheet without a data-loss warning. Matched control: The 16,384-column control imported SENTINEL at XFD. Opening the same 16,385-column target through the fixed-pin GUI File > Open path displayed the exact warning 'Some data did not fit on the sheet and was dropped.' The first sparse CSV variant was discarded because its in-range sentinel was also missing and did not satisfy the control.

- Affected Workflow and User Impact:

  Opening the oversized CSV from the command line drops its out-of-range SENTINEL without the warning shown by File > Open.

- Reproducibility:
  Consistently reproducible

### BUG-092: Backspace deletes selected combo box instead of newly typed cell text

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use the GUI setup described in the reproduction steps. Before Backspace, uncommitted w and selected combo handles coexist; Backspace removes the widget while w remains. Unselected-cell control deletes w normally.

- Steps to Reproduce:

  1. Populate A3:A8, add a combo box over C1 with Link=B1 and Content=A3:A8, select C1 and the widget, type w without committing, then press Backspace. Repeat in D1 without a selected widget.

- Expected Behavior:

  The w is removed from the active cell and the combo box remains.

- Basis for Expected Behavior:

  C1 is editing an uncommitted w when Backspace is pressed. In the no-widget D1 control, Backspace removes that text; it should not delete the selected combo box.

- Actual Behavior:

  Immediately before Backspace, C1 was editing w with the combo-box selection handles visible. Backspace removed the combo box while w remained in C1 and the formula bar. The widget's deletion, rather than the text deletion, reproduces the target. Matched control: In D1 without a selected widget, the same uncommitted w disappeared from both the cell and formula bar after Backspace.

- Affected Workflow and User Impact:

  Backspace removes the selected combo box while the newly typed w remains in C1; the no-widget control removes the text.

- Reproducibility:
  Consistently reproducible

### BUG-093: Cell border result depends on dialog setting order

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state. Two equal 2x2 ranges receive the same border/color choices in reversed order; persisted A1 top/left black versus D1 orange proves color order dependence.

- Steps to Reproduce:

  1. Apply outer borders then orange color to A1:B2 in Format Cells. Reverse that setting order for D1:E2, then compare GUI borders and saved native colors.

- Expected Behavior:

  Both ranges receive the same requested orange outer borders regardless of whether the border sides or color are selected first.

- Basis for Expected Behavior:

  Both ranges use the same orange swatch and outer-border preset. Their saved colors differ only with the order of setting sides and color.

- Actual Behavior:

  The selected orange swatch and outer-border preset were the same for both ranges, but the saved native workbook gave A1's top and left edges Style=1 Color=0:0:0 (black) after sides-then-color, versus D1's matching edges Style=1 Color=FFFF:6666:0 (orange) after color-then-sides. The GUI also showed the second range orange and first range black. This reproduces color dependence on setting order for equal ranges. Matched control: The two ranges were blank 2x2 blocks in the same fresh fixed-pin workbook, with the same outer-border preset and palette swatch. Reversing only the two dialog actions changed the persisted border color; border presence and style matched at the compared corner cells.

- Affected Workflow and User Impact:

  The same orange border settings save as black or orange depending on whether sides or color are chosen first.

- Reproducibility:
  Consistently reproducible

### BUG-094: Clicking above adjacent column G collapses C:F outline

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state. Actual grouping C:F and click above G collapses those columns; matching-height H click control does not. The saved workbook and GUI observations establish the grouping outcome.

- Steps to Reproduce:

  1. Expand the C:F outline, click the outline area above adjacent G, and compare with a same-height click above H after expanding again.

- Expected Behavior:

  The group remains expanded after clicking above G.

- Basis for Expected Behavior:

  The C:F group is expanded before each click. Clicking above ungrouped H leaves it expanded, isolating the adjacent G click as the unwanted collapse.

- Actual Behavior:

  After C:F were grouped and expanded, clicking the outline area above G at x656,y249 collapsed C:F; after expanding again, the same-height click above H at x739,y249 left C:F expanded. Matched control: After expanding the same C:F group, a same-height click above H leaves it expanded.

- Affected Workflow and User Impact:

  Clicking above ungrouped column G collapses the adjacent C:F outline, while the same-height click above H leaves it expanded.

- Reproducibility:
  Consistently reproducible

### BUG-095: Copied chart keeps absolute source workbook data references

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state. The all-cells copy and chart-object-only copy are distinct controls.

- Steps to Reproduce:

  1. Copy the six cells and XY chart from the source workbook into a separate new workbook, edit destination B1, save and reopen, and inspect chart data references.

- Expected Behavior:

  Pasted chart tracks destination A1:C2 data while C formulas remain relative.

- Basis for Expected Behavior:

  The destination formulas remain relative and recalculate from destination data. The copied chart should likewise track that data, while its actual vectors still name the source workbook.

- Actual Behavior:

  The destination C1:C2 retained relative =B1/=B2 formulas. Its chart vectors retained external [../../tmp/work/0193-cell-copy-source-checked.gnumeric]SourceData! references. Destination B1=99 made C1=99 while the live chart still showed source Y=2; reopening after source B1=8 left the destination chart blank with ## axes. Original cell-copy reference defect reproduced. Matched control: The original source chart displayed points (1,2) and (2,4), and changing its B1 to 8 moved its first point to Y=8. The prior chart-object-only copy observation remains separate.

- Affected Workflow and User Impact:

  The destination chart keeps source-workbook data references after copying, so its plotted values diverge from destination cells.

- Reproducibility:
  Consistently reproducible

### BUG-096: Inverse FFT of forward FFT output gives wrong reconstruction

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a CSV input configured as described in the reproduction steps and observed input state. The four-cell array forward transform gives1,0,0,0; chained inverse gives all0 while literal inverse gives all0.25, confirmed by saved array formulas and CSV. This is limited to the tested formula chain.

- Steps to Reproduce:

  1. Run forward FFT on the four-cell input and inverse FFT on that result; compare with inverse FFT on a literal array containing the same forward values.

- Expected Behavior:

  For this input, the chained inverse should match the inverse of the same-valued literal array within numerical tolerance: C1:C4 should equal D1:D4, each 0.25.

- Basis for Expected Behavior:

  The forward result is 1,0,0,0. Inverse FFT on a literal array with those values yields four 0.25 values, establishing the same-input reconstruction control.

- Actual Behavior:

  C1:C4 chained inverse all 0. Matched control: D1:D4 literal inverse all 0.25; B1:B4 forward array 1,0,0,0.

- Affected Workflow and User Impact:

  The inverse of the forward FFT output produces four zeros, while the same-valued literal-array inverse produces four 0.25 values.

- Reproducibility:
  Consistently reproducible

### BUG-097: Descriptive statistics ignores auto-filtered visible subset

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state.

- Steps to Reproduce:

  1. Open the 500-row workbook with the Keep filter hiding rows 52:501. Run Descriptive Statistics on B2:B501 and compare with the visible B2:B51 control.

- Expected Behavior:

  The statistics output uses the 50 visible filtered rows.

- Basis for Expected Behavior:

  The active filter exposes 50 rows. The B2:B51 control reports Count=50, whereas the filtered full-range report counts all 500 rows.

- Actual Behavior:

  Only rows 2:51 were visible; moving Down from row 51 selected row 502. The target B2:B501 report gave Count=500, Mean=250.5, Sum=125250, and Maximum=500, including all hidden rows. Matched control: The same tool on the 50 visible data cells B2:B51 gave Count=50, Mean=25.5, Sum=1275, and Maximum=50. Native report formulas refer to B2:B501 in the target and B2:B51 in the control.

- Affected Workflow and User Impact:

  Descriptive statistics counts all 500 rows despite the 50-row visible filter, changing Count, Mean, Sum and Maximum.

- Reproducibility:
  Consistently reproducible

### BUG-098: Chart series symbols always cover other series lines

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state. Pinned native chart fixtures and loader round trips establish the two series orders. GUI reorder interaction is not separately claimed.

- Steps to Reproduce:

  1. Open the two-series chart with red markers and a cyan line on matching data. Reverse only series order in a control and compare the overlapping GUI pixels.

- Expected Behavior:

  The whole later series, including its line, can render in front of the earlier one.

- Basis for Expected Behavior:

  The two series overlap on identical data. Reversing their order leaves the rendered pixels unchanged, showing that the marker still covers the line.

- Actual Behavior:

  With the red marker series first and cyan line series second, the red marker at the overlapping middle value remained fully opaque over the cyan line. The screenshot's marker-center pixel was RGB 255,0,0 while an exposed line pixel was RGB 0,204,204. Matched control: Reversing only the series order made the loader retain line first and marker second, but the resulting GUI screenshot was pixel-identical. Thus moving the entire line series in front did not put its line over the earlier marker at the shared point.

- Affected Workflow and User Impact:

  The red marker remains over the cyan line regardless of series order, so the later line series cannot appear in front at the overlap.

- Reproducibility:
  Consistently reproducible

### BUG-099: XLS round-trip resets manual title and legend positions

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state. XLS loses the title and legend manual positions. XLSX preserves legend position but omits the title.

- Steps to Reproduce:

  1. Export and reopen the native chart with manually positioned title and legend as XLS. Compare saved positions with the native and plain-title controls; inspect XLSX separately.

- Expected Behavior:

  Manual title and legend positions survive export/reopen.

- Basis for Expected Behavior:

  The native chart retains manual title and legend coordinates. The XLS round trip retains the objects but removes those coordinates and manual-position flags.

- Actual Behavior:

  The native control retained Title is-position-manual=TRUE at (0.3,0.2) and Legend is-position-manual=TRUE at (0.1,0.75). The XLS round trip retained both objects but removed both manual-position flags and coordinates. The same result held with a plain title. The XLSX round trip retained the legend's manual position but omitted the title entirely on import, so it supplies no separate title-position verdict. Matched control: The plain-title derivative was loaded and reserialized by the fixed-pin native importer before export; it preserved both manual flags and coordinates. The source also had both flags after the GUI save.

- Affected Workflow and User Impact:

  An XLS round trip removes the manual title and legend coordinates and flags.

- Reproducibility:
  Consistently reproducible

### BUG-100: XLS round-trip changes chart Y-axis low position to crossing zero

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook with the chart properties described below. Native/XLS/native conversion and parsed axis properties exercise the serialization target; no GUI export requirement is added.

- Steps to Reproduce:

  1. Export the native chart with Y-axis pos-str=low to XLS, reimport it, and compare its Y-axis position with native reserialization.

- Expected Behavior:

  The Y-axis remains at its selected low position.

- Basis for Expected Behavior:

  Native reserialization retains Y-axis pos-str=low. Changing format through XLS and back is the only tested step that changes it to cross.

- Actual Behavior:

  The accepted native XY chart had Y-axis pos-str=low. After XLS export and fixed-pin reimport, the same named chart had pos-str=cross and cross-axis-id=1. Native reserialization control retained low. Matched control: Native reserialization retains Y-axis pos-str=low.

- Affected Workflow and User Impact:

  An XLS round trip changes the native Y-axis position from low to crossing zero, while native reserialization preserves low.

- Reproducibility:
  Consistently reproducible

### BUG-101: XLS round-trip loses XY plot fill mode

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook with the chart properties described below. Native/XLS/native conversion preserves fill in native control and loses fill configuration in XLS round trip; the serialization target is executed.

- Steps to Reproduce:

  1. Export the native XY chart with self-fill and red pattern to XLS, reimport it, and compare its fill settings with native reserialization.

- Expected Behavior:

  The fill settings and visible region survive XLS save/reopen.

- Basis for Expected Behavior:

  Native reserialization retains fill-type=self and the red pattern. The XLS round trip alone changes them to y-origin and no fill.

- Actual Behavior:

  The accepted native XY series retained fill-type=self and an explicit red pattern in native reserialization. XLS reimport changed it to fill-type=y-origin with fill type=none, losing the filled region's configuration. Matched control: Native reserialization retains fill-type=self and the explicit red pattern.

- Affected Workflow and User Impact:

  An XLS round trip replaces the XY series self-fill and red pattern with y-origin and no fill.

- Reproducibility:
  Consistently reproducible

### BUG-102: Removing hyperlink leaves blue underlined formatting

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use the GUI setup described in the reproduction steps.

- Steps to Reproduce:

  1. Add an internal hyperlink to A1, remove it from the context menu, and compare its styling and link menu with plain B1.

- Expected Behavior:

  Removing the link restores ordinary cell styling unless the user explicitly styled it.

- Basis for Expected Behavior:

  The context menu offers Add Hyperlink after removal, confirming the link object is gone. Ordinary B1 text in the same workbook is black and not underlined.

- Actual Behavior:

  Added an internal hyperlink from A1 text Link to B3. After context-menu Remove 1 Link, A1 remained blue and underlined. Its context menu then offered Add Hyperlink, confirming the link object was gone while the hyperlink styling remained. Matched control: Adjacent B1 text Plain, entered without a hyperlink, remained black and not underlined in the same workbook.

- Affected Workflow and User Impact:

  Removing A1's hyperlink leaves its blue underline styling, although the link object is gone.

- Reproducibility:
  Consistently reproducible

### BUG-103: Copying formula across sheet edge silently clips range

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state.

- Steps to Reproduce:

  1. Copy B7 =COLUMNS(IQ1:IT1) successively into C7:I7; inspect formulas and values through the sheet edge.

- Expected Behavior:

  An unrepresentable relocated range yields #REF! rather than silently shortening.

- Basis for Expected Behavior:

  B7 and the first copied destinations return the full four-column count. Later copies shorten the range before the edge produces #REF!, so the intermediate values mask an invalid relocation.

- Actual Behavior:

  In the fixed GUI, copying B7 formula =COLUMNS(IQ1:IT1) and pasting successively into C7:I7 produced 4,4,3,2,1,#REF!,#REF!. The middle destination formulas shortened their range and returned 3, 2 and 1 before the later destinations became #REF!; the saved native file and CSV retain those values. Matched control: B7 and the first two destination cells returned the expected four-column count 4; H7:I7 visibly signaled the out-of-bounds reference as #REF!.

- Affected Workflow and User Impact:

  Copying the COLUMNS formula toward the sheet edge silently shortens some referenced ranges, yielding 3, 2 and 1 before #REF!.

- Reproducibility:
  Consistently reproducible

### BUG-104: Range paste overwrites locked destination cell

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state.

- Steps to Reproduce:

  1. Open the protected workbook, paste A1:B1 at unlocked A2, and inspect locked B2. Compare Undo and direct edits to locked B2 and unlocked A2.

- Expected Behavior:

  Protected B2 retains its original value or the paste is rejected.

- Basis for Expected Behavior:

  Native serialization marks B2 locked and A2 unlocked. Direct editing blocks B2 while allowing A2; range paste should respect the same protection.

- Actual Behavior:

  On the Protected=1 sheet, copying A1:B1 (copy-A/copy-B) and pasting at unlocked A2 changed both A2 and the locked B2; B2 visibly became copy-B rather than locked-B. The title gained an unsaved marker. Matched control: Fixed-pin native reserialization preserved A2 Locked=0 and B2 Locked=1. Undo restored B2=locked-B. A direct typed replacement into B2 left it unchanged, while direct editing of unlocked A2 changed its visible value.

- Affected Workflow and User Impact:

  Pasting a range at unlocked A2 also overwrites locked B2 on the protected sheet; direct editing of B2 remains blocked.

- Reproducibility:
  Consistently reproducible

### BUG-105: Slider channel click jumps to pointer instead of page step

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state.

- Steps to Reproduce:

  1. Click the same slider channel position with Page=30 and Page=10 settings, and compare the linked A1 value after each click.

- Expected Behavior:

  The slider moves by its configured page amount.

- Basis for Expected Behavior:

  The target and control differ only in Page=30 versus Page=10. The same click yields 76 in both, showing that page size does not govern this channel action.

- Actual Behavior:

  Page=30 target: A1 changed from 0 to 76 on one channel click. Matched control: Page=10 control: A1 changed from 0 to the same 76 at the same channel position.

- Affected Workflow and User Impact:

  A channel click changes the slider-linked value from 0 to 76 for both Page=30 and Page=10, ignoring the configured page amount.

- Reproducibility:
  Consistently reproducible

### BUG-106: Iterative calculation stops after one or two steps despite higher limit

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state.

- Steps to Reproduce:

  1. Open the paired circular-formula workbooks with MaxIterations=1 and 100, recalculate the 100-iteration target with F9, and compare its values.

- Expected Behavior:

  The calculation iterates until the limit or convergence criterion.

- Basis for Expected Behavior:

  The target retains MaxIterations=100, while the control uses 1. The target value changes only once further on F9 despite its higher limit.

- Actual Behavior:

  100-iteration initial value 0.75, then 0.9375 after one F9. Matched control: 1-iteration initial value 0.75; same initial value as the 100-iteration target. The saved target retained MaxIterations=100.

- Affected Workflow and User Impact:

  With MaxIterations=100, the calculation stops after one further F9 at 0.9375 instead of continuing toward the limit or convergence.

- Reproducibility:
  Consistently reproducible

### BUG-107: Chart axis custom format drops leading placeholder spaces

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state. The comparison records worksheet placeholder padding versus centered axis labels under the same format. The observation is limited to the tested layout and format.

- Steps to Reproduce:

  1. Apply the eight-question-mark format to the chart axis and a control cell, then compare tick-label position with the formatted and plain cells.

- Expected Behavior:

  Tick labels retain width-eight padding for alignment.

- Basis for Expected Behavior:

  The formatted control cell displays a visible offset from seven leading placeholders. The chart label using the same format remains centered on its tick.

- Actual Behavior:

  The X-axis label 1 remained centered at its tick x=448 (ink x=[447, 448]); its seven leading placeholder spaces made no visible positional offset. The chart labels after formatting sat on their tick locations. Matched control: Left-aligned formatted D1 starts at x=217 and its 1 ink is x=[250, 251, 252], about 33 pixels in. Plain left-aligned E1 starts at x=298 and its 1 ink is x=[303, 304, 305], about 5 pixels in. Both use numeric value 1; the native workbook confirms only D1 and the axis use ???????? format.

- Affected Workflow and User Impact:

  The chart tick label loses the visual offset from seven leading placeholder spaces that appears in the formatted-cell control.

- Reproducibility:
  Consistently reproducible

### BUG-108: Autosave preference is forgotten after restart

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use the GUI setup described in the reproduction steps.

- Steps to Reproduce:

  1. Set Edit > Preferences > Files > Default autosave frequency from 0 to 60, close the process, reopen, and inspect the same preference.

- Expected Behavior:

  The user’s autosave preference persists between sessions.

- Basis for Expected Behavior:

  The preference dialog shows 60 before exit. A new process shows 0 with no intervening user change, so the selected autosave frequency was not retained.

- Actual Behavior:

  On the test fixed-pin Xorg desktop, an independent Gnumeric process set Edit > Preferences > Files > Default autosave frequency in seconds from 0 to 60. The dialog displayed 60 after focus moved away. The dialog and its sole workbook were closed, and the process exited. A newly launched Gnumeric process displayed 0 in the same preference without any intervening user change. The default autosave setting was not retained across this process restart. Matched control: The same Files panel showed the entered 60 before exit; the original baseline and fresh process each showed 0. The process-exit check returned no running process for the isolated PID before relaunch. This is the default autosave frequency preference, not a test of a workbook-specific autosave timer.

- Affected Workflow and User Impact:

  The autosave frequency returns from 60 to 0 after restarting Gnumeric, so the chosen preference does not persist.

- Reproducibility:
  Consistently reproducible

### BUG-109: Scenario report remains blank after selecting result cell

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use the GUI setup described in the reproduction steps.

- Steps to Reproduce:

  1. Create the commission10 and commission20 scenarios for A1 with B1=A1*2. Enter Result Cells=B1 in Scenario View Options, commit with Tab, verify B1 remains after switching tabs, then create Scenario Summary reports.

- Expected Behavior:

  The report lists changed cells and each scenario’s results.

- Basis for Expected Behavior:

  The source workbook has A1=20 and B1=40, and Scenario View lists both scenarios with B1 selected as the result cell. Both generated summaries omit the expected rows and values.

- Actual Behavior:

  The generated Scenario Summary sheets contained the scenario names and Changing Cells header but no changing-cell rows or scenario/result values. B1 was explicitly retained within the dialog before Create Report. Matched control: Source sheet displayed A1=20 and formula result B1=40; scenarios commission10 and commission20 were listed in View, and Options displayed B1 before report creation.

- Affected Workflow and User Impact:

  The Scenario Summary sheets list scenario names but omit changing-cell rows and result values even after B1 is selected.

- Reproducibility:
  Consistently reproducible

### BUG-110: Last scenario cannot be deleted until dialog is reopened

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use the GUI setup described in the reproduction steps.

- Steps to Reproduce:

  1. Create scenarios first and second, delete first in Scenario View, and try deleting selected second in the same dialog. Reopen View and retry as control.

- Expected Behavior:

  The last scenario can be removed without reopening the dialog.

- Basis for Expected Behavior:

  Delete works for the first scenario and for the last one after reopening View. Only the same-dialog state after the first deletion disables Delete for the selected remainder.

- Actual Behavior:

  After deleting first, second stayed selected in the same dialog but Delete was disabled and clicking it left second present. Closing and reopening View allowed second to be selected and deleted, leaving an empty scenario list. Matched control: Delete worked for first while two scenarios existed, and worked for second after reopening the dialog; the only failed state was immediately after the first deletion in the same View session.

- Affected Workflow and User Impact:

  After deleting the first scenario, Delete is disabled for the selected last scenario until the View dialog is reopened.

- Reproducibility:
  Consistently reproducible

### BUG-111: Inserting a row splits an existing outline group

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state.

- Steps to Reproduce:

  1. Open the native row-2:6 outline, insert row 4, inspect the bracket and saved levels, then Undo as control.

- Expected Behavior:

  The new row joins a single continuous original group.

- Basis for Expected Behavior:

  The original native outline is continuous across rows 2-6, and Undo restores it. Inserting row 4 should keep the outline continuous around the new row.

- Actual Behavior:

  A native workbook with one visible row-outline bracket spanning rows 2-6 was opened in the fixed-pin GUI. Right-clicking interior row 4 and choosing Insert 1 Row split the visible bracket into rows 2-3 and 5-7. The saved native file had RowInfo OutlineLevel=1 ranges No=1 Count=2 and No=4 Count=3, leaving inserted row 4 outside the group. Matched control: Before insertion the GUI showed a single continuous bracket; Ctrl+Z restored that bracket and the row-4 value. The original native input had contiguous outline levels on rows 2-6, confirming the group was established before the target action.

- Affected Workflow and User Impact:

  Inserting row 4 splits the existing rows 2-6 outline into two groups and leaves the inserted row outside either group.

- Reproducibility:
  Consistently reproducible

### BUG-112: Relative reference in conditional format colors wrong cells

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state.

- Steps to Reproduce:

  1. Open the workbook with equal values at A19, D12, E12, F12 and G12. Compare the GUI colors from the D12:E12 relative-reference rule and F12:G12 absolute-reference control.

- Expected Behavior:

  Relative reference is resolved consistently for each targeted cell.

- Basis for Expected Behavior:

  D12 should resolve its relative reference to A19, which contains 5, while E12 resolves to B19. The absolute-reference F12:G12 control colors both equal-value cells.

- Actual Behavior:

  A19, D12, and E12 all contained 5. The fixed-pin GUI rendered neither D12 nor E12 with the relative rule's pink background. Under the expected relative reference, D12 should match A19 and be pink; E12 would refer to B19 and remain plain. This reproduces a relative-reference coloring failure, with a narrower observed pattern than the alleged E12-only coloring. Matched control: F12 and G12 also contained 5, and both were pink under the otherwise identical absolute $A$19 rule. The fixed-pin converter retained both Operator=2 rules with Expression0 A19 and $A$19, and the GUI rendered the absolute rule, establishing that the condition and color style were active.

- Affected Workflow and User Impact:

  The tested relative conditional-format rule leaves D12 plain when it should match A19; the absolute-reference control colors its cells.

- Reproducibility:
  Consistently reproducible

### BUG-113: Large copy of conditionally formatted cells stalls

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state.

- Steps to Reproduce:

  1. Paste the conditionally formatted A1:B2 block through row 65536, confirm the 32,767-copy prompt, and check whether it completes during the observed 188-second bound; compare the unformatted control.

- Expected Behavior:

  Bulk copy completes in bounded time.

- Basis for Expected Behavior:

  The same sized unformatted control provides a completion comparison. The conditioned paste stayed on the confirmation image through the 188-second observation bound while the process ran.

- Actual Behavior:

  A fixed-pin-native fixture with two live conditional rules on A1:B2 was opened directly in the fixed-pin GUI. Pasting A1:B2 to A3:B65536 reached the exact 32,767-copy confirmation. After one Yes click, the dialog image remained byte-identical through a 188-second bound and no completed destination was observable. The Gnumeric process remained running and accumulated CPU time from 31 seconds to 3 minutes 5 seconds during the bound. The scratch process was stopped at the bound. This reproduces a disproportionate stall in the large conditional-format paste path, without asserting an infinite hang or final paste result. Matched control: In the same clean GUI workbook, unformatted C1:D2 was pasted to C3:D65536 with the same 32,767-copy count. Completed values were visible in the first post-click screenshot within a 15.3-second upper bound. The clean input had no input-message popup.

- Affected Workflow and User Impact:

  The conditional-format bulk paste did not complete within the observed 188-second bound after confirmation; the process remained running.

- Reproducibility:
  Consistently reproducible

### BUG-114: Histogram graph hides second listed data series

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state.

- Steps to Reproduce:

  1. Create a Histogram from two labeled numeric columns, inspect its generated table and preview, then compare a native control with Series B removed.

- Expected Behavior:

  Both listed series are plotted.

- Basis for Expected Behavior:

  The generated table and native chart both contain Series A and Series B. Removing Series B leaves a byte-identical preview, showing its lack of visible contribution.

- Actual Behavior:

  The GUI-created histogram generated distinct Series A and Series B count columns and saved two GogHistogramPlot series, but its fixed-pin chart preview was byte-identical after Series B alone was removed from a loader-validated control. Series B had no visible effect on the plotted histogram. Matched control: The one-series control retained the same generated table but only Series1 in the chart; both fixed-pin ODS exports produced identical Pictures/Graph1-0.png previews. The ODS writer reported GogHistogramPlot as an unknown chart type while still producing the native-rendered preview; this result is scoped to that preview and the direct GUI view.

- Affected Workflow and User Impact:

  The two-series histogram preview is identical to the one-series control, leaving Series B without a visible plotted effect.

- Reproducibility:
  Consistently reproducible

### BUG-115: Cross-instance paste changes source-coordinate dimensions and Undo leaves them changed

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state.

- Steps to Reproduce:

  1. Copy source B2 between independent Gnumeric processes and paste at destination D4. Compare row and column dimensions before paste and after Undo, including saved native XML.

- Expected Behavior:

  If dimensions transfer, they apply at pasted content D4. Undo restores the prior layout along with other pasted formatting.

- Basis for Expected Behavior:

  The source B2 has custom row and column dimensions. Paste places its content at destination D4, yet changes destination B/2 dimensions and Undo leaves those changes.

- Actual Behavior:

  The destination's column B widened from about 81 to 124 pixels and row 2 grew from about 18 to 43 pixels. D4 acquired the value 2, but column D and row 4 retained their default dimensions. Ctrl+Z restored the prior D4 text X, but column B stayed widened and row 2 stayed tall. The saved native file retained ColInfo No=1 Unit=93 and RowInfo No=1 Unit=32.25. Matched control: Source B2 had the custom width and height before copying. The destination had default B/D column widths and row 2/4 heights before the paste. Before the paste, the destination had default B width and row 2 height. The paste changed both; Undo restored the cell content but not those sizes.

- Affected Workflow and User Impact:

  Cross-instance paste changes destination column B and row 2 dimensions instead of D4, and Undo leaves those dimensions changed.

- Reproducibility:
  Consistently reproducible

### BUG-116: Copied explicit string loses apostrophe and becomes date after edits

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state.

- Steps to Reproduce:

  1. Enter apostrophe-prefixed 2023/jan/1 in B2; copy and edit through B4, B6, and B8 as recorded, then inspect TYPE and saved native cell types.

- Expected Behavior:

  Explicit literal-string designation persists until user removes apostrophe.

- Basis for Expected Behavior:

  B2 begins as an explicit string and TYPE(B2)=2. The copied editor loses the apostrophe, and the later B8 becomes numeric date serial 44928 with TYPE(B8)=1.

- Actual Behavior:

  On the fixed-pin GUI, B2 was entered as explicit text '2023/jan/1, copied to B4, edited to 2023/january/1, copied to B6 and changed to 2023/january/2, then copied to B8 and shortened to 2023/jan/2. The B4 editor had lost the leading apostrophe. The saved native workbook stores B2/B4/B6 as ValueType=60 strings but B8 as ValueType=40 date serial 44928 with yyyy-mmm-dd format. TYPE(B8)=1. Matched control: TYPE(B2)=2 and TYPE(B4)=2 in adjacent control cells. The original B2 value stayed text through the same workbook save. This proves type conversion after the copied edit sequence.

- Affected Workflow and User Impact:

  After copying and editing the explicit string, the lost apostrophe lets B8 become a date serial instead of remaining text.

- Reproducibility:
  Consistently reproducible

### BUG-117: ODS export adds outlines to transparent chart markers

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state.

- Steps to Reproduce:

  1. Export the native hourglass-marker chart to ODS and reimport it. Compare marker outline opacity with the native source and ordinary-marker control.

- Expected Behavior:

  No-outline marker style survives the ODS round trip.

- Basis for Expected Behavior:

  The native hourglass outline has zero alpha. ODS writes black outline color and reimport yields full alpha; the ordinary-marker control retains its automatic properties.

- Actual Behavior:

  The fixed-pin native target retained an hourglass marker with outline-color=0:0:0:0. ODS export wrote gnm:marker-outline-colour=#000000, and fixed-pin reimport made the outline 0:0:0:FF while preserving the hourglass shape and red fill. Matched control: The matched ordinary-marker chart kept its automatic marker properties across native serialization and ODS reimport. The reproduced result is the explicit outline-opacity change.

- Affected Workflow and User Impact:

  ODS round trip changes the tested transparent marker outline to opaque black while preserving its shape and fill.

- Reproducibility:
  Consistently reproducible

### BUG-118: Search dialog assigns Alt+C to two controls

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use the GUI setup described in the reproduction steps.

- Steps to Reproduce:

  1. Open Search, press Alt+C twice, inspect focus and activation, then click Close with the mouse as control.

- Expected Behavior:

  A mnemonic activates exactly one available control.

- Basis for Expected Behavior:

  Alt+C is assigned to both Close and Current sheet. Mouse-clicking Close activates it, while two Alt+C presses only move focus and leave the dialog open.

- Actual Behavior:

  The first Alt+C focused Close without closing Search; the second focused Current sheet without selecting it. The dialog remained open and Entire workbook remained selected. This is the source's no-activation outcome; focus did change, so it is not a literal absence of any UI response. Matched control: Clicking Close with the mouse dismissed the Search dialog immediately.

- Affected Workflow and User Impact:

  Alt+C alternates focus between Close and Current sheet without activating either control, leaving the Search dialog open.

- Reproducibility:
  Consistently reproducible

### BUG-119: Second-axis chart series hover reports first-axis values

- Environment and Preconditions:

  Fixed Gnumeric 1.12.58 at commit 7ddb03a369c15a4bfc6f074a1c1595cefac30e9e. Use a native Gnumeric workbook configured as described in the reproduction steps and observed input state.

- Steps to Reproduce:

  1. Create the two-line chart with plots assigned to Y-axes 1 and 2, hover each middle point, and compare tooltips with the native axis and series bindings.

- Expected Behavior:

  Tooltip reports the hovered series value on its assigned axis.

- Basis for Expected Behavior:

  The hovered magenta point comes from C2=200 on Y-axis 2. The first-axis control reports its own value, while the magenta tooltip reports the Y-axis 1 coordinate near 0.69.

- Actual Behavior:

  The magenta middle point comes from C2=200 in PlotLine2 bound to Y-axis 2, which visibly reads 200 at the point. Hovering it displayed '(2,0.690086)' instead of 200 or a Y-axis 2 value; 0.69 is the Y-axis 1 coordinate at that pixel. The reported cross-axis hover behavior reproduced. Matched control: The blue first-axis series B1:B3 contains 1,1,1. Hovering its middle point displayed '(2,1.004355)', consistent with its source value and Y-axis 1 scale. The saved native graph has PlotLine1 y-axis=1 bound to B1:B3 and PlotLine2 y-axis=2 bound to C1:C3.

- Affected Workflow and User Impact:

  Hovering the Y-axis 2 series point sourced from C2=200 reports a Y-axis 1 coordinate near 0.69 instead of its series value.

- Reproducibility:
  Consistently reproducible
