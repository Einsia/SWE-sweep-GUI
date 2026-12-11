# Bug QA Report

## Basic Information

- Software Under Test: MarkText
- Software Version: 0.24.0-dev, pinned commit 7485a8cac7fb38879f966b78faf3cd6b80711471
- Shared Test Environment: Ubuntu 22.04 x86_64, GNOME/Xorg or Xvfb; individual reports state their tested conditions.
- Fixture Availability: Named Markdown fixtures in the reports are not included in this package. Recreate inputs from the stated content where possible; exact replay of cases without complete input text requires the original fixture.

## Bug List

- Unicode fixture notation: The `\u` escapes below denote literal Unicode characters. Generate the exact Markdown input with `python3 -c 'print("a**\u4e2d\u6587**b", end="")'` and paste its output into the editor.

### BUG-001: foo\ followed by a newline and baz remained a literal backslash plus mu-soft-line-break

- Environment and Preconditions:
  Pinned MarkText 0.24.0-dev on the Ubuntu desktop; test input: Enter the CommonMark hard-break example foo followed by a trailing backslash and newline baz.; Inspect live rendering and exported HTML.

- Steps to Reproduce:
  1. Created the saved fixture with foo\ followed by a newline and baz; control: two trailing spaces before a newline.
  2. Opened parser-corrected.md in MarkText and inspected the live renderer DOM via CDP; compared the saved HTML export of the same syntax where cited.

- Expected Behavior:
  A hard line break is rendered between foo and baz.

- Basis for Expected Behavior:
  The selected-commit MarkText README explicitly promises CommonMark/GFM support and WYSIWYG preview. CommonMark 0.31.2, Hard line breaks, example 634 consumes the line-terminal backslash and emits a hard break. The two-space control and this build's HTML export agree.

- Actual Behavior:
  foo\ followed by a newline and baz remained a literal backslash plus mu-soft-line-break; export rendered foo<br>baz. Control: Two trailing spaces before a newline produced mu-hard-line-break in the same editor.

- Affected Workflow and User Impact:
  Live editing gives a soft break and visible slash instead of the intended hard break.

- Reproducibility:
  Consistently reproducible

### BUG-002: The tab-separated reference and its definition stayed plain text

- Environment and Preconditions:
  Pinned MarkText 0.24.0-dev on the Ubuntu desktop; test input: Enter the report's reference-link example with a Tab between destination URL and quoted title.; Move the caret away and inspect the rendered link.

- Steps to Reproduce:
  1. Opened tab-reference.md in MarkText; its target definition contains a real Tab byte (0x09) between /tab-target and the quoted title, and its control uses one space.
  2. Moved the caret away, inspected the visible editor, and captured the live renderer DOM for the target and control paragraphs.

- Expected Behavior:
  The reference link resolves and displays as a clickable link, as it does with one or four spaces.

- Basis for Expected Behavior:
  The selected-commit MarkText README explicitly promises CommonMark/GFM support and WYSIWYG preview. CommonMark 0.31.2, Link reference definitions, treats tab whitespace as a legal separator before an optional title. The one-space control resolves on this build.

- Actual Behavior:
  The Tab-separated reference and definition remained literal text, with no target link node. The one-space control rendered a link to /space-target titled 'space title'.

- Affected Workflow and User Impact:
  The Tab-separated reference cannot be followed in the live editor.

- Reproducibility:
  Consistently reproducible

### BUG-003: HTML entities remain literal in the live editor while HTML export decodes them

- Environment and Preconditions:
  Pinned MarkText 0.24.0-dev on the Ubuntu desktop; test input: Enter '&HilbertSpace; &#35;' as Markdown source and switch to WYSIWYG.; Move the caret away and inspect the rendered paragraph.

- Steps to Reproduce:
  1. Created the saved fixture with &HilbertSpace; &#35;.
  2. Opened parser-batch.md in the running MarkText editor and inspected the live renderer DOM via CDP; inspected exported HTML where listed as evidence.

- Expected Behavior:
  The references render as ℋ and # while source Markdown remains editable.

- Basis for Expected Behavior:
  The selected-commit MarkText README explicitly promises CommonMark/GFM support and WYSIWYG preview. CommonMark 0.31.2, Entity and numeric character references, requires these source references to decode to Unicode characters. This build's HTML export does so.

- Actual Behavior:
  &HilbertSpace; and &#35; remained literal mu-plain-text in the live paragraph; HTML export rendered ℋ and #. Control: An ordinary inline link and bold text rendered normally in the same document; export decoded the entity fixture.

- Affected Workflow and User Impact:
  A reader of the live editor sees entity syntax rather than the intended characters.

- Reproducibility:
  Consistently reproducible

### BUG-004: HTML entities in a link destination and title remain encoded in the live editor

- Environment and Preconditions:
  Pinned MarkText 0.24.0-dev on the Ubuntu desktop; test input: Insert '[foo](/f&ouml;&ouml; "f&ouml;&ouml;")' in Source Code Mode.; Return to WYSIWYG, hover the link and activate it.; Compare target and title with a literal-ö link.

- Steps to Reproduce:
  1. Created the saved fixture with [entity link](/f&ouml;&ouml; "f&ouml;&ouml;"); control: literal /föö and title föö.
  2. Opened parser-batch.md in the running MarkText editor and inspected the live renderer DOM via CDP; inspected exported HTML where listed as evidence.

