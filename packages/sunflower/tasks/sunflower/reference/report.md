# Bug QA Report

## Basic Information

- Software Under Test: Sunflower
- Software Version: 0.6.64 (installed package metadata), fixed commit 6cd3fa6fb7c1eb28bb81665a01115c44da377b6c
- Shared Test Environment: Ubuntu 22.04, GNOME/Xorg 1920x1080, fixed Sunflower build 6cd3fa6fb7c1eb28bb81665a01115c44da377b6c, ordinary user qa. BUG-015 and BUG-016 invoked the live MainWindow Open With component directly. BUG-019 is a live-GUI component check with preseeded accelerator settings, component navigation/focus setup and desktop Quick Search keystrokes; it does not claim shortcut assignment through Preferences. BUG-020 called the live MainWindow terminal component directly and used an argument-recording receiver, not a terminal-emulator launch. BUG-012, BUG-013, BUG-014, BUG-017, BUG-018 and BUG-021 retain their recorded desktop routes; BUG-014 used persisted JSON setup before launch, not a GUI Save action.

## Bug List

### BUG-001: Directory copy dereferences a symbolic link with Follow symlinks disabled

- Environment and Preconditions:
  Sunflower opened the left disposable fixture directory and the right destination directory. The source copy-source directory contained linked.txt, a symbolic link to regular.txt. Follow symlinks was unchecked in the copy dialog.

- Steps to Reproduce:
  1. Create copy-source/regular.txt and a relative symbolic link copy-source/linked.txt pointing to it; open the source and a writable destination in Sunflower's two file panels.
  2. Select copy-source, press F5, leave Follow symlinks unchecked, confirm the destination and click Copy.
  3. Inspect the source and copied linked.txt file types; use a normal file F5 copy as the control.

- Expected Behavior:
  Copying a directory with Follow symlinks unchecked should retain linked.txt as a symbolic link rather than materialize its target as an ordinary file.

- Basis for Expected Behavior:
  The F5 dialog explicitly offers Follow symlinks as a choice. An unchecked choice must preserve the link itself during directory copy; otherwise the checkbox does not control link following.

- Actual Behavior:
  The copied right/copy-source/linked.txt was a regular file with mode 777; the original left/copy-source/linked.txt remained a symbolic link to regular.txt. Normal control: Immediately beforehand the same GUI F5 path copied copy-control.txt to the right directory as a 13-byte regular file. The directory copy also retained regular.txt as a regular file, so the destination was writable and the operation reached it.

- Affected Workflow and User Impact:
  A GUI directory copy changes symbolic-link semantics, so a workflow relying on links receives file contents instead of a link.

- Reproducibility:
  Consistently reproducible

### BUG-002: Collapsed directory has no mouse expander while Show tree expanders is enabled

- Environment and Preconditions:
  In Sunflower Preferences > Item List, Show tree expanders was enabled. The right local file panel showed a fresh, unexpanded directory /home/qa/work/sys032-fixtures/right/foreign-extract/fresh-parent containing a real child directory child-dir with marker.txt.

- Steps to Reproduce:
  1. Create fresh-parent/child-dir/marker.txt, enable Preferences > Item List > Show tree expanders, and display fresh-parent collapsed in a local file panel.
  2. Inspect the fresh-parent row, select it and press Right Arrow once.
  3. Compare the collapsed row with the expanded row and visible child-dir.

- Expected Behavior:
  With the tree-expander preference enabled, an unexpanded directory known to contain a child directory should display a usable mouse expander before keyboard expansion.

- Basis for Expected Behavior:
  The named Show tree expanders preference promises a visible tree control on expandable directory rows. The Right Arrow control proves this directory is expandable.

- Actual Behavior:
  fresh-parent had no expander glyph while unexpanded. After Right Arrow, an expanded arrow appeared and child-dir became visible. Normal control: The same selected folder expanded by Right Arrow and exposed child-dir as an indented directory row; another expanded folder in the pane also showed its children. This confirms the directory had loadable children and the panel was responsive.

