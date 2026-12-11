# Bug QA Report

## Basic Information

**Software Under Test:** Poedit

**Software Version:** 3.6.3, source build pinned to commit c4fe890ef72c8c8cbc6b9b8cc1784dba10447798

**Shared Test Environment:** Ubuntu 22.04.3 LTS x86_64, Linux 5.15.0-100-generic, Xorg 1920 by 1080, wxWidgets 3.2.6, GTK 3.24.33, WebKitGTK 2.50.4, en_US.UTF-8. The application/test process used TZ=UTC; the desktop clock displayed approximately UTC+08; the system and desktop session IANA timezones are unknown because neither was independently recorded.

## Bug List

### BUG-001: Code Occurrences cannot display an existing source file referenced without a line number

**Verification Method:** execution in the test virtual machine

**Environment and Preconditions:**

Use the pinned Poedit 3.6.3 source build. Put no-line.po and an existing src/main.gd in the same directory tree; the catalog's translated Main menu entry has the reference #: src/main.gd. For the normal control, with-line.po contains the same entry and uses #: src/main.gd:1. Both catalogs use the same 39-byte source file.

**Steps to Reproduce:**

1. Open with-line.po in Poedit, select Main menu, right-click the row and choose src/main.gd:1 under Code Occurrences. Confirm that the source lines appear.
2. In the same running Poedit, open no-line.po with Ctrl+O, select Main menu, right-click the row and choose src/main.gd under Code Occurrences.
3. Inspect the Code Occurrences pane and the Open in Editor button.

**Expected Behavior:**

The existing src/main.gd should be displayed or openable for a PO source reference that omits the line number.

**Basis for Expected Behavior:**

GNU gettext's PO file reference syntax permits either file_name:line_number or file_name alone. Poedit's context menu exposes the no-line reference as a Code Occurrences item, and the line-number control opens the same existing file.

**Actual Behavior:**

The line-number control displayed `extends Node` and `const LABEL = "Main menu"` in the source pane, with Open in Editor enabled. For the no-line reference, the Code Occurrences window reported `Source code not found` for `src/main.gd`, displayed no source lines, and disabled Open in Editor, despite listing one occurrence.

**Affected Workflow and User Impact:**

A translator using Code Occurrences cannot inspect the referenced source for this valid no-line PO entry, although the same file is accessible when the reference includes :1.

**Reproducibility:**
  Consistently reproducible

### BUG-002: Ctrl+K clears the catalog row but leaves the old translation in the editor

**Verification Method:** execution in the test virtual machine

**Environment and Preconditions:**

Use the pinned Poedit 3.6.3 Linux desktop build. Open ctrlk-retest.po, which has one translated Main menu entry with msgstr "Menu principal". Select that entry.

**Steps to Reproduce:**

1. Open ctrlk-retest.po in Poedit and verify that the selected row and translation editor both display "Menu principal".
2. With the catalog entry selected, press Ctrl+K once.
3. Compare the selected row, translated count and translation editor without changing selection.

**Expected Behavior:**

Clearing the selected translation should immediately clear both the catalog row and its editor field, so the displayed entry state is consistent.

**Basis for Expected Behavior:**

Ctrl+K actually clears the selected catalog translation and decrements the translated count to zero. The editor is the editable view of that same selected entry; a stale value in that view conflicts with the catalog state and can mislead subsequent editing.

**Actual Behavior:**

The row translation became blank and the footer changed from Translated: 1 of 1 to 0 of 1, while the translation editor continued to show "Menu principal" for the selected Main menu entry.

**Affected Workflow and User Impact:**

A translator cannot tell from the editor that the translation was removed and may continue editing against stale content.

**Reproducibility:**
  Consistently reproducible

### BUG-003: Long translator notes cannot be scrolled to their later instructions

**Verification Method:** execution in the test virtual machine

**Environment and Preconditions:**

Use the pinned Poedit 3.6.3 Linux desktop build on a 1920 by 1080 Xorg display. Open long-notes.po. Its Short control entry has a one-line translator note; Long note target has a note with numbered instruction lines 001 through 070. Use a 1400 by 900 Poedit window.

**Steps to Reproduce:**

1. Select Short control and confirm its complete note is visible under Notes for translators.
2. Select Long note target and inspect the same sidebar. The first numbered lines appear, but the note extends below the window.
3. Place the pointer inside the notes sidebar and scroll downward with the mouse wheel 25 times. Inspect whether later numbered lines become visible.

**Expected Behavior:**

The notes sidebar should scroll to later instructions, including line 070, so the translator can read the whole note.

**Basis for Expected Behavior:**

Poedit presents the catalog's translator note under Notes for translators for the selected message. The fixture contains 70 numbered instruction lines, while the same pane displays the complete short-note control. A translator must be able to reach the note's later instructions through the displayed pane or another available control to use this catalog content.

**Actual Behavior:**

The short note was shown in full. The long note displayed only its first approximately 14 numbered lines at the bottom of the available sidebar. After 25 downward wheel events over the sidebar, its visible pixels were unchanged and line 070 remained inaccessible in the tested route.

**Affected Workflow and User Impact:**

A translator using the sidebar cannot read the later instructions for this catalog entry, so work that depends on those instructions is interrupted.

**Reproducibility:**
  Consistently reproducible

### BUG-004: Valid Bangla sentence-ending danda triggers a false punctuation warning

**Verification Method:** execution in the test virtual machine

**Environment and Preconditions:**

Use the pinned Poedit 3.6.3 build on the Ubuntu/Xorg desktop. Open bengali-terminator.po, whose language header is bn. The target entry has source “Hello.” and Bangla translation “নমস্কার।” (ending in U+0964). The same file has a control entry ending in an ASCII period.

**Steps to Reproduce:**

