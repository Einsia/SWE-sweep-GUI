# Bug QA Report

## Basic Information

**Software Under Test:** Zettlr

**Software Version:** 4.6.0; fixed commit 4f0d60727dc061f2888b3961c6b35e5b528cef17.

**Shared Test Environment:** Fixed x86_64 executable and app.asar; Ubuntu 22.04.3/Xorg desktop observations, with a separate Ubuntu 22.04 Xvfb external-edit check for BUG-030.

## Bug List

### BUG-001: Vim substitution keys insert literal letters in normal mode

**Environment and Preconditions:**

Vim mode was enabled in Preferences; the live note contained separate first and second lines for substitution, and Escape was sent before each key.

**Steps to Reproduce:**

1. Focused the first line, pressed Escape then s; undid that change, focused the second line, pressed Escape then S.

**Expected Behavior:**

Normal-mode s substitutes a character and S substitutes a line.

**Basis for Expected Behavior:**

The assigned normal-mode Vim s and S command semantics are character and line substitution; the status bar confirmed Vim mode.

**Actual Behavior:**

The first line changed from 'First line for Vim substitution.' to 'First line fsor Vim substitution.'; the second became 'Second liSne for Vim substitution.' Both keys inserted literal letters and the status bar still showed Mode: Vim. Control: The same editor accepted ordinary text input and Undo restored the first line before the S check; the separate s and S captures show the commands reached the focused editor.

**Affected Workflow and User Impact:**

Vim users cannot invoke these substitution commands in this observed editor state and instead alter the note text.

**Reproducibility:**
  Consistently reproducible

### BUG-002: Two-term full-text search includes single-term files

**Environment and Preconditions:**

Zettlr's full-text search indexed a workspace containing alpha.md with only quartzalpha, beta.md with only quartzbeta, and both.md with both terms; a fourth date-title.md contained quartzalpha.

**Steps to Reproduce:**

1. Entered the exact query 'quartzalpha quartzbeta' in the Search across all files sidebar and clicked Search; inspected the visible result list and renderer text through CDP.

**Expected Behavior:**

Only the note containing both terms appears.

**Basis for Expected Behavior:**

The complete #6517 report states that whitespace-separated search terms should use AND. The pinned Zettlr source test compile-search-terms.spec.ts expects "boat ship" to compile as two AND terms, and the pinned search provider invokes that Boolean compiler for full-text search. The same pinned search implementation says all required terms must match before a file is returned.

**Actual Behavior:**

The query quartzalpha quartzbeta reported 5 matches across 4 files, including alpha.md containing only quartzalpha and beta.md containing only quartzbeta; both.md contained both terms. Control: separate quartzalpha and quartzbeta searches showed 3 and 2 matching files, and the archived fixture files independently confirm which terms each note contains.

**Affected Workflow and User Impact:**

A user narrowing a full-text search with two terms receives unrelated single-term notes and must manually filter the results.

**Reproducibility:**
  Consistently reproducible

### BUG-003: URL-shaped image alt text overrides a local image destination

**Environment and Preconditions:**

The opened Markdown note contained the same local ./test.png destination in three image links: ordinary alt text, https://example.com alt text, and a reachable local HTTP image URL as alt text. The two fixture images had distinct SHA256 values.

**Steps to Reproduce:**

1. Opened the note in preview, inspected each rendered image and its live source/dimensions, and served the reachable alt URL from the task VM on port 8777.

**Expected Behavior:**

The local test.png renders regardless of whether alt text is a non-image URL or an existing remote-image URL.

**Basis for Expected Behavior:**

In Markdown image syntax, the parenthesized destination is the image resource and square-bracket text is alternate text; all three inputs used ./test.png as destination.

**Actual Behavior:**

The ordinary-alt control loaded local test.png at 1920x1080. The example.com alt link instead used https://example.com/ as its source and showed an 'Image not found' tile; the reachable-URL alt link used http://127.0.0.1:8777/remote.png as its source, loaded that different image, and produced a GET 200 server log. Neither URL-alt link used the local destination. Control: The ordinary 'Local control' alt text with the identical ./test.png destination loaded the local fixture successfully in the same preview.

**Affected Workflow and User Impact:**

A local image can disappear or be replaced by an unrelated network image solely because its alt text looks like a URL, misleading readers of the note preview.

**Reproducibility:**
  Consistently reproducible

### BUG-004: Triple emphasis loses italic styling in editor preview

**Environment and Preconditions:**

The live markup.md note contained 'Triple emphasis: ***Test***', 'Italic control: *Test*', and 'Bold control: **Test**'; Preview rendering was enabled.

**Steps to Reproduce:**

1. Inspected the live preview and computed styles for the three lines, then used Zettlr's Export current file popover to export the same note as Simple PDF to the current directory and inspected the resulting PDF text/font mapping.

**Expected Behavior:**

Markdown triple emphasis should display Test in both bold and italic in preview, matching the exported PDF.

**Basis for Expected Behavior:**

Markdown ***Test*** combines bold and italic; Zettlr exported the same source to PDF with both font traits.

**Actual Behavior:**

Preview gave the triple-emphasis Test font-weight 700 but font-style normal. Its italic-only control was italic and its bold-only control was bold. The exported markup.pdf placed the triple-emphasis Test in a bold-italic font and encoded it as <i><b>Test</b></i>. Control: The adjacent italic and bold preview controls styled correctly; Zettlr's own PDF export successfully preserved both styles on the same triple-emphasis source.

**Affected Workflow and User Impact:**

A writer checking emphasis in the live editor sees a different style than the exported PDF and may miss intended italic emphasis before publication.

**Reproducibility:**
  Consistently reproducible

### BUG-005: Table preview hides brace-delimited text at a cell end

**Environment and Preconditions:**

The opened Markdown note contained a two-row table with 'One of {Active, Pending Approval, Removed}' in the first body cell and the same text followed by ' suffix' in the second body cell; Zettlr was in preview rendering.

