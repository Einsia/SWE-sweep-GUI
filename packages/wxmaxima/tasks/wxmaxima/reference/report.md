# Bug QA Report

## Basic Information

- Software Under Test: wxMaxima
- Software Version: 26.10.0, fixed commit 4a828c8311e1dc7f79bd506381dac417d0e9ed3e
- Shared Test Environment: Ubuntu 22.04 on Xorg, Maxima 5.45.1 and wxWidgets 3.2.6. Findings distinguish the pinned wxMaxima GUI from supported export and command-line controls. A dependency-configuration check using wxWidgets 3.3.2 and CMake 3.22.1 was separate and did not replace the tested wxMaxima runtime.

## Bug List

- Unicode fixture notation: The `\u` escapes below denote literal Unicode characters in the observed Japanese labels.

### BUG-001: Matrix power and ordinary power become indistinguishable in worksheet output and HTML export

- Verification Method: execution in the test virtual machine

- Environment and Preconditions:
  A fresh wxMaxima batch worksheet uses Maxima 5.45.1. B and n are unbound symbols. The worksheet contains B^^n; and B^n; in separate input cells.

- Steps to Reproduce:
  1. Save the attached 0009_matrix_power.wxm worksheet, which evaluates B^^n; followed by B^n; and calls wxworksheettohtml on the same worksheet.
  2. Run /opt/swe-gui/recipe/launch.sh --batch --open=/home/qa/work/batch-cases/0009_matrix_power.wxm in the fixed-build desktop environment, then open the generated 0009_matrix_power.html.
  3. Compare the MathML equations labelled (%o1) and (%o2). As a semantic control, run tex(B^^n); and tex(B^n); in Maxima 5.45.1.
  4. As a GUI comparison, open the attached 1657_tall_power.wxmx in the same fixed launcher and compare the saved outputs for B^^n and B^n; the source worksheet and its HTML export are also attached.

- Expected Behavior:
  The worksheet and exported equation for matrix power B^^n must retain a visible or encoded distinction from ordinary power B^n, so a reader can identify the different operations.

- Basis for Expected Behavior:
  Maxima uses ^^ for matrix power and ^ for ordinary power. On this backend, tex(B^^n) produces B^{\langle n\rangle} while tex(B^n) produces B^{n}; the distinction is also described in wxMaxima issue #1005 and its subsequent fix PR #2605.

- Actual Behavior:
  The exported (%o1) and (%o2) contain identical MathML, <msup><mi>B</mi><mi>n</mi></msup>. The ordinary-power control is unchanged, but the matrix-power distinction is absent. The batch ended normally. This check covers the built-in HTML export; it does not establish a separate interactive-screen or reload observation. A separate fixed-build worksheet evaluated B^^n and B^n, exported byte-identical MathML for their outputs, and reopened in the real GUI with visually indistinguishable outputs. Tall-exponent matrix powers also lack brackets in that GUI, but the distinct source claim about bracket height was not assessed because no brackets appeared.

- Affected Workflow and User Impact:
  A user publishing the worksheet as HTML cannot distinguish a matrix power from an ordinary power by the exported equations, although the two inputs request different operations.

- Reproducibility:
  Consistently reproducible

### BUG-002: GUI-saved answers make a wxm worksheet unreadable by Maxima

- Verification Method: execution in the test virtual machine

- Environment and Preconditions:
  wxMaxima 26.10.0 at the fixed commit runs on Ubuntu 22.04/Xorg with Maxima 5.45.1. A fresh worksheet contains asksign(x);, and the interactive question is answered positive.

- Steps to Reproduce:
  1. Evaluate asksign(x); in wxMaxima, answer positive;, and save the worksheet as known-answer.wxm.
  2. Inspect the saved file: it contains the question/answer markers and a raw <math> question block. The attached file is the GUI-created fixture.
  3. In a fresh Maxima 5.45.1 session run batch("known-answer.wxm")$ and answer positive; when asked. Repeat in another fresh session with load("known-answer.wxm")$.
  4. As a control, run the attached known-answer-control.wxm with the same asksign(x); input but without the stored question/answer blocks, supplying positive; to its normal prompt.

- Expected Behavior:
  Both Maxima loading commands should read the GUI-saved worksheet without treating stored question metadata as Maxima input.

- Basis for Expected Behavior:
  The fixed-commit wxMaxima manual, File Formats > .wxm, says Maxima versions above 5.38 can read .wxm with load(), while warning that questions are problematic. The ordinary file-format invariant is that wxMaxima's saved question metadata must not become executable Maxima syntax. Issue #2014 identifies asksign as an affected command.

- Actual Behavior:
  The GUI-saved file contains <math><st>Is </st>... in its question block. After positive; is supplied, batch() prints 'incorrect syntax: < is not a prefix operator' at <m. load() reports the same parser error. The control has no such syntax error; batch() continues through the file. The question prompt itself is expected and is not the failure.

- Affected Workflow and User Impact:
  A user cannot batch-load a saved interactive worksheet in Maxima without editing the saved question metadata, interrupting reuse of that worksheet as an executable calculation.

- Reproducibility:
  Consistently reproducible

### BUG-003: Quoted 'and' in an error message becomes a logical operator in HTML export

- Verification Method: execution in the test virtual machine

- Environment and Preconditions:
  wxMaxima 26.10.0 at the fixed commit, Maxima 5.45.1, Ubuntu 22.04/Xorg. In a fresh worksheet, a=1 and b=2.

- Steps to Reproduce:
  1. Open the attached 0174_error_text.wxm in fixed-build wxMaxima with --batch --open. It sets a:1$ and b:2$ and evaluates errcatch(error("ERROR: nodes",a,"and",b,"cannot have the same coordinates"));.
  2. The worksheet calls wxworksheettohtml; inspect the error output in 0174_error_text.html, especially the token between 1 and 2.
  3. As a control, run the same error() call in plain Maxima 5.45.1 and inspect its message; the attached 0174_plain_maxima_control.txt records that run. The worksheet's standalone quoted "and" result is another literal-text control.

- Expected Behavior:
  The exported error message reads 'ERROR: nodes 1 and 2 cannot have the same coordinates', preserving the quoted word 'and'.

- Basis for Expected Behavior:
  The input passes 'and' as a quoted string argument to error(); plain Maxima 5.45.1 prints it literally for the identical call. An exported error message should preserve its text.