1. Open bengali-terminator.po in Poedit and select Hello.
2. Read the warning in the translation editor and the warning state of the selected list row.
3. Select Good morning. in the same catalog and compare its warning state.

**Expected Behavior:**

The normal Bangla sentence-ending danda should be accepted as the translation equivalent of the English full stop, without marking the translation as a punctuation error.

**Basis for Expected Behavior:**

The target-language header identifies Bangla, for which danda (U+0964) is the standard sentence terminator. The saved source body of issue #933 describes this exact language rule. The same-file period control confirms that the check specifically compares ending punctuation.

**Actual Behavior:**

For Hello., Poedit displayed “The translation ends with ‘।’ but the source text ends with ‘.’.” and marked the row with a warning icon. The same-language control Good morning. ending in a period showed no warning.

**Affected Workflow and User Impact:**

The warning sends a translator to review a valid Bangla sentence and adds false positives to translation QA.

**Reproducibility:**
  Consistently reproducible

### BUG-005: Delete before a displayed newline escape leaves a stray n in the saved translation

**Verification Method:** execution in the test virtual machine

**Environment and Preconditions:**

Use the pinned Poedit 3.6.3 Linux/Xorg build. Open the unchanged escape-delete.po catalog. Its first French translation is `Premiere ligne\nSeconde ligne`; the second entry `Plain line` has the ordinary translation `Ligne simple` for a deletion control.

**Steps to Reproduce:**

1. Open escape-delete.po, select the first entry, click its translation editor, press Home then End, and move Left twice so the caret is immediately before the visible red `\n` at the end of the first displayed line.
2. Press Delete once, inspect the editor, save with Ctrl+S, and inspect the saved msgstr in the PO file.
3. For the control, open a fresh copy of the same original catalog, select Plain line, put the caret at the beginning of `Ligne simple`, press Delete once, save, and inspect the saved msgstr.

**Expected Behavior:**

Deleting at the displayed newline escape should remove that logical newline without leaving part of its visual `\n` notation as translation text. Ordinary Delete should remove one ordinary character.

**Basis for Expected Behavior:**

The PO input stores a newline as the single escaped sequence `\n`, and Poedit displays that newline with a colored `\n` marker. The marker represents the newline in the translation, not two independent user text characters. The same editor's ordinary-character control establishes that Delete reaches the selected text.

**Actual Behavior:**

After one Delete before the marker, the editor showed `Premiere lignen` on the first line and `Seconde ligne` on the next. The saved PO contained `Premiere lignen\n` followed by `Seconde ligne`: the backslash of the displayed marker disappeared, a literal n was inserted, and the newline remained. In the ordinary control, `Ligne simple` became `igne simple` in both editor and saved PO.

**Affected Workflow and User Impact:**

A translator attempting to remove a line break can silently corrupt the translated text with an extra n while retaining the break, requiring manual repair before saving or delivery.

**Reproducibility:**
  Consistently reproducible

- Additional Observation:
  In the pinned GUI, placing the caret at the start of the second displayed translation line and pressing Home then Backspace joined the displayed lines, but the literal newline escape remained and the first save retained the original translation. A following Q edit saved normally.

### BUG-006: Translated ICU plural-branch text is falsely reported as a missing placeholder

**Verification Method:** execution in the test virtual machine

**Environment and Preconditions:**

Use the pinned Poedit 3.6.3 Linux/Xorg build. Open icu-branch-control.po. Its French target translates only the literal branch words in `{VAR_PLURAL, plural, =1 {project} other {projects}}` to `projet` and `projets`; its second entry is an unchanged control.

**Steps to Reproduce:**

1. Open icu-branch-control.po in Poedit and select translated branch target.
2. Read the validator message above the translation editor and note the row warning icon.
3. Select unchanged branch control in the same catalog and compare its warning state.

**Expected Behavior:**

Translating the literal words inside the two plural branches while retaining `VAR_PLURAL`, `=1`, and `other` should not produce a missing-placeholder warning.

**Basis for Expected Behavior:**

ICU MessageFormat plural syntax uses `VAR_PLURAL` as the argument and `=1`/`other` as selectors; the words enclosed by each branch delimiter are message text to translate. The fixture preserves the variable and selectors in both rows.

**Actual Behavior:**

The translated target displayed “Placeholder “{projects}” is missing from translation.” and had a warning icon. The unchanged control had no warning in the same GUI session. `{projects}` in this input is the other-branch text, not an argument missing from the French translation.

**Affected Workflow and User Impact:**

A translator receives a false validation error for valid translated plural text and may be pushed to keep the English branch words.

**Reproducibility:**
  Consistently reproducible

- Additional Observation:
  The #861 ICU plural XLIFF input reported missing placeholder {projects} while the ordinary placeholder control did not. This is an input variant of BUG-006, not a spacing failure.

### BUG-007: A visible literal backslash escape is saved as a control character in PO and XLIFF

**Verification Method:** execution in the test virtual machine

**Environment and Preconditions:**

Use the pinned Poedit 3.6.3 Linux/Xorg build. Open bell-escape-zh.po, whose source text is the literal two-character sequence \a and whose translation is empty. Use a fresh copy of that PO file for the control. The XLIFF variant uses xliff-backslash-f.xlf with an empty target and a separate fresh control copy.

**Steps to Reproduce:**

1. Select the \a entry, click the translation editor, type one backslash followed by a, and save the file.
2. Inspect the saved msgstr and compile the PO with GNU msgfmt; look up the source literal backslash+a in the MO output.
3. Open the fresh control copy, type two backslashes followed by a, save, compile, and compare the lookup bytes.
4. For the XLIFF variant, open xliff-backslash-f.xlf, type locale\fr into the empty target, save and parse the XML; then type two backslashes before f in a fresh control copy, save and parse it.