- Affected Workflow and User Impact:
  A mouse user cannot discover or click the expander for this unexpanded folder even though its child directory can be revealed by keyboard.

- Reproducibility:
  Consistently reproducible

### BUG-003: Invalid slash-containing rename closes without a visible error

- Environment and Preconditions:
  Sunflower's left local file pane contained the disposable rename-me.txt. A normal F2 rename of it to rename-control.txt completed first and appeared in the file pane and on disk.

- Steps to Reproduce:
  1. In a writable local directory, use F2 to rename rename-me.txt to rename-control.txt and confirm that normal rename succeeds.
  2. Select rename-control.txt, press F2, replace the name with ///.txt and click OK.
  3. Inspect the file list, original file and application stderr.

- Expected Behavior:
  A rejected filename containing slash separators should produce a visible error while leaving the existing file intact.

- Basis for Expected Behavior:
  A slash is a path separator and cannot be a single filename component. The Rename dialog's OK action should report rejection to the user while preserving the file.

- Actual Behavior:
  The rename dialog closed and the original rename-control.txt remained; no error dialog or visible explanation appeared. Sunflower's stderr recorded GLib.GError: File names cannot contain '/'. The claim's specific transient_for TypeError was not observed. Normal control: The preceding GUI F2 rename to rename-control.txt succeeded and refreshed the top-level file list, establishing a working local rename route and writable source directory.

- Affected Workflow and User Impact:
  A user receives no GUI explanation when an invalid filename is rejected and may think the rename was ignored.

- Reproducibility:
  Consistently reproducible

### BUG-004: Hiding the titlebar removes the visible control needed to restore it

- Environment and Preconditions:
  The maximized Sunflower window showed its gear button in the titlebar; View > Show titlebar was checked.

- Steps to Reproduce:
  1. Maximize Sunflower and verify that gear menu > View > Show titlebar is checked.
  2. Uncheck Show titlebar from that menu.
  3. Inspect the remaining window controls and try Alt+V to reopen View.

- Expected Behavior:
  The UI should retain a reachable way to restore titlebar and its gear control without external configuration changes.

- Basis for Expected Behavior:
  A reversible visibility option in View should leave an accessible in-window route to turn the titlebar back on; its own menu must remain reachable or have an equivalent control.

- Actual Behavior:
  The titlebar and gear disappeared. Alt+V opened Execute command instead of a View menu; no in-window menu control was visible in the captured state. Normal control: Before the toggle, the same gear control exposed View and its checked Show titlebar option.

- Affected Workflow and User Impact:
  The visibility setting could not be reversed through the observed window controls, requiring recovery outside the visible menu path.

- Reproducibility:
  Consistently reproducible

### BUG-005: F5 copy with a terminal opposite pane raises an uncaught exception

- Environment and Preconditions:
  The left panel's active tab was System Terminal; the right file panel displayed and selected the local copy-source directory.

- Steps to Reproduce:
  1. Display a local directory in the right file panel and System Terminal in the left panel; select copy-source on the right.
  2. Press F5 while the opposite panel is still the terminal.
  3. Compare with F5 after returning the left side to a normal file tab.

- Expected Behavior:
  Copy should present a usable destination or visible explanation when the opposite panel lacks a file provider, without an uncaught exception.

- Basis for Expected Behavior:
  F5 is the file panel's Copy action. A terminal opposite pane may make a destination unavailable, but that state should be handled visibly rather than dereferencing a missing provider.

- Actual Behavior:
  No copy dialog appeared. The running Sunflower process wrote a traceback from file_list.py _copy_files to AttributeError: 'NoneType' object has no attribute 'get_path'. Normal control: With the same right panel and a normal left file tab active, selecting copy-control.txt and pressing F5 opened a Copy item dialog targeting the left fixture directory; it was canceled without copying.

- Affected Workflow and User Impact:
  A user cannot start this cross-panel copy from the terminal-opposite layout; the keyboard action gives no visible recovery path.

- Reproducibility:
  Consistently reproducible

