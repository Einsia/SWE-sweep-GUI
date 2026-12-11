# Pencil2D Bug QA Report

## Basic Information

- Software Under Test: Pencil2D
- Software Version: fixed commit 408563a37068daf7f1b4c6a9291daef039be8cb5
- Shared Test Environment: Ubuntu 22.04.3 LTS, x86_64, GNOME/Xorg 1920x1080, Qt 5.15.3.
- Fixture Availability: The named observation files are not included in this package. Cases requiring the original issue audio, saved project, or longer tone need those exact inputs for full replay.

## Bug List

### BUG-001: Undo leaves a polyline completed with Enter on the canvas

- Environment and Preconditions:
  A fresh bitmap frame was open in the pinned desktop build. Polyline was selected with Closed Path enabled. The frame had no earlier drawing.

- Steps to Reproduce:
  1. Click three canvas points at approximately (750,450), (850,520), and (950,450) with Polyline.
  2. Press Enter to complete the visible path.
  3. Press Ctrl+Z, then switch to Pencil to refresh the view.
  4. For a control on a fresh bitmap, draw a Polyline and finish with a double-click; press Ctrl+Z.

- Expected Behavior:
  Undo should remove the path completed with Enter, as it removes the double-click-completed path.

- Basis for Expected Behavior:
  Edit > Undo and Ctrl+Z are the editor’s Undo action. The same tool’s double-click completion is undoable in the control, and issue #1859 describes the two completion routes.

- Actual Behavior:
  The Enter-completed triangular path remained visible after Ctrl+Z and after switching to Pencil. The double-click-completed control path disappeared after Ctrl+Z.

- Affected Workflow and User Impact:
  An artist cannot remove the Enter-completed path with the normal Undo shortcut in this workflow.

- Reproducibility:
  Consistently reproducible

### BUG-002: Vector Eraser removes an untouched Brush stroke instead of the stroke under the cursor

- Environment and Preconditions:
  A new vector layer in the pinned desktop build contained two separate horizontal black Brush strokes. Brush and Eraser width were displayed as 24.00.

- Steps to Reproduce:
  1. Draw one vector Brush stroke from approximately (700,400) to (900,400).
  2. Draw a second separate stroke from approximately (700,550) to (900,550).
  3. Select Eraser and drag from approximately (750,400) to (850,400), over the upper stroke only.

- Expected Behavior:
  The Eraser should affect the upper stroke under its path and leave the lower stroke intact.

- Basis for Expected Behavior:
  The Eraser is a spatial editing tool; the lower stroke is separated from the cursor path by 150 screen pixels. Issue #1974 reports the same two-stroke vector workflow.

- Actual Behavior:
  The lower stroke disappeared after the upper-stroke erase pass, while the upper stroke remained visible.

- Affected Workflow and User Impact:
  Erasing one vector stroke can remove a different untouched part of the artwork.

- Reproducibility:
  Consistently reproducible

### BUG-003: Clear Frame deletes artwork on a hidden bitmap layer without warning

- Environment and Preconditions:
  A fresh bitmap layer in the pinned desktop build contained a horizontal Pencil line. The layer visibility dot in the timeline was available.

- Steps to Reproduce:
  1. Draw a line from approximately (750,450) to (950,450) on the bitmap layer.
  2. Click the layer visibility dot to hide and then unhide it; confirm that the line returns.
  3. Hide the layer again, choose Edit > Clear Frame, and unhide the layer.

- Expected Behavior:
  Clear Frame should be blocked on the hidden layer with a warning, preserving the line.

- Basis for Expected Behavior:
  Direct drawing on hidden layers is guarded by a warning in the editor; issue #1942 identifies Clear Frame as an unguarded modifying action. The successful hide/unhide control establishes that visibility alone preserves pixels.

- Actual Behavior:
  Edit > Clear Frame was enabled while the layer was hidden and executed without a warning. When the layer was unhidden, the line was gone; it had returned after the earlier hide/unhide control.