- Actual Behavior:
  The fixed-build HTML export contains 'ERROR: nodes 1 ⋀ 2 cannot have the same coordinates'; its MathML encodes the conjunction as <mo> ⋀ </mo>. Plain Maxima prints 'and', and the worksheet exports standalone "and" unchanged. The batch completed normally; this observation covers the built-in HTML export.

- Affected Workflow and User Impact:
  A user sharing a worksheet as HTML publishes a changed diagnostic message; readers cannot quote or search for the original error text accurately.

- Reproducibility:
  Consistently reproducible

### BUG-004: Evaluating a comment-only cell makes exported mac files fail to load

- Verification Method: execution in the test virtual machine

- Environment and Preconditions:
  wxMaxima 26.10.0 at the fixed commit on Ubuntu 22.04/Xorg, with Maxima 5.45.1. Open a worksheet containing the input cell /* load(lapack) */ and an ordinary 1+1; cell.

- Steps to Reproduce:
  1. Open 0050_comment_only.wxm in the real wxMaxima GUI. Before evaluation, use File > Export to save 0050_comment_only.mac and load it with Maxima --batch; this is the control.
  2. Click inside the comment-only input and press Ctrl+Enter. The GUI changes that cell to /* load(lapack) */;.
  3. Use File > Export again to save 0050_after_eval.mac. Run Maxima 5.45.1 with --batch=0050_after_eval.mac and inspect the parser output.

- Expected Behavior:
  Evaluating a comment-only cell must not make the exported Maxima script syntactically invalid; Maxima should skip the comment and continue to 1+1;.

- Basis for Expected Behavior:
  The fixed-commit manual describes .mac as ordinary Maxima commands readable with batch() or load(). A trailing semicolon outside a comment has no preceding expression. Issue #2011 reports this exact comment export and load sequence.

- Actual Behavior:
  Before GUI evaluation, the exported file contains /* load(lapack) */ followed by 1+1; and Maxima reads it, producing 2. After GUI evaluation, the exported file contains /* load(lapack) */; followed by 1+1;. Maxima stops at the standalone semicolon with 'incorrect syntax: Premature termination of input at ;.'; it never reaches 1+1.

- Affected Workflow and User Impact:
  A user who comments out a worksheet calculation and then exports it as a Maxima script cannot batch-load the resulting script without manually removing the extra semicolon.

- Reproducibility:
  Consistently reproducible

### BUG-005: Greek names with subscripts remain spelled out in the GUI output

- Verification Method: execution in the test virtual machine

- Environment and Preconditions:
  wxMaxima 26.10.0 at the fixed commit on Ubuntu 22.04/Xorg with Maxima 5.45.1. A worksheet evaluates the unbound symbols omega_n, theta_0, a_n, omega, and theta.

- Steps to Reproduce:
  1. Open the attached 0043_greek_subscripts.wxm with the fixed launcher and evaluate it; the worksheet also calls wxworksheettohtml with wxmx=true.
  2. Open the generated 0043_greek_subscripts.wxmx in the real GUI and re-evaluate the omega_n cell with Ctrl+Enter.
  3. Compare GUI outputs for omega_n and theta_0 with the ordinary-subscript control a_n, then inspect the same outputs in 0043_greek_subscripts.html.

- Expected Behavior:
  Recognized Greek names omega and theta should appear as Greek glyphs in the worksheet output while their n and 0 subscripts remain visible.

- Basis for Expected Behavior:
  Issue #2045 reports this exact Greek-subscript regression from earlier wxMaxima releases. For the identical worksheet, the fixed build's own HTML MathML represents omega_n and theta_0 with the Greek glyphs ω and θ, respectively; the a_n control confirms ordinary subscripts render. Full issue #2045 discussion identifies the regression and a patch; the reporter confirmed the patch in a separate build. That patch commit is not an ancestor of this selected source pin in the saved local graph, so the fixed-build GUI observation remains decisive.

- Actual Behavior:
  The reopened and re-evaluated GUI worksheet displays italic spelled-out omega with subscript n and theta with subscript 0. It also spells out the standalone omega and theta outputs. The same fixture's HTML MathML contains <msub><mi>ω</mi><mi>n</mi></msub> and <msub><mi>θ</mi><mi>0</mi></msub>. The GUI a_n output has an ordinary subscript, so the discrepancy is Greek-name rendering in the GUI.

- Affected Workflow and User Impact:
  A user viewing older symbolic worksheets in wxMaxima sees Greek-indexed variables as spelled-out names, while an HTML export of the same calculation uses conventional Greek notation; this makes worksheet notation inconsistent across views.

- Reproducibility:
  Consistently reproducible

### BUG-006: Noun-form limit outputs omit their formula body or left side in the GUI

- Verification Method: execution in the test virtual machine

- Environment and Preconditions:
  wxMaxima 26.10.0 at fixed commit 4a828c8311e1dc7f79bd506381dac417d0e9ed3e on Ubuntu 22.04/Xorg with Maxima 5.45.1. The attached worksheet contains f(x):=(3*x-1)*exp(-x)+2;, the noun-form limit equation, and u=v; as a normal equation control.

- Steps to Reproduce:
  1. Run the attached 1507_noun_limit.wxm with the frozen launcher in batch mode to create 1507_noun_limit.wxmx and the HTML export; open that archive in a real fixed-build GUI with the same launcher.
  2. In the fresh GUI Maxima session, evaluate the f definition with Ctrl+Enter, then evaluate the exact input 'limit(f(x),x,minf)=limit(f(x),x,minf); with Ctrl+Enter.
  3. Inspect the target output and the u=v control on the same worksheet. Select the target output and invoke Copy as LaTeX; compare the clipboard with the HTML MathML export.
  4. In a separate fresh GUI worksheet, evaluate the unbound noun form 'limit(f(t),t,-inf);, compare x+1 and the installed Maxima CLI, then copy the selected GUI output as LaTeX.

- Expected Behavior:
  The GUI output should display the full noun-form limit left side and its evaluated right side, as the same result data is preserved in LaTeX copy and HTML export. The unbound noun-form variant should also display a nonempty formula body.

