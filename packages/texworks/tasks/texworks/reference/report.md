# Bug QA Report

## Basic Information

- Software Under Test: TeXworks
- Software Version: 0.7 (personal), r.eb727aa
- Shared Test Environment: Ubuntu 22.04.3 LTS x86_64, Xorg 1920x1080, Qt 5.15.3, Poppler Qt5 22.02.0; fixed commit eb727aa73d94084ab0f172643dad586da8ada983; installed build. The KDE case used an isolated Plasma 5.24 session.

## Bug List

### BUG-001: Entering zero screen resolution leaves TeXworks Preferences unresponsive

- Environment and Preconditions:
  A TeXworks editor and Preferences > Preview were open. Screen resolution displayed 95.96 dpi. The resolution field was focused in the real desktop GUI. The running executable matched the pinned build's SHA-256 8058a1a30f2c4c5bb2175f7435be27f30e9ad3912bc6c880ba9b25e6dffe92ef.

- Steps to Reproduce:
  1. In Preferences > Preview, select the displayed Screen resolution value of 95.96 dpi.
  2. Type the single character 0 into the focused field and press Tab.
  3. Attempt to enter 96, switch away from the dialog, and close it; inspect the window and process after about five minutes.
  4. Terminate the hung process, restart the same pinned binary, enter 96 dpi, switch Preferences tabs, and close the dialog as a positive-value control.

- Expected Behavior:
  An invalid zero-dpi value is rejected or left unapplied while Preferences and the editor remain responsive; a positive dpi value can be committed normally.

- Basis for Expected Behavior:
  Screen resolution is a numeric dpi setting. Zero cannot represent a usable display resolution, and invalid input should leave the application responsive. The same dialog accepted 96 dpi after restart.

- Actual Behavior:
  Immediately after the scripted 0 keystroke, the dialog stopped repainting and continued to display 95.96 dpi. Tab, an attempted 96 entry, and a close click produced no visible change. About five minutes later the same Preferences window remained; the TeXworks process was runnable and its accumulated CPU time rose from 4:52 to 4:57. After termination and restart, 96 dpi appeared in the field, Preferences tabs switched, and the dialog closed. The zero glyph was never painted, so the evidence supports the typed-input sequence and resulting hang, not a displayed or saved zero value.

- Affected Workflow and User Impact:
  In the observed attempt, Preferences and the editor session could not be used until TeXworks was restarted.

- Reproducibility:
  Consistently reproducible

### BUG-002: Tags dock truncates nested section titles and omits multiline sections

- Environment and Preconditions:
  Pinned TeXworks on Ubuntu 22.04/Xorg. The source contains the saved issue's exact one-line section with a nested prefix command and trailing 'the title' text.

- Steps to Reproduce:
  1. Open tags-nested.tex in TeXworks.
  2. Enable Window > Show > Tags and inspect the outline entry.
  3. Compare with a simple section title in tags-control.tex.
  4. Open tags-multiline.tex through File > Open and inspect Tags; compare tags-control.tex with a one-line section.

- Expected Behavior:
  The Tags entry shows the entire section title, including text after the nested command's closing brace.

- Basis for Expected Behavior:
  The saved issue identifies the inner brace as part of the section title rather than the end of the outer section. The simple-section control is fully listed.

- Actual Behavior:
  The source line contains the full nested section, but the Tags entry stops at the inner command argument and omits 'the title'. The simple control shows Section Title Here. In the multiline variant the dock showed No tags, while the one-line control listed Section Title Here.

- Affected Workflow and User Impact:
  Outline navigation displays an incomplete label for this section. A multiline section is also absent from outline navigation.

- Reproducibility:
  Consistently reproducible

### BUG-003: Curly apostrophe prevents Balance Delimiters from selecting a footnote scope

- Environment and Preconditions:
  The pinned TeXworks 0.7 editor was open on Ubuntu/Xorg with a saved footnote containing Trikamji’s edition. A matching footnote containing Trikamji's edition. was open as a control.

