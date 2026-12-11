# Bug QA Report

## Basic Information

- Software Under Test: CQ-editor
- Software Version: 0.8.dev0 (commit 06648c3f17a1ea74af3f757a5d4a62bbfd0ebb6b)
- Shared Test Environment: Ubuntu 22.04.3 x86_64, GNOME/Xorg, CQ-editor desktop on the fixed selected build.

## Bug List

### BUG-001: Undo reverses only one line of a block indent

- Environment and Preconditions:
  Pinned CQ-editor 0.8.dev0 in the ordinary-user Xorg desktop; a disposable script opened in its editor.

- Steps to Reproduce:
  1. Open a four-line script containing a = 1, b = 2, c = 3 and print(a + b + c).
  2. Select the four lines, press Tab once, then press Ctrl+Z once.

- Expected Behavior:
  One undo reverses the single block-indent command.

- Basis for Expected Behavior:
  A single block-indent command should be reversed by one Undo command; the saved Tab state establishes all four lines changed together.

- Actual Behavior:
  After one Tab indented four lines, one Ctrl+Z removed indentation only from the fourth line; the first three stayed indented. Control: The saved file after Tab had four indented lines, establishing the one-command starting state.

- Affected Workflow and User Impact:
  After one Undo, the first three lines remain indented, so the user must correct the block further to restore the original script.

- Reproducibility:
  Consistently reproducible

### BUG-002: STEP export of a shown Workplane list raises ValueError

- Environment and Preconditions:
  Pinned CQ-editor GUI on Xorg with the cited model rendered and the Objects/Tools UI available.

- Steps to Reproduce:
  1. Render items = [box(1,1,1), box(2,2,2)] using show_object(items, name="items").
  2. Select items in Objects, choose Tools > Export as STEP and enter list.step.
  3. Compare with a selected pair of separately shown boxes exported through the same menu.
  4. Also run the separately recorded variant: Render the three-box Assembly fixture and select its assy Objects entry.; Choose Tools > Export as STEP and enter assembly.step.; Export a separately shown selected box through the same menu as control.

- Expected Behavior:
  STEP export writes the geometry from each list element.

- Basis for Expected Behavior:
  Export as STEP is expected to write the geometry represented by the selected displayed object; the separately shown pair is a working export control.

- Actual Behavior:
  The Log Viewer reported ValueError: Invalid type <class 'list'> from cq_utils.to_compound; list.step was not created. Control: A selected pair of separately shown boxes exported a nonempty STEP file through the same Tools menu. Variant: The Log Viewer reported ValueError: Invalid type <class 'list'> from cq_utils.to_compound; assembly.step was not created. Control: The Assembly rendered visibly before export, and a separately shown selected-box control wrote a nonempty STEP file.

- Affected Workflow and User Impact:
  The list object can be inspected but cannot be exported to STEP through this action. The variant also failed the same STEP export workflow.

- Reproducibility:
  Consistently reproducible

### BUG-003: Loft, cut and fillet render terminates CQ-editor

- Environment and Preconditions:
  Pinned CQ-editor 0.8.dev0 on Ubuntu 22.04.3/Xorg; source-derived disposable fixture opened in the real editor.

- Steps to Reproduce:
  1. Render a one-box control in the same editor process.
  2. Open the supplied loft/cut/fillet fixture and press F5 while monitoring the editor window and PID.
  3. Also run the separately recorded variant: Render a one-box control in the same editor process.; Open the supplied box-shell-fillet fixture and press F5 while monitoring the editor window and PID.

- Expected Behavior:
  The shape renders or a modeling exception is handled without process death.

- Basis for Expected Behavior:
  A modeling failure should leave the editor available for correction, even when the geometry cannot complete.