- Basis for Expected Behavior:
  Issue #2515 provides the exact two inputs, screenshot claim and full LaTeX-copy control. On the fixed build, the same result exported as HTML includes a limit node and both sides; the selected GUI output copies as a full LaTeX equation. The u=v control confirms an ordinary equation draws both sides. A maintainer comment says a later nightly should resolve the issue, but specifies no selected-pin result. The installed Maxima CLI displays the unbound noun form, while an ordinary x+1 output renders in the same GUI.

- Actual Behavior:
  After defining f and reevaluating the target in the real fixed GUI, its output shows only =−∞; the left-hand limit is absent. Copy as LaTeX from that selected output contains the full limit expression before =−∞, and the HTML MathML includes the limit node. The same worksheet displays both u and v in the ordinary equation. A separate fresh fixed-pin GUI evaluation of the unbound noun form 'limit(f(t),t,-inf); displayed an output label with an empty formula body; Copy as LaTeX of that selected output also had an empty body. The installed Maxima CLI displayed a nonempty expression, and x+1 remained visible in the GUI.

- Affected Workflow and User Impact:
  A user inspecting limit equations in the worksheet cannot see the left-hand expression being compared, even though it remains in the saved output and clipboard. An unbound noun-form variant can leave the formula body entirely blank.

- Reproducibility:
  Consistently reproducible

### BUG-007: Abbreviated derivatives acquire redundant parentheses in products

- Verification Method: execution in the test virtual machine

- Environment and Preconditions:
  wxMaxima 26.10.0 at fixed commit 4a828c8311e1dc7f79bd506381dac417d0e9ed3e on Ubuntu 22.04/Xorg with Maxima 5.45.1. Set derivabbrev:true and declare depends(C,x). B remains an unbound symbol.

- Steps to Reproduce:
  1. Open the attached derivabbrev_product.wxm with /opt/swe-gui/recipe/launch.sh --batch --open=/home/qa/work/gui25/derivabbrev_product.wxm. It evaluates derivabbrev:true$, depends(C,x)$, diff(C,x)*B;, the standalone diff(C,x); control, and ordinary B*C; control, then exports HTML and wxmx.
  2. Open the generated derivabbrev_product.wxmx with the same frozen launcher in the real GUI. Reevaluate the first three input cells in order with Ctrl+Enter and inspect output (%o3).
  3. Inspect output (%o3) in the attached HTML export and compare it with the two worksheet control outputs.
  4. Run the same settings and expressions in the attached same-VM Maxima 5.45.1 text control and compare the 2D product display.

- Expected Behavior:
  The abbreviated derivative should bind like the subscripted C_x that is actually drawn: the product appears as B C_x, as Maxima's own 2D display does, without grouping parentheses around only the derivative.

- Basis for Expected Behavior:
  Issue #640 gives the exact three-line input. Its complete three-comment discussion confirms that this extra grouping occurs in wxMaxima but not Maxima. Fixed-build Maxima 5.45.1 displays B C_x. Post-pin commit 0cb68943 explicitly corrects abbreviated derivative binding powers; the selected pin is its ancestor. This report concerns only issue #640's first notation complaint.

- Actual Behavior:
  The directly reevaluated fixed GUI displays B(C_x) for diff(C,x)*B. The same fixture's HTML MathML wraps C_x in <mrow><mo>(</mo>...<mo>)</mo></mrow>. Its standalone derivative appears as C_x, and ordinary B*C appears as B C. Maxima 5.45.1 shows B C_x for the target. The batch run exited 0.

- Affected Workflow and User Impact:
  Symbolic products with abbreviated derivatives become cluttered with grouping marks absent from Maxima's own notation; long expressions are harder to scan and compare across the two interfaces.

- Reproducibility:
  Consistently reproducible

### BUG-008: Continuous Maxima output starves the GUI and ignores interrupt input

- Verification Method: execution in the test virtual machine

- Environment and Preconditions:
  wxMaxima 26.10.0 at fixed commit 4a828c8311e1dc7f79bd506381dac417d0e9ed3e on Ubuntu 22.04/Xorg with Maxima 5.45.1 (GCL). Use a fresh worksheet and a working Maxima process. The unbounded target needs an external time and process limit.

- Steps to Reproduce:
  1. In a fresh GUI launched through /opt/swe-gui/recipe/launch.sh, evaluate for i:1 thru 20 do disp(i); as a finite output control. Confirm lines 1 through 20, done, and Maxima ready for input.
  2. In the same GUI, evaluate the source's exact for i thru i+1 do disp(i); and watch whether new output paints. Keep a separate process monitor and bound the test externally.
  3. Send Ctrl+G to that window, then try the Maxima menu as a responsiveness probe. Capture the worksheet and status before and after; repeat Ctrl+G if still unresponsive.
  4. After the bounded observation, terminate only the new test GUI and its Maxima child externally if the in-app interrupt was not handled.

- Expected Behavior:
  While Maxima emits a continuous stream, wxMaxima should still paint and handle GUI input so that Ctrl+G can interrupt the calculation.

- Basis for Expected Behavior:
  The finite control establishes ordinary output and readiness. Issue #2594 and all three comments describe the uninterruptible workflow. PR #2598 reports the identical trigger on Linux/GCL/Xvfb and measures event-loop starvation and memory growth; its corrective commit 7a6973df follows the selected pin. A running calculation must leave the user a way to stop it without killing the worksheet externally.

- Actual Behavior:
  The 20-line control completed. With the unbounded target, the worksheet remained at one cell in evaluation queue. The 10:43:30 and 10:43:34 captures were byte-identical after Ctrl+G; the 10:44:05 and 10:44:39 captures were likewise identical despite a Maxima-menu click and second Ctrl+G. The visible output stalled near line 965 while the test GUI used 86.2% CPU and its Maxima child reached 1,293,568 KiB RSS. No in-app interrupt appeared within the roughly 75-second bounded target observation. Both newly launched test processes were then externally terminated.

- Affected Workflow and User Impact:
  A user who starts a noisy long-running calculation cannot interact with the worksheet or interrupt the calculation during the observed window and may have to kill the session, losing unsaved work.

- Reproducibility:
  Consistently reproducible

### BUG-009: Opening an older wxm worksheet decodes literal ampersand entities in text cells

- Verification Method: execution in the test virtual machine

- Environment and Preconditions:
  wxMaxima 26.10.0 at fixed commit 4a828c8311e1dc7f79bd506381dac417d0e9ed3e on Ubuntu 22.04/Xorg with Maxima 5.45.1. The attached minimal .wxm fixture uses the documented batch-file version 1 markers and a 26.08.0 Created-with header; it contains separate text cells with literal Q&amp;A and Q&A.