**Steps to Reproduce:**

1. Focused the first visual table cell, moved focus out, then read the rendered row text with CDP and captured the desktop.

**Expected Behavior:**

The complete brace-delimited text remains visible.

**Basis for Expected Behavior:**

The braces were literal source text in the Markdown cell, and the adjacent row displayed identical brace text when followed by a suffix.

**Actual Behavior:**

The first rendered row read 'One of' followed by 'Alpha'; the brace-delimited options were absent. The Markdown fixture still contained the complete cell text. Control: The second row with 'One of {Active, Pending Approval, Removed} suffix' rendered the full brace-delimited text, showing the table and its preview were otherwise functioning.

**Affected Workflow and User Impact:**

A table cell ending with Pandoc-style braces hides option text from readers of the visual table even though that text remains in the source note.

**Reproducibility:**
  Consistently reproducible

### BUG-006: New JSON and YAML filenames retain an extra Markdown extension

**Environment and Preconditions:**

Pinned Zettlr 4.6.0 on Ubuntu/X11 with an isolated profile whose newFileNamePattern is the default %id.md. A disposable workspace folder is selected and the File > New file submenu offers Markdown, YAML, and JSON.

**Steps to Reproduce:**

1. Selected File > New file > JSON, left the generated filename unchanged, and saved it in the disposable folder. Repeated with Markdown as a normal control, then YAML as a second non-Markdown variant. Captured each save dialog and the resulting editor tabs, then read the actual directory filenames and the profile's newFileNamePattern setting.

**Expected Behavior:**

Choosing JSON or YAML should create a filename with the selected format's extension without retaining the Markdown-only .md segment from the default filename pattern; choosing Markdown should retain one .md extension.

**Basis for Expected Behavior:**

The complete #5703 discussion says the selected file format should determine its filename extension. A June 2026 commenter specifically reports that Zettlr 4.6 changed the final extension but still generates {ID}.md.json and analogous names; the maintainer earlier called the format-dependent naming issue a bug and proposed a dynamic %ext variable. The pinned File menu visibly distinguishes JSON, YAML, and Markdown.

**Actual Behavior:**

The JSON save dialog proposed 20261119115004.md, and saving without editing created 20261119115004.md.json. The YAML route created 20261119115109.md.yaml. By contrast, the Markdown control created 20261119115056.md with only one extension. The isolated profile retained newFileNamePattern=%id.md throughout. Control: The Markdown command using the same default pattern produced exactly one .md extension. Both non-Markdown commands appended their selected final extension yet left the preceding .md text in the basename, so the extra segment is tied to the format switch rather than the timestamp generator.

**Affected Workflow and User Impact:**

Users creating JSON or YAML notes with the shipped filename pattern receive filenames that misleadingly include .md and must rename them to use the expected {ID}.json or {ID}.yaml naming convention in paths, references, and handoff.

**Reproducibility:**
  Consistently reproducible

### BUG-007: Split-view status bar crosses distraction-free text

**Environment and Preconditions:**

The live Zettlr window had a three-pane split editor, with separate status bars at the bottom of the panes and content in the upper-right document.

**Steps to Reproduce:**

1. Pressed Ctrl+J in the split-view window and captured the resulting distraction-free layout and live status-bar geometry.

**Expected Behavior:**

Distraction-free mode should leave the document unobstructed.

**Basis for Expected Behavior:**

Distraction-free mode should keep its continuous text unobstructed; the pre-action status bar was at a pane boundary.

**Actual Behavior:**

The upper-right pane's status bar remained at y=535.75-563 across the middle of the continuous distraction-free document, covering the text flow near lines 09-11. The lower status bar remained at the bottom. Control: The before capture established the status bar at the bottom of a bounded upper-right pane; the after capture showed distraction-free text extending through that location.

**Affected Workflow and User Impact:**

In this split layout, a horizontal status bar interrupts reading and editing text mid-document in distraction-free mode.

**Reproducibility:**
  Consistently reproducible

### BUG-008: File manager omits uppercase JPG files

**Environment and Preconditions:**

The pinned Zettlr desktop had Images enabled under Advanced > File Treatment > Display in file manager. The work directory contained control.jpg and target.JPG with identical 646-byte contents and SHA256.

**Steps to Reproduce:**

1. Enabled image display in File Treatment, filtered the live workspace tree for control and then target, renamed target.JPG to target.jpg without changing its contents, and repeated the target filter.

**Expected Behavior:**

The file manager lists the uppercase .JPG image when image display is enabled, as it lists identical lowercase .jpg images.

**Basis for Expected Behavior:**

The live File Treatment preference explicitly enables Images in the file manager; control.jpg with identical bytes appears in that same view.

**Actual Behavior:**

The control filter listed control.jpg, but the target filter showed only the work directory while target.JPG existed on disk. After changing only its extension to .jpg, the same target filter listed target.jpg. Both files had SHA256 cb86401cf6b98c092fca81dd3fa141dfcda328fbf8122b632b01bc67f9151aeb.

**Affected Workflow and User Impact:**

Users cannot find uppercase JPG images through the enabled file manager view until renaming those files.

**Reproducibility:**
  Consistently reproducible

### BUG-009: Subscript and superscript markers remain literal in editor preview

**Environment and Preconditions:**

A note with H~2~O and 2^10^ was open in Preview, beside plain controls H2O and 210.

**Steps to Reproduce:**

1. Opened the note in Preview and inspected the live renderer and computed styles for H~2~O and 2^10^; compared Zettlr's Simple PDF export of the same note.

**Expected Behavior:**

The 2 is lowered and the 10 is raised in preview, matching the exported PDF.

**Basis for Expected Behavior:**

Zettlr's own PDF export renders the same H~2~O and 2^10^ source with lowered and raised smaller text, respectively.

**Actual Behavior:**

Preview displayed literal tilde and caret markers and kept the numeric text at the baseline 18px size. The same exported PDF lowered 2 and raised 10. Control: the plain H2O and 210 controls and other preview styles remained visible.