- Actual Behavior:
  After F5 on the exact loft/cut/fillet fixture, the CQ-editor window and PID 12515 disappeared. The captured local kernel log is empty, so the signal and library involved are unknown. Control: A box rendered under PID 12515 immediately before the target, and the driver relaunched CQ-editor afterwards. Variant: After F5 on the exact box shell then fillet fixture, the CQ-editor window and PID 20600 disappeared. The captured local kernel log is empty, so the signal and library involved are unknown. Control: A box rendered under PID 20600 immediately before the target, and the driver relaunched CQ-editor afterwards.

- Affected Workflow and User Impact:
  The editor closed during the loft/fillet workflow, losing the active GUI session. The second geometry also terminated the editor.

- Reproducibility:
  Consistently reproducible

### BUG-004: Debug mode cannot import a local helper that Run mode loads

- Environment and Preconditions:
  Pinned CQ-editor 0.8.dev0 on Ubuntu 22.04.3/x86_64 Xorg; place top_plate.py beside the main script and compare Run with Debug. The helper check was observed on 2026-11-18 and the relative-STEP variant on 2026-11-19. They remain one provisional report group; shared root cause is unproven.

- Steps to Reproduce:
  1. Place top_plate.py beside main.py; top_plate.py returns a 4 x 2 x 1 CadQuery box and main.py imports create_plate.
  2. Open main.py in CQ-editor and render with F5.
  3. Use Ctrl+F5 Debug and Ctrl+F12 Continue on that unchanged file.
  4. Variant: place a valid part.step beside main.py, load it with cq.importers.importStep("./part.step"), compare F5 Run with Ctrl+F5 Debug and Ctrl+F12 Continue.

- Expected Behavior:
  Both modes import the local helper and display the plate.

- Basis for Expected Behavior:
  Both modes execute the same main.py with its adjacent helper file; Run mode establishes that the helper and model are valid.

- Actual Behavior:
  Run displayed the named plate box. Debug/Continue removed it and showed ModuleNotFoundError: No module named top_plate in Current traceback. Control: The identical main.py and adjacent top_plate.py rendered a visible 4 x 2 x 1 plate in Run mode immediately before Debug. Variant: the same adjacent STEP box appeared in Run, but Debug/Continue removed its Objects entry and showed ValueError: STEP File could not be loaded.

- Affected Workflow and User Impact:
  A locally imported model cannot be inspected in Debug mode although Run mode works. The relative STEP variant also cannot be debugged.

- Reproducibility:
  Consistently reproducible

### BUG-005: Repeated wrapper show calls replace the first model

- Environment and Preconditions:
  Pinned CQ-editor 0.8.dev0 on Ubuntu 22.04.3/Xorg; working F5 render and disposable local Python fixture.

- Steps to Reproduce:
  1. Render box1 = box(10,10,10) and box2 = box(5,5,5) translated by 20 on X with direct top-level show_object calls as control.
  2. Define show(obj) as a wrapper calling show_object(obj), then call show(box1) and show(box2) and render.

- Expected Behavior:
  Both boxes appear as separate Objects entries and in the viewport.

- Basis for Expected Behavior:
  Two calls displaying two distinct box values should leave both models available; the direct-call control does.

- Actual Behavior:
  Only one CQ models child named obj and one large box remained after show(box1), show(box2). Control: The same two box values displayed as separate box1 and box2 entries and geometry with direct top-level show_object calls.

- Affected Workflow and User Impact:
  The second wrapper call replaced the first model; the first part cannot be inspected alongside the second.

- Reproducibility:
  Consistently reproducible

### BUG-006: Return in Find replaces a search match with a newline

- Environment and Preconditions:
  Pinned CQ-editor 0.8.dev0 in the ordinary-user Xorg desktop; a disposable script opened in its editor.

- Steps to Reproduce:
  1. Open a script containing key=1 followed by print(key).
  2. Open Ctrl+F, search for key and press Return once.
  3. Inspect the editor and saved file bytes against the initial text.

- Expected Behavior:
  The document remains key=1 and the search advances to the next match.