**Expected Behavior:**

Typing the same visible two-character text shown in the source should produce a literal backslash+a translation, or the editor should make escape interpretation unambiguous before saving. The same literal-path expectation applies to locale\fr in XLIFF, which must remain valid XML text.

**Basis for Expected Behavior:**

The PO source encodes literal backslash+a as \\a, and the runtime string represented by those source bytes is [0x5c, 0x61]. A translation that visually matches the source should not silently become a different control character. GNU gettext PO syntax gives \a the BEL escape meaning. The archived body of Poedit issue #730 describes this exact source/translation mismatch and expects the saved msgstr to preserve the literal sequence. XML 1.0 cannot contain a U+000C character reference; a literal backslash is ordinary XML text. This makes the saved XLIFF validity directly checkable.

**Actual Behavior:**

Poedit's target editor displayed \a after typing one backslash and a, yet the saved PO used msgstr "\a"; GNU msgfmt/gettext decoded it to BEL [0x07]. The fresh control with two typed backslashes saved as "\\a" and decoded to the expected literal [0x5c, 0x61]. In the XLIFF variant, the GUI showed locale\fr but saved locale&#12;r; XML ElementTree rejected it as an invalid character reference. The two-backslash control saved literal locale\fr and parsed.

**Affected Workflow and User Impact:**

A translator trying to preserve a literal backslash+a may ship a BEL control character while the editor shows the same visible text as the source. The same escape behavior can make an XLIFF file invalid for downstream XML consumers.

**Reproducibility:**
  Consistently reproducible

### BUG-008: Updating a PHP/PHTML catalog drops the PHTML source reference for a shared message

**Verification Method:** execution in the test virtual machine

**Environment and Preconditions:**

Use the pinned Poedit 3.6.3 Linux/Xorg build. Place catalog.po, test.php, and test.phtml from fixtures/php-extract in one directory. The catalog searches that directory and lists translate as an extraction keyword. Both PHP files use translate on this_should_be_translated; each also has a distinct control message.

**Steps to Reproduce:**

1. Open catalog.po in Poedit, choose Update from Code, accept the three new strings, and save the catalog.
2. Inspect the source references of this_should_be_translated and the distinct phtml_only_target entry in the saved PO.
3. Add test2.php from the same fixture directory, run Update from Code again, accept the result, save, and compare the shared message references with GNU xgettext 0.21 on the same three source files and keyword.

**Expected Behavior:**

The shared message should retain test.php:2 and test.phtml:3 as source occurrences; after the second update, it should also retain test2.php:2.

**Basis for Expected Behavior:**

Both source files contain a translate call with the same literal message ID. GNU xgettext extracts all three locations from the same input files, and Poedit extracts the distinct message in test.phtml, establishing that the file is in scope.

**Actual Behavior:**

The first Poedit-saved PO listed only test.php:2 for this_should_be_translated, despite extracting phtml_only_target from test.phtml:4. After adding test2.php, the saved PO listed test.php:2 and test2.php:2 but still omitted test.phtml:3. GNU xgettext listed all three occurrences.

**Affected Workflow and User Impact:**

A translator viewing code occurrences for a shared message loses a real PHTML usage site and its source context.

**Reproducibility:**
  Consistently reproducible

- Additional Observation:
  A related PHTML input produced this same result: unique PHTML content was extracted, while its shared-message occurrence was omitted.

### BUG-009: Opening and saving adjacent quoted PO strings inserts literal quotation marks

**Verification Method:** execution in the test virtual machine

**Environment and Preconditions:**

Use the pinned Poedit 3.6.3 Linux/Xorg build and adjacent-po-strings.po. Its target has msgstr "Ola " "Mundo!" on one line; the same file has a standard multiline control yielding the same intended text. GNU msgfmt 0.21 accepts the original catalog.

**Steps to Reproduce:**

1. Compile the original adjacent-po-strings.po with GNU msgfmt 0.21 and decode it with msgunfmt; confirm that both entries yield Ola Mundo!.
2. Open that original file in Poedit, select Adjacent target and Multiline control, and compare the list and editor text.
3. Without editing either translation, press Ctrl+S, inspect the saved PO, then compile and decode it again.

**Expected Behavior:**

Adjacent quoted PO fragments on the same line should concatenate to Ola Mundo!, and a no-edit save should preserve that translated value.

**Basis for Expected Behavior:**

GNU gettext msgfmt 0.21 compiles the exact original PO without error and decodes both the adjacent-token target and the standard multiline control to the same Ola Mundo! string. Preserving a valid catalog's translated value on a no-edit save is a basic data integrity requirement.

**Actual Behavior:**

Poedit displayed Adjacent target as Ola " "Mundo! while Multiline control displayed Ola Mundo!. After Ctrl+S, the target's saved msgstr contained escaped literal quotes ("Ola \" \"Mundo!"); compiling the saved catalog yielded Ola " "Mundo!. The control remained Ola Mundo!.

**Affected Workflow and User Impact:**

A translator can unknowingly change shipped text by merely opening and saving a valid PO catalog; the translation gains unwanted quotation marks.

**Reproducibility:**
  Consistently reproducible

### BUG-010: Saving a PO catalog discards Elixir gettext custom flags

**Verification Method:** execution in the test virtual machine

**Environment and Preconditions:**

Use the pinned Poedit 3.6.3 Linux/Xorg build and elixir-flags-preservation.po. Its Settings and Password entries carry the Elixir gettext flags elixir-autogen and elixir-format; Password also carries fuzzy. Both entries have ordinary extracted comments. GNU msgfmt 0.21 accepts the original file.

**Steps to Reproduce:**