- Steps to Reproduce:
  1. Inspect the attached legacy-26.08-literal-entity.wxm: its first text cell literally contains Q&amp;A, and its second text cell contains Q&A. This is a hand-constructed legacy-format fixture, not a captured 26.08 GUI save.
  2. Open that exact file using the selected build and /opt/swe-gui/recipe/launch.sh --open=... on the fixed desktop.
  3. Compare the two visible text cells. Select the first cell text and copy it; inspect the attached clipboard text.
  4. As controls, run Maxima 5.45.1 batch() on the same file, and open the attached 26.10 GUI-saved text-roundtrip.wxm, whose encoded Q&amp;A represents authored Q&A.

- Expected Behavior:
  The old-format text cell containing literal Q&amp;A remains distinct from the ordinary Q&A cell when read by the current GUI. The new-format encoded Q&amp;A control should decode to its authored Q&A.

- Basis for Expected Behavior:
  PR #2593 explicitly says that older .wxm files were not entity-encoded and that a literal &amp; in such a file must stay literal; the repair adds version-aware handling after the selected pin. The original #1907 discussion explains the .wxm comment markers and later entity scheme. The same fixture is accepted by Maxima batch(), so it is syntactically valid as a worksheet input file.

- Actual Behavior:
  The fixed GUI shows Q&A for both distinct legacy text cells. Copying the first cell yields Q&A, losing the literal amp; sequence from the source text. Maxima batch() reads the file without syntax error. The current-format GUI-saved control also shows Q&A, which is correct for its newer encoded representation.

- Affected Workflow and User Impact:
  Documentation or worksheet text containing a literal HTML entity in a pre-26.09 .wxm file is displayed and copied as different text in the current GUI, so readers cannot distinguish it from an ordinary ampersand.

- Reproducibility:
  Consistently reproducible

### BUG-010: Installed man page gives an invalid --eval command-line form

- Verification Method: execution in the test virtual machine

- Environment and Preconditions:
  wxMaxima 26.10.0 at fixed commit 4a828c8311e1dc7f79bd506381dac417d0e9ed3e on Ubuntu 22.04/Xorg. Use the installed wxmaxima.1 from this exact build and the frozen /opt/swe-gui/recipe/launch.sh entry point. The attached one_plus_one.wxm is a small valid worksheet.

- Steps to Reproduce:
  1. Read the installed wxmaxima.1 OPTIONS entry for -e, --eval; it states --eval=<str>. The attached copy is from the fixed VM.
  2. Run /opt/swe-gui/recipe/launch.sh --eval=/home/qa/output/verification/cli-doc/one_plus_one.wxm and record the exit status and stderr.
  3. As a control, run /opt/swe-gui/recipe/launch.sh --eval --batch --open=/home/qa/output/verification/cli-doc/one_plus_one.wxm against the same file; inspect the exported one_plus_one.html and the --help output.

- Expected Behavior:
  The installed man page should give a command form accepted by the installed wxMaxima parser, so a user can open and evaluate a worksheet by following it.

- Basis for Expected Behavior:
  The fixed build installs wxmaxima.1 with --eval=<str>, while its own --help and pinned src/main.cpp define --eval as a switch and --open as the file-taking option. A later source commit, 456cbd96, explicitly identifies this man-page drift and corrects it; the fixed pin is its ancestor. The expected form is also confirmed by the same-file runtime control.

- Actual Behavior:
  The documented --eval=<file> form exits 1 before opening the file and prints "Unexpected characters following option 'eval'." The --eval --batch --open=<file> control exits 0 and exports the result of 1+1 as 2. The mismatch is in the installed documentation; no calculation failure is claimed.

- Affected Workflow and User Impact:
  A user or script author following the installed manual cannot launch worksheet evaluation with the documented argument syntax and must discover the actual switch and file option elsewhere.

- Reproducibility:
  Consistently reproducible

### BUG-011: Installed man page names the wrong stream for --pipe messages

- Verification Method: execution in the test virtual machine

- Environment and Preconditions:
  wxMaxima 26.10.0 at fixed commit 4a828c8311e1dc7f79bd506381dac417d0e9ed3e on Ubuntu 22.04/Xorg with Maxima 5.45.1. The installed wxmaxima.1 says --pipe sends Maxima messages to stdout. Use the frozen /opt/swe-gui/recipe/launch.sh and the attached cli-pipe-case.wxm.

- Steps to Reproduce:
  1. Read the installed wxmaxima.1 --pipe entry, then inspect the same build's --help entry.
  2. Run /opt/swe-gui/recipe/launch.sh --pipe --batch --open=/home/qa/output/verification/cli-pipe-system/cli-pipe-case.wxm with stdout and stderr captured separately. The first cell calls Maxima system("echo PIPE_SENTINEL >&2").
  3. Run the identical file without --pipe as a control, again capturing both streams. Inspect the recorded stdout, stderr and exit files for both commands.

- Expected Behavior:
  Following the installed man page, a Maxima message forwarded by --pipe should arrive on wxMaxima stdout, where scripts can capture it.

- Basis for Expected Behavior:
  The installed fixed-build man page explicitly says "Pipe messages from Maxima to stdout." The same build's --help and pinned source describe stderr, and later commit 456cbd96 identifies and corrects the documentation drift. The target/control run directly establishes which captured stream receives a Maxima raw-stderr message.

- Actual Behavior:
  With --pipe, stdout contains 0 bytes and stderr contains "Message from maxima's stderr stream: PIPE_SENTINEL". Without --pipe, neither captured stream contains the sentinel. Both processes were externally stopped after 30 seconds (exit 124); no worksheet completion or HTML result is claimed. The observed defect is the man-page stream promise, not routing to stderr itself.

- Affected Workflow and User Impact:
  A script following the installed manual and reading wxMaxima stdout misses forwarded Maxima diagnostic messages, even when --pipe receives them.

- Reproducibility:
  Consistently reproducible

### BUG-012: Czech configuration contains Catalan labels for two settings

- Verification Method: execution in the test virtual machine

- Environment and Preconditions:
  wxMaxima 26.10.0 at fixed commit 4a828c8311e1dc7f79bd506381dac417d0e9ed3e on Ubuntu 22.04/Xorg. The frozen launcher runs with a process-local cs_CZ.UTF-8 locale and Maxima 5.45.1; no global preferences are changed.