- Expected Behavior:
  The link destination resolves to /föö (or equivalent percent encoding) and title to föö.

- Basis for Expected Behavior:
  The selected-commit MarkText README explicitly promises CommonMark/GFM support and WYSIWYG preview. CommonMark 0.31.2, Entity and numeric character references and Links, applies character-reference decoding inside link destinations and titles. The literal-ö control and this build's HTML export agree.

- Actual Behavior:
  The live link attributes were href='/f&ouml;&ouml;' and title='f&ouml;&ouml;' instead of decoded characters; export used /föö and föö. Control: A literal-ö link in the same editor retained href='/föö' and title='föö'.

- Affected Workflow and User Impact:
  The live anchor carries the wrong encoded destination and a raw-entity title; a navigation click was not part of this recorded check.

- Reproducibility:
  Consistently reproducible

### BUG-005: The equal-run example ` `` ` split into two code spans

- Environment and Preconditions:
  Pinned MarkText 0.24.0-dev on the Ubuntu desktop; test input: Enter CommonMark examples 330 and 347 in separate paragraphs through Source Code Mode.; Switch to WYSIWYG, move caret away, and inspect code-span styling.

- Steps to Reproduce:
  1. Created the saved fixture with the equal-run example ` `` ` and unequal-run example ```foo``; control: `ordinary code`.
  2. Opened parser-extras.md in the running MarkText editor and inspected the live renderer DOM via CDP.

- Expected Behavior:
  Equal-length backtick runs enclose one span; unequal runs remain literal text.

- Basis for Expected Behavior:
  The selected-commit MarkText README explicitly promises CommonMark/GFM support and WYSIWYG preview. CommonMark 0.31.2, Code spans, examples 330 and 347 distinguish equal-length backtick runs from unmatched delimiters.

- Actual Behavior:
  The equal-run example ` `` ` split into two code spans; the unequal-run example ```foo`` was accepted as a code span around `foo. Control: The ordinary `ordinary code` span rendered as one code element.

- Affected Workflow and User Impact:
  Inline code boundaries in these examples are misleading while editing.

- Reproducibility:
  Consistently reproducible

### BUG-006: [not a `link](/foo`) became a live mu-link with href='/foo`' instead of a code span around link](/foo.

- Environment and Preconditions:
  Pinned MarkText 0.24.0-dev on the Ubuntu desktop; test input: Enter '[not a `link](/foo`)' in Source Code Mode.; Switch to WYSIWYG and inspect whether it is code or a clickable link.

- Steps to Reproduce:
  1. Created the saved fixture with [not a `link](/foo`).
  2. Opened parser-batch.md in the running MarkText editor and inspected the live renderer DOM via CDP; inspected exported HTML where listed as evidence.

- Expected Behavior:
  The code span covers link](/foo and the surrounding brackets remain literal.

- Basis for Expected Behavior:
  The selected-commit MarkText README explicitly promises CommonMark/GFM support and WYSIWYG preview. CommonMark 0.31.2, Code spans and Links, gives code-span delimiters precedence over link bracket interpretation. The exported HTML is the on-build semantic control.

- Actual Behavior:
  [not a `link](/foo`) became a live mu-link with href='/foo`' instead of a code span around link](/foo. Control: The ordinary link in the same document rendered with its expected href and title.

- Affected Workflow and User Impact:
  Code text is made into an unintended clickable link.

- Reproducibility:
  Consistently reproducible

### BUG-007: [link] bar](/uri) became a live mu-link to /uri spanning 'link] bar'.

- Environment and Preconditions:
  Pinned MarkText 0.24.0-dev on the Ubuntu desktop; test input: Enter '[link] bar](/uri)' in Source Code Mode.; Return to WYSIWYG, move caret away, and inspect whether any text is a link.

- Steps to Reproduce:
  1. Created the saved fixture with [link] bar](/uri).
  2. Opened parser-batch.md in the running MarkText editor and inspected the live renderer DOM via CDP; inspected exported HTML where listed as evidence.

- Expected Behavior:
  The entire sequence stays literal text because its brackets do not form a valid link.

- Basis for Expected Behavior:
  The selected-commit MarkText README explicitly promises CommonMark/GFM support and WYSIWYG preview. CommonMark 0.31.2, Links, requires a valid opening bracket/closing parenthesis pair rather than spanning an extra closing bracket. The exported HTML preserves the source's intended literal text.

- Actual Behavior:
  [link] bar](/uri) became a live mu-link to /uri spanning 'link] bar'. Control: An ordinary link in the same document rendered with expected attributes.

- Affected Workflow and User Impact:
  Invalid bracket text becomes a misleading active link.

- Reproducibility:
  Consistently reproducible

### BUG-008: Nested link syntax produces an outer live link around the inner link

- Environment and Preconditions:
  Pinned MarkText 0.24.0-dev on the Ubuntu desktop; test input: Enter '[foo [bar](/uri)](/uri)' in Source Code Mode.; Inspect the live link boundaries and click inner versus outer text.

- Steps to Reproduce:
  1. Created the saved fixture with [foo [bar](/uri)](/uri).
  2. Opened parser-batch.md in the running MarkText editor and inspected the live renderer DOM via CDP; inspected exported HTML where listed as evidence.