1. Open the original elixir-flags-preservation.po in Poedit; confirm the Settings row and its Elixir Format label.
2. Without changing either translation, press Ctrl+S and inspect the saved PO flag/comment lines for Settings and Password.
3. Compare the saved lines with the original file, including the fuzzy flag and extracted-comment controls.

**Expected Behavior:**

A no-edit save should retain the Elixir custom flags on both entries, along with fuzzy and the ordinary extracted comments.

**Basis for Expected Behavior:**

The original file contains valid PO flag comment lines accepted by GNU msgfmt 0.21. Poedit itself recognizes Elixir Format in the opened file. Preserving metadata on a no-edit save is necessary for a catalog to remain usable by the tooling that owns those flags.

**Actual Behavior:**

The original Settings entry had '#, elixir-autogen, elixir-format', and Password had '#, elixir-autogen, elixir-format, fuzzy'. After Poedit Ctrl+S, Settings had no flag line and Password retained only '#, fuzzy'. Both ordinary '#.' comments survived. The open GUI still showed Elixir Format for Settings after the save.

**Affected Workflow and User Impact:**

A translator can silently strip Elixir gettext autogen and format metadata by saving a catalog, causing unwanted source changes and potentially affecting later extraction or format handling.

**Reproducibility:**
  Consistently reproducible

### BUG-011: Validation accepts a translated XLIFF ICU entry after its inline code is lost

**Verification Method:** execution in the test virtual machine

**Environment and Preconditions:**

Use the pinned Poedit 3.6.3 Linux/Xorg build. Open icu-inline.xlf, an XLIFF 1.2 file whose English source contains one <x id="ICU"> inline code and whose French target is empty. A separate icu-inline-preserved-control.xlf has the same kind of source and a pre-existing target <x> code.

**Steps to Reproduce:**

1. Select the ICU entry in icu-inline.xlf, click its empty translation editor, type 'Il y a {count, plural, =1 {1 personne} other {{{count}} personnes}}.', and save with Ctrl+S.
2. Inspect the saved XLIFF target as XML and compare its x children with those of the source.
3. Click Validate in the same fixed Poedit GUI. For control, add ordinary text to the pre-existing-inline-code target in icu-inline-preserved-control.xlf, save, and inspect its target x child.

**Expected Behavior:**

The translated target should retain the source's ICU inline code, or Poedit should flag the missing code instead of declaring the translation ready.

**Basis for Expected Behavior:**

XLIFF's x element is an inline code, not ordinary display text. The source has one such code, and the separately edited control demonstrates that Poedit can retain a target x code. The archived issue #720 supplies an Angular ICU example and expects the translated target to contain the corresponding x element.

**Actual Behavior:**

The saved target displayed the ICU expression as plain text but contained zero x children; its source retained one. Poedit Validate reported 'No problems with the translation found' and 'The translation is ready for use, but 1 entry is not translated yet.' That other entry was separate from the translated ICU target. The edited control target retained its one x child.

**Affected Workflow and User Impact:**

A translator can deliver an XLIFF target with missing inline structure while Poedit reports a clean validation result. Downstream consumers that require the inline ICU code may reject or misinterpret the entry.

**Reproducibility:**
  Consistently reproducible

### BUG-012: Update from Code skips a PHP message after an indented HEREDOC

**Verification Method:** execution in the test virtual machine

**Environment and Preconditions:**

Use the pinned Poedit 3.6.3 Linux/Xorg build. Put php-heredoc/catalog.po, indented.php and flush.php in one directory. The catalog searches that directory for __ calls. Each PHP file has one message before and one after a HEREDOC; indented.php uses a PHP 7.3 indented closing marker, while flush.php uses a flush-left marker.

**Steps to Reproduce:**

1. Open catalog.po in Poedit and choose Update from Code or Extract from sources; confirm the base path and search path point to the fixture directory.
2. Accept the update result, save the catalog, and inspect the four expected message IDs.
3. For comparison, run GNU xgettext 0.21 with --language=PHP --keyword=__ on the same two source files.

**Expected Behavior:**

Both __ calls in each PHP file should be extracted, including after_indented_heredoc after the PHP 7.3 indented HEREDOC terminator.

**Basis for Expected Behavior:**

The call after the HEREDOC is a distinct __ string in the supplied source. The same extraction settings find the call before that HEREDOC and both calls around the flush-left control, so a missing fourth entry is not explained by a wrong directory or keyword.

**Actual Behavior:**

Poedit reported three new strings and saved before_indented_heredoc, before_flush_heredoc and after_flush_heredoc, but not after_indented_heredoc. Direct GNU xgettext 0.21 on the exact inputs also omitted only the post-indented-HEREDOC message.

**Affected Workflow and User Impact:**

A translator updating the catalog in Poedit never receives a source message placed after an indented HEREDOC. The observed gap is shared with the installed GNU gettext PHP extractor used for comparison.

**Reproducibility:**
  Consistently reproducible

### BUG-013: An entry with two format flags hides the format named in its validation error

**Verification Method:** execution in the test virtual machine

**Environment and Preconditions:**

Use the pinned Poedit 3.6.3 Linux/Xorg build. Open multi-format-hidden-error.po. The first German entry declares gcc-internal-format and gfc-internal-format; its translation contains %<mit%>, which GNU msgfmt 0.21 rejects for GFC. The companion multi-format-flags.po retains both flags with a valid two-%s translation and includes a one-flag control entry.

**Steps to Reproduce:**

1. Open multi-format-hidden-error.po, select the first entry and read the format label beside Source text.
2. Read its inline translation error and click Validate to inspect the result.
3. Open multi-format-flags.po and validate its valid two-format entry; compare with the one-flag entry and GNU msgfmt -c output for the target.

**Expected Behavior:**

