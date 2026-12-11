# Bug QA Report

## Basic Information

- Software Under Test: FeatherPad
- Software Version: FeatherPad 1.6.3, pinned commit e8fd9e5672869e318972f89ba0813006fee77383
- Shared Test Environment: Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic, x86_64, GNOME/Xorg :0 at 1920x1080, en_US.UTF-8. Guest system zone Asia/Hong_Kong (+08:00 observed); desktop session zone unknown. Test commands used TZ=UTC. Printed PDFs report Qt 6.2.4; libhunspell is 1.7.0-4build1.

## Bug List

### BUG-001: Narrow editor clips the displayed word count

- Environment and Preconditions: Two disposable files contained 2 and 2,060 space-separated copies of 'word' respectively; the status-bar count was explicitly refreshed at normal width for each.

- Steps to Reproduce:
  1. Open each file in the pinned FeatherPad binary, refresh the word count at 700 pixels, then resize the same window to 360 pixels and capture the status bar.

- Expected Behavior: At the same window width, the 2,060-word document should not present an indistinguishable complete-looking 'Words: 2' value; it should show the full count or signal that the value is truncated.

- Basis for Expected Behavior: A normal 2-word document and the 2,060-word document produce different complete counts at 700 pixels. At the same 360-pixel width, a count control labeled 'Words' must distinguish those values or mark overflow to avoid reporting the long document as the normal 2-word result.

- Actual Behavior: The 700-pixel screenshots show 'Words: 2' and 'Words: 2,060' for the two fixtures. At 360 pixels, both show the identical visible 'Words: 2' with no overflow marker. The long document's remaining digits are clipped by the right edge. Normal control: the actual 2-word file was tested at the same 360-pixel width, with the same status-bar layout and action.

- Affected Workflow and User Impact: A user reading the narrow status bar can mistake the clipped count for a much smaller value.

- Reproducibility: Consistently reproducible

### BUG-002: Script retry shows an in-progress warning after a failed launch

- Environment and Preconditions: Per-tab external script runner after QProcess FailedToStart

- Steps to Reproduce:
  1. Enabled script execution, configured a nonexistent external command, invoked the shell-script toolbar action and invoked it again in the same tab.

- Expected Behavior: After the nonexistent command fails to start, a second click should attempt that command again or report its launch failure; it should not claim that a process is already running.

- Basis for Expected Behavior: PR #922 explains that FeatherPad permits only one running script process per tab and that QProcess::FailedToStart can leave a stale child object. A failed-to-start command is not running, so an in-progress warning on retry is false.

- Actual Behavior: The second click displayed Another process is running in this tab after the configured command had failed to start. Normal control: On this installed build, a separate fresh profile with executeCommand=/bin/sh ran an executable shell fixture and displayed OFF040_VALID_RUN; the first click with the nonexistent command showed no in-progress warning.

- Affected Workflow and User Impact: After a failed script launch, the tab's run action was blocked by an in-progress warning in the observed retry.

- Reproducibility: Consistently reproducible

### BUG-003: ISO8859-1 dictionary rejects an accented word and corrupts its suggestion

- Environment and Preconditions: Pinned FeatherPad with a profile pointing to a Hunspell dictionary whose .aff declares SET ISO8859-1; dictionary contains ASCII control and ISO8859-1 café.

- Steps to Reproduce:
  1. Created review.aff with SET ISO8859-1 and review.dic with control and café encoded in ISO8859-1.
  2. Opened control and café in FeatherPad under that dictionary profile and invoked F2 Spell Checking.

- Expected Behavior: Both dictionary words should be accepted and any suggestion should decode the accent correctly.

- Basis for Expected Behavior: The .aff declares the dictionary encoding, and the .dic contains both words; the plain control word confirms the dictionary was loaded.

- Actual Behavior: Spell Checking skipped control but marked café unknown; its offered suggestion displayed caf plus a replacement character instead of é. Normal control: The plain ASCII control entry was accepted before the dialog stopped at café, showing the dictionary route was active.

