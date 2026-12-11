# TeXstudio Fixed-Build QA Report

Pin: `29e4e86698219bed7552e3b72fb4d9391e8a4779`. Runtime-supported independent reports: 30.

Named TeX fixtures and saved screenshots in the reports are not included in this package. Recreate inputs from the stated content where possible; exact replay of cases without complete input text requires the original fixture.

### BUG-001: Empty thesaurus search leaves its dialog unresponsive

- Verification Method: `execution in the test virtual machine`

- Environment and Preconditions:

  TeXstudio 4.9.8 on Ubuntu/Xorg with mythes-en-us installed. In tab_a.tex, the word 'Tab' was selected and Tools > Thesaurus opened a populated English result list. The right search field was cleared before each target action.

- Steps to Reproduce:

  1. Select 'Tab' in the editor and open Tools > Thesaurus; confirm populated lookup results.
  2. Clear the editable search field with Ctrl+A and Backspace, then click Starts With ....
  3. In a separate application launch with the same working lookup, clear the field and click Contains ....
  4. Try Cancel and Escape after each empty search.

- Expected Behavior:

  An empty search should complete promptly with empty or bounded results and leave the dialog responsive to Cancel or Escape.

- Basis for Expected Behavior:

  The dialog presents Starts With and Contains as search controls; a nonempty 'Tab' lookup populated both result panes in this installation. Empty input should not block the dialog's ordinary cancellation control.

- Actual Behavior:

  After empty Starts With, the dialog remained on screen and ignored Cancel and Escape for the recorded 22-second interval. Empty Contains likewise left the dialog visible after Cancel and Escape; the process was still running with 45.2% cumulative CPU at 13:01:33 and the dialog remained at 13:01:34. The observation establishes a finite unresponsive interval, not an infinite hang.

- Affected Workflow and User Impact:

  The editor could not be reached through the dialog's normal Cancel or Escape controls during the observed interval.

- Reproducibility:
  Consistently reproducible

### BUG-002: ProvidesExplPackage alone does not enable expl3 syntax highlighting

- Verification Method: `execution in the test virtual machine`

- Environment and Preconditions:

  TeXstudio 4.9.8 on Ubuntu/Xorg in its default (La)TeX highlighting mode. The saved expl3.sty fixture declares ProvidesExplPackage and defines an expl3 function without ExplSyntaxOn; a second saved file differs by adding ExplSyntaxOn immediately before that function.

- Steps to Reproduce:

  1. Open expl3.sty and inspect the visible colors in the cs_new:Npn function token.
  2. Open the otherwise identical control file with ExplSyntaxOn added and compare the same token.

- Expected Behavior:

  The ProvidesExplPackage declaration should enable the expl3-specific syntax treatment for the subsequent function, as the explicit ExplSyntaxOn control does.

- Basis for Expected Behavior:

  ProvidesExplPackage identifies the file as an expl3 package; the controlled file showed the parser's visible expl3 color distinction when the explicit switch was present.

- Actual Behavior:

  Without ExplSyntaxOn, the whole cs_new:Npn token had one orange style. With the switch, command and parameter portions had different red and green styling. The UI exposed no parser-mode label, so this finding is limited to the observed highlighting difference.

- Affected Workflow and User Impact:

  An expl3 package author relying on the package declaration alone does not receive the same syntax distinction while editing.

- Reproducibility:
  Consistently reproducible

### BUG-003: Sloppypar environment is absent from automatic completion

- Verification Method: `execution in the test virtual machine`

- Environment and Preconditions:

  TeXstudio 4.9.8 on Ubuntu/Xorg with automatic completion active. A saved minimal article using sloppypar compiled successfully with pdflatex. The target was exercised by typing into a real editor.

