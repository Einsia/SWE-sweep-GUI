# Bug QA Report

## Basic Information

- Software Under Test: JabRef
- Software Version: Observed JabRef v100.0.0, pinned build commit 177f0db5cba9bb280b156124b8723c769e09f690
- Shared Test Environment: Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic x86_64, GNOME on Xorg at 1920 x 1080, en_US.UTF-8; bundled Corretto OpenJDK 25.0.1 and JavaFX 27. Guest timezone Asia/Hong_Kong. All findings identify the executed desktop, CLI, or supported-interface scope in their preconditions and steps.

## Bug List

### BUG-001: Failed custom-layout export truncates an existing destination file

- Environment and Preconditions:
  In the JabRef desktop GUI, open article-only.bib, containing the article title Article Control. Configure the custom export format Preservation test with extension txt and layout path /home/qa/work/custom.layout. Put the 32-byte text 'ORIGINAL CONTENT - MUST SURVIVE' plus a newline in /home/qa/work/existing.txt.

- Steps to Reproduce:
  1. With custom.layout present and containing a single backslash-title directive, choose File > Export > Export all entries, select Preservation test, and save layout-valid-control.txt. Observe the successful output 'Article Control' plus newline.
  2. Move custom.layout to moved.layout, leaving the configured layout path missing.
  3. Export again with Preservation test to the already existing existing.txt and confirm Replace in the desktop file chooser. Inspect the error dialog and destination bytes.

- Expected Behavior:
  The missing-layout error should leave the pre-existing destination content byte-for-byte unchanged.

- Basis for Expected Behavior:
  A failed export has no completed replacement content; preserving the previous destination is the applicable file-preservation expectation. The same configured format produced valid output while its layout existed.

- Actual Behavior:
  JabRef displayed 'Could not save file' and logged 'java.io.IOException: Cannot find layout file: /home/qa/work/custom.layout'. After Replace, existing.txt was empty (0 bytes, SHA256 e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855), versus 32 bytes before (SHA256 c138d6f5d57f9a1f720011bb6909193ff44d332fd8e81c4f97ecb7064013d255).

- Affected Workflow and User Impact:
  A failed custom export can erase the existing destination file's contents after the user confirms replacement.

- Reproducibility:
  Consistently reproducible

### BUG-002: Attachment tooltip keeps the old path after GUI move and rename

- Environment and Preconditions:
  In a writable disposable JabRef library, select the control2024 article. The local file /home/qa/work/attachment-original.txt exists and contains the attachment fixture text.

- Steps to Reproduce:
  1. In Main > Files and links, add attachment-original.txt and hover over its link; the tooltip initially shows the original file path.
  2. Right-click the link and choose Move file to directory and rename file > Next to library file.
  3. Hover over the resulting link and save the library; compare the tooltip with the saved file field and the actual moved file.

- Expected Behavior:
  After the move, the tooltip should describe the attachment's current filename and location.

- Basis for Expected Behavior:
  The tooltip presents the linked file location to the user; after a completed GUI move, that location should match the link and saved library state.

- Actual Behavior:
  The link and saved BibTeX file field changed to control2024 - Article Control.txt next to the library. The renamed file matched the fixture SHA256, but the hover tooltip still showed /home/qa/work/attachment-original.txt.

- Affected Workflow and User Impact:
  A user inspecting the attachment sees an obsolete location and can be misled about where the moved file resides.

- Reproducibility:
  Consistently reproducible

### BUG-003: Literal brace in .gitignore prevents unlinked-file search results