- Steps to Reproduce:
  1. Open each saved footnote source in TeXworks and place the caret inside its braces near edition.
  2. Press F9, the shortcut named in the source report; neither variant selects text on this build.
  3. Press Ctrl+B, the current Balance Delimiters command, and copy the resulting selection to inspect its bytes.
  4. For the related visual variant, compare matching-brace highlighting with the caret immediately after the opening brace in {'} and {’} in the same source window.

- Expected Behavior:
  Balance Delimiters selects the enclosing footnote brace pair and text despite the U+2019 apostrophe, as it does for a straight apostrophe.

- Basis for Expected Behavior:
  The current command selected the entire straight-apostrophe brace scope. The curly apostrophe is ordinary text within the same brace structure and should not prevent recognition of that scope.

- Actual Behavior:
  Ctrl+B selected nothing in the curly-apostrophe footnote. In the straight-apostrophe control it selected {Trikamji's edition.}, verified from clipboard bytes. F9 selected nothing in both variants, so the observed discrepancy belongs to the current Ctrl+B route and does not establish a working F9 shortcut. In a separate same-window check, the closing brace of {'} highlighted when the caret followed its opening brace, but the closing brace of {’} did not.

- Affected Workflow and User Impact:
  The observed curly-apostrophe footnote cannot be selected as one enclosing scope through the current Balance Delimiters command.

- Reproducibility:
  Consistently reproducible

### BUG-004: Hard Wrap removes comment markers from continued TeX source lines

- Environment and Preconditions:
  TeXworks on Ubuntu 22.04/Xorg, using the pinned binary (SHA-256 8058a1a30f2c4c5bb2175f7435be27f30e9ad3912bc6c880ba9b25e6dffe92ef). The saved comment.tex fixture was one line starting with % and longer than 78 columns.

- Steps to Reproduce:
  1. Open comment.tex in TeXworks.
  2. Choose Format > Hard Wrap, select Line length 78, and confirm.
  3. Save the file and inspect the beginning of each resulting line.
  4. Apply the same command to a long non-comment line as a control.

- Expected Behavior:
  The comment should remain a comment after wrapping: continuation lines need % prefixes or the original line should remain intact.

- Basis for Expected Behavior:
  A TeX % starts a comment only through the end of its physical line. The source issue describes the long-comment fixture and expects the wrapped text not to become active TeX content.

- Actual Behavior:
  The saved comment.tex has three physical lines. Only the first starts with %; the next lines start with 'because' and 'become'. The non-comment control wrapped and saved normally at the same setting.

- Affected Workflow and User Impact:
  Wrapping a long source comment can turn its continuation into active document text or commands.

- Reproducibility:
  Consistently reproducible

### BUG-005: Percent inside a verbatim command colors following source text as a comment

- Environment and Preconditions:
  The pinned TeXworks 0.7 editor was open on Ubuntu/Xorg with syntax.tex containing \verb|a%b| tail, 10\% blabla, and 10% blabla on separate lines.

- Steps to Reproduce:
  1. Open the saved syntax.tex fixture through TeXworks File Open and inspect the first line's tail after the closing verbatim delimiter.
  2. Compare the ordinary escaped-percent line 10\% blabla with the comment control 10% blabla.
  3. Type x at the end and save to confirm the editor remains usable.

- Expected Behavior:
  The percent inside \verb|a%b| is literal, and tail after the closing delimiter uses ordinary text styling; only the unescaped 10% line's suffix uses comment styling.

- Basis for Expected Behavior:
  TeX's delimited \verb command treats the enclosed percent as verbatim content. The same editor correctly distinguishes escaped and unescaped percent signs in the two controls.

- Actual Behavior:
  TeXworks colored tail after \verb|a%b| gray like the comment suffix after 10% blabla. The 10\% blabla suffix stayed black, showing ordinary source styling.

- Affected Workflow and User Impact:
  Ordinary text after the verbatim command looks commented out in this editor view, which can mislead source editing.

- Reproducibility:
  Consistently reproducible

### BUG-006: Shift+Return inserts saved line breaks without advancing source line status

- Environment and Preconditions:
  The pinned TeXworks build ran on Ubuntu 22.04/GNOME Xorg. A saved file contained alpha on its first line; an ordinary LF file provided the line-count control.

- Steps to Reproduce:
  1. Open the alpha file in TeXworks and place the caret after alpha.
  2. Press Shift+Return three times, type tail, and save.
  3. Inspect the status line, close and reopen the saved file, and inspect it again.
  4. Compare with a regular LF-separated file after Ctrl+End.

- Expected Behavior:
  The source-line status advances to the line containing tail after three inserted line breaks, as it does for ordinary LF-separated lines.

- Basis for Expected Behavior:
  The saved source contains three LF bytes between alpha and tail. The same editor reports the correct line count for the ordinary LF control.

- Actual Behavior:
  The file saved as alpha, three LF bytes, then tail, but the editor status stayed at 'Line 1 of 1' and col 12, including after reopening. The regular LF control reported 'Line 3 of 3' at its end.

- Affected Workflow and User Impact:
  The displayed caret line does not match the saved source after Shift+Return, impairing line-oriented navigation and diagnostic lookup.

- Reproducibility:
  Consistently reproducible

### BUG-007: A zero-match Find All query leaves the previous search results visible

- Environment and Preconditions:
  The pinned TeXworks editor had find-all.tex open. The file contained 'and apple and pear' and 'and orange', giving three 'and' matches and no 'x'. Find all occurrences was selected in the real Find dialog.

- Steps to Reproduce:
  1. Press Ctrl+F, enter and, keep Find all occurrences selected, and click Find.
  2. Confirm that the Search Results dock displays three and matches.
  3. Press Ctrl+F again, replace the query with x, leave Find all occurrences selected, and click Find.
  4. Compare the status bar and Search Results dock after the zero-match query.

- Expected Behavior:
  The Results dock should clear or replace its previous rows when the new Find All query has no matches.

- Basis for Expected Behavior:
  The dock presents results for the current search, while the status bar reports 'Not found' for x. Keeping rows headed 'and (3 found)' after that query misrepresents the current result set.

- Actual Behavior:
  The first query displayed three and rows. After the x query, the status bar read 'Not found', but the dock still read 'Search Results - and (3 found)' and retained those three rows.

- Affected Workflow and User Impact:
  A user can mistake previous matches for results of the new query and navigate to unrelated source locations.

- Reproducibility:
  Consistently reproducible

### BUG-008: Opening non-TeX support files also opens same-stem PDF previews

- Environment and Preconditions:
  TeXworks 0.7 at pinned commit eb727aa73d94084ab0f172643dad586da8ada983 was running on Ubuntu/Xorg. log.log contained a short text line, and a valid one-page log.pdf was in the same directory. No log.tex was open. The corresponding-preview preference was enabled.

- Steps to Reproduce:
  1. Open a plain.tex file through File > Open as a control; it has no matching PDF.
  2. Open log.log through File > Open before opening any log.tex source.
  3. Inspect the editor and preview windows.
  4. Repeat the same File > Open route on cls.cls, sty.sty, and aux.aux, each with a valid same-stem PDF.
  5. As a bibliography variant, open refs.bib with a valid unrelated refs.pdf in the same folder; compare with plain.tex without a matching PDF.

- Expected Behavior:
  The log file opens for inspection without opening an unrelated same-stem PDF preview.

- Basis for Expected Behavior:
  The automatic corresponding-PDF preference is labeled for TeX files; a .log inspection is a text-file workflow. The control source without a PDF opened only its editor.

- Actual Behavior:
  At 16:31:44 UTC, log.log opened in an editor and log.pdf opened in a separate preview window. The preview rendered the copied one-page PDF. The plain.tex control opened only an editor. The class, style, and auxiliary variants likewise opened their matching PDF previews. In a new pinned desktop run at 13:14:56 UTC, opening refs.bib also opened refs.pdf and rendered unrelated FIRST ROOT BODY CONTENT; plain.tex produced only its editor.

- Affected Workflow and User Impact:
  Inspecting the log also opens and occupies a separate PDF window when a same-stem PDF exists. The same extra-window effect occurs while inspecting class, style, and auxiliary files. The same effect occurs for bibliography files.

- Reproducibility:
  Consistently reproducible

### BUG-009: Alt+F inserts an unintended f into an untitled source

- Environment and Preconditions:
  The pinned TeXworks build ran on Ubuntu 22.04/GNOME Xorg with a focused, blank untitled editor. The File menu was accessible by mouse.

- Steps to Reproduce:
  1. Create a blank untitled document and focus its source editor.
  2. Press Alt+F and inspect the document and menu.
  3. Click File with the mouse to confirm that its menu opens.

- Expected Behavior:
  Pressing Alt+F leaves source text unchanged unless the application assigns that modified key sequence to a command.

- Basis for Expected Behavior:
  Alt+F is a modified key sequence, not an unmodified text-entry keystroke. The pinned TeXDocumentWindow.ui labels the menu File without an explicit mnemonic, so this report does not claim that Alt+F must open it. The mouse control confirms that the menu itself works.

- Actual Behavior:
  Alt+F did not open File. It inserted a lowercase f in the blank source and marked the document modified. Mouse clicking File opened the populated menu.

- Affected Workflow and User Impact:
  Trying this conventional menu key sequence changes the source document unexpectedly; the File menu remains available by mouse.

- Reproducibility:
  Consistently reproducible

- Additional Observation:
  Pinned TeXworks on Ubuntu 22.04/Xorg; Alt+F inserted f instead of opening File. Mouse click opened File. The originally reported Kubuntu desktop was not run.

- Additional Observation:
  Pinned TeXworks on Ubuntu 22.04/Xorg; Alt+F and Alt+H inserted f and h rather than opening their menus; mouse clicks opened both. The originally reported Windows desktop was not run.

### BUG-010: Right arrow places the caret before selected text instead of after it

- Environment and Preconditions:
  TeXworks 0.7 (personal), fixed commit eb727aa73d94084ab0f172643dad586da8ada983, installed build, on Ubuntu 22.04.3 LTS/Xorg with Qt 5.15.3. A source file contains ABCDEFGH and a final newline.

- Steps to Reproduce:
  1. Open the source file and place the caret after C in ABCDEFGH.
  2. Press Shift+Right three times to select exactly DEF; inspect the selection.
  3. Press Right once, type X, and save the file.
  4. As a normal control, start at the same after-C position with no selection, press Right, type X, and save another copy.
  5. Repeat the selected case by starting after F and selecting DEF with Shift+Left.

- Expected Behavior:
  Right collapses the DEF selection to its right boundary after F without deleting text. The subsequent X should produce ABCDEFXGH. In the unselected control, Right advances from after C to after D and produces ABCDXEFGH.

- Basis for Expected Behavior:
  The arrow key direction and the accepted editor-navigation claim define the selection edge: Right should leave the caret after the selected range. The same editor confirms Right advances normally when no selection exists.

- Actual Behavior:
  The selected range was visibly DEF. Right placed the caret before D, at the left boundary, for both forward and reverse selection. Typing X saved ABCXDEFGH. The no-selection control saved ABCDXEFGH, showing that Right was delivered and advanced normally outside a selection.

- Affected Workflow and User Impact:
  A user selecting source text and pressing Right to continue typing after it instead inserts new text before the selected range, disrupting keyboard editing.

- Reproducibility:
  Consistently reproducible

### BUG-011: Warnings without a final period are omitted from the warnings dock

- Environment and Preconditions:
  TeXworks 0.7 (personal), fixed commit eb727aa73d94084ab0f172643dad586da8ada983, installed build, on Ubuntu 22.04.3 LTS/Xorg with Qt 5.15.3 and pdfLaTeX from TeX Live 2022/dev/Debian. The saved period-warnings.tex fixture defines two distinct LaTeX3 warnings with the same text except for a final period.

- Steps to Reproduce:
  1. Open period-warnings.tex in the fixed TeXworks build and select pdfLaTeX.
  2. Click Typeset and wait for the successful PDF build.
  3. Open Window > Show Console Output and inspect both Package module Warning lines.
  4. Select the Errors, warnings, badboxes tab and inspect its warning count and rows.
  5. Compare with period-warnings.log, generated by the same Typeset action.

- Expected Behavior:
  Both emitted warnings should appear in Errors, warnings, badboxes. The warning text's final punctuation must not decide whether the warning is reported.

- Basis for Expected Behavior:
  The TeXworks dock explicitly labels itself Errors, warnings, badboxes. The TeX engine log and the application's Console output show two separate 'Package module Warning' messages from the same run; the period-ending message is a direct positive control for warning extraction.

- Actual Behavior:
  The PDF build completed. The .log and Console output contain two Package module Warning messages: 'This is a sample message.' and 'This is a sample message'. The Errors, warnings, badboxes tab reports 'Warnings: 1' and contains only the first, period-ending message.

- Affected Workflow and User Impact:
  A TeX author reviewing the warnings dock can miss a real compiler warning and may believe the document produced fewer warnings than it did.

- Reproducibility:
  Consistently reproducible

### BUG-012: Module and LaTeX3 warnings are missing from the warnings dock

- Environment and Preconditions:
  TeXworks 0.7 (personal), fixed commit eb727aa73d94084ab0f172643dad586da8ada983, installed build, on Ubuntu 22.04.3 LTS/Xorg with Qt 5.15.3 and LuaLaTeX from TeX Live 2022/dev/Debian. The saved prefix-period.tex fixture emits Package, Module and LaTeX3 warnings.

- Steps to Reproduce:
  1. Open prefix-period.tex in the fixed TeXworks build and select LuaLaTeX.
  2. Click Typeset and wait for the successful PDF build.
  3. Open Window > Show Console Output, then select Errors, warnings, badboxes.
  4. Compare its count and rows with prefix-period.log from the same run.

- Expected Behavior:
  The warnings dock lists all three warnings emitted by the same TeX run, including the Module and LaTeX3 lines.

- Basis for Expected Behavior:
  The dock is explicitly labeled Errors, warnings, badboxes. The generated TeX log labels all three lines Warning, and the Package line in that same run is a successful parsing control. The Module and LaTeX3 messages end with a period, separating this failure from the missing-punctuation case.

- Actual Behavior:
  The PDF build completed. The log contains Package qa-control Warning: CONTROL., Module PACKAGE-NAME Warning: TEXT., and LaTeX3 Warning: Invalid end-point for range. The dock reports Warnings: 1 and lists only Package qa-control Warning: CONTROL.

- Affected Workflow and User Impact:
  A TeX author using the diagnostics dock misses actual Module and LaTeX3 compiler warnings and may overlook source problems.

- Reproducibility:
  Consistently reproducible

### BUG-013: Successful second-instance file handoff returns a random nonzero exit code

- Environment and Preconditions:
  TeXworks 0.7 (personal), fixed commit eb727aa73d94084ab0f172643dad586da8ada983, installed build, on Ubuntu 22.04.3 LTS/Xorg. One TeXworks GUI instance is already running; saved forwarded.tex contains SECOND INSTANCE TEST.

- Steps to Reproduce:
  1. Keep the first TeXworks instance open in the desktop session.
  2. Run /opt/swe-gui/app/bin/texworks forwarded.tex from a shell in the same session; record its exit status and inspect the existing GUI window.
  3. Repeat the short-lived invocation five times without closing the first instance. Run /opt/swe-gui/app/bin/texworks --help as a command-line success control.

- Expected Behavior:
  Each successful file handoff opens forwarded.tex in the running GUI and the short-lived client exits with status 0.

- Basis for Expected Behavior:
  A zero process exit status is the standard success signal to Unix callers. TeXworks visibly completed the requested handoff, and the same binary returned zero for --help. Upstream issue #1093 also identifies the nonzero handoff status as incorrect.

- Actual Behavior:
  The existing editor opened forwarded.tex and displayed SECOND INSTANCE TEST. Five client invocations exited promptly with statuses 41, 168, 9, 223, and 10; none timed out, and their stdout/stderr were empty. The --help control returned 0.

- Affected Workflow and User Impact:
  A launcher that checks exit status can warn that opening failed even though TeXworks opened the file.

- Reproducibility:
  Consistently reproducible

### BUG-014: Format Comment leaves the first inserted percent sign outside the selection

- Environment and Preconditions:
  TeXworks 0.7 (personal), fixed commit eb727aa73d94084ab0f172643dad586da8ada983, installed build, on Ubuntu 22.04.3 LTS/Xorg. In a source editor, enter A B C and D E F on two lines with a final line break, then select all text.

- Steps to Reproduce:
  1. Press Ctrl+A in the editor containing the two-line fixture.
  2. Choose Format > Comment (Ctrl+Shift+]).
  3. Copy the surviving selection, then select all and copy the full document separately; compare their exact bytes.
  4. Use Format > Uncomment to restore the fixture and repeat the selection/comment sequence.

