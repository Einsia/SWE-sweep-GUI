# Bug QA Report

## Basic Information

- Software Under Test: Spyder
- Software Version: Observed Spyder 6.2.0a4.dev0 from pinned source commit a6d838686a13c6eb2a1e3eabb103ce3a6f99bda5.
- Shared Test Environment: Ubuntu 22.04.3 LTS x86_64, Linux 5.15.0-100-generic, Xorg 1920x1080, en_US.UTF-8/UTC. Python 3.12.11, Qt via PyQt5, qtpy 2.4.3, IPython 9.18.1 and spyder-kernels 3.2.0.a2.

## Bug List

### BUG-001: Go to line is absent from Search while a Python file is active

- Environment and Preconditions:
  Open Spyder with ~/work/debug.py active in the editor. Fixed-pin Spyder desktop VM observation.

- Steps to Reproduce:
  1. With debug.py active in the editor, open the Search main menu.
  2. Inspect the complete visible Search menu, including its Find text control entry.

- Expected Behavior:
  Search offers Go to line so the user can open its line-number dialog.

- Basis for Expected Behavior:
  The saved restoration change states 'Restore Go to line item in the Search menu (Editor).' The pinned build defines a 'Go to line...' action in its Search menu action list, so this is the intended menu location for the tested build.

- Actual Behavior:
  The populated Search menu showed Find text, Find next, Find previous, Replace text, cursor-position actions, and Search text in files, but no Go to line. The active Python editor was visible behind it.

- Affected Workflow and User Impact:
  The inspected Search-menu route to a chosen editor line was unavailable.

- Reproducibility:
  Consistently reproducible

### BUG-002: Debug cell omits the editor execution arrow when full cell contents are copied

- Environment and Preconditions:
  Open debug.py containing # %% and print("debug"). Enable Run > Copy full cell contents to the console when running code cells. Fixed-pin Spyder desktop VM observation.

- Steps to Reproduce:
  1. Open debug.py containing # %% and print("debug"); confirm Copy full cell contents is checked.
  2. Choose Debug > Debug cell, inspect the editor at the IPdb prompt, and step once.
  3. Inspect the file-backed Debug cell route on the same file as a marker control, with the Show code cells and special comments preference still enabled.

- Expected Behavior:
  The editor marks the current execution line while the cell debugger is paused.

- Basis for Expected Behavior:
  In this pinned build, Spyder's DebuggerPanel defines an arrow_debugger icon and paints it on the current visible editor line during active debugging. The same session's file-backed IPdb control displayed that arrow at debug.py line 2; the copied-cell route should preserve current-line feedback while stepping.

- Actual Behavior:
  With Copy full cell contents checked, IPdb stopped at <string>(3)<module>() and accepted !next, but the editor showed no arrow. A later file-backed IPdb route stopped at debug.py line 2 and displayed a blue arrow.

- Affected Workflow and User Impact:
  A user can step through the cell but cannot locate the current execution line in the editor with the option enabled.

- Reproducibility:
  Consistently reproducible

### BUG-003: Saving an unsaved untitled0.py replaces a same-name file without a dialog

- Environment and Preconditions:
  Open a new unsaved untitled0.py buffer in Spyder while its default save directory is /home/qa. Create ~/untitled0.py containing 'sentinel-current-directory' followed by a newline before invoking Save. Fixed-pin Spyder desktop VM observation.

- Steps to Reproduce:
  1. Confirm a normal Save file dialog appears for the unsaved buffer before the sentinel exists, then cancel it.
  2. Create the same-name sentinel in the dialog's observed default directory and press Ctrl+S on the still-unsaved buffer.
  3. Inspect the desktop and compare the file's SHA-256 and bytes before and after Save.

- Expected Behavior:
  Spyder opens Save As or an overwrite confirmation before replacing the existing untitled0.py, allowing another path to be selected.

- Basis for Expected Behavior:
  The admitted save-collision issue explicitly expects Save As when an untitled0.py already exists in the save folder; the saved repair title says to check for existing untitled files in that directory. The normal no-collision first-save control opened a Save file dialog in /home/qa.

- Actual Behavior:
  The colliding Ctrl+S produced no Save As or overwrite window. The existing file changed from the sentinel SHA-256 e16494f60bf5e09511a131a960e1abbe6fe52006f3dae3737bb42807de1d5c93 to the editor's 105-byte content SHA-256 ee672430f268a7d80da8826fd7a485ae98075565dfce280ac3468bbf6348de86.

- Affected Workflow and User Impact:
  The prior contents of the existing file were replaced without an opportunity to choose a different path in the observed save.

- Reproducibility:
  Consistently reproducible

### BUG-004: Find/Replace raises after its previous editor has been deleted