When an entry declares two format types and validation reports a GFC error, the selected entry should reveal that it is also a GFC format string.

**Basis for Expected Behavior:**

The target PO explicitly lists gcc-internal-format and gfc-internal-format. Both Poedit and GNU msgfmt identify the invalid translation as a GFC internal format error. The format label is the translator-facing explanation of the validation rules for the selected entry.

**Actual Behavior:**

The selected target header shows only “Gcc-internal Format,” while Poedit says “msgstr is not a valid GFC internal format string” and Validate reports one issue. The otherwise valid two-format control validates cleanly.

**Affected Workflow and User Impact:**

A translator sees an error for a format type absent from the visible entry label and must inspect the raw PO flags to understand why the entry failed validation.

**Reproducibility:**
  Consistently reproducible

### BUG-014: A proper name in translator-credits receives a false lowercase warning

**Verification Method:** execution in the test virtual machine

**Environment and Preconditions:**

Use the pinned Poedit 3.6.3 Linux/Xorg build and translator-credits-case.po. Its French translator-credits translation is the proper name Alice Dupont. A second entry The translators has the identical translation as a control.

**Steps to Reproduce:**

1. Open translator-credits-case.po and select translator-credits. Read the yellow warning above the translation editor and the warning icon in the row.
2. Click Validate and record the dialog result. Close the dialog and select The translators with the same Alice Dupont target.
3. Compare the warning state of the two entries without changing the translations.

**Expected Behavior:**

The conventional translator-credits key may contain a list of translators’ proper names, so uppercase Alice should not trigger a warning to start lowercase.

**Basis for Expected Behavior:**

The full archived PR #910 discussion identifies translator-credits as a common GNOME translation key filled with proper names. The maintainer objected to the proposed special-case implementation and said checks like this could be considered. The same fixed-GUI catalog accepts the identical proper name when the source is a normal uppercase phrase.

**Actual Behavior:**

The translator-credits row has a yellow icon and says “The translation should start with a lowercase character.” The ordinary control row has no warning. Validate says “No problems with the translation found,” showing that this is an in-row heuristic warning, not a validation error.

**Affected Workflow and User Impact:**

A translator can be misled into lowercasing a person’s name or must repeatedly dismiss a false warning while editing credits.

**Reproducibility:**
  Consistently reproducible

### BUG-015: A non-atomic PO update can leave a partial catalog in memory and saving discards the remaining translations

**Verification Method:** execution in the test virtual machine

**Environment and Preconditions:**

Use the pinned Poedit 3.6.3 Ubuntu/Xorg build. Work on a disposable copy of reload-initial.po (5000 translated entries), with reload-partial.po (100 entries) and reload-final.po (5001 entries) in the same test directory. The complete final PO compiles with GNU msgfmt. No edits are pending in Poedit before the external update.

**Steps to Reproduce:**

1. Open the disposable initial catalog as reload-active.po in Poedit and verify Translated: 5000 of 5000.
2. As a normal control, write reload-final.po to a temporary file and atomically replace reload-active.po with mv. Wait three seconds and verify that Poedit shows 5001 of 5001.
3. Reset reload-active.po atomically to the initial catalog and verify the GUI is back at 5000. Overwrite the open file with the valid 100-entry prefix, wait 80 ms, then overwrite the same path with the complete 5001-entry file. Wait at least eight seconds; compare Poedit’s count with the completed file’s hash and entry count on disk.
4. Repeat the reset and two-phase overwrite to check the result. In the stale GUI, change the first translation to Valeur TEST 00001 and press Ctrl+S. Inspect the saved PO entry count and the final entry.

**Expected Behavior:**

Once the external write is complete, the open catalog should reflect the complete 5001-entry file, or prevent a save from silently overwriting entries that the UI failed to load.

**Basis for Expected Behavior:**

Poedit already reloads externally changed open PO files, and an atomic update of the same complete catalog succeeds. The full #894 discussion explicitly acknowledges a reload race for streamable PO files and recommends atomic replacement as a workaround. The complete disk file has 5001 valid entries before the UI save.

**Actual Behavior:**

Both non-atomic trials left Poedit displaying Translated: 100 of 100 even after the disk file had the complete 5001-entry SHA-256 and after waits of eight and ten seconds. Editing the first visible translation and pressing Ctrl+S silently rewrote reload-active.po as a 100-entry file; Key 05000 and the other 4901 later entries disappeared. The atomic control displayed all 5001 entries.

**Affected Workflow and User Impact:**

A translator using an external msgmerge-style update can unknowingly save a partial in-memory catalog and remove thousands of existing translations from the PO file.

**Reproducibility:**
  Consistently reproducible

### BUG-016: Tab navigation from the translation editor cannot reach Add Comment

**Verification Method:** execution in the test virtual machine

**Environment and Preconditions:**

Use the pinned Poedit 3.6.3 Ubuntu/Xorg build with the archived issue415-test-catalog.po. Select the translated Open file entry. The main window shows the translation editor, an Add Comment button at its lower right, and the spellcheck banner.

**Steps to Reproduce:**

1. Click inside the translation editor and press Tab repeatedly, recording the focused control for at least one full cycle. Repeat with Shift+Tab from the editor.
2. Try to reach the visible Add Comment button through either focus cycle.
3. As controls, click Add Comment with the mouse, close the dialog, return focus to the editor, and press Ctrl+M.

**Expected Behavior:**

Keyboard Tab navigation should let a translator move from the main editor to the interactive Add Comment button and back without requiring a mouse or a remembered shortcut.

**Basis for Expected Behavior:**

The button is an interactive control in the same editor window. In the complete #415 discussion, the maintainer explicitly says Add Comment is the sidebar element that needs navigation and acknowledges that the left and right Tab orders cycle separately. Mouse and Ctrl+M controls confirm that the comment action is available.