- Expected Behavior:
  The retained selection covers the entire commented block, including the new percent sign at the start of the first line; copying it preserves both comment markers.

- Basis for Expected Behavior:
  Format > Comment applies to every line touched by the selected block. A selected block that is kept for subsequent editing or copying should track the inserted prefix on its first line. Upstream issue #1095 describes this selection boundary and the desired full-line behavior.

- Actual Behavior:
  The complete editor text became %A B C followed by %D E F, each with a newline. Copying only the retained selection yielded A B C followed by %D E F: the first inserted percent was outside it. Resetting with Uncomment restored the original two lines.

- Affected Workflow and User Impact:
  Copying the selection after Comment silently produces an uncommented first line, so pasting it can change the TeX source's meaning.

- Reproducibility:
  Reproduced

### BUG-015: Lua block-comment body remains unstyled under Lua syntax coloring

- Environment and Preconditions:
  TeXworks 0.7 (personal), fixed commit eb727aa73d94084ab0f172643dad586da8ada983, installed build, on Ubuntu 22.04.3 LTS/Xorg. Open block-exact.lua and explicitly choose Format > Syntax Coloring > Lua; .lua opened with LaTeX coloring by default in this session.

- Steps to Reproduce:
  1. Open block-exact.lua containing a single-line -- comment, local before = 1, --[[, two block-content lines, --]], and local after = 2.
  2. Choose Format > Syntax Coloring > Lua and verify the selected menu entry.
  3. Compare the colors of the single-line comment, block delimiters, block body, and local keywords.