- Affected Workflow and User Impact:
  Hidden artwork can be erased without the artist seeing the destructive edit or receiving a warning.

- Reproducibility:
  Consistently reproducible

### BUG-004: Zoom while drawing a Polyline leaves the rest of the canvas at its old scale

- Environment and Preconditions:
  A fresh bitmap frame in the pinned desktop build contained two separate horizontal Pencil marks. A two-point Polyline remained pending; Closed Path was enabled.

- Steps to Reproduce:
  1. Draw horizontal Pencil marks around screen coordinates (700,400) to (900,400) and (700,600) to (900,600).
  2. Select Polyline; click (800,470) and (950,520), leaving it pending.
  3. Move the pointer to (1080,650) and scroll the mouse wheel up once. Observe the 146.8% zoom indicator and the canvas.
  4. Move the pointer to (1100,700); then press Escape and switch to Pencil to force a full redraw.

- Expected Behavior:
  Wheel zoom should immediately redraw the canvas boundaries and both existing marks at the new scale.

- Basis for Expected Behavior:
  The zoom indicator changes to 146.8%, and the same marks and canvas do redraw at that scale after a tool switch. Issue #1837 describes full-canvas actions as needing a full redraw.

- Actual Behavior:
  The zoom indicator changed from 100% to 146.8%, but both marks and the white canvas boundary remained at the old screen positions. Pointer movement updated the pending Polyline locally. After Escape and switching to Pencil, the canvas enlarged and both marks moved to their correct zoomed positions.

- Affected Workflow and User Impact:
  An artist who zooms during a Polyline sees stale artwork and boundaries, making placement against the existing drawing unreliable until a later redraw.

- Reproducibility:
  Consistently reproducible

### BUG-005: Imported sound plays silently despite non-silent audio in the saved project

- Environment and Preconditions:
  The pinned Linux desktop build was running at 16 fps with a visible Sound Layer. The exact issue #2019 attachments piano plinks.mp3 (1.176 s) and sound test.mp3 (4.176 s) were available. The system output used PulseAudio auto_null and its monitor.

- Steps to Reproduce:
  1. In a fresh project, add and select a Sound Layer. Use File > Import > Sound to choose the attached sound test.mp3.
  2. Start playback from frame 1 and capture the PulseAudio sink monitor while the playhead crosses the sound strip to frame 67.
  3. Save the project as sound-test-imported.pclx; inspect the embedded sound WAV and verify it decodes to nonzero PCM.
  4. Repeat the import/playback with the attached piano plinks.mp3. For a normal control, import and play issue-1894-tone.wav through the same Pencil2D desktop and monitor.

- Expected Behavior:
  A non-silent imported sound should generate audible output while its timeline strip plays.

- Basis for Expected Behavior:
  Issue #2019 expressly expects its sound to play with the animation. The saved project embeds 4.176 seconds of non-silent PCM; the same source converted to WAV produces 347,466 nonzero monitor samples through paplay. A separate tone WAV can produce nonzero samples through Pencil2D on the same sink.

- Actual Behavior:
  Playback advanced across sound test.mp3 to frame 67, yet a six-second monitor capture was all zero. After reimport into a fresh project, both its first and second playbacks remained all zero. The shorter piano plinks.mp3 and same-source WAV conversions were also silent in their tested runs. The saved project embeds non-silent PCM. A separate tone WAV produced 98,055 nonzero application monitor samples in one control and 251,752 on a second play of a longer tone. A normal long-tone control also showed variable output on its first playback.


- Affected Workflow and User Impact:
  An artist can see and save imported audio yet hear no sound during animation preview.

- Reproducibility:
  Consistently reproducible

### BUG-006: Pen stroke appears away from the cursor after arrow keys nudge a selection

- Environment and Preconditions:
  On a fresh bitmap frame in the pinned desktop build, a horizontal Pencil line is enclosed by a rectangular selection. The Pen tool is then selected, and keyboard focus is returned to the main document window.