- Environment and Preconditions:
  The fixed JabRef v100.0.0 desktop opens unlinked-case.bib in /home/qa/work/unlinked-case. That directory contains the delivered paper.pdf and notes{draft.pdf, neither initially linked to the single entry. The target .gitignore contains exactly notes{draft.pdf followed by a newline. Preview is not used.

- Steps to Reproduce:
  1. With the target .gitignore, choose Lookup > Search for unlinked local files, set Directory to /home/qa/work/unlinked-case and File type to Any file (*.*), then click Next. Inspect Select files to import and the application log.
  2. Replace .gitignore with the delivered # control line, reopen the same library after the intervening restart, and repeat the same search with the same directory and file type. Inspect Import results.

- Expected Behavior:
  A literal unmatched brace in a .gitignore filename pattern must not invalidate the pattern; at least unrelated paper.pdf should remain discoverable.

- Basis for Expected Behavior:
  The gitignore pattern rules treat braces as ordinary filename characters; the literal notes{draft.pdf line cannot match paper.pdf. A bad one-file pattern must not abort discovery of unrelated files.

- Actual Behavior:
  The target Select files to import page was empty. The target log records PatternSyntaxException: Missing } near index 14 for notes{draft.pdf in GitIgnoreFileFilter and UnlinkedFilesCrawler. With # control, the same search reached Import results: 2 successful, 0 failed, explicitly listing paper.pdf and notes{draft.pdf.

- Affected Workflow and User Impact:
  The malformed interpretation of the literal filename pattern blocks discovery of unrelated unlinked files in that directory.

- Reproducibility:
  Consistently reproducible

### BUG-004: Hayagriva YAML export stops at a performance entry and leaves partial output

- Environment and Preconditions:
  Open candidates.bib in the desktop GUI. Five ordinary article entries precede an @performance record, stage2024, and another article follows it. Use a writable output directory.

- Steps to Reproduce:
  1. Choose File > Export > Export all entries, select Hayagriva YAML, and save hayagriva-target.yaml.
  2. Inspect the GUI result, application log and saved YAML.
  3. Open article-only.bib and export it to hayagriva-control.yaml with the same format as a control.

- Expected Behavior:
  The whole-library export should either include the later ordinary Article or fail without leaving a truncated destination file as an export artifact.

- Basis for Expected Behavior:
  File > Export > Export all entries is a whole-library operation. The same Hayagriva YAML exporter successfully wrote an ordinary Article control. The target visibly reported a save error and left a partial file that omitted the later ordinary Article.

- Actual Behavior:
  The GUI displayed 'Could not save file.' The log recorded IllegalArgumentException: No enum constant org.jabref.model.entry.types.StandardEntryType.Performance. The 513-byte target YAML contained the five preceding articles but omitted stage2024 and the later html_entities article. The article-only control exported a 95-byte YAML with type: article.

- Affected Workflow and User Impact:
  A library containing a performance entry cannot be completely exported to Hayagriva YAML; the saved partial file omits that entry and subsequent records.

- Reproducibility:
  Consistently reproducible

### BUG-005: HTMLParagraphs converts a literal dollar sign into an exception and drops a backslash

- Environment and Preconditions:
  HTML paragraph formatter is called through the published jablib.jar supported interface; input is a price line followed by a blank line and Next, or a Windows-style path.

- Steps to Reproduce:
  1. Compile Probe.java against the installed jablib.jar and run it with the distribution jars on the classpath.
  2. Call HTMLParagraphs.format on `Price is $5\n\nNext` and `Path C:\docs\n\nNext`; call the same formatter on `Plain text\n\nNext` as a control.

- Expected Behavior:
  Two paragraphs should be returned, preserving `$5` and the literal backslash.

- Basis for Expected Behavior:
  Literal text should survive paragraph formatting; PR #17779 documents the HTMLParagraphs contract and the baseline control shows ordinary text can be converted.

- Actual Behavior:
  The dollar input threw `IndexOutOfBoundsException: No group 5`; the path output became `Path C:docs`, losing its backslash. Plain text produced two paragraphs.

- Affected Workflow and User Impact:
  HTML paragraph output cannot reliably represent prices or literal file paths; the tested formatting call fails or changes content.

- Reproducibility:
  Consistently reproducible

### BUG-006: IfPlural treats one braced organization as multiple editors

- Environment and Preconditions:
  The published IfPlural formatter is configured with `Eds.,Ed.`. A braced organization includes an internal `and` but names only one editor.

- Steps to Reproduce:
  1. Compile and run Probe.java against the installed jablib.jar.
  2. Call IfPlural.format on `{Research and Development Institute}`, then on that organization followed by ` and Jane Doe`, and on `Jane Doe` as the singular control.

- Expected Behavior:
  The single braced organization and Jane Doe alone should return `Ed.`; the two-editor input should return `Eds.`.

- Basis for Expected Behavior:
  BibTeX braces group an organization name, so its internal `and` does not separate editors; PR #17781 states the singular/plural rule.

- Actual Behavior:
  The single organization returned `Eds.`. The two-editor input also returned `Eds.`, while Jane Doe alone returned `Ed.`.

- Affected Workflow and User Impact:
  Bibliography layouts using this formatter label a single organizational editor as plural.

- Reproducibility:
  Consistently reproducible

### BUG-007: DOI parser encodes tracking query into the DOI target

- Environment and Preconditions:
  The published DOI.parse interface receives a doi.org URL containing a tracking query; a query-free URL for the same article is the control.

- Steps to Reproduce:
  1. Compile and run Probe.java against the installed jablib.jar.
  2. Call DOI.parse on `https://doi.org/10.1371/journal.pone.0000308?utm_source=newsletter` and inspect getURIAsASCIIString; repeat with the query-free URL.

- Expected Behavior:
  Both inputs should resolve to `https://doi.org/10.1371/journal.pone.0000308`, with the tracking query excluded from the identifier.

- Basis for Expected Behavior:
  The query is URL metadata rather than part of the DOI path; PR #17713 describes Copy DOI URL and DOI.parse behavior for doi.org links.

- Actual Behavior:
  The query-bearing input returned `https://doi.org/10.1371/journal.pone.0000308%3Futm_source=newsletter`; the query-free control returned the clean article URL.

- Affected Workflow and User Impact:
  A DOI copied or opened through this parser can point to an encoded, wrong identifier rather than the article.

- Reproducibility:
  Consistently reproducible

### BUG-008: XMLChars emits invalid surrogate character references for emoji and math symbols

- Environment and Preconditions:
  The installed XMLChars formatter is used with supplementary Unicode `😀` and `𝛼`; a BMP text containing `&` is the control.

- Steps to Reproduce:
  1. Compile and run Probe.java against the installed jablib.jar.
  2. Format `Smile 😀 and alpha 𝛼 and é` and parse it inside an XML root using Java DocumentBuilder; repeat with `Plain A & B`.

- Expected Behavior:
  The formatted string should contain valid XML character references and parse back to the original Unicode text.

- Basis for Expected Behavior:
  XML 1.0 character references identify Unicode scalar values, not isolated UTF-16 surrogates; PR #17765 identifies the DocBook export case.

- Actual Behavior:
  The supplementary text became `&#55357;&#56832;` and `&#55349;&#57084;`; DocumentBuilder rejected `&#55357` as an invalid XML character. The BMP control parsed as `Plain A & B`.

- Affected Workflow and User Impact:
  DocBook output containing emoji or supplementary math characters is unreadable by XML consumers.

- Reproducibility:
  Consistently reproducible

### BUG-009: RTFChars throws when a LaTeX emphasis command reaches field end

- Environment and Preconditions:
  The published RTFChars formatter receives the exact title text `\em Hello`; ordinary `Plain Hello` is a control.

- Steps to Reproduce:
  1. Compile and run Probe.java against the installed jablib.jar.
  2. Call RTFChars.format on `\em Hello`; then call it on `Plain Hello`.

- Expected Behavior:
  The formatter should produce RTF content for the title without an exception.

- Basis for Expected Behavior:
  A valid LaTeX emphasis command ending the field must remain exportable; PR #17766 supplies this exact Harvard RTF regression input.

- Actual Behavior:
  The target call threw `StringIndexOutOfBoundsException: Index 9 out of bounds for length 9`; the plain-text control returned `Plain Hello`.

- Affected Workflow and User Impact:
  An RTF export that formats this title cannot complete the corresponding text conversion.

- Reproducibility:
  Consistently reproducible

### BUG-010: BST add.period$ crashes on a title containing a LaTeX math dollar

- Environment and Preconditions:
  The published JabRef BstVM renders an Article with title `Formula $\alpha$` through a minimal .bst style applying `title add.period$`; title `Formula alpha` is the control.

- Steps to Reproduce:
  1. Compile and run BstProbe.java against the installed jablib.jar.
  2. Render the math-dollar title using the embedded .bst style, then render the plain title through the same style.

- Expected Behavior:
  Both titles should render with a trailing period while retaining the literal math text.

- Basis for Expected Behavior:
  PR #17596 documents the add.period$ requirement for LaTeX math and the regex replacement failure; a dollar in BibTeX title content is ordinary data, not a regex group reference.

- Actual Behavior:
  The math-dollar title threw `IllegalArgumentException: Illegal group reference: group index is missing`; the plain-title control returned `Formula alpha.`.

- Affected Workflow and User Impact:
  BST preview or citation export using add.period$ can fail on titles containing dollar-delimited LaTeX math.

- Reproducibility:
  Consistently reproducible

### BUG-011: Short JabRef window cuts off side pane actions without scrolling

- Environment and Preconditions:
  The fixed JabRef v100.0.0 GUI is on a 1920 x 1080 Xorg desktop with the Web search, Groups and OpenOffice/LibreOffice panels enabled. One short-window configuration uses Web search, Groups, OpenOffice/LibreOffice order; the tooltip.bib configuration uses the reverse panel order. Both 900 x 420 windows are fully contained within the desktop.

- Steps to Reproduce:
  1. With all three side panels open, resize the actual JabRef window to 900 x 420 and verify its 400,150 to 1300,607 outer bounds are inside the 1920 x 1080 display.
  2. Inspect the side pane, then move the pointer over it and scroll downward twelve wheel steps; inspect the lower actions again.
  3. With the reverse panel order, capture tooltip.bib and the approximately 615 px side pane maximized, resize to 900 x 420, then send twelve wheel-down events over the side pane. Compare the visibility of the upper controls in that pane order.

- Expected Behavior:
  The side pane should allow its lower controls to be reached on a short desktop, for example by vertical scrolling.

- Basis for Expected Behavior:
  The View menu exposes these panels and their controls as actions. The maximized tooltip.bib view shows the side-pane controls before resizing. In both short-window pane orders, controls are clipped and twelve wheel-down events fail to recover them.

- Actual Behavior:
  In the fully visible 900 x 420 window with Web search, Groups, OpenOffice/LibreOffice pane order, lower Settings was absent; twelve downward wheel steps did not change the pane position. With tooltip.bib and OpenOffice/LibreOffice first, a maximized view showed its header and upper controls; after resizing to a fully contained 900 x 420 window, the upper controls were cut off while Settings remained visible, and twelve wheel-down events did not restore the controls. The specific clipped controls depend on pane order.

- Affected Workflow and User Impact:
  Users who keep JabRef in a short but fully visible window cannot reach the lower side pane actions through its visible pane.

- Reproducibility:
  Consistently reproducible

### BUG-012: Scopus field search changes meaning under Turkish and Azerbaijani locales

- Environment and Preconditions:
  JabRef v100.0.0 fixed jablib.jar; call ScopusQueryTransformer with a TITLE or AFFILIATION field query under en, tr, and az default locales.

- Steps to Reproduce:
  1. Compile LocaleProbe.java with the installed JabRef library JARs on the verification VM.
  2. For each locale en, tr, and az, create a SearchQueryNode for TITLE(machine) and AFFILIATION(university), then call ScopusQueryTransformer.transformSearchQuery.

- Expected Behavior:
  The same field query should produce the same Scopus field qualifiers regardless of the machine default locale.

- Basis for Expected Behavior:
  Scopus field names are protocol tokens, not natural-language words; PR #17732 explicitly fixes locale-independent fetcher matching.

- Actual Behavior:
  With en the calls returned TITLE(machine) and AFFIL(university). With tr and az they returned tıtle:machine and affılıatıon:university, containing dotless ı and losing the recognized qualifiers.

- Affected Workflow and User Impact:
  Scopus searches on Turkish or Azerbaijani systems can send wrong query syntax and miss matching publications.

- Reproducibility:
  Consistently reproducible

### BUG-013: Citation-key short title treats “as” as a meaningful word

- Environment and Preconditions:
  JabRef v100.0.0 fixed jablib.jar; use the published Word.isSmallerWord and ShortTitleFormatter classes with a title containing “as”.

- Steps to Reproduce:
  1. Compile and run FieldProbe.java against the installed jablib.jar on the verification VM.
  2. Call Word.isSmallerWord("as") and Word.isSmallerWord("and"); format "Economic Systems as Networks" and the “and” control with ShortTitleFormatter.

- Expected Behavior:
  The function word “as” should be ignored like “and” when choosing significant words for the short-title citation-key component.

- Basis for Expected Behavior:
  PR #17751 describes the [shorttitle:lower] citation-key pattern and expects “as” to be ignored for “Economic Systems as Networks”.

- Actual Behavior:
  Word.isSmallerWord("as") returned false while the “and” control returned true. The short-title formatter returned “Economic Systems as”, placing “as” in the limited short title and dropping “Networks”; the “and” control returned “Economic Systems Networks”.

- Affected Workflow and User Impact:
  Citation keys built from short titles can include an insignificant “as” and omit a meaningful final title word.

- Reproducibility:
  Consistently reproducible

### BUG-014: BibEntry.trimLeft removes trailing spaces from parsed entry text

- Environment and Preconditions:
  JabRef v100.0.0 fixed jablib.jar; a BibEntry parsed serialization has two leading and two trailing spaces.

- Steps to Reproduce:
  1. Compile and run FieldProbe.java against the installed jablib.jar on the verification VM.
  2. Set a BibEntry parsed serialization to two spaces, “Leading and trailing”, and two spaces; call trimLeft and print spaces as middle dots.
  3. Repeat with leading-only padding and no-padding controls.

- Expected Behavior:
  trimLeft should remove only leading whitespace and preserve trailing whitespace in the parsed entry text.

- Basis for Expected Behavior:
  The method name specifies left-side trimming; PR #17159 changes it to stripLeading and updates its trailing-whitespace tests.

- Actual Behavior:
  The target printed parsed=Leading·and·trailing with no trailing dots, so the two trailing spaces were removed as well. Leading-only padding was removed and no-padding text stayed unchanged.

- Affected Workflow and User Impact:
  Formatting cleanup of an entry can silently discard trailing whitespace in its stored parsed serialization.

- Reproducibility:
  Consistently reproducible

### BUG-015: Duplicate detection misses the same chapter across compatible entry types

- Environment and Preconditions:
  The fixed JabRef v100.0.0 jablib.jar is loaded. Two entries represent the same chapter, with identical author, title, booktitle, year and pages; one is InProceedings and the other InCollection.

- Steps to Reproduce:
  1. Compile and run DuplicateProbe.java against the installed JabRef libraries on the owned verification VM.
  2. Call DuplicateCheck.isDuplicate for the matching pair in both argument orders using BibTeX mode.
  3. Compare with two matching InProceedings entries and with a different-title InCollection control.

- Expected Behavior:
  The matching InProceedings and InCollection entries should be recognized as possible duplicates in either order; entries with different titles should remain separate.

- Basis for Expected Behavior:
  Both entries describe the same publication; PR #17442 explicitly defines compatible InProceedings/InCollection duplicate matching in both orders.

- Actual Behavior:
  Both cross-type calls returned false. The same-type matching control returned true, and the different-title control returned false.

- Affected Workflow and User Impact:
  A library containing the same chapter under compatible BibTeX types can retain duplicates after a duplicate scan.

- Reproducibility:
  Consistently reproducible

### BUG-016: ArXiv title matching changes under Turkish and Azerbaijani locales

- Environment and Preconditions:
  The fixed JabRef v100.0.0 jablib.jar is loaded. ArXivFetcher's actual fallback-title normalizer is invoked with INFINITE THEOREM and infinite theorem under en, tr, and az default locales.

- Steps to Reproduce:
  1. Compile ArxivLocaleProbe.java against the installed JabRef libraries on the owned verification VM.
  2. Call ArXivFetcher.ArXiv.normalizeForTitleMatching for both titles under each default locale, then compare the two returned strings.

- Expected Behavior:
  Case-equivalent English titles should normalize identically in all three locales so an ArXiv fallback title comparison is locale independent.

- Basis for Expected Behavior:
  In the pinned ArXivFetcher.java, performSearchPaged enters fallback when the initial result is empty (lines 675-687). The TITLE fallback compares requestedTitle and API-returned title after the same normalizer (lines 702-722); that normalizer calls default-locale toLowerCase (lines 741-745). The real fixed-jar normalizer check under en, tr and az demonstrates a case-equivalent mismatch. See https://github.com/JabRef/jabref/blob/177f0db5cba9bb280b156124b8723c769e09f690/jablib/src/main/java/org/jabref/logic/importer/fetcher/ArXivFetcher.java.

- Actual Behavior:
  Under en, both inputs normalized to infinite theorem and matched. Under tr and az, uppercase INFINITE normalized to ınfınıte theorem (dotless ı) while lowercase infinite remained infinite theorem, so each comparison returned false.

- Affected Workflow and User Impact:
  ArXiv fallback title matching can reject an otherwise case-equivalent result in Turkish or Azerbaijani locale; no live network search was executed in this check.

- Reproducibility:
  Consistently reproducible

### BUG-017: BibTeX source highlighting shifts after an emoji

- Environment and Preconditions:
  The fixed JabRef v100.0.0 desktop opens emoji-highlight.bib, whose citation key and title each contain a supplementary Unicode emoji. The entry editor BibTeX source tab is visible.

- Steps to Reproduce:
  1. Open emoji-highlight.bib, select its Article, and open the BibTeX source tab.
  2. Inspect the color boundary around author and subsequent field names after the emoji in the citation key.
  3. Copy the source through the GUI and inspect the text/html clipboard spans; compare with the no-emoji alpha2026 source.

- Expected Behavior:
  Each BibTeX field name after an emoji should be highlighted completely, with the color ending at the true field-name boundary.

- Basis for Expected Behavior:
  The Source tab uses syntax colors to distinguish field names. PR #17839 defines complete field-name highlighting after supplementary Unicode characters as the intended behavior.

- Actual Behavior:
  The visible Source tab shows the orange field-name color ending early after the emoji. In the GUI clipboard HTML, autho is colored as a field name while its final r is uncolored; journa/l, titl/e, and later names show the same shifted boundary. The no-emoji alpha2026 copy colors each complete field name.

- Affected Workflow and User Impact:
  Field names and adjacent characters receive misleading syntax colors in an entry containing emoji, making BibTeX source editing harder to scan.

- Reproducibility:
  Consistently reproducible

### BUG-018: Switching library tabs resets each library’s selected group to All entries

- Environment and Preconditions:
  On the fixed JabRef v100.0.0 desktop, open delivered group-switch-alpha.bib and group-switch-beta.bib in separate tabs. Each contains one Article and one static group (alpha or beta) containing its entry. The Web search and Groups side panels are open.

- Steps to Reproduce:
  1. Select the alpha group in the first library and verify its row is highlighted and its entry is shown.
  2. Switch to the beta library, select the beta group, and verify its highlight and entry.
  3. Return to the alpha tab, then the beta tab, without clicking a group. Compare the group selection in each tab with its saved selection before switching.

- Expected Behavior:
  Each library should restore its own selected group when its tab becomes active again.

- Basis for Expected Behavior:
  The Groups panel maintains a selection for the active library; changing tabs does not change the group definition or user selection. PR #17569 documents the per-library selection behavior, and the fixed GUI shows the group remains present after switching.

- Actual Behavior:
  Both groups were selected before switching. Returning to alpha highlighted All entries rather than alpha; returning to beta highlighted All entries rather than beta. The group rows and their entries remained present.

- Affected Workflow and User Impact:
  A user switching between libraries loses the active group filter and must repeatedly reselect the intended group before continuing group-scoped work.

- Reproducibility:
  Consistently reproducible

### BUG-019: OCR action remains enabled for a linked PDF that is missing

- Environment and Preconditions:
  In the fixed JabRef v100.0.0 GUI, open delivered ocr-control.bib. Its missing2026 entry links missing-ocr.pdf, absent beside the library; valid2026 links delivered valid-ocr.pdf, present beside the library. The OCRmyPDF executable is unavailable on this guest; OCR completion is outside this check.

- Steps to Reproduce:
  1. Select missing2026, open Main > Files and links, and right-click missing-ocr.pdf. Compare the enabled states of Open file(s) and Perform OCR and embed text into a new PDF file.
  2. Click Perform OCR on the missing link and record the immediate result.
  3. Select valid2026, right-click valid-ocr.pdf, and click the same Perform OCR action. Record how far the operation proceeds.

- Expected Behavior:
  The OCR context action should be unavailable for a linked file that does not exist, as the adjacent Open file(s) action already is.

- Basis for Expected Behavior:
  OCR requires an input file. In the pinned GUI the adjacent Open file(s) action is disabled for the same absent path, and clicking OCR produces an immediate file-not-found error. The same OCR action on a present file proceeds to the OCR engine check.

- Actual Behavior:
  For the absent file, Open file(s) was disabled but Perform OCR was enabled; clicking OCR displayed Error Occurred: Could not find a file to OCR. For the existing PDF, Open file(s) and OCR were enabled; clicking OCR passed the file-presence stage and then displayed OCR failed: OCRmyPDF is not available at: ocrmypdf.

- Affected Workflow and User Impact:
  Users are invited to start an OCR operation that immediately fails because its input is absent.

- Reproducibility:
  Consistently reproducible

### BUG-020: Open terminal here starts in home instead of a library directory containing spaces

- Environment and Preconditions:
  On the fixed JabRef desktop, open space library.bib from /home/qa/work/library with spaces. Enable the custom terminal preference /usr/bin/gnome-terminal --working-directory='%DIR'. GNOME Terminal 3.44 is installed.

- Steps to Reproduce:
  1. Save the custom terminal preference, then choose Library > Open terminal here in JabRef.
  2. In the terminal JabRef opened, run pwd and record the directory.
  3. As a control in the same desktop session, directly run /usr/bin/gnome-terminal --working-directory='/home/qa/work/library with spaces' and run pwd in that new terminal.

- Expected Behavior:
  The terminal opened by Open terminal here should start in /home/qa/work/library with spaces, the current library directory.

- Basis for Expected Behavior:
  The pinned Library > Open terminal here command promises the library location; the configured --working-directory option is supported by GNOME Terminal and succeeds in the same session when invoked directly.

- Actual Behavior:
  JabRef opened a terminal, but its pwd was /home/qa. The directly invoked control terminal returned /home/qa/work/library with spaces. JabRef also displayed the command it attempted to execute with the quoted directory argument.

- Affected Workflow and User Impact:
  Commands entered to operate on files beside the library run from the home directory and can use or write the wrong files.

- Reproducibility:
  Consistently reproducible

### BUG-021: Converting an explicit group leaves an assignment that later joins an unrelated new group

- Environment and Preconditions:
  The 2026-11-18 fixed JabRef GUI conversion created explicit group 1 for control2024, then edited it into keyword group 2 searching the groups field and chose Assign. The saved redo fixture defines only group 2 but leaves groups = {1, 2}. The current fixed GUI opens that exact fixture as group-stale.bib. The paired control file differs only in the entry field groups = {2}.

- Steps to Reproduce:
  1. Inspect the original GUI conversion screenshots and the saved group-redo.bib: group 1 was replaced by keyword group 2; the entry retained groups = {1, 2}.
  2. Open the unchanged saved redo fixture as group-stale.bib in the fixed JabRef desktop. Without selecting or assigning an entry, click Add group, leave Explicit selection enabled, name the new group 1 and confirm.
  3. Select the newly created group 1 and inspect its member count and table.
  4. Open group-control.bib, which differs only by removing the obsolete 1 token. Repeat the identical Add group 1 action and inspect its count and table.

- Expected Behavior:
  After replacing explicit group 1 with keyword group 2, the old 1 assignment should be removed. Creating a new unrelated explicit group 1 later without assigning entries should leave it empty.

- Basis for Expected Behavior:
  The GUI edit replaced the original group definition and the Assign action added the replacement group 2. The currently visible group list contains no group 1 before the new one is added; group membership should follow current definitions and deliberate assignments. The same-action control with only the obsolete token removed yields the expected empty group.

- Actual Behavior:
  The target new group 1 immediately showed one member, control2024, even though no entry was assigned to it. The control new group 1 showed zero members and No content in table. The saved redo library had no group 1 before the new group was created.

- Affected Workflow and User Impact:
  A later group reusing the old name unexpectedly includes records from the former group, corrupting group-based navigation and selection.

- Reproducibility:
  Consistently reproducible

### BUG-022: Kill-line shortcut deletes following lines in a multiline editor

- Environment and Preconditions:
  In the fixed JabRef v100.0.0 published GUI module on Ubuntu Xorg, run KeyLineProbe.java in a shown JavaFX Stage. The target TextArea contains 'First line\nSecond line\nThird line' and has caret index 17 within the second line. The actual JabRef shortcut repository maps Ctrl+K to EDITOR_KILL_LINE for this check.

- Steps to Reproduce:
  1. Compile and run the delivered KeyLineProbe.java against the installed fixed jabgui module and JavaFX jars.
  2. Confirm focus=true and mapped=Optional[EDITOR_KILL_LINE] for the Ctrl+K event, then inspect the three-line TextArea before and after the actual TextInputKeyBindings.call handler.
  3. Inspect the same action in the focused single-line TextField control.

- Expected Behavior:
  The action labelled 'Remove line after caret' should delete the rest of the current second line, preserving the newline and third line. The single-line control should delete its remaining text.

- Basis for Expected Behavior:
  The pinned KeyBinding.java defines EDITOR_KILL_LINE as 'Remove line after caret'. The fixed TextInputKeyBindings.java is the actual handler. The same mapped action in a one-line TextField confirms that dispatch and removal work; the PR's later fix is only the candidate source.

- Actual Behavior:
  The target changed from 'First line\nSecond line\nThird line' to 'First line\nSecond', losing the entire third line. Both events were consumed. The single-line control changed from 'First line Second line Third line' to 'First line Second', as expected for a field with only one line.

- Affected Workflow and User Impact:
  A configured editor shortcut can erase later abstract or comment lines when the user intends to remove only the current line's suffix.

- Reproducibility:
  Consistently reproducible

### BUG-023: A null entry type blocks reading valid entries from a shared database

- Environment and Preconditions:
  Use the fixed JabRef v100.0.0 jablib.jar with the bundled PostgreSQL 18.6 driver and embedded server on the Ubuntu VM. SharedTypeProbe.java creates JabRef's shared schema; its entrytype column is nullable. The database initially contains one Article row.

- Steps to Reproduce:
  1. Compile and run SharedTypeProbe.java against the installed fixed jablib module and embedded PostgreSQL dependencies.
  2. Observe DBMSProcessor.getSharedEntries with only the valid Article row.
  3. Insert a second entry with SQL NULL entrytype; invoke getSharedEntries again through the same processor.
  4. Delete only the null-type row and invoke getSharedEntries a third time.

- Expected Behavior:
  A nullable row with no type should not prevent retrieval of the valid Article. JabRef's pinned BibEntry defines Misc as its default entry type, so the missing type can be represented without aborting the shared-library read.

- Basis for Expected Behavior:
  The pinned DBMSProcessor schema declares entrytype VARCHAR without NOT NULL, and the pinned BibEntry.DEFAULT_TYPE is Misc. The fixed shared-database requirements cover connecting to existing shared content. The two same-server Article controls demonstrate that this read path works when the null-type row is absent.

- Actual Behavior:
  The Article-only control returned entries=1 types=[article]. Adding a SQL NULL entrytype made getSharedEntries throw NullPointerException while lowercasing typeName; no list of valid entries returned. Deleting that row restored entries=1 types=[article].

- Affected Workflow and User Impact:
  A single allowed but incomplete entry row can prevent a client from retrieving other valid shared-library records.

- Reproducibility:
  Consistently reproducible

### BUG-024: Queued PDF indexing continues after automatic linked-file indexing is disabled

- Environment and Preconditions:
  Run the fixed JabRef v100.0.0 jablib.jar on the Ubuntu VM. IndexToggleProbe.java creates a BibDatabaseContext with one linked paper.pdf and uses the real LinkedFilesIndexManager and DefaultLinkedFilesIndexer. Its TaskExecutor queue controls exactly when background work starts; the queue is the test harness, not a replacement indexer.

- Steps to Reproduce:
  1. Compile and run IndexToggleProbe.java against the installed fixed jablib module and the delivered PDF.
  2. Start with automatic linked-file indexing disabled; enable it and release the queued task. Inspect indexSize and setting.
  3. Disable it with no queued work and verify the index clears.
  4. Re-enable it, leave the newly submitted task queued, disable it again, then release the queued task. Inspect its cancelled state and indexSize.

- Expected Behavior:
  Enabling automatic linked-file indexing indexes the PDF; disabling it clears the index and prevents a previously queued indexing task from processing it.

- Basis for Expected Behavior:
  The pinned FilePreferences setting is named fulltextIndexLinkedFiles; the pinned LinkedFilesIndexManager checks it before submitting addToIndex and clears the index when false. The same-instance enabled and disabled controls demonstrate those semantics. The post-pin change identifies the scheduling trigger only.

- Actual Behavior:
  The enabled control produced indexSize=1, then disable cleared it to 0. In the target, disable left one queued task uncancelled. Releasing that task with setting=false repopulated indexSize=1 from the actual PDF.

- Affected Workflow and User Impact:
  The user can turn automatic full-text indexing off while queued PDF work still runs and rebuilds index data, consuming resources after the preference change.

- Reproducibility:
  Consistently reproducible

### BUG-025: Accepted backup changes vanish on close without a save prompt

- Environment and Preconditions:
  In the fixed JabRef v100.0.0 desktop GUI, put the delivered one-entry original.bib at /home/qa/work/backup-merge/backup-merge.bib. Put the delivered two-entry backup.bib in the user's configured JabRef backup directory using the actual filename recorded in setup.txt. Its mtime is later than the original. The actual backup bytes are delivered as actual-backup.bib.

- Steps to Reproduce:
  1. Open backup-merge.bib and confirm the Backup found dialog identifies the newer two-entry backup.
  2. Choose Review backup, select the listed Added entry 'added' change, and click Accept.
  3. Confirm both original and added are visible, then press Ctrl+W on the active library. Inspect whether Save before closing appears and check the original file bytes.
  4. For a no-change control, reopen the same original and Deny the same backup addition; close it.
  5. For a modified-library control, reopen and Ignore backup, click the toolbar New entry button, then press Ctrl+W; inspect the save dialog and discard the control edit.

- Expected Behavior:
  Accepting a backup addition should mark the in-memory library modified and prompt to save on close, like an ordinary new entry. Denying the addition should leave the library unchanged.

- Basis for Expected Behavior:
  The actual GUI displays the accepted backup entry while the original file still lacks it. The pinned BackupUIManager merges accepted changes into the in-memory database during open; the same-library ordinary edit control proves this JabRef session prompts before closing a modified library. Without a prompt, the accepted change has no path back to the original file.

- Actual Behavior:
  After Accept, the active table showed two Articles, original and added, but no modification star. Ctrl+W closed the tab immediately without a Save before closing dialog. The original remained one entry with SHA256 f007c7a8844eb77ec332a50671d243093624fc658a9c5c2813708f6e76422d79. Deny left one entry. An ordinary new entry produced a star and a real Save before closing dialog on Ctrl+W.

- Affected Workflow and User Impact:
  A user can accept recovered entries, close the library without a save warning, and find those entries absent from the original file on reopen.

- Reproducibility:
  Consistently reproducible

### BUG-026: Dropping malformed BibTeX skips its entry without visible failure feedback

- Environment and Preconditions:
  In the fixed JabRef v100.0.0 GUI on Ubuntu Xorg, open the delivered one-entry drag-target.bib after a clean process restart. In Nautilus, show delivered drag-valid.bib and drag-broken.bib in the same directory. The broken file has an unclosed author field brace.

- Steps to Reproduce:
  1. Drag drag-valid.bib from Nautilus onto blank space in the active library's entry table; verify that Valid Drag Control appears as a second Article.
  2. Drag drag-broken.bib from Nautilus onto the same table region.
  3. Observe the transient import notification, entry table, any dialogs, and the application log through the final timestamped screenshot.

- Expected Behavior:
  The valid file should import. The malformed file should be identified to the user as skipped or failed when the parser rejects its only entry, rather than appearing processed without visible failure feedback.

- Basis for Expected Behavior:
  The pinned ImportHandler sets success=false when BibTeX parsing has warnings. The pinned import requirements say parse warnings are reported separately when opening a library, establishing a user-visible diagnostic pattern; the same desktop drop control proves this import path works for valid data. The later PR supplies the candidate but is not the sole expectation basis.

- Actual Behavior:
  The valid drop added Valid Drag Control and marked the library modified. The malformed drop produced a transient '1 of 1 file(s) processed' notification but no third entry and no error dialog in the observed interval. The actual parser logged 'Could not parse entry' with 'Error in line 6: EOF in mid-string'.

- Affected Workflow and User Impact:
  A user may believe a dropped bibliography was imported while its entry was skipped; the cause is visible only in the application log or by manually checking the entry count.

- Reproducibility:
  Consistently reproducible

### BUG-027: A failed shared group write is followed by loss of the local group on metadata pull

- Environment and Preconditions:
  Use the fixed JabRef v100.0.0 jablib.jar on the Ubuntu VM with its bundled PostgreSQL 18.6 driver and embedded server. SharedGroupFailureProbe.java creates a fresh shared database. Its target installs an explicit PostgreSQL trigger rejecting writes of the grouping key; the connection stays live. A second fresh database without that trigger is the normal control. This is a supported-interface component check, not an executed GUI workflow.

- Steps to Reproduce:
  1. Compile and run the delivered SharedGroupFailureProbe.java with run-shared-group-failure.sh against the installed fixed JabRef libraries.
  2. In the target, open the real shared database through DBMSSynchronizer, create All entries > Group A locally, and execute the queued shared metadata write. Verify the controlled SQL failure, live connection, local group, and absence of grouping on the server.
  3. Update only databaseType to biblatex; on the server, request the synchronizer's remote metadata pull, and execute its queued database worker. Inspect the local mode and group tree.
  4. Repeat the same creation, remote mode update and pull with no rejecting trigger in a fresh PostgreSQL database; inspect the shared and local group trees.

- Expected Behavior:
  The unrelated remote mode update should not delete a locally created group whose shared write failed; that group was never in the shared snapshot and no client requested its deletion.

- Basis for Expected Behavior:
  The fixed shared-database requirement promises live propagation of groups and library settings. The pinned DBMSSynchronizer reports a failure on a live connection and retains the local group immediately after it, while its metadata-pull code clears local groups whenever a remote snapshot lacks grouping. A user-created group with an unsuccessful write is local work, not a remote deletion; the matched successful-write control isolates the failed-write path.

- Actual Behavior:
  The target SQL trigger produced 'controlled live connection metadata write failure'. The JDBC connection stayed valid and the group was local but absent from shared metadata. After the unrelated databaseType update and pull, the mode became BIBLATEX and the local group disappeared. In the no-trigger control, grouping was present on the server and remained local after the same mode update and pull.

- Affected Workflow and User Impact:
  A database-side write error followed by another client's metadata update can erase locally created group work even while the shared connection remains available.

- Reproducibility:
  Consistently reproducible

### BUG-028: Dark theme makes empty rating stars appear filled

- Environment and Preconditions:
  Open the delivered rating-theme-valid.bib in the fixed JabRef v100.0.0 desktop. Its three Articles have no ranking, rank1, and rank4. The entry table's star column is visible at 1920 x 1080. Use the built-in JabRef light and dark themes, without changing the library between theme captures.

- Steps to Reproduce:
  1. Open rating-theme-valid.bib in the light theme and inspect the star column for zero2026, one2026, and four2026.
  2. Switch to the built-in dark theme and inspect the same rows, then select the four2026 row and inspect the stars again.

- Expected Behavior:
  The star column should visually distinguish zero, one, and four selected rating positions in each built-in theme.

- Basis for Expected Behavior:
  The pinned SpecialFieldColumn sets the rating widget to 0 when ranking is absent and maps rank1/rank4 to 1/4. The light-theme control shows distinct filled and empty stars for the exact same records; a theme switch should not erase the visible difference between stored ratings.

- Actual Behavior:
  In the light screenshot, four2026 has four dark stars and one pale star; one2026 has one dark star and four pale stars; zero2026 has five pale stars. In the dark screenshot all three rows appear to have five similarly bright stars, including the selected four2026 row, so the stored ratings cannot be distinguished by the star column.

- Affected Workflow and User Impact:
  Users scanning ratings in the dark theme cannot reliably tell unrated, one-star, and four-star entries apart.

- Reproducibility:
  Consistently reproducible

### BUG-029: Citation-count column sorts integer values as text

- Environment and Preconditions:
  Use JabRef v100.0.0 at commit 177f0db5cba9bb280b156124b8723c769e09f690. In File > Preferences > Entry table, add the built-in citationcount and edition field columns. Open candidates.bib for counts 9, 10, 200, 1222; open numeric-control.bib for matched citationcount and edition values 2, 3, 10. Both libraries were checked in the fixed desktop.

- Steps to Reproduce:
  1. In candidates.bib, click the Citationcount header for ascending and descending sorts; inspect only the four populated count rows.
  2. Open numeric-control.bib, whose three entries have identical Citationcount and Edition numbers. Click Edition for ascending sort, then click Citationcount for ascending sort and compare row order.

- Expected Behavior:
  The built-in citation count field orders integer counts numerically: 9, 10, 200, 1222 ascending. In the matched three-row input, both numeric columns should order 2, 3, 10.

- Basis for Expected Behavior:
  Issue #17459 was filed on 2026-10-13, before the 2026-10-26 pin, with this exact numeric expectation and configuration path; the maintainer accepted a numeric-field fix in the pre-pin discussion. At the pin, StandardField.CITATIONCOUNT is a built-in bibliometric field, while FieldColumn selects NumericFieldComparator for numeric fields and StandardField.EDITION is marked NUMERIC. The same fixed desktop sorts Edition 2, 3, 10 as numbers, establishing the existing table behavior on a matched field. This report does not rely on the later PR alone.

- Actual Behavior:
  The fixed desktop ascending Citationcount view shows 10, 1222, 200, 9; descending shows 9, 200, 1222, 10. With matched inputs, Edition ascending shows 2, 3, 10, while Citationcount ascending shows 10, 3, 2. The fixed probe reports citationcount numeric=false and edition numeric=true.

- Affected Workflow and User Impact:
  Sorting by citation count misranks low and high citation totals, obscuring a common bibliometric comparison.

- Reproducibility:
  Consistently reproducible

### BUG-030: Reducing font size leaves side-pane icons large and prevents restoring the prior pane width

- Environment and Preconditions:
  On the fixed JabRef v100.0.0 desktop at commit 177f0db5cba9bb280b156124b8723c769e09f690, open numeric-sort.bib with Web search and Groups side panes visible. Set the application window to 1024 x 731 within the 1920 x 1080 desktop. The General preference has Override default font settings enabled at Size 9. Keep this same application window for the 9-to-20-to-9 cycle.

- Steps to Reproduce:
  1. In the fresh 9-point session, drag the side-pane divider left from x=436 to x=347 and capture the resulting pane, which ends at about x=351; all Groups toolbar icons remain visible.
  2. In File > Preferences > General, change Size from 9 to 20 and save. Reopen the preference, change Size back to 9 and save without restarting JabRef.
  3. In the same 1024 x 731 application window, drag the divider left from x=648 to x=351. Compare the final divider position and Groups toolbar with the initial 9-point capture.

- Expected Behavior:
  After returning to the same 9-point setting, the side pane should again be resizable to its previously attainable width of about 252 px, leaving the same table viewing width.

- Basis for Expected Behavior:
  The fixed General preference controls the application font size, and the fresh 9-point same-window control actually permits the 252-px side pane with every Groups toolbar control visible. The later 9-point state should permit the same layout operation on the same window. Pre-pin issue #17556 independently reports enlarged icons after lowering the font size; the later PR is used only to identify the candidate, not as the sole behavioral contract.

- Actual Behavior:
  At the initial 9-point setting the pane divider reaches about x=351 from a window left edge at x=100, leaving a roughly 252-px pane. After the 9-to-20-to-9 cycle, the text returns to 9-point size but the Groups icons stay enlarged. The attempted left drag stops at about x=436, leaving a roughly 336-px pane, 84 px wider than the initial same-font-size pane. The table therefore cannot regain that horizontal viewing space until the GUI is restarted. The screenshots do not establish data loss or an inaccessible Groups button.

- Affected Workflow and User Impact:
  A user lowering the font to reclaim entry-table space cannot restore the prior narrow side pane in the current session; the entry table loses about 84 px of horizontal room.

- Reproducibility:
  Consistently reproducible

### BUG-031: JabKit overwrites an existing citation key with --avoid-overwrite

- Environment and Preconditions:
  Use JabKit v100.0.0 from commit 177f0db5cba9bb280b156124b8723c769e09f690 with its matching jablib.jar and bundled Corretto JDK on the shared Ubuntu environment. The observation was made through the actual CLI. Use an empty working directory, put that fixed CLI on PATH as jabkit, and create the two-Article input below. The first Article has an existing citation key and the second has an empty key.

- Steps to Reproduce:
  1. In the empty working directory, create jabkit-key-input.bib with these UTF-8 contents:

     ```bibtex
     @Article{MyStableKey,
       author = {Smith, Alice},
       title = {Example study},
       journal = {Example Journal},
       year = {2024},
     }

     @Article{,
       author = {Jones, Bob},
       title = {Another study},
       journal = {Example Journal},
       year = {2023},
     }
     ```
  2. Run the key-preservation target:

     ```sh
     jabkit citationkeys generate jabkit-key-input.bib --porcelain --pattern '[auth][year]' --avoid-overwrite --output key-kept-selected.bib
     ```
  3. Run the explicit false-option control on the unchanged input:

     ```sh
     jabkit citationkeys generate jabkit-key-input.bib --porcelain --pattern '[auth][year]' --avoid-overwrite=false --output key-regenerated-selected.bib
     ```
  4. Inspect the citation keys in both output files and compare their bytes.

- Expected Behavior:
  With --avoid-overwrite, MyStableKey remains and the missing key becomes Jones2023. The false-option control may regenerate the first key as Smith2024.

- Basis for Expected Behavior:
  The pinned JabKit option description says 'Avoid overwriting existing citation keys'. A stable key can already be referenced by a manuscript; the opposite-option control isolates the flag's intended difference.

- Actual Behavior:
  Both command invocations exited successfully and produced byte-identical outputs. The first key became Smith2024 even with --avoid-overwrite; the second became Jones2023. The false-option control produced the same two keys.

- Affected Workflow and User Impact:
  The run changes an existing citation key despite the preservation flag. Manuscripts that reference that old key may subsequently have unresolved citations.

- Reproducibility:
  Consistently reproducible

### BUG-032: JabKit BibTeX conversion drops string definitions and preamble

- Environment and Preconditions:
  Use the same fixed JabKit v100.0.0 CLI and matching jablib.jar at commit 177f0db5cba9bb280b156124b8723c769e09f690 on the shared Ubuntu environment. In an empty working directory, put that CLI on PATH as jabkit and create the macro-bearing input and literal-journal control below. This is a CLI file-output check. String definition loss, preamble loss, and the subsequent unresolved RIS journal are one conversion finding.

- Steps to Reproduce:
  1. Create jabkit-convert-input.bib with these UTF-8 contents:

     ```bibtex
     @String{journalname = {Journal of Reproducible Tests}}
     @Preamble{"Bibliography preamble"}

     @Article{test2026,
       author = {Doe, Jane},
       title = {Conversion test},
       journal = journalname,
       year = {2026},
     }
     ```
  2. Create jabkit-convert-control.bib with these UTF-8 contents:

     ```bibtex
     @Article{test2026,
       author = {Doe, Jane},
       title = {Conversion test},
       journal = {Journal of Reproducible Tests},
       year = {2026},
     }
     ```
  3. Convert both files from BibTeX to BibTeX:

     ```sh
     jabkit convert jabkit-convert-input.bib --porcelain --input-format bibtex --output-format bibtex --output convert-input-selected.bib
     jabkit convert jabkit-convert-control.bib --porcelain --input-format bibtex --output-format bibtex --output convert-control-selected.bib
     ```
  4. Export the original macro-bearing input, its converted output, and the converted literal control to RIS:

     ```sh
     jabkit convert jabkit-convert-input.bib --porcelain --input-format bibtex --output-format ris --output direct-selected.ris
     jabkit convert convert-input-selected.bib --porcelain --input-format bibtex --output-format ris --output after-selected.ris
     jabkit convert convert-control-selected.bib --porcelain --input-format bibtex --output-format ris --output control-selected.ris
     ```
  5. Inspect the string definition and preamble in convert-input-selected.bib, then compare the JO fields in the three RIS outputs.

- Expected Behavior:
  A same-format conversion should retain the bibliography's string definition and preamble; subsequent RIS conversion should resolve the journal to Journal of Reproducible Tests as direct conversion does.

- Basis for Expected Behavior:
  @String and @Preamble are valid BibTeX database elements, and the pinned CLI advertises conversion between bibliography formats. The direct RIS target and literal-journal control demonstrate that the input parser and RIS exporter can resolve this journal; dropping its definition during the BibTeX intermediate changes the database meaning.

- Actual Behavior:
  Both BibTeX-to-BibTeX invocations exited with status 0. The macro-bearing output contains the Article but neither @String nor @Preamble. The preserved direct RIS output has JO  - Journal of Reproducible Tests; RIS from the converted BibTeX has JO  - #journalname#. The literal-journal control retains JO  - Journal of Reproducible Tests.

- Affected Workflow and User Impact:
  A successful same-format conversion can make a previously valid bibliography contain unresolved journal references and discard its preamble.

- Reproducibility:
  Consistently reproducible
