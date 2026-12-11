# Bug QA Report

## Basic Information

- Software Under Test: Pitivi
- Software Version: Pitivi 2023.03.1, pinned source commit 6029e58828066b4bc38d7ace63bf94e72f7521ab; installed launcher and application module match the selected runtime archive by SHA256.
- Shared Test Environment: Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic, x86_64, GNOME/Xorg 1920x1080. Guest system zone Asia/Hong_Kong (+08:00 observed). Command locale en_US.UTF-8; guest LANGUAGE=en_HK:en. Python GI 3.42.1, GTK 3.24.33, GStreamer base 1.20.1.

## Bug List

### BUG-001: Ctrl+N leaves an open project unchanged instead of creating a new project

- Environment and Preconditions:
  A saved Pitivi project named shortcut-control.xges was open in the editor with garden.webm imported into the Media Library. The editor window was focused on the Xorg desktop.

- Steps to Reproduce:
  1. Open a disposable project, import garden.webm from the installed test materials, and save it as shortcut-control.xges.
  2. With that saved project focused, press Ctrl+N and inspect the project title and Media Library after two seconds.

- Expected Behavior:
  A new-project workflow should replace or interrupt the current project.

- Basis for Expected Behavior:
  The installed Pitivi Shortcuts window labels Ctrl+N 'Create a new project'; the same key sequence opened an Untitled project from a fresh Select a Project window.

- Actual Behavior:
  After Ctrl+N in the saved project, the window still showed shortcut-control.xges and the same imported garden.webm, with no new-project dialog or editor transition. Ctrl+S in the same editor opened Save As, confirming keyboard input reached Pitivi. In a fresh session, Ctrl+N changed Select a Project into Untitled -- Pitivi.

- Affected Workflow and User Impact:
  The keyboard shortcut does not let an editor begin another project while the current project is open.

- Reproducibility:
  Consistently reproducible

### BUG-002: Project Settings confirmation button falls below a 640x360 display

- Environment and Preconditions:
  Pitivi 2023.03.1 ran on Ubuntu 22.04.3 with GNOME/Xorg. A disposable Untitled project was open. The Xorg display was changed from 1920x1080 to 800x450 and then 640x360.

- Steps to Reproduce:
  1. At 800x450, shift the oversized editor window until its application menu is visible, then choose Project Settings.
  2. At 640x360, move the Project Settings dialog upward with the window manager so its upper settings are visible. Inspect its bottom edge and attempt to resize it to 640x360.
  3. Restore 1920x1080 and inspect the same dialog's confirmation controls.

- Expected Behavior:
  Project Settings should fit the display or let the user reach its confirmation button while editing settings.

- Basis for Expected Behavior:
  The same dialog exposes Cancel and OK on the normal 1920x1080 display; the OK button is the visible confirmation control for changes in this workflow.

- Actual Behavior:
  The dialog remained 700x469 after the resize attempt. At 640x360, its upper settings were visible but the lower confirmation buttons were below the screen. After returning to 1920x1080, Cancel and OK appeared at the dialog bottom. No vertical scrollbar was visible in the inspected area.

- Affected Workflow and User Impact:
  At 640x360, the user cannot see or click OK while the upper settings are in view.

- Reproducibility:
  Consistently reproducible

### BUG-003: Advertised timeline zoom shortcuts leave the scale unchanged

- Environment and Preconditions:
  Pitivi 2023.03.1 on the shared Ubuntu/Xorg desktop. The garden project contained one five-second garden.webm clip. The editor and timeline were focused; the installed Shortcuts window listed Ctrl+0, Ctrl++, and Ctrl+- under Timeline Navigation.

- Steps to Reproduce:
  1. Open the garden project, focus the timeline, and note the ruler spacing and zoom slider position.
  2. At a high, nonterminal zoom level press Ctrl+0, then click the visible Fit control as a same-trial comparison.
  3. Set a nonterminal zoom level with the slider; press Ctrl+plus and Ctrl+minus in turn, noting ruler spacing after each key.

