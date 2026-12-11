# Diodon Bug QA Report

## Basic Information

- Software Under Test: Diodon
- Software Version: 1.13.0; fixed commit 6d8bac769e158c051ade8de867764b90fcfea916
- Shared Test Environment: Ubuntu 22.04.3 LTS, GNOME Shell 42.9 on Xorg :0, 1920x1080, en_US.UTF-8; fixed build.

## Bug List

### BUG-001: A mixed ASCII and UTF-8 clipboard item shows a replacement character in its history label

- Environment and Preconditions:
  Diodon 1.13.0 is running with the clipboard history menu available. The copied text is exactly ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstu followed by ten U+00E9 characters (é). It has 57 Unicode characters and 67 UTF-8 bytes. The control is an ASCII-only item longer than 50 characters.

- Steps to Reproduce:
  1. Copy the exact mixed text into the X11 CLIPBOARD selection; for example, run printf with that string piped to xclip -selection clipboard while Diodon is running.
  2. Invoke Diodon to open its history menu and inspect the newest item. Copy and inspect the ASCII-only control item in the same way.

- Expected Behavior:
  The history preview may truncate long text, but it should remain valid and readable UTF-8; truncation must not replace part of an entered character with a replacement glyph.

- Basis for Expected Behavior:
  The menu is the application’s user-facing clipboard history preview. A valid Unicode clipboard string should display as valid characters or a whole-character truncation. The fixed source explicitly describes its limit as 50 letters in libdiodon/text-clipboard-item.vala, lines 51–54.

- Actual Behavior:
  In the observed run, the newest menu row ended with an invalid/replacement glyph immediately before the ellipsis. The ASCII-only control row was readable. The source checks char_count() > 50 but then calls substring(0, 50), whose length is bytes; the first 50 bytes of this exact input end after the first byte of an é.

- Affected Workflow and User Impact:
  The clipboard-history menu corrupts the preview at the truncation point for this copied item, so users cannot read the corresponding character accurately when choosing a history entry. The test did not establish corruption of pasted clipboard contents.

- Reproducibility:
  Consistently reproducible

### BUG-002: Clear removes clipboard history from the menu but leaves the copied plaintext in the Zeitgeist database

- Environment and Preconditions:
  Diodon 1.13.0 is running on the fixed Xorg desktop with Zeitgeist storage at ~/.local/share/zeitgeist/activity.sqlite. The test clipboard item is the unique text SYS046-CLEAR-20261119-0528. The database is queried read-only with Python sqlite3. The selected VM has zeitgeist-core and libzeitgeist-2.0-0 version 1.0.3-4ubuntu1.

- Steps to Reproduce:
  1. Copy the exact marker SYS046-CLEAR-20261119-0528 to the X11 CLIPBOARD selection with xclip -selection clipboard -i while Diodon is running. Open Diodon and confirm that the marker appears in the history menu.
  2. Choose Clear in that menu. Reopen the menu to confirm it says <Empty>; confirm xclip -selection clipboard -o returns an empty string.
  3. Open ~/.local/share/zeitgeist/activity.sqlite read-only and run SELECT id,value FROM text WHERE value='SYS046-CLEAR-20261119-0528'; inspect the returned row.

- Expected Behavior:
  Clear should remove the selected history content from persistent clipboard-history storage, including recoverable plaintext in the database, when it removes that item from the user-facing history.

- Basis for Expected Behavior:
  The menu command is named Clear. The fixed source documents ZeitgeistClipboardStorage.clear as “Clear all clipboard items in zeitgeist storage” and calls delete_events for the matching clipboard events (libdiodon/zeitgeist-clipboard-storage.vala, lines 420–450). The original Launchpad report 1921507 specifically identifies residual plaintext after Clear as the user-visible privacy failure. In the complete LP-1921507 discussion, the maintainer explicitly calls retained plaintext after Clear a bug, locates its cause in Zeitgeist, and says the fix shipped with Zeitgeist 1.0.4. The selected VM still uses 1.0.3.

- Actual Behavior:
  In the observed run, the menu reopened with <Empty> and the clipboard output file was zero bytes, providing controls that the Clear action was reached. Yet the database query returned row (6, SYS046-CLEAR-20261119-0528) in the text table. A query of the event table returned zero matching clipboard events; the remaining text row was still readable through SQLite. The observation concerns retained plaintext, not a claim that the cleared item remained in the menu.

- Affected Workflow and User Impact:
  A user clearing clipboard history can still have copied text readable from the on-disk Zeitgeist database by another process or a later disk inspection. The test does not establish that Diodon will show or paste the cleared item again, or that SQLite vacuuming would leave the same bytes. This is an integration failure with the selected Zeitgeist 1.0.3 dependency; the test does not show that Diodon's own event-deletion call failed or that Zeitgeist 1.0.4 retains the row.

- Reproducibility:
  Consistently reproducible

### BUG-003: Restoring multi-target clipboard history drops HTML formatting or an image target

- Environment and Preconditions:
  Diodon 1.13.0 is running on the fixed Xorg desktop. LibreOffice Writer 7.3 has opened rich-fixture.html, containing 'SYS046 rich clipboard ' followed by bold 'bold word'. The Writer selection is copied with Ctrl+C, then a distinct plain-text item is copied before returning to the Writer item in Diodon's history. In a separate matched fixed-desktop test, Add images to clipboard history is enabled and a GTK 3 owner offers both nonempty text SYS046-S08-DUAL-20261119 and a valid 64x64 PNG in the same X11 CLIPBOARD item.

- Steps to Reproduce:
  1. Open an HTML document in LibreOffice Writer containing <p>SYS046 rich clipboard <strong>bold word</strong></p>. Select all document text and press Ctrl+C. Check X11 CLIPBOARD targets with xclip -selection clipboard -t TARGETS -o; text/html and text/plain;charset=utf-8 are both offered, and the HTML payload includes a bold tag.
  2. Copy SYS046-AFTER-RICH-20261119 as plain text. Open the Diodon history menu; confirm both the new plain-text item and the earlier 'SYS046 rich clipboard bold word' item appear.
  3. Select the earlier Writer item in Diodon's menu. Query X11 CLIPBOARD targets and read its text/html and plain-text outputs with xclip.
  4. Build the included s08_clipboard_provider.c with GTK 3, run it as dual SYS046-S08-DUAL-20261119 original.png, and confirm that one CLIPBOARD owner supplies nonempty UTF8_STRING and a decodable image/png payload.
  5. Open Diodon's history menu and confirm the dual-target item is present. Copy a different text marker, reopen the menu, and activate the saved SYS046-S08-DUAL-20261119 item with Automatically paste selected item disabled.
  6. Read the restored TARGETS, UTF8_STRING and image/png target. As matched controls, use the same provider's image mode with the same 64x64 PNG and its text mode with a distinct marker; after another copy, select the saved image-only row and inspect the restored image/png. Restore the original Diodon settings.

- Expected Behavior:
  Selecting either saved multi-target item should restore its original non-text target alongside plain text: text/html for the Writer copy and image/png for the GTK dual-target copy.

- Basis for Expected Behavior:
  Both original clipboard owners actually offered the respective non-text target and plain text before Diodon stored the item. The Writer HTML payload contained a bold tag. With Add images to clipboard history enabled, the same GTK provider's image-only control was stored and restored as a decodable image; its text-only control was stored as text. A history selection purporting to restore the saved item should retain these usable targets.

- Actual Behavior:
  In the observed run, the Writer clipboard offered text/html with a 509-byte payload containing bold markup. After another copy and selection of the Writer row at 06:35:27 UTC, its exact 31-character plain text remained but text/html was absent and requesting it returned 'Error: target text/html not available'. In the separate 12:22-12:23 UTC GTK dual-target run, original UTF8_STRING and a decodable 64x64 image/png were both present. After another copy and selection from Diodon history, only the original text remained; image/png was absent and requesting it returned 'Error: target image/png not available'. The same provider's saved image-only control restored a decodable 64x64 image.

- Affected Workflow and User Impact:
  A saved formatted-text item loses formatting metadata, and a saved text-plus-image item loses its image target when restored from Diodon history. Users cannot use the missing target for rich-text or image pasting after a later copy. These are two observed variants of non-text target loss in one canonical group. The Writer check inspected X11 targets before a destination paste; the GTK check does not claim Firefox Copy Image has a text target.

- Reproducibility:
  Consistently reproducible

### BUG-004: Automatic paste goes to an adjacent window when the history menu overlaps it

- Environment and Preconditions:
  Diodon 1.13.0 runs on the fixed GNOME/Xorg desktop with focus-follows-mouse ('sloppy'), Automatically paste selected item enabled, and use-primary disabled. Gedit is the intended target and Geany is an adjacent window. Their frames do not overlap, but a Diodon history menu opened from gedit can extend over Geany. The copied history entry is SYS046-AUTOPASTE-20261119.

- Steps to Reproduce:
  1. Place gedit on the left and Geany on the right. Put 'Target: ' in gedit and 'Other: ' in Geany. Copy SYS046-AUTOPASTE-20261119 so it is a visible Diodon history entry.
  2. Activate gedit, position the pointer near its right edge (about x=710, y=420 in the 1920x1080 test), and invoke Diodon. The menu opens across the boundary into Geany. Click the first history row at a point over Geany (about x=900, y=438).
  3. For a control, reset both editors, activate gedit, open the same menu wholly inside gedit (pointer about x=480, y=420), and click the same first row inside gedit (about x=550, y=438).