- Affected Workflow and User Impact: A correctly spelled accented word is reported as unknown and the offered correction is visibly corrupted.

- Reproducibility: Consistently reproducible

### BUG-004: Blank user-dictionary line hides a later custom word

- Environment and Preconditions: Pinned FeatherPad with an active review dictionary and userDict-review containing two custom words separated by one blank line.

- Steps to Reproduce:
  1. Created userDict-review containing customwordbefore, a blank line, then customwordafter.
  2. Opened a file with both words and invoked F2 Spell Checking.

- Expected Behavior: Both custom words in the user dictionary should be recognized.

- Basis for Expected Behavior: Both custom words are present in the same user dictionary; recognition of the first confirms the file was loaded.

- Actual Behavior: Spell Checking skipped customwordbefore but stopped on customwordafter as Unknown word; it suggested the earlier custom word. Normal control: The first custom word was recognized, demonstrating the user dictionary was loaded.

- Affected Workflow and User Impact: A custom word after a blank user-dictionary line is incorrectly flagged during spell checking.

- Reproducibility: Consistently reproducible

### BUG-005: JSON highlighter marks valid indentation as an error when whitespace display is off

- Environment and Preconditions: A fresh FeatherPad 1.6.3 standalone window used the dark scheme, JSON syntax highlighting and Show Whitespaces disabled; json-whitespace.json is valid JSON with 16 leading spaces before each key.

- Steps to Reproduce:
  1. Create json-whitespace.json with {, two indented keys named name and count, and }, as in the attached fixture; confirm that it parses as JSON.
  2. In FeatherPad, select the dark color scheme, disable Show Whitespaces, and open that .json file in a fresh standalone window.
  3. Observe the leading spaces; enable Show Whitespaces in an otherwise identical fresh profile and compare the same file.

- Expected Behavior: Valid indentation should not receive the JSON highlighter's red error underline when Show Whitespaces is disabled.

- Basis for Expected Behavior: JSON grammar permits indentation between tokens; the fixture parses. The upstream maintainer identifies red whitespace marks with Show Whitespaces off as a JSON-highlighter bug in issue #908 and names the later repair f759ca8f.

- Actual Behavior: The disabled-setting window drew continuous red underlines across the leading spaces on both valid key lines. The enabled-setting control displayed whitespace dots at those positions without the red error underline. Both windows identified Syntax: json; the fixture parsed successfully. Normal control: Same JSON bytes, dark scheme and window size with only showWhiteSpace=true showed whitespace dots without red underlines; the fixture passed a JSON parser.

- Affected Workflow and User Impact: The editor presents valid indentation as a syntax error, making JSON error cues unreliable while users inspect or edit a file.

- Reproducibility: Consistently reproducible

### BUG-006: BBCode closing tag and trailing text become part of a hyperlink target

- Environment and Preconditions: FeatherPad 1.6.3 at the pinned commit on Ubuntu 22.04.3/Xorg; the exact BBCode lines from upstream issue #851 are open in a standalone editor window.

- Steps to Reproduce:
  1. Create a text file with [img]http://192.168.1.70/1.jpg[/img]111, using the attached issue #851 fixture, and open it in the pinned FeatherPad build.
  2. Hold Ctrl and click the URL inside the BBCode tag; inspect the address passed to the browser.
  3. As a control, open a separate file with http://192.168.1.70/1.jpg CONTROL, Ctrl-click its URL, and compare the browser target.

- Expected Behavior: The hyperlink target should end at 1.jpg; the closing BBCode tag and following text are not part of the URL.

- Basis for Expected Behavior: The URL is syntactically complete at 1.jpg; [/img] is a BBCode closing tag and 111 is adjacent content. Issue #851 reports that BBCode delimiters break Ctrl-click link targets and supplies the exact three-line screenshot.