- Expected Behavior:
  Ctrl+0 fits the timeline to the window; Ctrl+plus increases scale and Ctrl+minus decreases it.

- Basis for Expected Behavior:
  Pitivi's Shortcuts window, page 2, Timeline Navigation section explicitly labels these keys as 'Adjust zoom to fit the project to the window', 'Zoom in' and 'Zoom out'. The visible Fit and slider controls change the same timeline ruler.

- Actual Behavior:
  Ctrl+0 left the high, nonterminal zoom scale unchanged in the same trial. Ctrl+plus and Ctrl+minus each left the ruler and zoom slider unchanged after one second. Clicking Fit changed the ruler from approximately 0.2-second ticks to 0.5-second ticks; moving the slider also changed the scale.

- Affected Workflow and User Impact:
  The documented keyboard commands cannot adjust the timeline view in this editor session; zooming requires the pointer controls.

- Reproducibility:
  Consistently reproducible

### BUG-004: Viewer timecode widget displays 10 hours but reads back the previous 9-hour value

- Environment and Preconditions:
  The installed Pitivi 2023.03.1 TimeWidget was instantiated with GTK3/Xorg and a 25 fps project rate. This was a real GUI component check, not a complete editor seek.

- Steps to Reproduce:
  1. Run the included component-probes.py with PYTHONPATH pointing to the installed Pitivi Python package on the shared display.
  2. Set a TimeWidget to 9 hours (32,400,000,000,000 ns) as control, then set it to 10 hours (36,000,000,000,000 ns); read its displayed text, validity, and get_widget_value().
  3. Compare with five seconds and 12 hours using the same real widget class.

- Expected Behavior:
  A displayed timecode of 10:00:00.000 remains valid and reads back as 36,000,000,000,000 ns.

- Basis for Expected Behavior:
  The viewer's timecode entry tooltip states 'Enter a timecode or frame number and press Enter to go to that position.' Its installed GTK component displays the requested 10-hour timecode, and 5-second and 9-hour values round-trip correctly.

- Actual Behavior:
  After setting 10 hours, the entry displayed 10:00:00.000 but marked itself invalid and get_widget_value() returned the prior 9-hour value, 32,400,000,000,000 ns. A 12-hour value did the same. The 5-second and 9-hour controls were valid and exact.

- Affected Workflow and User Impact:
  The viewer timecode component can show a long-project position that differs from the value read for seek. A full project seek was not run, so playback displacement is an interface implication, not an observed desktop outcome.

- Reproducibility:
  Consistently reproducible

### BUG-005: Custom 1001-denominator frame rate is changed when Project Settings widget reads it

- Environment and Preconditions:
  The installed Pitivi 2023.03.1 FractionWidget was instantiated with GTK3/Xorg. It is the widget used for the custom frame-rate field in Project Settings. This was a real GUI component check.

- Steps to Reproduce:
  1. Run the included component-probes.py against the installed Pitivi Python package on the shared display.
  2. Set FractionWidget to Gst.Fraction(2997,1001), then inspect its displayed text, validity, and get_widget_value().
  3. Compare with the standard Gst.Fraction(30000,1001) control.

- Expected Behavior:
  Reading a valid custom frame rate preserves its exact rational value, 2997/1001.

- Basis for Expected Behavior:
  Project Settings uses this control for the custom video frame-rate field. A numerical input control should preserve a valid value when displayed and read without an edit; the standard 30000/1001 control round-trips in the same widget.

- Actual Behavior:
  The widget rendered 2997/1001 as 2M and read it back as 2000/1001, while still reporting valid. The 30000/1001 control rendered 30M and returned 30000/1001.

- Affected Workflow and User Impact:
  The frame-rate field can silently substitute a different value for a non-multiple-of-1000 numerator over 1001.

- Reproducibility:
  Consistently reproducible

### BUG-006: Saving a project as a filename containing %00 raises an unhandled URI error

- Environment and Preconditions:
  Pitivi 2023.03.1 on the shared Ubuntu 22.04.3 GNOME/Xorg desktop. A saved one-clip garden project was open, and /home/qa was writable.