- Basis for Expected Behavior:
  Find navigation should advance the match without editing source text.

- Actual Behavior:
  Pressing Return in Ctrl+F changed the saved file from key=1\nprint(key) to key=1\nprint(\n); the find bar showed 2 of 2. Control: The before image and original fixture contain intact print(key).

- Affected Workflow and User Impact:
  Find navigation inserts a newline into print(key) in the saved script; the user must repair that line before the source is intact again.

- Reproducibility:
  Consistently reproducible

### BUG-007: Save silently overwrites a newer external edit

- Environment and Preconditions:
  In the pinned CQ-editor desktop, open external_default.py containing a valid 2 x 2 x 2 box script and # ORIGINAL. Automatic reload and preview remains at its default unchecked setting. A second editor replaces the on-disk file with an otherwise identical script containing # EXTERNAL_external_default; the CQ-editor buffer still displays ORIGINAL.

- Steps to Reproduce:
  1. Open external_default.py in the CQ-editor GUI with Ctrl+O.
  2. Replace the file on disk with a version containing # EXTERNAL_external_default and confirm its SHA-256 is d1f00a518c46f954f9b1b6146a03a3afbeea3a5d5e108f17e60c65cbc1fd22e9.
  3. With the stale buffer still open, invoke Save with Ctrl+S and inspect the file and any conflict dialog.

- Expected Behavior:
  Save warns that the disk file changed and lets the user preserve or choose between the two versions before replacing the external edit.

- Basis for Expected Behavior:
  The File > Save action commits editor contents; the CQ-editor change request for this workflow describes a File changed on disk dialog with Save my version, Reload from disk, Save a copy and Cancel. A newer saved disk version must not be silently destroyed.

- Actual Behavior:
  In the observed run, Save produced no conflict window and changed the file from the 91-byte EXTERNAL version (SHA-256 d1f00a5...) to the stale 74-byte ORIGINAL version (SHA-256 b052520...). A no-external-change control retained its 74-byte file unchanged.

- Affected Workflow and User Impact:
  The externally saved edit was lost from the active file without a warning; the observed disk bytes were replaced by stale CQ-editor contents.

- Reproducibility:
  Consistently reproducible

### BUG-008: Automatic reload discards unsaved local code after an external edit

- Environment and Preconditions:
  CQ-editor 0.8.dev0 at commit 06648c3f17a1ea74af3f757a5d4a62bbfd0ebb6b on Ubuntu 22.04.3/Xorg. Enable File > Automatic reload and preview. Open target2.py with the valid box script containing # ORIGINAL; type a new # LOCAL_UNSAVED line in the editor without saving.

- Steps to Reproduce:
  1. Open target2.py in the real CQ-editor desktop and enable File > Automatic reload and preview.
  2. Append # LOCAL_UNSAVED in the CQ-editor buffer without saving; confirm the title has * and the disk file still contains # ORIGINAL.
  3. From an external writer, atomically replace target2.py with an otherwise identical script containing # EXTERNAL_SAVED; wait about 1.7 seconds for the watcher.
  4. Inspect the editor, then use Ctrl+N. Compare a control in which an unsaved local line is followed by Ctrl+N without any external file change.

- Expected Behavior:
  Automatic reload preserves the unsaved local edit or presents a conflict choice before replacing it. New should warn about an unsaved document until the user explicitly resolves it.

- Basis for Expected Behavior:
  The upstream saved change titled "Prevent autoreload from discarding unsaved code" (commit 8fc58f94031a8371b0949e44767f337241d0a958) states the intended preservation rule. In the fixed build, Ctrl+N on an unsaved control document displays "Current document is not saved - do you want to continue?".

- Actual Behavior:
  In the observed run, the editor changed from # ORIGINAL plus # LOCAL_UNSAVED to # EXTERNAL_SAVED, the title lost its * marker, and the disk retained only the external version. Ctrl+N then opened a blank document without any unsaved-document warning. In the no-external-change control, Ctrl+N displayed the confirmation dialog.

