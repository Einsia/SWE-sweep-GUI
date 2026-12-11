# Bug QA Report

## Basic Information

- Software Under Test: FocusWriter
- Software Version: 1.9.0, source build pinned to commit a9c49541f93eaac6d3d6958aeb29b412c7523a32.
- Shared Test Environment: Ubuntu 22.04.3 LTS x86_64, Linux 5.15.0-100-generic, Xorg desktop at 1920 by 1080, Qt 6.2.4, en_US.UTF-8.

## Bug List

### BUG-001: A dead-key composed character is inserted without its enabled typing sound

- Environment and Preconditions:
  In FocusWriter's General preferences, enable “Typewriter sounds” (`Edit/TypewriterSounds=true`). Use a new disposable document, the US X keyboard layout with an available `dead_acute` key event, and an active PulseAudio `auto_null.monitor` recording source. The ordinary `a` and `b` keys must each produce a captured typing sound before testing the composed character.

- Steps to Reproduce:
  1. In a new FocusWriter document, type `a` and `b` separately, recording the monitor audio for each action. Confirm both characters appear and both recordings contain typing sound.
  2. In the same focused document, send `dead_acute` followed by `e` (the recorded Xorg sequence used `xdotool key --clearmodifiers dead_acute` and then `xdotool key --clearmodifiers e`). Record the monitor audio across that sequence.
  3. Select and copy the document text to confirm that the composed character `é` was inserted after `ab`.

- Expected Behavior:
  The enabled typing sound should accompany the insertion of `é`, as it does for ordinary typed characters in the same document and sound setting.

- Basis for Expected Behavior:
  FocusWriter Preferences > General > Editing offers the “Typewriter sounds” option. The observed ordinary-key controls establish that the enabled option emits a sound when text is typed. A composed character inserted by keyboard input is also typed text, so it should receive the same feedback.

- Actual Behavior:
  The copied document text was `abée9\n`; the `é` from the dead-key sequence was present. The recorded ordinary `a` and `b` controls had nonzero audio (RMS 809 and 898 in 16-bit samples), while the recording for `dead_acute` plus `e` contained 65,488 bytes of zero-valued samples (RMS 0). The `e9` suffix is separate Unicode-input text and is not part of the dead-key sequence.

- Affected Workflow and User Impact:
  When composing accented text using a dead key, FocusWriter inserts the character but omits the audible typing feedback the user enabled. The captured audio and copied text show the mismatch for this input route.

- Reproducibility:
  Consistently reproducible

### BUG-002: Daily progress becomes negative and clears a completed streak after about six hours

- Environment and Preconditions:
  Use FocusWriter 1.9.0 on the fixed Ubuntu/Xorg build, with a 30-minute daily time goal and goal history enabled. Prepare an application-format DailyProgress.ini for the current date. The target fixture records 22,000,000 milliseconds (6 hours 6 minutes 40 seconds) of writing time; the control records 20,000,000 milliseconds (5 hours 33 minutes 20 seconds). These are injected persisted-history fixtures, not elapsed time during this test.

- Steps to Reproduce:
  1. Exit FocusWriter and back up the current DailyProgress.ini.
  2. Set the current-date Progress entry to `34, 20000000, 1, 1800000`, launch the fixed FocusWriter executable, and open Tools > Daily Progress. Record the calendar and streak display.
  3. Exit, change only elapsed milliseconds to `22000000`, relaunch the same executable, open Tools > Daily Progress, and hover over the current-date cell.

- Expected Behavior:
  Both durations exceed the 30-minute goal and should retain a completed day. Increasing valid nonnegative writing time must not turn its completion percentage negative or erase the streak.

- Basis for Expected Behavior:
  FocusWriter exposes a daily time goal and a Daily Progress calendar. The 20,000,000 ms control is shown as a completed day with a one-day streak; the two fixtures differ only in recorded nonnegative time, and 22,000,000 ms remains greater than the configured 1,800,000 ms goal.

- Actual Behavior:
  With 20,000,000 ms, the date cell was blue and both longest and current streaks read 1 day. With 22,000,000 ms, the cell became grey, both streaks read 0 days, and its tooltip read `-1,163% of 30 minutes`. The captured current-date INI files and screenshots record the exact contrast.

- Affected Workflow and User Impact:
  A writer whose daily time history reaches about six hours can see a negative completion percentage and lose credit for a completed daily goal and streak. The observation uses a persisted-history fixture; an uninterrupted six-hour session was not run.

- Reproducibility:
  Consistently reproducible

### BUG-003: DOCX import omits visible text nested in hyperlinks, tables, and inserted revisions

- Environment and Preconditions:
  Hyperlink case: Use the fixed FocusWriter 1.9.0 Ubuntu/Xorg build. The attached valid `docx-hyperlink-source.docx` was exported by LibreOffice 7.3.7.2 from the attached HTML fixture. Its paragraph contains ordinary text `BEFORE `, a standard external hyperlink with label `LINKTEXT`, and ordinary text ` AFTER`. The plain-run `docx-hyperlink-control.docx` contains the same visible words without a hyperlink.

  Table case: Use the same fixed FocusWriter 1.9.0 Ubuntu/Xorg build. The attached valid `docx-table-source.docx` was exported by LibreOffice 7.3.7.2 from the attached HTML fixture. It contains `BEFORE TABLE`, a two-cell table with `CELLALPHA` and `CELLBETA`, and `AFTER TABLE`. The `docx-table-control.docx` places the same words in ordinary paragraphs.

  Tracked-insertion case: Use the fixed FocusWriter 1.9.0 Ubuntu/Xorg build. Prepare two valid DOCX packages with visible text `BEFORE INSERTED AFTER`. The target wraps the `INSERTED` run in a standard `w:ins` tracked-insertion element; the control has the same run directly in the paragraph.

- Steps to Reproduce:
  Hyperlink case:
  1. Open `docx-hyperlink-source.docx` in FocusWriter using File > Open. Select all in the editor and copy its text.
  2. Independently open the same file in LibreOffice or inspect `word/document.xml` for `w:hyperlink` containing `<w:t>LINKTEXT</w:t>`.
  3. Open `docx-hyperlink-control.docx` in the same FocusWriter instance and copy its editor text.

  Table case:
  1. Open `docx-table-source.docx` in FocusWriter using File > Open. Select all in the editor and copy the text.
  2. Independently read the same DOCX with LibreOffice or inspect `word/document.xml` for `w:tbl` containing `CELLALPHA` and `CELLBETA`.
  3. Open `docx-table-control.docx` in the same FocusWriter instance and copy its editor text.

  Tracked-insertion case:
  1. Open `docx-insert-control.docx` in FocusWriter, select all and copy.
  2. Open `docx-insert-target.docx` in the same instance, select all and copy.
  3. Independently export both DOCX packages to plain text with LibreOffice.

