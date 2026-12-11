# Bug QA Report

## Basic Information

- Software Under Test: novelWriter
- Software Version: 26.3b1 [2026-10-20], pinned commit 1f81dabef4dc1214057b4d9fcb604bd8fa5c59b0
- Shared Test Environment: Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic, x86_64, Xorg 1920x1080; en_US.UTF-8 application command locale; system timezone Asia/Hong_Kong (UTC+08:00), desktop session timezone unknown, verification command TZ=UTC; Python 3.12.11, PyQt 6.7.1, Qt 6.7.1, SQLite 3.50.4.

## Bug List

### BUG-001: Reloading a document resets the viewer's rendered zoom while its footer still shows 12 pt

- Environment and Preconditions:

In a fresh disposable project, Scene 1.1 was open in novelWriter's right-hand document viewer. The scene contained the synopsis 'Summary of the scene.' and body text 'alpha bravo alphaZ'. The viewer initially displayed the scene at 9 pt.

- Steps to Reproduce:

1. Open Scene 1.1 in the right-hand document viewer and observe its initial 9 pt rendering and footer.
2. Focus that viewer and press Ctrl++ three times. Confirm that the scene text visibly enlarges and the viewer footer reads 12 pt.
3. Click the viewer's own reload icon, then compare the rendered text and footer with the before and after zoom states.

- Expected Behavior:

The chosen 12 pt viewer zoom remains visually in effect when the same document reloads.

- Basis for Expected Behavior:

The viewer's own zoom footer still displayed 12 pt after reload while the rendered text matched its 9 pt baseline. A visible size indicator must describe the text size that the same viewer actually displays; the target/control screenshots establish the mismatch.

- Actual Behavior:

After reload, the rendered text returned to its original 9 pt appearance while the footer still read 12 pt. In the viewer content crop x=1198..1479, y=118..174, the reloaded screenshot differed from the 9 pt baseline at 0 of 16,074 pixels and from the enlarged screenshot at 3,542 pixels. The footer label alone therefore did not indicate the displayed text size.

- Affected Workflow and User Impact:

For this scene, a writer reviewing the document loses the enlarged reading view on reload and must restore the desired visual size. No manuscript content loss or behavior across other scenes was established.

- Reproducibility:
  Consistently reproducible

### BUG-002: Removing a scene heading leaves its old blue project-tree icon unchanged

- Environment and Preconditions:

In the fresh disposable OFF024 Fresh project, Scene 1.1 was a Novel Scene with a visible '### Scene 1.1' heading and a blue project-tree icon. An unheaded Novel Document control was also created in the same project and displayed a gray icon.

- Steps to Reproduce:

1. Open Scene 1.1 in the editor and observe its '### Scene 1.1' heading and blue project-tree icon.
2. Delete the heading line in the editor and save the scene. Confirm in the saved native document that it starts with an empty line followed by '%Synopsis: Summary of the scene.'.
3. Inspect Scene 1.1's project-tree icon after saving, and compare it with its original icon and the unheaded control document's icon.

- Expected Behavior:

The saved scene's tree icon should update to reflect that its heading is gone, rather than retaining its previous heading-associated appearance.

- Basis for Expected Behavior:

The pinned Chapters and Scenes guide states that the first heading determines which icon and information the project tree displays. After saving a scene without that heading, the retained heading icon contradicts the document's current structure; the unheaded same-project control has a different icon.

- Actual Behavior:

The heading was absent in the saved scene, but Scene 1.1's blue tree icon remained unchanged. The original before and after desktop screenshots have 0 changed pixels in the icon region x=130..147, y=151..167 (272 pixels). A later screenshot shows the unselected scene icon still blue while the unheaded control icon is gray.

- Affected Workflow and User Impact:

For this saved scene, the project tree continues to present the heading-associated icon after the heading is removed, so a writer scanning the tree sees an icon that does not reflect the scene's current content. No effect on manuscript text or other scenes was established.

- Reproducibility:
  Consistently reproducible

### BUG-003: The editor document-footer word count remains stale after saved text edits

- Environment and Preconditions:

Fixed novelWriter 26.3b1 desktop on Ubuntu 22.04.3/Xorg. In Sample Project, the Novel Document 'Making a Scene' is open in the left editor and the same document is visible in the right viewer. Before the target edit, the left editor footer, project tree, Details panel and right viewer all show 19 words.

- Steps to Reproduce:

1. Click the left editor near the end of 'Making a Scene', press Ctrl+End, and type the exact text ' zeta eta theta'.
2. Wait 5 seconds and compare the left editor footer with the project-tree row, Details panel and right viewer footer for that document.
3. Wait another 10 seconds, confirm the document is saved, and compare the counts again. Inspect the saved native document for the added words.

- Expected Behavior:

After the edited document updates and saves, the left editor's document-footer count displays 22 words, consistent with the same document's other counts.

- Basis for Expected Behavior:

The editor footer labels its value 'Words'; the same document's project-tree row, Details panel and viewer footer provide a direct in-app count control. Issue #3119 describes the document-footer count failing to update after a count change.

- Actual Behavior:

The left editor footer still read 'Words: 19 (-557)' after 5 seconds and after 15 seconds, while the project-tree row and Details panel read 22 and the right viewer footer read 'Words: 22 (-554)'. The saved native document contained the new 'zeta eta theta' text, and the desktop showed 'Saved Document' by the later screenshot.

- Affected Workflow and User Impact:

The writer sees an outdated count in the editor footer during the normal editing workflow, so the displayed progress measure can be wrong even after the document saves. No text loss was observed.

- Reproducibility:
  Consistently reproducible

### BUG-004: DOCX manuscript output ignores the text-paragraph margin settings

- Environment and Preconditions:

Fixed novelWriter 26.3b1 build on Ubuntu 22.04.3/Xorg. A disposable Sample Project Novel Document contains "# A Walk", "alpha paragraph.", and "beta paragraph.". The actual BuildSettings and DocumentBuilder interfaces produce HTML and DOCX from that same document. The text paragraph top and bottom margins are set to 0.0 or 2.0, with "Add empty lines instead of margins" disabled. This check uses the supported builder interface, not the full desktop dialog. The comparison explicitly sets a valid DejaVu Sans 12 pt text font.

- Steps to Reproduce:

1. Set the text font explicitly to DejaVu Sans 12 pt, set format.textMarginT/B to 0.0, and build the document as HTML and DOCX.
2. With the fixture unchanged, set both text paragraph margins to 2.0 and build HTML and DOCX again.
3. Compare the HTML paragraph CSS and the DOCX files, including paragraph styles.

- Expected Behavior:

The DOCX text-paragraph spacing changes when the user changes the paragraph top and bottom margin settings from 0.0 to 2.0.

- Basis for Expected Behavior:

The pinned user guide, Manuscript Build > Size & Margins, says the "Text paragraph" entry has top and bottom margin fields that control spacing for each element in the output. The same build setting visibly changes HTML paragraph CSS on the exact fixture.

- Actual Behavior:

With a valid 12 pt font, HTML output changed when text margins went from 0.0 to 2.0 em, but the two DOCX outputs remained byte-identical (SHA-256 670e70070a15647dbf000529881d5ed3eaa3d0e4a8f8473a27ad84ba07a81edc). Both builds succeeded; the DOCX styles use positive 12 pt size (w:sz=24) and positive spacing values.

- Affected Workflow and User Impact:

Writers using DOCX export cannot apply the selected text-paragraph spacing through these controls for this document. Page-layout margins were not changed or evaluated here.

- Reproducibility:
  Consistently reproducible

### BUG-005: A Note paragraph after an inserted title is indented despite Indent first paragraph being off

- Environment and Preconditions:

The pinned novelWriter 26.3b1 build runs on Ubuntu 22.04.3/Xorg. In a disposable Sample Project copy, Jane Smith is a Note document under the Characters root. Its text is “First note paragraph.” followed by “Second note paragraph.” The HTML build includes Notes and inserts titles for Note roots. First-line indent is enabled at 1.40em, and Indent first paragraph is disabled. The check uses ProjectDocument and DocumentBuilder, not the desktop dialog.

- Steps to Reproduce:

1. Build the Characters Note root and Jane Smith as HTML with Add titles for note root folders on and Indent first paragraph off.
2. Inspect the first paragraph immediately after the generated Notes: Characters title and the later Note paragraph.
3. Turn Indent first paragraph on for a Note control. Then build a Novel document with an explicit {Title} scene heading and the option off to verify the normal rule.

- Expected Behavior:

With Indent first paragraph off, the first Note paragraph after the inserted Notes title has no first-line indent; later paragraphs retain the configured 1.40em indent.

- Basis for Expected Behavior:

The pinned user guide, Formatting > First Line Indent, says “Indent first paragraph” controls the paragraph immediately following a heading. The generated Notes: Characters title precedes the target paragraph. Post-pin commit 1d5011e1 adds the no-indent initialization for inserted Note headings.

- Actual Behavior:

The target HTML had <p class='title' style='text-align: center;'>Notes: Characters</p> followed by a first Note paragraph with text-indent: 1.40em. Enabling Indent first paragraph produced byte-identical Note HTML. The Novel control showed <h2>Novel heading</h2> followed by an unindented first paragraph and an indented second paragraph.

- Affected Workflow and User Impact:

The first paragraph in this exported Note section receives unwanted indentation despite the selected setting.

- Reproducibility:
  Consistently reproducible

- Additional Observation:
  A retained fixed-build supported-interface HTML build emits a native list followed by an indented paragraph even with Indent first paragraph disabled: <p style="text-indent: 1.40em;">After list paragraph.</p>. Disabling indentation entirely removes it. The post-pin tokenizer fix resets first-paragraph state after both lists and inserted Notes titles. This is a related structural-boundary variant; no separate group, GUI dialog execution or broader typesetting claim is added.

### BUG-006: High-resolution Ctrl+wheel events do not accumulate for editor zoom

- Environment and Preconditions:

The pinned novelWriter 26.3b1 build runs on Ubuntu 22.04.3/Xorg. A real GuiDocEditor component is open with a disposable native project and 9 pt text. Qt wheel events carry the Ctrl modifier and vertical angle deltas of +60, +60, +120, or -60 units. This is a GUI-component check using dispatched Qt events.

- Steps to Reproduce:

1. Dispatch two consecutive Ctrl+wheel events with +60 vertical angle delta to the editor viewport; read the font size after each event.
2. Reset the editor zoom to 9 pt, dispatch one Ctrl+wheel event with +120, and read the font size as a normal control.
3. Reset again and dispatch one Ctrl+wheel event with -60 to check the opposite direction.

- Expected Behavior:

Two +60 deltas total the standard +120 wheel step and zoom the editor to 10 pt. A single -60 delta should not be treated as a full -120 step.

- Basis for Expected Behavior:

The editor exposes Ctrl+scroll wheel zoom. Qt represents a conventional wheel step as 120 angle units; high-resolution devices may emit fractional steps. Post-pin commit 0963a647 changes the editor to accumulate wheel deltas before applying zoom.

- Actual Behavior:

Both +60 events were accepted, but the editor stayed at 9 pt after each. The +120 control zoomed to 10 pt. After reset, one -60 event was accepted and immediately zoomed down to 8 pt.

- Affected Workflow and User Impact:

Fine upward wheel motions fail to zoom even when they sum to a full step, while a fine downward motion zooms too soon. The issue affects editor zoom ergonomics.

- Reproducibility:
  Consistently reproducible

### BUG-007: Vim I inserts before indentation instead of at the first nonblank character

- Environment and Preconditions:

Fixed novelWriter 26.3b1 on Ubuntu 22.04.3/Xorg. The real GuiDocEditor component loaded a native Novel document from a disposable project; Vim mode was enabled and test text was placed in the widget. This is a GUI-component check, not a complete desktop Preferences or save workflow.

- Steps to Reproduce:

1. Open a native Novel document in the real editor component and enable Vim mode.
2. Set the editor text to three spaces followed by 'alpha beta', then a second line 'next'; put the caret at column 8 of the first line in NORMAL mode.
3. Press I, then type X. Compare with the same action on an unindented 'alpha beta' line.

- Expected Behavior:

I places the insert caret at column 3 before 'alpha', and X produces '   Xalpha beta\nnext'.

- Basis for Expected Behavior:

The fixed-pin docs/source/features/vim_mode.rst describes I as 'Jump to first non-blank of line and enter insert'.

