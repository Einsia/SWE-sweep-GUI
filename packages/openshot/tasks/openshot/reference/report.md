# Bug QA Report

## Basic Information

- Software Under Test: OpenShot
- Software Version: 4.0.1 (commit 40a2058a9b8173438af6802643d3cd48b594b31f)
- Shared Test Environment: Ubuntu 22.04.3 LTS x86_64, Xorg/GNOME, fixed OpenShot 4.0.1 runtime. The observations below use this pinned build. Per-report test level and inputs are stated below.

## Bug List

### BUG-001: Recording track selector retains deleted tracks until the panel is reopened

- Environment and Preconditions:
  A new five-track untitled project in the fixed Ubuntu/Xorg desktop. OpenShot 4.0.1 is started with a fresh user profile. The Recording panel is visible; Track 4 is chosen before deletion. The probe drives the real OpenShot GUI components and model; it does not perform an audio recording.

- Steps to Reproduce:
  1. Launch the fixed OpenShot 4.0.1 runtime as the ordinary qa user in a fresh profile and open the Recording dock (the exact GUI component driver is supplied with the evidence).
  2. In the real Recording dock QComboBox, select Track 4. Using OpenShot MainWindow.actionRemoveTrack_trigger on the actual selected Track 4 and Track 5 objects, delete both tracks while leaving the dock open.
  3. Let the Qt event loop run for 3.5 seconds. Read the remaining Track objects and the visible recording-track choices and selected value; capture the screen.
  4. Hide and reopen the Recording dock, then inspect the same choices as a normal refresh control.

- Expected Behavior:
  After deleting Tracks 4 and 5, the recording-track selector should contain only the remaining Tracks 1–3 (plus No Track) and should not keep the deleted Track 4 selected.

- Basis for Expected Behavior:
  The Recording panel labels this control “Choose the top recording track.” The actual project timeline and Track model have only Tracks 1–3 after deletion; a destination selector for recording must refer to a track that still exists. Reopening the same panel supplies a built-in normal control: it lists only Tracks 1–3 and selects Track 3.

- Actual Behavior:
  At 04:40:16 UTC, 3.5 seconds after deletion, Track.filter() returned only Tracks 1–3 but the still-open Recording combobox continued to list Tracks 5 and 4 and kept Track 4 selected. The screenshot shows three timeline tracks beside a selector displaying Track 4. Hiding and reopening the panel immediately removed the two stale entries and selected Track 3. No audio recording destination or output was tested.

- Affected Workflow and User Impact:
  A user editing tracks while the Recording panel remains open is offered deleted recording destinations and sees a selected track that no longer exists. The test demonstrates incorrect choice state; it does not establish where a subsequent recording would be placed.

- Reproducibility:
  Consistently reproducible

### BUG-002: 29.97 fps EDL export maps source frame 29 to frame 28

- Environment and Preconditions:
  The fixed OpenShot 4.0.1 runtime uses the bundled 29.97 fps project profile (30000/1001). A generated two-second, 320×240 H.264 MP4 has an ffprobe-confirmed 30000/1001 frame rate. The actual OpenShot project model contains one clip on Track 5. The exact driver and exported files are provided as evidence; the save-dialog filename was supplied programmatically.

- Steps to Reproduce:
  1. Generate the supplied 320×240 H.264 MP4 fixture at 30000/1001 fps for two seconds; its ffprobe average frame rate is 30000/1001.
  2. In the fixed OpenShot GUI component, choose the built-in “HD 720p 29.97 fps” profile. Add the actual media reader and one clip to Track 5. Set its source start to 29×1001/30000 = 0.9676333333 s and end to 1.5 s.
  3. Run OpenShot’s real Export EDL action (the driver supplies the save-dialog path) and inspect the saved Track 5 .edl file.
  4. As controls in the same runtime, export source start 28×1001/30000 under the 29.97 fps profile and source start 29/30 under the 30 fps profile.

- Expected Behavior:
  Source frame 29 at 0.9676333333 s should be written as source timecode 00:00:00:29, distinct from adjacent source frame 28. At the first second, drop-frame numbering retains frame number 29.