- Expected Behavior:
  Hyperlink case: The imported paragraph should contain `BEFORE LINKTEXT AFTER`; the visible hyperlink label is part of the document text even if link behavior is not retained.

  Table case: Both cell words should remain in the imported text, possibly as plain paragraphs if the editor cannot preserve a table layout.

  Tracked-insertion case: Both documents should display and copy `BEFORE INSERTED AFTER`. A visible inserted revision is document content and should not disappear merely because it is wrapped in `w:ins`.

- Basis for Expected Behavior:
  Hyperlink case: The valid DOCX contains `LINKTEXT` as the visible `w:t` content inside `w:hyperlink`. LibreOffice reads the same file as `BEFORE LINKTEXT AFTER`, and FocusWriter reads all three words from the plain-run control. This establishes that the missing label is content loss, not a link-style limitation.

  Table case: Both words occur as ordinary `w:t` text within the standard `w:tbl` element of a valid DOCX. LibreOffice reads both from the same file, and FocusWriter reads both when they are placed in ordinary paragraphs. Omitting text is distinct from simplifying table formatting.

  Tracked-insertion case: `w:ins` is a standard OOXML tracked-insertion wrapper. LibreOffice 7.3.7.2 exports the full phrase from both packages; FocusWriter also reads all three words from the unwrapped control.

- Actual Behavior:
  Hyperlink case: FocusWriter displayed and copied `BEFORE  AFTER` from the target file. The `LINKTEXT` label was absent. The same instance displayed and copied `BEFORE LINKTEXT AFTER` from the control.

  Table case: FocusWriter displayed and copied only `BEFORE TABLE` and `AFTER TABLE` on separate lines. `CELLALPHA` and `CELLBETA` were missing. The same instance copied all four markers from the paragraph-only control.

  Tracked-insertion case: The control copied `BEFORE INSERTED AFTER`, but the `w:ins` target displayed and copied `BEFORE  AFTER`, omitting `INSERTED` without a warning. No target save was attempted.

- Affected Workflow and User Impact:
  Hyperlink case: A writer importing a DOCX with hyperlinks loses the link labels from the editable text. Copying the imported content already omits them; saving after editing could persist the omission, although that downstream save was not part of this check.

  Table case: A writer importing a DOCX with tables cannot see or copy the table-cell content in FocusWriter.

  Tracked-insertion case: A user opening a document with tracked insertions can miss newly added words. The omitted visible insertion cannot be read or copied from the imported document.

- Reproducibility:
  Consistently reproducible

### BUG-004: A failed save on a full disk overwrites the existing document with partial text

- Environment and Preconditions:
  Use the fixed FocusWriter 1.9.0 Ubuntu/Xorg executable. An owned temporary 4 MiB tmpfs contains an existing `test.txt` with exactly `ORIGINAL_UNSAVED_DATA_MUST_SURVIVE\n` (35 bytes). A filler file leaves 0 bytes available before saving. The control is the same 35-byte original file on a normal disk with free space. Prepare a 12,000-byte replacement consisting of repeated `TARGET_NEW_TEXT_20261119` lines.

- Steps to Reproduce:
  1. Open the existing `test.txt` on the full temporary filesystem through FocusWriter File > Open. Select all and paste the 12,000-byte replacement.
  2. Press Ctrl+S. Record the GUI message and inspect the on-disk file bytes after the failed save.
  3. As a control, open a copy of the same original 35-byte file on a normal disk, paste the same replacement, press Ctrl+S, and inspect its final size and content.

- Expected Behavior:
  If FocusWriter cannot save the replacement, the previous complete on-disk `test.txt` should remain intact while the editor reports the failure.

- Basis for Expected Behavior:
  The GUI explicitly says it was unable to save. A failed replacement must not destroy the last complete copy of an existing document. The normal-disk control establishes that the 12,000-byte replacement is valid editable content.

- Actual Behavior:
  The full-disk run displayed `Unable to save 'test.txt'.` Yet the original 35-byte file became a 4,096-byte partial file containing the beginning of `TARGET_NEW_TEXT_20261119`; the original marker was gone. The normal-disk control saved all 12,000 bytes. The temporary filesystem was unmounted after the original and partial files were collected.

- Affected Workflow and User Impact:
  When a document is saved to a full volume, the warning does not protect its previous saved copy. The editor still shows unsaved text, but the on-disk original has already been replaced by incomplete new content; users relying on that previous file may lose it.

- Reproducibility:
  Consistently reproducible

### BUG-005: Valid DOCX and ODT files with alternate XML namespace prefixes open without their text

- Environment and Preconditions:
  DOCX case: Use the fixed FocusWriter 1.9.0 Ubuntu/Xorg executable. The attached `docx-prefix-w.docx` and `docx-prefix-x.docx` contain the same `PREFIX_CONTROL_MARKER and PREFIX_TARGET_MARKER` paragraph and standard DOCX package parts. In `word/document.xml`, the former uses `w:` and the latter uses `x:` for the same `http://schemas.openxmlformats.org/wordprocessingml/2006/main` namespace URI.

  ODT case: Use the fixed FocusWriter 1.9.0 Ubuntu/Xorg build. Prepare two valid compressed ODTs with `BEFORE AFTER`. In the target `content.xml`, bind the ODF office namespace URI to `o` and use `o:` on the office elements and attributes; keep the control’s `office:` binding. The namespace URI and body text are identical.

- Steps to Reproduce:
  DOCX case:
  1. Open `docx-prefix-w.docx` via File > Open and select/copy the editor content.
  2. Open `docx-prefix-x.docx` via File > Open in the same FocusWriter instance; inspect the editor page.
  3. Read both original DOCX files with LibreOffice, or inspect their `word/document.xml` namespace declarations and text.

  ODT case:
  1. Open `odt-prefix-control-valid.odt`, select all and copy.
  2. Open `odt-prefix-o-valid.odt` in the same instance, select all and copy after setting a clipboard sentinel.
  3. Independently export both ODTs to plain text with LibreOffice.

- Expected Behavior:
  DOCX case: The x-prefixed DOCX should show the same paragraph and both markers as the w-prefixed control.

  ODT case: Both ODTs should display the same `BEFORE AFTER` body. XML namespace prefix names may vary while denoting the same namespace URI.

- Basis for Expected Behavior:
  DOCX case: XML namespace prefixes are aliases for a namespace URI, so these two paragraphs have the same OOXML element names. LibreOffice 7.3.7.2 exports identical 50-byte text from both attached DOCX files, while FocusWriter reads the w-prefixed control.

  ODT case: The only semantic difference is the office namespace prefix spelling; both packages retain the same office URI. LibreOffice 7.3.7.2 exports `BEFORE AFTER` from both files.