- Expected Behavior:
  Both block-content lines are styled as Lua comments between --[[ and --]], while code after the closing delimiter returns to normal Lua styling.

- Basis for Expected Behavior:
  Lua uses --[[ ... ]] for a long comment; the exact --[[ ... --]] form is supplied in TeXworks issue #1040. TeXworks offers a Lua syntax-coloring mode and colors the single-line -- control as a comment.

- Actual Behavior:
  With Lua mode confirmed by the selected menu entry, the single-line -- comment and the delimiter lines appeared gray and local keywords blue. The two enclosed block-content lines remained black ordinary text.

- Affected Workflow and User Impact:
  The Lua editor visually presents comment-only script lines as executable text, making active-code review unreliable for scripts using long comments.

- Reproducibility:
  Consistently reproducible

### BUG-016: Find Again cannot reach the second match inside a selected range

- Environment and Preconditions:
  TeXworks 0.7 (personal), fixed commit eb727aa73d94084ab0f172643dad586da8ada983, installed build, on Ubuntu 22.04.3 LTS/Xorg. Open find-selection.tex with needle on four lines and select only lines 2-3, each of which contains needle.

- Steps to Reproduce:
  1. Select the complete lines inside needle one and inside needle two, excluding the outside lines.
  2. Open Find, turn off Find all occurrences, turn on Search within selection, and find needle.
  3. Choose Search > Find Again twice from the menu and inspect the highlighted line after each choice.
  4. As a control, search needle with no selection restriction and choose the same Find Again menu command.