- Basis for Expected Behavior:
  The exporter identifies the project as 30000/1001 fps and writes “FCM: DROP FRAME” in the EDL header. Frame 29 is 29×1001/30000 seconds from the start. Standard 29.97 drop-frame timecode skips numbers 00 and 01 only at most minute boundaries, not frame 29 in the opening second. The same exporter’s 30 fps control writes source frame 29 as :29.

- Actual Behavior:
  The 29.97 fps EDL writes source frame 29 as 00:00:00:28. Its frame 28 control also writes 00:00:00:28, so adjacent distinct source frames collide. The 30 fps frame 29 control writes 00:00:00:29. All three saved EDLs were produced by the actual fixed OpenShot exporter; the project fps was checked before each export.

- Affected Workflow and User Impact:
  A 29.97 fps project exported for EDL interchange contains an ambiguous source in point at this boundary. This test establishes incorrect saved EDL content; it does not measure how a downstream EDL importer interprets it.

- Reproducibility:
  Consistently reproducible

- Additional Observation:
  Additional observed surface, 2026-11-20T11:07:00Z: in the actual fixed-pin TimecodeLineEdit component configured to 30000/1001 fps, format_frame(29) and format_frame(30) both returned 00:00:00,28. With the same component at 30/1 fps they returned 00:00:00,28 and 00:00:00,29. These are component-method observations, not a verified desktop ruler/clip workflow. The widget and EDL exporter share the formatting helper, so this observation supports the fractional-rate formatting failure described here.

### BUG-003: Editing a fade transition End in Properties leaves its final Brightness keyframe at the old duration

- Environment and Preconditions:
  A fresh OpenShot 4.0.1 project at 30 fps. Two built-in static fade.svg mask transitions start at 0 s and 3 s on different tracks; each initially has a 10 s End and a final Brightness keyframe at frame 301 with value −1. The provided driver uses OpenShot’s actual Qt Properties cell and timeline component; it does not create overlapping video clips or render the visual transition.

- Steps to Reproduce:
  1. Launch the fixed OpenShot 4.0.1 runtime with a fresh profile and default HD 720p 30 fps project.
  2. Through the real OpenShot timeline component, add two identical built-in fade.svg mask transitions (10 s default duration) on different tracks. Before editing, each Brightness curve has keyframes at frames 1 (+1) and 301 (−1).
  3. Select the first transition in OpenShot’s Properties model and edit its End cell from 10.000 to 0.500 seconds. Inspect the real saved Transition model and its Brightness points.
  4. For the control transition, use the real timeline resize update path to set End to 0.5 seconds, then inspect the same points.

- Expected Behavior:
  Editing End to 0.5 s should move the transition’s final Brightness −1 keyframe to the new last frame, frame 16 in OpenShot’s one-based 30 fps keyframe coordinates. The equivalent timeline resize control does exactly this.

- Basis for Expected Behavior:
  The Properties panel exposes End as the transition’s end time and Brightness as its fade curve. The actual OpenShot timeline resize path moves the final Brightness point from frame 301 to frame 16 when End becomes 0.5 s. A fade’s ending state must coincide with its new End to preserve the same transition across a shorter duration.

- Actual Behavior:
  The Properties End cell accepted 0.500 and the saved transition End became 0.5 s, but the Brightness −1 keyframe stayed at frame 301. The otherwise identical timeline-resized transition had End 0.5 s and its −1 keyframe at frame 16. The target action reached the real fixed-runtime property model and saved transition data.

- Affected Workflow and User Impact:
  Precision editing a built-in fade transition through Properties leaves its fade curve outside the shortened transition duration. The stored transition cannot reach its specified −1 ending keyframe within 0.5 s. This run demonstrates the model-state mismatch.

- Reproducibility:
  Consistently reproducible

### BUG-004: EDL export fails when an accepted track name contains a slash

- Environment and Preconditions:
  OpenShot 4.0.1 on the fixed 30 fps desktop project, with one real MP4 clip on Track 5 and a writable EDL output directory. The actual Rename Track action accepts Voice/Over. The save-dialog return is supplied programmatically; all other work runs through OpenShot’s real project model and EDL exporter.