- Actual Behavior:
  DOCX case: FocusWriter displayed and copied both markers from the w-prefixed control. The x-prefixed target opened under its filename but showed a blank editing page, as captured in the target screenshot. LibreOffice extracted both markers from that same target file.

  ODT case: The control displayed and copied `BEFORE AFTER`. The target opened under its correct filename but showed an empty editor; Ctrl+A/Ctrl+C left `SENTINEL` on the clipboard. Screenshots, clipboard observations, both original packages and independent text exports are preserved. No save was attempted.

- Affected Workflow and User Impact:
  DOCX case: A writer opening a DOCX generated with a valid alternate namespace prefix sees an apparently empty document and cannot edit its original text in FocusWriter. Saving this blank view could compound the loss, but no save was performed in this check.

  ODT case: A valid ODT produced with another legal namespace prefix can look blank in FocusWriter, preventing normal reading and editing. The tested ODT case uses a distinct file format from the DOCX case under the same namespace-prefix failure pattern.

- Reproducibility:
  Consistently reproducible

### BUG-006: Regex Replace All confirms lookbehind matches but leaves the text unchanged

- Environment and Preconditions:
  Use the fixed FocusWriter 1.9.0 Ubuntu/Xorg executable and a new document containing exactly `foobar foobar`. Open Edit > Replace, enable Regular expressions, and leave Ignore case enabled. Use `Z` as the replacement text.

- Steps to Reproduce:
  1. Enter `(?<=foo)bar` in Search for and `Z` in Replace with. Click Replace All; the confirmation says `Replace 2 instances?`. Click Yes and inspect or copy the document text.
  2. In a second new document containing the same `foobar foobar` text, use the plain regex `bar` with replacement `Z`. Click Replace All, confirm its two instances with Yes, and inspect or copy the text.

- Expected Behavior:
  The lookbehind pattern should replace each `bar` preceded by `foo`, yielding `fooZ fooZ`.

- Basis for Expected Behavior:
  In standard regular-expression semantics, `(?<=foo)bar` matches `bar` after `foo` without consuming the prefix. FocusWriter itself counts two instances before replacing. The plain-regex control replaces the same two `bar` spans with `Z`.

- Actual Behavior:
  After Yes on the lookbehind confirmation, the editor and copied text remained `foobar foobar`. The same GUI reported two instances for the `bar` control and produced `fooZ fooZ` after Yes.

- Affected Workflow and User Impact:
  A writer using a context-sensitive regular expression can approve a counted batch replacement and receive no change, without an error explaining the failed action.

- Reproducibility:
  Consistently reproducible

### BUG-007: ODT import inserts annotation text into the document body

- Environment and Preconditions:
  Use the fixed FocusWriter 1.9.0 Ubuntu/Xorg build. Prepare `odt-annotation-target.odt` with one body paragraph containing `BEFORE `, an `office:annotation` whose `text:p` contains `PRIVATE_COMMENT_MARKER`, and `AFTER` after the annotation. Use `odt-annotation-control.odt` with the same body text and no annotation. LibreOffice 7.3.7.2 exports `BEFORE AFTER` from both files.

- Steps to Reproduce:
  1. Open `odt-annotation-control.odt` in FocusWriter, select all and copy its text.
  2. Open `odt-annotation-target.odt` in the same GUI, select all and copy its text. Compare the editor and clipboard with the control and the two LibreOffice text exports.

- Expected Behavior:
  The target body should remain `BEFORE AFTER`; the annotation text should stay outside the editable prose.

- Basis for Expected Behavior:
  In ODF, `office:annotation` denotes a comment associated with the content, not text in the paragraph. LibreOffice exports identical `BEFORE AFTER` body text from both ODT inputs.

- Actual Behavior:
  The control displayed and copied `BEFORE AFTER`. The annotated target displayed and copied `BEFORE PRIVATE_COMMENT_MARKERAFTER`, even though both LibreOffice text exports contained only `BEFORE AFTER`.

- Affected Workflow and User Impact:
  Opening an annotated ODT silently turns comment content into editable body text. The observed copy operation includes the injected text.

- Reproducibility:
  Consistently reproducible

### BUG-008: Character count treats a single emoji as two characters

- Environment and Preconditions:
  Use the fixed FocusWriter 1.9.0 Ubuntu/Xorg build. In Settings > Preferences > Statistics, enable Character count. Prepare two new documents and an input method that pastes the exact UTF-8 strings `AéB` and `A😀B`.

- Steps to Reproduce:
  1. Paste `AéB` into a new document and inspect the footer Character count. Select all and copy to verify the exact text.
  2. Paste `A😀B` into a second new document, inspect the same footer, and copy it to verify the exact text.

- Expected Behavior:
  Each three-character document should show `Characters: 3 / 3`.

- Basis for Expected Behavior:
  `é` (U+00E9) and `😀` (U+1F600) are each one Unicode scalar value and one visible character. The surrounding `A` and `B` make each test string three characters. The BMP control displays 3 / 3.

- Actual Behavior:
  The BMP control showed `Characters: 3 / 3`, while the non-BMP target showed `Characters: 4 / 4`. Both copied texts matched the intended three-character strings.

- Affected Workflow and User Impact:
  Writers relying on the character counter for length limits see an inflated count whenever the text contains non-BMP characters.

- Reproducibility:
  Consistently reproducible

### BUG-009: Typing a smart apostrophe inside Find text deletes the following character

- Environment and Preconditions:
  Use the fixed FocusWriter 1.9.0 Ubuntu/Xorg build with Smart quotes enabled in Settings > Preferences > General. The observed Find dialog also had Regular expressions checked; no document text is required.

- Steps to Reproduce:
  1. Press Ctrl+F, enter `ab` in Search for, move the caret between `a` and `b` with Home then Right, press `x`, and select/copy the field as a control. Close the dialog.
  2. Open Find again, replace the query with `ab`, place the caret at the same interior position, press the apostrophe key once, and select/copy the field.

- Expected Behavior:
  The control should become `axb`. With smart quotes enabled, the apostrophe should become a typographic apostrophe while preserving `b`, yielding `a’b`.

- Basis for Expected Behavior:
  A line edit inserts a typed character at the caret without deleting the next character. Smart quotes changes the inserted glyph; the same-field `x` control preserved the suffix.

- Actual Behavior:
  The control field copied as `axb`. The apostrophe target copied as `a’`: the original `b` disappeared. Before/after screenshots show the same Find field and caret placement.

- Affected Workflow and User Impact:
  Editing a Find query containing an apostrophe can silently remove a neighboring character, so the search or subsequent Replace operation uses a different query from the one intended. No document replacement was executed in this check.

- Reproducibility:
  Consistently reproducible