- Expected Behavior:
  Automatic paste should go to the editor that had focus when its Diodon history menu was invoked, regardless of where the menu row lies over adjacent windows.

- Basis for Expected Behavior:
  Diodon's Automatically paste selected item preference promises a paste into the current work target. Launchpad issue 1995826 gives this focus-follows-mouse overlap sequence and expects Diodon to retain the calling window. The control shows that the entry and paste action work when the menu stays inside that target.

- Actual Behavior:
  At about 2026-11-19 07:26 UTC, gedit was active before and while the menu was open. Moving onto the first row over Geany and clicking changed the active window to Geany; the marker was appended after 'Other: ' there, while gedit still showed only 'Target: '. In the same layout, selecting that row with the menu wholly inside gedit appended the marker after 'Target: ' in gedit and left Geany at 'Other: '.

- Affected Workflow and User Impact:
  A user choosing a clipboard item from a menu that crosses into another window can paste private or unintended content into the wrong application. The observed failure is limited to this focus-follows-mouse overlapping-menu layout.

- Reproducibility:
  Consistently reproducible

### BUG-005: A clipboard offering only a file URI is omitted from history

- Environment and Preconditions:
  Diodon 1.13.0 is running on the fixed GNOME/Xorg desktop with clipboard monitoring enabled. A local file /home/qa/work/SYS046-URI-RECHECK-FILE.txt exists. The source clipboard offers only the standard text/uri-list target containing its file URI; a plain-text clipboard item is used as a normal control.

- Steps to Reproduce:
  1. Copy SYS046-URI-RECHECK-CONTROL as plain text with xclip -selection clipboard -i. Open Diodon and confirm that this control appears as the newest history row.
  2. Place file:///home/qa/work/SYS046-URI-RECHECK-FILE.txt followed by CRLF on the X11 CLIPBOARD with xclip -selection clipboard -t text/uri-list -i. Confirm TARGETS offers text/uri-list and reading that target returns the URI.
  3. Wait two seconds and reopen Diodon's menu; inspect whether a new file item appears above the control.

- Expected Behavior:
  The file URI clipboard item should be captured as a file history entry so it can be selected again after a later copy.

- Basis for Expected Behavior:
  Diodon supports file entries: its FileClipboardItem and clipboard manager handle URI data, and a Nautilus file-copy control on the same fixed build was captured and restored. text/uri-list is a standard X11 clipboard representation for file URIs, and Launchpad's file-copy support reports provide the workflow context.

- Actual Behavior:
  In the observed run, TARGETS listed text/uri-list and reading it returned the existing file's URI. The menu still showed SYS046-URI-RECHECK-CONTROL as the newest entry and no file row. In the fixed source, ClipboardManager.check_clipboard enters its URI branch only inside if(text_available), so a URI-only source never emits on_uris_received.

- Affected Workflow and User Impact:
  A user copying a file from an application that offers only text/uri-list cannot retrieve that file from Diodon's history after another copy. The observation does not claim that Nautilus's usual multi-target copy fails; that path was a successful control.

- Reproducibility:
  Consistently reproducible

### BUG-006: Automatic paste does not enter text in GNOME Terminal with the shipped settings

- Environment and Preconditions:
  Diodon 1.13.0 runs on the fixed GNOME/Xorg desktop with Automatically paste selected item=true, use-clipboard=true, use-primary=false, and the shipped app-paste-keybindings. GNOME Terminal 3.44.0 uses /usr/libexec/gnome-terminal-server. A terminal runs cat to capture received keystrokes.

- Steps to Reproduce:
  1. Copy SYS046-TERMINAL-REPEAT-20261119 to the X11 clipboard and confirm it is the newest Diodon menu entry.
  2. Focus GNOME Terminal, invoke Diodon, and choose that newest entry; observe the terminal before sending any manual paste key.
  3. Press Return and then manually press Ctrl+Shift+V followed by Return. Compare the captured terminal input from automatic selection with the manual paste control.

- Expected Behavior:
  With Automatically paste selected item enabled, selecting the history entry should enter its text into the focused terminal, as it does in supported text editors.

- Basis for Expected Behavior:
  The fixed settings expose Automatically paste selected item and include a GNOME Terminal-specific paste-key mapping. The full Launchpad 1388083 discussion identifies Ctrl+Shift+V as the terminal paste key and describes the app-paste-keybindings feature added for this use case. Manual Ctrl+Shift+V is a working same-terminal control.

- Actual Behavior:
  With the default desktop settings, clicking the first menu entry did not enter the marker. The terminal showed a literal ^ control prefix after the automatic action; pressing Return produced a carriage return rather than marker text. Manual Ctrl+Shift+V immediately entered the exact marker, and the captured file contained it. The active terminal process was /usr/libexec/gnome-terminal-server, while the shipped mapping lists /usr/lib/gnome-terminal/gnome-terminal-server. Overriding the mapping with the active process path did not restore automatic paste; the failure is not attributable to that path mismatch alone.

- Affected Workflow and User Impact:
  A user selecting a Diodon item for a GNOME Terminal command line must paste it manually even though automatic paste is enabled. The check is limited to GNOME Terminal 3.44.0 under the fixed Xorg desktop and shipped settings; it does not claim all terminals fail.

- Reproducibility:
  Consistently reproducible

### BUG-007: Restoring a file whose name contains # changes its URI to a different path

- Environment and Preconditions:
  Diodon 1.13.0 runs on the fixed GNOME/Xorg desktop. The real local file /home/qa/work/SYS046-URI-HASH#CASE.txt exists. A GTK clipboard provider offers both UTF8_STRING containing that path and text/uri-list containing its correctly escaped file URI. Diodon has clipboard monitoring enabled.

- Steps to Reproduce:
  1. Create /home/qa/work/SYS046-URI-HASH#CASE.txt and run the included GTK clipboard provider with that path. Confirm text/uri-list returns file:///home/qa/work/SYS046-URI-HASH%23CASE.txt and that GLib resolves it to the existing file.
  2. Open Diodon and confirm the file appears as the newest history row. Copy a distinct plain-text control marker, reopen Diodon, and select the saved file row.
  3. Read the restored text/uri-list and x-special/gnome-copied-files targets. Resolve the URI with GLib and compare the resulting path and existence with the original URI.

- Expected Behavior:
  Re-selecting the saved file should restore a URI identifying the same existing file, with the # in the filename percent-encoded as %23.

- Basis for Expected Behavior:
  The original GTK provider returns the escaped URI for the existing file, and Diodon's file-history row promises to restore that clipboard item. The fixed FileClipboardItem.convert_to_uris implementation constructs a file URI by concatenating 'file://' with the saved path; URI syntax treats an unescaped # as a fragment delimiter.

- Actual Behavior:
  At 08:33-08:34 UTC the original text/uri-list returned file:///home/qa/work/SYS046-URI-HASH%23CASE.txt and GLib resolved it to the existing #CASE.txt file. After choosing the saved row, both restored URI targets contained file:///home/qa/work/SYS046-URI-HASH#CASE.txt without %23. GLib resolved that URI to /home/qa/work/SYS046-URI-HASH, which does not exist. The separate plain-text control appeared in history, proving the copy transition occurred.

- Affected Workflow and User Impact:
  A user who restores a copied file with # in its filename gets a clipboard URI that identifies a nonexistent, truncated path, so a file paste from that history item cannot address the original file. The observation is limited to this reserved-character filename and the tested GTK multi-target source; it does not claim that every Nautilus file copy fails.

- Reproducibility:
  Consistently reproducible

### BUG-008: A copied file whose name contains a newline is restored as plain text without its file URI

- Environment and Preconditions:
  Diodon 1.13.0 at fixed commit 6d8bac769e158c051ade8de867764b90fcfea916 runs on GNOME/Xorg. A GTK 3 provider copies two real files under /home/qa/work/S03: ordinary S03-PLAIN-20261119.txt and S03-LINE followed by a literal newline and BREAK-20261119.txt. For each, the provider offers UTF8_STRING with the exact path and text/uri-list with a valid file URI; the newline URI contains %0A. Instant paste was temporarily disabled for history selection and restored to true afterward.

- Steps to Reproduce:
  1. Copy the ordinary file from the included GTK provider. Read its UTF8_STRING and text/uri-list, confirm GLib resolves the URI to the existing file, and inspect Diodon's ordinary file-history row.
  2. Copy the newline-named file from the same provider. Confirm its original text has the literal newline and its URI contains %0A and resolves to that existing file. Allow Diodon to record the item; a later menu shows a row named /home/qa/work/S03/S03-LINE BREAK-20261119.txt.
  3. With instant paste disabled, select the ordinary file row from Diodon's menu, then read restored TARGETS and text/uri-list. Repeat for the newline file row and compare both outputs.

- Expected Behavior:
  The newline-named file should remain a usable file-history item with its URI when selected, as the ordinary file does. Its legal filename and unambiguous percent-encoded URI should not cause Diodon to restore only a text path.

- Basis for Expected Behavior:
  The same provider offers a valid URI for both existing files, and Diodon restores text/uri-list plus x-special/gnome-copied-files for the ordinary control. Unix permits newline in a filename. The fixed FileClipboardItem converts a plain path by splitting it on newline, which cannot represent this single path even though the provided URI is valid.

- Actual Behavior:
  The first menu check at 12:31 UTC did not yet show the newline item, but a later menu at 12:41 showed it, so permanent omission is not claimed. At 12:46 UTC, selecting the ordinary row restored text/uri-list with file:///home/qa/work/S03/S03-PLAIN-20261119.txt and x-special/gnome-copied-files. Selecting the newline row restored its exact two-line text path but no text/uri-list target; an explicit request returned 'Error: target text/uri-list not available'. Instant paste was restored to true.