- Steps to Reproduce:
  1. Launch the fixed OpenShot 4.0.1 runtime with a fresh profile and add the supplied two-second MP4 as one Track 5 clip in a new project.
  2. Use the actual Rename Track action to name Track 5 “Voiceover”; export an EDL into an existing writable folder, supplying the save-dialog path through the driver. Confirm that a Track 5 EDL is created.
  3. Use the same Rename Track action to change that track name to “Voice/Over”. The action accepts and saves that exact label.
  4. Run the actual Export EDL action again with a different valid save-dialog basename in the same existing folder; inspect the exporter result and files.

- Expected Behavior:
  An accepted track label containing “/” should not invalidate EDL export. The exporter should create a file for the track in the selected output directory or reject the name before accepting it, with a clear message.

- Basis for Expected Behavior:
  OpenShot’s Rename Track action accepts and saves the text Voice/Over without a validation error. Export EDL is an application command for the same project; an ordinary track label is metadata, while the user chooses an existing output directory in the save dialog. The Voiceover control exports successfully to that folder.

- Actual Behavior:
  The control label Voiceover produced export-normal-control-Voiceover.edl. With the accepted Voice/Over label, the actual exporter raised FileNotFoundError while trying to open export-slash-label-Voice/Over.edl; no EDL was produced for that case. The slash was interpreted as a directory separator. The driver caught the exception to preserve evidence; this does not claim the desktop process itself crashed.

- Affected Workflow and User Impact:
  Users who name an editing track with a slash cannot export that project’s track as EDL to an otherwise valid folder. The observed result is missing EDL output and a real FileNotFoundError, independent of media decoding or timecode.

- Reproducibility:
  Consistently reproducible

### BUG-005: Standard 3 title editor remaps lines after Line 1 is blank

- Environment and Preconditions:
  OpenShot 4.0.1 (commit 40a2058a9b8173438af6802643d3cd48b594b31f) on Ubuntu 22.04.3/Xorg, using the built-in Standard 3 SVG title in a fresh profile. This component test uses the real TitleEditor; the nonblank three-line title is the normal control.

- Steps to Reproduce:
  1. Open the real Standard 3 title editor and set Line 1 to an empty string, Line 2 to “Second”, and Line 3 to “Third”.
  2. Save the SVG title, reopen that saved title in the same editor, and inspect the available line fields.
  3. Set the last visible line field to “Third Edited”, save, and parse the saved SVG tspans.
  4. Repeat with Line 1 set to “First” as a control; the three fields and the third-line edit remain correctly aligned.

- Expected Behavior:
  The editor should preserve three distinct Standard 3 line slots when Line 1 is empty. Reopening should expose Line 2 and Line 3 as their corresponding fields, and changing the last field should update only the third SVG text line.

- Basis for Expected Behavior:
  The Standard 3 template contains three separate text tspans named Line 1, Line 2, and Line 3. The issue source #5864 explicitly reports that a blank first line must not move the Line 3 update into Line 2 or lose the Line 2 update; the nonblank control demonstrates the intended independent mapping.

- Actual Behavior:
  After saving with an empty first line, reopening exposed only two fields with values [“Second”, “Third”]. Editing the last field to “Third Edited” produced SVG tspans [“”, “Third Edited”, “Third”]: the second tspan changed while the third tspan stayed “Third”. With “First” in Line 1, reopening exposed all three fields and the third tspan changed correctly.

- Affected Workflow and User Impact:
  Users creating a title with an intentionally blank first line cannot reliably edit the remaining title lines. A later edit is written to the wrong visual line, so saved titles can silently display stale or misplaced text.

- Reproducibility:
  Consistently reproducible

### BUG-006: EDL export silently loses a populated track when two tracks share a name

- Environment and Preconditions:
  OpenShot 4.0.1 on Ubuntu 22.04.3/Xorg at the fixed source commit, a 30 fps project, two populated tracks, and one real MP4 fixture. The upper and lower clips have distinct names and different source start times. This component test uses real track rename actions, the project model, and the installed EDL exporter; the save-dialog path is supplied programmatically.