- Expected Behavior:
  After the first match on line 2, Find Again moves to the second needle on line 3 while remaining inside the originally selected lines.

- Basis for Expected Behavior:
  The Find dialog explicitly offers Search within selection and the Search menu offers Find Again. Together those controls imply repeated matches can be traversed inside the chosen range. TeXworks issue #142 describes the original selection being lost after the first hit.

- Actual Behavior:
  The first restricted Find highlighted needle on line 2. Two GUI Find Again commands left that same line-2 occurrence selected, even though line 3 also contained needle within the original selection. In the unbounded control, the same menu command advanced through the document to line 3.

- Affected Workflow and User Impact:
  Repeated review or replacement of matches in a selected paragraph stalls on the first result; the second in-range occurrence is not reachable through Find Again in the observed sequence.

- Reproducibility:
  Consistently reproducible

### BUG-017: Find All navigates a trailing-newline match to the next line

- Environment and Preconditions:
  TeXworks 0.7 (personal), fixed commit eb727aa73d94084ab0f172643dad586da8ada983, installed build, on Ubuntu 22.04.3 LTS/Xorg. Use a new unsaved editor buffer containing exactly A, B, C on separate lines with no final line break. The Find dialog has Regular expression and Find all occurrences selected.

- Steps to Reproduce:
  1. Select B together with its following line break; copying the selection yields bytes 42 0a.
  2. Choose Search > Copy to Find (Ctrl+E), open Find (Ctrl+F), and confirm the query B\n with Regular expression and Find all occurrences selected.
  3. Run Find All, note the listed line and text, click the only result, and copy the selected editor text.
  4. For a control in the same buffer, select only B, repeat Copy to Find and Find All, click its result, and copy the selection.