- Steps to Reproduce:
  1. Start the fixed /opt/swe-gui/recipe/launch.sh with LOCPATH pointing to an installed cs_CZ.UTF-8 locale, and LANG=cs_CZ.UTF-8, LC_ALL=cs_CZ.UTF-8, LANGUAGE=cs. Open the attached 1577_cs_option.wxm.
  2. Confirm Czech is active from Soubor/Upravit menus and the Jazyk/Hodnota labels, then choose Upravit > Nastavení and open the Maxima category.
  3. Scroll to Maxima usage and read the checkbox corresponding to Abort evaluation on error. Compare the same checkbox in the normal English fixed-GUI window.
  4. In the same Czech GUI, open Export > LaTeX and inspect the Additional lines for the TeX preamble field label.

- Expected Behavior:
  The Czech-language configuration should label Abort evaluation on error in Czech, for example the Přerušit vyhodnocování při chybě replacement supplied by PR #2627. The TeX preamble setting should also have a Czech label.

- Basis for Expected Behavior:
  PR #2627 identifies the active cs.po entry as Catalan rather than Czech and gives its corrected Czech text. The English fixed GUI identifies the same checkbox as Abort evaluation on error.

- Actual Behavior:
  Despite Czech menus and neighboring labels, the checkbox reads Aturar l'avaluació en cas d'error. The English control reads Abort evaluation on error. The fixed deployed Czech catalog contains the same wrong active translation. In Export > LaTeX, the preamble field reads 'Línies addicionals per al preàmbul TeX', another Catalan label in the Czech interface.

- Affected Workflow and User Impact:
  A Czech user configuring how wxMaxima handles calculation errors encounters a foreign-language setting label and cannot rely on localized wording to understand the option. The export setting has the same localization problem.

- Reproducibility:
  Consistently reproducible

### BUG-013: Galician Zoom Out menu uses a Spanish label

- Verification Method: execution in the test virtual machine

- Environment and Preconditions:
  wxMaxima 26.10.0 at fixed commit 4a828c8311e1dc7f79bd506381dac417d0e9ed3e on Ubuntu 22.04/Xorg. The frozen launcher runs with process-local gl_ES.UTF-8 and LANGUAGE=gl; the fixed Galician wxMaxima catalog is installed.

- Steps to Reproduce:
  1. Start /opt/swe-gui/recipe/launch.sh with gl_ES.UTF-8 for LANG and LC_ALL and gl for LANGUAGE, then open the attached 1580_gl_zoom.wxm. Dismiss the initial standard-wxWidgets-catalog information dialog if it appears.
  2. Confirm Galician UI is active from Arquivo, Editar and Ver, then open Ver and inspect the two zoom commands with Ctrl++ and Ctrl+- shortcuts.
  3. Compare the zoom-out label with PR #2630, which identifies its Spanish form and supplies the Galician replacement Reducir.

- Expected Behavior:
  The Galician Zoom Out command should use the Galician label Reducir, as specified by PR #2630.

- Basis for Expected Behavior:
  PR #2630 explicitly identifies Disminuir as the Spanish wording in the Galician zoom-out menu and gives Reducir as its replacement. The neighboring active Galician zoom-in command says Ampliar.

- Actual Behavior:
  The real Galician Ver menu displays Ampliar with Ctrl++ and Disminuir with Ctrl+-. The active deployed Zoom Ou&t catalog entry also translates to Disminuir.

- Affected Workflow and User Impact:
  A Galician user sees a Spanish command name in an otherwise Galician menu, obscuring the localized wording for reducing worksheet scale.

- Reproducibility:
  Consistently reproducible

### BUG-014: Installed man page omits the --debug switch needed for its exit-status guidance

- Verification Method: execution in the test virtual machine

- Environment and Preconditions:
  wxMaxima 26.10.0 at fixed commit 4a828c8311e1dc7f79bd506381dac417d0e9ed3e, installed on Ubuntu 22.04/Xorg. Read the English wxmaxima.1 installed with this build and use /opt/swe-gui/recipe/launch.sh.

- Steps to Reproduce:
  1. Read the installed wxmaxima.1 OPTIONS section and look for the --debug switch.
  2. Read the same page's EXIT STATUS entry for code 95, which says embedded-image decode or render failures are checked only with --debug.
  3. Run /opt/swe-gui/recipe/launch.sh --help and confirm --debug appears as a switch. Run /opt/swe-gui/recipe/launch.sh --debug --version as a parser control; it exits 0 and prints the fixed version.

- Expected Behavior:
  The installed man page should define --debug in OPTIONS when it directs readers to use that switch for the exit-status 95 diagnostic check.

- Basis for Expected Behavior:
  The same fixed build's command-line help lists --debug as 'Enable costly debug checks', and its parser accepts the switch. The manual itself references --debug as necessary for a documented exit status.

- Actual Behavior:
  The installed man page has no --debug entry anywhere in OPTIONS, although EXIT STATUS mentions it for code 95. The fixed launcher accepts --debug --version and prints wxMaxima 26.10.0 (Git version: 4a828c8). The --help output also lists --single_process, --single_thread and --wxmathml-lisp, which the man page omits; those omissions are treated as variants of the same incomplete option list, not separate bugs.

- Affected Workflow and User Impact:
  A user relying on the installed man page to diagnose embedded-image batch failures cannot find the switch that the same page says enables the relevant check.

- Reproducibility:
  Consistently reproducible

### BUG-015: Catalan Zoom In and Zoom Out menu help describe the opposite direction

- Verification Method: execution in the test virtual machine

- Environment and Preconditions:
  wxMaxima 26.10.0 at fixed commit 4a828c8311e1dc7f79bd506381dac417d0e9ed3e on Ubuntu 22.04/Xorg. Start the frozen launcher in a process-local ca_ES.UTF-8 locale with the fixed Catalan catalog installed. A worksheet is open and the status bar is visible.