- Steps to Reproduce:
  1. Put “Upper distinct clip” (source 0.0–0.5 s) on Track 5 and “Lower distinct clip” (source 0.5–1.0 s) on Track 4.
  2. Rename the two tracks Upper and Lower through OpenShot’s Rename Track action. Export EDL to a writable directory and inspect the produced files: one file for each track is the normal control.
  3. Rename both tracks Shared through the same action; OpenShot accepts both names and shows both track labels as Shared.
  4. Export EDL to a new basename in the same directory. Count the output files and inspect their FROM CLIP NAME lines and source timecodes.

- Expected Behavior:
  Both populated tracks should be preserved in the EDL export. If names collide, the exporter should disambiguate the two output filenames or warn before replacing one track’s file.

- Basis for Expected Behavior:
  The installed EDL exporter documents and implements one output EDL per track. The distinct-label control creates two separate EDLs containing the upper and lower clips, and OpenShot’s Rename Track action accepts the identical Shared labels on both tracks.

- Actual Behavior:
  The unique-label control created unique-control-Upper.edl and unique-control-Lower.edl, with the corresponding distinct clip in each. After both labels became Shared, export returned without an exception but produced only duplicate-label-Shared.edl. That file contained “Lower distinct clip” and source 00:00:00:15–00:00:01:00; there was no output containing “Upper distinct clip”. The later track silently replaced the earlier track’s file.

- Affected Workflow and User Impact:
  A user can export a two-track project with duplicate display names and receive a valid-looking single EDL that omits one populated track. Downstream interchange loses that track’s edits without a warning.

- Reproducibility:
  Reproduced

### BUG-007: Changing audio sample rate resets a manual export End Frame

- Environment and Preconditions:
  OpenShot 4.0.1 at the fixed source commit on Ubuntu 22.04.3/Xorg, in a 30 fps project with a two-second MP4 clip. Open Export Video > Advanced and leave End at Last Clip unchecked. This component test uses the real export dialog and project model; no video was rendered.

- Steps to Reproduce:
  1. Add the two-second fixture-2997.mp4 to Track 5 and open Export Video > Advanced. The initial End Frame is 60.
  2. Uncheck End at Last Clip and enter 15 in End Frame.
  3. Switch to Simple and back to Advanced. Confirm End Frame remains 15; this is the tab-switch control.
  4. In Advanced > Audio Settings, change the sample rate from 48000 to 44100, then inspect End Frame without starting export.

- Expected Behavior:
  The manually entered End Frame remains 15 while an independent audio sample-rate setting changes.

- Basis for Expected Behavior:
  Advanced Options exposes End Frame as an editable export boundary and End at Last Clip as a separate checkbox. With the checkbox off, changing the audio sample rate should not replace the chosen video end boundary. Upstream issue #3338 also describes the intended 1000-frame range surviving changes to other export settings.

- Actual Behavior:
  The tab-switch control retained End Frame 15. Changing sample rate to 44100 immediately changed End Frame from 15 to 9000, the full project-length limit, while End at Last Clip remained unchecked. The pre-change and post-change dialog screenshots show 15 and 9000 respectively.

- Affected Workflow and User Impact:
  An editor selecting a short export segment can unknowingly lose that range while adjusting audio settings. The dialog then offers a full-project export rather than the requested segment; no export was executed in this check.

- Reproducibility:
  Consistently reproducible

### BUG-008: MP4 export fails when a basename ends in mp4 without a dot

- Environment and Preconditions:
  OpenShot 4.0.1 from fixed commit 40a2058a9b8173438af6802643d3cd48b594b31f on Ubuntu 22.04.3/Xorg, with libopenshot 1.0.1. A generated one-second 320×240 red H.264 MP4 is a real clip on Track 5 in an HD 720p 30 fps project. The real Export Video dialog renders frames 1–12 in MP4 format to a writable folder. This test uses the actual export dialog, encoder and saved output.

- Steps to Reproduce:
  1. Import the supplied source-red.mp4 into a fresh project, add it to Track 5, and open Export Video > Advanced. Choose MP4, uncheck End at Last Clip, and set End Frame to 12.
  2. Set File Name to normal-output and export to the supplied writable folder. Confirm normal-output.mp4 is created and ffprobe recognizes a 0.4-second MP4; this is the normal control.
  3. Repeat with File Name clipmp4 (no dot before the final mp4 text) and the same range and format. Inspect the error dialog, export log and output folder.
  4. As a supporting suffix-control variant, repeat with File Name upper.MP4 and inspect the created filename.