- Steps to Reproduce:
  1. From the editor application menu, choose Save As.
  2. In the GTK chooser Name field enter Untitled %00.xges, then click Save.
  3. Inspect the project title, target directory, and Pitivi application stderr. Repeat Save As with Untitled 00.xges in the same directory as a normal control.

- Expected Behavior:
  The project saves under the literal entered name or Pitivi displays a clear filename validation error without an uncaught exception.

- Basis for Expected Behavior:
  Save As is the editor's file-preservation command. A user-entered filename that cannot be converted into a URI must be handled as a validation failure; the same chooser saved a neighboring ordinary name successfully.

- Actual Behavior:
  After submitting Untitled %00.xges, the dialog closed, no target file appeared, and the editor remained on the previous project. Pitivi stderr recorded ValueError: embedded null byte in Gst.filename_to_uri, reached through quote_uri and project_manager.save_project. The Untitled 00.xges control saved a 4,454-byte project and changed the editor title.

- Affected Workflow and User Impact:
  The entered project name cannot be saved and no visible error explains why; the user must choose another name.

- Reproducibility:
  Consistently reproducible

### BUG-007: Invalid frame rate 1/0 silently commits 1 fps in Project Settings

- Environment and Preconditions:
  Pitivi 2023.03.1 on the shared Ubuntu 22.04.3 GNOME/Xorg desktop. A disposable project showed 25 fps and 25:1 in Project Settings before the test.

- Steps to Reproduce:
  1. Open Project Settings and replace the frame-rate text 25:1 with 1/0.
  2. Inspect the field and application stderr, click OK, then reopen Project Settings in the same project.
  3. As a control, replace 1:1 with valid 25:1, click OK, and reopen the dialog again.

- Expected Behavior:
  The zero-denominator rate is rejected or flagged without changing the original 25 fps project setting.

- Basis for Expected Behavior:
  A frame rate with denominator zero is undefined. The Project Settings dialog is the project's video frame-rate control, and the same field accepts and persists valid 25:1.

- Actual Behavior:
  After entering 1/0, no warning appeared beside the field, while Pitivi stderr logged ZeroDivisionError from FractionWidget._filter. Clicking OK and reopening the dialog showed 1 fps and 1:1 instead of the original 25 fps. The valid 25:1 control restored 25 fps on reopen.

- Affected Workflow and User Impact:
  A denominator typo can silently replace the project's frame rate with the partial 1 fps value; the user must notice and correct it before editing or rendering.

- Reproducibility:
  Consistently reproducible

### BUG-008: Invalid timecode activates the viewer callback with an earlier value

- Environment and Preconditions:
  Pitivi 2023.03.1 installed TimeWidget on Ubuntu 22.04.3 GTK3/Xorg, with 25 fps and an initial valid one-second value. This was a real GUI component check, not a complete editor seek.

- Steps to Reproduce:
  1. Run the included time-invalid-activation.py against the installed Pitivi Python package on the shared display.
  2. In separate real TimeWidget instances, enter valid 00:02.000, invalid bad, and valid 00:03.000; activate each underlying GTK entry.
  3. Compare the widget validity flag, number of activate callbacks, and value returned inside each callback.

- Expected Behavior:
  Invalid text should not activate the timecode callback; valid timecodes should activate with their entered values.

- Basis for Expected Behavior:
  The installed TextWidget contract explicitly states that activate is emitted only when input is valid. Pitivi's viewer connects this signal to its timecode seek callback.

- Actual Behavior:
  The bad entry reported valid=false yet emitted one activate callback that read the prior 1,000,000,000 ns. Both valid controls emitted one callback each with 2,000,000,000 ns and 3,000,000,000 ns respectively.

- Affected Workflow and User Impact:
  Invalid input in the viewer timecode control can dispatch a seek request to the previous value.

- Reproducibility:
  Consistently reproducible

### BUG-009: Extracted project archive still requires the original media path

- Environment and Preconditions:
  Pitivi 2023.03.1 on Ubuntu 22.04.3 GNOME/Xorg. A saved project has two five-second garden.webm clips. Its Export as Archive tar contains garden-export/garden.xges and garden-export/opt/swe-gui/materials/garden.webm. The tar is extracted to a new directory, and the original /opt/swe-gui/materials/garden.webm is temporarily unavailable.