### BUG-010: DOCX import removes a no-break hyphen and joins adjacent words

- Environment and Preconditions:
  Use the fixed FocusWriter 1.9.0 Ubuntu/Xorg build. Prepare two same-text DOCX files: `docx-nbhyphen-target.docx` represents the nonbreaking hyphen in `CO‑OPERATE` with the OOXML `w:noBreakHyphen` element, while `docx-nbhyphen-control.docx` uses literal U+2011 in `w:t`. LibreOffice 7.3.7.2 exports `CO‑OPERATE` from both.

- Steps to Reproduce:
  1. Open the control DOCX in FocusWriter, select all and copy the text.
  2. Open the target DOCX in the same GUI, select all and copy the text. Compare both with the LibreOffice exports.

- Expected Behavior:
  Both documents should preserve the nonbreaking hyphen, so the imported text should be `CO‑OPERATE`.

- Basis for Expected Behavior:
  OOXML defines `w:noBreakHyphen` as a nonbreaking hyphen in the run. LibreOffice independently extracts the same `CO‑OPERATE` text from both packages, and the fixed GUI handles the literal-character control.

- Actual Behavior:
  The control displayed and copied `CO‑OPERATE`. The target displayed and copied `COOPERATE`, omitting the `w:noBreakHyphen` character while retaining surrounding letters.

- Affected Workflow and User Impact:
  Opening a DOCX can silently join words that use no-break hyphens, altering punctuation and spelling in the editable document.

- Reproducibility:
  Consistently reproducible

### BUG-011: Save As appends .docx to a filename that already ends in .DOCX

- Environment and Preconditions:
  Use the fixed FocusWriter 1.9.0 Ubuntu/Xorg build with a saved DOCX document open. In File > Save As, leave the Office Open XML (*.docx) filter selected. The test directory has no file named `saveas-confirm.DOCX` or `saveas-control2.docx.docx`.

- Steps to Reproduce:
  1. Choose File > Save As and enter `saveas-confirm.DOCX` in File name; save.
  2. In the same document and filter, repeat with `saveas-control2.docx` as a lowercase-extension control.
  3. Check the resulting filename in the active window and on disk.

- Expected Behavior:
  Both supplied DOCX extensions should be recognized. The target should be saved exactly as `saveas-confirm.DOCX`, and the control as `saveas-control2.docx`.

- Basis for Expected Behavior:
  The selected filter is DOCX and the user supplied a complete DOCX filename. The same fixed build opens and saves an existing `.DOCX` file as a valid DOCX package; the lowercase same-filter Save As control preserves its one extension.

- Actual Behavior:
  The target became `saveas-confirm.DOCX.docx` in the FocusWriter window and on disk, with no `saveas-confirm.DOCX` file. The lowercase control became exactly `saveas-control2.docx`.

- Affected Workflow and User Impact:
  Save As silently changes a requested uppercase-extension filename. This can break a user’s intended path, linked references, or expected attachment name; document contents were not lost in this test.

- Reproducibility:
  Consistently reproducible

### BUG-012: A valid flat ODT with an XML comment opens as raw XML text

- Environment and Preconditions:
  Use the fixed FocusWriter 1.9.0 Ubuntu/Xorg build. Start with a flat OpenDocument Text file exported by LibreOffice 7.3.7.2 that contains one ordinary paragraph, `BEFORE AFTER`. Make a target copy differing only by the legal XML comment `<!-- valid XML comment -->` after the XML declaration and before `<office:document>`.

- Steps to Reproduce:
  1. Open `fodt-comment-control.fodt` in FocusWriter, select all editor text, and copy it.
  2. Open `fodt-comment-target.fodt` in the same instance and copy all editor text.
  3. Independently export both files to plain text with LibreOffice and compare the outputs.

- Expected Behavior:
  Both flat ODT files should open as the same document body, `BEFORE AFTER`; an XML comment outside the root element should not become editable content.

- Basis for Expected Behavior:
  The target differs from the valid control only by a syntactically legal XML comment after the declaration. LibreOffice 7.3.7.2 successfully opened both and produced byte-identical plain-text exports containing `BEFORE AFTER`.

- Actual Behavior:
  FocusWriter copied `BEFORE AFTER` from the control. The target opened under its filename, but its editor displayed and copied raw XML beginning with `<?xml version="1.0" ...?>`, including the comment and the `<office:document>` source. The full GUI target screenshot and clipboard observation record this; no target save was attempted.

- Affected Workflow and User Impact:
  A valid flat ODT with a pre-root XML comment cannot be read as prose in FocusWriter. Editing the apparent document could overwrite it as literal XML text.

- Reproducibility:
  Consistently reproducible

### BUG-013: RTF hidden text appears in the visible editor and clipboard

- Environment and Preconditions:
  Use the fixed FocusWriter 1.9.0 Ubuntu/Xorg build. The target `rtf-hidden-target.rtf` has visible text `BEFORE AFTER` with a standard `\v` hidden group containing `PRIVATE` between the words. The control `rtf-hidden-control.rtf` has the same visible text without that group.

- Steps to Reproduce:
  1. Open the control RTF in FocusWriter and select/copy all editor text.
  2. Open the target RTF in the same GUI and select/copy all editor text.
  3. Render each original RTF through LibreOffice 7.3.7.2 to PDF and extract the rendered page text for an independent visibility comparison.

- Expected Behavior:
  The hidden `PRIVATE` group should not appear in the visible writing canvas or copied visible body; both documents should read `BEFORE AFTER`.

- Basis for Expected Behavior:
  RTF `\v` marks hidden text. LibreOffice rendered PDFs for both files contained exactly `BEFORE AFTER`.

- Actual Behavior:
  FocusWriter displayed and copied `BEFORE PRIVATEAFTER` from the target. Its same-GUI control displayed/copied `BEFORE AFTER`. The screenshots, clipboard observations, original RTF files, rendered PDFs and extracted page text are preserved; the target was not saved.

- Affected Workflow and User Impact:
  Hidden draft or private material becomes visible and copyable when an RTF is opened for writing. The observed failure is display/copy exposure; no later publication or save was tested.

- Reproducibility:
  Consistently reproducible

### BUG-014: An RTF Unicode font name leaks stray characters into document text

- Environment and Preconditions:
  Use the fixed FocusWriter 1.9.0 Ubuntu/Xorg build. Prepare two minimal RTF files with the same visible body `BEFORE AFTER`. The target font table names its font using the standard Unicode escape `Caf\u233?`; the control uses an ASCII font name.

- Steps to Reproduce:
  1. Open `rtf-font-control.rtf` in FocusWriter, select all and copy.
  2. Open `rtf-font-unicode.rtf` in the same instance, select all and copy.
  3. Independently export both source RTFs to plain text with LibreOffice and compare.