- Steps to Reproduce:
  1. Draw a Pencil line from about (760,450) to (860,450), then use Select to enclose it from (720,410) to (900,490).
  2. Choose Pen. Return keyboard focus to the main document window, for example by clicking its title bar, and press Right 50 times. Confirm that the selection preview moves about 50 pixels right.
  3. Draw a vertical Pen stroke from (850,420) to (850,480), inside the shifted selection, and compare the visible stroke with the mouse cursor.
  4. On an otherwise equivalent fresh selection, omit the Right key presses and draw the same stroke as a control. Deselect the shifted selection and compare the displayed stroke location again.

- Expected Behavior:
  The Pen stroke should track the cursor at x850 during drawing. Moving a selection preview should not shift the drawing tool’s apparent stroke away from the mouse.

- Basis for Expected Behavior:
  The same Pen stroke without arrow-key movement renders at x850 under the cursor. Issue #1838 describes a conflict between arrow-transformed selections and subsequent Pen strokes in release builds.

- Actual Behavior:
  After the selection preview moved right about 50 pixels, the Pen stroke drawn with the mouse at x850 appeared around x900. The no-arrow control appeared at x850. Dismissing the selection returned the variant stroke to x850, exposing the preview/final mismatch.

- Affected Workflow and User Impact:
  The artist sees a Pen stroke away from the cursor while editing selected artwork and cannot reliably judge its placement until the selection is dismissed.

- Reproducibility:
  Consistently reproducible

### BUG-007: Moving a selection onto a new blank keyframe loses the transformed artwork

- Environment and Preconditions:
  Pinned desktop build; a black line exists on bitmap frame 1. Timeline > When drawing on an empty frame is set to Create a new (blank) key-frame. Frame 5 has no keyframe and shows the earlier artwork through onion skin.

- Steps to Reproduce:
  1. On frame 1, draw a black line roughly from (760,450) to (860,450). Confirm the blank-keyframe Timeline preference.
  2. Click frame 5 on the timeline ruler. Select the displayed line with a rectangle approximately (720,410)–(900,490).
  3. Choose Move, drag the selected line about 100 pixels right and press Enter. Save the project as a .pclx file.
  4. Inspect frame 5 and the saved project. For a control, select Duplicate the previous key-frame and repeat the selection and Move on an empty frame 3 in the same project.

- Expected Behavior:
  Frame 5 should become a new keyframe containing the moved line and no other copied artwork; frame 1 should keep the original line.

- Basis for Expected Behavior:
  Issue #1277 and its sole maintainer comment explicitly say blank-keyframe mode must apply the transformation from the previous frame to a new frame, then clear everything outside the transformed selection. The duplicate-mode control confirms that the Move and selection are effective.

- Actual Behavior:
  Frame 5 gained a keyframe marker but the moved line disappeared on Enter. Its saved .pclx references frame 5 yet contains no frame-5 PNG; the only visible grey line is frame-1 onion skin. The duplicate-mode control saved a nonempty moved-line PNG on frame 3, while frame 1 stayed unchanged.

- Affected Workflow and User Impact:
  The committed Move operation can discard the visible selection contents when artists create blank keyframes, leaving a blank frame in place of the intended moved drawing.

- Reproducibility:
  Consistently reproducible

### BUG-008: Camera-grey tiles flash on an isolated bitmap canvas while drawing

- Environment and Preconditions:
  Fresh pinned desktop project at 100% view. The default camera rectangle is smaller than the visible scribble area; the camera layer itself is visible under All layers. A bitmap layer is selected.

- Steps to Reproduce:
  1. With View > Layer Visibility > All layers, confirm that the camera rectangle is visible and its outer area is grey.
  2. Choose View > Layer Visibility > Current layer only while the bitmap layer remains selected; confirm that the canvas is white and the camera border is hidden.
  3. Draw a Pencil stroke near the outer left drawing area, roughly from (125,555) to (225,565), and hold the mouse button. Inspect the nearby background before releasing.
  4. Release the mouse button and inspect the same region. Repeat a held stroke nearer (745,655)–(845,665) to observe another tile location.