- Steps to Reproduce:
  1. In Pitivi, choose Export as Archive for the saved garden project and save archive-case.xges_tar.
  2. Extract the archive into a new directory. Confirm that garden-export/garden.xges and the bundled garden.webm exist.
  3. Make the original garden.webm source path unavailable, then launch the installed Pitivi with the extracted garden-export/garden.xges file.
  4. Restore the original source path and open the same extracted XGES as a control.

- Expected Behavior:
  The extracted project opens using the media bundled in its archive, without asking for the original source path.

- Basis for Expected Behavior:
  The Pitivi menu describes Export as Archive as exporting the current project and all its media. A portable project archive should resolve the media it contains after extraction.

- Actual Behavior:
  The archive contained garden.webm, but the extracted XGES retained file:///opt/swe-gui/materials/garden.webm. When that original path was unavailable, Pitivi showed Locate missing file for /opt/swe-gui/materials/garden.webm. The same XGES opened with both clips when the original path was restored.

- Affected Workflow and User Impact:
  A recipient of the archive must manually locate bundled media before editing when the original machine path does not exist.

- Reproducibility:
  Consistently reproducible

### BUG-010: Title color choices are ignored and title creation bypasses Undo

- Environment and Preconditions:
  Pitivi 2023.03.1 on Ubuntu 22.04.3 GNOME/Xorg. A disposable project contains QA TITLE 031 in two title clips; the first overlays a white generated color clip. A separate fresh Untitled project was used for title creation and Undo controls.

- Steps to Reproduce:
  1. Select the title text in the Clip pane and open its foreground text color palette.
  2. Choose saturated red and click Select. Compare the foreground swatch with the title text in the viewer.
  3. Deselect the title clip, then reselect it and inspect the foreground swatch and title text.
  4. For the first title over the white color clip, choose opaque red in Pick a background color and compare its swatch with the viewer.
  5. Deselect and reselect that title, then inspect the background swatch and viewer again.
  6. In a fresh empty project, click Create a title clip and inspect the new clip and Undo button.
  7. Create a color clip as an Undo control, press Ctrl+Z, then click Create a title clip again and inspect Undo and the application log.

- Expected Behavior:
  The title text appears red in the viewer, and the selected foreground color remains red when the title is reselected. The opaque red background covers the white control clip and persists on reselection. A newly created title clip should also enter Undo history, as a created color clip does.

- Basis for Expected Behavior:
  The Clip pane presents text and background color pickers; selecting a color should apply and retain that property. In a separate fresh project, the same editor enabled Undo for a created color clip and Ctrl+Z removed it, establishing the title-creation history control.

- Actual Behavior:
  The foreground swatch changed to red, but QA TITLE 031 stayed white in the viewer. After deselecting and reselecting the title, the swatch returned to white while the title text itself remained present. In a separate first-title check, the background swatch became red while the preview stayed white over the underlying color clip; after reselection the swatch returned to transparent. In the separate title-creation trial, both title commands added a visible clip but Undo stayed disabled. The application log recorded OverflowError: 4294967295 not in range -2147483648 to 2147483647 in create_title_clip_cb/set_child_property and rollback. Ctrl+Z removed a control color clip but left the title.

- Affected Workflow and User Impact:
  Chosen title colors do not take effect or persist in the tested GUI paths; an inserted title also cannot be reversed with Undo and must be removed manually.

- Reproducibility:
  Consistently reproducible

### BUG-011: Transition properties remain selected after Undo removes the transition

- Environment and Preconditions:
  Pitivi 2023.03.1, pinned source commit 6029e58828066b4bc38d7ace63bf94e72f7521ab, on Ubuntu 22.04.3 GNOME/Xorg. A disposable project has adjacent generated title clips on one timeline layer.

