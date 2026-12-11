# Poedit 3.6.3: offline user guide

This guide covers ordinary local Poedit operations on the fixed Linux build. It is a partial user guide; the upstream command-line manual is included separately.

## 1. Version and scope

The selected application is Poedit **3.6.3**, commit `c4fe890ef72c8c8cbc6b9b8cc1784dba10447798`, from `vslavik/poedit`. This guide uses English labels for the Linux/GTK interface. Translated interfaces and other operating systems can use different labels and shortcuts.

Poedit edits translation catalogs. The upstream README describes PO and XLIFF support; the detailed workflow below focuses on ordinary local PO catalogs. A `.po` file holds translations, a `.pot` file is a template used to start or update a translation, and an `.mo` file is compiled output. Menu commands can be unavailable for a particular file type or build.


## 2. Open, edit, save a separate copy, and reopen

1. Start the provided Poedit application launcher. Choose **File > Open…** (`Ctrl+O`) and select a local `.po` file. If you already know the installed executable path, passing the file as an argument is also described by the upstream man page.
2. Select an entry in the string list. Read its **Source text**, then click the **Translation** field and edit the translated text. Source and translation are separate areas. Select another entry to inspect or edit it.
3. Choose **File > Save As…** to choose a new output path, for example `fr-review.po`, in a writable folder. Choose a different filename if you want to retain the input. The file dialog asks before overwriting an existing file. Use the menu on Linux; this guide does not assume a Save As keyboard shortcut.
4. Inspect any save or validation message. Use **File > Save** (`Ctrl+S`) for later changes to the current file. An unnamed file is sent to Save As. If another application changed the file on disk, Poedit can ask whether to save anyway; read that decision before overwriting.
5. Close the document normally, respond to any unsaved-changes prompt, and open your saved output with **File > Open…**. Check the translation you changed.

The list selection determines which translation is edited. Click in the translation field before typing if keyboard focus is on the list. Preferences can change focus behavior; see section 9.


## 3. Start a translation from a template

Use **File > New From POT/PO File…**, choose a local template or reference catalog, and follow the new-translation dialog. Review the target language, then save the new translation under its own `.po` filename. A POT document also exposes a **Create new translation** action. **File > New…** (`Ctrl+N`) starts a catalog from scratch; a template is usually the more direct starting point when a project already provides one.

Check **Translation > Properties…** for the catalog's language and project information. Keep the original template available for later updates. This guide does not include a project source tree or template for a particular application.


## 4. Review status, navigation, comments, and views

Mark an uncertain entry with **Edit > Translation Needs Work** (`Ctrl+U`), or use the **Needs Work** switch beside the translation field. Use **Edit > Edit Comment** (`Ctrl+M`) for your comment. **Copy from Source Text** (`Ctrl+B`) copies source text into a translation, and **Clear Translation** (`Ctrl+K`) clears it; use these only on the intended selection.

**Go > Next Translation** (`Ctrl+Down`) and **Previous Translation** (`Ctrl+Up`) move through entries. **Next Unfinished** (`Ctrl+Shift+Down`) and **Previous Unfinished** (`Ctrl+Shift+Up`) navigate unfinished entries. **Done and Next** (`Ctrl+Return`) is a review action: it can clear the current entry's Needs Work state and advances to an unfinished entry, wrapping through the list. If you explicitly just marked an entry as needing work, the implementation protects that explicit marking from immediate automatic clearing.

The **View** menu offers file/source/translation order, grouping by context, errors first, untranslated entries first, and sidebar/status-bar visibility. These are ways to inspect the catalog; a convenient list order is not evidence that its translations are complete or correct.


## 5. Language, catalog properties, and plural forms

Open **Translation > Properties…** (`Alt+Return` on Linux). The dialog includes project name/version, language team, target language, catalog charset, and source-code charset. Some fields depend on the catalog type.

For entries with plurals, the editing area shows singular/plural source text and a separate translation field for each required target-language form. The count and labels come from the catalog's plural rules; do not assume every language has two forms. Fill in each applicable form. Use the visible form tabs or **Go > Previous Plural Form** (`Ctrl+Alt+Left`) and **Next Plural Form** (`Ctrl+Alt+Right`). Desktop shortcuts can intercept key combinations; the menu remains available.

Properties offers **Use default rules for this language** and **Use custom expression** when plural settings apply. Prefer the project's intended target language and its established rules. A custom expression is an advanced catalog setting; the dialog validates the language and expression, but this guide is not a full GNU gettext plural-form specification. Review any header or plural-count message and validate the catalog after changes.


## 6. Find and replace