- Actual Behavior:

I placed the caret at column 0 in INSERT mode. X produced 'X   alpha beta\nnext'. The unindented control produced 'Xalpha beta\nnext' as expected.

- Affected Workflow and User Impact:

With indented paragraphs, this command inserts new prose or markup before the indentation instead of after it, changing the line layout and requiring repositioning.

- Reproducibility:
  Consistently reproducible

### BUG-008: Vim dd clears a nonempty line but leaves an empty paragraph behind

- Environment and Preconditions:

Fixed novelWriter 26.3b1 on Ubuntu 22.04.3/Xorg. The real GuiDocEditor component loaded a native Novel document from a disposable project; Vim mode was enabled and test text was placed in the widget. This is a GUI-component check, not a complete desktop Preferences or save workflow.

- Steps to Reproduce:

1. Open a native Novel document in the real editor component, enable Vim NORMAL mode, and set the editor text to 'alpha' followed by 'beta' on the next line.
2. Place the caret inside nonempty 'alpha' and press dd; read the resulting editor document.
3. Reset the identical two-line text, select the first line including its newline in the same real editor's INSERT mode, press Delete, and compare the resulting document.

- Expected Behavior:

Deleting the first line leaves 'beta' as the first line, without a blank paragraph; deleting the last line leaves 'alpha'.

- Basis for Expected Behavior:

The fixed-pin Vim guide defines dd as 'Delete (cut) current line'. Its known issue concerns dd on an already empty line, which this fixture does not use.

- Actual Behavior:

Vim dd on the first nonempty line produced '\nbeta'; a separate last-line variant produced 'alpha\n'. With the same 'alpha\nbeta' starting text, selecting the first line and newline then pressing Delete in INSERT mode produced 'beta'.

- Affected Workflow and User Impact:

Line deletion leaves empty manuscript paragraphs, so the writer must remove them separately to avoid unintended spacing and blank lines.

- Reproducibility:
  Consistently reproducible

### BUG-009: Vim append after line end edits the next paragraph

- Environment and Preconditions:

Fixed novelWriter 26.3b1 on Ubuntu 22.04.3/Xorg. The real GuiDocEditor component loaded a native Novel document from a disposable project; Vim mode was enabled and two-line text was set in the widget. This is a GUI-component check, not a full desktop Preferences or save workflow.

- Steps to Reproduce:

1. Open a native Novel document in the actual GuiDocEditor component with Vim NORMAL mode enabled and set two lines, 'alpha' and 'beta'.
2. Place the caret at the start of 'alpha'; press $, then a, then type X.
3. Inspect the editor text. Reset the same two lines and repeat aX from the middle of 'alpha' as a control.

- Expected Behavior:

The $aX sequence appends X to 'alpha' before its newline, giving 'alphaX\nbeta'.

- Basis for Expected Behavior:

The fixed-pin Vim guide lists $ as 'Move to end of line' and a as 'Enter insert after cursor'. In this sequence the current line is still 'alpha', so appending must stay before its line break.

- Actual Behavior:

$ moved to first-line column 5, but a crossed into the second line at column 0; X produced 'alpha\nXbeta'. From a middle-of-line position, aX correctly inserted X after the current character.

- Affected Workflow and User Impact:

A writer appending text at a paragraph end with the documented Vim motions can accidentally modify the next paragraph instead.

- Reproducibility:
  Consistently reproducible

### BUG-010: An unknown Vim key poisons the command buffer and blocks a later valid edit

- Environment and Preconditions:

Fixed novelWriter 26.3b1 on Ubuntu 22.04.3/Xorg. The real GuiDocEditor loaded a native Novel document in a disposable project; test text, Vim state and cursor were set in the widget. This is a GUI-component check, not a full desktop Preferences, loading or save workflow.

- Steps to Reproduce:

1. Load a native Novel document in the real editor component, enable Vim NORMAL mode, and set two lines, 'alpha' then 'beta'.
2. Press q followed by dd; inspect text and pending command. Reset the same text and press dd alone as a normal control.

- Expected Behavior:

An unsupported q command should be discarded so subsequent documented dd is parsed and reaches its deletion action.

- Basis for Expected Behavior:

The pinned Vim guide defines dd as a line-deletion command. An unknown input should not indefinitely consume later supported commands; the same editor dispatches dd from a fresh command buffer.

- Actual Behavior:

After q then dd, the text was unchanged and the command buffer remained 'qdd'. On the same text, dd alone reached the deletion action and changed the first line.

- Affected Workflow and User Impact:

After an unrecognized key, a writer's later valid Vim edit can silently stop working until the pending command state is cleared.

- Reproducibility:
  Consistently reproducible

### BUG-011: Vim x edits document text even while the editor is read-only

- Environment and Preconditions:

Fixed novelWriter 26.3b1 on Ubuntu 22.04.3/Xorg. The real GuiDocEditor loaded a native Novel document in a disposable project; test text, Vim state and cursor were set in the widget. This is a GUI-component check, not a full desktop Preferences, loading or save workflow.

- Steps to Reproduce:

1. Load a native Novel document in the real GuiDocEditor component; set 'alpha beta' and put the caret on its second character.
2. Enable Vim NORMAL mode, set the widget read-only, press x, and read its document text while confirming isReadOnly() remains true.
3. Reset the text, leave read-only on, disable Vim mode, type X at the same position, and compare.

- Expected Behavior:

A read-only editor must not modify the document for a Vim deletion command.

- Basis for Expected Behavior:

A read-only text editor must reject editing commands. PR #3133 specifically reports that Vim commands edited the document while it was read-only and adds a guard for that state.

- Actual Behavior:

With isReadOnly() true, x changed 'alpha beta' to 'apha beta'. Under the same read-only flag, ordinary X key input left 'alpha beta' unchanged.

- Affected Workflow and User Impact:

Vim commands can alter content during a read-only state, including the loading state cited in PR #3133. This component check establishes an in-memory edit.

- Reproducibility:
  Consistently reproducible

### BUG-012: Typing i in Vim Visual mode replaces the selected character

- Environment and Preconditions:

Fixed novelWriter 26.3b1 on Ubuntu 22.04.3/Xorg. The real GuiDocEditor loaded a native Novel document in a disposable project; test text, Vim state and cursor were set in the widget. This is a GUI-component check, not a full desktop Preferences, loading or save workflow.