- Expected Behavior:
  Only 'bar' is linked; outer [foo ...](/uri) remains literal surrounding text.

- Basis for Expected Behavior:
  The selected-commit MarkText README explicitly promises CommonMark/GFM support and WYSIWYG preview. CommonMark 0.31.2, Links, prohibits links from containing other links. The same input's HTML export avoids the nested anchor.

- Actual Behavior:
  [foo [bar](/uri)](/uri) produced nested live mu-link nodes, including an outer /uri link around foo and the inner link. Control: The ordinary single link rendered normally, and HTML export linked only bar.

- Affected Workflow and User Impact:
  The live editor exposes an extra clickable outer region.

- Reproducibility:
  Consistently reproducible

### BUG-009: The multiline-title source remained plain text across the line break in the live editor

- Environment and Preconditions:
  Pinned MarkText 0.24.0-dev on the Ubuntu desktop; test input: Enter CommonMark example 510 in Source Code Mode with its line break.; Return to WYSIWYG and inspect the link/hover title.

- Steps to Reproduce:
  1. Created the saved fixture with [multiline title](   /uri followed by a newline, two spaces, and "title").
  2. Opened parser-batch.md in the running MarkText editor and inspected the live renderer DOM via CDP; inspected exported HTML where listed as evidence.

- Expected Behavior:
  The label is a link to /uri with title 'title'.

- Basis for Expected Behavior:
  The selected-commit MarkText README explicitly promises CommonMark/GFM support and WYSIWYG preview. CommonMark 0.31.2, Links, permits the fixture's multiline title after its destination; this build's HTML export resolves the link.

- Actual Behavior:
  The multiline-title source remained plain text across the line break in the live editor; export created an anchor to /uri titled 'title'. Control: The ordinary single-line link rendered normally in the same editor.

- Affected Workflow and User Impact:
  The intended titled link cannot be activated in the live view.

- Reproducibility:
  Consistently reproducible

### BUG-010: Nested image syntax loads inner.png and leaves the outer image syntax visible

- Environment and Preconditions:
  Pinned MarkText 0.24.0-dev on the Ubuntu desktop; test input: Insert a nested image label matching example 574 with the two local image paths.; Move caret away and observe which image loads and whether ](outer) remains.

- Steps to Reproduce:
  1. Created the saved fixture with ![foo ![bar](./inner.png)](./outer.png); control: ![control image](./outer.png), with both PNGs present.
  2. Opened nested-image-local.md in the running MarkText editor and inspected the live renderer DOM via CDP.

- Expected Behavior:
  The local-path equivalent produces one image from ./outer.png with alt text 'foo bar' and no trailing Markdown.

- Basis for Expected Behavior:
  The selected-commit MarkText README explicitly promises CommonMark/GFM support and WYSIWYG preview. CommonMark 0.31.2, Images, interprets nested image syntax as image description text rather than loading the inner image as a separate visible image.

- Actual Behavior:
  With valid local images, the nested target loaded inner.png, gave alt='foo bar', and left ](./outer.png) as text. Control: The adjacent ordinary image loaded outer.png successfully.

- Affected Workflow and User Impact:
  The nested Markdown chooses the wrong image and leaves visible trailing syntax.

- Reproducibility:
  Consistently reproducible

### BUG-011: Live punctuation, entity and reference-link escapes retain backslashes

- Environment and Preconditions:
  Pinned MarkText 0.24.0-dev on Ubuntu 22.04.3/Xorg. Open `parser-corrected.md` with `\% \? \@` and `\&ouml;` plus their unescaped controls.

- Steps to Reproduce:
  1. Open the exact Markdown fixture in the fixed-build editor and move the caret away from the target paragraphs.
  2. Inspect the live paragraph DOM for the punctuation-escape and escaped-entity variants; compare unescaped controls and the saved HTML export.
  3. Open `reference-0027-exact.md` and inspect the reference-link destination and title against its unescaped-star control.

- Expected Behavior:
  Escaped ASCII punctuation displays without the backslash. The backslash before `&ouml;` prevents entity decoding, leaving the literal `&ouml;` text. The exact reference link resolves to /bar* with title ti*tle.

- Basis for Expected Behavior:
  CommonMark backslash-escape and entity-reference rules: an ASCII punctuation escape produces the punctuation character, while an escaped ampersand does not start a character reference. The exact reference-definition example likewise requires the escaped asterisk to resolve without a backslash in its destination and title. The same build's HTML export and unescaped controls distinguish the variants.

- Actual Behavior:
  The live DOM retained `\% \? \@` with backslashes, while export emitted `% ? @`. For `\&ouml;`, it retained the backslash and created an entity node whose data-character was `ö`; the unescaped `&ouml;` control also decoded to `ö`. These are live DOM observations; target glyph pixels were outside the captured viewport. The exact reference-definition follow-up retained backslashes in href /bar\* and title ti\*tle; its normal control produced /bar* and ti*tle.

- Affected Workflow and User Impact:
  The editor presents incorrect text semantics for two inputs governed by the same escape handling; exports and the live view disagree. The reference variant also changes the link destination and tooltip.

- Reproducibility:
  Consistently reproducible