- Expected Behavior:
  A File Name without a dot extension should be exported as clipmp4.mp4, just as normal-output becomes normal-output.mp4. An already supplied .MP4 extension should be recognized as the chosen MP4 format without appending a second .mp4.

- Basis for Expected Behavior:
  Export Video selects MP4 as the output format and accepts a base File Name separately. The same dialog automatically appends .mp4 to the normal-output control and writes a valid MP4. The user-entered clipmp4 is only a basename because it has no dot separator; upper.MP4 already has the format extension in a valid case variant.

- Actual Behavior:
  The normal control produced playable normal-output.mp4 (0.4 s, 3,353 bytes). For clipmp4, the log recorded an extensionless export path, FFmpeg could not determine an output format, and OpenShot displayed “Could not allocate memory for AVFormatContext” with no video file created. The screenshot shows the error for clipmp4. The upper.MP4 variant exported a valid file named upper.MP4.mp4 (also 3,353 bytes).

- Affected Workflow and User Impact:
  A user naming an MP4 export with a basename that happens to end in the letters mp4 cannot export; OpenShot reports a misleading memory error. An uppercase extension yields an unexpected double extension. The suffix-handling failures are independent of the manual End Frame reset.

- Reproducibility:
  Consistently reproducible

### BUG-009: Jump to End lands on the penultimate frame of a 60-frame clip

- Environment and Preconditions:
  OpenShot 4.0.1 at fixed commit 40a2058a9b8173438af6802643d3cd48b594b31f on the Ubuntu/Xorg desktop. A 60-frame, 30 fps numbered FFV1 video is one unsliced clip from timeline zero in an HD 720p 30 fps project.

- Steps to Reproduce:
  1. Import the supplied numbered source and place the whole clip at timeline zero.
  2. Seek directly to 00:00:01,28 and then 00:00:01,29; confirm that numbered source frames 58 and 59 appear distinctly.
  3. Click the rightmost end-navigation control, including once while already at frame 59, and inspect the timecode and preview.

- Expected Behavior:
  End navigation should land on the last displayed clip frame, source frame 59 at 00:00:01,29.

- Basis for Expected Behavior:
  The same editor can directly seek to and show source frame 59. The rightmost transport icon denotes navigation to the end, so it should not move backward to an earlier visible frame.

- Actual Behavior:
  Direct seek showed frame 59 at 00:00:01,29, but the end control moved the playhead to 00:00:01,28 and showed frame 58. It also landed there from an earlier position.

- Affected Workflow and User Impact:
  A user navigating to the final frame for inspection or frame-precise editing is placed one frame early. This test covers the desktop end control.

- Reproducibility:
  Consistently reproducible

### BUG-010: Ordinary save retains a broken media path after a moved project is relinked

- Environment and Preconditions:
  The fixed OpenShot 4.0.1 desktop has a saved OSP with one generated FFV1 video referenced by a relative path. The project is moved to a sibling directory without its media; the original media remains available for relinking.

- Steps to Reproduce:
  1. Open the moved OSP and select the directory containing the real media in Locate Missing Files; verify its clip renders.
  2. Use ordinary Save (Ctrl+S), exit, and reopen that OSP in a fresh OpenShot process with a separate HOME.
  3. Inspect the saved File and Clip reader paths and compare with a Save As copy made after the same relink.

- Expected Behavior:
  A saved, successfully relinked project should reopen with its media, using a path valid from the new OSP location.

- Basis for Expected Behavior:
  Locate Missing Files accepts the existing media and restores the clip preview. Save As from the same relinked state reopened normally, showing that the media and decoder were usable.

- Actual Behavior:
  After ordinary Save, both File and Clip reader paths remained./unique0278.mkv, invalid relative to the moved OSP. A fresh process reopened it with Locate Missing Files again; the Save As control reopened without that prompt.