- Affected Workflow and User Impact:
  A copied file with a newline in its name can appear in Diodon's menu yet lose file identity when restored, so the resulting clipboard cannot be used as a file copy through the URI target. The test directly establishes target loss, not a completed paste into Nautilus.

- Reproducibility:
  Consistently reproducible

### BUG-009: A PRIMARY selection made while the mouse button is down is never added after release

- Environment and Preconditions:
  Diodon 1.13.0 at fixed commit 6d8bac769e158c051ade8de867764b90fcfea916 runs on GNOME/Xorg. The Use primary selection setting is temporarily enabled and Synchronize clipboards is disabled. A controlled GTK 3 provider keeps the PRIMARY selection and its text available after button release.

- Steps to Reproduce:
  1. Enable Use primary selection and disable Synchronize clipboards. Hold the left mouse button with xdotool mousedown 1. Run the included GTK 3 provider with SYS046-S04-HELD-20261119; confirm its before_set and after_set logs show button1=1 and xclip can read that exact PRIMARY text.
  2. Release the button without changing PRIMARY ownership. Confirm xinput shows button[1]=up and xclip still reads the held text. Wait three seconds, open Diodon's history menu and inspect its rows.
  3. For a matched control, run the same provider with SYS046-S04-RELEASED-20261119 after button release. Confirm the pointer is up, the PRIMARY text is readable, and reopen the same menu.

- Expected Behavior:
  A persistent valid PRIMARY selection should become available in history after the selection gesture finishes. Ignoring transient changes while the button is down should not permanently discard the final selection when ownership remains unchanged.

- Basis for Expected Behavior:
  The fixed PrimaryClipboardManager explicitly supports PRIMARY text and checks the button state to prevent intermediate selections from flooding history. The user's enabled primary-history setting and the successful same-provider released-button control establish that persistent PRIMARY text is eligible for capture. Its fixed check_clipboard path has no release retry after an owner change rejected while BUTTON1_MASK is set.

- Actual Behavior:
  In the observed run, the GTK provider took PRIMARY ownership while button1=1 and served SYS046-S04-HELD-20261119. After release, button[1]=up and that exact text was still readable, but the Diodon menu had 44 children and no held marker. The same provider taking ownership with button1=0 served SYS046-S04-RELEASED-20261119; the next menu had 45 children with that marker first. The original use-primary and synchronize-clipboards values were restored to false.

- Affected Workflow and User Impact:
  A selection source that takes PRIMARY ownership during a mouse gesture and retains it after release can be missed by Diodon history until a later owner change. This check uses a controlled GTK provider; it does not claim the earlier named Geany or Devhelp selections exhibit this timing.

- Reproducibility:
  Consistently reproducible

### BUG-010: A file path containing the home directory string in its middle gets a false tilde in its history label

- Environment and Preconditions:
  Diodon 1.13.0 at commit 6d8bac769e158c051ade8de867764b90fcfea916 runs on GNOME/Xorg as qa, whose home directory is /home/qa. The same GTK 3 file-copy provider offers both text and text/uri-list for two existing files: /home/qa/S09-HOME-20261119.txt and /tmp/home/qa/S09-NESTED-20261119.txt.

- Steps to Reproduce:
  1. Create both files. Copy /home/qa/S09-HOME-20261119.txt with the included GTK provider; verify its URI resolves to that file and open Diodon's history menu to inspect the newest file label.
  2. Copy /tmp/home/qa/S09-NESTED-20261119.txt from the same provider; verify its URI resolves to the existing nested file and reopen the history menu immediately while its provider is active.
  3. Compare the newest label with the actual nested path and with the ordinary home-directory control label.

- Expected Behavior:
  The home-directory prefix /home/qa may be abbreviated to ~ for the first file. The unrelated /home/qa substring inside /tmp/home/qa/... should stay literal, so the second row names /tmp/home/qa/S09-NESTED-20261119.txt rather than a different nonexistent path.

- Basis for Expected Behavior:
  A tilde in a path label conventionally denotes the user's home directory only at the start of the path. The provider's URI resolves to /tmp/home/qa/S09-NESTED-20261119.txt and the ordinary control demonstrates Diodon's intended home-prefix abbreviation. The fixed FileClipboardItem constructor calls p.replace(home, "~") on the entire path, replacing an interior match too.

- Actual Behavior:
  In the observed run, the ordinary file appeared as ~/S09-HOME-20261119.txt. The nested file's original URI resolved to the existing /tmp/home/qa/S09-NESTED-20261119.txt, but the next menu's newest row was /tmp~/S09-NESTED-20261119.txt. That label names a different, nonexistent path. No restored file bytes or destination paste was tested in this run.

- Affected Workflow and User Impact:
  Users scanning file-history entries see an incorrect location for a copied file whenever the home-directory string occurs inside another path. This can make the entry appear to refer to a nonexistent file and mislead selection. The observed defect is in the displayed label, not in the original copied URI or a proven paste failure.

- Reproducibility:
  Consistently reproducible

### BUG-011: The 100-item panel indicator menu cannot be scrolled to older clipboard entries

- Environment and Preconditions:
  Diodon 1.13.0 at fixed commit 6d8bac769e158c051ade8de867764b90fcfea916 runs on Ubuntu 22.04 GNOME/Xorg with ubuntu-appindicators@ubuntu.com enabled. The existing Zeitgeist history has 111 distinct subjects after 65 unique test copies; recent-items-size is set to 100. The panel's Diodon indicator is under the top-right ellipsis; direct invocation of the same binary opens its GTK history menu.

- Steps to Reproduce:
  1. With at least 100 distinct clipboard-history subjects, set recent-items-size to 100. Open Diodon from its panel indicator and note the newest visible entry, SYS046-LP1787372-ITEM-65-20261119, and that the menu extends below the 1920x1080 screen.
  2. Move the pointer inside the panel menu and send 90 downward wheel clicks at x=1750,y=750. Reopen and send 180 downward wheel clicks near its lower edge at x=1800,y=1010; inspect both screenshots for movement toward old entries and Clear.
  3. Open Diodon's direct GTK menu under the same history-size setting. Send downward wheel clicks within that menu and inspect its visible contents and accessibility tree; continue until the older image entries and Clear appear.

- Expected Behavior:
  The panel indicator's history list should allow scrolling to older items and the Clear command when it exceeds the screen height, as the direct menu does. A 100-item limit should not make most of those items unreachable through that entry point.

- Basis for Expected Behavior:
  The fixed menu provides 100 recent items plus Clear, Preferences and Quit; its direct GTK route has working wheel navigation to the bottom. The complete 7/7-comment LP-1787372 discussion describes the panel-versus-hotkey menu discrepancy at 100 items, and this run tests the corresponding panel-versus-direct distinction on the selected GNOME AppIndicator environment.

- Actual Behavior:
  In the observed run, the panel menu began with item 65 and ran below the screen; 90 downward wheel clicks left the same top item visible. At 13:07 UTC, 180 clicks near the bottom again left item 65 at the top and did not expose older entries or Clear. The direct menu accessibility tree had 103 children (100 history rows plus three commands); wheel navigation moved through older items and the 220-click control visibly reached Clear, Preferences and Quit. The history-size setting was restored to 51.

- Affected Workflow and User Impact:
  A user opening a long history from the panel indicator cannot reach older entries or Clear with the mouse wheel in this GNOME AppIndicator route, while the direct menu can. This check does not claim that keyboard navigation is impossible or that every indicator host has the same behavior.

- Reproducibility:
  Consistently reproducible

### BUG-012: An application paste keybinding using Alt is sent without the Alt modifier

- Environment and Preconditions:
  Diodon 1.13.0 at fixed commit 6d8bac769e158c051ade8de867764b90fcfea916 runs on the GNOME/Xorg desktop. Automatically paste selected item and use-clipboard are enabled, use-primary is disabled. The application-specific app-paste-keybindings array temporarily contains /home/qa/work/s10_alt_paste_app|<Alt>v, exactly matching the active GTK target executable.

- Steps to Reproduce:
  1. Build and run the included GTK target. It logs received key values and modifier state and pastes the clipboard text into its entry only when Alt+V is received. Focus it and copy SYS046-S10-ALT-PASTE-20261119.
  2. Press Alt+V manually. Confirm the target logs key=118 with alt=1 and paste=SYS046-S10-ALT-PASTE-20261119, then clear the entry while keeping the target window active.
  3. Configure Diodon's app-paste-keybindings with the exact target executable path and <Alt>v. Select the marker from Diodon's history menu, inspect the target's key log, and then press Alt+V manually again as a post-action control.

- Expected Behavior:
  When the selected application keybinding is <Alt>v, automatic paste should send Alt+V to that active application, as the same manual shortcut does.

- Basis for Expected Behavior:
  The fixed setting describes application-specific paste keybindings using a path and accelerator. The target's matching executable path is active, the configured GSettings value is confirmed, and the manual Alt+V controls prove that this exact shortcut performs paste. The fixed Utility.perform_key_event parses the accelerator but emits only Control and Shift modifiers, leaving Alt unhandled.

- Actual Behavior:
  In the observed run, the first manual Alt+V produced key=118 state=8 alt=1 and pasted the exact marker. Diodon's menu selection activated the marker, the target remained active, but its next key event was key=118 state=0 alt=0 and no new paste line appeared. A second manual Alt+V immediately produced alt=1 and pasted the marker again. The original keybindings array and settings were restored.