### BUG-012: *£*bravo. and *€*charlie. each created an em node

- Environment and Preconditions:
  Pinned MarkText 0.24.0-dev on the Ubuntu desktop; test input: Enter CommonMark example 354 as source.; Switch to WYSIWYG and compare the three symbol lines with caret elsewhere.

- Steps to Reproduce:
  1. Created the saved fixture with *£*bravo., *€*charlie., and *$*alpha. on separate lines.
  2. Opened parser-batch.md in the running MarkText editor and inspected the live renderer DOM via CDP; inspected exported HTML where listed as evidence.

- Expected Behavior:
  Both expressions remain literal text, as does *$*alpha.

- Basis for Expected Behavior:
  The selected-commit MarkText README explicitly promises CommonMark/GFM support and WYSIWYG preview. CommonMark 0.31.2, Emphasis and strong emphasis, example 354 leaves the pound, euro and dollar currency-symbol strings literal. The same build's HTML export agrees.

- Actual Behavior:
  *£*bravo. and *€*charlie. each created an em node; *$*alpha. remained plain text. Export left all three literal. Control: The dollar-symbol line remained plain, showing the trigger depends on currency character. This is a live renderer DOM observation; the target lines were offscreen in the captured desktop image.

- Affected Workflow and User Impact:
  The fixed-build live renderer assigns emphasis semantics to currency-symbol text that CommonMark leaves literal.

- Reproducibility:
  Consistently reproducible

### BUG-013: Bare web domain and email address remain plain text in the live editor

- Environment and Preconditions:
  Pinned MarkText 0.24.0-dev on the Ubuntu desktop; test input: Enter 'Visit www.commonmark.org.' as source.; Move caret away and inspect whether the domain alone is an activatable link.

- Steps to Reproduce:
  1. Created the saved fixture with the separate sentences 'Visit www.commonmark.org.' and 'a.b-c_d@a.b.'.
  2. Opened parser-batch.md in MarkText and inspected both live paragraphs through the renderer DOM, then inspected the saved HTML export.

- Expected Behavior:
  The domain links to http://www.commonmark.org and the email address links to mailto:a.b-c_d@a.b; each sentence period stays outside the link.

- Basis for Expected Behavior:
  The selected-commit MarkText README explicitly promises CommonMark/GFM support and WYSIWYG preview. The selected-commit README promises GFM support. GFM's extended autolink extension recognizes bare domains and email addresses; the same build's HTML export links the fixture.

- Actual Behavior:
  Both bare strings remained plain text in the live editor. HTML export linked the web domain and email address with the expected destinations, excluding their periods; an explicit link in the live document rendered with an href-bearing mu-link span. No link click was recorded.

- Affected Workflow and User Impact:
  Neither bare web domain nor bare email address can be followed from the live editor.

- Reproducibility:
  Consistently reproducible

### BUG-014: FTP URL remains plain text in the live editor while HTML export links it

- Environment and Preconditions:
  Pinned MarkText 0.24.0-dev on the Ubuntu desktop; test input: Enter the issue's FTP sentence as source.; Inspect whether ftp://foo.bar.baz is a link and whether the period is outside it.

- Steps to Reproduce:
  1. Created the saved fixture with Visit ftp://foo.bar.baz..
  2. Opened parser-batch.md in the running MarkText editor and inspected the live renderer DOM via CDP; inspected exported HTML where listed as evidence.

- Expected Behavior:
  The URL is linked with href ftp://foo.bar.baz, excluding its sentence period.

- Basis for Expected Behavior:
  The selected-commit MarkText README explicitly promises CommonMark/GFM support and WYSIWYG preview. The selected-commit README promises GFM support. GFM's extended autolink extension recognizes the fixture's FTP URL; the same build's HTML export creates its link.

- Actual Behavior:
  Visit ftp://foo.bar.baz. remained one plain-text node in the live editor, while export linked ftp://foo.bar.baz without the period. Control: An explicit link in the same live document rendered with an href-bearing mu-link span; no click was recorded.

- Affected Workflow and User Impact:
  The bare FTP URL cannot be followed from the live editor.

- Reproducibility:
  Consistently reproducible

### BUG-015: A folded section expands after switching to another tab and back

- Environment and Preconditions:
  Pinned MarkText 0.24.0-dev on the Ubuntu desktop; test input: Collapse one heading's body in A.; Switch to B, then return to A and inspect the same heading.

- Steps to Reproduce:
  1. Created the saved fixture with fold-a.md with a heading and body paragraph, and fold-b.md as the second tab.
  2. Opened fold-a.md, clicked the heading fold control, opened fold-b.md, returned to A, and inspected the fold button and paragraph height.

- Expected Behavior:
  A's fold state persists across tab switches.

- Basis for Expected Behavior:
  The application's visible fold or formatting state establishes the expected result of the same workflow; the saved comparison demonstrates the mismatch.

- Actual Behavior:
  A's paragraph height changed from 25.59375 px to 0 when folded, then returned to 25.59375 px after switching to B and back; the fold button reverted to 'Fold this section'. Control: The fold action initially hid the paragraph and showed 'Unfold this section'.

- Affected Workflow and User Impact:
  A user loses the collapsed outline state when changing tabs.

- Reproducibility:
  Consistently reproducible