**Affected Workflow and User Impact:**

The editor preview misrepresents chemical and mathematical notation that the export formats as subscript and superscript.

**Reproducibility:**
  Consistently reproducible

### BUG-010: Export option label does not toggle its checkbox

**Environment and Preconditions:**

The live export popover for linked-target.md showed the checked 'Open after export' checkbox in the fixed Ubuntu GNOME build.

**Steps to Reproduce:**

1. Clicked the visible 'Open after export' text at x805,y333, read the checkbox state through the live renderer, then clicked the checkbox square at x715,y333 and read it again.

**Expected Behavior:**

Clicking the visible setting label should toggle the same checkbox as clicking its square, as the claim specifies.

**Basis for Expected Behavior:**

The visible setting label and its enabled checkbox represent one Open after export option; clicking the square did toggle it.

**Actual Behavior:**

The checkbox stayed checked after the label click and changed to unchecked after the square click. The popover remained open for both actions. Control: The square click changed the same checkbox from checked to unchecked, proving the control was enabled and the observed label click was not a disabled-state artifact.

**Affected Workflow and User Impact:**

A user clicking the setting text cannot change the automatic-open option and must find the small checkbox square.

**Reproducibility:**
  Consistently reproducible

### BUG-011: Search labels a dated note by filename instead of heading

**Environment and Preconditions:**

The Markdown document name display preference was set to "Title or first heading level 1 if applicable." The open workspace included 20261119062200.md, whose first heading was "Research Interview Notes" and whose body contained TITLE_ORACLE_OFF005_622.

**Steps to Reproduce:**

1. Checked the selected document name display option and the file manager label, searched all files for TITLE_ORACLE_OFF005_622, then inspected the result row and its heading-aware result filter.

**Expected Behavior:**

The dated note is labeled by its descriptive first heading in the global-search results under the selected document name display setting.

**Basis for Expected Behavior:**

The live preference says it determines how Zettlr displays Markdown files in various places and selects title or first level-one heading; the file manager displays the same note as Research Interview Notes.

**Actual Behavior:**

The search result row was labeled 20261119062200.md even though the file manager displayed Research Interview Notes and the search-result filter recognized that heading. The matching body text appeared below the numeric filename.

**Affected Workflow and User Impact:**

When navigating search hits from timestamp-named notes, users must inspect snippets or filter manually to identify the note by its descriptive title.

**Reproducibility:**
  Consistently reproducible

### BUG-012: Escape leaves top-level menus open

**Environment and Preconditions:**

Pinned Zettlr 4.6.0 desktop, focused main window with a note open and no modal dialog.

**Steps to Reproduce:**

1. Opened each File, Edit, View, Window, and Help top-level menu by pointer; sent Escape once while each menu was open; then clicked outside as a control.

**Expected Behavior:**

Escape dismisses an open top-level menu without activating a command.

**Basis for Expected Behavior:**

The standard Escape keyboard convention for dismissing an open menu, reinforced by the source issue's specifically named expected interaction and the live menu's click-outside dismissal.

**Actual Behavior:**

All five menus remained visibly open after Escape. Clicking outside closed each menu. The File and View before/after/control states are frozen as decisive screenshots. Control: Clicking outside the same open menu dismissed it, confirming the menu was responsive and could be closed.

**Affected Workflow and User Impact:**

Keyboard users cannot dismiss the menu with Escape and must use a pointer action to return to the editor.

**Reproducibility:**
  Consistently reproducible

### BUG-013: Previous File opens a new tab despite the tab-reuse setting

**Environment and Preconditions:**

The General preference 'Avoid opening files in new tabs if possible' was visibly checked. Two disposable notes, A/a.md and B/b.md, were in the same workspace; split-view panes were already present.

**Steps to Reproduce:**

1. Clicked A in the file tree, then B in the same tree; B replaced A in the active left-pane tab. Clicked the Previous File toolbar arrow once.

**Expected Behavior:**

Previous File should reopen A in the existing left-pane tab when the avoid-new-tabs preference is checked.

**Basis for Expected Behavior:**

The live General preference explicitly requests avoiding new tabs; its observed ordinary file-tree behavior establishes the applicable control. The issue's own reproduction describes Previous File as the failing route.

**Actual Behavior:**

File-tree navigation reused one left-pane tab, but Previous File added a separate A tab beside B in that same pane. The right split pane remained unchanged. Control: Opening B from the file manager replaced A in the same tab while the preference remained checked, so tab reuse worked for ordinary file selection.

**Affected Workflow and User Impact:**

Back navigation accumulates tabs despite the selected tab-reuse setting, disrupting a single-tab file browsing workflow.

**Reproducibility:**
  Consistently reproducible

### BUG-014: Undo restores saved text but still prompts to save on close

**Environment and Preconditions:**

Pinned Zettlr 4.6.0 desktop with Autosave set to Never and a saved disposable Markdown note open in Normal input mode. The note was clean before the edit.

**Steps to Reproduce:**

1. Captured the clean note, inserted QA_UNDO_TEST_0728 at the end of its body, pressed Ctrl+Z once, and compared the visible text and tab state. Repeated with a fresh TESTCLOSE insertion and Undo, then pressed Ctrl+W; finally canceled the prompt and saved the unchanged note.

**Expected Behavior:**

After Undo restores the exact saved text, the note returns to a clean state and closing it does not request a save.

**Basis for Expected Behavior:**

The live tab and close dialog use the unsaved state to guard actual edits; an Undo that restores the saved content has no remaining change to save. The unchanged on-disk SHA256 and restored visible body establish that state for this fixture.

**Actual Behavior:**

The inserted text disappeared after Undo and the on-disk note retained SHA256 c3238a6617e2006cd2c8faabe2549e0cb2ffd4a6e565496cd42b4603e4898710 before and after the repeated edit/Undo. Nevertheless the tab kept an unsaved asterisk and Ctrl+W opened an Unsaved changes prompt. Saving without a text change removed the asterisk. Control: The initial saved note had no asterisk; inserting text created one, and Ctrl+S cleared it after Undo. The same editor accepted and undid the inserted text.

