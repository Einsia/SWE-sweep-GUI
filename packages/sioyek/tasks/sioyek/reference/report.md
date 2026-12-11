# Bug QA Report

## Basic Information

- Software Under Test: Sioyek PDF Reader
- Software Version: Source build pinned to commit 0e50b31b8f641e39c8dfd345222b2e410de454c3; the final deployment record does not separately record a release-version string.
- Shared Test Environment: Ubuntu 22.04.3 LTS x86_64, Linux 5.15.0-100-generic, Xorg desktop at 1920 by 1080, Qt 6.7.2, en_US.UTF-8.

## Bug List

### BUG-001: Highlighting a character selection expands it to the entire word

- Environment and Preconditions:
  Use unicode.pdf, which contains the large, extractable word ABCDE. Start with an isolated configuration containing single_click_selects_words 0 in prefs_user.config.

- Steps to Reproduce:
  1. Open unicode.pdf and invoke fit_to_page_height.
  2. Drag over only BC in ABCDE. Press Ctrl+C and verify that the copied text is exactly BC before adding a highlight.
  3. Press h followed by a to add a type-a highlight.
  4. Close the reader, reopen the same PDF with the same profile, and inspect the highlighted word.

- Expected Behavior:
  The highlight should cover BC, matching the confirmed character selection, including after reopening.

- Basis for Expected Behavior:
  Sioyek manual, Usage &gt; Highlights: select a piece of text, then press h followed by a letter to highlight that selection. Usage &gt; Miscellaneous documents Ctrl+C for copying selected text; the copied BC establishes the selected span.

- Actual Behavior:
  The clipboard contained exactly BC. Pressing ha produced a highlight covering all of ABCDE, and the whole-word highlight remained after reopening. The full-word selection control also highlighted ABCDE.

- Affected Workflow and User Impact:
  The annotation includes unselected A, D and E, so this character-selection workflow cannot preserve the intended partial-word emphasis.

- Reproducibility:
  Consistently reproducible

### BUG-002: Next-page commands do not advance from the first pair in two-page mode

- Environment and Preconditions:
  Use document.pdf with 12 equally sized 600 by 800 point pages, numbered headings and extractable text. Begin on page 1 in a fresh profile.

- Steps to Reproduce:
  1. Open document.pdf and invoke fit_to_page_height.
  2. Invoke toggle_two_page_mode, then fit_to_page_height again.
  3. Invoke next_page five times against the same running viewer, inspecting the page number and visible text after each command.

- Expected Behavior:
  The next_page command should advance to subsequent valid content. This expectation does not prescribe whether two-page mode advances by one page or one pair.

- Basis for Expected Behavior:
  Sioyek manual, Commands &gt; next_page and previous_page: these commands navigate to the next or previous page.

- Actual Behavior:
  All five next_page commands left the status at 1/12 with page 1 still visible. In the single-page control, one next_page command moved from page 1 to page 2. A separate two-page backward-navigation control moved from the later page-7 position to page 5.

- Affected Workflow and User Impact:
  The exercised next-page route cannot advance reading beyond the initial pair, despite later pages being present.

- Reproducibility:
  Consistently reproducible

### BUG-003: Using a custom menu-navigation shortcut with no menu open crashes the reader

- Environment and Preconditions:
  Use document.pdf in a clean profile whose keys_user.config contains exactly [m]control_menu('down') &lt;C-n&gt;. The document is readable and no menu is open.

- Steps to Reproduce:
  1. Open document.pdf and invoke fit_to_page_height.
  2. Keep the document view focused with no table of contents or other menu displayed.
  3. Press Ctrl+N once and inspect the viewer window and process state.

- Expected Behavior:
  A menu-specific command used without an active menu should be ignored or rejected safely while keeping the document session open.

- Basis for Expected Behavior:
  Sioyek manual, Configuration &gt; Syntax of keys.config files, describes binding commands to key presses. The applicable basic robustness invariant is that an out-of-context user command must not unexpectedly terminate a valid reading session.

- Actual Behavior:
  The viewer exited with SIGSEGV, recorded as process return code -11, and its window disappeared after the single Ctrl+N press. With the same binding and the table of contents open, Ctrl+N moved the selection to the second chapter and the viewer remained alive.