- Affected Workflow and User Impact:
  The locally typed, unsaved code line disappeared from the editor and was never present on disk; opening a new document offered no chance to recover it.

- Reproducibility:
  Consistently reproducible

### BUG-009: XZ-placed sketch renders with the unplaced orientation

- Environment and Preconditions:
  The actual Sketch().circle(10) fixture was placed with Workplane("XZ").placeSketch(s1).val() in the pinned CQ-editor GUI.

- Steps to Reproduce:
  1. Render Sketch().circle(10) directly with show_object(s1).
  2. Place the same sketch using Workplane("XZ").placeSketch(s1).val(), show that result and press F5.

- Expected Behavior:
  The sketch appears in the XZ placement shown by cadquery.fig/vis.

- Basis for Expected Behavior:
  Workplane("XZ") requests a sketch in the XZ plane; the unplaced control distinguishes the original screen-facing orientation.

- Actual Behavior:
  The placed res object appeared as the same flat screen-facing disk as the unplaced s1 control, despite the XZ placement requested in the fixture. Control: The unplaced s1 rendered as a flat screen-facing disk; both cases created their respective Objects entries.

- Affected Workflow and User Impact:
  A viewer inspecting a placed sketch sees an orientation inconsistent with its requested XZ workplane.

- Reproducibility:
  Consistently reproducible

### BUG-010: Automatic reload stops tracking a file after an external delete and recreate save

- Environment and Preconditions:
  CQ-editor 0.8.dev0 at commit 06648c3f17a1ea74af3f757a5d4a62bbfd0ebb6b on Ubuntu 22.04.3/Xorg. Enable File > Automatic reload and preview. Use two disposable scripts with the same three-line box fixture and distinct comment markers.

- Steps to Reproduce:
  1. Open control.py containing # MARKER-BASE; externally write # MARKER-DIRECT to the same file and wait about 1.5 seconds. Confirm the editor updates without reopening it.
  2. Open target.py containing # MARKER-BASE. Externally remove target.py, wait 0.7 seconds, and recreate it at the same path with # MARKER-RECREATED. Wait about 1.8 seconds.
  3. Externally overwrite the recreated target.py with # MARKER-LATER at the same path. Wait about 1.7 seconds and compare the editor text with the file on disk.

- Expected Behavior:
  With automatic reload enabled, the editor should show the latest on-disk source after both external saves.

- Basis for Expected Behavior:
  The File menu calls the feature “Automatic reload and preview”; issue #280 reports that Vim writes sometimes stop triggering it. The direct-write control confirms that this session reloads an ordinary external change.

- Actual Behavior:
  The control changed from MARKER-BASE to MARKER-DIRECT in the editor. The recreated target file contained MARKER-RECREATED, and a subsequent same-path write contained MARKER-LATER, but the editor still displayed MARKER-BASE after both waits. The target disk SHA-256 changed from 14ae0445… to 58d4c27a… between those observations.

- Affected Workflow and User Impact:
  An external editor that briefly removes and recreates a file can leave CQ-editor showing stale source and preview, including after later writes to that file.

- Reproducibility:
  Consistently reproducible

### BUG-011: Bare-name autocomplete overwrites the first token of the script

- Environment and Preconditions:
  CQ-editor 0.8.dev0 at commit 06648c3f17a1ea74af3f757a5d4a62bbfd0ebb6b on Ubuntu 22.04.3/Xorg. Use the included three-line target.py and control.py fixtures in the normal code editor.

- Steps to Reproduce:
  1. Open target.py containing FIRST_MARKER = 123, import os, and im on separate lines. Click line 3, press Ctrl+End, and confirm the caret follows im.
  2. Press Alt+/ for Auto-Complete and Return to accept its first import suggestion. Press Ctrl+S.
  3. Open control.py with the same first two lines and os.pa on line 3. Click line 3, press Ctrl+End, Alt+/, Return, then Ctrl+S. Compare both saved files.