**Actual Behavior:**

In the translation window, forward Tab cycled through the banner close, Install, Don't Show Again, catalog table, Needs Work and back to the editor. Reverse Shift+Tab cycled through Needs Work, the table and header, the banner controls and back to the editor. Neither cycle reached Add Comment. The active-window title was Edit comment after mouse activation and after Ctrl+M.

**Affected Workflow and User Impact:**

A keyboard-only translator following the window's Tab order cannot discover or operate Add Comment through focus navigation; they must know Ctrl+M. The comment action itself remains usable through that shortcut.

**Reproducibility:**
  Consistently reproducible

### BUG-017: Update from POT rewraps an unchanged translation despite Preserve formatting

**Verification Method:** execution in the test virtual machine

**Environment and Preconditions:**

Use the pinned Poedit 3.6.3 Ubuntu/Xorg build. Use the original #202 PO and POT attachments as disposable target/control copies. In Preferences > Advanced, enable Preserve formatting of existing files and disable Wrap at, as shown in the evidence. The existing long translation is on one physical msgstr line before updating.

**Steps to Reproduce:**

1. Open a control copy of issue202-original.po and press Ctrl+S without updating. Confirm that the existing long msgstr remains on one physical line in the saved file.
2. Open a fresh target copy of the same original PO. Choose Translation > Update from POT File, select issue202-original.pot, and confirm the dialog reports one new string and no removed strings.
3. Press Ctrl+S and compare the unchanged long msgstr stanza in the saved target against the no-update control.

**Expected Behavior:**

Updating from a POT that retains the old msgid should add the new entry while preserving the physical one-line layout of the unchanged existing translation when Preserve formatting of existing files is enabled.

**Basis for Expected Behavior:**

The Advanced preference explicitly promises to preserve formatting of existing files. In all four original #202 comments, the maintainer says Wrap at is irrelevant for an existing file with this preference on and explicitly calls the failure to preserve formatting a valid bug. The no-update control proves this same fixed GUI can save the original translation without rewrapping it.

**Actual Behavior:**

The no-update control saved the old msgstr on one line. After updating from the original POT, Poedit reported one added string and the saved target rewrote the same, unchanged msgstr as an empty msgstr line followed by two adjacent quoted lines. The decoded translation did not change and both files pass msgfmt -c.

**Affected Workflow and User Impact:**

A catalog update creates unrelated PO formatting diffs in an existing translation, frustrating review and version-control workflows that rely on the Preserve formatting preference. No translation-text corruption is claimed.

**Reproducibility:**
  Consistently reproducible

### BUG-018: Translation memory skips the exact short source On while matching Off

**Verification Method:** execution in the test virtual machine

**Environment and Preconditions:**

Use the pinned Poedit 3.6.3 Ubuntu/Xorg build with translation memory enabled. Import issue658-short-terms.tmx, which maps English (US) On to Japanese オン and Off to オフ. Open the fresh, untranslated issue658-on-off.xlf with en-US source and ja-JP target.

**Steps to Reproduce:**

1. In Preferences > TM > Manage, choose Import From TMX and import issue658-short-terms.tmx; confirm the GUI reports two imported translations.
2. Open issue658-on-off.xlf and choose Translation > Pre-translate with the displayed default options.
3. Observe the result count, inspect both rows, save the XLIFF, and compare their target elements.

**Expected Behavior:**

Both source strings have exact en-US to ja-JP entries in the imported TMX and should receive their respective Japanese translations when pre-translating exact matches.

**Basis for Expected Behavior:**

The pre-translate dialog promises exact or fuzzy matches from translation memory. The source and target language codes match the imported TMX, and the same import successfully fills the adjacent Off control. The issue's maintainer confirms that English stop-word filtering is why On is missed, while explicitly declining to call that acceptable.

**Actual Behavior:**

The import reported two translations, but pre-translation reported only one exact match. Off became オフ and was saved with translated state; On remained empty with new state and no suggestion. The saved XLIFF confirms the same result.

**Affected Workflow and User Impact:**

Single-word UI strings such as On require manual translation even when their exact translation is already present in the TM; the adjacent Off pair is applied automatically.

**Reproducibility:**
  Consistently reproducible

### BUG-019: Fuzzy PO flag without a following space is treated as translated

**Verification Method:** execution in the test virtual machine

**Environment and Preconditions:**

Use the pinned Poedit 3.6.3 Ubuntu/Xorg build. Open the paired issue707-fuzzy-spaced.po and issue707-fuzzy-nospace.po files. They differ only in the flag separator: '#, c-format, fuzzy' versus '#, c-format,fuzzy'. Both contain the same translated French Hello %s entry; GNU gettext msgattrib --only-fuzzy selects that entry from both files.

**Steps to Reproduce:**

1. Open issue707-fuzzy-spaced.po in Poedit and note the Needs Work control and translated count.
2. Open issue707-fuzzy-nospace.po in the same pinned GUI and inspect the same entry and count.
3. Compare the two input flag lines and run msgattrib --only-fuzzy on each file to confirm that both are parsed as fuzzy by GNU gettext.

**Expected Behavior:**

Both gettext-valid fuzzy entries should remain marked as needing work and excluded from the translated count, regardless of whitespace after the comma.

**Basis for Expected Behavior:**

GNU gettext accepts both comma-delimited flag lines as fuzzy. In the complete #707 discussion, the maintainer agrees that Poedit should handle the no-space form, while noting that the form is atypical.

**Actual Behavior:**

With comma-space, Poedit shows Needs Work active and Translated: 0 of 1. Without the space, Poedit shows Needs Work inactive and Translated: 1 of 1 for the identical translation.

**Affected Workflow and User Impact:**