- Affected Workflow and User Impact:
  Automatic paste silently fails for an application that requires an Alt-modified paste shortcut even when Diodon is configured with that application's exact executable path. The event log directly shows the wrong modifier state.

- Reproducibility:
  Consistently reproducible

### BUG-013: Copying the same text again after privacy mode is disabled does not add it to history

- Environment and Preconditions:
  Diodon 1.13.0 at fixed commit 6d8bac769e158c051ade8de867764b90fcfea916 runs on GNOME/Xorg with a healthy Zeitgeist service. The Zeitgeist Blacklist.GetTemplates result is empty before and after the test. A temporary block-all template matching application://diodon.desktop is added through the real session D-Bus interface and removed before the retry. Distinct A and B markers are copied through the X11 CLIPBOARD selection.

- Steps to Reproduce:
  1. Verify the Zeitgeist blacklist has no templates. Copy SYS046-S07-BASE-20261119 with privacy off and confirm it has a database event and a Diodon history row.
  2. Add the included temporary block-all event template for Diodon. Copy SYS046-S07-A-20261119; confirm the clipboard serves A, the privacy menu warning appears, and no A event is stored.
  3. Remove the template and confirm GetTemplates returns an empty map. Copy the same A again from a new X11 clipboard owner. Confirm its bytes, inspect database events and the Diodon menu. Then copy distinct SYS046-S07-B-20261119 under the same restored privacy state and compare its event and menu row.

- Expected Behavior:
  Once privacy mode is disabled, a new clipboard copy of A should be saved to history, even if identical text was copied while privacy mode intentionally blocked storage. The healthy B control should not be the only post-privacy item that can enter history.

- Basis for Expected Behavior:
  The privacy warning says no new items are added while privacy mode is enabled; removal restores normal capture. A was never stored during privacy mode, so treating it as already recorded after removal loses a valid user copy. The fixed storage.add_item updates current_items even when log.insert_events fails or is blocked, and Controller.add_item skips a later item equal to that current item.

- Actual Behavior:
  In the observed run, BASE produced stored events and a history row. With block-all active, A remained readable from the clipboard but had no event and the menu showed a privacy warning. After template removal, GetTemplates was empty; a second clipboard copy served byte-identical A, but the event query still returned [] and the menu lacked A. Distinct B then produced event 334 and appeared as the newest row. Final GetTemplates remained empty.

- Affected Workflow and User Impact:
  A user who copies text during privacy mode and then turns privacy mode off can copy that same content again without it entering Diodon history. A different copy works, making the loss dependent on content equality across the privacy transition. The result is limited to this real Zeitgeist blacklist transition; no generic database write failure is claimed.

- Reproducibility:
  Consistently reproducible

### BUG-014: Re-enabling the indicator plugin leaves its history menu frozen at the old entries

- Environment and Preconditions:
  Diodon 1.13.0 at fixed commit 6d8bac769e158c051ade8de867764b90fcfea916 runs on GNOME/Xorg with the bundled indicator plugin active and ubuntu-appindicators@ubuntu.com enabled. The original active-plugins setting is ['indicator']; it is temporarily set to [] and then restored to ['indicator'] while the same Diodon process remains running.

- Steps to Reproduce:
  1. Copy SYS046-S11-BEFORE-20261119 and open the top-panel Diodon indicator menu; confirm that marker is the first history row.
  2. Set net.launchpad.Diodon.plugins active-plugins to [] and confirm the panel indicator disappears. Set it back to ['indicator'] and confirm the panel entry returns without restarting Diodon.
  3. Copy SYS046-S11-AFTER-20261119 and verify the current clipboard serves it. Open the re-enabled panel indicator menu, then invoke Diodon directly to open its GTK history menu and compare the newest rows.

- Expected Behavior:
  After the indicator plugin is re-enabled, its menu should resume tracking current clipboard history, so the new AFTER entry appears just as it does in the direct Diodon menu.

- Basis for Expected Behavior:
  The indicator plugin is a bundled route to the same Diodon history. The direct menu confirms the new item was saved, and the panel menu worked before toggling the plugin. In fixed indicator-plugin.vala, deactivate disconnects controller.on_recent_menu_changed, but activate reconnects it only when indicator is null, which is false after a prior activation.

- Actual Behavior:
  In the observed run, the plugin setting changed from ['indicator'] to [] and back. The panel entry disappeared and returned. After copying AFTER, the clipboard and direct Diodon menu showed SYS046-S11-AFTER-20261119, with BEFORE second; the panel menu still began with SYS046-S11-BEFORE-20261119 and lacked AFTER. The original setting remained ['indicator'] afterward. After preserving this failure, the fixed Diodon process was restarted with its required library path; a fresh clipboard marker then appeared first in the panel, confirming that a fresh plugin instance resumes live updates.

- Affected Workflow and User Impact:
  Users who disable and re-enable the bundled indicator plugin see a stale clipboard-history menu from the panel even while new copies are recorded and available from Diodon's direct menu. The observation concerns live menu refresh in this one-process GNOME AppIndicator session, not storage loss.

- Reproducibility:
  Consistently reproducible

### BUG-015: Copying a file path as plain text hides the saved file item because both types share one history identity

- Environment and Preconditions:
  Diodon 1.13.0 at fixed commit 6d8bac769e158c051ade8de867764b90fcfea916 runs on the selected GNOME/Xorg desktop. The existing file /home/qa/work/S12-COLLISION-20261119.txt is first copied by a GTK provider offering both its exact path as UTF8_STRING and a valid text/uri-list. The same path bytes are then copied as plain text with no URI target.

- Steps to Reproduce:
  1. Create /home/qa/work/S12-COLLISION-20261119.txt. Copy a different text marker and confirm Diodon's menu updates normally.
  2. Use a GTK clipboard provider to copy the file with UTF8_STRING equal to the absolute path and text/uri-list equal to file:///home/qa/work/S12-COLLISION-20261119.txt. Confirm both targets and the ~/work/S12-COLLISION-20261119.txt file row in Diodon's history.
  3. Copy the exact same absolute path string as plain text, without text/uri-list. Open Diodon's history menu and inspect the rows; select the remaining path row with automatic paste disabled and query its clipboard targets.

- Expected Behavior:
  The saved file copy and the later plain-text path represent different clipboard data. Both should remain independently selectable in history, or the saved file item should at least remain recoverable with its URI target.

- Basis for Expected Behavior:
  The source provides a valid file URI before the later text copy, and Diodon initially displays a file history row. FileClipboardItem and TextClipboardItem are separate categories and restore different targets. Fixed source gives both classes SHA1 of their raw path/text as checksum, then ZeitgeistClipboardStorage uses dav: plus that checksum as the subject URI and asks for MOST_RECENT_SUBJECTS; no category discriminator is included.

- Actual Behavior:
  In the observed run, the file copy produced a file row labeled `~/work/S12-COLLISION-20261119.txt`. After copying the same path as plain text, that file row disappeared and a plain-text row labeled `/home/qa/work/S12-COLLISION-20261119.txt` took its place. Read-only Zeitgeist records show FileDataObject event 341 and PlainTextDocument event 342 share the subject URI `dav:72a1c3b96c4fb95ae59bd3a27d3df38bf45096e4`. At 13:40 UTC, selecting the remaining row restored text but offered no `text/uri-list`; the original file source had offered a valid file URI.

- Affected Workflow and User Impact:
  A user who saves a copied file, then copies its pathname as text, cannot choose the earlier file item from the visible history or restore its file URI through that row.

- Reproducibility:
  Consistently reproducible

- Additional Observation:
  Comparison setup: On a disposable QA login/profile, open a terminal through xvfb-run -a dbus-run-session -- bash. Keep that session for all processes in one comparison. No network service or TCP debugging is used. Common setup: Choose a fresh absolute qa_case_dir under a user-writable temporary directory. Create data, config, cache and logs subdirectories. Export XDG_DATA_HOME, XDG_CONFIG_HOME and XDG_CACHE_HOME to those directories, NO_AT_BRIDGE=1, G_MESSAGES_DEBUG=all and GSETTINGS_SCHEMA_DIR=/opt/swe-gui/apps/diodon/share/glib-2.0/schemas. Use the actual QA login HOME; do not change other users or reuse their profiles. Common setup: Before launching any service, run dbus-update-activation-environment XDG_DATA_HOME XDG_CONFIG_HOME XDG_CACHE_HOME HOME. For the DBus-history comparison also export ZEITGEIST_LOG_DIRECT_READ=0 and include it in this update. Common setup: Start openbox and zeitgeist-daemon --no-datahub in this session with separate logs and retain their exact process IDs. Wait 2 seconds for the original service warmup; require a healthy daemon before interpreting an application result. Common setup: Use gsettings set/get net.launchpad.Diodon.clipboard for every stated setting and read values back in the same session. Image scenarios require add-images=true and use-clipboard=true; set use-primary=false except the explicit precedence target. Common setup: Launch the fixed /opt/swe-gui/bin/diodon entrypoint and retain its PID. This wrapper provides fixed libraries and schemas. Stop only the identified processes owned by this disposable session when the recipe is finished. A crash or failed setup must not be counted as a valid negative. Observation method: Use xclip -selection clipboard -o and its -t TARGETS/image/png/UTF8_STRING/text/uri-list forms for served input readback, xwininfo -root -tree for menu presence, process status and app logs for crash state. For history-event counts read only the test XDG_DATA_HOME/zeitgeist/activity.sqlite via Python sqlite3; never edit the database. Query: select e.id,t.value from event e left join text t on e.subj_text=t.id order by e.id. Event numbers can differ between fresh databases. Package setup: in the common session read back add-images=true, then invoke /opt/swe-gui/helpers/diodon/image-dimension-provider narrow, square and control in that order, allowing capture and reading image/png for each. The unchanged GTK source generates exact red1x4, red2x2 and blue2x2 inputs. Inspect actual history between steps. In the real Xvfb/DBus component, readable red PNGs of 1x4 and 2x2 dimensions share the same four-pixel bytes. Only the first [1x4] event was retained; a blue 2x2 image created a separate event. This component observation shows image-geometry history identity loss; it does not establish GUI paste behavior.