### BUG-006: ZIP breadcrumb reentry shows an empty archive pane

- Environment and Preconditions:
  Archive Support was enabled. The disposable implicit-directory.zip contains top.txt and nested/child.txt; the same running Sunflower process had shown top.txt when the ZIP was directly opened. After Backspace, the left pane listed the parent directory while the ZIP name remained visible in its breadcrumb.

- Steps to Reproduce:
  1. Enable Archive Support and directly open implicit-directory.zip, which contains top.txt and nested/child.txt; confirm top.txt is listed.
  2. Press Backspace to return to the parent while the ZIP remains in the breadcrumb, then click the ZIP breadcrumb.
  3. Inspect the pane immediately and after two seconds.

- Expected Behavior:
  Reentering the ZIP through its breadcrumb should display its archive entries, including the top.txt entry shown on direct open.

- Basis for Expected Behavior:
  A breadcrumb path back into an archive should navigate to the same archive contents shown by direct opening. The visible ZIP breadcrumb is a navigation control, and direct opening supplies the normal control.

- Actual Behavior:
  The breadcrumb changed the path and tab title to implicit-directory.zip, but the left pane contained only the parent row and showed 0 files and 0 bytes after the wait. The direct-open control had shown top.txt. Normal control: Directly opening this exact ZIP in Sunflower's internal archive view displayed top.txt (10 bytes) before the Backspace and breadcrumb action; the right local pane also remained responsive and listed files.

- Affected Workflow and User Impact:
  Reentering an opened ZIP through the breadcrumb left its entries inaccessible in the archive pane during this check.

- Reproducibility:
  Consistently reproducible

- Additional Observation:
  The same empty ZIP pane occurs after restoring an archive tab from a saved session. In Sunflower's file panel, open normal.zip with Enter and confirm that inside.txt is listed. Close Sunflower normally while the archive tab is active, then launch the same pinned build with the saved session. Before exit, the ZIP pane lists inside.txt (19 bytes). After restart, the tab label and breadcrumb show normal.zip, but the pane contains only the parent row and reports 0 files/0 bytes. The saved tabs.json path still names normal.zip, and the ZIP remains readable on disk. An ordinary directory tab retains its file after the same restart.

### BUG-007: ZIP view hides files beneath an implicit directory entry

- Environment and Preconditions:
  Archive Support was enabled in the pinned Sunflower build. The exact 260-byte implicit-directory.zip contains top.txt and nested/child.txt with no nested/ directory entry. The 250-byte explicit-directory.zip control contains nested/ and nested/child.txt.

- Steps to Reproduce:
  1. Create implicit-directory.zip containing top.txt and nested/child.txt without a separate nested/ member; create explicit-directory.zip containing nested/ and nested/child.txt.
  2. Open the explicit archive in Sunflower's internal archive view and confirm its nested directory; return and open the implicit archive in the same view.
  3. Compare the GUI root listing with the actual ZIP member lists.

- Expected Behavior:
  The internal ZIP view should expose nested/child.txt through a navigable nested directory even when the ZIP lacks a separate nested/ entry.

- Basis for Expected Behavior:
  ZIP member paths may name files inside a directory without a separate directory record. Archive browsing should expose every member through a navigable path; the explicit-directory control confirms this view supports nested folders.

- Actual Behavior:
  Sunflower's implicit-directory.zip root showed only top.txt (10 bytes); no nested directory or child was available in the file list. The ZIP itself contains nested/child.txt (26 bytes). Normal control: The same internal archive provider displayed a nested directory in explicit-directory.zip, and the target archive displayed its top.txt entry. This establishes that archive browsing and root-file listing worked.

- Affected Workflow and User Impact:
  A user browsing this valid ZIP cannot reach files stored below implicitly named directories through Sunflower's archive panel.

- Reproducibility:
  Consistently reproducible

### BUG-008: Double-clicking a file-list column boundary opens the selected file