- Affected Workflow and User Impact:
  Invoking this shortcut outside its menu context immediately ends the active reading session.

- Reproducibility:
  Consistently reproducible

### BUG-004: Keyboard selection omits all word labels on the visible right page

- Environment and Preconditions:
  Use A.pdf, a four-page text PDF with equal page dimensions, numbered headings and lines. Display pages 1 and 2 together in two-page mode.

- Steps to Reproduce:
  1. Open A.pdf at page 1 and invoke fit_to_page_height.
  2. Invoke toggle_two_page_mode and fit_to_page_height so both pages are visible.
  3. Press v to enter keyboard_select and inspect the labels over the text on each page.

- Expected Behavior:
  Keyboard selection should supply labels for visible words on the right page as well as the left, allowing the reader to identify selection endpoints.

- Basis for Expected Behavior:
  Sioyek manual, Commands &gt; keyboard_select: each word is shown with a label, and the labels for the beginning and end of the selection are entered separated by a space.

- Actual Behavior:
  Word labels appeared throughout the left page, while the right page had no labels despite its text being visible. In the single-page control on page 2, labels were present; entering ha na and pressing Return selected a line, and Ctrl+C copied Line 01: ALPHA BETA GAMMA VALUE10.

- Affected Workflow and User Impact:
  The label-based keyboard-selection workflow cannot address the visible words on the right page in this two-page view.

- Reproducibility:
  Consistently reproducible

### BUG-005: Next search result leaves the reader on the cover despite a counted match

- Environment and Preconditions:
  Use the existing issue-1414.pdf, the 321-page UltraFast Design Methodology Guide for FPGAs and SoCs, UG949 v2024.2. Its verified SHA256 is 4279eb9ba0791e9d8bc3ae98fab7903211aab62e00ca2d33d789d5546d86e802. Set case_sensitive_search 0. Physical page 250 contains Limiting Synchronous Clock Domain Crossing Paths.

- Steps to Reproduce:
  1. Open issue-1414.pdf, invoke goto_beginning and fit_to_page_height, and confirm the cover is displayed.
  2. Press /, enter limiting synchronous, and press Return.
  3. Press n once to navigate to the counted match, then wait a further three seconds and inspect the page and search status.

- Expected Behavior:
  The next-match operation should display the matching text on physical page 250.

- Basis for Expected Behavior:
  Sioyek manual, Usage &gt; Search, states that n moves to the next match after a search is initiated. The existing PDF text extraction independently confirms the target heading on page 250.

- Actual Behavior:
  The search counted one match, and after n the status showed result 1/1, but the page indicator remained 1/321 and the cover stayed visible after the additional three-second wait. Under the same search setting, the simple search.pdf control found THIRD target and navigated to page 3.

- Affected Workflow and User Impact:
  The counted result cannot be reached through the exercised next-match operation, leaving the reader at the cover instead of the requested section.

- Reproducibility:
  Consistently reproducible

### BUG-006: The PDF password prompt displays typed characters in plain text

- Environment and Preconditions:
  Use encrypted.pdf, a 12-page password-protected PDF whose known test password is TestSecret47. Start in a fresh reader profile.

- Steps to Reproduce:
  1. Open encrypted.pdf and wait for the password prompt.
  2. Type TestSecret47 without submitting it yet, and inspect the prompt.
  3. Press Return and verify that the protected document opens.

- Expected Behavior:
  The password-entry control should conceal the typed secret while still accepting the correct password.

- Basis for Expected Behavior:
  The visible Password prompt and the manual entry Commands &gt; enter_password identify the input as a document password. The generally accepted password-field confidentiality expectation is to mask secret characters during entry; the manual does not separately promise a particular masking symbol.

- Actual Behavior:
  The complete TestSecret47 string was readable in the prompt before submission. Pressing Return successfully unlocked the 12-page PDF. The corresponding unencrypted document opened normally without a password prompt.

- Affected Workflow and User Impact:
  The password is exposed to anyone able to view the screen during entry. No transmission, persistent password storage or encryption bypass was demonstrated.

- Reproducibility:
  Consistently reproducible

### BUG-007: Combining two-page and presentation modes clips the retained page text

- Environment and Preconditions:
  Use document.pdf with 12 equally sized pages, visible PAGE headings and lines beginning with Line and ALPHA. Begin at page 1 with the full first line visible after fit_to_page_height.