- Steps to Reproduce:
  1. Start /opt/swe-gui/recipe/launch.sh with LOCPATH pointing to ca_ES.UTF-8, LANG=ca_ES.UTF-8, LC_ALL=ca_ES.UTF-8 and LANGUAGE=ca. Open the attached 1579_ca_zoom.wxm and confirm Catalan UI from Fitxer, Edita and Veure.
  2. Open Veure (View), hover over Zoom In without clicking, and read the status-bar help at the bottom of the window.
  3. Hover over Zoom Out in the same menu and read its status-bar help. Compare the two help strings with the menu command directions; the attached fixed-pin source shows Zoom In adds 0.1 to zoom and Zoom Out subtracts 0.1.

- Expected Behavior:
  Zoom In should describe increasing zoom by 10% (Amplia 10%); Zoom Out should describe decreasing zoom by 10% (Redueix 10%).

- Basis for Expected Behavior:
  The fixed source binds the two 10% strings as help text to wxID_ZOOM_IN and wxID_ZOOM_OUT and the handlers respectively add and subtract 0.1. PR #2629 identifies the Catalan translations as reversed and supplies their intended directions.

- Actual Behavior:
  With Zoom In highlighted, the real status bar reads Redueix 10%. With Zoom Out highlighted, it reads Amplia 10%. The deployed Catalan catalog maps 'Zoom in 10%' to Redueix 10% and 'Zoom out 10%' to Amplia 10%. The visible menu titles remain English in this locale; the observed failure is the reversed status-bar help, not reversed zoom behavior.

- Affected Workflow and User Impact:
  A Catalan user reading the status-bar description before changing worksheet scale is told that each zoom command will move in the opposite direction.

- Reproducibility:
  Consistently reproducible

### BUG-016: Bash completion hides --open after the batch switch

- Verification Method: execution in the test virtual machine

- Environment and Preconditions:
  Selected wxMaxima 26.10.0 build at commit 4a828c8311e1dc7f79bd506381dac417d0e9ed3e, installed on the Ubuntu 22.04 VM with its packaged Bash completion at /opt/swe-gui/app/share/bash-completion/completions/wxmaxima and system bash-completion helpers. The fixed launcher reports -b/--batch as a switch and -o/--open=<str> as a separate option.

- Steps to Reproduce:
  1. Run the attached check-batch-completion.sh in the selected VM. It sources the system Bash completion helpers and the installed wxmaxima completion. Its only stub is compopt, which adjusts insertion spacing but requires an interactive Readline context; the installed _wxmaxima candidate generator is unchanged.
  2. For the control, set COMP_WORDS to (wxmaxima --o), COMP_CWORD=1 and COMP_LINE='wxmaxima --o'; invoke _wxmaxima and inspect COMPREPLY.
  3. For the target, set COMP_WORDS to (wxmaxima -b --o), COMP_CWORD=2 and COMP_LINE='wxmaxima -b --o'; invoke the same function and compare COMPREPLY. Check the fixed launcher's --help for -b and --open meanings.

- Expected Behavior:
  After a no-argument -b/--batch switch, typing --o should still offer the independent --open= option, as it does without -b.

- Basis for Expected Behavior:
  The selected launcher's --help lists '-b, --batch' with no value and '-o, --open=<str>' as a separate option; existing fixed-build batch work uses --batch together with --open. PR #2613 later identifies the Bash completion's assumption that -b expects a file as a drift from the command-line contract.

- Actual Behavior:
  The installed completion returns control: count=1 <--open=>, but after_batch: count=0 <>. Its '--batch|-b' branch calls _filedir and returns before reaching option completion, so the --open option disappears. The CLI parser itself was not shown to reject --open after -b.

- Affected Workflow and User Impact:
  A user composing a batch command cannot discover or insert --open through Bash completion immediately after -b, even though --open is the file option for that workflow.

- Reproducibility:
  Consistently reproducible

### BUG-017: Pasting into an existing input cell can be lost without a save warning

- Verification Method: execution in the test virtual machine

- Environment and Preconditions:
  Selected wxMaxima 26.10.0 at fixed commit 4a828c8311e1dc7f79bd506381dac417d0e9ed3e on Ubuntu 22.04/Xorg. Open the attached original.wxm with an existing input cell a:1;. The X11 clipboard contains the ASCII character 2.

- Steps to Reproduce:
  1. Open original.wxm in the fixed launcher. Click inside a:1;, position the caret just before its semicolon, and press Ctrl+V to insert clipboard text 2. The visible cell becomes a:12;.
  2. Observe the window title, press Ctrl+S, and compare the on-disk .wxm with original.wxm. Close this window and reopen the same file.
  3. As a matched control, click at the same position in the reopened a:1; input, type 2 on the keyboard, inspect the title, press Ctrl+S, and inspect the saved file.

- Expected Behavior:
  Pasting into an existing cell should mark the worksheet modified, and Ctrl+S should persist the inserted character just as direct typing does.

- Basis for Expected Behavior:
  The saved .wxm represents the visible input cell. Direct typing at the same caret position marks the document dirty and saves it, while issue #663 explicitly reports that paste into an existing cell is omitted from dirty-state tracking.

- Actual Behavior:
  The pasted target visibly reads a:12; but the title has no *; Ctrl+S leaves the file hash unchanged, and reopening shows a:1;. Direct typing of 2 in the reopened file produces a title *, and Ctrl+S writes a:12; to disk. The observation is limited to this X11 clipboard and .wxm route.

- Affected Workflow and User Impact:
  A user can believe pasted edits are saved, then lose them on reopening because the worksheet never became dirty.

- Reproducibility:
  Consistently reproducible

### BUG-018: Help menu accelerator inserts h into the focused math input

- Verification Method: execution in the test virtual machine

- Environment and Preconditions:
  Selected wxMaxima 26.10.0 at fixed commit 4a828c8311e1dc7f79bd506381dac417d0e9ed3e on Ubuntu 22.04/Xorg with Maxima 5.45.1. Open the attached original.wxm through the frozen launcher; its two input cells are a:1; and b:2;.

- Steps to Reproduce:
  1. Click in a:1; so the caret is between the colon and 1. Capture the unchanged input, then press Alt+h without typing a plain h.
  2. Observe both the Help menu selection and the math-cell text before pressing Enter. Press Enter and confirm the Manual window opens.
  3. For a control in the same worksheet, focus b:2; and click the toolbar Help question-mark button. Confirm Manual opens while b:2; stays unchanged.

- Expected Behavior:
  The Alt+h Help accelerator should invoke Help without inserting h into a focused math input, just as the Help toolbar command leaves the input unchanged.