- Environment and Preconditions:
  Sunflower's left local file-list panel displayed normal-line.txt selected in file-cases; the Name/Ext header edge was at x=269 on a 1920x1080 desktop. The 17-byte file had the text 'ordinary control'.

- Steps to Reproduce:
  1. Select normal-line.txt in Sunflower's local file list and note the Name/Ext header edge at x=269 on the 1920x1080 desktop.
  2. Double-click the header boundary at x=269, y=168 with two clicks 100 ms apart.
  3. Inspect the window list and compare with a single header drag control.

- Expected Behavior:
  A header-boundary double-click should only affect column sizing; it should not activate the selected file.

- Basis for Expected Behavior:
  The Name/Ext boundary is a column resizing control. A pointer action on that header should not activate a selected file row below it.

- Actual Behavior:
  Gedit opened normal-line.txt and showed its 'ordinary control' content. The window list gained a gedit window titled with that filename after the boundary double-click. Normal control: With no Gedit window open, a single drag at the Name header kept Sunflower visible and the window list contained no Gedit window. The selected file remained in the list before the exact-boundary double-click.

- Affected Workflow and User Impact:
  A user trying to adjust a file-list column can unexpectedly launch the selected file in its associated editor.

- Reproducibility:
  Consistently reproducible

### BUG-009: Unreadable directory is shown as an ordinary empty folder

- Environment and Preconditions:
  Sunflower ran as ordinary user qa (UID 1001); /root was owned by root with mode 700. The left file panel initially listed a readable fixture directory.

- Steps to Reproduce:
  1. Run Sunflower as qa (UID 1001) with /root owned by root and mode 700; begin in a readable local directory.
  2. Press Ctrl+L, enter /root and press Enter; wait one second.
  3. Compare with the same location-entry route to a readable fixture directory.

- Expected Behavior:
  Opening an unreadable directory should show a visible permission error rather than presenting its empty list as an ordinary folder.

- Basis for Expected Behavior:
  Directory access denied by filesystem permissions is different from a successfully listed empty directory. A file manager should display a permission error rather than silently showing 0 files.

- Actual Behavior:
  The breadcrumb and tab changed to /root, but the pane showed only the parent row and 0/0 files, without a visible permission error. Normal control: The same Ctrl+L path-entry route then navigated to /home/qa/work/sys032-fixtures/left/file-cases and listed its 18 files.

- Affected Workflow and User Impact:
  The visible empty pane does not distinguish the inaccessible /root from an empty directory for this user.

- Reproducibility:
  Consistently reproducible

### BUG-010: F5 stops working after Escape dismisses type-to-search

- Environment and Preconditions:
  Sunflower's left panel showed the disposable file-cases directory with unique-target.txt and other files; the right panel showed a writable local destination.

- Steps to Reproduce:
  1. Show unique-target.txt in a local file panel with a writable destination in the opposite panel.
  2. Type unique-target to open type-to-search, press Escape, then press F5 without moving the row cursor.
  3. Press Down and F5 again as the control, and cancel the resulting copy dialog.

- Expected Behavior:
  Closing type-to-search with Escape should immediately restore keyboard focus to the matched file-list row, so an ordinary file action such as F5 remains available.

- Basis for Expected Behavior:
  Escape closes the transient search UI and should return keyboard action focus to the matched file row. F5 is the panel's Copy shortcut and works when that row has focus.

- Actual Behavior:
  After Escape, the matching row had only an outline rather than the active orange cursor. F5 produced no copy dialog. After Down, the cursor became orange and F5 opened a one-item Copy item dialog for the same row. Normal control: Down restored the active row and the next F5 opened the expected one-item copy dialog to the right local destination, establishing that the accelerator and destination worked.

- Affected Workflow and User Impact:
  A keyboard user must press an additional navigation key after dismissing search before using a file-list action on the matched file.

- Reproducibility:
  Consistently reproducible

### BUG-011: Dangling symbolic link receives no right-click context menu

- Environment and Preconditions:
  Sunflower's left panel listed regular.txt and dangling.txt under the disposable copy-source directory. dangling.txt was a symbolic link to absent missing.txt; regular.txt was an ordinary file.