### BUG-016: HTML export and rich-text copy leave literal bold delimiters around two Chinese characters

- Environment and Preconditions:
  Pinned MarkText 0.24.0-dev on the Ubuntu desktop; test input: Observe the live bold Chinese span.; Export as HTML and inspect the saved strong element or literal delimiters.

- Steps to Reproduce:
  1. Created the saved fixture with a, two asterisks, U+4E2D U+6587, two asterisks, then b.
  2. Opened parser-batch.md in MarkText, inspected the live bold span, exported HTML through the File menu, and inspected the saved HTML.
  3. For the exact clipboard variant, select the `a**\u4e2d\u6587**b` paragraph, set a fresh clipboard sentinel, invoke Copy As Rich Text, and compare text/html and text/plain with an ordinary `**bold**` control.

- Expected Behavior:
  Exported HTML places the two characters U+4E2D and U+6587 inside a strong element between a and b, matching the live editor. Rich-text clipboard HTML should preserve the same strong element.

- Basis for Expected Behavior:
  The selected-commit MarkText README promises CommonMark/GFM editing and WYSIWYG preview. A bold span supported in the editor should remain bold in HTML export and Copy As Rich Text output; the ordinary bold controls succeed in both channels. The complete #6022 issue describes the same mixed CJK input in the live editor, export and rich-text clipboard.

- Actual Behavior:
  The live editor showed a strong node around U+4E2D and U+6587, but exported HTML kept literal double-asterisk delimiters around them. Control: ordinary bold text exported inside a strong element. The fresh Copy As Rich Text clipboard contained <p>a**\u4e2d\u6587**b</p> in text/html and a**\u4e2d\u6587**b in text/plain; its ordinary bold control copied as <p><strong>bold</strong></p>. The clipboard sentinel was replaced by this command.

- Affected Workflow and User Impact:
  The exported document loses the CJK formatting seen in the editor. Rich-text pastes lose the same formatting.

- Reproducibility:
  Consistently reproducible

### BUG-017: [ẞ] remained plain text although [SS]: /url was recognized as a reference definition

- Environment and Preconditions:
  Pinned MarkText 0.24.0-dev on the Ubuntu desktop; test input: Enter [ẞ], a blank line, and [SS]: /url in Source Code Mode.; Return to WYSIWYG, move the caret away, inspect and activate the label.

- Steps to Reproduce:
  1. Created the saved fixture with [ẞ] followed by the definition [SS]: /url.
  2. Opened parser-batch.md in the running MarkText editor and inspected the live renderer DOM via CDP; inspected exported HTML where listed as evidence.

- Expected Behavior:
  [ẞ] renders as a link to /url after Unicode case folding.

- Basis for Expected Behavior:
  The selected-commit MarkText README explicitly promises CommonMark/GFM support and WYSIWYG preview. CommonMark 0.31.2, Link reference definitions, uses Unicode case folding for label matching. The definition is recognized and this build's HTML export emits a link with file:///url as the resolved target.

- Actual Behavior:
  [ẞ] remained plain text although [SS]: /url was recognized as a reference definition; export linked ẞ to file:///url. Control: The space-separated reference link control resolved normally in the same document.

- Affected Workflow and User Impact:
  A Unicode case-folded reference cannot be followed in the live editor.

- Reproducibility:
  Consistently reproducible

### BUG-018: [Baz][Foo bar] stayed plain text although the multiline [Foo\n  bar]: /url definition was recognized

- Environment and Preconditions:
  Pinned MarkText 0.24.0-dev on the Ubuntu desktop; test input: Enter [Baz][Foo bar] before the example 541 multiline [Foo bar] definition, with a line break and two spaces inside its label.; Return to WYSIWYG, move the caret away and inspect the Baz link.

- Steps to Reproduce:
  1. Created the saved fixture with `[Baz][Foo bar]` before its multiline `[Foo\n  bar]: /url` definition; the line break is followed by two spaces.
  2. Opened parser-batch.md in the running MarkText editor and inspected the live renderer DOM via CDP; inspected exported HTML where listed as evidence.

- Expected Behavior:
  [Baz] renders as a link to /url after internal whitespace collapses.

- Basis for Expected Behavior:
  The selected-commit MarkText README explicitly promises CommonMark/GFM support and WYSIWYG preview. CommonMark 0.31.2, Link reference definitions, normalizes internal label whitespace and permits a reference before its definition. The definition is recognized and the same build's HTML export emits file:///url.

- Actual Behavior:
  [Baz][Foo bar] stayed plain text although the multiline [Foo\n  bar]: /url definition was recognized; export linked Baz to file:///url. Control: The space-separated reference link control resolved normally in the same document.

- Affected Workflow and User Impact:
  A whitespace-normalized reference cannot be followed in the live editor.

- Reproducibility:
  Consistently reproducible

### BUG-019: Switching the title bar style to Native removes the Preferences close button

- Environment and Preconditions:
  MarkText 0.24.0-dev at pinned commit 7485a8cac7fb38879f966b78faf3cd6b80711471 on Ubuntu 22.04.3/Xorg; Preferences window opened while Title Bar Style was Custom.

- Steps to Reproduce:
  1. Opened Preferences with Ctrl+, and selected Appearance; confirmed the top-right close X and the Custom setting.
  2. Opened Title Bar Style and selected Native without restarting the application.