- Steps to Reproduce:

  1. Open a new editor and type \begin{slop slowly, observing the automatic completion popup.
  2. Continue to the full \begin{sloppypar} token.
  3. In the same editor, type \begin{cent to verify ordinary environment completion.

- Expected Behavior:

  The valid sloppypar environment should appear as a matching completion option.

- Basis for Expected Behavior:

  The saved sloppypar document compiled with pdflatex, and the same TeXstudio completion route suggested the built-in center environment for the cent prefix.

- Actual Behavior:

  At the slop prefix, the completion popup's suggestion area was empty. At the full token, no sloppypar suggestion appeared. The cent control offered \begin{center}.

- Affected Workflow and User Impact:

  The user must type this valid environment name without matching completion assistance; no compilation failure was observed.

- Reproducibility:
  Consistently reproducible

### BUG-004: Find Usages omits a reference when different labels share a source line

- Verification Method: `execution in the test virtual machine`

- Environment and Preconditions:

  Pinned TeXstudio 4.9.8 on Ubuntu 22.04.3/Xorg. Open the saved two-label fixture, where sec:a and sec:b each have one declaration and their ref commands share line 7.

- Steps to Reproduce:

  1. Open find-usages-two-labels.tex.
  2. Right-click the sec:a declaration and choose Find Usages; inspect the result pane.
  3. Repeat for sec:b.
  4. Open find-usages-split-lines.tex, which moves the sec:b reference to the next physical line, and repeat Find Usages for sec:a.

- Expected Behavior:

  Each search should list its label declaration and the matching reference, regardless of another reference on the same source line.

- Basis for Expected Behavior:

  The source contains one visible reference to each label. The same application's sec:b search and the line-split sec:a control show both expected hits.

- Actual Behavior:

  For the shared-line file, sec:a returned only its line 4 declaration, omitting its line 7 ref. sec:b returned its declaration and ref. After the references were split across lines, sec:a returned both its declaration and ref.

- Affected Workflow and User Impact:

  Find Usages can hide a real reference during label review or replacement.

- Reproducibility:
  Consistently reproducible

### BUG-005: Replacing label usages starts an unrelated stale text search

- Verification Method: `execution in the test virtual machine`

- Environment and Preconditions:

  Pinned TeXstudio 4.9.8 on Ubuntu 22.04.3/Xorg. Open the saved replace-label-usages.tex fixture. The Replace panel's Word option is off.

- Steps to Reproduce:

  1. Open Ctrl+R Replace, set Find to sea and Replace to see, then replace the second sea occurrence in the document.
  2. Close the Replace panel with its visible close control.
  3. Right-click label x and choose Find Usages; confirm the label declaration and reference are shown.
  4. Without editing the Search Results replacement field, click Replace all.

- Expected Behavior:

  The label-usage replacement should finish without launching an unrelated search for the earlier ordinary text query.

- Basis for Expected Behavior:

  The active pane immediately before the action was Label Search: x with two matched locations; its Replace all command concerns that result set. The earlier sea query was in a closed panel.

- Actual Behavior:

  The pane changed from Label Search: x (two hits) to ordinary Search: sea (one diseases hit). Its Replace by field carried the earlier see value.

- Affected Workflow and User Impact:

  A label operation unexpectedly changes the active search and exposes stale replacement state, interrupting the intended label workflow.

- Reproducibility:
  Consistently reproducible

### BUG-006: Go to Line shortcut leaves focus in the editor when its bar is already open

- Verification Method: `execution in the test virtual machine`

- Environment and Preconditions:

  Pinned TeXstudio 4.9.8 on Ubuntu 22.04.3/Xorg. Open go-to-line.tex, a saved text file with a header and ten numbered content lines. Start with the Go to Line bar hidden.

- Steps to Reproduce:

  1. Press Ctrl+G, type 6, and confirm the digit appears in the Go to Line field.
  2. Click in the editor while leaving the Go to Line bar visible.
  3. Press Ctrl+G again and type 8.

- Expected Behavior:

  The second Ctrl+G should focus the existing Go to Line field, so the typed digit changes its target line number instead of the document.

- Basis for Expected Behavior:

  The Edit > Go to > Line shortcut is the same action both times. The first invocation focuses the line field, and a visible Go to Line bar presents an editable numeric field. A later independent profile repeated the failure through both Ctrl+G and Edit > Go to > Line. In that profile the already visible Find bar did refocus on Ctrl+F; Alt+G also focused the already visible Go to Line field.

- Actual Behavior:

  The first 6 appeared in the line field. After the second Ctrl+G, 8 was inserted into the document at line 12 while the line field still displayed 12. In the independent profile, second Ctrl+G inserted 7 into the document while the line box stayed at 5. Repeating Edit > Go to > Line after returning to the editor inserted 9 into the document while the line box stayed visible.

- Affected Workflow and User Impact:

  Repeated line navigation can change source text unintentionally and leave the user at the wrong place.

- Reproducibility:
  Consistently reproducible

### BUG-007: Inserting an inner left delimiter before right leaves an unmatched pair

- Verification Method: `execution in the test virtual machine`

- Environment and Preconditions:

  Pinned TeXstudio 4.9.8 on Ubuntu 22.04.3/Xorg with editor completion active. The saved target line is \left( something \right).

- Steps to Reproduce:

  1. Open left-right.tex and position the caret immediately before the existing \right).
  2. Type \left(, dismiss the completion popup with Escape, and save.
  3. For a control, open paren-control.tex containing ( something ), position the caret before its existing closing parenthesis, type (, and save.

- Expected Behavior:

  The inserted inner \left( should have its own matching \right) while preserving the outer pair.

- Basis for Expected Behavior:

  TeX math uses paired left and right delimiters. The ordinary-parenthesis control auto-inserted a separate closing parenthesis before the existing one.

- Actual Behavior:

  The saved target became \left( something \left(\right), with only one right delimiter for two left delimiters. The ordinary-parenthesis control became ( something ()).

- Affected Workflow and User Impact:

  The editor leaves invalid nested delimiter text that must be corrected before using the math expression.

- Reproducibility:
  Consistently reproducible

### BUG-008: Valid longtblr row separators are marked as syntax errors

- Verification Method: `execution in the test virtual machine`

- Environment and Preconditions:

  Pinned TeXstudio 4.9.8 on Ubuntu 22.04.3/Xorg, with TeX Live tabularray installed. Use the saved tabularray-longtblr.tex and tabularray-tblr.tex fixtures from issue #4687; their table contents are the same and only the environment name differs.

- Steps to Reproduce:

  1. Open tabularray-tblr.tex in the editor and inspect the double-backslash tokens in and outside braces.
  2. Open tabularray-longtblr.tex and inspect the corresponding tokens under the same syntax settings.
  3. Compile each unchanged file with pdflatex and check the result for TeX errors.

- Expected Behavior:

  Valid double-backslash tokens in longtblr should not receive error marking that the same valid tokens in tblr avoid.

- Basis for Expected Behavior:

  The issue's table input uses tabularray syntax. Both saved variants compiled to one-page PDFs using the installed tabularray package, while the tblr variant supplied a same-content editor control.

- Actual Behavior:

  The longtblr editor shaded every visible double-backslash token orange, including those inside braces; the tblr editor did not. Both exact files compiled successfully with pdflatex. This establishes a false editor syntax marking, not a compiler failure.

- Affected Workflow and User Impact:

  False warnings in a valid longtblr table make actual row syntax errors harder to distinguish while editing.

- Reproducibility:
  Consistently reproducible

### BUG-009: Git operations from a document subfolder use invalid repository paths

- Verification Method: `execution in the test virtual machine`

- Environment and Preconditions:

  TeXstudio 4.9.8 at pinned commit 29e4e86698219bed7552e3b72fb4d9391e8a4779 on Ubuntu 22.04.3/Xorg. The attached git-project has v1/paper.tex with two commits; git-project2 has v1/paper.tex and incl/bib/literature.bib modified after its second commit. Open each project's v1/paper.tex for the corresponding action.

- Steps to Reproduce:

  1. In git-project, open Git > History, select the first commit 87da2bc, then click its v1/paper.tex child to view the prior version.
  2. In git-project2, open Git > Changes; confirm incl/bib/literature.bib and v1/paper.tex appear, select Stage All, enter 'test commit', and click Commit Staged.

- Expected Behavior:

  The History action should open the prior Version one content; the staging action should add both modified files and commit them. Git show and git add --dry-run succeed with repository-relative paths when run from the repository root.

- Basis for Expected Behavior:

  The Git panels present committed file versions and modified files as actionable entries. Direct Git controls using the same fixtures and repository-root working directory successfully locate those paths.

- Actual Behavior:

  History ran git -C .../git-project/v1/v1 show 87da2bc:paper.tex, then displayed fatal: cannot change to .../v1/v1. Commit Staged ran git -C .../git-project2/v1 add incl/bib/literature.bib v1/paper.tex, then displayed fatal: pathspec 'incl/bib/literature.bib' did not match any files. The files stayed unstaged.

- Affected Workflow and User Impact:

  The tested Git panels cannot display an older subfolder document version or commit a change spanning the document subfolder and a parent directory.

- Reproducibility:
  Consistently reproducible

### BUG-010: Stop Compile stays disabled during a direct XeLaTeX run

- Verification Method: `execution in the test virtual machine`

- Environment and Preconditions:

  Pinned TeXstudio 4.9.8 on Ubuntu 22.04.3/Xorg, launched after TeX Live XeLaTeX was installed. Open the saved slow-xelatex.tex fixture, whose 50-million-step count loop keeps the compiler active long enough to inspect the command.

- Steps to Reproduce:

  1. Open slow-xelatex.tex and choose Tools > Commands > XeLaTeX.
  2. While Messages says the process started, open Tools and inspect Stop Compile. Confirm xelatex is still running with the process list.
  3. Attempt to select the gray Stop Compile entry; check whether the compiler remains active.

- Expected Behavior:

  Stop Compile should become enabled during the active direct XeLaTeX run and interrupt that run when selected.

- Basis for Expected Behavior:

  The control is named Stop Compile and belongs to the same Tools command menu as the compiler action. Issue #4705 describes the expected active red/enabled state. The application and process list both showed an active compile during this test.

- Actual Behavior:

  TeXstudio reported Process started: xelatex, and PID 50647 remained running at 06:09:56 and 06:09:57 UTC. Tools > Stop Compile stayed gray. A click at its disabled menu location did not stop the process; the same PID remained at 06:10:10 UTC. It later exited normally.

- Affected Workflow and User Impact:

  A user cannot stop this tested direct XeLaTeX compilation through the visible Stop Compile command while it is active.

- Reproducibility:
  Consistently reproducible

### BUG-011: Alt+Del removes inner parentheses while leaving command braces

- Verification Method: `execution in the test virtual machine`

- Environment and Preconditions:

  Pinned TeXstudio 4.9.8 (commit 29e4e86698219bed7552e3b72fb4d9391e8a4779) on Ubuntu 22.04.3/Xorg. Open alt-del-frac.tex with the exact source line $\frac{(ac+bd)(ad + bc)}$ and place the caret inside the frac command name at column 4. For a valid-command comparison, use alt-del-textbf-control.tex with \textbf{(abc)} and the caret inside textbf at column 3.

- Steps to Reproduce:

  1. Press Alt+Delete once at the indicated caret position in alt-del-frac.tex, save, and inspect line 3.
  2. In the separate textbf document, press Alt+Delete once inside the command name, save, and inspect line 3.

- Expected Behavior:

  Removing the LaTeX command and its curly braces should preserve the parenthesized content: (ac+bd)(ad + bc) in the source example and (abc) in the valid textbf example.

- Basis for Expected Behavior:

  Issue #4685 explicitly specifies that Alt+Del should remove only the LaTeX command and curly braces and supplies the exact source and caret screenshot. Parentheses are user content inside the argument, not command syntax.

- Actual Behavior:

  The source line became ${ac+bd(ad + bc)}$: the opening parenthesis of (ac+bd) disappeared and outer braces remained. The valid textbf input became {abc}, losing both parentheses and retaining braces. Before/after desktop screenshots and saved file bytes agree.

- Affected Workflow and User Impact:

  Removing a formatting command with Alt+Del can silently change grouped content and leave unwanted braces in the document.

- Reproducibility:
  Consistently reproducible

### BUG-012: Saving trims the file but leaves trailing spaces in the editor buffer

- Verification Method: `execution in the test virtual machine`

- Environment and Preconditions:

  Pinned TeXstudio 4.9.8 (commit 29e4e86698219bed7552e3b72fb4d9391e8a4779) on Ubuntu 22.04.3/Xorg. In a separate --no-session process, enable Editor > Remove Trailing Whitespace on Save. Open trailing-space.tex, whose Alpha and Beta lines each end with three spaces.

- Steps to Reproduce:

  1. Edit the Alpha line and save with Ctrl+S.
  2. Select the whole Alpha line in the still-open editor and copy it.
  3. Compare the copied bytes with line 3 of the saved file.

- Expected Behavior:

  The editor buffer and saved file should both contain Alpha without trailing spaces after the save.

- Basis for Expected Behavior:

  The checked setting explicitly says Remove Trailing Whitespace on Save; issue #4619 describes the buffer/file divergence. The saved disk file confirms that the option removed whitespace.

- Actual Behavior:

  The copied GUI line remained Alpha plus three spaces (hex 41 6c 70 68 61 20 20 20), while saved disk line 3 was Alpha plus newline (hex 41 6c 70 68 61 0a). The same save also removed Beta's disk trailing spaces.

- Affected Workflow and User Impact:

  The user continues editing a buffer whose whitespace differs from the saved document, creating uncertainty about later edits and saves.

- Reproducibility:
  Consistently reproducible

### BUG-013: Compile stops after one pass with an unresolved forward reference

- Verification Method: `execution in the test virtual machine`

- Environment and Preconditions:

  Pinned TeXstudio 4.9.8 (commit 29e4e86698219bed7552e3b72fb4d9391e8a4779) on Ubuntu 22.04.3/Xorg, using its default PdfLaTeX command. In an independent --no-session profile, Build Options shows Maximum Compile Repetitions=5. Open compile-repetitions.tex with no existing .aux file.

- Steps to Reproduce:

  1. Invoke Compile (F6) once.
  2. Inspect the resulting log and PDF text.
  3. Delete the generated .aux/.log/.pdf files and invoke Build & View (F5) on the same document as a control; inspect its final log and PDF.

- Expected Behavior:

  Compile repeats as needed, up to the configured five passes, so the forward reference resolves in the PDF.

- Basis for Expected Behavior:

  The pinned manual compiling.md lines 5-8 says both Compile (F6) and Build & View (F5) run LaTeX, if necessary several times until a final PDF; Build & View then calls View. The fixed GUI also shows Maximum Compile Repetitions=5, and the same document under Build & View resolves the reference.

- Actual Behavior:

  Compile started pdflatex once and exited normally. Its log ends with “Rerun to get cross-references right” and the PDF reads “See Section ??.“ After clearing auxiliary files, Build & View produced a PDF reading “See Section 1.” with no rerun warning in its final log.

- Affected Workflow and User Impact:

  Users invoking Compile receive output with unresolved cross-references and must manually rerun the command.

- Reproducibility:
  Consistently reproducible

### BUG-014: Extended Search results ignore Find-bar scope restrictions

- Verification Method: `execution in the test virtual machine`

- Environment and Preconditions:

  Pinned TeXstudio 4.9.8 (commit 29e4e86698219bed7552e3b72fb4d9391e8a4779) on Ubuntu 22.04.3/Xorg. Selection variant: open issue-3214.tex, with four newcommand lines containing }{; select the middle two lines and enable Only searches in the selected text. Text-type variant: separately open search1242/root.tex, which inputs 1.tex containing TEST and 2.tex containing only %TEST; choose non-comment from Only searches in selected text type.

- Steps to Reproduce:

  1. Open the exact four-line issue-3214.tex fixture and select only lines 2 and 3; the status bar should show 48 selected characters.
  2. Enter }{ in Find and engage the toggle identified by the tooltip Only searches in the selected text.
  3. Click Extended search and inspect the line numbers in Search Results. Click Update Search to see whether the out-of-range matches are removed.
  4. For the text-type variant, open the exact root.tex/1.tex/2.tex project, search TEST, select non-comment in Only searches in selected text type, select Project in Search Results, and click Update Search. Compare the listed 1.tex and 2.tex matches.
  5. Change the query to NOTFOUND and update as a refresh control; restore TEST/non-comment, update again, then open 2.tex and update Current Doc.

- Expected Behavior:

  The Search Results pane contains only lines 2 and 3, the two matches inside the selected text. In the text-type variant, non-comment project results should include 1.tex but exclude the comment-only %TEST in 2.tex.

- Basis for Expected Behavior:

  The pinned manual editing.md lines 630-648 explicitly defines the selection icon as limit search to previously selected text; the fixed GUI tooltip says Only searches in the selected text. Issue #3214 supplies the same four-line fixture. Issue #1242 supplies the exact project files and explicit non-comment expectation; the pinned Find bar labels the selected text-type control.

- Actual Behavior:

  With the toggle engaged and the 48-character middle-line selection still active, Extended search lists four checked matches on lines 1 through 4. Update Search leaves four matches; that click clears the editor selection, so the decisive observation is the Extended search result. In the second variant, non-comment Project results include both 1.tex and comment-only 2.tex; Current Doc on 2.tex still lists %TEST. NOTFOUND clears the results on update, so the prior rows are not merely stale.

- Affected Workflow and User Impact:

  The search pane offers out-of-range matches even when the user restricts search to a selection. The text-type variant also presents comment-only matches to users who explicitly excluded comments.

- Reproducibility:
  Consistently reproducible

### BUG-015: Reopening an unchanged explicit root marks it unsaved

- Verification Method: `execution in the test virtual machine`

- Environment and Preconditions:

  Pinned TeXstudio 4.9.8 (commit 29e4e86698219bed7552e3b72fb4d9391e8a4779) on Ubuntu 22.04.3/Xorg, in a new --no-session profile. Open issue-3214.tex and mark it as the explicit root via Options > Root Document. Open label-usages.tex as a second tab.

- Steps to Reproduce:

  1. Close the explicit-root issue-3214.tex tab while label-usages.tex remains open. Inspect the status bar and File > Open Recent root entry.
  2. Open issue-3214.tex from File > Open Recent, without editing source text; inspect the Save and Undo buttons.

- Expected Behavior:

  Reopening the unchanged explicit root from File > Open Recent should leave its editor tab clean with Save disabled.

- Basis for Expected Behavior:

  The upstream issue #2965 reports the dirty-on-reopen state. The pinned manual background.md lines 23-29 says explicit-root status has absolute precedence; retaining the Root label after tab close is therefore an observation here, not a defect claim. The GUI distinguishes a clean tab from an unsaved one.

- Actual Behavior:

  After closing issue-3214.tex while label-usages.tex remained open, File > Open Recent still identified the explicit root. Reopening the root immediately showed enabled Save and Undo controls, although no source text edit was made in this profile.

- Affected Workflow and User Impact:

  The unsaved-state UI may prompt users to save an unchanged root document and obscure whether their edits are actually pending. No source-byte mutation is claimed.

- Reproducibility:
  Consistently reproducible

### BUG-016: Bookmark on an empty line disappears after Enter

- Verification Method: `execution in the test virtual machine`

- Environment and Preconditions:

  Pinned TeXstudio 4.9.8 (commit 29e4e86698219bed7552e3b72fb4d9391e8a4779) on Ubuntu 22.04.3/Xorg. Open the saved bookmark-empty.tex fixture, whose second line is empty.

- Steps to Reproduce:

  1. Place the cursor on the empty second line. Choose Edit > Toggle Bookmark > Bookmark 1 and confirm the numbered red gutter marker.
  2. Press Enter once on that empty line. Compare the gutter before and after.
  3. As a control in the same session, set Bookmark 2 on the nonempty third source line and press Enter at its end.

- Expected Behavior:

  The numbered bookmark should remain attached to a resulting empty line when Enter splits an empty line.

- Basis for Expected Behavior:

  Issue #3246 gives this precise expected behavior and menu sequence. The sole maintainer comment suspected an OSX-only problem; the pinned Ubuntu test separately confirms it. The nonempty-line control shows that Enter does not inherently clear every bookmark.

- Actual Behavior:

  Bookmark 1 is present on empty line 2 immediately before Enter, then its gutter marker disappears. Bookmark 2 remains on the nonempty line after the control Enter.

- Affected Workflow and User Impact:

  Adding a blank line can silently remove a user navigation marker from a document.

- Reproducibility:
  Consistently reproducible

### BUG-017: Resizing a soft-wrapped editor hides the active line

- Verification Method: `execution in the test virtual machine`

- Environment and Preconditions:

  Pinned TeXstudio 4.9.8 (commit 29e4e86698219bed7552e3b72fb4d9391e8a4779) on Ubuntu 22.04.3/Xorg. Open the saved 60-line wrap-resize-3857.tex fixture in a fresh no-session profile with default window-edge soft wrap.

- Steps to Reproduce:

  1. Maximize the application and use Go to Line 43; confirm the highlighted line is visible.
  2. Unmaximize and resize the window to approximately 900x800 pixels.
  3. Compare the visible line range with the status-bar active line, then invoke Go to Line 43 again as a control.
  4. Narrow the window further to approximately 750x800 pixels and inspect the active line and viewport.

- Expected Behavior:

  The active source line should remain visible or near its previous screen position when the editor rewraps after resizing.

- Basis for Expected Behavior:

  Issue #3857 specifies this resize expectation. The before-resize view and same-window Go to Line 43 control both demonstrate that the active line can be shown without changing the document.

- Actual Behavior:

  At 900x800, the status bar continued to report Line 43, but the viewport showed approximately lines 19-27. Go to Line 43 restored the line to view. A later 750x800 narrowing left line 43 active while the viewport showed approximately lines 3-8.

- Affected Workflow and User Impact:

  The active editing location disappears from view after a common window resize, requiring manual navigation to continue editing.

- Reproducibility:
  Consistently reproducible

### BUG-018: Creating a nested input file from Structure puts it in the project root

- Verification Method: `execution in the test virtual machine`

- Environment and Preconditions:

  Pinned TeXstudio 4.9.8 (commit 29e4e86698219bed7552e3b72fb4d9391e8a4779) on Ubuntu 22.04.3/Xorg. Save main.tex and sub/fileA.tex from the supplied fixture; do not create fileB.tex in either directory before the target action.

- Steps to Reproduce:

  1. Open main.tex, which contains \subincludefrom{sub/}{fileA}; its child sub/fileA.tex contains \input{fileB}.
  2. In Structure, double-click sub/fileA and then its red fileB child. Confirm the Create fileB.tex prompt with Yes.
  3. Inspect the active tab path and the project root and sub/ directory contents. As a control after the target, put the supplied marked fileB.tex in sub/ and compile main.tex with pdflatex.

- Expected Behavior:

  The create-file action should place fileB.tex under sub/, where the nested input resolves, or clearly ask for a path rather than creating an unrelated root file.

- Basis for Expected Behavior:

  Issue #1052 specifies this project layout and expected sub/fileB.tex location. In the exact fixture, real pdflatex reads ./sub/fileB.tex and the generated PDF contains the marker from that file even while a root fileB.tex exists.

- Actual Behavior:

  After Yes, TeXstudio opened /home/qa/off019/subinclude1052/fileB.tex and created an empty file at the project root; sub/fileB.tex was absent at that point. The Structure tree showed the newly opened root file separately from the missing child under fileA. The later compiler control read the sub/ file when it was supplied.

- Affected Workflow and User Impact:

  The user can edit the newly created root file without supplying the content requested by the nested input, leaving the document's intended file unresolved.

- Reproducibility:
  Consistently reproducible

### BUG-019: Check LaTeX Installation terminates TeXstudio with a segmentation fault

- Verification Method: `execution in the test virtual machine`

- Environment and Preconditions:

  Pinned TeXstudio 4.9.8, commit 29e4e86698219bed7552e3b72fb4d9391e8a4779, on Ubuntu 22.04.3/Xorg with TeX Live installed. Launch a new --no-session TeXstudio process with an isolated config and no document open. Dismiss the initial update notice if it appears.

- Steps to Reproduce:

  1. Open the Help menu and select Check LaTeX Installation.
  2. Watch for the expected System Report and whether the TeXstudio window remains open.
  3. For an exit-status check, repeat in a second isolated profile from a shell that waits for the TeXstudio process.

- Expected Behavior:

  The diagnostic completes, displays its System Report, and leaves TeXstudio running.

- Basis for Expected Behavior:

  The built-in Help command is named Check LaTeX Installation. Issue #4665 states that this action should generate and show a System Report; the process and menu worked before the target click.

- Actual Behavior:

  The first TeXstudio process (PID 167138) disappeared after the menu action. A second isolated process (PID 167908) also disappeared, and its waiting shell recorded TARGET_EXIT=139, consistent with a segmentation fault. No System Report panel appeared in either target sequence.

- Affected Workflow and User Impact:

  The installation diagnostic closes the editor instead of producing a report; work open in that process could be lost.

- Reproducibility:
  Consistently reproducible

### BUG-020: Renaming a user build menu entry resets it to a numbered label

- Verification Method: `execution in the test virtual machine`

- Environment and Preconditions:

  Pinned TeXstudio 4.9.8 (commit 29e4e86698219bed7552e3b72fb4d9391e8a4779) on Ubuntu 22.04.3/Xorg in a fresh isolated profile. Enable Show Advanced Options and create Build > User Commands > user0 with echo OFF019_TEST.

- Steps to Reproduce:

  1. Open Options > Configure TeXstudio > Menus > Tools > User and locate txs:///user0, initially named 1:.
  2. Double-click its name, enter OFF019 Custom Build and commit the cell edit. Confirm the row shows the new label, then click OK.
  3. Reopen the same Menus page and inspect that row. Also inspect Tools > User in the main window.

- Expected Behavior:

  The custom name remains assigned to txs:///user0 after accepting the configuration and appears in the actual User submenu.

- Basis for Expected Behavior:

  The advanced Menus page exposes the Name cell as editable and the complete #2563 issue reports this exact operation. The real user command remained configured across a restart, so this is label persistence rather than disappearance of the command.

- Actual Behavior:

  The row displayed OFF019 Custom Build before OK. Immediately after reopening it displayed 1: beside txs:///user0; Tools > User also displayed 1:. The echo OFF019_TEST command remained in Build after a restart.

- Affected Workflow and User Impact:

  Custom build commands lose their descriptive menu names and become difficult to distinguish by purpose.

- Reproducibility:
  Consistently reproducible

### BUG-021: Symbols pane suggests textcomp for a core LaTeX symbol

- Verification Method: `execution in the test virtual machine`

- Environment and Preconditions:

  Pinned TeXstudio 4.9.8, commit 29e4e86698219bed7552e3b72fb4d9391e8a4779, on Ubuntu 22.04.3/Xorg with TeX Live 2022. Open the Symbols pane in a fresh isolated profile.

- Steps to Reproduce:

  1. Set the Symbols category to All and type textln into its search field.
  2. Hover the lone textlnot symbol and read its tooltip.
  3. Compile issue-4715-textlnot.tex with pdflatex -interaction=nonstopmode -halt-on-error, without adding textcomp to the preamble.

- Expected Behavior:

  The tooltip should not present textcomp as the package for textlnot when the installed LaTeX core provides the command without it.

- Basis for Expected Behavior:

  The same command in the package-free control compiled successfully, and the complete #4715 discussion includes a maintainer suggestion to remove obsolete textcomp package attributes from these symbol entries.

- Actual Behavior:

  The pinned GUI tooltip displays Command: \textlnot and Package: textcomp. The exact package-free article compiled with exit code zero and produced a PDF. The fixed XML entry for textlnot contains <name>textcomp</name>.

- Affected Workflow and User Impact:

  Users reading the symbol hint may add an unnecessary package while writing ordinary LaTeX text.

- Reproducibility:
  Consistently reproducible

### BUG-022: Custom multi-column type triggers false excess-column errors

- Verification Method: `execution in the test virtual machine`

- Environment and Preconditions:

  Pinned TeXstudio 4.9.8, commit 29e4e86698219bed7552e3b72fb4d9391e8a4779, on Ubuntu 22.04.3/Xorg with the installed tabu package. Use the included six-cell article defining K as X[c]X[c]X[c].

- Steps to Reproduce:

  1. Open issue-743-custom-columns.tex and inspect the six-cell row under the K|K column specification.
  2. Hover an orange-marked ampersand and read its tooltip.
  3. Open issue-743-explicit-control.tex, which expands K|K to six explicit X[c] columns but keeps the same six-cell row; compare the markings.
  4. Compile both files with pdflatex -interaction=nonstopmode -halt-on-error.

- Expected Behavior:

  The editor recognizes six expanded columns and does not mark any of the five valid separators as excess columns.

- Basis for Expected Behavior:

  The custom K definition expands to three X columns, making K|K six columns. The explicit six-X control is equivalent, and real pdflatex compiled both without errors.

- Actual Behavior:

  At least two ampersands in the K|K file were marked orange; hovering one showed 'more cols in tabular than specified'. All five separators in the explicit six-X control had ordinary blue styling. Both files compiled to one-page PDFs.

- Affected Workflow and User Impact:

  A valid table receives false syntax errors, making real column mistakes harder to identify.

- Reproducibility:
  Consistently reproducible

### BUG-023: Line-break optional bracket inserts a math closing delimiter

- Verification Method: `execution in the test virtual machine`

- Environment and Preconditions:

  Pinned TeXstudio 4.9.8 on Ubuntu 22.04.3/Xorg with automatic bracket completion enabled. Start an empty editor document.

- Steps to Reproduce:

  1. Type test, then two backslashes followed by an opening square bracket, yielding the TeX line-break prefix test\\[.
  2. Copy the entire editor line and inspect its exact characters.
  3. In a separate empty document, type test followed by one backslash and an opening square bracket as the math-delimiter control.

- Expected Behavior:

  The two-backslash line-break prefix remains available for an optional vertical-space argument; TeXstudio should not append a math closing delimiter. The one-backslash math prefix may be paired with \].

- Basis for Expected Behavior:

  In TeX syntax, \\ followed by [ starts an optional argument to a line break, while \[ starts display math. The single-backslash control confirms the editor's intentional math pairing behavior.

- Actual Behavior:

  The target line copied from the pinned editor was exactly test\\[\], including an extra math closing delimiter. The single-backslash control copied as test\[\], its appropriate math pair.

- Affected Workflow and User Impact:

  Typing an optional argument after a TeX line break inserts an unrelated closing display-math command into source text.

- Reproducibility:
  Consistently reproducible

### BUG-024: Duplicate Line also copies the unselected endpoint line

- Verification Method: `execution in the test virtual machine`

- Environment and Preconditions:

  Pinned TeXstudio 4.9.8 on Ubuntu 22.04.3/Xorg. Open the five-line fixture and select from the beginning of bravo through the newline after charlie, ending at column zero of delta.

- Steps to Reproduce:

  1. Open issue-128-duplicate.tex and select the 12 characters bravo\ncharlie\n, with the caret at the start of delta.
  2. Use Edit > Line Operations > Duplicate Line, then save and inspect the resulting file.
  3. Repeat on a fresh copy with the selection ending at the final character of charlie, leaving its newline unselected.

- Expected Behavior:

  Only bravo and charlie are duplicated; delta contains no selected characters and should remain once.

- Basis for Expected Behavior:

  The status bar reports Selected: 12, and the highlight covers bravo and charlie plus their line endings, ending before delta. The same command duplicates only those two lines when the endpoint is at the end of charlie. The earlier issue #128 concerns selection behavior after Duplicate Line, but does not establish this exact endpoint result.

- Actual Behavior:

  The saved target output is alpha, bravo, charlie, delta, bravo, charlie, delta. Delta is duplicated despite having no selected characters. The control produces alpha, bravo, charlie, bravo, charlie, delta.

- Affected Workflow and User Impact:

  Duplicating a selected block can silently add a following source line to the document.

- Reproducibility:
  Consistently reproducible

### BUG-025: External TeX file drop inserts an include instead of opening the file

- Verification Method: `execution in the test virtual machine`

- Environment and Preconditions:

  Pinned TeXstudio 4.9.8 on Ubuntu 22.04.3/Xorg, with a document open. Nautilus displays the separate issue-4644-external.tex file in a one-file directory.

- Steps to Reproduce:

  1. Open issue-4644-open-editor.tex in TeXstudio and the external TeX file in Nautilus.
  2. Drag the external file icon from Nautilus onto the TeXstudio editor area and release it.
  3. Inspect the active tab and save the original document to check its exact contents.

- Expected Behavior:

  Dropping a TeX file from an external file manager opens that file in a TeXstudio editor tab, leaving the current document unchanged.

- Basis for Expected Behavior:

  The complete #4644 report describes the external-file opening workflow. The later #4645 fix explicitly distinguishes external drops from internal Files-pane drops and restores opening on external drops; it landed after the pinned commit.

- Actual Behavior:

  No new editor tab opened. The current document became modified and its saved first line was \include{../drop-case/drop4644.tex}.

- Affected Workflow and User Impact:

  A user importing a TeX file through the desktop file manager edits the wrong document and may inadvertently include unrelated source.

- Reproducibility:
  Consistently reproducible

### BUG-026: Manually entered key value opens an empty automatic completion list

- Verification Method: `execution in the test virtual machine`

- Environment and Preconditions:

  Pinned TeXstudio 4.9.8 on Ubuntu 22.04.3/Xorg. The fancyvrb completion file is active for the saved article fixture, and ordinary automatic completion is enabled.

- Steps to Reproduce:

  1. Open issue-4595-enum.tex, place the caret inside the empty \fvset{} braces, and type frame=s without accepting a key completion.
  2. Inspect the automatically opened suggestion list, then press Escape followed by Ctrl+Space at the same caret position.
  3. On a fresh copy, type fra, accept the suggested frame= with Return, and type s; compare the automatic value list.

- Expected Behavior:

  Typing s after a manually entered frame= key should offer the same valid enum value single as completion after the key name is accepted from the popup.

- Basis for Expected Behavior:

  The loaded fancyvrb completion definition declares frame values including single. Ctrl+Space at the same caret shows single, and accepting frame= from key completion then typing s automatically shows single. The key's value set is therefore present and reachable.

- Actual Behavior:

  The target automatic popup contained no rows after manual frame=s. Ctrl+Space immediately showed single; the completed-key control also automatically showed single after typing s. Both saved files contain the same \fvset{frame=s} text.

- Affected Workflow and User Impact:

  Authors who type a known key and equals sign themselves lose automatic enum guidance and must invoke completion manually.

- Reproducibility:
  Consistently reproducible

### BUG-027: Block cursor edits the wrong column on a line containing a BMP Unicode symbol

- Verification Method: `execution in the test virtual machine`

- Environment and Preconditions:

  Pinned TeXstudio 4.9.8 on Ubuntu 22.04.3/Xorg with Qt 5.15.3. Open the five-line Unicode fixture; four lines use astral double-struck letters and the third uses the BMP character U+2102 (double-struck C).

- Steps to Reproduce:

  1. Open unicode2427.tex, which repeats the same \newunicodechar{symbol}{\mathds{letter}} shape on five lines.
  2. Hold Ctrl+Alt and drag a block cursor down the visual column between the first closing brace and second opening brace, from line 1 to line 5.
  3. Type Q and save. Compare the five insertion points in the saved text.

- Expected Behavior:

  The same visual block-cursor column should place Q between the two brace groups on every line.

- Basis for Expected Behavior:

  The pinned editing manual describes Ctrl+Alt drag as a block cursor that adds text on every row. The five lines have the same visible command shape and target column. Four astral-symbol lines serve as a control for the BMP-symbol third line; upstream issue #2427 describes this same Unicode column offset.

- Actual Behavior:

  The saved first, second, fourth and fifth lines contain }Q{, while the third line contains {Q\mathds{C}}. The third insertion shifted one character to the right into the second brace group, despite one common block-cursor drag.

- Affected Workflow and User Impact:

  Column edits across Unicode definitions can silently put inserted text inside a different argument on one row.

- Reproducibility:
  Consistently reproducible

### BUG-028: Closing a searched file leaves a counted result node with blank children

- Verification Method: `execution in the test virtual machine`

- Environment and Preconditions:

  Pinned TeXstudio 4.9.8 on Ubuntu 22.04.3/Xorg. The saved search fixture has three lines containing SEARCH3375 and another document can be opened after it is closed.

- Steps to Reproduce:

  1. Open search3375.tex, search SEARCH3375 in the Find bar, and click Extended Search; confirm three visible matching rows in Search Results.
  2. Close the search3375.tex editor tab, open a different document, and move the pointer over Search Results to let the result tree refresh.
  3. Expand the remaining File closed (3) node and click the first child row.

- Expected Behavior:

  When the searched file is closed, invalid result entries and their counted parent should be removed from Search Results; no empty selectable hit should remain.

- Basis for Expected Behavior:

  Upstream issue #3375 explicitly describes the File closed (3) parent with empty children and says the remaining tree items should be removed. Before closing the file, the pinned GUI displayed three real matching rows with their source lines, so the later blank row is not an empty-search result.

- Actual Behavior:

  After the other document opened, Search Results changed to File closed (3). Expanding it revealed an empty child row that could be selected, while the three formerly visible match texts were gone. The counted, unusable result node remained on screen.

- Affected Workflow and User Impact:

  A user reviewing search results after closing a document sees a misleading hit count and can select results with no usable location or excerpt.

- Reproducibility:
  Consistently reproducible

### BUG-029: Issues panel silently drops the middle of a multiline package error

- Verification Method: `execution in the test virtual machine`

- Environment and Preconditions:

  Pinned TeXstudio 4.9.8 on Ubuntu 22.04.3/Xorg with a working pdfLaTeX installation. The minimal fixture uses PackageError with a four-line message and no package dependency.

- Steps to Reproduce:

  1. Open package658.tex and press F6 to compile it with pdfLaTeX.
  2. Inspect the resulting error row in the Issues panel and hover the marked source line for the full GUI tooltip.
  3. Compare both GUI texts with the package658.log generated by that same compilation, especially the middle lines beginning sed do eiusmod and adminim veniam.

- Expected Behavior:

  The Issues text should preserve the useful middle of a multiline package error or visibly mark intentional truncation, so it does not present a silently spliced message.

- Basis for Expected Behavior:

  The generated TeX log contains the complete package error across lines 49-52. Upstream issue #658 supplies the same PackageError input and explicitly identifies the missing middle lines in TeXstudio's Issues panel as an error-reporting defect.

- Actual Behavior:

  The Issues row and source tooltip join the opening Lorem ipsum sentence directly to odo consequat and the source echo exeacommodo consequat}{}; the sed do eiusmod and adminim veniam message content is absent, with no ellipsis. The same-run .log retains that content.

- Affected Workflow and User Impact:

  A user diagnosing a package failure can miss the portion of the error that explains the cause and may read a misleadingly joined message.

- Reproducibility:
  Consistently reproducible

### BUG-030: A project-local document class is incorrectly marked as not found

- Verification Method: `execution in the test virtual machine`

- Environment and Preconditions:

  Pinned TeXstudio 4.9.8 on Ubuntu 22.04/Xorg test VM with TeX Live installed. The root document and off019custom.cls are in the same /home/qa/work directory. The article-control.tex document is in that directory as a standard-class control.

- Steps to Reproduce:

  1. Open full-s-1838-root.tex with off019custom.cls beside it in the pinned TeXstudio GUI and hover the class name in the documentclass command.
  2. In the same directory, run kpsewhich off019custom.cls and compile the root document with pdflatex.
  3. Open the article-class control in the same TeXstudio instance and hover article in its documentclass command.

- Expected Behavior:

  A class that TeX resolves from the project directory and uses to compile the document should not be labeled missing by the editor.

- Basis for Expected Behavior:

  TeXstudio's article tooltip recognizes the standard class; kpsewhich resolves ./off019custom.cls and the same input compiles successfully. Upstream issue #1838 describes the same root-directory class lookup discrepancy.

- Actual Behavior:

  The custom class tooltip states 'Class: off019custom (not found)'. The pdflatex run exits 0 with a one-page PDF, while the article control tooltip names article without a missing marker.

- Affected Workflow and User Impact:

  Users editing a working project-local class receive a false missing-class warning and may waste time changing a valid project layout.

- Reproducibility:
  Consistently reproducible