- Affected Workflow and User Impact:
  Relinking appears successful during the session but an ordinary save does not persist the recovery, so the moved project loses its media again on the next open. Immediate post-relink rendering worked; the failure is save persistence.

- Reproducibility:
  Consistently reproducible

### BUG-011: Moved image sequence reopens black without a missing-media recovery prompt

- Environment and Preconditions:
  A fixed-pin desktop project contains a three-frame numbered SVG image sequence on the timeline. The sequence directory can be moved while its saved OSP remains in place.

- Steps to Reproduce:
  1. Save the sequence project and confirm its title frame is visible in the timeline preview.
  2. Move only the sequence directory away from the path stored in the project, then reopen the OSP.
  3. Observe the missing-file workflow and preview; restore the original directory path as a reversal control. A separate missing single-image project supplies a prompt control.

- Expected Behavior:
  OpenShot should detect that the image-sequence media is missing and offer recovery, or otherwise retain a visible warning rather than silently showing a black clip.

- Basis for Expected Behavior:
  The same fixed application opens Locate Missing Files for a missing ordinary image. Restoring the sequence folder brings back the expected title frame, confirming the source path caused the black preview.

- Actual Behavior:
  Reopening with the sequence folder moved showed the sequence in Project Files but no missing-file recovery prompt and a black timeline preview. Restoring the original folder restored the title frame.

- Affected Workflow and User Impact:
  A relocated sequence can appear to remain in a project while its timeline content is blank and the normal relink entry point is absent. No manual recovery path was tested.

- Reproducibility:
  Consistently reproducible

### BUG-012: Timeline title thumbnail stays stale after title text is edited

- Environment and Preconditions:
  A Bar 3 title clip reading TEST is on the fixed-pin OpenShot desktop timeline in a saved project.

- Steps to Reproduce:
  1. Edit the title text from TEST to AFTER in the actual Title editor and save it.
  2. Compare the saved SVG, Project Files thumbnail and main video preview with the timeline clip thumbnail.
  3. Wait ten seconds, seek one frame, save and reopen the project, then inspect the timeline thumbnail again.

- Expected Behavior:
  The timeline thumbnail should update to the edited title text, consistent with the current source and video preview.

- Basis for Expected Behavior:
  The saved title SVG, Project Files thumbnail and main preview all show AFTER. The timeline thumbnail represents that same clip and should not continue identifying its old content.

- Actual Behavior:
  The timeline clip thumbnail still showed TEST immediately, after ten seconds and a seek, and after reopening the saved OSP; the main preview showed AFTER throughout.

- Affected Workflow and User Impact:
  A title editor cannot rely on the timeline thumbnail to identify current title content.

- Reproducibility:
  Consistently reproducible

### BUG-013: Reset Speed leaves a clip shortened after applying 2X speed

- Environment and Preconditions:
  A fresh unsplit two-second numbered video clip is on the fixed OpenShot 4.0.1 desktop timeline.

- Steps to Reproduce:
  1. Record the untouched clip duration of 2.000 seconds and its time curve.
  2. Use the clip context menu Time > Speed Up > Forward > 2X, then verify the saved duration becomes 1.001 seconds.
  3. Use Time > Reset Speed and inspect the GUI duration and saved time curve; use Undo as a control.

- Expected Behavior:
  Reset Speed should restore the clip's ordinary two-second duration and nonaccelerated time mapping.

- Basis for Expected Behavior:
  The command is labeled Reset Speed. Undo in the same project restores the original 2.000-second duration, providing a control for the clip's original timing.

- Actual Behavior:
  After 2X, the clip was 1.001 seconds with a two-point time curve. Reset Speed left the same 1.001-second duration and curve in the GUI and saved OSP; Undo restored 2.000 seconds.

- Affected Workflow and User Impact:
  A user trying to undo a speed adjustment with Reset Speed still has a shortened clip and must use another recovery action.

- Reproducibility:
  Consistently reproducible

### BUG-014: Opening a missing Recent Project gives no visible error

- Environment and Preconditions:
  A valid project has been opened in the fixed OpenShot desktop and appears in File > Recent Projects. Its OSP is then temporarily moved away, while another recent project remains valid.