### BUG-016: An open Preferences checkbox stays stale after its setting changes externally and reverses the next click

- Environment and Preconditions:
  Diodon 1.13.0 at fixed commit 6d8bac769e158c051ade8de867764b90fcfea916 is running on the GNOME/Xorg desktop. Preferences is open on Clipboard, and Use primary selection and net.launchpad.Diodon.clipboard use-primary both initially read false.

- Steps to Reproduce:
  1. Open Diodon Preferences and keep the Clipboard page visible. Check that Use primary selection is unchecked and gsettings get net.launchpad.Diodon.clipboard use-primary returns false.
  2. While the window remains open, set that same key to true with gsettings. Re-read the key and inspect the existing checkbox.
  3. Click the still-unchecked Use primary selection checkbox once; inspect its state and read the setting again. Restore the original setting after recording the result.

- Expected Behavior:
  The open preference control should reflect the current setting after an external change. A click on a visibly unchecked control should enable the option, rather than disable an already-enabled setting.

- Basis for Expected Behavior:
  The checkbox is the application's visible editor for this exact GSettings key. The setting's external value is the persisted state; presenting its opposite makes the next user action perform the opposite of what the UI indicates. This is a direct state-consistency expectation, independent of a later fix or issue request.

- Actual Behavior:
  The archived fixed-pin run at 2026-11-19 13:45:36-13:45:39 UTC logged ui_checked=False setting=false initially, then ui_checked=False setting=true after the external update. After one checkbox action it logged ui_checked=True setting=false. Screenshots show the unchecked and checked states, and the script's finally block restored setting=false. The probe exited 0 and its nine source files were preserved locally.

- Affected Workflow and User Impact:
  Someone changing the primary-selection preference while its settings window is open can see a misleading checkbox and unintentionally turn the option off when trying to turn it on. This observation is limited to an external setting change during an already-open window.

- Reproducibility:
  Consistently reproducible

### BUG-017: Starting Diodon with a saved checksum leaves the clipboard unchanged

- Environment and Preconditions:
  Fixed build 6d8bac769e158c051ade8de867764b90fcfea916. Fresh Xvfb display and dbus-run-session, healthy zeitgeist-daemon --no-datahub, and isolated XDG data/config/cache and HOME. Fixed Diodon 1.13.0. Use the common-session setup below with the deployed helpers and fixtures; install the listed dependencies first.

- Steps to Reproduce:

  1. Complete common setup: On a disposable QA login/profile, open a terminal through xvfb-run -a dbus-run-session -- bash. Keep that session for all processes in one comparison. No network service or TCP debugging is used.
  2. Common setup: Choose a fresh absolute qa_case_dir under a user-writable temporary directory. Create data, config, cache and logs subdirectories. Export XDG_DATA_HOME, XDG_CONFIG_HOME and XDG_CACHE_HOME to those directories, NO_AT_BRIDGE=1, G_MESSAGES_DEBUG=all and GSETTINGS_SCHEMA_DIR=/opt/swe-gui/apps/diodon/share/glib-2.0/schemas. Use the actual QA login HOME; do not change other users or reuse their profiles.
  3. Common setup: Before launching any service, run dbus-update-activation-environment XDG_DATA_HOME XDG_CONFIG_HOME XDG_CACHE_HOME HOME. For the DBus-history comparison also export ZEITGEIST_LOG_DIRECT_READ=0 and include it in this update.
  4. Common setup: Start openbox and zeitgeist-daemon --no-datahub in this session with separate logs and retain their exact process IDs. Wait 2 seconds for the original service warmup; require a healthy daemon before interpreting an application result.
  5. Common setup: Use gsettings set/get net.launchpad.Diodon.clipboard for every stated setting and read values back in the same session. Image scenarios require add-images=true and use-clipboard=true; set use-primary=false except the explicit precedence target.
  6. Common setup: Launch the fixed /opt/swe-gui/bin/diodon entrypoint and retain its PID. This wrapper provides fixed libraries and schemas. Stop only the identified processes owned by this disposable session when the recipe is finished. A crash or failed setup must not be counted as a valid negative.
  7. Observation method: Use xclip -selection clipboard -o and its -t TARGETS/image/png/UTF8_STRING/text/uri-list forms for served input readback, xwininfo -root -tree for menu presence, process status and app logs for crash state. For history-event counts read only the test XDG_DATA_HOME/zeitgeist/activity.sqlite via Python sqlite3; never edit the database. Query: select e.id,t.value from event e left join text t on e.subj_text=t.id order by e.id. Event numbers can differ between fresh databases.
  8. Start a resident Diodon in the common session and copy exact no-newline text SYS046-COLD-CHECKSUM-20261120; confirm a real stored item. Its SHA1 is86ae553cee5d4722ef3eaed18d2ac9b43c88f119. Stop only the known Diodon PID and verify exit; do not identify zombies as live instances.
  9. After1 second put SYS046-OTHER-COLD on CLIPBOARD, cold-launch /opt/swe-gui/bin/diodon 86ae553cee5d4722ef3eaed18d2ac9b43c88f119, wait3 seconds and read CLIPBOARD. While this same process is resident put SYS046-OTHER-WARM, repeat identical checksum invocation, wait1 second and read back.
  10. With the saved SYS046-COLD-CHECKSUM-20261120 text item and healthy Zeitgeist database, stop the identified Diodon process and put a distinct marker on CLIPBOARD.
  11. Invoke the fixed Diodon executable with saved checksum 86ae553cee5d4722ef3eaed18d2ac9b43c88f119 and read CLIPBOARD.
  12. With Diodon now resident, set another marker, invoke the identical checksum, and read CLIPBOARD; the recorded confirmation used a second session and distinguished zombie PIDs from active processes.

- Expected Behavior:
  The supported checksum invocation should select the stored item whether or not Diodon was already running.

- Basis for Expected Behavior:
  The identical checksum restores the saved text when invoked against the resident process in the paired controls.

- Actual Behavior:
  Cold checksum CLI invocation left the distinct CLIPBOARD text unchanged; the same checksum invoked while Diodon was resident restored the stored text. The paired result was repeated in a second session after verifying the saved dav: URI and that pre-existing Diodon PIDs were zombies, not active processes.

- Affected Workflow and User Impact:
  A direct history-item invocation fails when it must start the application first.

- Reproducibility:
  Consistently reproducible

### BUG-018: A menu activation during initial history loading is lost

- Environment and Preconditions:
  Fixed build 6d8bac769e158c051ade8de867764b90fcfea916. Real Diodon 1.13.0 with Zeitgeist 1.0.3-4ubuntu1 on Ubuntu 22.04 Xvfb/Openbox/DBus. Use the common-session setup below with the deployed helpers and fixtures; install the listed dependencies first.