- Steps to Reproduce:

1. Load a native Novel document in the real editor component, enable Vim NORMAL mode, set 'alpha beta', and place the caret at column 0.
2. Press v to select 'a', then i and type X; inspect mode, selection and resulting text.
3. Reset the text and press i then X from NORMAL mode as a control.

- Expected Behavior:

i should not enter Insert mode while the Visual selection remains active; typing X should not silently replace selected manuscript text through that mode switch.

- Basis for Expected Behavior:

PR #3133 identifies i/I in Visual mode as a bug: they switched to Insert with the selection still active, causing typing to replace it. The pinned Vim guide lists i as a Normal-to-Insert command and Visual mode as selecting text.

- Actual Behavior:

v selected 'a'; i switched to INSERT but kept that selection. Typing X produced 'Xlpha beta', losing 'a'. In NORMAL-mode control, i then X produced 'Xalpha beta'.

- Affected Workflow and User Impact:

A writer switching modes during a selection can overwrite selected manuscript characters unexpectedly.

- Reproducibility:
  Consistently reproducible

### BUG-013: Vim line-wise commands stop at a soft-wrapped display row

- Environment and Preconditions:

Fixed novelWriter 26.3b1 on Ubuntu 22.04.3/Xorg. The real GuiDocEditor component loaded a native Novel document; Vim NORMAL mode and WidgetWidth wrapping were active. Its 214 px viewport split a 214-character paragraph ending in 'TAIL' into two visual rows. This is a GUI-component check with explicit wrap configuration.

- Steps to Reproduce:

1. In the real editor component, set one 214-character paragraph consisting of 'alpha ' repeated 35 times followed by 'TAIL', then a second line 'next'; enable WidgetWidth wrapping and verify that the first logical paragraph forms two visual rows.
2. Place the caret at the start of the long paragraph and press $; record its logical column.
3. Reset the same paragraph, press A and type X; inspect the X position and remaining suffix.
4. Repeat A then X on a short unwrapped 'alpha beta' line as a control.
5. Place the caret at the paragraph start and press yy; inspect the application's Vim internal clipboard.
6. Reset and press V from the same position; inspect the selection. Compare yy on an unwrapped 'alpha beta' paragraph.

- Expected Behavior:

$ and A should use the logical paragraph end at column 214, so A then X appends after 'TAIL' rather than splitting the paragraph at a display-row boundary. Line-wise yy and V should likewise cover the full logical paragraph.

- Basis for Expected Behavior:

The pinned Vim guide describes $ as moving to the end of the line and A as entering Insert at its end. In novelWriter's native document the long paragraph is one logical line; PR #3133 specifically identifies wrapped display-line handling for $ and A as a bug.

- Actual Behavior:

The first logical paragraph had two visual rows. $ stopped at column 149. A then X inserted X at column 149 within the paragraph, ahead of the remaining 'alpha ... TAIL' suffix. The short unwrapped control appended X at its actual line end. On the same two-row paragraph, yy copied only the first 149 of 214 characters and V selected that same prefix; an unwrapped yy control copied its complete short paragraph.

- Affected Workflow and User Impact:

An author editing a wrapped prose paragraph with these Vim motions can insert at the wrong point, disrupting text away from the intended paragraph end. Line-wise copying or selection can also silently omit the paragraph tail.

- Reproducibility:
  Consistently reproducible

### BUG-014: Escape cannot leave Focus Mode while Vim mode is enabled

- Environment and Preconditions:

Fixed novelWriter 26.3b1 on Ubuntu 22.04.3/Xorg. A visible-parent real GuiDocEditor component loaded a native Novel document from a disposable project; the specified Vim/Focus state or Unicode fixture was set in the widget. This is a GUI-component check, not a full desktop Preferences, Focus Mode layout or save workflow.

- Steps to Reproduce:

1. Load a native Novel document in the real GuiDocEditor component and enable Vim NORMAL mode.
2. Set Focus Mode active, press Escape in the editor, and inspect the application's Focus Mode state.
3. Reset Focus Mode, disable Vim, press Escape again, and compare the state.

- Expected Behavior:

With Vim already in NORMAL mode and no pending command, Escape should leave Focus Mode.

- Basis for Expected Behavior:

PR #3133 explicitly states that with Vim mode enabled Escape never reached Focus Mode and fixes the priority order. The pinned guide describes Normal and Insert mode switching; here Vim was already Normal, so no Vim mode exit was needed.

- Actual Behavior:

Focus Mode remained true after Escape with Vim NORMAL active. With Vim disabled, Escape changed Focus Mode from true to false.

- Affected Workflow and User Impact:

A writer using Vim mode cannot leave Focus Mode with Escape from the editor; another UI route is required. This component test establishes state behavior, not full-screen layout changes.

- Reproducibility:
  Consistently reproducible

### BUG-015: Vim e stops before the next word when supplementary Unicode characters precede it

- Environment and Preconditions:

Fixed novelWriter 26.3b1 on Ubuntu 22.04.3/Xorg. A visible-parent real GuiDocEditor component loaded a native Novel document from a disposable project; the specified Vim/Focus state or Unicode fixture was set in the widget. This is a GUI-component check, not a full desktop Preferences, Focus Mode layout or save workflow.

- Steps to Reproduce:

1. Load a native Novel document in the real editor component, enable Vim NORMAL mode, and set ten U+1F600 emoji followed by ' alpha beta'.
2. Place the caret immediately after alpha at UTF-16 column 26 and press e; record the caret column.
3. Reset to ASCII 'alpha beta', place the caret immediately after alpha at column 5, press e, and compare.

- Expected Behavior:

At the end of alpha with beta following, e should advance to the end of beta regardless of earlier supplementary Unicode characters.

- Basis for Expected Behavior:

The pinned Vim guide defines e as moving to a next word end. PR #3133 identifies the underlying comparison error: Python string length counts codepoints while Qt cursor positions count UTF-16 units.

- Actual Behavior:

With ten emoji, the widget had 21 Python codepoints and 31 UTF-16 units; e stayed at UTF-16 column 26. On ASCII 'alpha beta', e advanced from column 5 to column 10.

- Affected Workflow and User Impact:

A writer using emoji or other supplementary characters before a passage can find Vim e navigation stuck before later words, disrupting keyboard-only edits.

- Reproducibility:
  Consistently reproducible

### BUG-016: Nested italic shortcode and Markdown spans lose their outer formatting in exports

- Environment and Preconditions:

Fixed novelWriter 26.3b1 on Ubuntu 22.04.3/Xorg. A native Novel Document contains paired, nested italic Markdown and [i] shortcodes. The real DocumentBuilder interface produces HTML and DOCX using an explicit 12 pt font. This is a supported-interface check.

- Steps to Reproduce:

1. Write `'_italic outer [i]italic inner[/i] italic tail_'` and `'[i]italic outer _italic inner_ italic tail[/i]'` as separate paragraphs in the native document.
2. Add single-level italic control paragraphs with the same words, then build the document as HTML and DOCX using the fixed application.
3. Compare the italic scope for 'italic tail' in the target and control paragraphs in both output formats.

- Expected Behavior:

The outer italic marker remains in force until its own closing marker, so 'italic tail' is italic in both mixed-marker paragraphs.

- Basis for Expected Behavior:

The pinned Advanced Formatting guide says shortcodes can be freely combined with other formatting and requires paired opening and closing markers. All target markers are paired; issue #3144 and PR #3145 identify incorrect mixed-format output as a defect.

- Actual Behavior:

HTML emitted '<em>italic outer italic inner</em> italic tail' for both mixed-marker targets. The matched single-level controls emitted '<em>italic outer italic inner italic tail</em>'. DOCX run formatting likewise marked the target tail nonitalic and the control tail italic. All builds succeeded.

- Affected Workflow and User Impact:

Mixed italic markup can silently remove formatting from the end of exported prose in HTML or DOCX.

- Reproducibility:
  Consistently reproducible

### BUG-017: Deleting a selected manuscript preset leaves no preset selected while Preview silently uses another one

- Environment and Preconditions:

Fixed novelWriter 26.3b1 on Ubuntu 22.04.3/Xorg. A copied native Sample Project is open in the real GuiMain and GuiManuscript widgets. Its My Manuscript preset is initially selected and automatically previews content. This is a GUI-component check; the second preset was submitted through the actual settings slot rather than by clicking the Settings dialog.

- Steps to Reproduce:

1. Open Manuscript Build with the My Manuscript preset selected; wait 450 ms and confirm its preview is populated.
2. Submit a second preset named Second QA build with automatic preview enabled; confirm it is selected and has a preview.
3. Click the Manuscript Build Delete button and confirm Yes to delete Second QA build. Observe the remaining list item and preview, then click Preview.
4. Close and reopen Manuscript Build and wait 450 ms before checking selection and preview again.

- Expected Behavior:

The remaining My Manuscript preset should be selected after deletion, so its details and the active preview/build settings are apparent. Reopening with that preset should show the usual automatic preview.

- Basis for Expected Behavior:

The pinned Manuscript Build guide describes a list of defined builds and the Preview/Build actions. Issue #2161 describes loss of selection after deleting a build as a failure; when a build action uses a preset, the UI must identify the selected settings. The initial selected-preset run supplies the same-build normal control.

- Actual Behavior:

After deleting Second QA build, the one remaining item My Manuscript has no selection (current row -1), while the previous Second QA build preview remains displayed. Clicking Preview silently uses My Manuscript but leaves the list unselected. After closing and reopening, it still has no selection and shows No Preview/0 characters after 450 ms; the initial selected control had 1,665 preview characters after the same wait.

- Affected Workflow and User Impact:

Writers can see stale preview content from a deleted preset or generate a preview with settings the list does not identify. The missing selection also prevents the normal automatic preview after reopening until they manually choose a preset.

- Reproducibility:
  Consistently reproducible

### BUG-018: HTML export truncates Markdown link destinations containing an apostrophe

- Environment and Preconditions:

Fixed novelWriter 26.3b1 on Ubuntu 22.04.3/Xorg. A native Novel Document contains a Markdown link whose URL has a literal apostrophe and no spaces or parentheses. The actual DocumentBuilder exports HTML with a 12 pt text font. This is a supported-interface check.

- Steps to Reproduce:

1. In a native scene write: `Read the [profile](https://example.org/o'brien) now.`
2. Export that scene to HTML with the fixed DocumentBuilder.
3. Under the same settings, export matched controls with https://example.org/o%27brien and https://example.org/obrien; inspect each generated anchor href.

- Expected Behavior:

The profile link in exported HTML retains the full destination https://example.org/o'brien, with the apostrophe escaped or otherwise safely encoded inside the href attribute.

- Basis for Expected Behavior:

The pinned Basic Formatting guide's Markdown Links section permits URL links and names spaces and parentheses as the characters that must be encoded; the target has neither. An apostrophe is valid in a URI path. An exported hyperlink must resolve to the URL entered by the writer.

- Actual Behavior:

The target output contains <a href='https://example.org/o'brien'>profile</a>. Parsing that actual HTML yields href='https://example.org/o' and a stray brien' attribute. The encoded and plain controls retain their full href destinations. All three builds completed successfully.

- Affected Workflow and User Impact:

Readers following the exported profile link can be sent to a truncated, wrong address while the visible link label looks normal.

- Reproducibility:
  Consistently reproducible

### BUG-019: Vim V-Line extends into only part of a longer next paragraph

- Environment and Preconditions:

Fixed novelWriter 26.3b1 on Ubuntu 22.04.3/Xorg. A real GuiDocEditor widget loaded a native Novel Document inside a visible QWidget. Vim mode was NORMAL. The target text was three short, hard-separated paragraphs with no soft wrapping: alpha / longer second paragraph / last paragraph. This is a GUI-component check.

- Steps to Reproduce:

1. Place the cursor at column 2 of alpha and press V to enter V-Line. Confirm the whole first line is selected.
2. Press j to extend into the longer second paragraph; inspect the selection and then press y to inspect the internal yank result.
3. Reset the identical text and compare V then y on one line; also compare character-wise v then j then y.

- Expected Behavior:

V-Line followed by j selects both complete hard-separated lines: alpha and longer second paragraph.

- Basis for Expected Behavior:

The pinned Vim Mode guide defines V-Line as per-line selection, whereas Visual is per-character selection. PR #3133 later separately changed V-Line extension to whole paragraphs. The pinned guide and matched widget controls establish the current expected behavior without assuming that the later change alone defines it.