- Steps to Reproduce:
  1. Drag the rightmost title left so it overlaps the preceding title and produces a transition.
  2. Click the transition area; confirm the Transition pane shows its choices and Sharp/Smooth controls.
  3. Press Ctrl+Z to undo the overlap, and compare the timeline with the properties pane.
  4. Click a surviving title clip as a control and observe the properties pane again.

- Expected Behavior:
  After Undo removes the transition, properties for that deleted transition should clear or switch to an existing timeline object.

- Basis for Expected Behavior:
  The source issue reports that the Transition properties tab remains connected after a transition is removed by Undo or separation. The editor's Clip pane changes when a surviving clip is selected, so its controls should reflect a live selection.

- Actual Behavior:
  Ctrl+Z restored the adjacent titles and removed the cyan transition region, but the Transition pane remained selected and populated with its transition choices and Sharp/Smooth controls. Selecting a surviving title then changed the pane to Clip properties.

- Affected Workflow and User Impact:
  After Undo, users see controls for a transition that no longer appears in the timeline and can mistake the current selection or edit target. No effect on exported media was established.

- Reproducibility:
  Consistently reproducible

### BUG-012: Selecting a color clip widens the editor beyond a 1280-pixel display

- Environment and Preconditions:
  Pitivi 2023.03.1, pinned commit 6029e58828066b4bc38d7ace63bf94e72f7521ab, Ubuntu 22.04.3 GNOME/Xorg, 1280x1024 display. Open an unmaximized 990-pixel-wide editor with a generated color clip and a WAV clip on the timeline.

- Steps to Reproduce:
  1. Deselect clips and set the main window to X=74, width=990.
  2. Select the generated color clip and inspect the Transformation/Color pane and main-window geometry.
  3. Deselect and restore width 990, then select the WAV clip as a pane-change control.

- Expected Behavior:
  Color clip properties should fit within the desktop, leaving the main window's right-side controls reachable.

- Basis for Expected Behavior:
  The window fits inside the 1280-pixel screen before selection and after deselect/resize. A WAV clip's Effects pane can be displayed at width 990 in the same editor, so changing clip selection need not move controls offscreen.

- Actual Behavior:
  Selecting the color clip opened Transformation/Color properties and widened the window from X=74, width=990 to X=74, width=1324. Its right edge reached X=1398, 118 pixels past the display edge. WAV selection left the width at 990.

- Affected Workflow and User Impact:
  Controls on the right edge of the editor become inaccessible until the user changes selection or resizes the window.

- Reproducibility:
  Consistently reproducible

### BUG-013: Creating a color clip fails after reopening an empty portrait project

- Environment and Preconditions:
  Pitivi 2023.03.1, pinned commit 6029e58828066b4bc38d7ace63bf94e72f7521ab, Ubuntu 22.04.3 GNOME/Xorg. Use fixtures/color-empty-600x1000.xges, a saved project with 600x720 dimensions at 24000/1001 fps (the retained fixture basename says 600x1000, but its saved XGES content is 600x720), no imported media and an empty timeline.

- Steps to Reproduce:
  1. Open the supplied XGES in Pitivi and click Create a color clip in the Clip pane.
  2. Inspect the timeline and application log.
  3. As a control, create a fresh default project and click the same Create a color clip button.

- Expected Behavior:
  The command should insert an undoable color clip into the empty timeline, as it does in a fresh project.

- Basis for Expected Behavior:
  The same installed GUI action in a fresh default project added a visible color clip and enabled Undo. The supplied 600x720, 24000/1001 fps XGES was saved by Pitivi itself and opens with its portrait viewer.

- Actual Behavior:
  With the saved portrait XGES, the timeline stayed empty and the log raised pitivi.utils.pipeline.PipelineError: Position not available from create_color_clip_cb/get_position, followed by a commit_timeline timeout. The default-project control inserted the clip.

- Affected Workflow and User Impact:
  The reopened portrait project cannot receive a generated color background through the normal Clip pane command.

- Reproducibility:
  Consistently reproducible

### BUG-014: Rendering over an existing MOV destroys it without an overwrite prompt