- Expected Behavior:
  The already-open Preferences window retains a visible close button until restart or acquires a native window frame.

- Basis for Expected Behavior:
  The Preferences UI says the setting requires restart. Issue #6011 supplies the exact Linux workflow and explains that the existing frameless window cannot gain a system frame until it is recreated.

- Actual Behavior:
  Immediately after selecting Native, the top-right close X was absent and the window remained frameless. The same window had shown its close X immediately before selection.

- Affected Workflow and User Impact:
  The visible close control disappears until the window is recreated. A documented keyboard workaround is available; this check did not exercise it.

- Reproducibility:
  Consistently reproducible

### BUG-020: An image-folder template drops one dollar sign from a document filename

- Environment and Preconditions:
  Pinned MarkText 0.24.0-dev on Ubuntu 22.04.3/Xorg. In Preferences > Image, select copying inserted images into a relative directory and set Relative folder name to `${filename}.assets`. Save the attached Markdown files and PNG in one directory.

- Steps to Reproduce:
  1. In Preferences > Images & export, enable Prefer relative directory, choose Relative to file, and enter `${filename}.assets` as Relative folder name; inspect the saved settings fields.
  2. Open `price$$list.md` in MarkText and paste `issue-6093-train.png` from the image clipboard into the editor.
  3. Inspect the inserted image and the sibling directories of `price$$list.md`.
  4. Open `price-list.md` and paste the same PNG as a normal-filename control.

- Expected Behavior:
  The target image is copied into `price$$list.assets/`, preserving both dollar signs from the document stem.

- Basis for Expected Behavior:
  The visible Relative folder name setting uses `${filename}` as a document-name placeholder. Issue #6093 specifies this exact workflow. The normal-filename control confirms that the placeholder is replaced with the document stem on this build.

- Actual Behavior:
  After the target paste, the editor image URL pointed into `price$list.assets/`; that directory contained the PNG, while `price$$list.assets/` did not exist. The control paste created `price-list.assets/` with byte-identical image content.

- Affected Workflow and User Impact:
  A valid document filename containing `$$` sends pasted images to an incorrectly named directory, so users cannot reliably locate or move the document with its expected asset folder.

- Reproducibility:
  Consistently reproducible

### BUG-021: PDF body text overlaps a configured page footer

- Environment and Preconditions:
  Pinned MarkText 0.24.0-dev on Ubuntu 22.04.3/Xorg. Open the attached original `issue-5984-test.md` (27,015 bytes); in PDF Export Options enter `QA FOOTER` as footer text.

- Steps to Reproduce:
  1. Open `issue-5984-test.md` in MarkText.
  2. Use Ctrl+Alt+E to export a PDF with `QA FOOTER` in Header & Footer, saving `issue-5984-output.pdf`.
  3. Inspect the bottom of pages 3 and 6, then compare page 2 as a page with adequate footer clearance.

- Expected Behavior:
  The footer should remain below the document body on every PDF page, with enough space to read both.

- Basis for Expected Behavior:
  Issue #5984 supplies the original multipage fixture and describes the expected footer separation. A footer is a separate page region; page 2 of the same application PDF provides a normal on-build spacing control.

- Actual Behavior:
  On page 3, `feugiat` and `nulla` intersect `FOOTER` vertically by 6.025 pt. On page 6, `Lorem` and `ipsum` intersect it by 8.413 pt; the rendered PDF visibly overlays `QA FOOTER` on the last body line. Page 2 has 18.587 pt of clearance.

- Affected Workflow and User Impact:
  Exported multipage documents can have unreadable text where footer and body collide.

- Reproducibility:
  Consistently reproducible

### BUG-022: A list-item drag selection expands into the next item on mouse release

- Environment and Preconditions:
  Pinned MarkText 0.24.0-dev on Ubuntu 22.04.3/Xorg. Open `issue-6064.md`, a three-item Markdown list containing alpha, bravo and charlie.

- Steps to Reproduce:
  1. Drag from the start to the end of `bravo two words here`.
  2. Without releasing, briefly move the pointer into `charlie`, then return until only the bravo text is highlighted.
  3. Release the mouse button and inspect the selection. As a control, drag-select bravo directly without entering charlie and release.

- Expected Behavior:
  Releasing the mouse preserves the final highlighted range: only `bravo two words here`.

- Basis for Expected Behavior:
  Issue #6064 describes this exact selection path. A mouse selection should match the range highlighted immediately before release; the same editor preserves it in the direct-drag control.

- Actual Behavior:
  Before release the live selection was `bravo two words here`. On release it became `bravo two words here` plus a blank line and `charlie four`, visibly highlighting part of the next list item. The direct-drag control retained only bravo before and after release.

- Affected Workflow and User Impact:
  Copying, deleting or formatting the selected text can unintentionally include content from the next list item.

- Reproducibility:
  Consistently reproducible

### BUG-023: A ..-prefixed child folder is rejected by the live file-routing predicate

- Environment and Preconditions:
  Pinned MarkText 0.24.0-dev on Ubuntu/Xvfb, with the editor renderer running; inspect its exposed fileUtils path predicate. The broader window-routing symptom was not observed.