- Expected Behavior:
  Both files should display and copy only the body text `BEFORE AFTER`. The font name belongs to the RTF font table and is not body content.

- Basis for Expected Behavior:
  The RTF font-table group defines formatting metadata. LibreOffice 7.3.7.2 exports the same `BEFORE AFTER` body from both valid fixtures, and the ASCII-name control opens correctly in FocusWriter.

- Actual Behavior:
  The control copied `BEFORE AFTER`. The Unicode-font target opened under its own filename but displayed and copied `é;BEFORE AFTER`; the `é;` came from the font-table entry. Screenshots, exact clipboard strings, both source files and LibreOffice exports are preserved. No save was tested.

- Affected Workflow and User Impact:
  Opening an RTF that uses an international font name introduces stray visible, editable characters before the writing. Copying or later editing that text can carry the contamination into a document.

- Reproducibility:
  Consistently reproducible

### BUG-015: The HTML clipboard payload collapses repeated spaces when pasted into an HTML consumer

- Environment and Preconditions:
  Use the fixed FocusWriter 1.9.0 Ubuntu/Xorg build and LibreOffice Writer 7.3.7.2. Type `A  B` with two spaces into a FocusWriter document, select all and copy. FocusWriter advertises multiple clipboard formats, including `text/html` and plain text. This check captures both payloads and replays each separately into Writer.

- Steps to Reproduce:
  1. Copy `A  B` from FocusWriter and save its exact `text/html` and plain-text clipboard bytes.
  2. Advertise only the captured `text/html` payload on the clipboard and paste into a blank LibreOffice Writer document.
  3. In another blank Writer document, advertise only the captured plain-text bytes as `UTF8_STRING` and paste. Compare visible text and Writer’s character count.

- Expected Behavior:
  Both clipboard representations of the same selection should preserve the two spaces. An HTML-only receiving editor should obtain four characters, `A  B`.

- Basis for Expected Behavior:
  FocusWriter’s own plain payload is exactly the four bytes `41 20 20 42`. Its HTML payload contains `<p>A  B</p>` without whitespace-preservation markup, so a conforming HTML consumer collapses the two ordinary spaces. The same Writer receiver preserved four characters through the plain control.

- Actual Behavior:
  The HTML-only paste in Writer visibly produced `A B`, and its status bar showed 3 characters. The plain-control paste produced `A  B` with 4 characters. Independent headless HTML import also produced one space.

- Affected Workflow and User Impact:
  A downstream editor or integration that selects FocusWriter’s HTML clipboard flavor can silently change spacing in copied prose or code-like text. The scope is the HTML clipboard representation and its tested HTML-only paste path.

- Reproducibility:
  Consistently reproducible

### BUG-016: A failed cross-device Rename deletes the existing target file

- Environment and Preconditions:
  Use the fixed FocusWriter 1.9.0 Ubuntu/Xorg build. Place `rename-cross-source.txt` containing `SOURCE_MARKER` on the regular work disk and an existing `qa-rename-existing.txt` containing `TARGET_MARKER` in `/dev/shm`, which is a different filesystem. Open the source in FocusWriter, then set its file mode to `000`; ignore the resulting File Changed prompt. The test files are disposable.

- Steps to Reproduce:
  1. In the open source document, choose File > Rename. Enter the existing `/dev/shm/qa-rename-existing.txt` path and confirm replacement.
  2. Observe the GUI result and inspect both paths and their contents.
  3. As a control, repeat on the same two devices with a readable source containing `CONTROL_SOURCE` and an existing destination containing `CONTROL_TARGET`.

- Expected Behavior:
  If the rename fails because the source cannot be read or moved across devices, the pre-existing destination and its `TARGET_MARKER` must remain intact. The GUI should not delete a target before a successful replacement can be committed.

- Basis for Expected Behavior:
  FocusWriter itself reported `Unable to rename` in the target run. The destination existed immediately before the operation, and the readable-source control on the same devices completed normally, proving the destination location was usable. Failed file operations should not erase an unrelated existing document.

- Actual Behavior:
  After confirming replacement, FocusWriter showed `Unable to rename` for the unreadable source. The source still contained `SOURCE_MARKER`, but `/dev/shm/qa-rename-existing.txt` was absent, so its `TARGET_MARKER` had been deleted. In the matched control, the readable source moved successfully and the destination contained `CONTROL_SOURCE`. Original marker snapshots, GUI prompts/results and filesystem observations are preserved.

- Affected Workflow and User Impact:
  Renaming a document onto an existing file on another mount can destroy that existing file when the move/copy fails.

- Reproducibility:
  Consistently reproducible

### BUG-017: DOCX hidden text is displayed and copied as visible writing

- Environment and Preconditions:
  Use the fixed FocusWriter 1.9.0 Ubuntu/Xorg build. Prepare two valid DOCX files with `BEFORE PRIVATE AFTER`. In the target only, set the `PRIVATE` run property to standard OOXML `<w:vanish/>`; leave the control run visible. Both packages retain identical readable body text.

- Steps to Reproduce:
  1. Open `docx-hidden-control.docx` and `docx-hidden-target.docx` in the same FocusWriter instance, select all and copy each.
  2. Independently render both packages to PDF with LibreOffice 7.3.7.2 and extract the rendered text with `pdftotext`.

- Expected Behavior:
  The target’s hidden run should not be displayed or copied as visible writing in normal document view. The control should display `PRIVATE`.

- Basis for Expected Behavior:
  `w:vanish` is the OOXML hidden-text run property. The independently rendered control PDF contains `BEFORE PRIVATE AFTER`, whereas the target PDF contains only `BEFORE AFTER`; the only relevant XML difference is the hidden property.

- Actual Behavior:
  FocusWriter displayed and copied `BEFORE PRIVATE AFTER` from both packages, including the target’s hidden run. No save was attempted.

- Affected Workflow and User Impact:
  Hidden notes or drafting text in a DOCX become visible and selectable when read in FocusWriter. The observed visibility defect affects a DOCX run with the `w:vanish` property.

- Reproducibility:
  Consistently reproducible

### BUG-018: ODT hidden text style is displayed and copied as visible writing

- Environment and Preconditions:
  Use the fixed FocusWriter 1.9.0 Ubuntu/Xorg build. Prepare two valid compressed ODTs containing `BEFORE PRIVATE AFTER`. In the target, the `PRIVATE` span has an automatic text style with `text:display="none"`; the control uses a normal visible style. Both retain the same text content.

- Steps to Reproduce:
  1. Open `odt-hidden-control.odt` and `odt-hidden-target.odt` in the same FocusWriter instance, select all and copy each.
  2. Independently render both files to PDF with LibreOffice 7.3.7.2 and extract the rendered text with `pdftotext`.