- Basis for Expected Behavior:
  Issue #1511 identifies Alt+h followed by Enter as a Help accelerator and reports the leaked h as a separate error. The fixed GUI highlights Help after Alt+h; the same Help action is available through the toolbar without editing the focused control cell.

- Actual Behavior:
  Alt+h highlighted Help but immediately changed a:1; to a:h1; and marked the worksheet modified. Enter opened Manual. The toolbar Help control opened Manual while the separately focused b:2; remained b:2;. The last old issue comment only believed this was resolved; the selected GUI still reproduces it.

- Affected Workflow and User Impact:
  Opening Help with the keyboard silently changes a mathematical expression or assignment. A user may then evaluate or save a different calculation from the one they wrote.

- Reproducibility:
  Consistently reproducible

### BUG-019: Hidden toolbar and pane visibility is lost when wxMaxima restarts

- Verification Method: execution in the test virtual machine

- Environment and Preconditions:
  Selected wxMaxima 26.10.0 at fixed commit 4a828c8311e1dc7f79bd506381dac417d0e9ed3e on Ubuntu 22.04/Xorg. Launch a fresh empty worksheet through /opt/swe-gui/recipe/launch.sh with Main Toolbar and Greek Letters initially visible.

- Steps to Reproduce:
  1. In the fresh window press Shift+Alt+B. Confirm Main Toolbar disappears while the same worksheet remains open.
  2. Close this worksheet, relaunch wxMaxima with the fixed launcher, and inspect Main Toolbar.
  3. As a variant, click the X on Greek Letters in the reopened window. Confirm that pane disappears, then close the worksheet and relaunch again. Inspect Greek Letters.

- Expected Behavior:
  A pane hidden for the current layout remains hidden after the application closes and restarts, until the user explicitly shows it again.

- Basis for Expected Behavior:
  Issue #1160 states the Main Toolbar visibility setting should persist on next start. The pane controls immediately hide each target in the same session; issue #1276 concerns the same startup visibility contract for Greek Letters.

- Actual Behavior:
  Main Toolbar disappeared immediately after Shift+Alt+B but returned in the next fresh window. Greek Letters disappeared when its X was clicked and returned after the next close/relaunch. The saved wxMaxima.conf perspective after hiding Main Toolbar recorded toolbar state=132016; the selected application still opened it visible.

- Affected Workflow and User Impact:
  Users who hide toolbars or side panes to reclaim worksheet space must repeat their layout changes after restarting wxMaxima.

- Reproducibility:
  Consistently reproducible

### BUG-020: F10 does not activate the first menu from a focused worksheet

- Verification Method: execution in the test virtual machine

- Environment and Preconditions:
  The fixed-pin wxMaxima GUI is open on Ubuntu 22.04/Xorg with a worksheet cell focused.

- Steps to Reproduce:
  1. Focus the worksheet and press F10, then press Right Arrow.
  2. Click File with the mouse and press Right Arrow as a navigation control.

- Expected Behavior:
  F10 focuses or opens the first menu, allowing Right Arrow to advance to Edit.

- Basis for Expected Behavior:
  The source issue explicitly identifies F10 as the first-menu keyboard shortcut. In the same fixed-pin GUI, Right Arrow advances from a mouse-opened File menu to Edit.

- Actual Behavior:
  F10 followed by Right Arrow left the menu closed. The mouse-opened File menu did advance to Edit with Right Arrow. The result is limited to the observed Ubuntu/Xorg keyboard path.

- Affected Workflow and User Impact:
  Keyboard users cannot enter the menu bar by this standard shortcut in the tested worksheet state.

- Reproducibility:
  Consistently reproducible

### BUG-021: Consecutive printf newlines collapse in worksheet output

- Verification Method: execution in the test virtual machine

- Environment and Preconditions:
  The fixed-pin GUI is connected to Maxima 5.45.1 on Ubuntu 22.04/Xorg.

- Steps to Reproduce:
  1. Evaluate printf(true, "z~%~%l"); in a fresh worksheet cell.
  2. Evaluate printf(true, "z~%l"); in the next cell as a one-newline control.
  3. Compare the visible line break between z and l in both outputs.

- Expected Behavior:
  The two ~% directives produce two line breaks, leaving an empty visible line before l; the control produces only one.

- Basis for Expected Behavior:
  Maxima printf uses each ~% directive for a newline. The inputs differ by one newline directive, so the worksheet output must preserve that difference.

- Actual Behavior:
  Both GUI outputs displayed z followed by l on the next line, with no additional empty line in the two-newline target.

- Affected Workflow and User Impact:
  Formatted calculation output loses intentional blank lines, changing the appearance of generated text.

- Reproducibility:
  Consistently reproducible

### BUG-022: Japanese integration dialog labels mathematical bounds as page positions

- Verification Method: execution in the test virtual machine

- Environment and Preconditions:
  A fixed-pin GUI runs with a valid ja_JP.UTF-8 locale and an isolated profile; an English-locale GUI provides a control.

- Steps to Reproduce:
  1. In the Japanese GUI open Calculus > Integrate and inspect the lower and upper bound field labels.
  2. Open the same dialog under the English locale and compare its From and To labels.

- Expected Behavior:
  The Japanese labels identify lower and upper integration bounds, or use neutral mathematical From and To wording.

- Basis for Expected Behavior:
  These fields specify an integral's bounds. The English dialog calls them From and To; page-start and page-end terms describe a different domain.

- Actual Behavior:
  The Japanese fields read \u958b\u59cbページ and \u672b\u5c3eページ, meaning start page and end page. The English control read From and To. No calculation was submitted; this is a visible localization defect.

- Affected Workflow and User Impact:
  Japanese users may mistake the integral bounds for document page controls.

- Reproducibility:
  Consistently reproducible

### BUG-023: Selecting 70 point Code Default font resets the size to 11

- Verification Method: execution in the test virtual machine

- Environment and Preconditions:
  The fixed-pin GUI Configuration > Style > Code Default font chooser is available on Ubuntu 22.04/Xorg.

- Steps to Reproduce:
  1. Set Ubuntu Bold Code Default to 69 points and inspect the worksheet glyphs.
  2. Select 70 points in the chooser and accept it; reopen the setting and inspect the glyphs.
  3. Set 71 points as an adjacent control.

- Expected Behavior:
  The selected 70 point size remains in the configuration and produces large code glyphs, consistent with 69 and 71 points.