- Expected Behavior:
  A result for the match beginning at B on line 2 lists line 2 and navigates to the matched B/newline span. The B-only control should also navigate to line 2.

- Basis for Expected Behavior:
  The Find All result is a navigation target for the occurrence it reports. A B\n regular expression begins at B on line 2 in the three-line source. The same Find All control correctly lists and navigates to line 2 for B alone; there is no matching B or newline at C on line 3.

- Actual Behavior:
  The B\n query reported one occurrence, but its only result row was line 3 with text C. Clicking that row selected C; copying yielded byte 43, whereas the selected target source was B plus LF (42 0a). The B-only control listed line 2 with text B and clicking it selected B (42).

- Affected Workflow and User Impact:
  A user following a Find All result for a multiline expression is taken to the following source line and sees unrelated text selected, so the match cannot be inspected through the result list.

- Reproducibility:
  Reproduced

### BUG-018: Included-file typesetting ignores the root's TS-program engine directive

- Environment and Preconditions:
  TeXworks 0.7 (personal), fixed commit eb727aa73d94084ab0f172643dad586da8ada983, installed build, on Ubuntu 22.04.3 LTS/Xorg. LuaLaTeX, XeLaTeX and pdfLaTeX are installed for the respective test sessions. In the LuaLaTeX fixture, main.tex declares % !TEX TS-program = lualatex and includes parts/part1.tex. The child declares % !TEX root = ../main.tex but no TS-program override.

- Steps to Reproduce:
  1. Open main.tex in TeXworks, verify its engine control reads LuaLaTeX, then choose Typeset (Ctrl+T); retain main.log and the PDF text.
  2. Open parts/part1.tex in TeXworks, verify its root modeline and engine control, then choose Typeset (Ctrl+T) from the child window; retain the resulting main.log and PDF text.
  3. Return to main.tex and choose Typeset again; compare the third log and PDF text with the prior two runs.
  4. In a separate fixed-pin session, repeat the root-versus-child comparison with the issue's XeLaTeX root directive and its included child.

- Expected Behavior:
  Since the child points to main.tex and has no engine override, invoking Typeset from either file uses the root's LuaLaTeX directive. The PDF's engine-sensitive marker remains LuaLaTeX.

- Basis for Expected Behavior:
  TeXworks recognizes the root's TS-program directive when main.tex is the active source, and recognizes the child's root directive because Typeset from the child rewrites main.log and main.pdf. Issue #832 explicitly asks that an included file without its own TS-program use the master's engine.

- Actual Behavior:
  The root run used LuaHBTeX and printed LuaLaTeX. From part1.tex, the GUI engine control showed pdfLaTeX, main.log identified pdfTeX, and the rebuilt main.pdf printed pdfLaTeX. In the XeLaTeX variant, the root selected XeLaTeX and produced a two-page PDF, but the child selected pdfLaTeX and failed with the fontspec engine error while typesetting main.tex.

- Affected Workflow and User Impact:
  Editing an included file and typesetting from that window can rebuild the project with the wrong engine, changing output or failing an engine-specific document unless each child repeats the root's engine directive.

- Reproducibility:
  Reproduced

### BUG-019: Pasting the issue's wrapped-text attachment crashes the source editor

- Environment and Preconditions:
  TeXworks 0.7 (personal), fixed commit eb727aa73d94084ab0f172643dad586da8ada983, installed build, Ubuntu 22.04.3/Xorg, Qt 5.15.3. Use a 650x650 source window with Format > Line Numbers and Wrap Lines checked and Preferences > Editor > Highlight current line checked. Start with exactly 53 X characters and LF; place the caret on the empty second line. The original paste.txt attachment is 13,529 bytes, SHA-256 fb06434d723a1149d23a88ebedac544563dc94e724f97295309c1664d7e50ffd.