- Steps to Reproduce:

  1. Complete common setup: On a disposable QA login/profile, open a terminal through xvfb-run -a dbus-run-session -- bash. Keep that session for all processes in one comparison. No network service or TCP debugging is used.
  2. Common setup: Choose a fresh absolute qa_case_dir under a user-writable temporary directory. Create data, config, cache and logs subdirectories. Export XDG_DATA_HOME, XDG_CONFIG_HOME and XDG_CACHE_HOME to those directories, NO_AT_BRIDGE=1, G_MESSAGES_DEBUG=all and GSETTINGS_SCHEMA_DIR=/opt/swe-gui/apps/diodon/share/glib-2.0/schemas. Use the actual QA login HOME; do not change other users or reuse their profiles.
  3. Common setup: Before launching any service, run dbus-update-activation-environment XDG_DATA_HOME XDG_CONFIG_HOME XDG_CACHE_HOME HOME. For the DBus-history comparison also export ZEITGEIST_LOG_DIRECT_READ=0 and include it in this update.
  4. Common setup: Start openbox and zeitgeist-daemon --no-datahub in this session with separate logs and retain their exact process IDs. Wait 2 seconds for the original service warmup; require a healthy daemon before interpreting an application result.
  5. Common setup: Use gsettings set/get net.launchpad.Diodon.clipboard for every stated setting and read values back in the same session. Image scenarios require add-images=true and use-clipboard=true; set use-primary=false except the explicit precedence target.
  6. Common setup: Launch the fixed /opt/swe-gui/bin/diodon entrypoint and retain its PID. This wrapper provides fixed libraries and schemas. Stop only the identified processes owned by this disposable session when the recipe is finished. A crash or failed setup must not be counted as a valid negative.
  7. Observation method: Use xclip -selection clipboard -o and its -t TARGETS/image/png/UTF8_STRING/text/uri-list forms for served input readback, xwininfo -root -tree for menu presence, process status and app logs for crash state. For history-event counts read only the test XDG_DATA_HOME/zeitgeist/activity.sqlite via Python sqlite3; never edit the database. Query: select e.id,t.value from event e left join text t on e.subj_text=t.id order by e.id. Event numbers can differ between fresh databases.
  8. Startup-history prerequisite: Ordinary reconstruction of the ten distinct history items present in the recorded cold-menu and menu-copy sequences; original database is not distributed. Read back settings {"use-clipboard": true, "use-primary": false, "add-images": true, "recent-items-size": 25}.
  9. Seed input in order: Copy literal SYS046-OTHER-WARM with printf %s into xclip -selection clipboard -i.
  10. Seed input in order: Copy literal SYS046-CONFIRM-WARM.
  11. Seed input in order: Copy literal SYS046-COLD-CHECKSUM-20261120, with no newline.
  12. Seed input in order: Copy literal SYS046-EMPTY-TEXT-IMAGE-CONTROL.
  13. Seed input in order: Run /opt/swe-gui/helpers/diodon/empty-text-image-provider image-only for its blue16x16 input; leave it active until capture/readback.
  14. Seed input in order: Copy literal SYS046-EMPTY-TEXT-IMAGE-CONTROL-VALID.
  15. Seed input in order: Run /opt/swe-gui/helpers/diodon/image-dimension-provider narrow for red1x4.
  16. Seed input in order: Run /opt/swe-gui/helpers/diodon/image-dimension-provider control for blue2x2.
  17. Seed input in order: Run /opt/swe-gui/helpers/diodon/web-uri-provider text-only for https://example.invalid/diodon-control. This is a clipboard string, not an HTTP request.
  18. Seed input in order: Copy the exact /opt/swe-gui/fixtures/diodon/startup-input-text.txt with xclip -selection clipboard -i; it contains INPUT0-LARGE-STARTUP-VALID- followed by74000 B characters and one LF.
  19. Seed spacing and shutdown: Allow 2–4 seconds and confirm actual capture after each input. Prior provider ownership ends when replaced. Stop the resident Diodon PID before the cold-start comparison while preserving this test history.
  20. The triggering database contained 13 history events representing 10 distinct menu items, including repeated checksum selections. The input recipe above specifies the 10 distinct item contents.
  21. Prepare the exact ten distinct startup_history inputs using the recipe, then stop the resident app while preserving only that test history. In a fresh common Xvfb/Openbox/D-Bus session warm the healthy Zeitgeist for2 seconds.
  22. Launch Diodon asynchronously, record the dispatch time and PID, sleep0.05 seconds, then invoke the same executable again (original command used timeout5). Wait2 seconds and inspect the window tree and living main PID; later invoke once more and inspect the warm menu. The0.05s is requested script timing; original actual Activate messages were80ms apart.
  23. The first activation entered at 11:43:02.604; the second entered at 11:43:02.684, before the first recent-item query began at 11:43:02.959. After the second activation, the X11 window tree showed Diodon's two utility windows but no visible menu, and the main process remained alive.
  24. Observed normal control: A warm activation at 11:43:09.502 produced a 479x334 Diodon menu window in the same session.

- Expected Behavior:
  A requested menu activation should open the menu after initialization or otherwise remain actionable.

- Basis for Expected Behavior:
  The same invocation later opens a 479x334 menu in the same living process.

- Actual Behavior:
  The menu-opening second activation was lost during initial history loading, while the same action worked after initialization.

- Affected Workflow and User Impact:
  The user must invoke the menu again after startup.

- Reproducibility:
  Consistently reproducible

### BUG-019: A valid clipboard image is omitted when the same item also offers empty text

- Environment and Preconditions:
  Fixed build 6d8bac769e158c051ade8de867764b90fcfea916. Real Diodon 1.13.0 built from the bundled pinned source, running with Zeitgeist 1.0.3-4ubuntu1 on Ubuntu 22.04 Xvfb/DBus. Use the common-session setup below with the deployed helpers and fixtures; install the listed dependencies first.

- Steps to Reproduce:

  1. Complete common setup: On a disposable QA login/profile, open a terminal through xvfb-run -a dbus-run-session -- bash. Keep that session for all processes in one comparison. No network service or TCP debugging is used.
  2. Common setup: Choose a fresh absolute qa_case_dir under a user-writable temporary directory. Create data, config, cache and logs subdirectories. Export XDG_DATA_HOME, XDG_CONFIG_HOME and XDG_CACHE_HOME to those directories, NO_AT_BRIDGE=1, G_MESSAGES_DEBUG=all and GSETTINGS_SCHEMA_DIR=/opt/swe-gui/apps/diodon/share/glib-2.0/schemas. Use the actual QA login HOME; do not change other users or reuse their profiles.
  3. Common setup: Before launching any service, run dbus-update-activation-environment XDG_DATA_HOME XDG_CONFIG_HOME XDG_CACHE_HOME HOME. For the DBus-history comparison also export ZEITGEIST_LOG_DIRECT_READ=0 and include it in this update.
  4. Common setup: Start openbox and zeitgeist-daemon --no-datahub in this session with separate logs and retain their exact process IDs. Wait 2 seconds for the original service warmup; require a healthy daemon before interpreting an application result.
  5. Common setup: Use gsettings set/get net.launchpad.Diodon.clipboard for every stated setting and read values back in the same session. Image scenarios require add-images=true and use-clipboard=true; set use-primary=false except the explicit precedence target.
  6. Common setup: Launch the fixed /opt/swe-gui/bin/diodon entrypoint and retain its PID. This wrapper provides fixed libraries and schemas. Stop only the identified processes owned by this disposable session when the recipe is finished. A crash or failed setup must not be counted as a valid negative.
  7. Observation method: Use xclip -selection clipboard -o and its -t TARGETS/image/png/UTF8_STRING/text/uri-list forms for served input readback, xwininfo -root -tree for menu presence, process status and app logs for crash state. For history-event counts read only the test XDG_DATA_HOME/zeitgeist/activity.sqlite via Python sqlite3; never edit the database. Query: select e.id,t.value from event e left join text t on e.subj_text=t.id order by e.id. Event numbers can differ between fresh databases.
  8. Read back add-images=true. Run /opt/swe-gui/helpers/diodon/empty-text-image-provider image-only in the common session; while it owns CLIPBOARD read TARGETS and image/png, then confirm a captured history event.
  9. Replace it with empty-text-image-provider mixed; read TARGETS, UTF8_STRING (zero bytes) and readable red image/png while owned. Inspect actual history before/after. Finally copy literal SYS046-EMPTY-TEXT-IMAGE-CONTROL-VALID as the ordinary text control. Both image bodies are generated by the unchanged provider source, so no external image creation is needed.
  10. Mixed mode offered UTF8_STRING and image/png. UTF8_STRING was zero bytes; the red 16x16 RGBA PNG was readable and distinct from blue. No event was added between the event-8 blue control and the later event-9 text control.
  11. Observed normal control: Image-only mode offered readable 16x16 blue RGBA image/png and created Zeitgeist clipboard event 8 with text [16x16]. A subsequent ordinary text copy created event 9.

- Expected Behavior:
  With image capture enabled, a readable nonempty image should remain a usable history item even if an alternative text target is empty.

- Basis for Expected Behavior:
  The blue image-only control and later text control create real history events in the same session, while the distinct red PNG is independently readable.

- Actual Behavior:
  The mixed clipboard image was omitted from real Diodon history despite an enabled image setting and healthy image/text controls.

- Affected Workflow and User Impact:
  The copied image cannot be retrieved from history.

- Reproducibility:
  Consistently reproducible

### BUG-020: Diodon crashes when clipboard history changes during a delayed menu popup

- Environment and Preconditions:
  Fixed build 6d8bac769e158c051ade8de867764b90fcfea916. Real Diodon 1.13.0 with Zeitgeist 1.0.3-4ubuntu1 on Ubuntu 22.04 Xvfb/Openbox/DBus. Use the common-session setup below with the deployed helpers and fixtures; install the listed dependencies first.