- Expected Behavior:
  Accepting the suggestion for im should change only line 3, preserving FIRST_MARKER = 123 on line 1.

- Basis for Expected Behavior:
  Issue #599 identifies the no-period completion path. A completion action should edit the token at the caret; the dotted control shows the same shortcut can preserve the unrelated first line.

- Actual Behavior:
  The target file saved as import = 123 / import os / im: the first-line token was replaced and the caret token was left unchanged. In the dotted control, os.pa became os.pardir and FIRST_MARKER = 123 remained intact.

- Affected Workflow and User Impact:
  The editor silently damages unrelated source text near the start of the document, and Ctrl+S persists that damage.

- Reproducibility:
  Consistently reproducible

### BUG-012: Rendering an empty object list raises an uncaught IndexError

- Environment and Preconditions:
  CQ-editor 0.8.dev0 at commit 06648c3f17a1ea74af3f757a5d4a62bbfd0ebb6b on Ubuntu 22.04.3/Xorg. Open the included control.py and target.py in the normal desktop editor.

- Steps to Reproduce:
  1. Open control.py and press F5; confirm that its one-element Workplane list renders a box.
  2. Open target.py, whose items variable is an empty list passed to show_object(items, name="empty"), and press F5.
  3. Inspect Log Viewer and the viewport.

- Expected Behavior:
  An empty result should show no model or a specific input diagnostic, without an uncaught internal indexing exception.

- Basis for Expected Behavior:
  Issue #600 identifies the empty-list to_compound boundary. The installed conversion path supports lists, and the one-element control establishes the ordinary display path.

- Actual Behavior:
  The viewport became empty and Log Viewer showed Uncaught exception followed by IndexError: list index out of range in the make_AIS/to_compound path. The one-element control rendered normally.

- Affected Workflow and User Impact:
  A script that legitimately produces an empty intermediate list cannot render cleanly and exposes an internal exception instead of a useful empty-result state.

- Reproducibility:
  Consistently reproducible

### BUG-013: Shaded shell displays inner edges through its filled front face

- Environment and Preconditions:
  CQ-editor 0.8.dev0 at commit 06648c3f17a1ea74af3f757a5d4a62bbfd0ebb6b on Ubuntu 22.04.3/Xorg. Open the included plain.py and shell.py fixtures in the normal desktop viewer.

- Steps to Reproduce:
  1. Open plain.py, press F5, then Shift+F10 (Shaded), Shift+F5 (Front), and Shift+F1 (Fit); inspect the filled face.
  2. Open shell.py and repeat F5, Shaded, Front and Fit; inspect the filled face.
  3. Press Shift+F9 (Wireframe) on the shell as a visibility control.

- Expected Behavior:
  In Shaded view, the opaque outer shell face hides internal edges; Wireframe may reveal them.

- Basis for Expected Behavior:
  The exact fixture selects no box faces before shell(0.1). In the frozen CadQuery build, cq.py passes an empty face list and occ_impl/shapes.py explicitly constructs a watertight solid from its outer and inner shells. The saved shaded isometric, Front/Fit and wireframe screenshots show a filled outer face and the smaller inner edge set. See hidden-shell-geometry-review.md in this task for the source lines.

- Actual Behavior:
  The fixed-build desktop shows a dark smaller rectangular loop within the filled yellow shell face in Front/Fit Shaded mode. The plain box has only its outer boundary, and Wireframe exposes the shell's inner edges as a distinct set.

- Affected Workflow and User Impact:
  The model viewer makes internal construction edges look like visible surface boundaries during shaded inspection.

- Reproducibility:
  Consistently reproducible

### BUG-014: Clear current removes every displayed model when nothing is selected