- Actual Behavior:

V initially selected alpha in full. After j, the actual selected text and yanked clipboard were only alpha followed by the paragraph separator and longe; the cursor stopped at column 5 of the second paragraph. The remainder r second paragraph was omitted. Single-line V/y selected alpha completely, and ordinary Visual v/j/y made an intentionally partial character selection.

- Affected Workflow and User Impact:

A writer using V-Line to copy or delete multiple unequal-length lines can silently omit the rest of a selected line.

- Reproducibility:
  Consistently reproducible

### BUG-020: Writing Statistics invents one word for a zero-change first session and fails to hide it

- Environment and Preconditions:

Fixed novelWriter 26.3b1 on Ubuntu 22.04.3/Xorg. The real GuiWritingStats Qt dialog reads a native Sample Project session log with an initial offset of 100 words and two 600-second sessions. In the target log, total novel words are 100 after the first session and 102 after the second. A matched control log uses totals 101 and 103. This is a GUI-component check.

- Steps to Reproduce:

1. Open Writing Statistics with the control log and Hide zero word count enabled; observe that its two sessions display 1 and 2 words changed.
2. Open a fresh Statistics dialog on the target log, keeping the initial offset at 100 and Hide zero word count enabled; inspect both rows and the first session word count.
3. Turn Hide zero word count off and inspect the first session again. Use Session Start ordering only to align the rows.

- Expected Behavior:

The 10-minute first target session changed zero words (100 to 100), so it is hidden when Hide zero word count is on and displayed as 0 when the switch is off. The second target session shows 2.

- Basis for Expected Behavior:

The pinned Writing Statistics guide says a session is logged when it lasts more than five minutes even if total word count does not change. The actual dialog exposes a Hide zero word count switch, whose label requires zero-change rows to be filtered. The native initial and record values give a direct count oracle.

- Actual Behavior:

With Hide zero word count on, the target zero-change first session remained visible as Words 1, followed by Words 2. Turning the switch off still showed Words 1. The matched +1/+2 control correctly showed 1 and 2 under the same enabled filter. Original session JSONL and dialog receipt establish the 100-word initial offset and 100-word first target total.

- Affected Workflow and User Impact:

A writer can see fictitious progress for a session with no word-count change, and the zero-word filter cannot remove that first session.

- Reproducibility:
  Consistently reproducible

### BUG-021: Bare URLs lose the remainder of an ampersand query when exported to HTML

- Environment and Preconditions:

Fixed novelWriter 26.3b1 in the Ubuntu 22.04.3/Xorg runtime. The real ProjectDocument and DocumentBuilder interfaces built a native Sample Project document to HTML with a 12 pt text font. The target paragraph contained the bare URL https://example.org/path?a=1&b=2. A same-build control used the same query string inside explicit Markdown link syntax.

- Steps to Reproduce:

1. Write '# A Walk' followed by 'Read https://example.org/path?a=1&b=2 now.' into the native project document, then build it to HTML with DocumentBuilder.
2. Parse the generated HTML anchor and inspect its href and the visible text after the anchor.
3. Replace the paragraph with `'Read [query](https://example.org/?a=1&b=2) now.'`, rebuild under the same settings, and inspect that anchor as a control.

- Expected Behavior:

The bare URL remains one clickable link with both query parameters, including b=2; the exported anchor destination should represent the full typed URL.

- Basis for Expected Behavior:

The pinned Basic Formatting guide promises that bare https URLs become clickable. The target string contains no spaces or parentheses, which are the guide's stated URL restrictions. The matched explicit-link control confirms that HTML export can preserve both query parameters.

- Actual Behavior:

The target HTML contains <a href='https://example.org/path?a=1&amp'>https://example.org/path?a=1&amp</a>;b=2. An HTML parser reads the href as https://example.org/path?a=1&; the semicolon and b=2 sit outside the link. The explicit Markdown-link control parses to the complete href https://example.org/?a=1&b=2.

- Affected Workflow and User Impact:

A writer exporting a manuscript with a bare URL containing multiple query parameters produces a link to the wrong destination; readers cannot follow the intended b=2 parameter from the generated HTML.

- Reproducibility:
  Consistently reproducible

### BUG-022: Vim x and dw at a paragraph end silently join the next paragraph

- Environment and Preconditions:

Fixed novelWriter 26.3b1 on Ubuntu 22.04.3/Xorg. The real GuiDocEditor loaded a native Sample Project document, with Vim NORMAL mode enabled. The two unwrapped paragraphs were 'alpha' and 'beta'; the caret was placed at the end of 'alpha', before its paragraph break.

- Steps to Reproduce:

1. In the loaded real editor, set the text to 'alpha\nbeta', position the NORMAL-mode caret at column 5 of the first paragraph, and press x. Record the resulting document text.
2. Reset the same text and caret, press dw, and record the result.
3. For controls, put the caret on the last visible character and press x; separately press dw inside 'alpha beta' and compare the paragraph structure.

- Expected Behavior:

At the end of a paragraph, character and word deletion should stop at that line boundary instead of consuming the separator and joining the next paragraph.

- Basis for Expected Behavior:

The pinned Vim guide defines x as deleting the character under the cursor and dw as deleting to the next word start. The post-pin PR #3133 explicitly identifies line-end crossing as a bug and changes x and dw to stop at the line end. The controls show normal deletion inside a paragraph.

- Actual Behavior:

From 'alpha\nbeta' at first-paragraph column 5, both x and dw produced 'alphabeta'. The x control from column 4 produced 'alph\nbeta'; the dw control inside 'alpha beta\ngamma' preserved the newline while deleting within the first paragraph.

- Affected Workflow and User Impact:

A writer deleting at the end of a line unintentionally merges two manuscript paragraphs, changing document structure and requiring manual repair.

- Reproducibility:
  Consistently reproducible


### BUG-023: Notes-only Writing Statistics subtracts the Novel word baseline from its first session

- Environment and Preconditions:

Fixed novelWriter 26.3b1 on Ubuntu 22.04.3/Xorg. The real GuiWritingStats dialog opened a native project with a valid sessions.jsonl fixture. The target log started with a 100-word Novel baseline and no Notes, then recorded Notes totals 3 and 5 in two ten-minute sessions while Novel stayed at 100. The control log had zero Novel baseline and identical Notes totals.