A valid fuzzy translation can be presented as complete, so a translator may skip an entry that still needs review.

**Reproducibility:**
  Consistently reproducible

### BUG-020: Translation editors expose no accessible name for the selected plural form

**Verification Method:** execution in the test virtual machine

**Environment and Preconditions:**

Use the pinned Poedit 3.6.3 Ubuntu/Xorg build with AT-SPI enabled. Open plural-tab.po, which contains a French plural entry with Singular and Plural translations and an ordinary Open entry.

**Steps to Reproduce:**

1. Select One category / Several categories in the catalog and focus the Singular translation text field; inspect its AT-SPI role, name and relations.
2. Select the Plural tab, focus its translation text field and inspect the same AT-SPI properties plus the selected page-tab ancestor.
3. Select the ordinary Open entry, focus its translation field and inspect the same properties as a control.

**Expected Behavior:**

The focused translation text field should expose an accessible name or label relation identifying its function and, for plural entries, the selected form.

**Basis for Expected Behavior:**

Issue #863 describes a blind translator unable to identify the active plural translation field. After the standard-notebook fix, the reporter and maintainer still acknowledge missing text-control names; the current page tabs show that Singular and Plural labels are available to expose.

**Actual Behavior:**

Both plural translation text nodes have role=text, name='' and relations=[] when inspected; the focused Plural field contains Plusieurs catégories but has no Plural label. Its parent page tab correctly has name='Plural' and selected=True. The ordinary Open translation field is also unnamed.

**Affected Workflow and User Impact:**

A screen-reader client querying the focused editor cannot identify the selected plural form from the editor's accessible name or label relation, making it harder to edit the intended translation.

**Reproducibility:**
  Consistently reproducible

### BUG-021: Spellchecker includes the t of a literal backslash-t escape in the next word

**Verification Method:** execution in the test virtual machine

**Environment and Preconditions:**

Use pinned Poedit 3.6.3 on Ubuntu/Xorg with the installed en_US spellcheck dictionary. Open issue603-escape-spellcheck.po. Its three entries contain Label: followed by a visible \n escape and, respectively, \tAvoided, a space plus Avoided, and a space plus Avoidded.

**Steps to Reproduce:**

1. Select Tab escaped control and inspect the red spelling underline in the translation editor.
2. Select Space control and inspect the correctly spelled Avoided after a normal space.
3. Select Misspelling control and inspect the deliberately misspelled Avoidded.

**Expected Behavior:**

The tab escape should act as a word boundary for spellchecking; correctly spelled Avoided after it should not be underlined. The deliberately misspelled control should still be underlined.

**Basis for Expected Behavior:**

A visible \t is an escape sequence, not part of the following word. The same word after ordinary whitespace is accepted by the active dictionary. Issue #603 documents the same false underline, and its maintainer notes that placeholders should be ignored by spellchecking.

**Actual Behavior:**

Poedit underlines tAvoided after the visible \t, while ordinary-space Avoided has no underline and the misspelled Avoidded is underlined. This shows the escape's t being passed into the spellchecked token.

**Affected Workflow and User Impact:**

Correct translations containing a literal tab escape receive noisy false spelling warnings, obscuring actual spelling mistakes.

**Reproducibility:**
  Consistently reproducible

### BUG-022: After save, --line navigates to a different message until the PO is reopened

**Verification Method:** execution in the test virtual machine

**Environment and Preconditions:**

Use pinned Poedit 3.6.3 on Ubuntu/Xorg. Open issue393-line-navigation.po. The first entry has twelve separate source-reference lines; two ordinary entries follow. Keep the original window open throughout the target check.

**Steps to Reproduce:**

1. Save the input with Ctrl+S. Confirm that saved issue393-line-navigation.po line 20 is msgid "Second navigation target".
2. While that file remains open, invoke the pinned Poedit binary with --line 20 and the same absolute pathname; inspect the selected row in the original window.
3. Copy the saved file byte-for-byte to issue393-line-navigation-fresh.po and invoke the same --line 20 command on the new pathname; inspect the new window.

**Expected Behavior:**

Both invocations select Second navigation target, the entry occupying line 20 in the saved PO file.

**Basis for Expected Behavior:**

The --line option is documented by the pinned CLI parser as going to the item at the given line number. The saved file has Second navigation target at line 20. Pinned source assigns in-memory line numbers during temporary serialization before msgcat merges source-reference lines, leaving the open catalog's indices stale.

**Actual Behavior:**

The still-open file selects First reference-heavy entry for --line 20. A freshly opened copy of the exact same saved bytes selects Second navigation target. The two disk files have identical SHA256 hashes.

**Affected Workflow and User Impact:**

A translator following a source-line link after saving may edit the wrong PO message unless the file is reopened.

**Reproducibility:**
  Consistently reproducible

### BUG-023: Open Recent opens a different file after an earlier menu entry disappears

- Environment and Preconditions:
  Pinned Poedit 3.6.3, commit c4fe890ef72c8c8cbc6b9b8cc1784dba10447798, Ubuntu/Xorg. The submenu listed b.fr.po at position 6, a.fr.po at 7 and strings_fr.arb at 8; all inputs were disposable task files.

- Steps to Reproduce:

  1. Build File > Open Recent while the listed files exist.
  2. Move b.fr.po out of its directory after the menu is built.
  3. Click the still-visible a.fr.po menu item and inspect the opened document; restore the moved file.

- Expected Behavior:
  The labeled a.fr.po item opens a.fr.po or reports that the selected file is unavailable.

- Basis for Expected Behavior:
  A named file menu item identifies the document the user selected; another entry disappearing must not silently redirect it.

- Actual Behavior:
  Clicking a.fr.po opened strings_fr.arb, which previously occupied position 8.