- Environment and Preconditions:
  Pitivi 2023.03.1, pinned commit 6029e58828066b4bc38d7ace63bf94e72f7521ab, Ubuntu 22.04.3 GNOME/Xorg. Use a disposable project with one five-second generated color clip and the YouTube MOV render preset. Prepare a valid 28-second MOV with content distinguishable from the five-second render, and copy it to a writable output path named 0066-valid-existing.mov.

- Steps to Reproduce:
  1. Open Render and enter the exact path of the existing 28-second MOV into File path.
  2. Click Render once and inspect for a confirmation before the existing file changes; wait for render completion.
  3. Render the same project and preset to a fresh unused path as a control.

- Expected Behavior:
  Pitivi asks before replacing an existing render, so the user can decline and retain the original movie.

- Basis for Expected Behavior:
  Three accepted issue descriptions independently report the same selected-path collision and explicitly request a warning. The existing target is a valid 28-second MOV; replacing that movie without consent loses user work. A fresh-path render establishes the normal export path.

- Actual Behavior:
  No overwrite confirmation appeared. Clicking Render opened the Rendering progress window and immediately truncated the existing MOV to zero bytes. On completion the path held a 5-second MOV, replacing the prior 28-second file. The fresh-path control rendered successfully.

- Affected Workflow and User Impact:
  A prior movie at the chosen path is lost without a chance to cancel the replacement.

- Reproducibility:
  Consistently reproducible

### BUG-015: An XGES project loses VP8 encoder settings in a new user profile

- Environment and Preconditions:
  Pitivi 2023.03.1 at commit 6029e58828066b4bc38d7ace63bf94e72f7521ab on the supplied Ubuntu 22.04.3/Xorg VM. Use the frozen qa-1214-vp8.xges and place its three referenced MP4 fixtures at the original guest paths under /home/qa/work, or locate them through Pitivi. The project uses WebM/VP8/Vorbis and a nondefault VP8 Target bitrate of 1000000 in the original user profile.

- Steps to Reproduce:
  1. In the original profile, open Render > Advanced > On2 VP8 Advanced and confirm Target bitrate 1000000. Save the project as qa-1214-vp8.xges and close Pitivi.
  2. Open that same XGES and media with the same installed Pitivi under a fresh HOME whose .local/share/gstreamer-1.0/presets directory is absent; inspect Render and the On2 VP8 Advanced Target bitrate.
  3. As a control, create another fresh HOME, copy only the original HOME's GStreamer presets directory into it before launching Pitivi, open the same XGES, and inspect the same render controls.

- Expected Behavior:
  The XGES project restores its chosen VP8 advanced value in a new user profile without needing an unmentioned per-user preset file.

- Basis for Expected Behavior:
  The accepted issue 'Serialize advanced encoding properties in the .xges files' explicitly says those properties should survive opening the project. A project shared as XGES plus media should preserve its render choices; copying an unrelated user preset directory is outside that project package.

- Actual Behavior:
  With the original HOME, Target bitrate remained 1000000. In a fresh HOME, project load logged missing encoder_settings presets, Render fell back to its YouTube/QuickTime profile, and VP8 Advanced showed the default 256000. In a separate fresh HOME preloaded with the original GStreamer preset directory, WebM/VP8 and 1000000 returned. The XGES refers to encoder preset IDs; the 1000000 value resides in GstVP8Enc.prs outside the XGES.

- Affected Workflow and User Impact:
  A transferred project can silently use different encoder settings and produce a different export unless the sender also transfers hidden user presets.

- Reproducibility:
  Consistently reproducible

### BUG-016: Undoing deletion of a middle effect raises a backend-error modal and leaves the editor unresponsive after Save

- Environment and Preconditions:
  Pitivi 2023.03.1 at pinned commit 6029e58828066b4bc38d7ace63bf94e72f7521ab on Ubuntu 22.04.3/Xorg. Import fixtures/1401-one_fps_numeroted_blue.mkv (SHA256 b0763f3d25bbc08fbbcbc12feb88d5f4aec05fc7950bca309a39c20bf74a0766), insert its 75-second video on Layer 0, select it, and add three enabled effects in this order: Agingtv, Radioactv, Agingtv.