- Steps to Reproduce:

1. Load the target native session log with project offset 100, session totals Novel 100/100 and Notes 3/5, then open Writing Statistics.
2. Enable both 'Count novel files' and 'Count note files', record the two Words values, then disable 'Count novel files' and record the Notes-only values.
3. Repeat with a control log whose Novel offset and totals are zero but Notes totals and timings are unchanged.

- Expected Behavior:

A Notes-only filter should report three Notes words gained in the first session and two in the second, regardless of the unchanged Novel baseline.

- Basis for Expected Behavior:

The pinned statistics guide promises filters on session data; the actual dialog labels the Novel and Notes category switches. The native log records separate Novel and Notes totals, and the two target/control logs have exactly the same Notes series. An unchanged excluded Novel category cannot change the Notes-only word gain.

- Actual Behavior:

With both categories enabled, the target dialog showed 3 then 2 words. With only Notes enabled it showed 1 then 2. The zero-Novel-baseline control showed 3 then 2 in both modes. The target filter therefore uses the 100-word total project offset against the Notes-only first entry and clamps the negative result to 1.

- Affected Workflow and User Impact:

Writers tracking notes separately see a false first-session productivity count when a project already contains Novel prose, corrupting category-specific statistics and exported filtered data.

- Reproducibility:
  Consistently reproducible

### BUG-024: Previous search skips the nearest match when starting between occurrences

- Environment and Preconditions:

Fixed novelWriter 26.3b1 on Ubuntu 22.04.3/Xorg. The real GuiDocEditor loaded a native Novel document and searched the text 'alpha one alpha two alpha' for 'alpha'. Matches occupy character ranges 0-5, 10-15 and 20-25. Search looping was enabled and next-file search disabled.

- Steps to Reproduce:

1. Open the document search box, enter 'alpha', and place the editor caret at position 18 between the second and third matches, with no selection.
2. Press Shift+Return in the search box and record the selected range and result counter.
3. As controls, select the third match then press Shift+Return, and separately start again from position 18 and press Return.

- Expected Behavior:

A previous search from position 18 should choose the nearest preceding occurrence at 10-15, the second 'alpha'.

- Basis for Expected Behavior:

The pinned Search & Replace guide defines Shift+Return as searching for the previous occurrence. Position 18 is after the second occurrence and before the third. The selected-third control demonstrates that backward search can choose the second match, while the forward control establishes the match positions.

- Actual Behavior:

From an unselected caret at position 18, Shift+Return selected the first occurrence at 0-5 and displayed 1/3, skipping the nearest previous match at 10-15. From the selected third occurrence, Shift+Return correctly selected the second at 10-15; forward search from position 18 selected the third at 20-25.

- Affected Workflow and User Impact:

Writers searching backward from an editing position can jump over the relevant nearest match, forcing repeated navigation or manual scanning in long manuscripts.

- Reproducibility:
  Consistently reproducible

### BUG-025: Project Search selects the wrong text after a supplementary Unicode character

- Environment and Preconditions:

Fixed novelWriter 26.3b1 on Ubuntu 22.04.3/Xorg. A native Novel document is loaded into the real GuiDocEditor and its matches into the real GuiProjectSearch result model. The target document contains '### Scene' followed by '😀 cat in the room'; the control instead has 'A cat in the room'.

- Steps to Reproduce:

1. In a native Novel document, enter '### Scene', a blank line, then '😀 cat in the room'. Search the document for 'cat' using the Project Search component.
2. Double-click its result and inspect the actual editor selection.
3. Repeat with the same document structure but replace the emoji with the ASCII character 'A'.

- Expected Behavior:

Opening the 'cat' result should select exactly 'cat' in both documents.

- Basis for Expected Behavior:

The pinned manual says Project Search searches through project documents. A result for 'cat' is useful only if opening it reaches that match; the ASCII control exercises the same result-opening path and selects 'cat'.

- Actual Behavior:

For the emoji document, Project Search returned codepoint start 13 and emitted (start 13, length 3), but the Qt editor selected ' ca' at UTF-16 positions 13-16. In the ASCII control, the same start and length selected 'cat'. A second document with an emoji later before 'cat' also selected ' ca'.

- Affected Workflow and User Impact:

Writers using supplementary characters such as emoji before a search hit land on the wrong text when opening a Project Search result. Editing or replacing the selected text can affect the wrong characters.

- Reproducibility:
  Consistently reproducible

### BUG-026: An incomplete Project Search regex raises an uncaught exception in the Qt search component

- Environment and Preconditions:

Fixed novelWriter 26.3b1 on Ubuntu 22.04.3/Xorg. A real GuiProjectSearch widget is bound to a native project and Qt main progress bar; its RegEx Mode toggle is enabled. The editor and project are the same in all controls.

- Steps to Reproduce:

1. In the real Qt GuiProjectSearch component bound to a native project, enable RegEx Mode, type the incomplete expression '(' and press Return in its search field.
2. Observe the component process log and traceback.
3. As controls, submit '(' with RegEx Mode disabled and submit the valid expression 'Scene' with RegEx Mode enabled.

- Expected Behavior:

An incomplete search pattern should be rejected or shown as a recoverable validation error by the search component.

- Basis for Expected Behavior:

RegEx Mode is an exposed Project Search UI option. A partially typed query is ordinary user input; the literal and valid-regex controls establish that submitting a query through the same widget can return normally.

- Actual Behavior:

Submitting '(' with RegEx Mode enabled raised an uncaught re.error from DocSearch.iterSearch through GuiProjectSearch._processSearch. The literal and valid-regex controls returned normally. The full traceback and pre-submit state are saved; the evidence does not establish a full main-window crash or a reliable numeric exit code.

- Affected Workflow and User Impact:

A writer entering an incomplete expression in Project Search encounters an unhandled component exception instead of a recoverable validation message.

- Reproducibility:
  Consistently reproducible

### BUG-027: A short writing session with a changed word count is silently omitted when character count is unchanged

- Environment and Preconditions:

Fixed novelWriter 26.3b1 on Ubuntu 22.04.3. A native Novel project and document are loaded. The actual ProjectDocument and Index scan an initial 'alphabeta' paragraph, yielding 306 Novel words and 1876 Novel characters in the project. The real SessionLog starts a short session.