**Affected Workflow and User Impact:**

Undoing an edit back to the saved content still interrupts note closing with a false save prompt, forcing an unnecessary decision and obscuring whether real changes remain.

**Reproducibility:**
  Consistently reproducible

### BUG-015: Words today retains yesterday's count after an idle midnight rollover

**Environment and Preconditions:**

Fixed Zettlr 4.6.0 executable and app.asar on an Ubuntu 22.04.3 x86_64 Xorg desktop. The test process and renderer used America/New_York (EST). Its disposable stats.json began with 120 words on 2026-11-19 and no 2026-11-20 entry. The application remained open and idle across local midnight.

**Steps to Reproduce:**

1. Before midnight, opened the writing-statistics popover and recorded its words today row, process time, renderer time, and stats.json. Kept the same Zettlr process open without editing or Pomodoro actions until after local midnight, then recorded the same popover and file. Started a second fixed executable with a copy of that unchanged stats.json and the same timezone, and recorded a matched control.

**Expected Behavior:**

On 2026-11-20, words today is 0 until writing occurs that day; yesterday's 120 words remain historical.

**Basis for Expected Behavior:**

The pinned popover labels the value words today. The pinned StatsProvider.today() derives the current local calendar date, and boot inserts a zero-valued key for that date. The clean-launch control demonstrates that the application itself represents an unwritten new day as zero.

**Actual Behavior:**

In the observed run, both the process and renderer were past local midnight, but the unchanged stats.json still contained only 2026-11-19: 120. The live Zettlr popover continued to show 120 words today, exactly as before midnight. A second instance launched after midnight with an exact copy of that unchanged stats.json gained 2026-11-20: 0 and showed 0 words today. No text edit or Pomodoro action occurred in the target interval.

**Affected Workflow and User Impact:**

A writer leaving Zettlr open overnight sees yesterday's total as today's progress until an update or restart, misleading daily progress tracking.

**Reproducibility:**
  Consistently reproducible

### BUG-016: Bottom table-row add button fails while middle insertion works

**Environment and Preconditions:**

Pinned Zettlr 4.6.0 desktop on the owned Linux VM; visual Table Editor in Preview; a saved Markdown table with populated last row BETA_TOKEN / 29.

**Steps to Reproduce:**

1. Clicked inside the last table row and pressed the visible plus button at the table bottom to append a row; captured the unchanged table and saved file. Clicked the plus beside a middle row as a control, then saved and confirmed a blank row was added. Re-selected the last populated row and clicked the bottom plus again, then saved and checked the file.

**Expected Behavior:**

The bottom plus appends one blank row after the last row each time it is pressed, as the same plus control inserts a row at a middle position.

**Basis for Expected Behavior:**

The control is visibly a plus at the table boundary; the same control on a middle row inserts a row. The full source issue #6512 explicitly describes the bottom-row plus failing while a middle-row insertion works.

**Actual Behavior:**

The bottom plus was visible and clicked twice with the caret in the populated last row, but the table remained at the same row count and the saved Markdown gained no final blank row. The middle-row plus inserted a blank row between ALPHA_TOKEN and BETA_TOKEN; that insertion persisted on disk. Control: A click on the same plus-control family at the middle row added an empty row to the rendered table and saved Markdown; the last-row attempts left both the rendered table and disk row count unchanged.

**Affected Workflow and User Impact:**

A writer cannot append a new table row using the visible bottom control in this state and must insert a row elsewhere or edit Markdown source manually.

**Reproducibility:**
  Consistently reproducible

### BUG-017: Vim down-motion wraps from a trailing final line to the document top

**Environment and Preconditions:**

Pinned Zettlr 4.6.0 desktop on Ubuntu/X11 with Editor > Input mode set to Vim, Preview rendering active, and a disposable Markdown note ending in one newline after LAST_LINE_0950. This creates an empty final line 6. A matched file without a terminal newline and Normal input mode were also checked.

**Steps to Reproduce:**

1. Opened qa-vim-j-0950.md, clicked LAST_LINE_0950, pressed Escape to enter Vim normal state, then pressed j once to reach the trailing empty final line (status 6:1) and pressed j again. Separately opened qa-vim-j-nonl-0952.md without a terminal newline and pressed j on its last text line; then switched the input setting to Normal and pressed Down twice on the original trailing-newline note.

**Expected Behavior:**

Vim normal-mode j at the final line should leave the caret at the document end. A downward motion at EOF should not jump to the first line.

**Basis for Expected Behavior:**

Vim normal-mode j is a downward line motion that stops at EOF; the archived #6572 reporter explicitly describes this expected boundary. On the same pinned desktop, Normal-mode Down on the same trailing final line remained at line 6, establishing the application control.

**Actual Behavior:**

The first j moved from line 5 to the trailing empty line 6. A second j at 6:1 moved the caret to the first line (status 1:1). With no terminal newline, j at the final text line stayed at line 5; in Normal input mode, Down at trailing line 6 stayed at 6:1. Control: The first j successfully moved one line down to 6:1, showing Vim motion was active; the no-newline Vim route and Normal-mode Down both stopped at their respective final lines. The same note and setting were visible in screenshots.

**Affected Workflow and User Impact:**

Pressing j while editing at the end of a newline-terminated note unexpectedly relocates the caret to the beginning, disrupting line-by-line navigation in longer notes. No content loss was observed.

**Reproducibility:**
  Consistently reproducible

### BUG-018: File navigation shortcuts indent text instead of changing notes

**Environment and Preconditions:**

Pinned Zettlr 4.6.0 on Ubuntu/X11, with Span crash probe and Checkbox viewport probe open as two distinct notes in the left editor pane and navigation history available. The File menu displayed Ctrl+[ for Previous file and Ctrl+] for Next file.