- Basis for Expected Behavior:
  The font chooser offered 70 points, and adjacent 69 and 71 point selections were applied normally in the same setting.

- Actual Behavior:
  The chooser showed 70 points before acceptance, but the configuration then displayed Ubuntu Bold 11 and the worksheet returned to ordinary-size glyphs. Sizes 69 and 71 produced visibly large input glyphs.

- Affected Workflow and User Impact:
  Users selecting this valid font size silently receive a much smaller code font.

- Reproducibility:
  Consistently reproducible

### BUG-024: Selected English interface language is ignored after a German-locale restart

- Verification Method: execution in the test virtual machine

- Environment and Preconditions:
  The fixed-pin GUI starts under a valid de_DE.UTF-8 locale with an isolated profile.

- Steps to Reproduce:
  1. Under the German locale choose English in Configuration > Options and save the setting.
  2. Restart with the same profile under the German locale and inspect the menu bar and saved language selector.
  3. Restart again with LANGUAGE unset as a locale-variable control.

- Expected Behavior:
  The explicitly selected English interface language controls the menu labels after restart.

- Basis for Expected Behavior:
  The configuration offers an English selection and retains it in the dialog after restart; a saved explicit choice should govern the visible interface.

- Actual Behavior:
  The selector persisted as English, but the menus still read Datei and Bearbeiten after both restarts. Removing LANGUAGE=de did not change the observed German menus. The result is limited to this Linux/Xorg profile.

- Affected Workflow and User Impact:
  Users cannot reliably override their system locale for the wxMaxima menus through the exposed language setting.

- Reproducibility:
  Consistently reproducible

### BUG-025: Different tensor index positions render identically in ishow output

- Verification Method: execution in the test virtual machine

- Environment and Preconditions:
  The installed Maxima itensor package is loaded in the fixed-pin GUI.

- Steps to Reproduce:
  1. Evaluate ishow(Q([-alpha,mu],[])); and ishow(Q([mu,-alpha],[])); in separate cells.
  2. Compare their underlying expression outputs and mathematical displays.
  3. Evaluate the single-index mu and -alpha variants as controls.

- Expected Behavior:
  The two-index mathematical displays preserve the distinct upper and lower index positions of the two inputs.

- Basis for Expected Behavior:
  The underlying expression outputs distinguish the two inputs, and the single-index controls place mu and alpha in their respective positions.

- Actual Behavior:
  The two distinct two-index inputs had different underlying expression outputs but visually identical mathematical displays, Q with alpha above and mu below. The single-index controls rendered their positions separately. The observation is limited to the GUI display reached through itensor.

- Affected Workflow and User Impact:
  A reader can misidentify which tensor index arrangement a worksheet result represents.

- Reproducibility:
  Consistently reproducible

### BUG-026: Enter at the start of an indented line moves spaces onto the blank line

- Verification Method: execution in the test virtual machine

- Environment and Preconditions:
  A fixed-pin GUI math input cell has two lines: 1234567890 and five spaces followed by test.

- Steps to Reproduce:
  1. Place the caret visibly before the five spaces at the start of line two and press Enter.
  2. Copy the cell text to inspect line breaks and spaces.
  3. Repeat with an unindented second line as a control.

- Expected Behavior:
  Enter inserts an empty line before the indented line; the five spaces remain before test on the third line.

- Basis for Expected Behavior:
  The caret is before the indentation, so inserting a newline there should leave the following spaces with their existing text. The unindented control inserts a clean blank line.

- Actual Behavior:
  The copied target text was 1234567890, then a newline and five spaces, then a newline and test. The unindented control produced an empty intervening line.

- Affected Workflow and User Impact:
  Editing indented multiline calculations can detach indentation from its line and change the saved input text.

- Reproducibility:
  Consistently reproducible

### BUG-027: Typing a second quote leaves three literal quotes with pairing enabled

- Verification Method: execution in the test virtual machine

- Environment and Preconditions:
  Fixed-pin wxMaxima 4a828c8311e1dc7f79bd506381dac417d0e9ed3e on Ubuntu 22.04/Xorg, with Worksheet > Interaction > Auto-insert closing parenthesis checked and a clean focused input cell.

- Steps to Reproduce:
  1. Type one double quote using Shift+apostrophe, then type a second in the same input cell.
  2. Select and copy the line, inspect its literal bytes, then compare Shift+9 followed by Shift+0 in the same setting.

- Expected Behavior:
  The second quote should consume or skip the inserted closing partner, leaving a valid pair as the parenthesis control does.

- Basis for Expected Behavior:
  Issue #195 describes paired closing delimiters and its quote exception. The same fixed GUI produced one opening and one closing parenthesis under the confirmed assist setting.

- Actual Behavior:
  Two quote keystrokes copied as three 0x22 bytes. The paired parenthesis control copied as 0x28 0x29.

- Affected Workflow and User Impact:
  The editor leaves a stray quote that changes the intended string literal.

- Reproducibility:
  Consistently reproducible

### BUG-028: Caught parse error can omit its empty-list output after a successful parse control

- Verification Method: execution in the test virtual machine

- Environment and Preconditions:
  Fixed-pin wxMaxima 4a828c8311e1dc7f79bd506381dac417d0e9ed3e with Maxima 5.45.1 on Ubuntu 22.04/Xorg; use a fresh GUI backend and evaluate the valid control first.

- Steps to Reproduce:
  1. In a fresh GUI, evaluate errcatch(parse_string("x+1")); and observe [x+1].
  2. In the same GUI backend, evaluate errcatch(parse_string("x+")); and inspect the result after settling.
  3. Compare a fresh target-first GUI session and the same expression in installed Maxima CLI.

- Expected Behavior:
  The caught parse error should display [] after its diagnostics, as the target-first GUI and installed CLI do.

- Basis for Expected Behavior:
  Issue #808 expects the errcatch result. Fixed-pin target-first GUI and installed Maxima CLI displayed [] for the same expression.

- Actual Behavior:
  The control-first GUI path displayed [x+1], then parser diagnostics without the target's [] output. A target-first fresh GUI displayed [] normally. The visible worksheet establishes the missing output; no Maxima or GUI timeout is claimed.

- Affected Workflow and User Impact:
  After an ordinary successful parse, users can miss the empty-list result of a caught parse error in the worksheet.

- Reproducibility:
  Consistently reproducible