- Environment and Preconditions:
  Use the pinned Spyder 6.2.0a4.dev0 package on Ubuntu with its real Qt FindReplace and CodeEditor widgets. The prior CodeEditor object must be deleted, as can happen after an open file is moved or removed outside Spyder. Fixed-pin installed Spyder component VM check.

- Steps to Reproduce:
  1. Create a FindReplace widget and two CodeEditor widgets with the pinned installation; associate the first editor with FindReplace.
  2. As a control, call set_editor with the second live editor and confirm that it becomes the associated editor.
  3. Reassociate the first editor, destroy its Qt object, and call set_editor with the second live editor again.

- Expected Behavior:
  Find/Replace accepts the next live editor and remains available for searching.

- Basis for Expected Behavior:
  Switching between live editors succeeds in the control. Spyder later changed this handler in PR #26438 specifically to tolerate deletion of the prior editor when its file was moved or removed externally.

- Actual Behavior:
  The target call raised RuntimeError: wrapped C/C++ object of type CodeEditor has been deleted at findreplace.py:466 while disconnecting the old editor. The replacement editor was not assigned.

- Affected Workflow and User Impact:
  The Find/Replace widget cannot attach to the next editor in this tested state, interrupting search. This was a real GUI component check; a complete desktop file-move sequence was not run.

- Reproducibility:
  Consistently reproducible

### BUG-005: Go to line accepts a line number beyond the document

- Environment and Preconditions:
  Use the pinned Spyder 6.2.0a4.dev0 CodeEditor with exactly three lines and its real Go to line dialog. Fixed-pin installed Spyder component VM check.

- Steps to Reproduce:
  1. Open the Go to line dialog for the three-line editor. Enter 2 and click OK as a valid control.
  2. Open a new dialog for the same editor, type 9, inspect the enabled OK button, and click it.
  3. Inspect the dialog acceptance and returned line number.

- Expected Behavior:
  The dialog prevents acceptance of line 9 because the document has only three lines.

- Basis for Expected Behavior:
  The dialog itself displays Line count: 3 and installs a QIntValidator with range 1 through editor.get_line_count(). The later PR #26393 fix explicitly makes OK depend on QValidator.Acceptable.

- Actual Behavior:
  The invalid 9 remained visible with the OK button enabled. The dialog accepted the click and returned 9 despite hasAcceptableInput=false. The valid control 2 was accepted as expected.

- Affected Workflow and User Impact:
  The dialog passes an invalid destination to editor navigation, leaving the user without correct range feedback. This was a real GUI component check; the full desktop menu path was not run.

- Reproducibility:
  Consistently reproducible

### BUG-006: Traceback style configuration fails with IPython 9.18

- Environment and Preconditions:
  Pinned Spyder 6.2.0a4.dev0 desktop has an active SpyderKernel using IPython 9.18.1 and spyder-kernels 3.2.0.a2. Fixed-pin installed Spyder supported-interface VM check; no full desktop theme change was tested.

- Steps to Reproduce:
  1. Use the pinned desktop session with a running SpyderKernel on IPython 9.18.1; connect to its kernel through Jupyter protocol.
  2. Execute a normal expression and then call get_ipython().kernel.set_traceback_syntax_highlighting with the eight color entries normal, keyword, builtin, string, number, comment, definition and instance.
  3. Inspect the call result; execute a second normal expression to confirm the kernel itself remains usable.

- Expected Behavior:
  Changing the traceback color style should complete and leave the kernel usable.

- Basis for Expected Behavior:
  Spyder sends traceback_highlight_style from the console color-scheme path. The subsequent PR #26479 changes this exact method to use IPython 9.18 theme_table and remove the unavailable linux_theme import.

- Actual Behavior:
  The real SpyderKernel call raised ImportError: cannot import name linux_theme from IPython.utils.PyColorize before applying the style; the after-control expression still worked.

- Affected Workflow and User Impact:
  Spyder cannot apply its traceback syntax style on this dependency set. This directly checks the kernel configuration method.

- Reproducibility:
  Consistently reproducible

### BUG-007: Project file watcher suppresses Python file creation events with Watchdog 7

- Environment and Preconditions:
  Pinned Spyder 6.2.0a4.dev0, Watchdog 7.1.0 and the installed WorkspaceEventHandler running with a Qt event loop. Fixed-pin installed Spyder component VM check.

- Steps to Reproduce:
  1. Instantiate the pinned WorkspaceEventHandler under Qt with Watchdog 7.1.0 and subscribe to sig_file_created.
  2. Dispatch a FileCreatedEvent for ~/work/eng022_project/pkg/a.py and inspect emitted signals; dispatch a directory-created event as a connection control.
  3. Instantiate the same handler class with only its pattern set to **/*.py; dispatch the identical Python file event and compare the signal.

- Expected Behavior:
  An editable Python file creation event in a project should emit sig_file_created so Project Explorer can refresh.

- Basis for Expected Behavior:
  WorkspaceEventHandler is the Project watcher event receiver and has a sig_file_created signal. PR #26479 changes its Watchdog 7 patterns from *.py style to **/*.py style for this exact compatibility failure.