- Steps to Reproduce:
  1. Order A: invoke toggle_two_page_mode, then toggle_presentation_mode, and inspect the retained first page at the left edge of the window.
  2. Order B: start from a fresh view of page 1 at fit_to_page_height, invoke toggle_presentation_mode, then toggle_two_page_mode, and inspect the same text.
  3. Compare with the recorded views using only two-page mode or only presentation mode.

- Expected Behavior:
  The retained page should remain readable inside the window. Presentation mode may legitimately show only one page.

- Basis for Expected Behavior:
  Sioyek manual, Commands &gt; toggle_presentation_mode, says presentation shows one page at a time and that the current page fills the window. The applicable reading invariant is that fitting the retained page should not discard the beginnings of its actual body text.

- Actual Behavior:
  Both mode orders shifted page 1 beyond the left window edge, clipping the beginning of the PAGE heading and the Line/ALPHA prefixes of the body lines. The initial view and each mode used alone displayed these parts completely.

- Affected Workflow and User Impact:
  Readers lose the visible beginnings of lines on the retained page while using the combined modes. The disappearance of a second page in presentation mode is not itself counted as a defect.

- Reproducibility:
  Consistently reproducible

### BUG-008: Reloading a replaced PDF with the table of contents open crashes the reader

- Environment and Preconditions:
  Use the existing valid revisions document.pdf (revision A) and revision-b.pdf, with visibly different headings and outline titles. Copy revision A to the dedicated reload-menu.pdf path before opening it.

- Steps to Reproduce:
  1. Open reload-menu.pdf and invoke fit_to_page_height.
  2. Press t and leave the table of contents visibly open.
  3. Outside the viewer, copy revision-b.pdf to a temporary file and atomically replace reload-menu.pdf with it, as in the recorded file-replacement driver.
  4. Do not interact with the open menu; inspect the reader after a five-second automatic-reload window.

- Expected Behavior:
  The reader should reload the valid replacement or safely dismiss the old table of contents while keeping the reading session alive.

- Basis for Expected Behavior:
  Sioyek manual, Usage &gt; Basic Movement, documents the table of contents opened with t; Commands &gt; reload identifies document reloading as a supported operation. The basic robustness invariant is that replacing a valid input document must not crash the viewer because a navigation menu remains open.

- Actual Behavior:
  After the file was replaced with the table of contents open, the five-second checkpoint found process return code -11 (SIGSEGV) and no viewer window. In the separate menu-closed control, the same replacement automatically displayed REVISION B and the process remained alive.

- Affected Workflow and User Impact:
  Automatic reload ends the document session and closes its active contents navigation.

- Reproducibility:
  Consistently reproducible

### BUG-009: Moving the visual mark upward on an image-only PDF crashes the reader

- Environment and Preconditions:
  Use scan.pdf, a valid one-page 600 by 800 point PDF containing a raster image and no extractable text. Use document.pdf as the text-bearing control.

- Steps to Reproduce:
  1. Open scan.pdf and invoke fit_to_page_height.
  2. Right-click inside the displayed page to place the visual mark; the recorded click was at desktop coordinates (900, 300) on the 1920 by 1080 display.
  3. Invoke move_visual_mark_up once and inspect the process and viewer window.

- Expected Behavior:
  With no text line available, the movement may have no destination, but the valid image-only document should remain open.

- Basis for Expected Behavior:
  Sioyek manual, Usage &gt; Visual Mark and Commands &gt; move_visual_mark_up, describes moving the mark to the previous line. The applicable robustness invariant is that absence of text in a valid PDF must be handled without terminating the reader.

- Actual Behavior:
  The command was followed by process return code -11 (SIGSEGV), and the viewer window disappeared. The same right-click and upward-movement operation on the text PDF left the application alive with its document visible.

- Affected Workflow and User Impact:
  A single visual-mark movement interrupts reading a valid scanned page by ending the session.

- Reproducibility:
  Consistently reproducible

### BUG-010: A single Tab press advances two pages with one next-page binding

- Environment and Preconditions:
  Use document.pdf with 12 numbered pages in single-page mode. In an isolated profile, keys_user.config contains only next_page &lt;tab&gt;, with no other user Tab mapping.