- Expected Behavior:
  The isolated white bitmap canvas should stay white around the stroke throughout drawing; hiding the camera layer should not paint camera-grey background blocks over it.

- Basis for Expected Behavior:
  The same canvas pixels are white before each stroke and after release. The final maintainer comment on issue #2016 specifically describes camera-background tiles appearing during a stroke after switching from All layers to Current layer only.

- Actual Behavior:
  During the left held stroke, a rectangle around x99–344/y494–574 turned RGB (175,175,175), then returned to white on release. A second held stroke produced a grey rectangle near x474–595/y604–662 that also disappeared after release. The black strokes persisted.

- Affected Workflow and User Impact:
  An artist drawing with a single bitmap layer visible sees temporary grey blocks cover the white work area, making the live canvas view unreliable.

- Reproducibility:
  Consistently reproducible

### BUG-009: A stroke started on frame 2 is saved onto frame 1 when switching frames before mouse release

- Environment and Preconditions:
  Pinned Linux desktop build, fresh bitmap project, Pencil at Width 4.00. Frame 1 has a short line at screen y350; F7 adds an empty frame 2. Turn off previous-frame onion skin with O so its canvas is visibly blank.

- Steps to Reproduce:
  1. On frame 1, draw a horizontal Pencil line from about (770,350) to (950,350). Press F7 to create and select a blank frame 2, then turn off previous-frame onion skin with O.
  2. On frame 2, press and hold the left mouse button at (770,500), then move to (850,500) without releasing it.
  3. While still holding the button, press the default Previous Frame shortcut comma. Move to (950,500) and release the button on frame 1.
  4. Inspect frame 1, then press period to inspect frame 2. For a control, draw a separate ordinary stroke at y650 entirely on frame 2 and return to frame 1.
  5. Save as a PCLX project and inspect the two referenced bitmap frames.

- Expected Behavior:
  The stroke begun on frame 2 should remain on its origin frame when navigation occurs during drawing; frame 1's earlier artwork should not gain that stroke.

- Basis for Expected Behavior:
  Issue #1332 explicitly describes this held-stroke frame-switch expectation. The blank frame-2 view and later ordinary frame-2 control show the editor can keep strokes on their selected frame when the stroke does not cross navigation.

- Actual Behavior:
  After the held-stroke release, frame 1 showed a new line at y500 alongside its original y350 line, while frame 2 was blank. The later y650 control stayed only on frame 2. In the application-saved PCLX, main.xml maps two stroke-row clusters to frame 1 and only the control stroke to frame 2.

- Affected Workflow and User Impact:
  Artists who navigate frames while drawing can silently modify an earlier keyframe and lose the stroke from its intended frame.

- Reproducibility:
  Consistently reproducible

### BUG-010: Clear Frame retains a previously saved bitmap stroke after overwriting the project

- Environment and Preconditions:
  Pinned Linux desktop build, fresh bitmap document. A black Pencil line is present on frame 1. Save the project once before clearing; this initial save is essential to the observed failure.

- Steps to Reproduce:
  1. Draw a short black Pencil line on the bitmap layer of a new project.
  2. Save the project as a PCLX file, then choose Edit > Clear Frame.
  3. Save again to overwrite the same PCLX file.
  4. Quit Pencil2D, start the same build, discard any unrelated recovery prompt, and open the overwritten PCLX; inspect frame 1.
  5. For a prerequisite control, repeat in a fresh document but clear before the first save.

- Expected Behavior:
  After Clear Frame and resave, frame 1 should be empty in both the current view and the reopened project.

- Basis for Expected Behavior:
  Issue #939 describes this exact save, clear, overwrite and reopen workflow. The no-first-save control clears the same kind of bitmap line successfully, and Clear Frame is the application command for removing that frame's artwork.

- Actual Behavior:
  The line remained visible immediately after Clear Frame and after reopening. The overwritten PCLX files retain a 183x3 bitmap PNG with the same 549 nontransparent pixels as the pre-clear line; the image origin changes from (-256,-64) to (30,3), shifting its visible position. The no-first-save control reopened empty with no bitmap PNG. After quitting and launching a new Pencil2D process with the second overwritten file, the same residual line appeared in the target project after an unrelated recovery prompt was discarded.