Choose **Edit > Find…** (`Ctrl+F`), enter a string, and use **Next** or **Previous**. Expand **Options** to choose **Ignore case**, **Wrap around**, **Whole words only**, and whether to search source texts, translations, or comments. **Find next** is `Ctrl+G`; **Find previous** is `Ctrl+Shift+G`.

Choose **Edit > Replace…** (`Ctrl+H`) to enter search and replacement strings. Replacement changes translation strings, not source texts or comments. In Replace mode the source/comment/case options are disabled, and the implementation uses case-sensitive matching. Check a single replacement before choosing **Replace All**, then review and save the catalog. The retained **Whole words only** option can change which occurrences are replaced.


## 7. Update the catalog from a reference or local source

For a PO catalog with an updated template, choose **Translation > Update from POT File…**, select the local reference file, and review the resulting entries before saving. The PO reference chooser also allows a PO file. This command is disabled when the current document itself is a POT template.

To extract from project source, open **Translation > Properties…** and inspect the source paths, base path, exclusions, and source keywords. The UI supports additional keywords and using the default keywords for supported languages. Then choose **Translation > Update from Source Code**. This requires configured paths and the actual source files to be available. If no code exists at the configured location, the implementation reports **Source code not available**; an offline application installation alone does not supply your project's source files.

An update can change the catalog and may use fuzzy matches or translation memory according to Preferences. Review new and unfinished translations and choose Save after the update. Extraction uses external gettext tooling or configured extractors; this guide does not specify custom extractor command syntax or execute any extractor.


## 8. Validate and distinguish saved files from compiled output

Choose **Translation > Validate Translations** or the **Validate** toolbar button. The dialog reports translation issues. Entries with errors are marked red; select one to read its error details. The **View > Entries with Errors First** option can help review them.

A message saying no validation problems were found can still report unfinished entries. Validation does not establish that the translated wording is accurate. Review the language and the actual content as well as the reported checks.

**File > Compile to MO…** lets a PO catalog produce a chosen `.mo` output. Preferences can also request automatic MO compilation on Save. Read the actual message: a PO file can be saved while its MO compilation fails, or compiled output can still have reported translation issues. **File > Export to HTML…** is a separate export command and does not replace saving the catalog.


## 9. Preferences and translation memory

On Linux, open **File > Preferences** (`Ctrl+,`). **General** includes translator name/email, automatic MO compilation when saving, spell checking, focus behavior, and custom fonts. The UI explains that translator name and email populate the GNU gettext `Last-Translator` header.

**Always change focus to text input field** keeps typing directed to the translation input. With that option enabled, use Ctrl-arrow navigation rather than expecting the string list to take keyboard focus. Spell checking depends on the available platform dictionaries and language configuration.

**TM** (translation memory) offers **Use translation memory**, management controls, and choices for filling entries when updating from sources: fuzzy matching within the file or pre-translation from TM. The UI notes that a near-empty memory is less effective. Suggestions still need review. Import/export, reset, and online assistance are not exercised or documented as complete workflows here.

**Advanced** controls the internal formatting of PO files: Unix/Windows line endings, wrapping width, and preserving existing formatting. Change these only when you intend to change how catalogs are written, such as to match a project's version-control conventions.


## 10. Command-line reference and offline help

The included **upstream/poedit.txt** is a plain-text rendering of the original selected-build man page. Its synopsis is `poedit [-h] [--verbose] [FILE...]`: one or more file arguments are opened for editing; `-h`/`--help` request usage information and `--verbose` requests verbose logging.

The original man source is **upstream/poedit.1**, and its upstream AsciiDoc source is **upstream/poedit_man.txt**. The upstream man page is intentionally short and does not describe the editor workflow above.

**Help > Online Help** (`F1`) and **Help > GNU gettext Manual** launch web destinations in this version. They do not provide an embedded complete offline manual. Read these local files when offline.


## 11. Coverage and remaining gaps

This reference covers local PO opening, editing, saving a copy, reopening, review flags, navigation, comments, views, language/plural settings, find/replace, catalog updates, validation, compiled output, and everyday preferences.

Coverage is partial. This is not a complete GNU gettext reference, not a full XLIFF/JSON/Apple-format guide, and not documentation for all Poedit APIs, extensions, custom extractors, plugin integrations, or paid-product variants. It does not claim a supported general automation or plugin API. Catalog-manager operations and detailed translation-memory import/export are also omitted.

Online help, Crowdin/cloud translation, web authentication, external services, and downloadable content are unavailable offline. This package was built without cloud account integration, so those account workflows are unavailable in its installed interface.

The upstream manual files retain their own author and MIT notice in **upstream/COPYING**.