- Expected Behavior:
  The target’s hidden span should not be displayed or copied as visible writing in normal view. The control should show `PRIVATE`.

- Basis for Expected Behavior:
  `text:display="none"` is a valid ODT text style property. The only relevant difference is that display property; LibreOffice renders `BEFORE PRIVATE AFTER` for the control and `BEFORE AFTER` for the target.

- Actual Behavior:
  FocusWriter displayed and copied `BEFORE PRIVATE AFTER` from both files, including the hidden-style target. No save was attempted.

- Affected Workflow and User Impact:
  Hidden drafting or editorial content in an ODT appears as ordinary text when read in FocusWriter. This is an ODT style reader defect; DOCX hidden-run and RTF hidden-text paths have separate artifacts and parser branches.

- Reproducibility:
  Consistently reproducible

### BUG-019: An ODT paragraph style named Header becomes a heading after saving

- Environment and Preconditions:
  Use the fixed FocusWriter 1.9.0 Ubuntu/Xorg build. Prepare two valid compressed ODTs containing the same ordinary `text:p` paragraph, `BEFORE AFTER`, with no outline-level attribute. The target paragraph style is named `Header`; the otherwise identical control style is named `BodyText`.

- Steps to Reproduce:
  1. Independently inspect both original `content.xml` files or convert them to flat ODT with LibreOffice and confirm both are `text:p`.
  2. Open each file in FocusWriter, copy the body, append ` EDIT_MARKER`, and save with Ctrl+S.
  3. Inspect `content.xml` in both saved files.

- Expected Behavior:
  Both files should remain ordinary `text:p` paragraphs after editing and saving. A style name that begins with `Head` should not create an outline level absent from the source document.

- Basis for Expected Behavior:
  Both original packages explicitly contain `text:p` and no outline level; LibreOffice 7.3.7.2 converts both to flat ODT retaining `text:p`. The `BodyText` control follows this behavior in the same FocusWriter GUI.

- Actual Behavior:
  Both files opened and copied `BEFORE AFTER`. After the same edit/save, the control wrote `<text:p text:style-name="Normal">BEFORE AFTER EDIT_MARKER</text:p>`, while the `Header` target wrote `<text:h text:outline-level="1" text:style-name="Heading-1">BEFORE AFTER EDIT_MARKER</text:h>`.

- Affected Workflow and User Impact:
  Editing a normal paragraph from an ODT with a style named `Header` silently changes its structural role to a level-one heading on save. Downstream outline and navigation tools can then treat that prose as a heading.

- Reproducibility:
  Consistently reproducible

### BUG-020: ODT child style normal font weight is saved as bold when its parent is bold

- Environment and Preconditions:
  Use the fixed FocusWriter 1.9.0 Ubuntu/Xorg build. The target is a valid compressed ODT where text style `ParentWeight` is bold and child style `ChildNormal` explicitly sets `fo:font-weight="normal"` for `NORMALWORD`. The matched control differs only in setting the parent to normal.

- Steps to Reproduce:
  1. Inspect the original `content.xml` in both attached ODTs and independently render them through LibreOffice 7.3.7.2.
  2. Open each ODT in the same FocusWriter GUI, confirm `BEFORE NORMALWORD AFTER`, append ` EDIT_MARKER`, and press Ctrl+S.
  3. Inspect the saved `content.xml` in each package.

- Expected Behavior:
  The explicit normal font weight on `ChildNormal` should override its inherited bold parent, and `NORMALWORD` should remain normal after saving.

- Basis for Expected Behavior:
  The original target and control both explicitly set the child to normal; LibreOffice renders `NORMALWORD` in the same normal font in both PDFs. The normal-parent control also remains ordinary text after the fixed GUI save.

- Actual Behavior:
  The target saved `NORMALWORD` in a `text:span` whose generated `T1` text properties set `fo:font-weight="bold"`; the matched control saved it as ordinary text without a bold span. Both originally copied as `BEFORE NORMALWORD AFTER`.

- Affected Workflow and User Impact:
  Editing and saving an ODT with a normal-weight text style derived from a bold parent silently changes that text to bold in the saved document. The observed effect is in the saved ODT.

- Reproducibility:
  Consistently reproducible

### BUG-021: DOCX import drops numbered-list labels while retaining list text

- Environment and Preconditions:
  Use the fixed FocusWriter 1.9.0 Ubuntu/Xorg build. The attached LibreOffice-generated `numbering-target.docx` contains `BEFORE`, two standard numbered paragraphs for `ALPHA` and `BETA`, then `AFTER`. The matched control has identical words with literal `1.` and `2.` prefix text.

- Steps to Reproduce:
  1. Render both attached DOCX files to PDF with LibreOffice 7.3.7.2 and inspect `word/document.xml` and `word/numbering.xml` in the target.
  2. Open the control and target in the same FocusWriter GUI, select all and copy each.
  3. Compare their visible list labels and clipboard text.

- Expected Behavior:
  The imported numbered list should retain visible `1.` and `2.` labels, or otherwise preserve those order cues in the accessible document text.

- Basis for Expected Behavior:
  The source target uses standard `w:numPr` entries and a numbering part, and LibreOffice renders `1. ALPHA` and `2. BETA`. The same FocusWriter GUI displays/copies literal labels in the matched control.

- Actual Behavior:
  The control displayed/copied `BEFORE\n1. ALPHA\n2. BETA\nAFTER`. The target displayed/copied `BEFORE\nALPHA\nBETA\nAFTER`; both number labels disappeared although the two list item words remained.

- Affected Workflow and User Impact:
  A writer importing a numbered DOCX list loses the visible order labels while reading or copying it.

- Reproducibility:
  Consistently reproducible

### BUG-022: RTF body outline level 9 becomes a sixth-level heading on save

- Environment and Preconditions:
  Use the fixed FocusWriter 1.9.0 Ubuntu/Xorg build. The attached valid target RTF has a paragraph marked `\outlinelevel9`, the body/no-outline value. The otherwise identical control omits that control word.

- Steps to Reproduce:
  1. Convert both original RTF files to flat ODT using LibreOffice 7.3.7.2 and confirm both paragraphs are ordinary `text:p`.
  2. Open each in the same FocusWriter GUI, copy the text, append ` EDIT_MARKER`, and save with Ctrl+S.
  3. Compare the resulting paragraph control words in both saved RTF files.

- Expected Behavior:
  Both should remain body paragraphs after editing and saving; `\outlinelevel9` should not be clamped to a heading level.

- Basis for Expected Behavior:
  The target explicitly uses the RTF body/no-outline level, and LibreOffice converts both original RTFs to ordinary `text:p`. The matched FocusWriter control saves as Normal.