**Steps to Reproduce:**

1. Captured the File menu's two shortcut labels. From Span crash probe with a previous note available, focused its editor line and pressed Ctrl+[; compared the result with clicking the Previous File toolbar arrow. From Checkbox viewport probe with a next note available, focused a text line and pressed Ctrl+]; compared the result with clicking the Next File toolbar arrow.

**Expected Behavior:**

The shortcuts displayed beside Previous file and Next file navigate to the corresponding note when editor focus is active.

**Basis for Expected Behavior:**

The pinned File menu itself assigns Ctrl+[ and Ctrl+] to Previous file and Next file. Full #6584 body reports that the same keys indent and unindent instead; its follow-up identifies an editor keymap conflict, while the maintainer left the choice of final bindings open.

**Actual Behavior:**

Ctrl+[ kept Span crash probe active and removed indentation from its current line. Ctrl+] kept Checkbox viewport probe active and indented its current line, marking that tab modified. The toolbar Previous File and Next File arrows navigated between these notes under the same history state. Control: The toolbar Previous File arrow opened Checkbox viewport probe from Span crash probe; the toolbar Next File arrow returned to Span crash probe. The screenshots show these exact notes and the active tab after each route.

**Affected Workflow and User Impact:**

The File menu's advertised keyboard navigation does not reach the previous or next note from the editor and instead modifies document text, creating an unsaved change that the user did not request.

**Reproducibility:**
  Consistently reproducible

### BUG-019: LanguageTool onboarding choice cannot be reversed by pressing it again

**Environment and Preconditions:**

Pinned Zettlr 4.6.0 desktop on Ubuntu/X11, using the existing disposable first-run profile at the Check your writing onboarding step. The LanguageTool button was initially blue and labeled Activate LanguageTool (uses online service).

**Steps to Reproduce:**

1. Captured the initial onboarding step, clicked Activate LanguageTool once, captured its green state, clicked the same button a second time and captured the state again. Read only editor.lint.languageTool.active from that profile's config after the second click. Read the complete original #6429 issue and seven comments for the reporter's exact behavior and maintainer disposition.

**Expected Behavior:**

A second press on the LanguageTool onboarding choice reverses the first activation and shows the inactive state.

**Basis for Expected Behavior:**

The complete #6429 reporter body says both Check your writing buttons turn green and cannot be unpressed; a second user specifically reports accidentally selecting the online module. The maintainer reopened the issue, then described the fix as making all buttons reversible and repeated presses toggle between suggested setting groups.

**Actual Behavior:**

The first click changed the LanguageTool button from blue to green. After the second click it stayed green, with a byte-identical screenshot to the first-click state; the persisted languageTool.active setting was true. Control: The first press visibly changed this exact button from inactive blue to active green, establishing that clicks reached the control. The second press on the same control left it unchanged; no other onboarding setting was used as a surrogate.

**Affected Workflow and User Impact:**

A user who accidentally enables the online LanguageTool service during setup cannot undo that choice on the current step and must leave the step or find the preference later. No network request or data transmission was inferred from this button-state check.

**Reproducibility:**
  Consistently reproducible

### BUG-020: Empty Pandoc span hides its edit target in Preview

**Environment and Preconditions:**

Pinned Zettlr 4.6.0 desktop on Ubuntu/X11, Preview mode enabled, with a disposable note containing Empty target: []{.underline} and Nonempty control: [WORD_1051]{.underline}.

**Steps to Reproduce:**

1. Opened the note in Preview and moved the caret away from the span. Clicked immediately after the visible Empty target: label where the empty span source existed, typed TEST_1052, saved and read the Markdown file. Undid the edit; switched the same note to Raw, placed the caret between the now visible square brackets, typed RAW_1054, saved, switched back to Preview and moved the caret away.

**Expected Behavior:**

An existing empty Pandoc span remains discoverable and its brackets are targetable for filling while Preview is enabled; clicking at its displayed position should not silently put the inserted text outside the hidden span.

**Basis for Expected Behavior:**

The complete archived #6447 discussion specifically notes that empty spans are completely hidden with Render Emphasis and asks to show their formatting when empty; the maintainer explicitly agreed. The pinned Raw mode exposes []{.underline}, and filling its visible brackets successfully produces styled text after returning to Preview.

**Actual Behavior:**

In Preview, the empty span line displayed only Empty target: with no visible brackets or insertion target, while the nonempty control displayed WORD_1051. Clicking just after the visible label and typing TEST_1052 saved Empty target: []TEST_1052{.underline}, placing the text outside the hidden brackets and leaving raw malformed notation visible. After Undo and switching to Raw, the brackets became visible; inserting RAW_1054 between them saved [RAW_1054]{.underline}, which rendered as underlined RAW_1054 in Preview after moving the caret away. Control: The same note in Raw displayed the exact empty brackets and allowed text to be inserted inside them. Returning to Preview then displayed the intended underlined text; the before/after saved Markdown files distinguish outside-bracket and inside-bracket placement.

**Affected Workflow and User Impact:**

In Preview, the invisible empty span has no discoverable pointer edit target. A user trying to fill it at the apparent location can place text outside the span and break its intended formatting, requiring a Raw-mode switch or source-level correction.

**Reproducibility:**
  Consistently reproducible

### BUG-021: Markdown export silently overwrites its source and removes YAML metadata

**Environment and Preconditions:**

Pinned Zettlr 4.6.0 on Ubuntu/X11 with a disposable overwrite-source-1103.md open. Its original 158-byte content included YAML title and custom_sentinel: KEEP_FRONTMATTER_1103, body KEEP_BODY_1103 and an HTML comment. The same original bytes were preserved as overwrite-control-1105.md before export.

**Steps to Reproduce:**

1. Opened the document Export popover, selected Markdown (gfm+raw_html) and Current directory, then clicked Export. Captured the desktop after 1.5 seconds and read the source path from disk. Repeated the same workflow with an identical control source but selected HTML (html) in Current directory; compared the resulting HTML and unchanged Markdown source.