- Steps to Reproduce:

  1. Complete common setup: On a disposable QA login/profile, open a terminal through xvfb-run -a dbus-run-session -- bash. Keep that session for all processes in one comparison. No network service or TCP debugging is used.
  2. Common setup: Choose a fresh absolute qa_case_dir under a user-writable temporary directory. Create data, config, cache and logs subdirectories. Export XDG_DATA_HOME, XDG_CONFIG_HOME and XDG_CACHE_HOME to those directories, NO_AT_BRIDGE=1, G_MESSAGES_DEBUG=all and GSETTINGS_SCHEMA_DIR=/opt/swe-gui/apps/diodon/share/glib-2.0/schemas. Use the actual QA login HOME; do not change other users or reuse their profiles.
  3. Common setup: Before launching any service, run dbus-update-activation-environment XDG_DATA_HOME XDG_CONFIG_HOME XDG_CACHE_HOME HOME. For the DBus-history comparison also export ZEITGEIST_LOG_DIRECT_READ=0 and include it in this update.
  4. Common setup: Start openbox and zeitgeist-daemon --no-datahub in this session with separate logs and retain their exact process IDs. Wait 2 seconds for the original service warmup; require a healthy daemon before interpreting an application result.
  5. Common setup: Use gsettings set/get net.launchpad.Diodon.clipboard for every stated setting and read values back in the same session. Image scenarios require add-images=true and use-clipboard=true; set use-primary=false except the explicit precedence target.
  6. Common setup: Launch the fixed /opt/swe-gui/bin/diodon entrypoint and retain its PID. This wrapper provides fixed libraries and schemas. Stop only the identified processes owned by this disposable session when the recipe is finished. A crash or failed setup must not be counted as a valid negative.
  7. Observation method: Use xclip -selection clipboard -o and its -t TARGETS/image/png/UTF8_STRING/text/uri-list forms for served input readback, xwininfo -root -tree for menu presence, process status and app logs for crash state. For history-event counts read only the test XDG_DATA_HOME/zeitgeist/activity.sqlite via Python sqlite3; never edit the database. Query: select e.id,t.value from event e left join text t on e.subj_text=t.id order by e.id. Event numbers can differ between fresh databases.
  8. Startup-history prerequisite: Ordinary reconstruction of the ten distinct history items present in the recorded cold-menu and menu-copy sequences; original database is not distributed. Read back settings {"use-clipboard": true, "use-primary": false, "add-images": true, "recent-items-size": 25}.
  9. Seed input in order: Copy literal SYS046-OTHER-WARM with printf %s into xclip -selection clipboard -i.
  10. Seed input in order: Copy literal SYS046-CONFIRM-WARM.
  11. Seed input in order: Copy literal SYS046-COLD-CHECKSUM-20261120, with no newline.
  12. Seed input in order: Copy literal SYS046-EMPTY-TEXT-IMAGE-CONTROL.
  13. Seed input in order: Run /opt/swe-gui/helpers/diodon/empty-text-image-provider image-only for its blue16x16 input; leave it active until capture/readback.
  14. Seed input in order: Copy literal SYS046-EMPTY-TEXT-IMAGE-CONTROL-VALID.
  15. Seed input in order: Run /opt/swe-gui/helpers/diodon/image-dimension-provider narrow for red1x4.
  16. Seed input in order: Run /opt/swe-gui/helpers/diodon/image-dimension-provider control for blue2x2.
  17. Seed input in order: Run /opt/swe-gui/helpers/diodon/web-uri-provider text-only for https://example.invalid/diodon-control. This is a clipboard string, not an HTTP request.
  18. Seed input in order: Copy the exact /opt/swe-gui/fixtures/diodon/startup-input-text.txt with xclip -selection clipboard -i; it contains INPUT0-LARGE-STARTUP-VALID- followed by74000 B characters and one LF.
  19. Seed spacing and shutdown: Allow 2–4 seconds and confirm actual capture after each input. Prior provider ownership ends when replaced. Stop the resident Diodon PID before the cold-start comparison while preserving this test history.
  20. The triggering database contained 13 history events representing 10 distinct menu items, including repeated checksum selections. The input recipe above specifies the 10 distinct item contents.
  21. Prepare startup_history and run common session, wait3 seconds after app start. Copy SYS046-MENU-RACE-BASE-20261120, wait1 second, invoke Diodon, wait0.5 seconds, verify menu, dismiss Escape and wait0.5 seconds.
  22. Invoke Diodon again, wait0.1 seconds after that invocation returns, then copy SYS046-MENU-RACE-EARLY-20261120; inspect logs/windows/process after0.4 and another0.5 seconds. Timing depends on when the menu is invoked during initial history loading.
  23. For the valid late control use a separate healthy session with its own app process: invoke menu, wait0.35 seconds and confirm it is visible, wait0.15 more, then copy SYS046-MENU-RACE-LATE-VALID-20261120. Wait1 second and inspect process and history. Do not reuse the crashed process as a control.
  24. Invoke the real Diodon executable to activate its menu; the recorded activation was at 11:45:03.672.
  25. Copy the EARLY text marker while the delayed popup is pending; the real history event arrived at 11:45:03.872.
  26. Observe the saved GTK invalid-window message and segmentation fault at 11:45:03.924. Compare the independent late-copy control, where the menu was already visible.

- Expected Behavior:
  Opening the menu and capturing a new clipboard item should keep the clipboard manager running.

- Basis for Expected Behavior:
  A baseline popup works and a fresh-session copy after the menu appears stores its event while Diodon remains alive.

- Actual Behavior:
  Copying while the delayed menu popup was pending coincided with a crash in the real fixed-source Diodon process; copying after the menu had appeared did not crash it.

- Affected Workflow and User Impact:
  The clipboard manager process exits unexpectedly during normal menu/copy activity.

- Reproducibility:
  Consistently reproducible

### BUG-021: A copied web URL disappears from history when offered as both text and URI

- Environment and Preconditions:
  Fixed build 6d8bac769e158c051ade8de867764b90fcfea916. Real Diodon 1.13.0 built from the bundled pinned source with Zeitgeist 1.0.3-4ubuntu1 on Ubuntu 22.04 Xvfb/DBus. Use the common-session setup below with the deployed helpers and fixtures; install the listed dependencies first.

- Steps to Reproduce:

  1. Complete common setup: On a disposable QA login/profile, open a terminal through xvfb-run -a dbus-run-session -- bash. Keep that session for all processes in one comparison. No network service or TCP debugging is used.
  2. Common setup: Choose a fresh absolute qa_case_dir under a user-writable temporary directory. Create data, config, cache and logs subdirectories. Export XDG_DATA_HOME, XDG_CONFIG_HOME and XDG_CACHE_HOME to those directories, NO_AT_BRIDGE=1, G_MESSAGES_DEBUG=all and GSETTINGS_SCHEMA_DIR=/opt/swe-gui/apps/diodon/share/glib-2.0/schemas. Use the actual QA login HOME; do not change other users or reuse their profiles.
  3. Common setup: Before launching any service, run dbus-update-activation-environment XDG_DATA_HOME XDG_CONFIG_HOME XDG_CACHE_HOME HOME. For the DBus-history comparison also export ZEITGEIST_LOG_DIRECT_READ=0 and include it in this update.
  4. Common setup: Start openbox and zeitgeist-daemon --no-datahub in this session with separate logs and retain their exact process IDs. Wait 2 seconds for the original service warmup; require a healthy daemon before interpreting an application result.
  5. Common setup: Use gsettings set/get net.launchpad.Diodon.clipboard for every stated setting and read values back in the same session. Image scenarios require add-images=true and use-clipboard=true; set use-primary=false except the explicit precedence target.
  6. Common setup: Launch the fixed /opt/swe-gui/bin/diodon entrypoint and retain its PID. This wrapper provides fixed libraries and schemas. Stop only the identified processes owned by this disposable session when the recipe is finished. A crash or failed setup must not be counted as a valid negative.
  7. Observation method: Use xclip -selection clipboard -o and its -t TARGETS/image/png/UTF8_STRING/text/uri-list forms for served input readback, xwininfo -root -tree for menu presence, process status and app logs for crash state. For history-event counts read only the test XDG_DATA_HOME/zeitgeist/activity.sqlite via Python sqlite3; never edit the database. Query: select e.id,t.value from event e left join text t on e.subj_text=t.id order by e.id. Event numbers can differ between fresh databases.
  8. In the healthy common session run /opt/swe-gui/helpers/diodon/web-uri-provider text-only, read UTF8_STRING and inspect captured history. Then run web-uri-provider mixed, read both UTF8_STRING and text/uri-list and inspect history/logs. The provider creates only example.invalid clipboard strings and performs no network request.
  9. A separate https://example.invalid/diodon-mixed copy advertised and served both UTF8_STRING and text/uri-list. Both target values were read back while the provider owned the clipboard. No new Zeitgeist event appeared after the mixed copy; Diodon logged 'Adding file(s) to history failed: No such file or directory https://example.invalid/diodon-mixed'.
  10. Observed normal control: A UTF8_STRING-only https://example.invalid/diodon-control copy created Zeitgeist event 12 with the URL as text.

- Expected Behavior:
  A readable text URL should be retained even when an additional URI representation is offered.

- Basis for Expected Behavior:
  The text-only URL control creates event 12, and both targets of the mixed item are read back successfully.

- Actual Behavior:
  A usable web URL disappeared from real Diodon history when it was offered as both text and URI.

- Affected Workflow and User Impact:
  A legitimate copied URL is unavailable from clipboard history.

- Reproducibility:
  Consistently reproducible

### BUG-022: An image-heavy history menu shows a 4 MiB query error instead of clipboard items

- Environment and Preconditions:
  Real fixed-source Diodon 1.13.0 at 6d8bac769e158c051ade8de867764b90fcfea916 with Zeitgeist 1.0.3-4ubuntu1 on Ubuntu 22.04 Xvfb/Openbox/DBus. The test database contains 50 distinct 512x512 PNG image events plus one text event. ZEITGEIST_LOG_DIRECT_READ=0 forces the D-Bus query path; independent copies of that database are compared with recent-items-size=4 and 51. Use the common-session setup below with the deployed helpers and fixtures; install the listed dependencies first.