- Steps to Reproduce:
  1. Open initial.tex in a fresh isolated TeXworks session and resize its outer window to 650x650. Verify the source has 53 X characters followed by LF and the caret is on blank line 2.
  2. Enable Format > Line Numbers and Wrap Lines; verify Preferences > Editor > Highlight current line is checked. Keep the source window narrow enough for the attachment to wrap.
  3. Put the exact paste.txt attachment on the system clipboard and press Ctrl+V while the source editor owns focus. Observe the process and window.

- Expected Behavior:
  The 97-line attachment is inserted in the editor and the TeXworks window remains responsive.

- Basis for Expected Behavior:
  Normal text insertion must not unexpectedly terminate an editor. A same-session short-paste control established that clipboard insertion and the source editor were working on the pinned build. Issue #1131 supplies the exact input fixture but is not used as the behavioral contract; its speculation about #1092 does not establish another bug.

- Actual Behavior:
  The 54-byte ASCII control pasted normally and remained visible. After Undo restored the starting document, Ctrl+V with the exact attachment terminated the isolated TeXworks process with exit=139 (SIGSEGV) and removed its window.

- Affected Workflow and User Impact:
  A routine paste of longer source text can close TeXworks and discard unsaved edits in that window.

- Reproducibility:
  Reproduced

### BUG-020: Relative external-file links in a PDF fail to open existing adjacent files

- Environment and Preconditions:
  TeXworks 0.7 (personal), fixed commit eb727aa73d94084ab0f172643dad586da8ada983, installed build, Ubuntu 22.04.3/Xorg, Qt 5.15.3, Poppler Qt5 22.02.0. Place test.pdf and its generated 686-byte test.aux together; test.tex contains \href{./test.aux}{Open aux file}. The PDF has one annotation URL, ./test.aux.

- Steps to Reproduce:
  1. Typeset test.tex with pdfLaTeX and open the resulting test.pdf in TeXworks while test.aux remains in the same directory.
  2. Click Open aux file in the PDF preview and confirm Yes in the Open URL dialog.
  3. Inspect whether the aux file opens and the TeXworks session output. As a control, pass the absolute path of the same test.aux to xdg-open as the same desktop user.

- Expected Behavior:
  The relative link resolves against the PDF location and opens the adjacent, existing test.aux file.

- Basis for Expected Behavior:
  The complete issue #300 describes this exact hyperref link and says the external file should open. The PDF's own URL annotation is ./test.aux, the file exists beside the PDF, and the same desktop's absolute-path open succeeds.

- Actual Behavior:
  After Yes, no aux file window opened and the isolated TeXworks session logged xdg-open: file './test.aux' does not exist. The absolute-path control returned exit 0 and opened the same test.aux in gedit. The TeXworks session remained responsive and exited normally after its window was closed.

- Affected Workflow and User Impact:
  Readers cannot follow PDF links to adjacent external files from the TeXworks preview, interrupting document navigation.

- Reproducibility:
  Undetermined

### BUG-021: PDF Execute links do not launch adjacent media files

- Environment and Preconditions:
  TeXworks 0.7 (personal), commit eb727aa73d94084ab0f172643dad586da8ada983, installed build, Ubuntu 22.04.3/Xorg, Qt 5.15.3 and Poppler Qt5 22.02.0. Place the provided launch.pdf and playable test.avi in one directory. The PDF has one standard /Launch annotation over visible text, with /F=./test.avi; Poppler reports one LinkExecute.

- Steps to Reproduce:
  1. Open launch.pdf in an isolated TeXworks PDF preview and click the outlined text annotation.
  2. Inspect the desktop for a viewer or a command-approval/error dialog and compare the window list before and after the click.
  3. As a control, run xdg-open with the absolute path of the adjacent test.avi under the same desktop user and inspect the resulting viewer window.

- Expected Behavior:
  A PDF Execute link to an adjacent video launches the available external viewer or gives an actionable prompt/error.

- Basis for Expected Behavior:
  The pinned Poppler backend maps an Execute link to PDFLaunchAction (PopplerQtBackend.cpp:794-801); the PDF view labels it "Execute" and emits requestExecuteCommand on activation (PDFDocumentView.cpp:1233-1236, 2273-2276). This is a concrete preview function, not solely an issue request. The test PDF has a Poppler-confirmed Execute action, and the same AVI opens through the desktop viewer with an absolute path. The TeXworks window connects requestOpenUrl but has no corresponding requestExecuteCommand connection (PDFDocumentWindow.cpp:168), consistent with the observed silence.

- Actual Behavior:
  Clicking the Execute annotation produced no new window, viewer, prompt, or logged launch message; the before/after window lists were identical. Direct xdg-open of test.avi returned 0 and opened Videos. The isolated TeXworks PDF session exited normally after closing its window.

- Affected Workflow and User Impact:
  A PDF's linked video or external resource cannot be reached from the preview despite a working local viewer.

- Reproducibility:
  Undetermined

### BUG-022: KDE session restore reopens TeXworks with an untitled document