- Steps to Reproduce:
  1. In the same file pane, show ordinary regular.txt and dangling.txt, a symbolic link to absent missing.txt.
  2. Right-click regular.txt to confirm its context menu, then dismiss it with Escape.
  3. Right-click dangling.txt and inspect the desktop after one second.

- Expected Behavior:
  The dangling link should have a usable context menu or a visible handled error, as the ordinary file did.

- Basis for Expected Behavior:
  A dangling symbolic link remains a filesystem entry. The file list should offer its entry context actions or show a handled error, as it does for a regular entry.

- Actual Behavior:
  The ordinary file opened the full context menu. Right-clicking the selected dangling.txt row produced no context menu or visible error, while Sunflower's window remained open. The available application log did not capture the source claim's FileNotFoundError traceback. Normal control: The same right-click driver, file pane, and desktop session opened the ordinary regular.txt menu immediately before the target action.

- Affected Workflow and User Impact:
  The context actions for this dangling link were unavailable by right-click in this check.

- Reproducibility:
  Consistently reproducible

### BUG-012: Clipboard move rejects a file whose name contains a percent sign

- Environment and Preconditions:
  In the fixed Sunflower desktop session, show a 16-byte regular text file named 36%160.pdf in the left local pane and a writable, initially empty right local pane. The file's content is immaterial to this filename test.

- Steps to Reproduce:
  1. Create a regular 16-byte file named 36%160.pdf (the tested content was 'percent fixture\n') in the left local directory; leave the opposite local directory writable and empty.
  2. Select 36%160.pdf, press Ctrl+X, click the right file panel, then press Ctrl+V and inspect the displayed message and both directories.
  3. As controls, move an ordinary control.txt through the same clipboard shortcuts, and select 36%160.pdf and move it by F6 through the visible Move item dialog.

- Expected Behavior:
  The selected file should move to the writable opposite pane once.

- Basis for Expected Behavior:
  Sunflower's Ctrl+X/Ctrl+V file move and F6 Move item are user-visible routes for moving a selected file between local panels. A percent sign is a valid character in a Linux filename; the successful F6 route confirms this exact file and destination can be moved.

- Actual Behavior:
  The selected 36%160.pdf stayed in the left directory after Ctrl+X and Ctrl+V; Sunflower showed 'Application is unable to handle specified data. Check if source items still exist.' The source still existed. An ordinary control.txt moved between the same panes through Ctrl+X/Ctrl+V. F6 then opened the Move item dialog for 36%160.pdf and moved that exact file to the right directory, confirming that the source and destination were usable.

- Affected Workflow and User Impact:
  The clipboard shortcut route cannot move the tested percent-name file; the user must use another move route for this file.

- Reproducibility:
  Consistently reproducible

### BUG-013: Saved specified startup tabs are ignored on launch

- Environment and Preconditions:
  The fixed Sunflower build starts under user qa with Item List's saved force_directories=true, left_directories=['/usr'] and right_directories=['/etc']. Both paths exist and are readable. The persisted preference file was preseeded with the fields exposed by the Load specified tabs instead of saved control.

- Steps to Reproduce:
  1. Set Item List's saved force_directories to true, left_directories to ['/usr'], and right_directories to ['/etc']; close any existing Sunflower window.
  2. Start the same pinned Sunflower binary in the desktop session and wait for its window.
  3. Inspect the left and right tab locations; compare with the saved item-list settings.

- Expected Behavior:
  The left pane opens /usr and the right pane opens /etc.

- Basis for Expected Behavior:
  Preferences > Item List labels the setting Load specified tabs instead of saved and assigns directories separately to Left list and Right list. Those saved choices are the startup locations promised by that UI.

- Actual Behavior:
  At startup the real Sunflower window showed one Home tab and /home/qa in each pane, with neither /usr nor /etc opened. The saved item-list settings and the process/window identity were captured; the original preference file was restored after this observation.

- Affected Workflow and User Impact:
  Configured startup locations are ignored, so both panes require manual navigation at each launch.