- Affected Workflow and User Impact:
  Clearing and resaving an existing project can silently preserve and shift supposedly removed bitmap artwork.

- Reproducibility:
  Consistently reproducible

### BUG-011: Rapid Alt tap leaves Eyedropper selected and the next Pen drag draws nothing

- Environment and Preconditions:
  Pinned Linux desktop build, fresh bitmap project, Pen selected. A black line is available on the canvas as a color sample target.

- Steps to Reproduce:
  1. Select Pen and draw a short base line. For a normal control, hold Alt, click the line to sample it, release Alt, and draw another line; confirm it appears.
  2. In a fresh document with a base Pen line, rapidly press and release Alt without clicking while held.
  3. Click the existing line to sample its color. Attempt to draw a separate Pen line on an empty part of the canvas.
  4. Click the Pen icon explicitly and draw another line on a different empty row as a recovery control.

- Expected Behavior:
  After Alt is released and the sample is taken, the temporary Eyedropper should return to Pen, so the next drag should draw a Pen line.

- Basis for Expected Behavior:
  Issue #482 describes rapid Alt tap and a subsequent sample locking the temporary Eyedropper; the complete discussion includes the same exact trigger. Held-Alt sampling returns to Pen in the normal control, and explicit Pen reselection restores drawing in the recovery control.

- Actual Behavior:
  In a fresh document, the Eyedropper icon remained selected after rapid Alt release and sampling, and the next drag created no line. The held-Alt control produced its line, and drawing recovered after Pen was explicitly selected. The saved PCLX contains bitmap alpha rows for the base and recovery lines but none for the attempted middle line.

- Affected Workflow and User Impact:
  The next intended drawing stroke is silently lost until the artist notices the selected tool and reselects Pen.

- Reproducibility:
  Consistently reproducible

### BUG-012: A 2-pixel Pen stroke sometimes saves as only one pixel row

- Environment and Preconditions:
  Pencil2D Development Build Nov 16 2026 at the pinned commit on Ubuntu/Xorg; new bitmap frame at 100% zoom. Black Pen with Pressure and Anti-Aliasing unchecked.

- Steps to Reproduce:
  1. Select Pen, uncheck Pressure and Anti-Aliasing, and enter Width 2.00 in Options.
  2. On blank bitmap canvas, draw two horizontal lines from about screen x820 to x980, one at y430 and one at y495, without changing the tool or options.
  3. Save as a PCLX project and compare the two strokes in the saved bitmap PNG or at 100% canvas zoom.
  4. Set Pen Width to 5.00 and draw a third horizontal line as a same-tool width control.

- Expected Behavior:
  Both strokes made with the same selected 2.00 Pen width should have the same two-pixel raster thickness.

- Basis for Expected Behavior:
  Issue #806 explicitly reports that 2px Pen/Brush strokes sometimes become 1px, especially without anti-aliasing. The paired 2px Pen stroke in the same saved project occupies two rows, and the 5px Pen control occupies five rows; the selected 2.00 width did not change between the paired strokes.

- Actual Behavior:
  The application-saved bitmap PNG in the independent target project has two nontransparent rows for the first 2.00 Pen stroke but only one for the second. A separate fresh project also saved a 2.00 Pen stroke as one row. The 5.00 Pen control spans five rows. The 1.00 Pen stroke in the first project was visible, so this does not support the issue's separate 1px-disappears claim.

- Affected Workflow and User Impact:
  An artist using a narrow Pen can get inconsistent line weight even when the displayed width and drawing tool stay unchanged.

- Reproducibility:
  Consistently reproducible

### BUG-013: Undoing deletion of the first vector keyframe closes Pencil2D