- Steps to Reproduce:
  1. Delete the middle Radioactv effect, leaving two Agingtv effects, then click toolbar Undo.
  2. When 'Sorry, something didn't work right' appears, click Save. In the file chooser, save as a new XGES and then attempt to select an effect row and close the editor with Alt-F4.
  3. For a control, start a new project in a separate Pitivi process with the same media and three effects; delete the bottommost Agingtv, click Undo, and close the editor.

- Expected Behavior:
  Undo restores the effect without a backend-error modal; Save completes and returns control to a responsive editor.

- Basis for Expected Behavior:
  The complete original Pitivi issue #2650 describes this exact nonbottom-effect Undo sequence, a serious-error modal, and a subsequent deadlock. The original issue records the scenario and traces. A matched bottommost-effect Undo and normal-close control demonstrates the intended workflow on the same fixture.

- Actual Behavior:
  Undo restored Radioactv but opened the serious backend-error modal. The installed-app log reported NleComposition 'Not enough sinkpads' and three failed recovery attempts. Save opened the file chooser and wrote a 5553-byte XGES; afterward the editor still displayed Untitled, ignored an effect-row click and Alt-F4, and remained running until terminated. The bottommost-effect control restored all three effects without a modal and closed through the normal Save/Discard prompt.

- Affected Workflow and User Impact:
  An effect edit can strand the user in an unresponsive editor after trying to save; preview recovery also fails.

- Reproducibility:
  Consistently reproducible

### BUG-017: A left-edge trim can save a video clip with zero duration

- Environment and Preconditions:
  Pitivi 2023.03.1 at pinned commit 6029e58828066b4bc38d7ace63bf94e72f7521ab on Ubuntu 22.04.3/Xorg. Use fixtures/1401-one_fps_numeroted_blue.mkv, SHA256 b0763f3d25bbc08fbbcbc12feb88d5f4aec05fc7950bca309a39c20bf74a0766, a 75-second/1-fps video-only clip. Insert it into a fresh project's Layer 0 and select it.

- Steps to Reproduce:
  1. At a timeline zoom showing the full 75-second clip, drag the left trim edge toward the right edge to shorten the clip, then drag the new left edge all the way to the right edge.
  2. Save the project as XGES and inspect the URI clip's start, inpoint and duration attributes.
  3. As a control, repeat in a separate fresh project with the same source, stopping one source frame before the right edge, and inspect its saved XGES.

- Expected Behavior:
  The trim stops at a positive duration of at least one source frame; a zero-duration clip cannot be saved.

- Basis for Expected Behavior:
  The complete open issue #2582 calls zero-duration trimming a defect, and the open draft MR #463 says a clip should not be trimmable to duration zero. A one-frame trim of the identical input shows a valid adjacent boundary.

- Actual Behavior:
  The target GUI left a line-width clip and saved an XGES clip with start=75,000,000,000 ns, inpoint=75,000,000,000 ns and duration=0. The matched one-frame control saved start=74,000,000,000 ns, inpoint=74,000,000,000 ns and duration=1,000,000,000 ns.

- Affected Workflow and User Impact:
  A routine edge trim can leave and save a clip with no playable frame rather than stopping at the last valid frame.

- Reproducibility:
  Consistently reproducible

### BUG-018: Accepting zero project frame rate aborts Pitivi with a videorate assertion

- Environment and Preconditions:
  Pitivi 2023.03.1 at the fixed source pin on Ubuntu 22.04.3/Xorg. First use a disposable project with garden.webm on the timeline; repeat in a fresh empty Untitled project with default 1920x1080 and 30 fps. No source files are modified.

- Steps to Reproduce:
  1. Open Project Settings and replace the frame-rate field with 0. Observe the immediate 0 fps display and absence of a validation warning.
  2. Click OK and inspect whether the editor survives; capture the process log and desktop.
  3. Repeat in a fresh empty project changing only the frame-rate field from valid 30:1 to 0. For a control in that same process, 30000:1001 was accepted and reopened as 30M before the zero-rate trial.