- Reproducibility:
  Consistently reproducible

### BUG-014: F4 ignores the configured external editor command

- Environment and Preconditions:
  The pinned Sunflower GUI ran as qa with a 24-byte local edit-me.txt selected. The saved editor settings used type=1 (external), external_command='vim %F', terminal_command=true, and default_editor='gedit %U'.

- Steps to Reproduce:
  1. With the test instance closed, preserve the original persisted config.json and saved tabs. Preseed editor.type=1, external_command='vim %F', terminal_command=true, and default_editor='gedit %U' in config.json before launching the pinned GUI; this setup does not use the Preferences Save button.
  2. Launch the pinned GUI, navigate to the local edit-me.txt fixture, select it in a file pane, press F4 and inspect the opened editor.
  3. For a separate control launch, close the target instance and apply the same preset values to the saved original configuration, changing only default_editor to 'vim %F'. Relaunch the pinned GUI, select the same file and press F4; inspect the spawned process arguments.
  4. After the control observation, close the test instance and restore the original persisted configuration and saved tabs, as recorded by the driver.

- Expected Behavior:
  F4 opens the selected file in the configured vim editor.

- Basis for Expected Behavior:
  Preferences > View & Edit exposes an external editor command and Execute command in terminal tab. The saved vim %F command names the chosen editor and selected-file placeholder.

- Actual Behavior:
  F4 opened edit-me.txt in gedit rather than invoking vim. In a separate control launch, changing only default_editor to 'vim %F' produced the process 'vim /home/qa/work/sys032-editor/edit-me.txt'. This establishes that the file and terminal editor route were usable while the configured external_command field was ignored.

- Affected Workflow and User Impact:
  The user's external editor choice is not honored by F4, so editing opens the default application instead of the requested terminal editor.

- Reproducibility:
  Consistently reproducible

### BUG-015: Custom Open With splits a spaced filename into three arguments

- Environment and Preconditions:
  The pinned Sunflower MainWindow was visible under Ubuntu 22.04 GNOME/Xorg. The local file one spaced file.txt existed. The custom Open With command was /usr/bin/zenity --info --width=900 --text=%f.

- Steps to Reproduce:
  1. Create a local file named one spaced file.txt and launch the pinned Sunflower GUI.
  2. On the live MainWindow, invoke the actual AssociationManager.open_file component used by the Open With menu with that selected path and the custom command /usr/bin/zenity --info --width=900 --text=%f.
  3. Inspect the launched Zenity process argv and displayed text; run Zenity directly with the complete path as one --text argument as a control.

- Expected Behavior:
  Open With passes the existing selected filename as one path argument without literal wrapper quotes.

- Basis for Expected Behavior:
  The Open With command template uses %f for the selected file. A file path with spaces must remain a single argument for a receiving application to open that file.

- Actual Behavior:
  The launched process received --text="/home/qa/work/sys032-open-with/one, spaced, and file.txt" as three separate argv elements. Its window showed only the quoted truncated prefix. Direct Zenity control received --text=/home/qa/work/sys032-open-with/one spaced file.txt as one element and showed the complete path.

- Affected Workflow and User Impact:
  A custom external opener expecting one file path cannot open a spaced filename passed through this Open With route.

- Reproducibility:
  Reproduced

### BUG-016: Multi-file Open With placeholders expand to Python generator text

- Environment and Preconditions:
  The pinned Sunflower MainWindow was visible on Ubuntu 22.04 GNOME/Xorg. Two real local files, alpha.txt and beta.txt, existed and were supplied directly to the custom Open With component. Their names have no spaces.

- Steps to Reproduce:
  1. Create alpha.txt and beta.txt in one local directory and launch the pinned Sunflower GUI.
  2. On the live MainWindow invoke its installed AssociationManager.open_file, the component called by the custom Open With menu, with both files and /usr/bin/zenity --info --width=1000 --text=%N.
  3. Inspect Zenity argv, then repeat with --text=%D. Compare single-file %n and %d calls on alpha.txt.