- Actual Behavior:
  Both originals copied as `BEFORE AFTER`. The control saved the edited paragraph as `\pard\plain\s0`, while the target saved it as `\pard\plain\s6\outlinelevel5\fs16\b`, changing the same text to Heading 6.

- Affected Workflow and User Impact:
  Editing and saving an RTF body paragraph can silently give it heading structure and bold styling, changing its document outline.

- Reproducibility:
  Consistently reproducible

### BUG-023: ODT superscript with a size percentage is flattened on save

- Environment and Preconditions:
  Use the fixed FocusWriter 1.9.0 Ubuntu/Xorg build. The attached target is a valid compressed ODT with `RAISED` in a text span styled `style:text-position="super 58%"`. The matched control differs only by using `"super"`.

- Steps to Reproduce:
  1. Independently render both originals to PDF with LibreOffice 7.3.7.2 and confirm `RAISED` appears raised in each.
  2. Open each in the same FocusWriter GUI, append ` EDIT_MARKER`, and save with Ctrl+S.
  3. Compare `content.xml` in the resulting ODT packages.

- Expected Behavior:
  The percentage-qualified `super 58%` value should keep `RAISED` in superscript when the document is edited and saved.

- Basis for Expected Behavior:
  Both original ODTs explicitly request superscript; LibreOffice renders `RAISED` raised in both, and the matched simple `super` control remains superscript after FocusWriter saves it.

- Actual Behavior:
  The control saved a `RAISED` span with generated `style:text-position="super"`; the target saved `BEFORE RAISED AFTER EDIT_MARKER` as ordinary paragraph text with no `text-position` style.

- Affected Workflow and User Impact:
  Superscript notation in an ODT that specifies a size percentage is silently flattened during editing and saving, affecting mathematical and scientific text. The observed effect is in the saved package.

- Reproducibility:
  Consistently reproducible

### BUG-024: DOCX default paragraph style bold is lost unless the paragraph names that style

- Environment and Preconditions:
  Use the fixed FocusWriter 1.9.0 Ubuntu/Xorg build. Both attached valid DOCX packages define `Normal` as the default paragraph style with `w:b` run property. The target paragraph omits `w:pStyle` and relies on that default; the otherwise identical control explicitly uses `w:pStyle w:val="Normal"`.

- Steps to Reproduce:
  1. Render both original DOCX packages to PDF with LibreOffice 7.3.7.2 and confirm both display bold `BEFORE AFTER`.
  2. Open each in the same FocusWriter GUI, append ` EDIT_MARKER`, and save.
  3. Compare `word/document.xml` in the saved packages.

- Expected Behavior:
  Both paragraphs should inherit the default bold Normal style and retain bold formatting after the edit/save, whether or not they explicitly name Normal.

- Basis for Expected Behavior:
  The source style marks Normal as the default and defines `w:b`; LibreOffice renders both originals bold, and the matched explicit-style FocusWriter control preserves bold in its saved document.

- Actual Behavior:
  The control saved the edited paragraph with `w:b` run formatting. The target saved the same words with no `w:b`, losing the default style weight.

- Affected Workflow and User Impact:
  Opening, editing and saving a DOCX whose paragraphs rely on a bold default style can silently remove that formatting. The observed change is in the saved DOCX XML; a third-party render of that saved package was not performed.

- Reproducibility:
  Consistently reproducible

### BUG-025: RTF CP932 two-byte hex escapes lose a Japanese character on import

- Environment and Preconditions:
  Use the fixed FocusWriter 1.9.0 Ubuntu/Xorg build. The attached target RTF declares `\ansicpg932` and uses the CP932 byte escapes `\'82\'a0` for Japanese `あ`; the same-content control uses `\u12354?`.

- Steps to Reproduce:
  1. Export both attached RTFs to UTF-8 text with LibreOffice 7.3.7.2 and confirm each contains `BEFORE あ AFTER`.
  2. Open each RTF in the same FocusWriter GUI, select all and copy.
  3. Compare the clipboard text and visible document.

- Expected Behavior:
  The two CP932 byte escapes should be decoded together as `あ`, giving the same text as the Unicode escape control.

- Basis for Expected Behavior:
  The RTF explicitly declares CP932, whose byte pair `82 A0` encodes `あ`. LibreOffice independently decodes both originals to identical UTF-8 text, and the fixed GUI handles the Unicode control correctly.

- Actual Behavior:
  The control displayed/copied `BEFORE あ AFTER`; the CP932 hex-escape target displayed/copied `BEFORE  AFTER`, silently losing the character.

- Affected Workflow and User Impact:
  Importing RTF documents that use CP932 hex byte escapes can silently omit Japanese writing from the editor and clipboard. No post-import save was tested.

- Reproducibility:
  Consistently reproducible

### BUG-026: A combining accent splits one Unicode word into two in the word counter

- Environment and Preconditions:
  Use the fixed FocusWriter 1.9.0 Ubuntu/Xorg build with the status bar visible. The target text is Unicode NFD `nai` + U+0308 combining diaeresis + `ve`; the control is NFC `naïve`. Unicode NFC normalization makes both strings identical.

- Steps to Reproduce:
  1. Paste the NFC control into a new document, move the pointer to reveal the status bar, and read Words.
  2. Paste the NFD target into another new document in the same GUI and read Words.
  3. Select all and copy each to confirm the pasted code points were preserved.

- Expected Behavior:
  Both canonical forms of the same written word should count as one word. The combining diaeresis is part of the word, not a word separator.

- Basis for Expected Behavior:
  Unicode NFC normalization maps both exact clipboard strings to the same text. They render as the same word, and the matched NFC control counts one.

- Actual Behavior:
  The NFC control status bar showed `Words: 1`; the NFD target showed `Words: 2`. The corresponding screenshots and exact code-point/clipboard observations are preserved.

- Affected Workflow and User Impact:
  Writers using decomposed accented text can receive inflated word totals and inaccurate progress against word goals. The text itself remained intact; this report concerns only counting.

- Reproducibility:
  Consistently reproducible

### BUG-027: A valid DOCX with a relocated main part opens as an empty document

- Environment and Preconditions:
  Use the fixed FocusWriter 1.9.0 Ubuntu/Xorg build. The attached target is a valid OPC DOCX: `_rels/.rels` points to `word/main.xml`, `[Content_Types].xml` declares that main part, and `word/main.xml` has the same body XML as the matched `word/document.xml` control.

- Steps to Reproduce:
  1. Inspect the target package relationship and content type, then export both packages to text with LibreOffice 7.3.7.2.
  2. Open the control and target in the same FocusWriter GUI.
  3. Select all and copy after placing a clipboard sentinel before each check.

- Expected Behavior:
  FocusWriter should read the package-designated main document and show `BEFORE AFTER`, or give a clear unsupported-package error rather than presenting valid content as blank.

