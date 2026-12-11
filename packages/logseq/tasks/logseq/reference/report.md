# Bug QA Report

## Basic Information

**Software Under Test:** Logseq

**Software Version:** 2.0.1; pinned commit e25a41abd746f21337df34fb6e9dadecc4b790f4

**Shared Test Environment:** Fixed Ubuntu x86_64 desktop build. Each report specifies its applicable VM GUI or local renderer/CLI check path. Timezone-specific checks state their zone.

## Bug List

### BUG-001: Unlinked references omit a page alias while finding its canonical name

**Verification Method:** execution in the test virtual machine

**Environment and Preconditions:** In the OFF011QA DB graph, page λόγος had Alias set to Logos. A separate page, AliasText, contained the plain-text blocks 'Logos is a rational form of discourse.' and 'λόγος appears as canonical plain text.' Neither sentence used a page link.

**Steps to Reproduce:**

1. Create the two plain-text blocks on AliasText, with Logos in one and λόγος in the other.
2. Open page λόγος and expand Unlinked references.
3. Compare the listed AliasText block with both source blocks and the configured Alias value.

**Expected Behavior:** Unlinked references should find plain-text occurrences of both the canonical page name λόγος and its configured alias Logos.

**Basis for Expected Behavior:** The page's Alias property explicitly identifies Logos as another name for λόγος; the same Unlinked references control discovers the canonical-name occurrence from the same source page.

**Actual Behavior:** Unlinked references listed AliasText with only 'λόγος appears as canonical plain text.' highlighted. It omitted the Logos sentence, although that sentence remained visible on AliasText. The canonical-name result establishes that this page and reference view were indexed and functioning for the control input.

**Affected Workflow and User Impact:** A user browsing the page's Unlinked references misses the plain-text mention using its configured Logos alias in this graph.

**Reproducibility:** Consistently reproducible

### BUG-002: Copying or cutting an imported PDF block pastes an empty destination

**Verification Method:** execution in the test virtual machine

**Environment and Preconditions:** In the OFF011QA DB graph, a 17-page pdf-asset.pdf fixture had been imported through Logseq's file picker onto HiddenTarget. The source block showed a pdf-asset link, and clicking it opened the PDF in Logseq's viewer. The same imported block was also tested through Logseq's Cut menu after the copy check.

**Steps to Reproduce:**

1. Select the imported pdf-asset block in the desktop editor and use Ctrl+C.
2. Create and focus an empty block below the source, then press Ctrl+V.
3. Inspect both blocks; in the same destination editor, paste the plain-text control PDFPasteControl.
4. For the Cut variant, right-click the imported PDF block icon, choose Cut, and paste into a new empty block.
5. Compare the removed source location with the destination; the plain-text paste control remains the same editor.

**Expected Behavior:** Copy/Paste should duplicate the imported PDF asset; Cut/Paste should move it to the destination without losing the asset.

**Basis for Expected Behavior:** The source PDF link opened in Logseq's viewer, ordinary text paste worked in this editor, and both block transfer commands should preserve the imported asset payload.

**Actual Behavior:** The original pdf-asset block remained visible, but the destination stayed an empty bullet after Ctrl+V, with no PDF link or icon. The source link opened the actual PDF viewer; PDFPasteControl pasted into the same destination editor. The wrapper for that text-control command timed out because xclip retained an open process, but the resulting text was separately observed in the desktop screenshot. In the Cut variant, the menu removed the source and clipboard text became '- pdf-asset', but Ctrl+V left the destination empty without a PDF link or icon.

**Affected Workflow and User Impact:** The imported PDF block cannot be duplicated or moved through these observed clipboard routes; Cut also removes the usable source.

**Reproducibility:** Consistently reproducible

### BUG-003: Underlining the first character of a block inserts a rendered line break

**Verification Method:** execution in the test virtual machine

**Environment and Preconditions:** In the Demo DB graph journal on the fixed Logseq 2.0.1 Linux desktop, an editable block contained the single-line text \<ins\>R\</ins\>oot of the \<ins\>M\</ins\>ean of the \<ins\>S\</ins\>quare. An adjacent block held the same sentence without markup. A separate shorter \<ins\>R\</ins\>oot of the \<ins\>M\</ins\>ean input and plain control showed the same first-character effect.

**Steps to Reproduce:**

1. Type the exact marked-up sentence into a journal block.
2. Leave edit mode so Logseq renders the block.
3. Compare it with the adjacent plain-text sentence, then click the marked-up block to inspect its source.
4. Repeat with \<ins\>R\</ins\>oot of the \<ins\>M\</ins\>ean and the adjacent plain Root of the Mean control.

**Expected Behavior:** The marked-up sentence should remain on one rendered line, with R, M, and S underlined.

**Basis for Expected Behavior:** The \<ins\> tags express inline formatting and the editor source contains no newline. The adjacent unformatted sentence stays on one line in the same viewport.

**Actual Behavior:** The rendered block places the underlined R alone on an upper line; “oot of the Mean of the Square” starts on a second line. In edit mode the source is one line with the exact input; the adjacent unformatted control renders on one line. The shorter input independently placed its underlined R on the first visual row and the remaining text on the next, while its plain control stayed on one row.

**Affected Workflow and User Impact:** A single-line note is visually split after its first character, disrupting reading and layout in the journal.

**Reproducibility:** Consistently reproducible

### BUG-004: Back navigation resets a long journal to the top

**Verification Method:** execution in the test virtual machine

**Environment and Preconditions:** The Demo DB graph journal for November 19, 2026 had enough blocks to scroll and a unique “OFF011 scroll target 6048” block near its bottom. The separate page OFF011 favoriteprobe was in Favorites.

**Steps to Reproduce:**

1. Scroll the journal down until OFF011 scroll target 6048 is visible.
2. Click OFF011 favoriteprobe in Favorites.
3. Click Logseq’s Back arrow.
4. Compare the returned journal viewport with the marker position; scroll down again to confirm the block remains.