- Actual Behavior: The BBCode line displayed the closing [/img] and trailing 111 as part of the blue underlined link. Ctrl-click launched Firefox with the argument http://192.168.1.70/1.jpg[/img]111. The plain-URL control launched it with http://192.168.1.70/1.jpg. Normal control: A fresh standalone window containing only the same URL followed by CONTROL produced a Firefox launch argument ending exactly at 1.jpg.

- Affected Workflow and User Impact: Users following URLs embedded in BBCode open an invalid target because markup and adjacent text are appended to the address.

- Reproducibility: Consistently reproducible

### BUG-007: Leading blank affix line changes encoding of custom dictionary words

- Environment and Preconditions: FeatherPad 1.6.3 at the pinned commit on Ubuntu 22.04/Xorg/Qt 6.2.4. Two isolated profiles use identical ISO8859-1 Hunspell dictionaries and UTF-8 user dictionaries; the target .aff differs from the control only by one empty line before SET ISO8859-1. The diagnostic user-dictionary entry cafÃ© encodes to Latin1 bytes C3 A9, matching the bytes the pinned spell() sends for the document word café.

- Steps to Reproduce:
  1. In each profile, set dictionaryPath to its review.dic. Put SET ISO8859-1 in review.aff; add one empty first line only in the target .aff. Put cafÃ© in each profile's userDict-review and café in each UTF-8 document.
  2. Open each document in the pinned FeatherPad binary and invoke F2 Spell Checking from the first character.

- Expected Behavior: The empty line should not prevent reading the following SET directive. Both profiles should interpret the same user-dictionary entry with the same encoding and give the same spelling result.

- Basis for Expected Behavior: The affix files have the same SET ISO8859-1 directive and differ only by an initial blank line. PR #921 identifies stopping affix-file reading at an empty line as a defect. The no-blank control recognizes the target word, confirming that the paired fixture exercises a working non-UTF-8 dictionary path.

- Actual Behavior: The no-blank control displayed No misspelling from text cursor. The leading-blank target opened Spell Checking with Unknown word: café and a garbled suggestion. Normal control: the no-blank profile recognized the same document word with the same user-dictionary bytes and F2 action.

- Affected Workflow and User Impact: A leading blank line in a non-UTF-8 affix file changes how FeatherPad loads custom words, so a word recognized by the paired control can be flagged as unknown. The observed impact is limited to this user-dictionary route.

- Reproducibility: Consistently reproducible

### BUG-008: Active Korean composition loses the final syllable during replacement

- Environment and Preconditions: FeatherPad 1.6.3 at pinned commit e8fd9e5672869e318972f89ba0813006fee77383 on Ubuntu 22.04/Xorg/Qt 6.2.4, with Fcitx5 Hangul and its Qt 6 input-context plugin active. A UTF-8 document contains TARGET followed by a newline.

- Steps to Reproduce:
  1. Open the document, open Replacement, enter TARGET in Find, and type the Korean two-set keys gksrmf in Replace with until the field visibly shows 한글 with the final syllable still in active composition.
  2. Click Replacement Next before committing that composition, then inspect the document text.
  3. Undo to restore TARGET. Enter the same Korean keys again, press Right to commit the final syllable, and click Replacement Next as a control.

- Expected Behavior: Replacement Next should insert the complete visible replacement text, including a syllable still in active composition.

- Basis for Expected Behavior: The Replace with field visibly contains both syllables before the target action. The committed-composition control uses the same document, keys and button and inserts both syllables. Upstream issue #800 describes loss of the composing syllable during replacement.

- Actual Behavior: The active-composition action replaced TARGET with only 한; the document clipboard contained 한 followed by a newline. After explicitly committing composition, the same action replaced TARGET with 한글; the clipboard contained both syllables followed by a newline. Normal control: the replacement string, fixture and button were identical, with only composition commit changed.

- Affected Workflow and User Impact: Korean text entered directly in Replace with can lose its final composing syllable when a user clicks the replacement button before committing input.

- Reproducibility: Consistently reproducible