- Expected Behavior:
  A zero-frame-per-second project rate is rejected before it reaches the preview pipeline, and the editor remains open with its prior positive rate.

- Basis for Expected Behavior:
  A frame rate of zero cannot define the duration of one frame. The same Project Settings field accepts a positive 30000:1001 rate, while Pitivi's own videorate backend requires a valid output buffer duration.

- Actual Behavior:
  The field displayed 0 fps without a warning. Clicking OK caused the Pitivi window and process to disappear; the application log ended in gst_video_rate_push_buffer's GST_BUFFER_DURATION_IS_VALID assertion and 'Aborted'. A fresh empty project with only the frame-rate edit produced the same abort.

- Affected Workflow and User Impact:
  A typo in Project Settings immediately terminates the editing session and discards unsaved work.

- Reproducibility:
  Consistently reproducible

### BUG-019: Decimal 29.97 fps input raises an unhandled numerator-range error on OK

- Environment and Preconditions:
  Pitivi 2023.03.1 at the fixed source pin on Ubuntu 22.04.3/Xorg. A fresh empty Untitled project has default 1920x1080, 30 fps and Project Settings open.

- Steps to Reproduce:
  1. Replace the frame-rate text 30:1 with 29.97 and observe the field and its companion fps label.
  2. Click OK and inspect whether the dialog closes and the project rate changes; capture application stderr.
  3. In the same dialog, replace 29.97 with 30000:1001, click OK, then reopen Project Settings to verify that a nearby standard fractional rate is accepted.

- Expected Behavior:
  The accepted decimal rate is stored as a bounded rational value, or the field rejects it with an actionable warning before confirmation.

- Basis for Expected Behavior:
  The installed FractionWidget's expression explicitly accepts decimal digits; the GUI displayed 29.97 fps with no warning. Project Settings accepts the nearby standard fractional rate 30000:1001 and reopens it as 30M.

- Actual Behavior:
  The field displayed 29.97 fps without a warning, but clicking OK left the Project Settings dialog open and logged ValueError: numerator 1054475631502295 is out of bound [-2147483647, 2147483647] from project.set_video_properties. The installed FractionWidget parsed decimal 29.97 to the binary-float rational 1054475631502295/35184372088832. Replacing it with 30000:1001 closed the dialog and reopened as 30M.

- Affected Workflow and User Impact:
  A user entering a supported-looking decimal frame rate cannot apply project settings and receives no explanation in the dialog.

- Reproducibility:
  Consistently reproducible

### BUG-020: Pasting a grouped split clip raises Group selection and timeline overflow exceptions

- Environment and Preconditions:
  Pitivi 2023.03.1 at fixed pin 6029e58828066b4bc38d7ace63bf94e72f7521ab on Ubuntu 22.04.3/Xorg. In a fresh Untitled project, import garden.webm, insert it on Layer 0, split it at 00:02.000, and select both resulting clips.

- Steps to Reproduce:
  1. Press Ctrl+G to group the two split clips; press Ctrl+C with the group selected.
  2. Seek to the end of the five-second source and press Ctrl+V; capture the desktop and Pitivi stderr.
  3. In a fresh ungrouped control project, select only the first split clip, press Ctrl+C, seek near the end, and press Ctrl+V. Observe the playhead advance to 00:07.000.

- Expected Behavior:
  Pasting the grouped clips should place a copy on the timeline without raising an exception or corrupting timeline positions.

- Basis for Expected Behavior:
  The editor exposes Group, Copy and Paste commands for timeline clips. The same fixed build successfully pasted one ungrouped two-second clip and advanced the playhead to 00:07.000.

- Actual Behavior:
  The grouped paste logged 43 AttributeError: 'Group' object has no attribute 'selected' and 42 timeline-position OverflowError entries. The paste callback failed in selection.select(pasted_group.children). The screenshot after paste showed the editor at 00:05.000 without the successful control's playhead advance.

- Affected Workflow and User Impact:
  Copying and pasting an edited group raises application exceptions and interrupts the expected timeline editing workflow.

- Reproducibility:
  Consistently reproducible