- Environment and Preconditions:
  Pencil2D Development Build Nov 16 2026 at pinned commit 408563a37068daf7f1b4c6a9291daef039be8cb5 on Ubuntu 22.04.3/Xorg. Start a fresh project, add a Vector Layer, draw one Pen stroke on frame 1 and a different stroke on frame 2. Leave the Vector Layer selected.

- Steps to Reproduce:
  1. Use the timeline Go to Start button and confirm the frame counter reads 0001.
  2. Select the first vector keyframe and click the timeline Remove Key button.
  3. Press Ctrl+Z to undo the deletion.

- Expected Behavior:
  Frame 1 is restored and Pencil2D remains open.

- Basis for Expected Behavior:
  Issue #843 specifies that deleting and undoing the first vector frame should restore it without closing the editor. The bitmap frame-2 control confirms that a keyframe deletion can be undone without terminating the same pinned application.

- Actual Behavior:
  The first vector keyframe disappeared after Remove Key. After Ctrl+Z, the Pencil2D process was absent and the desktop was visible. A separate vector frame-2 deletion/Undo also closed the application; this is treated as a variant of the same failure. By contrast, a bitmap frame-2 deletion/Undo restored its frame and line with the process alive.

- Affected Workflow and User Impact:
  Artists can lose unsaved work when trying to recover a deleted vector keyframe.

- Reproducibility:
  Consistently reproducible

### BUG-014: Smudge paints a pale opaque trail into transparent bitmap pixels

- Environment and Preconditions:
  Pencil2D Development Build Nov 16 2026 at commit 408563a37068daf7f1b4c6a9291daef039be8cb5 on Ubuntu 22.04.3/Xorg. Start a fresh bitmap document and set General > Background to checkerboard. The bitmap frame is transparent and selected.

- Steps to Reproduce:
  1. Select Brush, set Width to 50, disable Pressure, and draw a black horizontal stroke from approximately (760,420) to (1060,420).
  2. Select Smudge and drag from the black stroke at (900,420) down into transparent area to approximately (900,576).
  3. Draw a second black Brush line around y680 as a same-document control, then save the project as a PCLX file and compare the saved bitmap pixels along both paths.

- Expected Behavior:
  Smudge should blend the black stroke with transparency without depositing pale paint into the previously transparent area.

- Basis for Expected Behavior:
  Issue #720 explicitly describes the white trail as unwanted; a maintainer comment says the line should blur with transparency. The adjacent untouched area and a same-document Brush stroke establish the transparent and black pixel controls.

- Actual Behavior:
  The Smudge drag produced a visible light gray or white vertical trail on the checkerboard. In the application-saved PNG, a 40x120-pixel region below the original stroke contains 3,048 light pixels with alpha at least 200; a representative pixel is RGBA (207,207,207,254). The untouched region contains zero nontransparent pixels, while the separate black Brush control contains zero light near-opaque pixels.

- Affected Workflow and User Impact:
  Artists smudging colored artwork over a transparent background can add an unwanted pale mark that remains in the saved project and becomes visible over other backgrounds.

- Reproducibility:
  Consistently reproducible

### BUG-015: Jump to End ignores the length of a Sound Layer clip

- Environment and Preconditions:
  Pencil2D Development Build Nov 16 2026 at fixed commit 408563a37068daf7f1b4c6a9291daef039be8cb5 on Ubuntu 22.04.3/Xorg. A fresh project has a Sound Layer with a WAV clip beginning at frame 1, one bitmap keyframe at frame 1, 12 fps, and Range unchecked. The one-second and eight-second WAV inputs are both non-silent.

- Steps to Reproduce:
  1. Add a Sound Layer and import the included one-second tone.wav at frame 1. Leave the bitmap layer with only its initial keyframe and click the timeline Jump to End button.
  2. Observe the frame counter and the sound strip, which extends to approximately frame 12. Repeat in a separate fresh project with the included eight-second-tone.wav, whose strip extends to approximately frame 96.
  3. As a navigation control, add a bitmap keyframe at frame 2 to the first project, click Jump to Start, then click Jump to End again.