- Actual Behavior:
  The installed handler emitted no file-created signal for root or nested .py paths; it emitted a directory signal. With the same handler class and **/*.py pattern, the nested .py signal emitted.

- Affected Workflow and User Impact:
  Project file change notifications for editable files can be lost under this dependency combination.

- Reproducibility:
  Consistently reproducible

### BUG-008: Changing Help from Rich Text to Plain Text discards the current object documentation

- Environment and Preconditions:
  Use the pinned Spyder desktop with Help visible, Rich Text selected, and len documentation loaded. Fixed-pin Spyder desktop VM observation.

- Steps to Reproduce:
  1. In Help, query len and confirm its Rich Text documentation is visible.
  2. Open Help options and switch to Plain Text. Inspect the Help content while the Object field still shows len.
  3. Query len again as a content availability control.

- Expected Behavior:
  The currently selected len documentation remains visible after switching to Plain Text.

- Basis for Expected Behavior:
  Help offers Rich Text and Plain Text as presentation modes for the same selected object. The post-pin PR #26506 changes mode handling to refresh the current content instead of showing an intro while the selected object has available documentation.

- Actual Behavior:
  The switch showed generic Help introductory instructions instead of len documentation, even though the Object field remained len. Querying len again immediately showed its definition and docstring in Plain Text.

- Affected Workflow and User Impact:
  Users lose their current Help context on a display-mode switch and must repeat the lookup.

- Reproducibility:
  Consistently reproducible

### BUG-009: Internal Console sends a literal placeholder instead of the requested external-editor line

- Environment and Preconditions:
  Pinned Spyder 6.2.0a4.dev0 InternalShell with an external editor command and line option --goto:; example.py is the requested file path. Fixed-pin installed Spyder component VM check.

- Steps to Reproduce:
  1. Configure the pinned InternalShell component with an executable external editor that records its arguments and set its line option to --goto:.
  2. Call external_editor("~/work/example.py", goto=-1) and inspect the captured no-line control arguments.
  3. Call external_editor("~/work/example.py", goto=37) and inspect the captured target arguments.

- Expected Behavior:
  With goto=37, the external editor receives ~/work/example.py and --goto:37; without a line request, it receives only the file path.

- Basis for Expected Behavior:
  The Internal Console external-editor setting includes a line option. Subsequent PR #26442 changes this exact formatting expression from a literal format string to percent substitution.

- Actual Behavior:
  The no-line control launched the capture executable with only the file path. The line-37 target launched it with the file path followed by the literal %s%d, so the requested line number never reached the editor.

- Affected Workflow and User Impact:
  An external editor launched from Internal Console cannot navigate to a requested error or source line through this line-option path.

- Reproducibility:
  Consistently reproducible

### BUG-010: Splash creation crashes on a valid semicolon-separated multi-screen DPI scale setting

- Environment and Preconditions:
  Pinned Spyder 6.2.0a4.dev0 with custom high DPI scaling enabled in an isolated profile; use 1.5;2.0 for two displays. Fixed-pin installed Spyder component VM check.

- Steps to Reproduce:
  1. In an isolated pinned Spyder profile, enable custom high DPI scaling and set high_dpi_custom_scale_factors to 1.5.
  2. Call the installed create_splash_screen(use_previous_factor=False) and confirm that it returns a QSplashScreen.
  3. Change only high_dpi_custom_scale_factors to 1.5;2.0 and call the same function; inspect the thrown exception.

- Expected Behavior:
  The documented semicolon-separated pair of valid factors should be parsed and splash creation should complete, as it does for one valid factor.

- Basis for Expected Behavior:
  The pinned Application preference tip permits values for different screens separated by semicolons, and subsequent PR #26532 preserves that same multi-screen syntax. Both 1.5 and 2.0 are within its accepted range.

- Actual Behavior:
  The single-factor control returned a QSplashScreen. The two-factor target raised ValueError: could not convert string to float: "1.5;2.0" in Spyder app utils while creating the splash.

- Affected Workflow and User Impact:
  A user-saved multi-screen custom scale setting can stop this splash creation path.

- Reproducibility:
  Consistently reproducible

### BUG-011: Help Editor source keeps an editable Console object field that disagrees with the inspected symbol

- Environment and Preconditions:
  Pinned Spyder 6.2.0a4.dev0 desktop, Help pane open in Plain Text mode, Console source initially selected, with a Python editor containing raise NameError("ENG022_TRACE_MARKER"). Fixed-pin Spyder desktop VM observation.

- Steps to Reproduce:
  1. In the Help pane, select Console as Source, query len in the Object field and confirm that the field and document both show len.
  2. Switch Source to Editor and observe that the same editable Object combo remains visible; enter str in it.
  3. In the active Python editor, select NameError in raise NameError("ENG022_TRACE_MARKER") and invoke Ctrl+I to inspect it.
  4. Compare the Help body with the Object field at the top of the Help pane.

- Expected Behavior:
  When Editor is the Help source, its read-only object field should identify the inspected editor symbol NameError; the editable Console object history combo should no longer be shown.

- Basis for Expected Behavior:
  The Source control labels the active source. PR #26506 explicitly switches toolbar action visibility so Console uses object_combo while Editor uses the read-only object_edit; it also fills the Editor object field from the selected symbol.

- Actual Behavior:
  Console source showed len in both the object combo and Help body. Under Editor source, the combo remained editable and accepted str. After Ctrl+I on NameError, the Help body changed to NameError but the visible object combo still showed str.

- Affected Workflow and User Impact:
  The Help toolbar can identify a different object than the documentation currently shown, misleading users inspecting symbols from Editor.

- Reproducibility:
  Consistently reproducible

### BUG-012: Saved Show Source setting raises a Help action KeyError during startup

- Environment and Preconditions:
  Pinned Spyder 6.2.0a4.dev0 on Ubuntu/Xorg, launched as a new instance with an isolated profile. The target profile has Help show_source=true, rich_mode=false and plain_mode=true; the control differs only in show_source=false. Fixed-pin Spyder desktop VM observation.

- Steps to Reproduce:
  1. Create an isolated Spyder profile with Help show_source=true, rich_mode=false and plain_mode=true; disable single-instance mode.
  2. Launch the pinned Spyder application with --new-instance and capture its startup log.
  3. Repeat with an otherwise matching isolated profile whose only changed Help option is show_source=false.
  4. Compare the two logs for Help.on_show_source_update and toggle_plain_mode_action errors.

- Expected Behavior:
  A previously saved Show Source preference should not invoke an unregistered Help action or raise an exception while Spyder initializes.

- Basis for Expected Behavior:
  A persisted preference must be readable during startup. The later PR #26506 explicitly resets show_source on close because leaving it true raises an error in the next session; its affected Help initialization action is the one in the target traceback.

- Actual Behavior:
  The show_source=true target logged an uncaught KeyError for toggle_plain_mode_action during Help.on_show_source_update -> switch_to_plain_text. The otherwise matching show_source=false control log had no such Help traceback. Both windows opened, and both showed an unrelated IPython linux_theme Issue reporter.

- Affected Workflow and User Impact:
  A saved Help source setting introduces an additional startup exception in Help initialization. The application still opened.

- Reproducibility:
  Consistently reproducible

### BUG-013: Plain Text Help shows Python source while Show Source is unchecked

- Environment and Preconditions:
  Pinned Spyder 6.2.0a4.dev0 desktop; textwrap imported in the IPython Console, Help Source set to Console, Show Source unchecked, and textwrap.fill available. Fixed-pin Spyder desktop VM observation.

- Steps to Reproduce:
  1. In the IPython Console run import textwrap; select Console as Help Source and leave Show Source unchecked.
  2. In Plain Text mode query len as a documentation control, then query textwrap.fill as a fresh target.
  3. Switch to Rich Text and query textwrap.fill again as a same-object documentation control.

- Expected Behavior:
  The fresh Plain Text query shows the function definition and docstring, with no Python implementation source because Show Source is unchecked.

- Basis for Expected Behavior:
  Help labels Plain Text and Show Source as separate controls. PR #26518 corrects Help's docstring flag when Plain Text is selected and adds tests for docstrings in that mode.

- Actual Behavior:
  Plain Text displayed normal len documentation, but a fresh textwrap.fill query displayed def fill(text, width=70, **kwargs): and its Python body while Show Source was unchecked. Rich Text for the same textwrap.fill object displayed its definition and docstring.

- Affected Workflow and User Impact:
  Plain documentation requests display implementation code instead, so users cannot rely on the selected Help mode or the unchecked Show Source setting.

- Reproducibility:
  Consistently reproducible

### BUG-014: F10 does not invoke the advertised Profile file action from Editor

- Environment and Preconditions:
  Pinned Spyder 6.2.0a4.dev0 desktop on Ubuntu/Xorg; saved retained.py is active in Editor and contains a print statement; Run menu labels Profile file with F10. Fixed-pin Spyder desktop VM observation.

- Steps to Reproduce:
  1. Select retained.py in Editor and note the IPython prompt and current Profiler result.
  2. With Editor focused, press F10 and check whether the console runs %profilefile or the profiler result changes.
  3. Open Run menu, verify the Profile file row advertises F10, and click that row without changing files.
  4. Compare the resulting console command and Profiler pane with the F10 attempt.

- Expected Behavior:
  F10 starts profiling the active saved file just as Run > Profile file does.

- Basis for Expected Behavior:
  The Run menu advertises F10 on Profile file. The post-pin Profiler shortcut-context fix changes that action to an application shortcut.

- Actual Behavior:
  F10 did not change the console prompt or Profiler result. Clicking the same menu action ran %profilefile on retained.py, printed its marker, advanced the prompt, and refreshed Profiler timing.

- Affected Workflow and User Impact:
  Users following the displayed keyboard shortcut cannot start file profiling from Editor; they must use the menu.

- Reproducibility:
  Consistently reproducible

### BUG-015: Help keeps the previous symbol documentation after inspecting an object with no hover content

- Environment and Preconditions:
  Pinned Spyder 6.2.0a4.dev0 desktop on Ubuntu/Xorg with a fresh profile. Open a saved Python file containing `from textwrap import fill`, `from collections.abc import Awaitable`, and separate `fill` and `Awaitable` expression lines. Help and Editor are visible. Fixed-pin Spyder desktop VM observation.

- Steps to Reproduce:
  1. Click the `fill` expression and press Ctrl+I; confirm Help shows the fill heading, signature and paragraph text.
  2. Click the `Awaitable` expression and press Ctrl+I; wait for the Help pane to respond.
  3. Inspect Help, then requery `fill` as a control and repeat Ctrl+I on `Awaitable` in its import line.

- Expected Behavior:
  Help stops showing the previous `fill` documentation and identifies the inspected `Awaitable` symbol or displays a no-documentation message.

- Basis for Expected Behavior:
  The Help command is for the selected Editor symbol. A post-pin Editor fix explicitly emits object information even when the hover response has no content, and its Help test expects “No further documentation available” for `Awaitable`.

- Actual Behavior:
  The documented `fill` control populated Help. Both `Awaitable` inspections left the `fill` heading, signature and paragraph visible, including after a wait; the intervening `fill` requery still worked.

- Affected Workflow and User Impact:
  Users inspecting a symbol without hover documentation can mistake the previous symbol's signature and description for the new one.

- Reproducibility:
  Consistently reproducible

### BUG-016: Files Explorer move helper fails for a selected directory

- Environment and Preconditions:
  Pinned Spyder 6.2.0a4.dev0 installed on Ubuntu. Use its real `spyder.utils.misc.move_file` helper with an existing destination directory, a source Python file, and a source folder containing `child.txt`. Fixed-pin installed Spyder component VM check.

- Steps to Reproduce:
  1. Call the installed `move_file` helper on the Python file and confirm that the file reaches the destination as a normal control.
  2. Call the same helper on the source folder with a destination path under the existing destination directory.
  3. Inspect the raised exception and source/destination paths.

- Expected Behavior:
  The source folder and its child move to the destination, just as the control file does.

- Basis for Expected Behavior:
  The pinned Files Explorer `move` action explicitly handles files/directories and calls `misc.move_file` for each selected path. A later fix changes this helper to `shutil.move` and includes a directory-move regression test.

- Actual Behavior:
  The control file moved successfully. The folder call raised `IsADirectoryError` at pinned `misc.py:58` while `shutil.copy` attempted to open the directory as a file. The source folder remained and the destination folder was absent.

- Affected Workflow and User Impact:
  Directory movement through this Explorer helper is unavailable; a user selecting a folder for Move cannot complete that operation.

- Reproducibility:
  Consistently reproducible

### BUG-017: Concurrent first configuration imports can abort with FileExistsError

- Environment and Preconditions:
  Pinned Spyder 6.2.0a4.dev0 installed on Ubuntu. Two Python processes import its real `spyder.config.manager` with the same initially absent `SPYDER_CONFDIR`. The target uses a test-only timing barrier around `os.mkdir` to release both when they reach that folder; Spyder source is unchanged. Fixed-pin installed Spyder component VM check.

- Steps to Reproduce:
  1. As a control, import `spyder.config.manager` sequentially in two processes using a fresh shared config folder; both print `CONFIG_IMPORT_OK`.
  2. Use a second absent shared config folder and start two import processes together. Hold their first folder-creation call until both reach the same path, then release both.
  3. Inspect both exit codes, stderr and the folder paths recorded by the timing barrier.

- Expected Behavior:
  Both processes complete configuration import and can proceed with startup when the first config folder is created concurrently.

- Basis for Expected Behavior:
  The full issue #26494 describes this check-then-create race on Spyder 6.2.0a4.dev0 and a maintainer endorses using `exist_ok=True` or ignoring `FileExistsError`; the sequential control confirms the folder is otherwise usable.

- Actual Behavior:
  Both processes reached the same absent profile path. One exited 0 and printed `CONFIG_IMPORT_OK`; the other exited 1 with `FileExistsError` at pinned `spyder/config/base.py:272` in `get_conf_path`. The sequential control succeeded twice.

- Affected Workflow and User Impact:
  A second concurrent first start can stop during configuration import before opening the application.

- Reproducibility:
  Consistently reproducible

### BUG-018: Connect to Existing Kernel rejects a valid custom connection-file basename

- Environment and Preconditions:
  Pinned Spyder 6.2.0a4.dev0 on Ubuntu/Xorg. A valid existing Jupyter connection JSON is available in the Jupyter runtime directory as eng022-custom.json; a byte-identical control is named kernel-eng022-control.json. The system keyring password lookup is stubbed to return no saved secret because it otherwise blocks the component dialog; filename validation remains installed Spyder code. Fixed-pin installed Spyder component VM check.

- Steps to Reproduce:
  1. Open an installed KernelConnectionDialog and enter the absolute path to eng022-custom.json; invoke its connection-file validation. Record acceptance.
  2. In a fresh dialog enter only eng022-custom.json and invoke the same validation.
  3. In another fresh dialog enter kernel-eng022-control.json. Confirm the two JSON files have the same bytes and that Jupyter find_connection_file resolves eng022-custom.json.

- Expected Behavior:
  The existing custom basename resolves and passes validation, as its absolute path and Jupyter direct lookup do.

- Basis for Expected Behavior:
  Archived Spyder PR #2484 describes the same unnecessary kernel- filename rewrite as blocking nonstandard external-kernel filenames; the fixed build dialog explicitly offers connection-file entry, and the installed Jupyter resolver finds the requested file.

- Actual Behavior:
  Absolute custom path and conventional basename were accepted. Custom basename alone was rejected with “The connection file you passed doesn't exist or can't be found by Spyder.” The requested file existed and Jupyter direct lookup found it.

- Affected Workflow and User Impact:
  Typing a valid custom connection-file basename blocks connection setup. Entering its full path remains a workaround.

- Reproducibility:
  Consistently reproducible

### BUG-019: Connect to Existing Kernel dialog blocks on Secret Service lookup

- Environment and Preconditions:
  Pinned installed Spyder 6.2.0a4.dev0 on Ubuntu/Xorg with the guest user's keyring.backends.SecretService.Keyring backend. The original Secret Service password lookup enters a collection-creation prompt that does not complete during the test. Two fresh Qt processes use the same installed KernelConnectionDialog; the control returns no saved credential only for keyring.get_password. Fixed-pin installed Spyder component VM check.

- Steps to Reproduce:
  1. Start a fresh Qt event-loop process and construct the installed KernelConnectionDialog using the original keyring backend. Bound the run to 14 seconds and capture a Python stack at five seconds.
  2. Repeat in another fresh process with keyring.get_password returning None, leaving the dialog code and all other environment settings unchanged.
  3. Compare whether dialog construction returns and where the target GUI thread waits.

- Expected Behavior:
  The connection dialog opens promptly even when no SSH secret is available; an unavailable optional password store should not block all connection-file entry.

- Basis for Expected Behavior:
  The installed dialog unconditionally calls keyring.get_password in load_connection_settings on the GUI thread. The same dialog opens rapidly when only that optional lookup returns None. Public issue #23533 confirms that this dialog integrates with keyring, but does not claim this separate blocking symptom.

- Actual Behavior:
  The control returned from construction in 0.162 seconds. The original Secret Service target did not return within 14 seconds; its stack at five seconds was in secretstorage.exec_prompt, called from keyring.get_password at kernelconnect.py:243.

- Affected Workflow and User Impact:
  Under this guest keyring state, users cannot reach connection-file entry while the dialog blocks the GUI thread. The test did not drive the full desktop menu or establish behavior on other keyring backends.

- Reproducibility:
  Consistently reproducible

### BUG-020: Malformed kernel connection JSON raises without a validation message

- Environment and Preconditions:
  Pinned Spyder 6.2.0a4.dev0 on Ubuntu/Xorg. Use the real Connect to Existing Kernel dialog component with absolute paths to a valid live connection JSON, a valid JSON object missing required fields ({}), and a truncated JSON file ({"shell_port":). The unrelated keyring lookup is stubbed to return no saved password. Fixed-pin installed Spyder component VM check.

- Steps to Reproduce:
  1. Open a fresh installed KernelConnectionDialog with a valid live Jupyter connection file and click OK; record acceptance.
  2. Repeat with {} as a schema-invalid control and record the visible validation message.
  3. Repeat with the truncated JSON file, click the same enabled OK button, and record any message, exception and dialog state.

- Expected Behavior:
  Malformed JSON is rejected with an actionable validation message while the dialog stays open, as the schema-invalid control demonstrates.

- Basis for Expected Behavior:
  The pinned dialog explicitly validates connection JSON and displays an error for ValidationError. The same user action and invalid-schema control show that invalid files should be handled; the pinned source does not catch JSONDecodeError from json.load.

- Actual Behavior:
  The valid control was accepted. The {} control stayed open with a validation error. The malformed target stayed open but displayed no validation error; clicking OK sent JSONDecodeError to the Qt exception hook.

- Affected Workflow and User Impact:
  A truncated connection file causes an unhandled dialog-slot exception and provides no in-dialog explanation or correction guidance.

- Reproducibility:
  Consistently reproducible

### BUG-021: Rejected kernel connection file overwrites a saved valid path

- Environment and Preconditions:
  Pinned Spyder 6.2.0a4.dev0 on Ubuntu/Xorg in a disposable settings profile. Use the real Connect to Existing Kernel dialog, a valid live connection JSON and a schema-invalid JSON file containing {}. Check Save connection settings for both attempts; stub keyring access to avoid an unrelated backend block. Fixed-pin installed Spyder component VM check.

- Steps to Reproduce:
  1. Click OK with the valid connection file and Save connection settings checked; confirm the dialog accepts and stores that path.
  2. Open a fresh dialog, enter the {} file, check Save connection settings and click OK; confirm the validation message and that the dialog remains open.
  3. Open another fresh dialog and compare its prefilled connection path with the previously accepted valid path.

- Expected Behavior:
  Rejecting the invalid file leaves the last accepted valid connection path saved and prefilled on the next attempt.

- Basis for Expected Behavior:
  The dialog explicitly rejects schema-invalid JSON and presents a correction message. Save connection settings should represent a successful connection choice; the pinned button wiring calls save_connection_settings before validating the connection file.

- Actual Behavior:
  The invalid {} file was rejected with a validation message, yet its path replaced the saved valid path and appeared in the next dialog.

- Affected Workflow and User Impact:
  A failed attempt changes persistent connection settings, forcing the user to replace a known-invalid default on the next connection attempt.

- Reproducibility:
  Consistently reproducible

### BUG-022: Remote kernel dialog silently accepts a missing SSH username or host

- Environment and Preconditions:
  Pinned Spyder 6.2.0a4.dev0 on Ubuntu/Xorg. Use the real modal Connect to Existing Kernel dialog with a valid existing connection JSON, select This is a remote kernel, and compare complete SSH identity fields with either Username or Hostname empty. Keyring lookup returns no saved password in this isolated component check. Fixed-pin installed Spyder component VM check.

- Steps to Reproduce:
  1. Enter the valid connection file, select remote mode, set Username to demo and Hostname to example.org, then click OK; record the accepted result and returned SSH host.
  2. Repeat in a fresh dialog with Username demo but blank Hostname; click OK and record acceptance, messages and returned SSH host.
  3. Repeat with blank Username but Hostname example.org; compare the same outputs.

- Expected Behavior:
  The dialog rejects remote mode until both SSH identity fields are present, or gives an explicit missing-field message.

- Basis for Expected Behavior:
  The remote UI asks for Username and Hostname, and the pinned downstream KernelHandler tunnels only when the returned hostname is non-null. A complete-field control returns demo@example.org:22, showing that the fields are needed to express the requested remote connection.

- Actual Behavior:
  The complete control accepted and returned demo@example.org:22. Both incomplete remote cases also accepted with no validation message, but returned hostname=None.

- Affected Workflow and User Impact:
  A missing field can silently change the requested remote connection into a result with no SSH host, leaving the user without an explanation before a connection attempt. No actual remote server was contacted.

- Reproducibility:
  Consistently reproducible

### BUG-023: Remote kernel dialog accepts a nonnumeric SSH port that the client cannot parse

- Environment and Preconditions:
  Pinned installed Spyder 6.2.0a4.dev0 on Ubuntu/Xorg; real Connect to Existing Kernel dialog, valid live Jupyter connection JSON, remote mode with demo@example.org. The unrelated keyring lookup returns no saved secret in this isolated check. Fixed-pin installed Spyder component VM check.

- Steps to Reproduce:
  1. Enter the valid connection file and complete SSH identity with numeric port 2222; click the actual OK button and pass the returned SSH host to the installed SpyderKernelClient parser.
  2. Repeat in a fresh dialog with only the port changed to abc; click OK and inspect acceptance, messages, returned host and the same parser.

- Expected Behavior:
  Remote mode rejects a nonnumeric SSH port and explains the field error before a connection attempt.

- Basis for Expected Behavior:
  The remote dialog requests a Port and the installed SpyderKernelClient converts the returned port to an integer. The numeric control succeeds on the identical path.

- Actual Behavior:
  The dialog accepted port abc with no message and returned demo@example.org:abc; SpyderKernelClient._split_shh_address raised ValueError converting abc to an integer.

- Affected Workflow and User Impact:
  An invalid port reaches downstream connection setup instead of being corrected in the dialog. No SSH server was contacted.

- Reproducibility:
  Consistently reproducible

### BUG-024: Code Analysis hides a detected syntax error from its Results tree

- Environment and Preconditions:
  Pinned installed Spyder 6.2.0a4.dev0 on Ubuntu/Xorg, Pylint 4.0.10 and its real Code Analysis widget. Use one file with an undefined name and another with an unclosed parenthesis. Fixed-pin installed Spyder component VM check.

- Steps to Reproduce:
  1. Run Code Analysis on a file whose function references missing_value; inspect its raw Pylint output and Results tree.
  2. In the same installed widget, run Code Analysis on a file with an unclosed parenthesis; compare raw output, parsed errors and visible Results categories.

- Expected Behavior:
  Code Analysis shows the E0001 syntax diagnostic in Results, or gives an equally specific visible error when Pylint does not rate the file.

- Basis for Expected Behavior:
  Code Analysis is meant to present Pylint diagnostics in Results. The installed parser recognizes E0001, and the undefined-variable control displays its parsed E0602 diagnostic.

- Actual Behavior:
  Pylint output contained E0001 and Spyder parsed it into its Error data, but the Results tree had no categories and the UI said only Analysis did not succeed (see output for more details).

- Affected Workflow and User Impact:
  A user must open the separate output log to discover the syntax error; the normal navigable Results list is empty.

- Reproducibility:
  Consistently reproducible

### BUG-025: Custom high DPI factor 99.0 is accepted and prevents the next Spyder launch

- Environment and Preconditions:
  Pinned Spyder 6.2.0a4.dev0 on Ubuntu/Xorg for the Preferences action. For the bounded next-launch comparison, use the exact fixed archive in task-Linux Xvfb with one isolated profile; Normal scaling and stored factor 1.5 are the control.

- Steps to Reproduce:
  1. On the assigned VM, open Tools > Preferences > Application > Interface, select custom high DPI scaling, enter 99.0 and Apply; decline the restart prompt.
  2. Later, launch the exact fixed Spyder archive under Xvfb with an isolated profile containing the saved 99.0 factor; observe the window and process exit.
  3. Restore Normal scaling with factor 1.5 in that local profile and launch again on the same display.

- Expected Behavior:
  Preferences rejects an unusable scale factor before saving it, so the next launch remains operable.

- Basis for Expected Behavior:
  A valid Normal/1.5 control opens the complete desktop with the same installation and display. Issue #26495 identifies 99.0 as an unusable Qt scale; the later PR #26532 limits accepted custom factors to 5.

- Actual Behavior:
  The real Preferences UI accepted and persisted 99.0. The next fixed-install Xvfb launch with that profile showed no Spyder window and exited with code 139. Restoring Normal/1.5 let Spyder open its complete Editor, Console and Variable Explorer window.

- Affected Workflow and User Impact:
  A saved display preference can prevent Spyder from opening on the next launch in the tested Linux Xvfb runtime, requiring out-of-band profile repair. Exit 139 may involve Qt or the host display stack.

- Reproducibility:
  Consistently reproducible

### BUG-026: Saving through one hard-link name detaches it and leaves the other name with old content

- Environment and Preconditions:
  Spyder 6.2.0a4.dev0, commit a6d838686a13c6eb2a1e3eabb103ce3a6f99bda5, Ubuntu 22.04.3 x86_64, Xorg, Python 3.12.11. In /home/qa/work/eng022-hardlink-probe, target.py and alias.py were regular-file hard links to inode 2098267, link count 2, both containing value = 11.

- Steps to Reproduce:
  1. Create target.py containing value = 11 and a hard link alias.py; record each path inode, link count and content.
  2. In the pinned Spyder desktop, open alias.py with Ctrl+O. Recheck the two paths before saving; the recorded no-save control still shared inode 2098267 and value = 11.
  3. Edit the alias.py buffer to value = 22 and press Ctrl+S.
  4. Record inode, link count and content through both filesystem names after the GUI Save.

- Expected Behavior:
  When using two names as references to the same file, saving an edit should retain their shared-content behavior or make the break in that relationship apparent to the user.

- Basis for Expected Behavior:
  The fixture establishes a user-created pair of names for one inode, and opening without saving preserves that relationship. This is a reasonable linked-file workflow expectation, not a claim that Spyder documents a hard-link preservation guarantee. Atomic replacement is a competing design interpretation.

- Actual Behavior:
  In the observed run, after Ctrl+S, alias.py had new inode 2098271, link count 1 and value = 22. target.py retained inode 2098267, link count 1 and value = 11. Before opening and after opening without Save, both paths shared inode 2098267 and link count 2.

- Affected Workflow and User Impact:
  The two previously linked names diverged after editing through Spyder; reading the original name returned the old code bytes. A downstream program executing stale code is a possible consequence, not an executed part of this test.

- Reproducibility:
  Consistently reproducible