- Affected Workflow and User Impact:
  The user is taken to the wrong translation catalog.

- Reproducibility:
  Consistently reproducible

### BUG-024: An es-419 filename is not recognized as Spanish Latin America

- Environment and Preconditions:
  Pinned Poedit 3.6.3, commit c4fe890ef72c8c8cbc6b9b8cc1784dba10447798, Ubuntu/Xorg. Byte-identical es-419.po and es-MX.po differ only in filename and initially rely on automatic language detection.

- Steps to Reproduce:

  1. Open both files in separate Poedit windows and compare translation-language status.
  2. For es-419.po, choose Spanish (Latin America) in Translation Properties and save.
  3. Inspect the displayed language and saved Language header.

- Expected Behavior:
  The supported es-419 language identifier is recognized from the filename just as es-MX is.

- Basis for Expected Behavior:
  The language picker supports Spanish (Latin America), and the same-content es-MX filename succeeds. The locale code is meaningful, not arbitrary input.

- Actual Behavior:
  es-419.po initially had no translation language; es-MX.po selected Spanish (Mexico). Manual selection worked and saved Language: es_419.

- Affected Workflow and User Impact:
  A supported locale requires manual correction before the catalog has the intended language metadata.

- Reproducibility:
  Consistently reproducible

### BUG-025: Code Occurrences cannot display an existing source referenced by an absolute path

- Environment and Preconditions:
  Pinned Poedit 3.6.3, commit c4fe890ef72c8c8cbc6b9b8cc1784dba10447798, Ubuntu/Xorg. Relative and absolute PO references both include line 1 and point to the same existing source.cpp.

- Steps to Reproduce:

  1. Open relative.fr.po and select its source.cpp:1 Code Occurrences item.
  2. Open absolute.fr.po and select /home/qa/work/absolute-source/source.cpp:1.
  3. Compare the source panes.

- Expected Behavior:
  Both valid references display the same existing line of source.cpp.

- Basis for Expected Behavior:
  The relative control proves the file exists and the source viewer can read it; an absolute path with the same line number identifies that file unambiguously.

- Actual Behavior:
  Relative source.cpp:1 displayed line 1; the absolute reference reported Source code not found.

- Affected Workflow and User Impact:
  The translator cannot inspect context for a valid absolute source reference.

- Reproducibility:
  Consistently reproducible

### BUG-026: Exact translation-memory insertion leaves a missing-format-marker error unmarked until Validate

- Environment and Preconditions:
  Pinned Poedit 3.6.3, commit c4fe890ef72c8c8cbc6b9b8cc1784dba10447798, Ubuntu/Xorg. A fresh TM imported matches.tmx with Total: %d -> Summe and Ready -> Bereit; target.de.po initially had both translations empty.

- Steps to Reproduce:

  1. Import the TM and confirm the two-entry success message.
  2. Run Translation > Pre-translate on target.de.po and inspect the filled target and its issue state.
  3. Run Validate; compare with a fresh copy where Summe is entered manually and validated.

- Expected Behavior:
  The newly inserted missing-%d translation receives the same applicable QA warning without requiring a separate validation pass.

- Basis for Expected Behavior:
  The same product recognizes the exact inserted text as erroneous in both explicit validation and manual-entry controls; insertion does not change its formatting obligation.

- Actual Behavior:
  Pre-translate reported two exact matches and filled Summe without an immediate issue marker. Validate then reported one missing-%d issue; the manual control also produced one issue. Ready/Bereit matched normally.

- Affected Workflow and User Impact:
  A translator reviewing automatically filled entries sees an unmarked invalid format translation until validation is manually requested.

- Reproducibility:
  Consistently reproducible

### BUG-027: Update from Code omits the entire JSX message while extracting the JavaScript control

- Environment and Preconditions:
  Pinned Poedit 3.6.3, commit c4fe890ef72c8c8cbc6b9b8cc1784dba10447798, Ubuntu/Xorg. The catalog source directory contains control.js and target.jsx with distinct gettext messages.

- Steps to Reproduce:

  1. Open catalog.fr.po and run Update from Code.
  2. Dismiss the one-change result dialog and save the PO.
  3. Inspect the saved messages and source references.

- Expected Behavior:
  Both configured source files contribute their gettext messages.

- Basis for Expected Behavior:
  The same extraction workflow finds the JS control; JSX is the intended supported source variant, and the input exercises ordinary gettext extraction.

- Actual Behavior:
  The saved PO contains JavaScript control message with control.js:1, but no JSX target message or target.jsx reference. The update reported one new string.

- Affected Workflow and User Impact:
  A message in the JSX source is unavailable for translation in the updated catalog.

- Reproducibility:
  Consistently reproducible

### BUG-028: An en-US sibling catalog is not discovered for Load English

- Environment and Preconditions:
  Pinned Poedit 3.6.3, commit c4fe890ef72c8c8cbc6b9b8cc1784dba10447798, Ubuntu/Xorg. Identical French symbolic-ID catalogs are in separate directories with only messages.en-US.po or only messages.en.po as an English sibling.

- Steps to Reproduce:

  1. Open the French catalog in each directory and compare the initial Load English offer.
  2. Use Load English in the en control and inspect the displayed source string.

- Expected Behavior:
  A supported regional English sibling is usable as the English source just as the generic English sibling is.

- Basis for Expected Behavior:
  Both siblings provide English text for the same symbolic ID, while the feature explicitly offers English source loading. The paired directory control isolates the locale suffix.

- Actual Behavior:
  Only messages.en.po caused Load English to appear and displayed Hello. after loading. The en-US-only case offered no Load English and retained GREETING_ID.

- Affected Workflow and User Impact:
  The translator must work from opaque IDs although the corresponding English catalog is present.

- Reproducibility:
  Consistently reproducible