**Expected Behavior:**

Exporting Markdown to the current directory should warn before replacing the open source file, or prevent selecting a destination that aliases the source. An export command should not silently discard source-only metadata.

**Basis for Expected Behavior:**

The complete #6446 issue reports that same-format export to the current directory can overwrite the open Markdown source and explicitly requests a prior warning. The fixed-pin export UI offers both same-format Markdown and Current directory without an overwrite notice; the HTML control shows that export can write a separate output while preserving its source.

**Actual Behavior:**

No overwrite confirmation appeared. The original source SHA256 5ea683a8c05af4a1adbfa3265de03a95f4fa86e67f96b08f251f00fbea4dca07 became bdb71cc7420af1c117a6a2f13ac728a0d76e11e2e6c060a3f7433b97689b8194 at the same .md path, shrinking from 158 to 87 bytes. The custom YAML title and custom_sentinel were gone, while the body and comment remained. The HTML control created a separate .html file and left its .md source hash at 5ea683a8c05af4a1adbfa3265de03a95f4fa86e67f96b08f251f00fbea4dca07. Control: The identical control source exported as HTML into the same directory produced overwrite-control-1105.html, while the Markdown source stayed byte-for-byte identical. Saved before/after Markdown files and the export dialog captures establish the output-path collision and precise data loss.

**Affected Workflow and User Impact:**

A normal export choice can silently replace the open note and irreversibly remove source-only YAML metadata unless the user has an external backup.

**Reproducibility:**
  Consistently reproducible

### BUG-022: BibLaTeX citation attachment does not open its local PDF

**Environment and Preconditions:**

Pinned Zettlr 4.6.0 on Ubuntu/X11 in an isolated profile with its global citation library set to a valid one-entry .bib file. The disposable note cites @qa2026; a one-page 65,856-byte PDF exists at the path referenced by the .bib file. A second note uses bibliography: library-jabref.bib and the same citekey with the reporter's JabRef file-field syntax.

**Steps to Reproduce:**

1. Confirmed the global .bib loaded as one BibLaTeX item and the citation rendered as Assurance 2026. Right-clicked that citation and selected its attachment menu item; read the Zettlr log and checked for a PDF window. Opened the exact PDF directly with the desktop file handler. Then opened the second note with the local JabRef-formatted .bib, confirmed its citation and menu item, clicked it, and read the log again.

**Expected Behavior:**

Selecting the citation's attachment item opens its attached local PDF when the .bib entry supplies an existing PDF path.

**Basis for Expected Behavior:**

The complete #6619 report specifies a JabRef-generated BibLaTeX .bib with a file field and expects Open PDF to launch that attachment. The pinned citation context menu presents an enabled entry for the resolved author-year citation, and the same PDF demonstrably opens in the system document viewer.

**Actual Behavior:**

Neither citation-menu action opened a PDF window. With the globally configured .bib, Zettlr instead logged a failed POST to 127.0.0.1:23119/better-bibtex/json-rpc. With the local JabRef-style .bib, Zettlr logged 'The reference with key qa2026 does not appear to have attachments.' Both libraries loaded as one BibLaTeX item and their citation menu resolved Assurance (2026), while opening the exact attachment.pdf directly displayed its one-page content in Document Viewer. Control: The 65,856-byte attachment.pdf was recognized as a PDF and opened normally in the same GNOME session. The resolved citation and enabled menu item establish that the citekey and citation surface were reached, while before/after window lists and the precise log entries establish failure of the attachment command.

**Affected Workflow and User Impact:**

Users whose citation library is a .bib file cannot open an attached PDF from the rendered citation, forcing them to locate and open the file outside Zettlr.

**Reproducibility:**
  Consistently reproducible

### BUG-023: Project export falsely reports success when its sole profile is missing

**Environment and Preconditions:**

Pinned Zettlr 4.6.0 on Ubuntu/X11, isolated desktop profile, and a two-note disposable project named Missing Profile Probe. Its project config selected OFF005-missing-profile.yaml, which was absent from the available export profiles; both alpha.md and beta.md were listed in the live project tree.

**Steps to Reproduce:**

1. Opened the project's context menu and selected Export Project. Captured the immediate desktop, the system notification center, the application log, and the project directory listing. Changed only the project's selected profile through Project Settings to built-in HTML, exported the same two-note project, and inspected the resulting HTML.

**Expected Behavior:**

When the sole selected export profile is missing, project export should report a visible failure and must not announce that the project was successfully exported.

**Basis for Expected Behavior:**

The complete archived #5414 discussion includes a contributor's missing-profile export failure that was visible in the log but silent to the user, and explicitly calls for start-failure feedback. The pinned project's own Export Project command presents a success notification for this case, while the same project with an available HTML profile demonstrably creates output.

**Actual Behavior:**

With OFF005-missing-profile.yaml selected, the application log warned that the profile or command was not found. No output file appeared: the project directory contained only .ztr-directory, alpha.md, and beta.md. Nevertheless GNOME announced that Project Missing Profile Probe was successfully exported, and the main window showed no failure message. With built-in HTML selected through Project Settings, the configuration named HTML.yaml and the same two-note project generated Missing Profile Probe.html (3034 bytes).

**Affected Workflow and User Impact:**

A user receives explicit success for a failed project export and may proceed as though the output exists, losing time or missing a required deliverable until they inspect the folder or logs.

**Reproducibility:**
  Consistently reproducible

### BUG-024: Mark extension blocks project export through a valid CommonMark profile

**Environment and Preconditions:**

Pinned Zettlr 4.6.0 on Ubuntu/X11, isolated profile with Export > Enforce highlight extension on export enabled, and a valid custom profile whose YAML has reader: commonmark and writer: html. The disposable two-note project selects only that profile; its notes contain ordinary headings and marker text, no mark syntax.

**Steps to Reproduce:**