**Expected Behavior:** Back should restore the journal position from the navigation entry, leaving the marker visible.

**Basis for Expected Behavior:** The Back arrow returns to the previous navigation entry; preserving its viewport allows the user to resume reading. The marker persisted and was visible again after manual scrolling.

**Actual Behavior:** The Back arrow returned to the journal heading and first blocks at the top. The marker that was visible immediately before navigation was out of view, yet remained near the bottom when scrolling again.

**Affected Workflow and User Impact:** A user moving to another page while reading a long journal must search or scroll back to the former position.

**Reproducibility:** Consistently reproducible

### BUG-005: Telephone Markdown URI renders as a page-style reference

**Verification Method:** execution in the test virtual machine

**Environment and Preconditions:** In the Demo DB graph journal on the fixed Logseq 2.0.1 Linux desktop, an empty block was available. The telephone input was [Phone](tel:0049123456789), and the control was [Web](https://example.com).

**Steps to Reproduce:**

1. Enter [Phone](tel:0049123456789) in an empty journal block and verify the exact text in edit mode.
2. Enter [Web](https://example.com) in a separate block using the same input method.
3. Navigate to a different page using Favorites, then use Back to view both blocks after rendering.

**Expected Behavior:** Phone should render as an external link to tel:0049123456789, while the HTTPS control renders as a Web link.

**Basis for Expected Behavior:** The Markdown link syntax supplies a link label and a URI. The same syntax with an HTTPS URI produces an underlined Web link in this build; tel: is a standard telephone URI scheme.

**Actual Behavior:** The editor showed the exact telephone source, but the returned journal rendered it as [[Phone]], with no visible telephone URI or external-link styling. The HTTPS control rendered as an underlined Web link.

**Affected Workflow and User Impact:** A telephone number entered as a Markdown link is not presented as a usable telephone link in this DB graph. The check did not invoke a system dialer.

**Reproducibility:** Consistently reproducible

### BUG-006: Inline kbd tags render as literal markup in a block

**Verification Method:** execution in the test virtual machine

**Environment and Preconditions:** In the Demo DB graph journal on the fixed Logseq 2.0.1 Linux desktop, one block contained Cycle through windows (\<kbd\>Alt\</kbd\> + \<kbd\>Tab\</kbd\>). An adjacent control contained Cycle through windows ( \<kbd\>Alt\</kbd\> + \<kbd\>Tab\</kbd\>) with one space after the opening parenthesis.

**Steps to Reproduce:**

1. Enter Cycle through windows (\<kbd\>Alt\</kbd\> + \<kbd\>Tab\</kbd\>) in a journal block and leave edit mode.
2. Enter Cycle through windows ( \<kbd\>Alt\</kbd\> + \<kbd\>Tab\</kbd\>) in an adjacent block and leave edit mode.
3. Compare the rendered rows.

**Expected Behavior:** The inline kbd elements should render as keyboard key labels without exposing their HTML tags.

**Basis for Expected Behavior:** The issue's supplied markdown uses \<kbd\> for keyboard keys and identifies the whitespace variant as the working control. The same block renderer should preserve that inline formatting in the target form.

**Actual Behavior:** The target row displayed literal \<kbd\> and \</kbd\> delimiters around Alt, while the later Tab tag rendered without visible delimiters. The whitespace control displayed both words without delimiters, demonstrating a position-sensitive rendering difference for the first tag.

**Affected Workflow and User Impact:** Keyboard instructions become visibly malformed and less readable when the opening parenthesis is immediately followed by the kbd tag.

**Reproducibility:** Consistently reproducible

### BUG-007: Search API reports more results when the exact limit exhausts all matches

**Verification Method:** local_runtime

**Environment and Preconditions:** Pinned Logseq 2.0.1 executable from commit e25a41abd746f21337df34fb6e9dadecc4b790f4 in a test bwrap/Xvfb Linux desktop. In the isolated Demo DB graph, exactly 30 blocks contain the unique token OFF011APILimitProbe12500; the page name has no token. The HTTP API listens on 127.0.0.1:12315 and an authorized client can call logseq.App.search.

**Steps to Reproduce:**

1. Create one DB page and 30 blocks named OFF011APILimitProbe12500 item 1 through item 30; use no other occurrence of that token.
2. POST to /api with method logseq.App.search and args ["OFF011APILimitProbe12500", {"limit":30}]. Inspect blocks and hasMore?.
3. Repeat with limit 100 and limit 5 on the same graph to check the boundary against an exhausted and a truncated result set.

**Expected Behavior:** With exactly 30 matching blocks and limit 30, hasMore? should be false because no 31st match exists.

**Basis for Expected Behavior:** The API response field has-more? purports to indicate remaining matches; the source issue also describes clients using that flag to decide whether more results can be fetched.

**Actual Behavior:** The pinned local HTTP API returned all 30 blocks with hasMore? true for limit 30. It returned the same 30 with hasMore? false for limit 100, and five with hasMore? true for limit 5. The fixed source also sets this flag by equality between limit and returned count.

**Affected Workflow and User Impact:** An API client receives a false indication of more search results at an exact page boundary and may continue requesting data that does not exist.

**Reproducibility:** Consistently reproducible

### BUG-008: Fuzzy page search returns a result without highlighting any matching letters

**Verification Method:** execution in the test virtual machine

**Environment and Preconditions:** In the fixed Logseq 2.0.1 Linux desktop Demo DB graph, a page named IQ test exists. The global Ctrl+K search is available; no search filter is selected.

**Steps to Reproduce:**

1. Open Ctrl+K and search for iq test. Observe the IQ test page result and its highlighted words.
2. Replace the query with iqtest, with no space. Observe the IQ test result in Nodes and Recently updated.

**Expected Behavior:** The result label should highlight the letters responsible for the fuzzy match of iqtest to IQ test, as the spaced query highlights its matching words.

**Basis for Expected Behavior:** The same search UI returns IQ test for both queries and visibly highlights matching portions for iq test. The matched portions are useful to distinguish fuzzy results.

**Actual Behavior:** For iq test, IQ and test were highlighted in the page result. For iqtest, the same page still appeared in Nodes and Recently updated, but its label had no highlighted characters.

**Affected Workflow and User Impact:** A user can find the page but cannot see why a space-free fuzzy query matched it, making similarly named pages harder to compare in search results.

**Reproducibility:** Consistently reproducible

### BUG-009: Namespaced page references lose their names when rendered

**Verification Method:** execution in the test virtual machine

**Environment and Preconditions:** On the fixed Logseq 2.0.1 Linux desktop, open a page in the Demo DB graph with three editable blocks. The source issue #12525 separately identifies namespaced page references collapsing in rendered text. Its comments contain a stale bot notice and an author reply, with no contrary product contract.

**Steps to Reproduce:**

1. Create page OFF011 Arabic namespace 0840.
2. Enter WAITING [[Project/مشروع]] in one block and WAITING [[Project/English]] in a second block. Inspect each exact source while editing.
3. Enter WAITING [[English]] in a third block as a control.
4. Leave edit mode and compare the labels of all three page references.

**Expected Behavior:** The rendered references should identify Project/مشروع and Project/English, as the ordinary control identifies English.

**Basis for Expected Behavior:** The editor retains the namespaced targets; the same renderer shows the ordinary page-reference name. The source reporter explicitly labels empty namespaced references a pre-existing issue.

**Actual Behavior:** Both namespaced references rendered as WAITING [[]]. The ordinary WAITING [[English]] reference displayed English on the same page.

**Affected Workflow and User Impact:** Readers lose the visible target name for namespaced page links and must edit a block to distinguish their destinations.

**Reproducibility:** Consistently reproducible

### BUG-010: Narrow split PDF viewer clips its left toolbar controls

**Verification Method:** execution in the test virtual machine

**Environment and Preconditions:** Fixed Logseq 2.0.1 Linux desktop, Demo DB graph, page OFF011 PDF toolbar 1014 with an imported and viewable 17-page pdf-asset.pdf. The desktop resolution was 1920x1080. The PDF viewer was open in Logseq's split pane.

**Steps to Reproduce:**

1. Open page OFF011 PDF toolbar 1014 and click its pdf-asset link while the Logseq window is maximized. Observe the complete PDF toolbar as the width control.
2. Keep the same PDF open, remove maximization and resize the Logseq window to about 950x760 pixels so the PDF pane is roughly 390 pixels wide.
3. Compare the PDF toolbar's left controls with the maximized view.

**Expected Behavior:** The PDF toolbar should keep its controls visible or provide an accessible overflow layout when the viewer pane narrows.

**Basis for Expected Behavior:** The same live PDF viewer displays settings, mode, drawing and zoom controls at full width; the source issue describes PDF toolbar overflow at about half-screen width and explicitly expects controls to remain visible and clickable.

**Actual Behavior:** In the narrow window, settings, mode, drawing and zoom controls disappeared beyond the PDF pane's left edge. Only a clipped expand icon and later list, search, page-navigation and Close controls remained visible; the PDF page stayed open. The wide control showed the missing controls on the same toolbar.

**Affected Workflow and User Impact:** A user working with the PDF beside notes in a half-width window cannot reach several PDF viewing and annotation controls from the visible toolbar.

**Reproducibility:** Consistently reproducible

### BUG-011: Cross-page PDF text highlight paints unselected page area and omits second-page marking

**Verification Method:** execution in the test virtual machine

**Environment and Preconditions:** Fixed Logseq 2.0.1 Linux desktop, Demo DB graph, maximized split PDF viewer. Page OFF011 PDF toolbar 1014 contains an imported 17-page text PDF. Scroll until the end of page 1 and beginning of page 2 are visible, then enable Highlight mode with the pencil icon.

**Steps to Reproduce:**

1. As a control, drag over a short line on page 2 and click away. Confirm a narrow yellow text highlight and a P2 annotation entry appear.
2. On the same PDF, start dragging at the final paragraph on page 1, continue across the page boundary, and release over text in the first paragraph on page 2.
3. Inspect the yellow area on both pages and the new annotation text; use the annotation menu's Text copy action to inspect the selected range.

**Expected Behavior:** Highlight mode should color only selected text across both pages; its visible highlight should agree with the text stored in the annotation.

**Basis for Expected Behavior:** The same session's single-page selection produces a narrow yellow highlight on exactly the selected words. The cross-page annotation and copied text identify an actual range extending from page 1 into page 2.

**Actual Behavior:** The annotation text and clipboard begin with 'The MIME database does NOT store user preferences' on page 1 and end with 'Information found in a2' on page 2. The viewer instead paints a large yellow rectangle over nearly all remaining page-1 space, including blank area, while the committed view shows no yellow marking over the corresponding page-2 text.

**Affected Workflow and User Impact:** Readers see a misleading highlighted region and cannot reliably locate the annotated text on the second page.

**Reproducibility:** Consistently reproducible

### BUG-012: Shift+Down selects more than one visible line in large-font headings

**Verification Method:** execution in the test virtual machine

**Environment and Preconditions:** Fixed Logseq 2.0.1 Linux desktop, Demo DB graph. Create a page with a level-one Markdown heading and a normal block containing the same 30-group 'AAAAA' string beginning 'AAAAAP_END'. At the fixed desktop width the heading wraps to five large-font lines and the normal block to three smaller lines.

**Steps to Reproduce:**

1. Click the heading, press Home so the caret precedes AAAAAP_END, then press Shift+Down once. Inspect how many visible heading lines are selected and copy the selected text.
2. Click the ordinary block with the identical text, press Home, then Shift+Down once. Inspect its visible selection and copy its selected text.
3. Compare the two visual selections and copied character ranges.

**Expected Behavior:** Each Shift+Down should move the selection by one displayed line in that block; the larger heading font must be accounted for.

**Basis for Expected Behavior:** The same text, page width, Home starting position and keypress are used in the normal-font control. That control selects only its first displayed line.

**Actual Behavior:** One Shift+Down highlighted the heading's first two full large-font lines plus the start of its third. The normal-font block highlighted only its first line. Both copied selections reached the same 14-group text prefix, so the large heading traversed too far vertically for its displayed line height.

**Affected Workflow and User Impact:** A keyboard user selecting or moving through wrapped headings overshoots the intended visual line and may edit the wrong text range.

**Reproducibility:** Consistently reproducible

### BUG-013: Keyboard back navigation leaves the returned page without editable block focus

**Verification Method:** local_runtime

**Environment and Preconditions:** Pinned Logseq 2.0.1 Linux desktop from commit e25a41abd746f21337df34fb6e9dadecc4b790f4, running in a test isolated bwrap/Xvfb Demo DB graph. Page OFF011 Local A 9621 contains a rendered link to OFF011 Local B 9621; B contains an ordinary editable block.

**Steps to Reproduce:**

1. Open A, follow its rendered link to B, then press Ctrl+[ to return to A; confirm the A heading is shown.
2. Without clicking an editor, press Down and Enter, then type OFF011_BACK_TYPED_1647. Check whether a block changes or the token is stored.
3. On the same returned page, click its existing empty block and type OFF011_DIRECT_TYPED_1647 as the editor control.

**Expected Behavior:** After the keyboard back command returns to A, the keyboard user should be able to select and edit a visible block without a mouse focus repair.

**Basis for Expected Behavior:** The source issue's reporter clarifies in the complete four-comment thread that arrow-key block selection fails after page navigation; another user reports the same workflow loss. The same fixed editor accepts typing when its block is focused directly.

**Actual Behavior:** Ctrl+[ returned from B to A, but Down, Enter and typing left A unchanged; fixed CLI search for the typed token returned zero blocks. Clicking the existing empty A block and typing a distinct token changed the page, and CLI search found the stored block as ID 206.

**Affected Workflow and User Impact:** A keyboard-driven user loses the editing path after returning to a page and must use a mouse click to restore block focus.

**Reproducibility:** Consistently reproducible

### BUG-014: CLI rejects zero and negative values for a number property

**Verification Method:** local_runtime

**Environment and Preconditions:** Pinned Logseq 2.0.1 CLI, isolated DB graph OFF011DbTestNov19. Page off011-number-repro, number property off011-number (ident user.property/off011-number), and holder block id 195 already exist.

**Steps to Reproduce:**

1. Create a number property and a holder block as above.
2. Run upsert block -g OFF011DbTestNov19 --id 195 --update-properties '{:user.property/off011-number 0}'. Repeat with -1.
3. Compare the same call with 28 and 2.5, querying :logseq.property/value after each successful write.

**Expected Behavior:** A number property accepts zero and negative numeric values just as it accepts positive values.

**Basis for Expected Behavior:** The property is explicitly type number; the fixed CLI accepts --update-properties as an EDN map. Numeric zero and negative one are valid numbers, and positive integer and decimal controls use the same property and block.

**Actual Behavior:** The zero and negative-one writes exited 1 with 'Expected number or lookup ref for entity id, got 0' and 'got -1'. Positive 28 and 2.5 both exited 0 and were read back as their numeric values.

**Affected Workflow and User Impact:** CLI automation cannot store common numeric values such as zero or a negative count in this number property on the fixed build.

**Reproducibility:** Consistently reproducible

### BUG-015: CLI text property values leave page links unresolved

**Verification Method:** local_runtime

**Environment and Preconditions:** Pinned Logseq 2.0.1 CLI, isolated DB graph OFF011DbTestNov19. Page off011-link-target (id 198), page off011-link-repro (id 199), default text property off011-link-text (id 200), and holder block id 201 exist.

**Steps to Reproduce:**

1. Set block 201's property with upsert block --id 201 --update-properties '{:user.property/off011-link-text "with [[off011-link-target]]"}'.
2. Query the property value block's title and :block/refs.
3. Create an ordinary block with --content 'with [[off011-link-target]]' in the same graph and query its title and refs.

**Expected Behavior:** The page reference inside a text property value resolves to the target page and contributes to linked references, as the same link does in an ordinary block.

**Basis for Expected Behavior:** Both inputs use the same page reference syntax in the same graph. The ordinary block control resolves the target to a UUID and records the target in :block/refs.

**Actual Behavior:** The property value block id 202 kept literal 'with [[off011-link-target]]' and its refs contained only the property entity. The ordinary block id 203 stored a UUID-based reference and :block/refs included off011-link-target.

**Affected Workflow and User Impact:** A page mention entered through a CLI text property is absent from the target page's linked-reference index, so that navigation route misses the mention.

**Reproducibility:** Consistently reproducible

### BUG-016: Batch CLI insertion overwrites an existing blank last child

**Verification Method:** local_runtime

**Environment and Preconditions:** Pinned Logseq 2.0.1 CLI, isolated DB graph OFF011DbTestNov19. Parent block id 205 has a last child id 206 whose title was explicitly cleared to an empty string.

**Steps to Reproduce:**

1. Create a parent and an existing child, then clear that child's content with upsert block --id 206 --content ''. Confirm id 206 has an empty title.
2. Run upsert block --target-id 205 --pos last-child --blocks '[{:block/title "one"} {:block/title "two"}]'.
3. Show parent 205 and query the title still associated with existing child id 206; compare a separate parent with blank child id 210 and a single-block insertion.

**Expected Behavior:** Last-child insertion adds both new blocks after the existing child without changing the existing child or its identity.

**Basis for Expected Behavior:** The command requests insertion at the last-child position, and the fixed outliner insert-blocks docstring says replace-empty-target? defaults to false. A one-block control preserves the existing blank child.

**Actual Behavior:** The two-block command exited 0 but changed existing child id 206 from empty to 'one' and added id 207 as 'two'. With one new block, blank child id 210 remained empty and new id 211 held 'single'.

**Affected Workflow and User Impact:** Batch insertion can silently repurpose a pre-existing empty child and its stable ID, so links or child structure associated with that placeholder now refer to different content.

**Reproducibility:** Consistently reproducible

### BUG-017: Updating a CLI block drops its existing page references

**Verification Method:** local_runtime

**Environment and Preconditions:** Pinned Logseq 2.0.1 CLI, isolated DB graph OFF011DbTestNov19. Pages off011-update-alpha/beta exist. Block id 214 was created with links to both and initially had both entries in :block/refs.

**Steps to Reproduce:**

1. Create the two target pages and block 214 with 'Initial [[off011-update-alpha]] and [[off011-update-beta]]'. Confirm both refs are present.
2. Update block 214 with upsert block --id 214 --content 'Updated [[off011-update-alpha]] and [[off011-update-beta]]'.
3. Query its stored title and :block/refs; then update with the same two pages' UUID links as a control.

**Expected Behavior:** Updating the block's prose retains references to the two still-mentioned pages.

**Basis for Expected Behavior:** The same name-spelled links were parsed when the block was created, and the UUID-link update control restores both refs on the identical block.

**Actual Behavior:** The name-spelled update exited 0, stored its literal text, and changed :block/refs from both pages to an empty collection. A later UUID-link update restored both refs.

**Affected Workflow and User Impact:** An existing block disappears from both pages' Linked References after CLI editing even though both page mentions remain in its text.

**Reproducibility:** Consistently reproducible

### BUG-018: Deleting a page with dollar signs corrupts the referencing block's text

**Verification Method:** local_runtime

**Environment and Preconditions:** Pinned Logseq 2.0.1 CLI, isolated DB graph OFF011DbTestNov19. Page cost$$ has id 216; block id 217 contains a valid reference to it, 'see [[cost$$]]'.

**Steps to Reproduce:**

1. Create page cost$$ and a separate block with 'see [[cost$$]]'; confirm the block references page id 216.
2. Run remove page --id 216 and query block id 217's stored title.
3. Repeat with ordinary title costUSD and a new reference block as a matched control.

**Expected Behavior:** When the page is removed and its reference becomes plain text, the full page title cost$$ remains intact.

**Basis for Expected Behavior:** The deleted page's exact title is cost$$. Deleting a non-special-character control page preserves all its title characters in the same rewrite path.

**Actual Behavior:** After remove page returned true, block 217's persisted title was 'see cost$'; one dollar sign was lost. Deleting control page costUSD left block 219 as 'see costUSD'.

**Affected Workflow and User Impact:** Removing a page can alter the content of other blocks that referenced a title containing dollar-sign replacement syntax.

**Reproducibility:** Consistently reproducible

### BUG-019: getPageData omits every nested block from a page response

**Verification Method:** local_runtime

**Environment and Preconditions:** Pinned Logseq 2.0.1 DB worker in test graph OFF011DbTestNov19. Page off011-getpage id 220 has parent-getpage id 221 and nested child-getpage id 222. CLI show displays the tree.

**Steps to Reproduce:**

1. Create the page with parent block 221 and nested child 222; verify both with CLI show.
2. POST /v1/invoke to the dedicated worker with method thread-api/api-get-page-data and args ['logseq_db_OFF011DbTestNov19','off011-getpage'].
3. Inspect the returned blocks and compare with the same graph's CLI show tree.

**Expected Behavior:** A page-data request provides reachable content for both the top-level parent and nested child.

**Basis for Expected Behavior:** The API's fixed implementation first builds a nested tree. The child exists in the graph and is visible through the CLI tree control; a whole-page data response should not silently omit it.

**Actual Behavior:** The worker returned ok=true but its Transit page-data response listed only parent id 221 and no :block/children key or child id 222. The CLI show control displayed id 222 under id 221.

**Affected Workflow and User Impact:** A caller using getPageData to read an outline sees only top-level headings and loses the content in child blocks.

**Reproducibility:** Consistently reproducible

### BUG-020: Creating a page after its same-named tag resolves to the tag entity

**Verification Method:** local_runtime

**Environment and Preconditions:** Pinned Logseq 2.0.1 CLI, isolated DB graph OFF011DbTestNov19. No Jan 1st, 2024 page existed before creating the tag. A separate ordinary-name Foo/foo tag-first check used the same fixed CLI route, with a page-first Bar/bar control.

**Steps to Reproduce:**

1. Run upsert tag --name 'Jan 1st, 2024' and inspect the returned entity's tags and journal-day.
2. Run upsert page --page 'Jan 1st, 2024' and compare its returned id with the tag.
3. Compare an ordinary tag NormalTagControl and a date page Feb 2nd, 2024 created without a prior tag.
4. For the ordinary-name variant, create tag Foo, then upsert page foo and Foo; compare returned IDs and classification with a page-first Bar/bar control.

**Expected Behavior:** Creating a page after a same-named tag should produce a separate page identity. A date-named page should be a Journal entry rather than the existing Tag.

**Basis for Expected Behavior:** An ordinary tag has no journal-day, while the date page created without a prior tag is explicitly tagged Journal. A Tag entity and a Journal page serve different functions. In the ordinary-name control, creating Bar before tag bar produced separate Page and Tag entities.

**Actual Behavior:** The date tag id 223 had :block/journal-day 20240101 and Tag classification. A subsequent upsert page for that date returned the same id 223. Control NormalTagControl had no journal-day, and the separate Feb 2nd date page id 225 had Journal classification. The Foo tag-first variant returned existing Tag id 200 for both page upserts. In the reverse-order Bar control, Page id 201 and Tag id 202 coexisted.

**Affected Workflow and User Impact:** A tag-first name can occupy a requested page identity, affecting both ordinary page creation and date-based journal creation through this CLI route.

**Reproducibility:** Consistently reproducible

### BUG-021: CLI-added task and tag blocks have no references to their tags

**Verification Method:** local_runtime

**Environment and Preconditions:** Pinned Logseq 2.0.1 CLI in an isolated local DB graph OFF011TagRefs, owned by its CLI worker. Topic and Project A exist.

**Steps to Reproduce:**

1. Create a normal block containing Foo links to [[Project A]], a Task block Write brief with status todo, and a Topic-tagged block Tagged block.
2. Query each block's :block/tags, status and :block/refs in the same graph.

**Expected Behavior:** The task and tagged block retain references to their Task/Topic tags and related properties, just as the inline link retains its page reference.

**Basis for Expected Behavior:** The tag and status values are stored successfully, and the same graph's ordinary page-link control produces a :block/refs row.

**Actual Behavior:** Task id 197 and Topic-tagged block id 199 exited 0 and retained their tags, but neither had any :block/refs rows. Ordinary link block id 196 had its Project A ref.

**Affected Workflow and User Impact:** Queries and Linked References driven by :block/refs omit blocks that the CLI successfully tagged or made tasks.

**Reproducibility:** Consistently reproducible

### BUG-022: Date-only plugin input creates the prior journal in America/Chicago

**Verification Method:** local_runtime

**Environment and Preconditions:** The fixed 2.0.1 desktop app was running in a DB graph; the renderer time zone was overridden to America/Chicago.

**Steps to Reproduce:**

1. Call logseq.api.create_journal_page('2026-12-02') in the running renderer.
2. Call the same API with '2026-12-02T12:00:00' as the control.
3. Compare journalDay and title in returned page records.

**Expected Behavior:** Both inputs identify December 2, 2026 and should open that journal.

**Basis for Expected Behavior:** A date-only value names a calendar day; a local-noon timestamp on that day is the matched control.

**Actual Behavior:** The date-only call returned journalDay 20261201 (Dec 1st), while the local-noon control returned 20261202 (Dec 2nd).

**Affected Workflow and User Impact:** Plugins that supply a date-only string can create or open the preceding day's journal.

**Reproducibility:** Consistently reproducible

### BUG-023: Case-only page rename creates two pages with the same normalized name

**Verification Method:** local_runtime

**Environment and Preconditions:** The fixed 2.0.1 desktop DB graph contained separate ordinary pages Foo and Bar.

**Steps to Reproduce:**

1. Create pages Foo and Bar.
2. Call the supported renderer rename_page API with Bar's UUID to rename it to foo.
3. Query both page identities and the normalized name field.

**Expected Behavior:** Renaming Bar to a title that collides with Foo under the graph's case-insensitive lookup should be rejected or resolve to one page.

**Basis for Expected Behavior:** The graph's page lookup resolves names case-insensitively; two distinct page IDs with the same normalized name are ambiguous.

**Actual Behavior:** rename_page returned true. Distinct page IDs 198 and 199 remained, titled Foo and foo, both with name=foo; get_page('Foo') returned only ID 198.

**Affected Workflow and User Impact:** A renamed page can become unreachable or ambiguous through normal name lookup.

**Reproducibility:** Consistently reproducible

### BUG-024: Monthly repeat moves a March 1 scheduled task to March 29 in Berlin

**Verification Method:** local_runtime

**Environment and Preconditions:** The fixed 2.0.1 desktop DB graph ran with Europe/Berlin. A task had Scheduled March 1, 2026 00:00 and monthly repeat configured through the desktop UI.

**Steps to Reproduce:**

1. Create the task in the fixed DB graph; use the desktop UI to set repeat Month and Advance from scheduled.
2. Set Scheduled to March 1, 2026 at local midnight with the fixed CLI.
3. Complete it once with the fixed CLI and read the resulting Scheduled value from the running renderer.

**Expected Behavior:** The next occurrence of a monthly task scheduled for March 1 is April 1, 2026.

**Basis for Expected Behavior:** The calendar monthly interval and local date selected in the UI establish the expected day.

**Actual Behavior:** Scheduled advanced from local March 1 00:00 to local March 29 00:00, not April 1.

**Affected Workflow and User Impact:** Monthly planning in time zones east of UTC can move tasks to the wrong day.

**Reproducibility:** Consistently reproducible

### BUG-025: File-to-DB import loses a tag when a page property has the same name

**Verification Method:** local_runtime

**Environment and Preconditions:** Pinned Logseq 2.0.1 Linux desktop, commit e25a41abd746f21337df34fb6e9dadecc4b790f4. Prepare three file-based Markdown graphs, each with logseq/config.edn containing {} and pages/Research Paper.md. The collision page has tags:: [[research]], [[arxiv]], arxiv:: 0000.00000, and a normal child block. Controls omit either the arxiv property or the arxiv tag.

**Steps to Reproduce:**

1. Open Import existing notes > File to DB graph and choose the collision folder.
2. Leave Import all tags enabled and submit the default import settings.
3. Open All Pages and Research Paper; note the warning and arxiv entity.
4. Repeat in separate new graphs with the no-property and no-tag controls.

**Expected Behavior:** A tag and a page property with the same title both survive migration, as each does alone.

**Basis for Expected Behavior:** The two matched controls import successfully with the same graph structure and default options.

**Actual Behavior:** The collision graph showed an invalid-block warning. Research Paper and its arxiv property appeared, but the arxiv Tag entity was missing from All Pages. The tag-only control created arxiv as a Tag and the property-only control imported normally.

**Affected Workflow and User Impact:** Migrating a note graph can partially import pages while losing tag identity.

**Reproducibility:** Consistently reproducible

### BUG-026: Resized scanned-PDF area highlight reverts when the viewer is reopened

**Verification Method:** local_runtime

**Environment and Preconditions:** Pinned Logseq 2.0.1 Linux desktop, commit e25a41abd746f21337df34fb6e9dadecc4b790f4; scanned single-page PDF with a saved P1 area highlight and linked reference.

**Steps to Reproduce:**

1. Open the scanned PDF and verify the existing yellow P1 area.
2. Drag the right edge of the area to enlarge it; release and wait 15 seconds.
3. Close and reopen the PDF, then compare the same highlight bounds.

**Expected Behavior:** The saved highlight retains the enlarged width after reopening.

**Basis for Expected Behavior:** The fixed source attaches an interact.js resizable handler with an end callback that persists the new bounding box.

**Actual Behavior:** The yellow region visibly widened from about x203-377 to x203-457. Fifteen seconds later it remained wide in that viewer, but reopening restored the original x203-377 bounds.

**Affected Workflow and User Impact:** Area corrections are lost after leaving the PDF viewer.

**Reproducibility:** Consistently reproducible

### BUG-027: CLI repeat completion leaves a stale journal reference

**Verification Method:** local_runtime

**Environment and Preconditions:** The fixed desktop DB graph had a UI-configured monthly repeat task. After one completion, its Scheduled value was March 29 and a same-day journal existed. Re-saving the block content populated its March 29 reference.

**Steps to Reproduce:**

1. Inspect the task's March 29 Scheduled value and March 29 journal reference.
2. Complete the task again with fixed CLI upsert task --status done, then inspect Scheduled and resolved journal refs.
3. As a two-step control, create the April 29 journal page and then re-save the unchanged task content; inspect its resolved refs again.

**Expected Behavior:** After rescheduling, the task should not retain the prior scheduled journal reference; the later two-step control resolves the new date.

**Basis for Expected Behavior:** Scheduled changed to April 29 while the old March 29 ref persisted; after creating the April 29 journal and saving unchanged task content, the ref resolved to April 29. The control has two actions and does not isolate which action repaired the ref.

**Actual Behavior:** After completion Scheduled became April 29 2026 01:00 local, but its journal ref still pointed to March 29. The April 29 journal was then created; after a separate unchanged-content save, the ref pointed to April 29.

**Affected Workflow and User Impact:** Linked references and queries keyed to the scheduled journal show the task on the stale date immediately after completion; the later two-step control does not identify a single repair action.

**Reproducibility:** Consistently reproducible

### BUG-028: Today's scheduled list omits a task at local midnight in Berlin

**Verification Method:** local_runtime

**Environment and Preconditions:** The fixed desktop DB graph ran in Europe/Berlin on November 20, 2026. Two To Do tasks on a separate page were scheduled for that local day at 00:00 and 12:00.

**Steps to Reproduce:**

1. Create the midnight and noon To Do tasks on a separate page with the fixed CLI and set each Scheduled value for November 20, 2026.
2. Open today's November 20 journal in the real desktop UI.
3. Click Scheduled and Deadline to expand it, then read the actual rendered DOM and compare both task identities.

**Expected Behavior:** Both tasks scheduled for the local calendar day should appear in today's schedule list.

**Basis for Expected Behavior:** Both task properties render as Today, and the noon task provides a same-day control in the same list.

**Actual Behavior:** The expanded list contained only Noon schedule control. Midnight schedule probe was absent even though its Scheduled property was 1795129200000 and rendered Today.

**Affected Workflow and User Impact:** Tasks scheduled exactly at local midnight can be omitted from today's agenda.

**Reproducibility:** Consistently reproducible

### BUG-029: Switching a Tags Empty filter drops its selected value

**Verification Method:** local_runtime

**Environment and Preconditions:** The fixed desktop app's All Pages table had 14 pages, including six Journal-tagged pages and eight others. A Tags is Empty filter was added through the GUI.

**Steps to Reproduce:**

1. On All Pages add Filter > Tags > Is Empty.
2. Switch the operator from is to is not.
3. Inspect the value chip and result count; compare with a Journal value switched between is not and is.

**Expected Behavior:** The operator switch should retain Empty so the filter becomes Tags is not Empty.

**Basis for Expected Behavior:** The nonempty Journal control retained its value across an operator switch and changed the table count from eight to six.

**Actual Behavior:** The Empty chip changed to All when switching to is not, and the table returned all 14 pages. No crash was observed in this check.

**Affected Workflow and User Impact:** Changing the operator silently clears an Empty tag filter and shows unfiltered results.

**Reproducibility:** Consistently reproducible

### BUG-030: Invoking Embed YouTube timestamp without a player clears existing block text

- Environment and Preconditions:
  Logseq 2.0.1 at e25a41abd746f21337df34fb6e9dadecc4b790f4, installed build, Linux local desktop and isolated Demo DB graph. The page had no YouTube player.

- Steps to Reproduce:

  1. Open page OFF011 S 14039 with no YouTube player or video and focus a new block editor.
  2. Type Discussion notes from meeting /youtube.
  3. Click the sole filtered slash-menu item Embed YouTube timestamp and inspect the same live editor.

- Expected Behavior:
  Existing text should remain when no timestamp can be inserted.

- Basis for Expected Behavior:
  A command unavailable without a video should preserve unrelated existing text or explain that it cannot insert a timestamp. Clearing the entire input is not required to remove the slash trigger.

- Actual Behavior:
  The editor held 'Discussion notes from meeting /youtube' before the action and was empty afterwards; no alert text was present.

- Affected Workflow and User Impact:
  Previously entered meeting text disappears from the active editor.

- Reproducibility:
  Consistently reproducible

### BUG-031: A CLI sync-status query replaces the open desktop worker sync configuration

- Environment and Preconditions:
  Logseq 2.0.1 at e25a41abd746f21337df34fb6e9dadecc4b790f4, installed build, Linux local desktop and isolated Demo DB graph. The worker was owned by Electron, revision e25a41a, with the recorded pre-action sync configuration.

- Steps to Reproduce:

  1. Use the running fixed desktop Demo worker whose sync config has enabled? true and the api.logseq.io endpoints.
  2. ```text
     Create UTF-8 s-full-1547-cli.edn in a writable working directory with the complete flat EDN map (no wrapping :sync key):
     {:ws-url "wss://example.invalid/sync/%s" :http-base "https://example.invalid"}

     ```
  3. From that working directory run the bundled fixed CLI: sync status --graph Demo --config s-full-1547-cli.edn.
  4. Inspect the same desktop worker configuration after the CLI returns.

- Expected Behavior:
  The status command should preserve the existing desktop worker sync configuration.

- Basis for Expected Behavior:
  A status query should observe the running worker without replacing its configuration. The observed change crosses from the querying CLI configuration into the already open desktop worker.

- Actual Behavior:
  The CLI returned exit 0 and status ok with ws-state stopped. The worker then contained wss://example.invalid/sync/%s and https://example.invalid and no enabled? key, replacing its prior enabled api.logseq.io configuration.

- Affected Workflow and User Impact:
  The query changes the active worker configuration and removes its enabled flag. No account, remote transfer, reconnection or synchronization failure was exercised.

- Reproducibility:
  Consistently reproducible

### BUG-032: A text row matches both contains and does-not-contain for the same input

- Environment and Preconditions:
  Logseq 2.0.1 at e25a41abd746f21337df34fb6e9dadecc4b790f4, installed build, Linux local desktop and isolated Demo DB graph. One tag-table row has Text value Apple; fixed CLI establishes fixture identity.

- Steps to Reproduce:

  1. Prepare the fixed-CLI fixture tag OFF011 Filter Topic and Text property OFF011 Filter Note; block 231 has the value Apple.
  2. In the real tag table, add the Text property column and filter text contains apple.
  3. Change only the operator to text not contains, retaining apple.
  4. Then change only the input to Apple and inspect the same row.

- Expected Behavior:
  The same row should not satisfy both contains apple and its negative under one matching rule.

- Basis for Expected Behavior:
  For the same property and text, the negative contains operator should complement the positive operator with the same case rule. The same identified row in both result sets directly exposes the inconsistency.

- Actual Behavior:
  Block 231 was visible for contains apple and also visible for not contains apple. It disappeared for not contains Apple.

- Affected Workflow and User Impact:
  The exclusion filter includes a row that the matching positive filter identifies as containing the text, so these filters cannot reliably separate the tested value.

- Reproducibility:
  Consistently reproducible

### BUG-033: Creating a case-variant property beside a same-named tag splits one label into two properties

- Environment and Preconditions:
  Logseq 2.0.1 at e25a41abd746f21337df34fb6e9dadecc4b790f4, installed build, Linux local desktop and isolated Demo DB graph. Target Tag id 234, initial Property id 238, blocks A/B ids 236/237, and no-tag control Property id 242.

- Steps to Reproduce:

  1. Using the fixed CLI, create Tag S1351Probe, Text Property S1351Probe, and block A with property value first; also create block B.
  2. On block B, open the actual GUI property picker, select + New option: s1351probe, choose Text, and save second.
  3. Query the running graph property identities and the property referenced by block B.
  4. Repeat the recorded no-tag control using S1351Control and the same lowercase picker entry.

- Expected Behavior:
  The second case-variant selection should use the existing property, as the no-tag control does.

- Basis for Expected Behavior:
  Case variants offered by the picker should resolve consistently to the existing property. The no-tag control reuses one property; a same-title tag should not silently split the user property into indistinguishable labels.

- Actual Behavior:
  The target graph contained properties 238 and 240, both titled S1351Probe, with distinct user.property idents; block B held its value on property 240. In the no-tag control only property 242 existed and both blocks referenced it.

- Affected Workflow and User Impact:
  Values entered under the same displayed property title are stored against different property identities, fragmenting that field. Aggregation or export consequences were not executed.

- Reproducibility:
  Consistently reproducible

### BUG-034: Text export omits nested content of a property value with all levels included

- Environment and Preconditions:
  Logseq 2.0.1 at e25a41abd746f21337df34fb6e9dadecc4b790f4, installed build, Linux local desktop and isolated Demo DB graph. Owner id 196, property value 195, descendants 197/198, ordinary child 199, control root 200.

- Steps to Reproduce:

  1. ```text
     In a writable working directory, create s-full-1390.edn as UTF-8 with the following complete contents, then import it into Demo through the bundled fixed CLI using the recorded EDN import command:
     {:pages-and-blocks
      [{:page {:block/title "OFF011 S1390 Transfer"}
        :blocks
        [{:block/title "OFF011 S1390 owner"
          :build/properties
          {:user.property/S1390Note
           {:build/property-value :block
            :block/title "OFF011 S1390 property value"
            :build/children
            [{:block/title "OFF011 S1390 value child"
              :build/children [{:block/title "OFF011 S1390 value grandchild"}]}]}}
          :build/children [{:block/title "OFF011 S1390 ordinary child"}]}
         {:block/title "OFF011 S1390 control"}]}]
      :properties
      {:user.property/S1390Note
       {:db/cardinality :db.cardinality/one
        :logseq.property/type :default
        :block/title "OFF011 S1390 Note"}}
      :logseq.db.sqlite.export/export-type :selected-nodes}

     ```
  2. Open OFF011 S1390 Transfer in the real desktop and select the owner and control root blocks.
  3. Open Copy / Export as with properties and all levels included, choose Text and Save to file.
  4. Export the same selected nodes as EDN and compare the actual saved files.

- Expected Behavior:
  The selected Text export should retain both property-value descendants when all levels are included.

- Basis for Expected Behavior:
  With properties and all levels included, nested textual content of the selected property value should not silently disappear. The same-selection EDN output proves the children are present in the source graph.

- Actual Behavior:
  The saved Text file includes the owner, property value, ordinary child and control root but omits OFF011 S1390 value child and OFF011 S1390 value grandchild. The same-selection EDN contains both under the property value.

- Affected Workflow and User Impact:
  Sharing or transferring this selected content through Text export drops two nested text blocks.

- Reproducibility:
  Consistently reproducible