- Expected Behavior:
  Jump to End should navigate to the animation end including the Sound Layer clip, beyond the last bitmap keyframe in both projects.

- Basis for Expected Behavior:
  The control shows that the button navigates to a later bitmap keyframe. Issue #1456's later comment identifies the sound-versus-image-layer endpoint error, and post-pin fix b7f26188 changes the non-range Jump to End calculation from lastKeyFrameIndex() to animationLength(true), explicitly including sound.

- Actual Behavior:
  With the one-second clip and no later bitmap key, Jump to End left the frame counter at 0001 while the sound strip reached about frame 12. In the independent eight-second project, it again left the counter at 0001 while the strip reached about frame 96. After adding a bitmap key at frame 2 to the first project, the same button moved to 0002, still short of the sound endpoint.

- Affected Workflow and User Impact:
  Artists navigating to the end of a soundtrack-backed animation land at the last visual keyframe instead of the end of the audio timeline, making audio tail inspection and editing unreliable.

- Reproducibility:
  Consistently reproducible

### BUG-016: Replacing a saved palette swatch closes without a save warning and loses the new color

- Environment and Preconditions:
  Pencil2D Development Build Nov 16 2026 at fixed commit 408563a37068daf7f1b4c6a9291daef039be8cb5 on Ubuntu 22.04.3/Xorg. Open the included first-swatch-cyan.pclx, whose first palette entry is named Black but has RGB (18,168,199). The project has no unsaved drawing edits.

- Steps to Reproduce:
  1. Open Color Palette with Ctrl+4. Click the red second swatch, right-click the cyan first swatch, and choose Replace.
  2. Confirm that the first swatch is now red while the project title has no leading modification asterisk. Press Ctrl+Q and observe whether a save warning appears.
  3. Relaunch Pencil2D with the same PCLX and inspect the first swatch. For a normal control in the reopened project, draw one Pencil line and press Ctrl+Q.

- Expected Behavior:
  Changing a project palette entry should mark the project modified and request a save decision on close, as a drawing change does, so the new color is not silently discarded.

- Basis for Expected Behavior:
  The PCLX stores the palette as data/palette.xml; an explicit Save As preserved the cyan first swatch across an earlier full restart. The same fixed application displays a modification asterisk and a save warning for a Pencil stroke. Issue #2023 reports custom palette loss when leaving the app, providing the upstream workflow lead.

- Actual Behavior:
  Replace changed the first swatch from cyan to red on screen, but the saved project's title remained without an asterisk. Ctrl+Q exited the process without a warning. Relaunching the unchanged PCLX restored the cyan first swatch. By contrast, after drawing a line in that reopened project, the title gained an asterisk and Ctrl+Q showed the save-changes dialog.

- Affected Workflow and User Impact:
  An artist who edits a palette in an otherwise unchanged project can close normally and lose the palette edit without any prompt.

- Reproducibility:
  Consistently reproducible

### BUG-017: Alt+Tab during temporary Eraser paints an opaque light strip

- Environment and Preconditions:
  Pencil2D Development Build Nov 16 2026 at fixed commit 408563a37068daf7f1b4c6a9291daef039be8cb5 on Ubuntu 22.04.3/Xorg. A fresh bitmap frame has a broad black Brush-painted region over checkerboard transparency.

- Steps to Reproduce:
  1. With Brush selected, hold Ctrl+Shift and drag across the upper part of the black region; release normally to make an uninterrupted temporary-Eraser control.
  2. Hold Ctrl+Shift again, press the mouse and drag across a lower part of the region. While still holding the mouse and modifiers, Alt+Tab away; release them and Alt+Tab back.
  3. Save the project. In the same document, select the actual Eraser with E and repeat a separate drag with an Alt+Tab interruption; save that control state.

- Expected Behavior:
  An interrupted temporary-Eraser stroke should leave transparent erased pixels, as the uninterrupted temporary-Eraser and interrupted actual-Eraser controls do.

- Basis for Expected Behavior:
  Issue #1782 explicitly identifies the Alt+Tab interruption and says the actual Eraser does not paint white. The same pinned application supplies both eraser controls, and the project PNG preserves per-pixel RGBA values.