1. Uploaded the minimal custom profile into the isolated profile's defaults directory and selected it in the disposable project's config. Invoked Export Project through the project context menu with the highlight-enforcement option enabled, captured the error dialog, log, and empty output directory. Opened Import and Export preferences, disabled only Enforce highlight extension on export, then invoked Export Project on the same project and profile and inspected the generated HTML.

**Expected Behavior:**

A valid commonmark-reader export should complete even when Zettlr's optional mark-format support setting is enabled; an extension unsupported by that reader must not be injected into the Pandoc command.

**Basis for Expected Behavior:**

The archived v4.8.0 release note explicitly says Zettlr began checking whether extensions it enables during export are supported by the reader, citing commonmark and mark as the example. The pinned preference promises automatic mark support when exporting Markdown files; the same pinned project and commonmark profile succeed when that optional setting is disabled.

**Actual Behavior:**

With highlight enforcement enabled, Export Project opened an Error dialog stating that the extension mark is not supported for commonmark; the log recorded the same Pandoc failure and no HTML output appeared. After disabling only that checkbox, the same project and profile generated Missing Profile Probe.html, 3013 bytes, containing both Alpha and Beta headings and their marker text. The before and after profile configs record enforceMarkSupport true and false respectively. Control: The same two source notes, project config, and custom commonmark-to-HTML profile produced a valid 3013-byte HTML when the optional mark setting was off. The checkbox and config snapshots isolate the changed condition; no mark syntax in the notes was needed for the failure.

**Affected Workflow and User Impact:**

Users with a commonmark export profile cannot export an otherwise valid project while the default mark-enforcement preference is enabled; they must find and disable an unrelated-looking option before producing output.

**Reproducibility:**
  Consistently reproducible

### BUG-025: Electron app.asar inside a saved workspace prevents startup

**Environment and Preconditions:**

Pinned Zettlr 4.6.0 on Ubuntu 22.04.3/X11, an isolated profile whose saved app.openWorkspaces contains a disposable work directory, and a real 74,524,665-byte regular app.asar copied from the same pinned runtime into work/resources. The work directory also contains a readable visible.md control note.

**Steps to Reproduce:**

1. Set the isolated profile's saved workspace path, place the bundled app.asar in work/resources, and launch Zettlr in the foreground without a file argument. Inspect its exit status, log and windows. For the control, move only the archive outside the workspace and start the same profile; inspect the main window and visible workspace.

**Expected Behavior:**

A regular Electron .asar archive inside a saved workspace should be skipped or treated as a file; its presence should not prevent the Zettlr editor from opening.

**Basis for Expected Behavior:**

The archived #6551 report documents the exact startup failure and states that removing the offending workspace from config.json is otherwise needed to recover. In the same pinned profile, moving only app.asar outside that workspace restored a usable main window, establishing the archive as the decisive trigger rather than an invalid profile or app installation.

**Actual Behavior:**

With work/resources/app.asar present as a regular file, startup printed `[FSAL] Cannot load file .../app.asar as it is a directory` from reindexFiles/bootApplication, exited with code 1, and created no new Zettlr window. Control: With only app.asar moved outside the same saved work workspace, Zettlr opened a usable main window; its tree showed resources and the control note, which remained readable. The saved configuration named the same workspace for the target and control.

**Affected Workflow and User Impact:**

A user who adds an extracted Electron application to an open workspace cannot reopen Zettlr until they remove that archive from the workspace or manually change saved workspace state.

**Reproducibility:**
  Consistently reproducible

### BUG-026: Long LanguageTool check reports a working local server offline

**Environment and Preconditions:**

Pinned Zettlr 4.6.0 on the Ubuntu/X11 VM, isolated user-data profile with LanguageTool active and customServer=http://127.0.0.1:8081. A local LanguageTool 6.6 server runs under a user-directory JRE 17. The short control note is 59 bytes; the long target note is 254,130 bytes and 48,604 words.

**Steps to Reproduce:**

1. Opened the short note in Zettlr and confirmed an actual local /v2/check request returned 200 with language-check marks in the editor. Opened the long note in the same running Zettlr profile and waited for its check. Captured the long editor's LanguageTool status and server request log. Sent the same long note directly to the same local service with a longer client timeout and recorded its result.

**Expected Behavior:**

A long local LanguageTool check either completes with its corrections or reports a specific recoverable timeout, rather than declaring an available local server offline.

**Basis for Expected Behavior:**

The short note proves that this Zettlr profile and local service work together. The same local server directly completed the long note with HTTP 200. The later Zettlr 4.7 release lists a repair for local LanguageTool timing out on very long documents, but the fixed-pin result is established by this separate target/control run.

**Actual Behavior:**

The 59-character short note was checked by the service in 270 ms and Zettlr displayed LanguageTool check marks. For the 254,130-character note, Zettlr displayed 'LanguageTool: offline' while the service log shows it received /v2/check, processed 254,130 characters for 32,028 ms, then could not send the 200 response because the client connection had closed (Broken pipe). A direct request of the same long note to that service returned HTTP 200 in 29.998 seconds with an 7,908,215-byte response. Control: The identical Zettlr profile and server succeeded on the short note; the long input itself was accepted and completed by the same service under a direct client with a 70-second limit. Thus the observed offline indicator is tied to the application's long-request handling, not a missing service or rejected text.

**Affected Workflow and User Impact:**

Grammar and spelling feedback for a long document is lost, and the UI misdirects the user to troubleshoot an offline service that is actually working.

**Reproducibility:**
  Consistently reproducible

### BUG-027: Live YAML language change leaves LanguageTool on the previous language

**Environment and Preconditions:**

Fixed Zettlr 4.6.0 binary on an Ubuntu 22.04.3 x86_64 Xorg desktop, LanguageTool set to a local request-recording service at 127.0.0.1:8093. The open Markdown fixture initially declared YAML lang: en-US.

**Steps to Reproduce:**