- Environment and Preconditions:
  CQ-editor 0.8.dev0 at commit 06648c3f17a1ea74af3f757a5d4a62bbfd0ebb6b, Ubuntu 22.04.3/Xorg; use the included test fixture in the fixed desktop.

- Steps to Reproduce:
  1. Open clear_current_three.py and press F5; confirm left, center and right appear in Objects.
  2. Deselect all model rows, then click Clear current (the second trash icon).
  3. Rerun, select center only and click Clear current as a control.

- Expected Behavior:
  With no selected object, Clear current should remove none or remain unavailable; when center is selected, it should remove center only.

- Basis for Expected Behavior:
  The toolbar presents separate Clear current and Clear all commands. The selected-center control establishes the command's single-selection meaning.

- Actual Behavior:
  With no row selected, Clear current removed all three CQ model rows and solids. With center selected, the command removed center only, leaving left and right. Control: The selected-row control removed only the selected center box. Clear all is a distinct neighboring command.

- Affected Workflow and User Impact:
  An accidental click after deselecting models removes all displayed objects, interrupting model comparison and requiring a rerender.

- Reproducibility:
  Consistently reproducible

### BUG-015: A breakpoint from one script remains active in a different script

- Environment and Preconditions:
  CQ-editor 0.8.dev0 at commit 06648c3f17a1ea74af3f757a5d4a62bbfd0ebb6b, Ubuntu 22.04.3/Xorg; use the included test fixture in the fixed desktop.

- Steps to Reproduce:
  1. Open breakpoint_file_a.py and set a breakpoint on its line 2.
  2. Open breakpoint_file_b.py in the same CQ-editor window and press Ctrl+F5 to Debug.
  3. Compare a fresh CQ-editor process opened directly on file B without setting a breakpoint.

- Expected Behavior:
  Opening a different script should not silently transfer file A's breakpoint to file B; fresh B should run without a breakpoint.

- Basis for Expected Behavior:
  Breakpoints identify source locations by document and line; the two scripts have different file paths and print distinct markers. The fresh-process B control runs without pausing.

- Actual Behavior:
  The red line-2 breakpoint persisted after opening B, and Debug paused on B line 2 before its print. The fresh B process had no breakpoint and executed its print normally. Control: The fresh B process printed ENG035_BREAKPOINT_B without a line-2 pause. The saved A and B scripts contain distinct marker values.

- Affected Workflow and User Impact:
  Debugging a second script stops on an unrelated inherited line, disrupting the intended debugging flow.

- Reproducibility:
  Consistently reproducible

### BUG-016: Console-added large model leaves axis helpers at their short scale

- Environment and Preconditions:
  CQ-editor 0.8.dev0 at commit 06648c3f17a1ea74af3f757a5d4a62bbfd0ebb6b, Ubuntu 22.04.3/Xorg; use the included test fixture in the fixed desktop.

- Steps to Reproduce:
  1. In a fresh editor session, open console_axis_large.py and press F5; inspect the axis helpers across the 1000-unit box.
  2. In a fresh session, enter from cadquery import Workplane; show_object(Workplane('XY').box(1000,1000,1000), name='console_box') in the interactive console.
  3. Compare helper lengths against the same-sized visible box.

- Expected Behavior:
  The axis helpers should rescale for the displayed model regardless of whether it is added from the editor or interactive console.

- Basis for Expected Behavior:
  The fixed editor path rescales helpers after displaying objects, and the paired editor render shows helpers spanning the box. The console command displays the same geometry through a public CQ-editor interaction.

- Actual Behavior:
  The editor render showed X/Y/Z helper lines extending across the large box and viewport. The console show_object command displayed the same size box but the helper lines remained short near the origin inside it. Control: Both paths displayed the box; the observed difference is the helper rescale after the display path, not box size or failed console execution.

- Affected Workflow and User Impact:
  Console users get tiny origin-only helper lines inside a large model, making axis orientation harder to read during interactive modeling.

- Reproducibility:
  Consistently reproducible