- Actual Behavior:
  After the Alt+Tab interruption, a light strip appeared where the temporary Eraser had been dragged. The application-saved bitmap contains RGBA (214,214,214,255) at the strip center. The uninterrupted temporary-Eraser strip and the separately interrupted actual-Eraser strip both contain RGBA (0,0,0,41) at corresponding centers, showing partial transparency instead of opaque paint.

- Affected Workflow and User Impact:
  An artist switching windows during a temporary erase can add opaque light pixels to artwork; the unwanted pixels persist in the saved project.

- Reproducibility:
  Consistently reproducible

### BUG-018: Closing after a sound import loses unsaved changes without a warning

- Environment and Preconditions:
  Pencil2D Development Build Nov 16 2026 at commit 408563a37068daf7f1b4c6a9291daef039be8cb5 on Ubuntu 22.04.3/Xorg. Start a fresh unsaved project and use the bundled short tone.wav.

- Steps to Reproduce:
  1. Add a Sound Layer with Layer > New Sound Layer and accept its default name.
  2. With that layer selected, use File > Import > Sound to choose tone.wav. Confirm the red clip strip in the timeline; briefly press Play.
  3. Press Ctrl+Q without saving. Observe the window and process.
  4. As a normal control, relaunch the same binary, draw a visible stroke on the default bitmap layer of a new project, and press Ctrl+Q.

- Expected Behavior:
  The unsaved sound-layer and imported-clip edits should trigger a save/discard/cancel decision on close, as a bitmap edit does.

- Basis for Expected Behavior:
  Issue #771 states the expected timeline-change warning. The same pinned editor shows that warning after an unsaved bitmap stroke, and its close dialog says the animation has been modified.

- Actual Behavior:
  After the sound clip appeared and playback was started, Ctrl+Q closed the process immediately without a save dialog. The application title did not show a modification asterisk. After the bitmap control stroke, the title did show an asterisk and Ctrl+Q displayed the save/discard/cancel warning while the process remained alive.

- Affected Workflow and User Impact:
  An artist can lose a newly imported sound clip and sound-layer setup by closing the project without being offered a save decision.

- Reproducibility:
  Consistently reproducible

### BUG-019: Sound stops after its file end while the animation playhead keeps looping

- Environment and Preconditions:
  Pencil2D Development Build Nov 16 2026 at fixed commit 408563a37068daf7f1b4c6a9291daef039be8cb5 on Ubuntu 22.04.3/Xorg. Import the included four-second marked WAV at frame 1 of a Sound Layer. Set playback to 12 fps, Range 1..24 and Loop on; monitor the application's PulseAudio output.

- Steps to Reproduce:
  1. Start PulseAudio monitor recording, then click Play with Range 1..24 and Loop enabled.
  2. Allow the playhead to pass frame 24 and wrap; capture the frame counter while the Stop button indicates active playback. Continue monitoring through at least the next complete range cycle.
  3. Stop, turn Loop off, return to frame 1 and click Play again while recording the same output monitor as a sound-output control.

- Expected Behavior:
  The imported sound should restart from its beginning when the playhead loops from the end of the selected range back to frame 1.

- Basis for Expected Behavior:
  The Loop control and checked playback range visibly reset the playhead to frame 1. The source issue specifies that sound should follow that reset; the WAV has non-silent tones at its beginning, and the same device captures sound after a manual restart.

- Actual Behavior:
  The playhead wrapped from frame 22 at 06:53:17 UTC to frame 2 at 06:53:20 UTC while playback stayed active. The PulseAudio monitor captured the last sound ending at 6.578 seconds, then 15.384 seconds of silence to the 21.962-second recording end, spanning multiple 2-second range cycles. A later manual restart produced sound on the same monitor.

- Affected Workflow and User Impact:
  Artists previewing a looping animation lose the sound track after the first pass, making timing and synchronization review unreliable.

- Reproducibility:
  Consistently reproducible