- Steps to Reproduce:
  1. Open Recent-Missing.osp normally so that it appears in Recent Projects, then move that OSP file aside outside the editor.
  2. Click its Recent Projects entry and inspect the editor, dialogs, status and application log.
  3. Reopen the menu; restore the file and open another valid recent project as a normal control.

- Expected Behavior:
  Selecting a recent project whose file is unavailable should tell the user that it cannot be opened.

- Basis for Expected Behavior:
  Recent Projects is a File menu command to load a saved project. The application log detects File not found, so the failure is known to the program; a visible failure message is needed to distinguish a missing file from an ignored click.

- Actual Behavior:
  The click left the existing editor unchanged with no visible dialog or status message. The log recorded File not found at the missing OSP path, and the entry disappeared from the next Recent Projects menu. The valid recent control loaded normally.

- Affected Workflow and User Impact:
  Users selecting a moved or deleted recent project receive no visible explanation for why nothing opened. The editor was not restarted in this test.

- Reproducibility:
  Consistently reproducible

### BUG-015: The 29.97 fps timecode editor rejects the valid frame-29 label

- Environment and Preconditions:
  OpenShot 4.0.1 at fixed commit 40a2058a9b8173438af6802643d3cd48b594b31f on the Ubuntu 22.04.3/Xorg runtime with Qt 5.15.3. The saved command imports the actual TimecodeLineEdit class into a PyQt5 QApplication and invokes its public component methods. The target context uses fps_num=30000 and fps_den=1001; the control uses 30 and 1. This is an executed GUI-component API check, not a manual timeline interaction. The component is included in the delivered fixed runtime archive. PyQt5 is installed by the existing software/install.sh from Ubuntu packages; a working desktop display and completed installation are prerequisites, as detailed in package_prerequisites.

- Steps to Reproduce:
  1. Use the delivered software/install.sh on Ubuntu 22.04 x86_64 to provision the fixed OpenShot runtime and PyQt5 dependencies. Run the probe as the desktop user in a working Xorg session with DISPLAY and XAUTHORITY set. The TimecodeLineEdit component is already in the delivered fixed archive; no third-party plugin, alternative build or media fixture is required.
  2. Execute this exact inline probe in that installed desktop environment:

env PYTHONPATH=/opt/swe-gui/app/openshot_qt:/opt/swe-gui/app/lib/python3.10/dist-packages LD_LIBRARY_PATH=/opt/swe-gui/app/lib OPENSHOT_QT_API=pyqt5 /usr/bin/python3 -c 'from PyQt5.QtWidgets import QApplication; from windows.views.timeline_backend.qwidget.timecode import TimecodeLineEdit; app=QApplication([]); w=TimecodeLineEdit(); [(w.set_context(n,d,29), print(n,d,w.format_frame(29),w.format_frame(30),w.parse_text("00:00:00,29"))) for n,d in [(30000,1001),(30,1)]]'
  3. Read the final value on each output row: the 30000/1001 row returns None for parse_text("00:00:00,29"), while the 30/1 control row returns 30. Both rows come from the same actual QApplication and TimecodeLineEdit instance.

- Expected Behavior:
  The valid first-second frame-29 timecode should be accepted at 30000/1001 fps and map to one-based frame 30, just as the 30 fps control does. Fractional 29.97 fps does not remove frame number 29 from the opening second.

- Basis for Expected Behavior:
  At 30000/1001 fps, zero-based frame 29 occurs at 29*1001/30000 seconds, before one second; a first-second frame-29 label is therefore meaningful. Drop-frame numbering does not skip frame 29 in the opening second. The actual same-component 30/1 control parses the input as one-based frame 30. This input acceptance contract does not require an upstream acknowledgement or a hypothesized desktop seek failure.

- Actual Behavior:
  The recorded actual component returns null/None for parse_text("00:00:00,29") at 30000/1001 fps, whereas it returns 30 at 30/1 fps. The raw command output and downloaded JSON agree.

- Affected Workflow and User Impact:
  The timecode editor component cannot represent this valid fractional-rate input as an accepted frame through its parsing interface. A caller receives no frame for that label.

- Reproducibility:
  Consistently reproducible