- Expected Behavior:
  %N supplies the selected basenames and %D supplies their parent directories to the receiving command.

- Basis for Expected Behavior:
  The command-template placeholders distinguish single-file %n/%d from multi-file %N/%D. A multi-file substitution must produce the corresponding selected names or directories, not a Python generator representation.

- Actual Behavior:
  Both %N and %D supplied literal text beginning <generator object AssociationManager.__format_command_string.<locals>.<genexpr> at ...>, broken into several argv elements. The %n control resolved to alpha.txt and the %d control to /home/qa/work/sys032-placeholders.

- Affected Workflow and User Impact:
  Custom Open With commands that rely on multiple selected names or parent directories receive no usable file or directory list.

- Reproducibility:
  Consistently reproducible

### BUG-017: Desktop directory invocation ignores the requested positional path

- Environment and Preconditions:
  The pinned Sunflower GUI ran on Ubuntu 22.04 GNOME/Xorg with an isolated fresh XDG config profile. /home existed and startup was told not to restore tabs. Sunflower was also tested as the default directory opener via xdg-open /home.

- Steps to Reproduce:
  1. From the desktop session, run sunflower --no-load-tabs /home and inspect both panel paths after the window appears.
  2. Close it and run sunflower --no-load-tabs -l /home from the same profile; inspect the left panel as a control.
  3. For the desktop integration variant, register Sunflower as default directory opener, run xdg-open /home, inspect the resulting Sunflower path and restore the previous default opener.

- Expected Behavior:
  The directory requested by the desktop invocation opens in a file panel.

- Basis for Expected Behavior:
  xdg-open /home passes the requested folder to its default file manager. Sunflower supports directory startup options, and the -l control establishes that this binary can navigate to /home.

- Actual Behavior:
  The positional /home launch opened a normal Sunflower window with both panes at /home/qa, while the -l /home control opened the left pane at /home. In the separate xdg-open /home observation, Sunflower received /home in process argv but restored unrelated prior paths rather than /home.

- Affected Workflow and User Impact:
  Opening a folder from another desktop application or the default file-manager action opens Sunflower at the wrong directory.

- Reproducibility:
  Consistently reproducible

### BUG-018: Drag and drop does not copy a Cyrillic-named file between local panels

- Environment and Preconditions:
  Pinned Sunflower 0.6.64 GUI at commit 6cd3fa6fb7c1eb28bb81665a01115c44da377b6c on Ubuntu 22.04 GNOME/Xorg. Two writable local panels show an empty destination and a source with ascii.txt and пример.txt; both are ordinary small text files.

- Steps to Reproduce:
  1. Open the source and destination directories in opposite Sunflower file panels.
  2. Drag пример.txt from the source file row to the empty area of the destination panel; inspect the Copy item dialog and target directory.
  3. In the same window, drag ascii.txt along the same route and confirm Copy item as a control.
  4. Select пример.txt and press F5, then confirm Copy item as a second control for the exact target path.

- Expected Behavior:
  Dragging the Cyrillic-named file invokes Copy item and copies it to the writable destination, as dragging the ASCII file does.

- Basis for Expected Behavior:
  The source issue reports Cyrillic paths failing specifically in drag and drop. The same directory accepts the ASCII drag and the exact Cyrillic file copies through F5, establishing valid source and destination paths.

- Actual Behavior:
  The Cyrillic drag selected пример.txt but produced no Copy item dialog and no destination file. The ASCII drag opened Copy item and copied ascii.txt. F5 on пример.txt opened Copy item and copied that exact file.

- Affected Workflow and User Impact:
  Users cannot transfer Cyrillic-named files by drag and drop between local Sunflower panes in this observed workflow; they must use another transfer command.

- Reproducibility:
  Consistently reproducible

### BUG-019: Navigation letter bindings consume characters in Quick Search