- Basis for Expected Behavior:
  The target package follows OPC relationships and content types, and its main XML equals the control main XML byte for byte. LibreOffice exports `BEFORE AFTER` from both packages.

- Actual Behavior:
  The control opened and copied `BEFORE AFTER`. The relocated target opened under its correct filename with a blank editor; Ctrl+A/Ctrl+C left the clipboard sentinel unchanged.

- Affected Workflow and User Impact:
  A valid DOCX with a correctly related relocated main part appears to contain no writing in FocusWriter. No post-import save or destructive action was tested. The observed blank view concerns a valid relocated-main package.

- Reproducibility:
  Consistently reproducible

- Additional Observation:
  Copy `docx-missing-main.docx` and `docx-prefix-w.docx` from `/opt/swe-gui/fixtures/focuswriter/` to a user-writable working directory; do not modify the installed originals. For the relocated-main-part comparison, copy `docx-main-control.docx` and `docx-main-relocated.docx` from the same fixture directory.

For the malformed-input case, the target DOCX ZIP contains `[Content_Types].xml` and `_rels/.rels` pointing to `word/document.xml`, but that required main part is absent. First open `docx-prefix-w.docx` and confirm its marker text. Dismiss any prior warning, close the target tab, then reopen `docx-missing-main.docx` through File > Open. The target appears as an empty editor without a new warning; Ctrl+A/Ctrl+C leaves `CLIPBOARD_SENTINEL` unchanged. A file missing its required document body should produce clear failed/corrupt-open feedback rather than the same successful-looking editor state as an empty document. The observed effect is missing error feedback and ambiguity between an unreadable import and an intentionally empty document. The target has no valid main-part content to recover; no save, overwrite or data loss is claimed. Reproducibility: Consistently reproducible for this malformed-input case.

### BUG-028: Rename clears unsaved changes after its follow-on save fails

- Environment and Preconditions:
  Use the fixed FocusWriter 1.9.0 Ubuntu/Xorg build and disposable test TXT files on one ordinary filesystem. Open `rename-dirty-target-source.txt` while readable, append ` NEW_MARKER`, then set that source file to mode 000. A writable source with the same edit is the matched control.

- Steps to Reproduce:
  1. Confirm the target tab shows an unsaved `*`; ignore the File Changed prompt caused by chmod.
  2. Use File > Rename to a new, nonexistent path in the same directory. Acknowledge the Unable to save error.
  3. Inspect the new file and tab title, then close with Ctrl+W and reopen the new path.
  4. Repeat the edit/rename on the writable control.

- Expected Behavior:
  After the follow-on save fails, the edited document should remain marked unsaved and prompt before closing, or the edit should be preserved on disk. Renaming alone must not declare the failed edit saved.

- Basis for Expected Behavior:
  The application itself reports Unable to save, the destination file still contains the old marker, and the writable control successfully saves the same ` NEW_MARKER` edit during Rename.

- Actual Behavior:
  The target source path disappeared and the new path retained only `TARGET_OLD_MARKER` (mode 000 before restoration). The GUI displayed Unable to save but then showed `rename-dirty-target-dest.txt` without `*`. Clipboard immediately before closing still contained `TARGET_OLD_MARKER NEW_MARKER`; Ctrl+W closed without a save prompt, and reopening the new path yielded only `TARGET_OLD_MARKER`. The control destination contained `CONTROL_OLD_MARKER NEW_MARKER`.

- Affected Workflow and User Impact:
  If Rename succeeds but its subsequent save fails, FocusWriter clears the modified state and a normal close discards the unsaved writing.

- Reproducibility:
  Consistently reproducible

### BUG-029: ODT default paragraph style bold is lost on edit and save

- Environment and Preconditions:
  Use the fixed FocusWriter 1.9.0 Ubuntu/Xorg build. Both attached valid ODTs define a bold `style:default-style` for paragraph text. The target `text:p` has no style-name and relies on that default; the control explicitly names an equivalent bold paragraph style.

- Steps to Reproduce:
  1. Render both original ODT packages to PDF with LibreOffice 7.3.7.2 and confirm both display bold `BEFORE AFTER`.
  2. Open each in the same FocusWriter GUI, append ` EDIT_MARKER`, and save with Ctrl+S.
  3. Compare `content.xml` in both saved packages.

- Expected Behavior:
  An unstyled paragraph should inherit the ODT default paragraph text properties and retain its bold weight after editing and saving.

- Basis for Expected Behavior:
  The target `styles.xml` explicitly defines default paragraph bold; LibreOffice renders both originals bold, and the matched explicit-style control preserves bold in the same fixed GUI.

- Actual Behavior:
  The control saved `BEFORE AFTER EDIT_MARKER` in a generated text span with `fo:font-weight="bold"`. The target saved the same words as plain paragraph text with no bold style.

- Affected Workflow and User Impact:
  Editing and saving an ODT that relies on default paragraph styling silently strips bold formatting. This ODT reader skips `style:default-style`.

- Reproducibility:
  Consistently reproducible

### BUG-030: ODT footnote body is flattened into main text on import and save

- Environment and Preconditions:
  Use the fixed FocusWriter 1.9.0 Ubuntu/Xorg build. The attached target is a valid ODT with a `text:note` footnote inside a body paragraph; the note body contains `FOOTNOTE_MARKER`. The matched control has the same main paragraph without a note.

- Steps to Reproduce:
  1. Inspect the original ODT `content.xml` and render both originals through LibreOffice 7.3.7.2. Confirm the target footnote appears below the main paragraph.
  2. Open each ODT in the fixed FocusWriter GUI; select all and copy the text.
  3. In the target, append ` EDIT_MARKER`, save with Ctrl+S, inspect its `content.xml`, and render the saved package in LibreOffice.

- Expected Behavior:
  A footnote should retain its separate note structure and page-foot placement after editing and saving. If FocusWriter cannot preserve footnotes, it should warn before a save that irreversibly flattens them.

- Basis for Expected Behavior:
  The original target contains a standard `text:note/text:note-body` structure. LibreOffice renders `FOOTNOTE_MARKER` in a distinct footnote area, while the no-note control contains and copies only `BEFORE AFTER`.

- Actual Behavior:
  The no-note control copied `BEFORE AFTER`. The target copied `BEFORE 1FOOTNOTE_MARKER AFTER` as ordinary inline text. After editing and saving, its ODT contained no `text:note`; the only paragraph was `BEFORE 1FOOTNOTE_MARKER AFTER EDIT_MARKER`. LibreOffice rendered the saved text inline with no footnote.

- Affected Workflow and User Impact:
  An author editing an ODT in FocusWriter can unknowingly destroy footnote placement and semantics when saving. The footnote content is relocated and its note structure is removed.

- Reproducibility:
  Consistently reproducible