- Steps to Reproduce:
  1. Open the pinned editor and evaluate window.fileUtils.isChildOfDirectory on /project/..drafts/todo.md against /project in its live renderer via CDP.
  2. Compare /project/drafts/todo.md and /other/todo.md in the same live renderer.

- Expected Behavior:
  Both real descendants of /project are classified as children, regardless of a directory component beginning with two dots.

- Basis for Expected Behavior:
  A path component named ..drafts is an ordinary child name. The same renderer correctly accepts drafts and rejects the genuinely external path.

- Actual Behavior:
  The running pinned renderer's fileUtils child-directory predicate returned false for /project/..drafts/todo.md, true for /project/drafts/todo.md, and false for /other/todo.md.

- Affected Workflow and User Impact:
  The file-routing score path can omit its same-directory bonus for a valid project file. This report is limited to the live predicate, not an observed wrong-window launch.

- Reproducibility:
  Consistently reproducible

### BUG-024: Native title style hides the document word counter on Linux

- Environment and Preconditions:
  Pinned MarkText 0.24.0-dev on Ubuntu/Xvfb, a document with text, and the title-bar style setting available.

- Steps to Reproduce:
  1. In the running pinned renderer under Custom style, inspect the document-statistics DOM and its word count.
  2. Set the live preferences store titleBarStyle to Native via CDP, wait 300 ms and inspect the title-bar and statistics DOM again without changing the document.

- Expected Behavior:
  Document word statistics remain accessible when the window title style changes.

- Basis for Expected Behavior:
  The same document shows its word counter under Custom style; the style setting changes window decoration, not the document's contents or statistics.

- Actual Behavior:
  After choosing Native title style in running MarkText, the title-bar and document-statistics DOM nodes were absent. Under Custom style the same document statistics node was present.

- Affected Workflow and User Impact:
  Linux users lose the current document word count when they choose the Native title style.

- Reproducibility:
  Consistently reproducible

### BUG-025: Scrolling a 5,001-heading document misses frame deadlines with the outline expanded

- Environment and Preconditions:
  Pinned MarkText 0.24.0-dev on Ubuntu 22.04/Xvfb. Open a 5,001-heading Markdown document and expand the outline; use a 1,001-heading document as a size control.

- Steps to Reproduce:
  1. Create Markdown documents with 1,001 and 5,001 headings, then open each in the real MarkText GUI with its outline expanded.
  2. Scroll the editor 4,800 pixels while recording 30 animation-frame intervals; repeat and compare with the 1,001-heading document.
  3. Collapse the outline and repeat; instrument real heading geometry calls on a separate 5,001-heading scroll.

- Expected Behavior:
  Scrolling a long document should respond without routinely missing a 60 Hz frame deadline.

- Basis for Expected Behavior:
  The 1,001-heading document in the same pinned editor runs near the 16.7 ms frame interval. A 60 Hz display budgets about 16.7 ms per frame; repeated 33.3 ms intervals show visible cadence loss.

- Actual Behavior:
  With 5,001 headings and the outline expanded, median frame intervals were 33.3 ms, with 16–17 of 30 sampled intervals exceeding 25 ms. With 1,001 headings, the median stayed near 16.7 ms with no sampled intervals over 25 ms. With 5,001 headings and the outline collapsed, the median was 16.7 ms, with 11–12 of 30 sampled intervals over 25 ms. One scroll read the geometry of all 5,001 headings in both outline states.

- Affected Workflow and User Impact:
  Navigating very long notes with the outline expanded produces visible scroll stutter on the tested desktop.

- Reproducibility:
  Consistently reproducible

### BUG-026: One undo removes two rapid code-block edits

- Environment and Preconditions:
  Pinned MarkText 0.24.0-dev on Ubuntu 22.04/Xvfb. Open issue-6046.md and place the caret after alpha inside the code block.

- Steps to Reproduce:
  1. Type X after alpha, then delete the following newline within one second.
  2. Press Ctrl+Z once and inspect the code-block text.
  3. Repeat from the fixture with a 1.5-second pause between insertion and deletion as a control.

- Expected Behavior:
  One undo restores the newline but retains X, leaving alphaX on the first line and beta on the second.

- Basis for Expected Behavior:
  Undo of the last discrete delete should preserve the preceding insertion. The same pinned editor does exactly that when the deletion follows after 1.5 seconds; issue #6046 describes the rapid code-block history boundary defect.

- Actual Behavior:
  After rapid insertion and deletion, the code read alphaXbeta. One Ctrl+Z returned alpha\nbeta, undoing both edits. In the delayed control, one Ctrl+Z returned alphaX\nbeta, undoing only the deletion.

- Affected Workflow and User Impact:
  Undoing a quick line deletion in a code block silently removes the preceding edit as well.

- Reproducibility:
  Consistently reproducible

### BUG-027: Table column tools intercept a file-tab click and insert a column

- Environment and Preconditions:
  MarkText 0.24.0-dev at commit 7485a8cac7fb38879f966b78faf3cd6b80711471, using the selected Linux executable on Ubuntu 22.04.5/Xvfb with a visible tab bar and at least six tabs. Open the included `table-toolbar-scroll.md` fixture and keep its table in the first tab. The tab-bar layout action and pointer clicks use CDP in the running renderer.