- Environment and Preconditions:
  Pinned Sunflower 0.6.64 MainWindow on Ubuntu 22.04 GNOME/Xorg. The saved accelerator configuration binds j to Move Marker Down and k to Move Marker Up. The local folder contains hjkl-test.txt and another.txt.

- Steps to Reproduce:
  1. With Sunflower closed, preseed j and k as file-list marker navigation shortcuts in the saved accelerators.json; then launch Sunflower and open the test folder.
  2. Press Ctrl+F to focus Quick Search and type hjkl; inspect the actual query entry.
  3. Close the app, clear only the j/k navigation shortcuts, relaunch with the same folder and type hjkl again as a control.

- Expected Behavior:
  When Quick Search has keyboard focus, hjkl is entered as query text so a filename containing that sequence can be found.

- Basis for Expected Behavior:
  The focused search entry is the text input destination; unbound h/l entered normally in the target run, and the same input entered completely when j/k bindings were removed.

- Actual Behavior:
  The target search entry retained only hl after typing hjkl, even though it remained focused. Removing the j/k navigation bindings let the otherwise equivalent control search entry receive hjkl.

- Affected Workflow and User Impact:
  Custom letter-key navigation shortcuts make Quick Search skip those letters, preventing reliable filename search for affected names.

- Reproducibility:
  Consistently reproducible

### BUG-020: External terminal path placeholder splits a directory name containing spaces

- Environment and Preconditions:
  Pinned Sunflower 0.6.64 MainWindow on Ubuntu 22.04 GNOME/Xorg. External terminal mode uses a command template containing {2}, the path placeholder in Terminal preferences. Existing directories plain and two words were used.

- Steps to Reproduce:
  1. Create two local directories, plain and two words, and launch the pinned Sunflower GUI.
  2. Set the external terminal command to an argument-recording program followed by {2}; on the live MainWindow call its create_terminal_tab component with the plain path and then the two words path.
  3. Compare the launched program argv and confirm both operations use the external route without adding a Sunflower tab.

- Expected Behavior:
  The {2} substitution passes each selected working directory as one complete path argument.

- Basis for Expected Behavior:
  Terminal preferences identify {2} as the current working directory. A directory path is one value even when a component of its name contains a space.

- Actual Behavior:
  For plain, the child received one argv element: /home/qa/work/sys032-terminal-path/plain. For two words, it received two elements: /home/qa/work/sys032-terminal-path/two and words. Both operations kept the left notebook at one page, confirming the configured external route.

- Affected Workflow and User Impact:
  A configured external terminal command that uses {2} cannot consume a spaced working directory as a single path.

- Reproducibility:
  Consistently reproducible

### BUG-021: Renaming a child row in an expanded folder resolves the file at the pane root

- Environment and Preconditions:
  Pinned Sunflower 0.6.64 on Ubuntu 22.04 GNOME/Xorg. Show tree expanders was enabled. The current left pane displayed sys032-tree-rename and its writable fresh-parent directory expanded to show nested-child.txt.

- Steps to Reproduce:
  1. Create fresh-parent/nested-child.txt beneath a writable directory and a separate top-level root-control.txt; open that directory in the pinned Sunflower GUI.
  2. Use F2 to rename root-control.txt to renamed-control.txt as a control, then expand fresh-parent in the file list.
  3. Select the visible nested-child.txt row, press F2, replace its name with renamed-child.txt and confirm. Inspect the folder on disk and the application log.

- Expected Behavior:
  The selected nested child is renamed inside fresh-parent; the old child name disappears.

- Basis for Expected Behavior:
  F2 opens Rename file/directory for the selected child row. The selected file exists under its expanded parent, and the same F2 operation succeeds for a top-level file.

- Actual Behavior:
  The child remained nested-child.txt and renamed-child.txt was absent. Sunflower attempted to rename /home/qa/work/sys032-tree-rename/nested-child.txt, omitting fresh-parent, and logged No such file or directory. The top-level control was renamed successfully.

- Affected Workflow and User Impact:
  Direct rename from an expanded directory row fails even though the visible child exists and its parent is writable.

- Reproducibility:
  Consistently reproducible