1. Opened yaml-language.md and observed a real /v2/check request using en-US. Edited its frontmatter in the still-open editor to lang: de-DE, saved, and changed one body sentence to trigger the next check. Closed and reopened the saved file as a control.

**Expected Behavior:**

The next LanguageTool check uses de-DE after the open note's YAML lang changes from en-US to de-DE.

**Basis for Expected Behavior:**

The YAML lang value explicitly overrides the checking language when the note opens. The same field should describe the current note rather than retain a stale value after the user edits that field; the saved v4.10.0 release also identifies live YAML language changes as a corrected behavior.

**Actual Behavior:**

The live check after the YAML edit still sent language=en-US at 03:43:46 UTC, even though the saved note declared de-DE. Closing and reopening the same note sent language=de-DE at 03:44:17 UTC. The service recorded the actual incoming requests and returned valid empty-match LanguageTool responses; it did not choose the request language.

**Affected Workflow and User Impact:**

LanguageTool continues checking text in the old language until the user reopens the document, causing irrelevant or missing grammar suggestions after a language change.

**Reproducibility:**
  Consistently reproducible

### BUG-028: Extended HTML reader profile is rejected before import

**Environment and Preconditions:**

Fixed Zettlr 4.6.0 binary on an Ubuntu 22.04.3 x86_64 Xorg desktop, a disposable HTML input, and one import profile. Built-in HTML import profiles were moved aside in this disposable profile. The target profile used reader: html+native_divs, writer: markdown; the control changed only reader to html.

**Steps to Reproduce:**

1. Used File > Import files to choose the tutorial destination and import-target.html with only the extended-reader profile installed. Captured the application Importer log and checked for output. Changed the same profile reader to html, repeated the same UI import, and inspected the generated Markdown file.

**Expected Behavior:**

A configured HTML reader with a supported Pandoc native_divs extension remains eligible for importing an HTML file; its extension is passed to Pandoc with the selected profile.

**Basis for Expected Behavior:**

The pinned profile validator parses the format name before checking that a profile is supported, and the importer is designed to pass the selected defaults file to Pandoc. The bundled Pandoc 3.10 lists +native_divs for its HTML reader, so html+native_divs is a supported input rather than a malformed profile.

**Actual Behavior:**

With html+native_divs, the application logged that it could import the file but required an import profile, and produced no import-target.md. With reader: html, the same application session imported successfully and created import-target.md containing the expected heading and sentence.

**Affected Workflow and User Impact:**

A user cannot import an HTML file through a configured extended-reader profile unless they remove the requested reader extension or add another profile.

**Reproducibility:**
  Consistently reproducible

### BUG-029: Importing an HTML file silently overwrites an existing Markdown note with the same basename

**Environment and Preconditions:**

Fixed Zettlr 4.6.0 binary on an Ubuntu 22.04.3 x86_64 Xorg desktop. The open tutorial workspace contained collision.md with ORIGINAL_UNIQUE_TEXT_005; a separate collision.html contained NEW_IMPORT_TEXT_005. The built-in HTML to Markdown profile was installed.

**Steps to Reproduce:**

1. Opened collision.md in Zettlr and captured its original contents and SHA256. Used File > Import files, selected that tutorial workspace as destination, then selected collision.html as the input. Inspected the resulting collision.md, application log, and UI for any overwrite confirmation.

**Expected Behavior:**

Importing a file should warn before replacing an existing note at the generated destination, or choose a non-conflicting name; the original note must remain recoverable unless the user explicitly agrees to overwrite it.

**Basis for Expected Behavior:**

Preventing unprompted replacement of user-authored notes is a basic data-integrity expectation. The application already presents an explicit destination selection, so the existence of collision.md can be checked before writing.

**Actual Behavior:**

The original collision.md SHA256 was 73db091a5a3576fe345155a135574c49179a5ded5fb872a058a0c5657c597c50 and the editor displayed ORIGINAL_UNIQUE_TEXT_005. After the import, the same path had SHA256 b2c8a0bc1b6b2a7102b244700f4932d1dcfeb11279276ad972d4fef041509fa1 and contained only the imported heading and NEW_IMPORT_TEXT_005. The application logged the import as successful; no overwrite confirmation appeared. The HTML conversion itself succeeded, so the failure is the unchecked destination collision.

**Affected Workflow and User Impact:**

A user importing a document whose basename matches an existing note can lose that note's prior text without a warning or explicit confirmation.

**Reproducibility:**
  Consistently reproducible

### BUG-030: Saving during an external edit can overwrite it despite a changed-on-disk warning

**Environment and Preconditions:**

Pinned Zettlr 4.6.0 binary in an Ubuntu 22.04 x86_64 Xvfb container. A writable disposable Markdown note was open with unsaved editor text; a separate process could append to that same file. The existing Xvfb and app processes were verified before this test.

**Steps to Reproduce:**

1. Open the disposable note and type `ZETTLR_EDIT_0080` in the editor without saving.
2. Append `EXTERNAL_EDIT_0080` to the note on disk from a separate process and immediately press Ctrl+S in Zettlr.
3. Read the disk file and inspect the changed-on-disk dialog. Repeat with a second isolated note, copying its external bytes just before Ctrl+S as a timing control.

**Expected Behavior:**

Zettlr should preserve both edits or warn before a self-save replaces an external change.

**Basis for Expected Behavior:**

A file editor must not silently overwrite an externally changed open document while also recognizing that the on-disk file changed. The observed changed-on-disk dialog provides the application's own conflict-handling control.

**Actual Behavior:**

After the first append-and-save sequence, disk contained `ZETTLR_EDIT_0080` but no `EXTERNAL_EDIT_0080`, and the changed-on-disk dialog was visible. In the repeat sequence, the external marker remained on disk and the dialog was visible. One overwrite and one protected conflict were observed.

**Affected Workflow and User Impact:**

A user editing a note concurrently with an external tool can lose the tool's change even when the changed-on-disk warning is displayed.

**Reproducibility:**
  Intermittent