- Environment and Preconditions:
  Fixed-pin TeXworks under an isolated KDE Plasma 5.24/Xorg session on Ubuntu 22.04.3, with KSMServer set to restore the previous logout session. KWrite was the same-session document restoration control. Both applications had print-range-0199.tex open under the same XDG_CONFIG_HOME.

- Steps to Reproduce:
  1. Start TeXworks and KWrite from the KDE session and open the saved TeX file in both.
  2. Ask KSMServer to save and log out the session; confirm both managed processes exit and their -session commands are saved.
  3. Restart the same Plasma profile and inspect each application's restored document.

- Expected Behavior:
  The session-restored TeXworks editor reopens the saved source document, as the second document editor does.

- Basis for Expected Behavior:
  KSMServer saved a TeXworks -session restart command and KWrite restored its open document under the same profile. Issue #581 describes the corresponding TeXworks document loss on KDE login.

- Actual Behavior:
  KWrite reopened print-range-0199.tex. A new TeXworks process launched with its saved -session argument but showed untitled-1.tex instead of the prior source. The same-profile cycle removes a previous configuration-directory mismatch.

- Affected Workflow and User Impact:
  A user who restores a KDE desktop must manually reopen the source files that were open in TeXworks.

- Reproducibility:
  Undetermined

### BUG-023: TeXworks console misaligns TeX error context indentation

- Environment and Preconditions:
  Fixed-pin TeXworks on Ubuntu 22.04.3/Xorg with pdfLaTeX and a source containing an undefined command followed by context text. The generated TeX log is available to compare in a monospaced text viewer.

- Steps to Reproduce:
  1. Open console-0196.tex in TeXworks and typeset with pdfLaTeX until the undefined-control-sequence prompt appears.
  2. Compare the continuation line beginning after EFGH in TeXworks Console Output with the same line in console-0196.log opened in a monospaced viewer.

- Expected Behavior:
  The spaces in TeX's error context keep the continuation text aligned with the command position.

- Basis for Expected Behavior:
  The generated log contains 34 leading spaces before its continuation text; issue #230 calls for monospaced console output so TeX's space-indented context remains aligned.

- Actual Behavior:
  TeXworks rendered the 34-space continuation close to the left edge, while the same raw log in a monospaced viewer placed it substantially farther right. The pinned TeXworks process stayed alive after exiting the engine prompt.

- Affected Workflow and User Impact:
  The console's visual error context is harder to correlate with the source position when diagnosing a TeX failure.

- Reproducibility:
  Undetermined

### BUG-024: Editing a large TeX source stalls the editor for seconds

- Environment and Preconditions:
  Fixed-pin TeXworks on Ubuntu 22.04.3/Xorg in an isolated process. A 21.78 MB, 180000-line text source and a 121 KB, 1000-line control were opened in that same process.

- Steps to Reproduce:
  1. Make an ordinary edit in the 1000-line control and observe when the modified marker appears.
  2. Edit the 180000-line source several times and compare visible response and process CPU activity with the control.

- Expected Behavior:
  Normal source edits complete without multi-second stalls at the tested file size.

- Basis for Expected Behavior:
  Issue #810 reports seconds-long editor freezes above 10 MB; the smaller same-process control reacted within tens of milliseconds.

- Actual Behavior:
  The small control reflected edits in about 11-28 ms. Large-source edits took about 2.1-2.7 seconds, and an edit still lacked a modified marker after 15.7 seconds while TeXworks used about 97% of one CPU.

- Affected Workflow and User Impact:
  Editing a large source interrupts typing and feedback for seconds, making the document difficult to work on.

- Reproducibility:
  Undetermined

### BUG-025: An open PDF preview stays stale after successful typesetting

- Environment and Preconditions:
  Ubuntu 22.04.3/Xorg; selected pin; pdfLaTeX; disposable document and open preview.

- Steps to Reproduce:

  1. Typeset the recorded article containing HELLO TYPESET CONTROL through the pinned TeXworks toolbar and leave its preview open.
  2. Change the line to UPDATED PREVIEW MARKER, save and typeset successfully.
  3. After five seconds, compare the still-open preview against pdftotext output from the generated PDF.
  4. Close only the preview, invoke Typeset again from the same source editor, and inspect the newly opened preview.

- Expected Behavior:
  After a successful typeset, the existing preview should display the current PDF just as a newly opened preview does.

- Basis for Expected Behavior:
  The recorded normal control and common functional expectation for the same document operation. No upstream acknowledgment or exact root-cause proof is required.

- Actual Behavior:
  The successful target produced a disk PDF containing UPDATED PREVIEW MARKER, but the continuously open preview still showed HELLO TYPESET CONTROL after five seconds. Closing only the preview and invoking Typeset again opened a new preview showing UPDATED PREVIEW MARKER. The disk PDF still extracted the same updated text.

- Affected Workflow and User Impact:
  One observed open preview retained the old marker while the output PDF and reopened preview contained the new marker.

- Reproducibility:
  Consistently reproducible