- Steps to Reproduce:

  1. Complete common setup: On a disposable QA login/profile, open a terminal through xvfb-run -a dbus-run-session -- bash. Keep that session for all processes in one comparison. No network service or TCP debugging is used.
  2. Common setup: Choose a fresh absolute qa_case_dir under a user-writable temporary directory. Create data, config, cache and logs subdirectories. Export XDG_DATA_HOME, XDG_CONFIG_HOME and XDG_CACHE_HOME to those directories, NO_AT_BRIDGE=1, G_MESSAGES_DEBUG=all and GSETTINGS_SCHEMA_DIR=/opt/swe-gui/apps/diodon/share/glib-2.0/schemas. Use the actual QA login HOME; do not change other users or reuse their profiles.
  3. Common setup: Before launching any service, run dbus-update-activation-environment XDG_DATA_HOME XDG_CONFIG_HOME XDG_CACHE_HOME HOME. For the DBus-history comparison also export ZEITGEIST_LOG_DIRECT_READ=0 and include it in this update.
  4. Common setup: Start openbox and zeitgeist-daemon --no-datahub in this session with separate logs and retain their exact process IDs. Wait 2 seconds for the original service warmup; require a healthy daemon before interpreting an application result.
  5. Common setup: Use gsettings set/get net.launchpad.Diodon.clipboard for every stated setting and read values back in the same session. Image scenarios require add-images=true and use-clipboard=true; set use-primary=false except the explicit precedence target.
  6. Common setup: Launch the fixed /opt/swe-gui/bin/diodon entrypoint and retain its PID. This wrapper provides fixed libraries and schemas. Stop only the identified processes owned by this disposable session when the recipe is finished. A crash or failed setup must not be counted as a valid negative.
  7. Observation method: Use xclip -selection clipboard -o and its -t TARGETS/image/png/UTF8_STRING/text/uri-list forms for served input readback, xwininfo -root -tree for menu presence, process status and app logs for crash state. For history-event counts read only the test XDG_DATA_HOME/zeitgeist/activity.sqlite via Python sqlite3; never edit the database. Query: select e.id,t.value from event e left join text t on e.subj_text=t.id order by e.id. Event numbers can differ between fresh databases.
  8. Large-history exact inputs: Fifty exact original512x512 RGB PNG files are installed as /opt/swe-gui/fixtures/diodon/input-images/image-00.png through image-49.png. All are distinct and hash-bound; no Pillow or generator is needed.
  9. Large-history setup: In a fresh common session set use-clipboard=true,use-primary=false,add-images=true,recent-items-size=51 and read back. Launch Diodon, wait3 seconds.
  10. Large-history setup: In numeric filename order serve each PNG with xclip -selection clipboard -t image/png -i PATH; the original interval was0.45 seconds. Verify50 stored image events before continuing.
  11. Large-history setup: Set add-images=false and read it back, then copy the literal SYS046-IMAGE-DISABLED-TEXT-CONTROL with no newline. Verify the50 image events plus this text event; the image switch does not remove earlier stored entries.
  12. Large-history setup: Stop the identified Diodon and Zeitgeist processes normally and wait for their exit. Copy only this newly generated test data directory into two independent fresh profile directories.
  13. Large-history setup: For each copy run the common session with ZEITGEIST_LOG_DIRECT_READ=0 also in D-Bus activation environment, add-images=true and recent-items-size=4(control) or51(target). Start Zeitgeist, wait2 seconds, start Diodon, wait4 seconds, invoke Diodon again to open its menu and wait1 second.
  14. Large-history setup: Inspect menu and error log. In the target copy send SYS046-DBUS-NEW-COPY-CONTROL and wait2 seconds, then inspect count and process state; do not infer saving failure merely from the menu error.
  15. Keep ZEITGEIST_LOG_DIRECT_READ=0 and the stated recent-items-size settings for the comparison.
  16. Follow the full large-image history setup above, including exact installed images, the51-event seed, two independent copies, the forced D-Bus read and4-versus51 settings.
  17. application component testing: real fixed-source Diodon 1.13.0 and Zeitgeist 1.0.3-4ubuntu1 on Ubuntu 22.04 Xvfb/Openbox; copy 50 distinct 512x512 PNG images into a test history, then launch against independent copies of the same 51-event database with ZEITGEIST_LOG_DIRECT_READ=0 and recent-items-size=4 versus 51; invoke the real Diodon menu and copy one more text item after the error
  18. Observed normal control: All 50 image copies were stored. On the same database with direct-read=0 and recent-items-size=4, the menu displayed one text item and three images without a query error. At recent-items-size=51, Diodon logged GDBus.Error:org.gnome.zeitgeist.DataModelError.TooManyResults: Query exceeded size limit of 4MiB (roughly ~6 events), and the menu displayed that error instead of history. Diodon remained alive. A subsequent text copy increased the database event count from 51 to 52. The failure occurs with the D-Bus query transport.

- Expected Behavior:
  A history size accepted by Preferences should remain browsable or be retrieved in bounded batches.

- Basis for Expected Behavior:
  The same 51-event database is browsable with recent-items-size=4, while 51 triggers TooManyResults under D-Bus transport.

- Actual Behavior:
  All 50 image copies were stored. On the same database with direct-read=0 and recent-items-size=4, the menu displayed one text item and three images without a query error. At recent-items-size=51, Diodon logged GDBus.Error:org.gnome.zeitgeist.DataModelError.TooManyResults: Query exceeded size limit of 4MiB (roughly ~6 events), and the menu displayed that error instead of history. Diodon remained alive. A subsequent text copy increased the database event count from 51 to 52. The failure occurs with the D-Bus query transport.

- Affected Workflow and User Impact:
  The user cannot access the requested history menu in this recorded configuration.

- Reproducibility:
  Consistently reproducible

### BUG-023: Enabling PRIMARY capture overrides the configured application paste shortcut

- Environment and Preconditions:
  Fixed build 6d8bac769e158c051ade8de867764b90fcfea916. Real Diodon 1.13.0 with Zeitgeist 1.0.3-4ubuntu1 on Ubuntu 22.04 Xvfb/Openbox/DBus. use-clipboard=true; instant-paste=true; app-paste-keybindings mapped the active target's verified executable path to <Ctrl><Shift>V; same saved text checksum 45d3cc17386aa4a04e2885d7f9647f6ea40a29cd in both settings states. Use the common-session setup below with the deployed helpers and fixtures; install the listed dependencies first.

- Steps to Reproduce:

  1. Complete common setup: On a disposable QA login/profile, open a terminal through xvfb-run -a dbus-run-session -- bash. Keep that session for all processes in one comparison. No network service or TCP debugging is used.
  2. Common setup: Choose a fresh absolute qa_case_dir under a user-writable temporary directory. Create data, config, cache and logs subdirectories. Export XDG_DATA_HOME, XDG_CONFIG_HOME and XDG_CACHE_HOME to those directories, NO_AT_BRIDGE=1, G_MESSAGES_DEBUG=all and GSETTINGS_SCHEMA_DIR=/opt/swe-gui/apps/diodon/share/glib-2.0/schemas. Use the actual QA login HOME; do not change other users or reuse their profiles.
  3. Common setup: Before launching any service, run dbus-update-activation-environment XDG_DATA_HOME XDG_CONFIG_HOME XDG_CACHE_HOME HOME. For the DBus-history comparison also export ZEITGEIST_LOG_DIRECT_READ=0 and include it in this update.
  4. Common setup: Start openbox and zeitgeist-daemon --no-datahub in this session with separate logs and retain their exact process IDs. Wait 2 seconds for the original service warmup; require a healthy daemon before interpreting an application result.
  5. Common setup: Use gsettings set/get net.launchpad.Diodon.clipboard for every stated setting and read values back in the same session. Image scenarios require add-images=true and use-clipboard=true; set use-primary=false except the explicit precedence target.
  6. Common setup: Launch the fixed /opt/swe-gui/bin/diodon entrypoint and retain its PID. This wrapper provides fixed libraries and schemas. Stop only the identified processes owned by this disposable session when the recipe is finished. A crash or failed setup must not be counted as a valid negative.
  7. Observation method: Use xclip -selection clipboard -o and its -t TARGETS/image/png/UTF8_STRING/text/uri-list forms for served input readback, xwininfo -root -tree for menu presence, process status and app logs for crash state. For history-event counts read only the test XDG_DATA_HOME/zeitgeist/activity.sqlite via Python sqlite3; never edit the database. Query: select e.id,t.value from event e left join text t on e.subj_text=t.id order by e.id. Event numbers can differ between fresh databases.
  8. In the common session launch /opt/swe-gui/helpers/diodon/paste-key-target and focus its text view. Its contract accepts Ctrl+Shift+V and logs/ignores Shift+Insert. Set use-clipboard=true,instant-paste=true,use-primary=false, and app-paste-keybindings to ['/opt/swe-gui/helpers/diodon/paste-key-target|<Ctrl><Shift>V']; read all values back and verify the focused process executable path is exactly that installed helper.
  9. Copy no-newline SYS046-PRIMARY-PASTE-PRECEDENCE-20261120 and confirm stored checksum45d3cc17386aa4a04e2885d7f9647f6ea40a29cd. Verify manual Ctrl+Shift+V, then select this checksum with use-primary=false. Change only use-primary=true and select the same checksum again while the same target remains focused; inspect accepted text and emitted-key log.
  10. Verify manual Ctrl+Shift+V in the controlled GTK target; select the same saved checksum with use-primary=false, then with use-primary=true, recording emitted keys and accepted paste text.
  11. Observed normal control: Manual Ctrl+Shift+V and Diodon checksum selection with use-primary=false each delivered SYS046-PRIMARY-PASTE-PRECEDENCE-20261120 to the target.

- Expected Behavior:
  The explicit per-application paste mapping should remain effective when PRIMARY history capture is enabled.

- Basis for Expected Behavior:
  The fixed settings schema defines app-paste-keybindings for application-specific shortcuts and describes use-primary only as adding mouse selections. The target accepts the mapped key manually and through Diodon with PRIMARY disabled.

- Actual Behavior:
  After use-primary=true, Diodon sent <Shift>Insert despite the application-specific mapping. The target logged that shortcut as ignored and no additional accepted paste occurred.

- Affected Workflow and User Impact:
  Automatic paste fails in the controlled GTK application after enabling PRIMARY capture, despite a working explicit mapping.

- Reproducibility:
  Consistently reproducible