- Steps to Reproduce:

1. Replace the document paragraph 'alphabeta' with 'alph beta', save it, rescan it through the real index and update project counts. This raises Novel words to 307 while leaving Novel characters at 1876.
2. Call SessionLog.appendSession(0) before five minutes elapse, then read the native session records.
3. As controls, repeat the same process with 'alpha beta' (words +1, characters +1) and with unchanged 'alphabeta' (no count change).

- Expected Behavior:

The word-count change should cause the short target session to be recorded; an unchanged short session may be omitted.

- Basis for Expected Behavior:

The pinned Writing Statistics manual explicitly says a session is recorded if it lasts more than five minutes or the total word count changed. Both target and positive control changed the total word count by one; the target's unchanged character count is not an exception in the guide.

- Actual Behavior:

The target project moved from (Novel words 306, Novel characters 1876) to (307, 1876), but appendSession returned false and iterRecords returned an empty list. The +1 word/+1 character control returned true and wrote initial plus session records; the no-change control returned false with no records.

- Affected Workflow and User Impact:

A writer who revises a short passage into more words without changing its character count loses the session entirely from Writing Statistics, understating writing activity and daily progress.

- Reproducibility:
  Consistently reproducible

### BUG-028: Project Search fails to add a document when editing creates its first match

- Environment and Preconditions:

Fixed novelWriter 26.3b1 on Ubuntu 22.04.3/Xorg. A native Novel project is open in the real editor and GuiProjectSearch. The query 'uniqueq' initially has no match in the target document; a matched control document initially has one.

- Steps to Reproduce:

1. Search the native project for 'uniqueq' while the target document says 'before only'; verify the target is absent from search results.
2. Edit and save that document to say 'before uniqueq', then deliver its document-changed notification to GuiProjectSearch.textChanged; inspect the result model.
3. As a control, start with 'before uniqueq', change and save it to 'before uniqueq uniqueq', and deliver the same notification.

- Expected Behavior:

After a saved edit creates the document's first matching term, the active search result list should include that document and its new hit, just as it updates an already listed document.

- Basis for Expected Behavior:

The pinned guide defines Project Search as searching the entire project. The widget's document-changed refresh path updates an existing result to two hits in the matched control; the first-hit target should follow the same live-result contract after notification.

- Actual Behavior:

The target native document and editor both contained 'before uniqueq' after the edit, but the model still had no entry and zero rows after textChanged. The control document moved from one to two hits in the same result model after the same notification.

- Affected Workflow and User Impact:

A writer can add a searched term to a previously unmatched document and save it, yet the active project search still omits the document until a full manual search is run again.

- Reproducibility:
  Consistently reproducible

### BUG-029: Writing Statistics shows a negative session duration across the daylight-saving fall-back

- Environment and Preconditions:

Fixed novelWriter 26.3b1 on Ubuntu 22.04.3 with process timezone America/New_York. A native project session log is built through the actual SessionLog.createInitial/createRecord methods using novelWriter's formatTimeStamp conversion from UTC epoch seconds, then loaded by the real GuiWritingStats dialog.

- Steps to Reproduce:

1. Create a 20-minute session spanning the 2026-11-01 daylight-saving fall-back, from 05:50 UTC (01:50 EDT) to 06:10 UTC (01:10 EST), and write the app-generated local start/end strings to a native sessions.jsonl file.
2. Open Writing Statistics and inspect the session Length and Sum Totals fields.
3. As a control, use the same 20-minute UTC interval on the preceding ordinary day and inspect the same fields.

- Expected Behavior:

Both sessions should have a positive 20-minute length and total because each UTC end instant is 1200 seconds after its start.

- Basis for Expected Behavior:

The pinned Writing Statistics guide describes session lengths and totals. Elapsed duration is the difference between actual start and end instants; the original receipt records the exact UTC instants, timezone and app-generated local strings. The ordinary-day control confirms the widget's intended 20-minute display.

- Actual Behavior:

The fall-back session's true elapsed time was 1200 seconds, but the stored local strings were '2026-11-01 01:50:00' and '2026-11-01 01:10:00'. GuiWritingStats parsed a duration of -2400 seconds and displayed '-1:20:00' for both Length and Sum Totals. The ordinary-day control parsed 1200 seconds and displayed '00:20:00'.

- Affected Workflow and User Impact:

Writers whose session crosses a daylight-saving clock rollback see a negative writing duration and incorrect aggregate time, corrupting the statistics they use to track work.

- Reproducibility:
  Consistently reproducible

### BUG-030: Rich HTML paste inserts text marked display:none into the manuscript

- Environment and Preconditions:
  The recorded component tests used CPython 3.12.13 with novelWriter 26.3b1 built from the fixed source archive (SHA-256 3bd8efd3d8820fabb6cde05dbfdc623f8977cca2ad934a3036a272a1c6983d7d). Most checks used PyQt6 6.7.1/Qt6 6.7.2 with QT_QPA_PLATFORM=offscreen on Ubuntu Linux; X11 drag used test xcb libraries and Xvfb, and font round-trip also used a separate test PyQt6/Qt6 6.11.0 environment. These are real fixed-pin component and main-window checks, not complete desktop runs. The actual GuiDocEditor receives a Qt HTML MIME fragment with nested bold/italic text, a display:none HIDDEN span and Visible text.

- Steps to Reproduce:

  1. Load the real GuiDocEditor with the native project.
  2. Place the retained HTML fragment into QMimeData and call the actual insertFromMimeData route.
  3. Inspect the inserted editor text and formatting markers.

- Expected Behavior:
  The converted manuscript contains the visible pasted text without converting an explicitly hidden span into visible prose.

- Basis for Expected Behavior:
  The HTML fragment distinguishes visible text from display:none content. Formatting conversion may simplify presentation, but should not silently materialize hidden text in the manuscript.

- Actual Behavior:
  The editor inserted **_Both_** **Tail** HIDDEN Visible. The nested formatting was retained for this fragment, but HIDDEN became ordinary manuscript text.

- Affected Workflow and User Impact:
  Pasting HTML can insert content that the source fragment marks invisible into the author’s manuscript.

- Reproducibility:
  Consistently reproducible