- Steps to Reproduce:
  1. Open `table-toolbar-scroll.md`, show the tab bar, open five other tabs, and return to the fixture tab.
  2. Scroll the editor until the first table cell starts about 7 px below the editor viewport top; place the pointer just above that cell until the column toolbar is visible.
  3. Move to a different file tab underneath the floating toolbar and click its covered area. In the recorded 1200x800 renderer, the cell starts at y=66.875, the editor at y=60, and the click is (409,56) over Untitled-3.
  4. Move away until the toolbar hides, then click the same point as a normal-control tab selection.

- Expected Behavior:
  The column toolbar remains within the editor viewport and clicking a visible file tab switches to that document without editing the table.

- Basis for Expected Behavior:
  A visible tab's selection control must be reachable in the editor workflow; issue #5974 describes this exact toolbar/tab collision. The selected-pin tab component handles clicks by selecting the target file, while the later #5989 fix adds an editor-viewport boundary to the table float. This run supplies the fixed-build outcome independently of the later fix.

- Actual Behavior:
  The fixed-build toolbar spans y=42.875–66.875, overlapping the tab bar at y=32–60. At (409,56), `elementFromPoint` returns the toolbar's `Insert Column left` item. The click leaves the original tab active and inserts a table column; once the toolbar hides, the identical click selects Untitled-3.

- Affected Workflow and User Impact:
  Users trying to switch documents near a table can change the table instead and remain in the wrong document.

- Reproducibility:
  Consistently reproducible

### BUG-028: Open Recent truncates different long paths to the same visible prefix

- Environment and Preconditions:
  Pinned MarkText 0.24.0-dev on Ubuntu/Xvfb; two saved Markdown files have a common long parent path and distinct filenames.

- Steps to Reproduce:
  1. Open recent-long-path-one.md and recent-long-path-two.md from their full paths, then open the File > Open Recent submenu.
  2. Compare the two recent rows with the distinct filenames visible in the document title and the saved fixtures.

- Expected Behavior:
  Recent-file entries retain enough of each filename to distinguish files with the same long parent directory.

- Basis for Expected Behavior:
  Open Recent is a file-selection command. Its two saved files are distinct and the active document title displays the filename, so the choice must identify which file will open.

- Actual Behavior:
  The two recent rows are clipped after the same long parent-path prefix before either distinguishing filename is visible. The screenshot shows both rows at once and the active file's distinct title.

- Affected Workflow and User Impact:
  Users with deep project paths cannot tell which similarly located file a recent entry will open.

- Reproducibility:
  Consistently reproducible

### BUG-029: Opening a sidebar folder reads the contents of every Markdown file

- Environment and Preconditions:
  Pinned MarkText 0.24.0-dev on the Ubuntu desktop; a folder contains 32 unopened Markdown files of 4,465,016 bytes each.

- Steps to Reproduce:
  1. Create one folder of 32 Markdown files, each 4,465,016 bytes, and a control folder of 600 short Markdown files. Leave the editor on Untitled-1.
  2. Record /proc/<MarkText main PID>/io, choose File > Open Folder for large-markdown, wait seven seconds, and record the counter and sidebar again.
  3. Compare the file-name-only sidebar with the 600 short-file folder opened through the same command.

- Expected Behavior:
  Scanning a folder to populate file names and metadata should not load the full text of every unopened Markdown file.

- Basis for Expected Behavior:
  The sidebar displays names and metadata; the opened-tab watcher alone needs document content. The later upstream fix separates directory-add from file-add for exactly this purpose.

- Actual Behavior:
  The main process rchar rose from 538,634,705 to 681,596,594, a 142,961,889-byte delta, while the 32-file sidebar appeared and no note was opened. The fixture holds 142,880,512 content bytes. The counter includes minor unrelated process reads.

- Affected Workflow and User Impact:
  Folder navigation transfers document contents that the sidebar does not use, scaling I/O and memory pressure with total file size.

- Reproducibility:
  Consistently reproducible

### BUG-030: Sidebar natural sorting repeats costly locale comparisons for each file insertion

- Environment and Preconditions:
  Pinned MarkText 0.24.0-dev on the Ubuntu desktop; 600 short Markdown files with sortable numeric names.

- Steps to Reproduce:
  1. In the live editor renderer, count calls to String.prototype.localeCompare while opening the 600-file folder through File > Open Folder.
  2. Open a separate 32-file short-text folder as a control and repeat the count.
  3. Open a second 600-file folder with a timed wrapper and confirm the sidebar contains 600 items.

- Expected Behavior:
  Natural filename sorting should reuse collation state so a large sibling set does not repeatedly build locale comparison state for each sorted insertion.

- Basis for Expected Behavior:
  The later upstream change preserves the same natural order while replacing per-call localeCompare options with one Intl.Collator.

- Actual Behavior:
  The first 600-file scan made 29,403 localeCompare calls over a 1,310.2 ms span; the 32-file control made 492 over 37.4 ms. A second 600-file scan made 28,827 calls; the wrapped calls accumulated 250.8 ms of renderer time over a 1,346.9 ms span. These spans include interleaved work and are not total folder-open latency.

- Affected Workflow and User Impact:
  Large folders impose substantial renderer comparison work before the sidebar settles, even when each file has only a short text payload.

- Reproducibility:
  Consistently reproducible