- Steps to Reproduce:
  1. Open document.pdf at page 1 and invoke fit_to_page_height.
  2. Press and release Tab once without holding it for key repeat.
  3. Read the resulting page number and heading.

- Expected Behavior:
  One Tab press should execute its single next_page binding once, moving from page 1 to page 2.

- Basis for Expected Behavior:
  Sioyek manual, Configuration &gt; Syntax of keys.config files, says a bound command executes when its key is pressed. Commands &gt; next_page describes navigation to the next page. A separate clean-profile control with the same configuration establishes the one-page effect of invoking that command once.

- Actual Behavior:
  The single Tab event moved directly from page 1 to page 3. In an independent clean profile with the same binding, invoking next_page once through the supported command interface moved from page 1 to page 2.

- Affected Workflow and User Impact:
  The keyboard shortcut skips page 2 during sequential reading.

- Reproducibility:
  Consistently reproducible

### BUG-011: Rotating a two-page view leaves the left page heading and upper lines clipped

- Environment and Preconditions:
  Use document.pdf with 12 equal pages, PAGE headings, Line 01 through Line 10 and BOTTOM LEFT landmarks. In two-page mode, typing 6gg displays the middle pair 5-6; fit that pair to page width.

- Steps to Reproduce:
  1. Open document.pdf, invoke toggle_two_page_mode, type 6gg and invoke fit_to_page_width. Confirm that the unrotated pair is readable.
  2. Invoke rotate_clockwise and inspect page 5.
  3. For the detailed horizontal-movement branch, invoke move_right 15 times, then move_left 30 times, inspecting the view after each group of three commands.
  4. For the separate broader-movement branch, start with a fresh profile and repeat the initial setup and rotation. Invoke 25 move_left, 50 move_right, 12 move_down and 24 move_up commands, inspecting the view after each direction; then invoke fit_to_page_width as a recovery action.

- Expected Behavior:
  After supported rotation, the valid content of both pages should remain reachable through ordinary document movement.

- Basis for Expected Behavior:
  Sioyek manual, Usage &gt; Miscellaneous, documents rotate_clockwise and rotate_counterclockwise; Usage &gt; Basic Movement and Commands &gt; move_down/move_up/move_left/move_right document moving the view. Rotation should preserve access to the page text being read.

- Actual Behavior:
  After rotation, the left page heading and Line 01-04 were clipped, while Line 05-10 and BOTTOM LEFT remained visible. The recorded horizontal positions and vertical movements did not recover the missing upper content on that page. The single-page rotated-and-fitted control displayed its complete heading and lines. A separate fit action restored a full page shape but also changed the reading position.

- Affected Workflow and User Impact:
  The upper part of the left page cannot be read using the exercised ordinary movement paths after rotation. This conclusion is limited to the recorded positions; it does not claim that every possible recovery action fails.

- Reproducibility:
  Consistently reproducible

### BUG-012: Fitting a rotated two-page view to width jumps from pages 49-50 to 65-66

- Environment and Preconditions:
  Use hundred.pdf, a 100-page PDF with equal page dimensions and large numbered headings. Start in an isolated profile.

- Steps to Reproduce:
  1. Open hundred.pdf, invoke fit_to_page_height and toggle_two_page_mode.
  2. Type 50gg and invoke fit_to_page_width. Confirm that the actual displayed starting pair is 49-50.
  3. Invoke rotate_clockwise once.
  4. Invoke fit_to_page_width again and read the visible page headings and page-status indicator.

- Expected Behavior:
  Fitting the current rotated view to the window width should preserve the reading location at pages 49-50.

- Basis for Expected Behavior:
  Sioyek manual, Commands &gt; fit_to_page_width and fit_to_page_height, says these operations fit the current page to the window. Usage &gt; Miscellaneous documents rotation separately; a fit operation should adjust scale without navigating to unrelated pages.

- Actual Behavior:
  The final fit changed the displayed pair from 49-50 to 65-66, a 16-page displacement of the first visible page. The unrotated control applied fit_to_page_width at the same starting pair and remained at 49-50.

- Affected Workflow and User Impact:
  A width-fit action unexpectedly loses the reader's current location and requires navigating back to the original pages.

- Reproducibility:
  Consistently reproducible
