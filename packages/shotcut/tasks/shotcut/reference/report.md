# Bug QA Report

## Basic Information

**Software Under Test:** Shotcut

**Software Version:** 26.11.17, pinned commit f364d007c20eef30fbac975e808f89a636f09a93; installed build.

**Shared Test Environment:** Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic x86_64, GNOME/Xorg at 1920x1080, en_US.UTF-8. The pinned Shotcut process loads bundled Qt 6.7.2 with TZ=UTC; guest system timezone is Asia/Hong_Kong. The selected checks used the actual pinned GUI, supplemented by inspection of its saved files or export jobs.

## Bug List

### BUG-001: Filter category heading slips out of view after upward wheel scrolling

**Environment and Preconditions:**

A PNG clip was selected in Shotcut's Filters panel. Nine video filters made the list overflow, with a visible scrollbar and the Video category heading initially in view.

**Steps to Reproduce:**

1. Move the pointer into the filter list and send five downward wheel notches, hiding the Video heading.
2. Send five upward wheel notches; inspect the list immediately and again two seconds later without further scrolling.
3. Drag the same list's scrollbar thumb to the top as a control.

**Expected Behavior:**

Once upward scrolling brings the Video heading back, it remains in view without another input.

**Basis for Expected Behavior:**

The list's direct scrollbar control retains the heading at the top; a stationary wheel-scroll result should likewise preserve the reached list position.

**Actual Behavior:**

Video was visible immediately after the upward wheel input, then disappeared two seconds later with Brightness at the top, although no further wheel action was sent. Direct scrollbar dragging restored and retained the heading.

**Affected Workflow and User Impact:**

In this overflowing filter list, wheel navigation did not reliably leave the category heading available for inspection; the user had to use the scrollbar.

**Reproducibility:**
  Consistently reproducible

### BUG-002: Tab-focused Position X field rejects typed coordinate while direct focus works

**Environment and Preconditions:**

A PNG clip was selected with Size, Position & Rotate open. Position X showed 240 and Position Y showed 0 on the actual desktop.

**Steps to Reproduce:**

1. Click Position Y, press Shift+Tab to focus Position X, press Ctrl+A, type 25, and press Enter.
2. Reopen Filters, click Position X directly, and repeat Ctrl+A, 25, Enter as a control.

**Expected Behavior:**

The tab-focused Position X field accepts 25 and moves the image to that coordinate.

**Basis for Expected Behavior:**

Position X is an editable numeric control; the same value and keystrokes work after direct mouse focus on that field.

**Actual Behavior:**

Shift+Tab visibly outlined Position X, but typing 25 switched the left panel to Playlist and Enter did not move the transform preview. Directly clicking Position X and entering 25 retained the value and moved the image.

**Affected Workflow and User Impact:**

The tested keyboard navigation route could not set this transform coordinate; a direct mouse click was required.

**Reproducibility:**
  Consistently reproducible

### BUG-003: Mouse wheel does not reveal lower Text: Rich settings in a short Filters dock

**Environment and Preconditions:**

Shotcut was in a 1500x700 window with a selected clip and Text: Rich controls open. The shortened Filters dock had a vertical scrollbar and hidden lower settings.

**Steps to Reproduce:**

1. Place the pointer over a nonnumeric area of Text: Rich controls and send five downward wheel notches.
2. Inspect the visible controls, then drag the controls scrollbar downward as a control.

**Expected Behavior:**

Wheel scrolling moves the overflowing control view down to reveal the lower settings.

**Basis for Expected Behavior:**

The panel's scrollbar demonstrates that lower settings exist and can be reached by scrolling this control view.

**Actual Behavior:**

The Preset and upper controls remained in view after the wheel input. Direct scrollbar dragging exposed Background color, Overflow, and Load Keyframes from Motion Tracker.

**Affected Workflow and User Impact:**

Wheel-only navigation could not reach those lower controls in the tested dock size; scrollbar dragging was required.

**Reproducibility:**
  Consistently reproducible

### BUG-004: Unlocking a video track is recorded as 'Lock track' in History

**Environment and Preconditions:**

A new project had one video track. The History dock and the V1 track lock control were visible.

**Steps to Reproduce:**

1. Click the V1 track lock control to lock the track and inspect History and the control tooltip.
2. Click the same control again to unlock the track; inspect its tooltip and the newly appended History entry.

**Expected Behavior:**

The second History entry identifies the unlocking action as 'Unlock track'.

**Basis for Expected Behavior:**

The track control's live tooltip distinguishes 'Lock track' from 'Unlock track'; History is the application's action log and should identify which opposite action occurred. The source issue documents this expectation for the same control.

**Actual Behavior:**

The tooltip changed between the two opposite actions, but History appended 'Lock track' for unlocking as well as locking.

**Affected Workflow and User Impact:**

The tested History log does not distinguish whether V1 was locked or unlocked, so an editor cannot identify the actual action from those entries.

**Reproducibility:**
  Consistently reproducible

### BUG-005: Changing project video mode is silently lost after reopening the saved project

**Environment and Preconditions:**

The saved 1820-base.mlt project had a 1920x1080 25 fps profile and no modified indicator.

**Steps to Reproduce:**

1. Open Settings > Video Mode > HD 720p 60 fps and inspect the title for profile and modified marker.
2. Use Ctrl+O to reopen the same 1820-base.mlt project and wait until loading finishes.
3. Compare the reopened profile with the original MLT profile.

**Expected Behavior:**

The changed mode is persisted, or the project becomes marked modified so the new mode can be saved.

**Basis for Expected Behavior:**

A project video mode is an editing choice; the same title displays the applied 60 fps state, while the saved MLT profile stores 25 fps. A changed project setting must have a save path or the editor should warn before it is lost.

**Actual Behavior:**

The live title changed to 1280x720 60.00 fps without an asterisk. Reopening the project returned the title to its saved 1920x1080 25.00 fps profile without a save prompt.

**Affected Workflow and User Impact:**

A user can believe a new project frame rate has been retained, but reopening silently restores the old rate and dimensions.

**Reproducibility:**
  Consistently reproducible

### BUG-006: VAAPI B-frame value saved in a custom export preset reads back as zero

**Environment and Preconditions:**

Pinned Shotcut 26.11.17 on Ubuntu 22.04.3/Xorg, with an open project and Export > Advanced > Codec visible. h264_vaapi can be chosen in the GUI; VAAPI encoding hardware is not present on the VM.

**Steps to Reproduce:**

1. Choose h264_vaapi in Export > Advanced > Codec and set B frames to 3.
2. Save the settings as a custom export preset named med007-vaapi-bf3.
3. Select a stock H.264 preset, then reselect med007-vaapi-bf3 and inspect B frames.
4. Inspect the Shotcut-generated preset file at ~/.shotcut-qa/presets/encode/med007-vaapi-bf3.

**Expected Behavior:**

The B frames field displays the saved value 3 when the custom preset is selected.

**Basis for Expected Behavior:**

The preset file generated by Shotcut contains vcodec=h264_vaapi and bf=3. The same GUI correctly reads back B frames=5 from a separate libx264 custom preset.

**Actual Behavior:**

After reselection, the VAAPI custom preset is selected and the codec remains h264_vaapi, but B frames displays 0 while the preset file still contains bf=3.

**Affected Workflow and User Impact:**

The Export GUI misrepresents the saved B-frame setting for a VAAPI preset; users cannot verify or adjust their intended setting by reading the selected preset.

**Reproducibility:**
  Consistently reproducible

### BUG-007: Export preset name containing a slash is silently discarded

**Environment and Preconditions:**

Pinned Shotcut 26.11.17 on Ubuntu 22.04.3/Xorg with an open project, Export > Advanced visible, and Custom presets expanded.

**Steps to Reproduce:**

1. Click the plus button in the Export preset list; enter MED007/A in the Add Export Preset Name field and click OK.
2. Inspect the Custom preset list and ~/.shotcut-qa/presets/encode for the new preset or an error.
3. Repeat the same flow using MED007-A as a control and inspect the list and preset directory.

**Expected Behavior:**

Shotcut either accepts the preset under a safe name or explains that the slash is unsupported before dismissing the dialog.

**Basis for Expected Behavior:**

The Add Export Preset dialog offers an editable Name field and OK command without showing a character restriction. The ordinary-name control confirms that OK normally creates a visible and persistent Custom preset.

**Actual Behavior:**

The slash-name dialog closed without a visible error, but no MED007/A entry or corresponding preset directory/file appeared. MED007-A appeared in Custom and was written as a preset file.

**Affected Workflow and User Impact:**

A user can lose an export configuration while believing it was saved, because the failure has no visible feedback.

**Reproducibility:**
  Consistently reproducible

### BUG-008: Moving a clip left across a marker deletes the marker from the project

**Environment and Preconditions:**

Shotcut 26.11.17 at pinned commit f364d007c20eef30fbac975e808f89a636f09a93 on Ubuntu 22.04.3/Xorg. Open the self-contained ripple_markers.mlt fixture from issue #1888; it contains Marker 1 at 00:00:03.760 and a V2 clip beginning at about 00:00:03.800.

**Steps to Reproduce:**

1. Open ripple_markers.mlt, press 0 to fit the timeline, and press Alt+R to enable Ripple Markers (the marker ripple toolbar icon becomes highlighted).
2. Drag the upper V2 clip about 0.20 seconds left so that its start crosses Marker 1. Inspect the marker location and History immediately.
3. Save the project and inspect the shotcut:markers collection in the saved MLT file.
4. For controls, reopen pristine copies: save one without moving any clip; in another, move the same upper clip about 0.20 seconds right with Ripple Markers enabled and save. Inspect Marker 1 in both outputs.

**Expected Behavior:**

Marker 1 remains in the project, at its original time or a valid rippled position, after the clip moves left and the project is saved.

**Basis for Expected Behavior:**

The source project explicitly stores Marker 1 in its shotcut:markers collection and displays its blue diamond on the timeline. Saving without a move and moving the clip right both preserve that marker; a clip-position change does not request deletion of a marker.

**Actual Behavior:**

The leftward drag produced a Move timeline clip History entry, but Marker 1's diamond disappeared. The saved MLT changed the marker collection to an empty element. The pristine no-move save and rightward-move control both retained Marker 1 in the saved MLT.

**Affected Workflow and User Impact:**

A timeline annotation is lost during ordinary clip repositioning and remains absent when the project is reopened from the saved file.

**Reproducibility:**
  Consistently reproducible

### BUG-009: Ripple delete on High track removes a clip on Low track instead of the High gap

**Environment and Preconditions:**

Shotcut 26.11.17 at pinned commit f364d007c20eef30fbac975e808f89a636f09a93 on Ubuntu 22.04.3/Xorg. Use the self-contained ripple_delete_empty_space.mlt project linked by issue #1889. It has three High-track color clips with gaps and one Low-track clip. Select High by clicking its track header.

**Steps to Reproduce:**

1. Open a pristine copy of ripple_delete_empty_space.mlt. Select High; press Home, then Alt+Right three times. Confirm the playhead is at 00:00:06.000, the end of the first High clip.
2. Press x (Ripple Delete). Inspect both tracks and save the project.
3. For a normal control, open another pristine copy, select High, seek to 00:00:13.480 at the end of the second High clip, press x, and save. Compare both saved MLT playlists with the original.

**Expected Behavior:**

At 6.000 s, Ripple Delete clears the empty space following High clip 1 and preserves the Low clip.

**Basis for Expected Behavior:**

High is the explicitly selected track and the playhead is at the start of its gap. On the same original project, the 13.480 s control removes the following High gap and preserves the Low clip. The issue source requests this analogous behavior.

**Actual Behavior:**

At 6.000 s, History records Remove from track, but the Low clip disappears and the High gap remains. The target-saved MLT has an empty Low playlist while retaining the 3.480 s High gap. In the 13.480 s control, the 4.000 s High gap disappears and the Low clip remains in the saved MLT.

**Affected Workflow and User Impact:**

A routine gap deletion on an upper track can remove unrelated media from a lower track and persist that loss on save.

**Reproducibility:**
  Consistently reproducible

### BUG-010: Shift+Alt timeline skimming stops when the pointer crosses a clip

**Environment and Preconditions:**

Shotcut 26.11.17 at pinned commit f364d007c20eef30fbac975e808f89a636f09a93 on Ubuntu 22.04.3/Xorg. Open the attached self-contained color-clip project, leave the High track visible, and place the pointer in its blank gap before a clip.

**Steps to Reproduce:**

1. Hold Shift+Alt without clicking and move the pointer along the High track at y951 from x409 to x440, both inside the blank gap; observe the playhead/timecode.
2. Keep the modifiers held and move to x500 over the next High clip. Observe the playhead/timecode. Move back to x430 in the blank gap while still holding the modifiers.

**Expected Behavior:**

The playhead follows the horizontal pointer position through the timeline, including over media clips, while Shift+Alt skimming is held.

**Basis for Expected Behavior:**

The issue quotes Shotcut’s keyboard shortcut documentation: hold Shift+Alt to scrub/seek using the horizontal mouse position without clicking or dragging. In the same fixed-build run, pointer movement across blank positions advances the playhead.

**Actual Behavior:**

The playhead advanced from 7.480 to 8.680 s as the pointer moved x409 to x440 over blank space, but stayed at 8.680 s after moving to x500 over the clip and back to x430. Four screenshots and the timestamped pointer log show the sequence.

**Affected Workflow and User Impact:**

Skimming cannot pass across clips, interrupting a quick timeline review precisely where the editor needs to inspect media.

**Reproducibility:**
  Consistently reproducible

### BUG-011: Ctrl+Down skips the occupied middle track when selecting the clip below

**Environment and Preconditions:**

Shotcut 26.11.17 at pinned commit f364d007c20eef30fbac975e808f89a636f09a93 on Ubuntu 22.04.3/Xorg. Open the attached three-video-track MLT. Top V3 and bottom Low are empty; middle High has a color clip spanning 3.000 s.

**Steps to Reproduce:**

1. Reopen the MLT in Shotcut. Set the playhead to 00:00:03.000 and click the V3 track header so V3 is visibly selected.
2. Press Ctrl+Down once, the Select Clip Below shortcut. Compare the selected track highlight with the middle High and bottom Low tracks.
3. As a control, press Ctrl+Up from Low and observe that High and its clip can be selected.

**Expected Behavior:**

Ctrl+Down moves the selection from top V3 to the immediately lower middle High track that contains the clip under the playhead.

**Basis for Expected Behavior:**

The command is named Select Clip Below in the source report. The MLT has only the middle-track clip at 3.000 s; the lower Low track is empty. Ctrl+Up from Low can highlight the middle High track.

**Actual Behavior:**

After one Ctrl+Down, the Low header is highlighted while High lies between it and V3. The before screenshot shows V3 selected at 3.000 s, and the after screenshot shows Low selected, despite the clip on High.

**Affected Workflow and User Impact:**

Keyboard navigation can activate the wrong track, making follow-on edit commands apply in an unexpected location.

**Reproducibility:**
  Consistently reproducible

### BUG-012: EDL export inserts a one-frame ghost clip before a timeline transition

**Environment and Preconditions:**

Shotcut 26.11.17 at pinned commit f364d007c20eef30fbac975e808f89a636f09a93 on Ubuntu 22.04.3/Xorg. Open the attached self-contained color project; V1 has two adjacent 3.800 s clips at 25 fps.

**Steps to Reproduce:**

1. Drag the second V1 clip left over the first until Shotcut creates a 15-frame transition; save the project.
2. Choose File > Export > EDL and inspect the V1 playlist event timecodes in the exported file.
3. Open the attached no-transition control project, export its EDL the same way, and compare its V1 events.

**Expected Behavior:**

The transition EDL accounts for the 15-frame overlap without adding a separate one-frame edit; its V1 record time should end at frame 175 (00:00:07:00).

**Basis for Expected Behavior:**

The Shotcut-saved V1 MLT playlist contains an 80-frame first entry, 15-frame transition, and 80-frame second entry: 175 frames in total. The no-transition control contains only the two intended clip events.

**Actual Behavior:**

The exported transition EDL inserts an extra one-frame C event at 00:00:03:05-00:00:03:06 and then a D 015 transition. Its last V1 record timecode is 00:00:07:01, one frame later than the saved V1 playlist. The control EDL has no one-frame C event.

**Affected Workflow and User Impact:**

Downstream EDL imports can contain a ghost edit and shift later clip positions by one frame.

**Reproducibility:**
  Consistently reproducible

### BUG-013: Properties toolbar tooltip omits its working Ctrl+2 shortcut

**Environment and Preconditions:**

Shotcut 26.11.17 at pinned commit f364d007c20eef30fbac975e808f89a636f09a93 on Ubuntu 22.04.3/Xorg. Keep the main toolbar and Timeline visible.

**Steps to Reproduce:**

1. Hover over the main Properties toolbar button for two seconds and read its tooltip.
2. Open View > Properties to inspect the assigned shortcut; press Ctrl+2 and observe that the Properties dock toggles.
3. Hover over Timeline's Split At Playhead button as a same-session tooltip control.

**Expected Behavior:**

The Properties hover text includes Ctrl+2 so the toolbar reveals the active keyboard shortcut, as Split At Playhead reveals S.

**Basis for Expected Behavior:**

The fixed-build View menu labels Properties with Ctrl+2, and pressing it toggles the dock. The same UI's Split At Playhead tooltip includes its S shortcut; the source issue requests consistent shortcut hints.

**Actual Behavior:**

The Properties tooltip says only 'Properties'. The View menu displays Ctrl+2 beside Properties, and Ctrl+2 toggles the dock. Split At Playhead displays 'Split At Playhead (S)' on hover.

**Affected Workflow and User Impact:**

The toolbar does not expose the working Properties shortcut to users learning commands through hover text.

**Reproducibility:**
  Consistently reproducible

### BUG-014: Rotating a clip hides the Size, Position & Rotate preview resize handles

**Environment and Preconditions:**

Shotcut 26.11.17 at pinned commit f364d007c20eef30fbac975e808f89a636f09a93 on Ubuntu 22.04.3/Xorg. Open the attached patterned PNG project on V1 at 2.240 s; the selected clip has one Size, Position & Rotate filter, with position 600,270 and size 720x540 in a 1920x1080 preview.

**Steps to Reproduce:**

1. With the filter selected, set Rotation to 0 degrees and observe the four corner resize handles around the image.
2. Change only Rotation to 90 degrees. Keep the same preview, selection, position and size; inspect the image and the handles.

**Expected Behavior:**

The visible rotated image retains usable corner resize handles, as it has at 0 degrees.

**Basis for Expected Behavior:**

The same filter exposes four resize handles at 0 degrees, and the source issue expressly reports that these handles disappear upon rotation. The 90-degree image remains entirely inside the preview, so clipping does not explain their absence.

**Actual Behavior:**

At 90 degrees, the image remains fully visible within the preview but all four corner handles vanish; the center/rotation control remains. At 0 degrees the four handles are visible. The saved project contains one affineSizePosition filter at 90 degrees with rect 600 270 720 540.

**Affected Workflow and User Impact:**

On-preview corner resizing becomes unavailable after rotating this clip; the editor must switch to numeric sizing or another method.

**Reproducibility:**
  Consistently reproducible

### BUG-015: Selecting a Playlist row shifts a wide Clip column and hides thumbnails

**Environment and Preconditions:**

Shotcut 26.11.17 at pinned commit f364d007c20eef30fbac975e808f89a636f09a93 on Ubuntu 22.04.3/Xorg. In a roughly 560 px Playlist dock, switch to table view and add three short-name PNGs plus the attached long-name PNG. The Clip column overflows the dock and the horizontal scrollbar is at the far left, with Thumbnails visible.

**Steps to Reproduce:**

1. Click the Alpha.png row and observe the Playlist horizontal position and Thumbnails header.
2. Drag the Playlist horizontal scrollbar thumb fully left, then click Charlie.png and observe again.
3. Optionally remove the long-name row, drag left again, and click Charlie.png to inspect column-width persistence.

**Expected Behavior:**

Row selection keeps the user-chosen horizontal Playlist position; thumbnails remain visible unless the user scrolls horizontally.

**Basis for Expected Behavior:**

The same Playlist scrollbar restores Thumbnails at the left, and selecting a row is a selection action without any requested horizontal navigation. The complete source discussion says the maintainer reproduced the jump when the column was wide.

**Actual Behavior:**

Selecting Alpha.png moved the table horizontally and hid Thumbnails. After manually scrolling left, selecting Charlie.png repeated the movement. Removing the long row left the wide column in place and the jump still occurred.

**Affected Workflow and User Impact:**

Editors lose thumbnail context while selecting Playlist clips and must repeatedly scroll left.

**Reproducibility:**
  Consistently reproducible

### BUG-016: Appending with Ripple All Tracks trims one frame from another track

**Environment and Preconditions:**

Shotcut 26.11.17 at pinned commit f364d007c20eef30fbac975e808f89a636f09a93 on Ubuntu 22.04.3/Xorg. Open the attached 25 fps two-track project: V1 has two 3.800 s clips, and V2 has one 3.800 s clip from project time 3.800 to 7.600 s. Enable Ripple and Ripple All Tracks.

**Steps to Reproduce:**

1. Select and copy the first V1 clip. Click the Timeline ruler at the last frame, 00:00:07.560.
2. Click the visible Paste toolbar button to append the copy to V1, then save the project.
3. Compare V2 in the saved MLT with the original. For a control, reopen the same original, turn off only Ripple All Tracks, repeat the same copy and last-frame Paste, save, and compare.

**Expected Behavior:**

The append extends V1 to 11.400 s without reducing the length of the existing V2 clip.

**Basis for Expected Behavior:**

The V2 clip was not selected or edited. The original MLT ends its source entry at 00:00:03.960, and the matched control paste with Ripple All Tracks off retains this endpoint.

**Actual Behavior:**

With both Ripple settings on, the saved V2 source entry ended at 00:00:03.920 instead of 00:00:03.960, losing one 25 fps frame; an extra one-frame tail entry appeared. The matched control retained V2 out at 00:00:03.960.

**Affected Workflow and User Impact:**

Pasting at the project end can silently remove a frame from another track and change its timing.

**Reproducibility:**
  Consistently reproducible

### BUG-017: Reordering two filters prevents selecting the other filter

**Environment and Preconditions:**

Shotcut 26.11.17 at pinned commit f364d007c20eef30fbac975e808f89a636f09a93 on Ubuntu 22.04.3/Xorg. Open the attached 25 fps generated-color project; the first V1 clip has Fade In Video above Fade Out Video.

**Steps to Reproduce:**

1. Select Fade Out Video and then Fade In Video to confirm both rows can be selected.
2. Select Fade Out Video and click the Filters panel Move up button. The list now shows Fade Out Video above Fade In Video.
3. Click the lower Fade In Video row twice; compare the selected row with the pre-reorder control. Save and inspect the filter order in the MLT.

**Expected Behavior:**

Clicking Fade In Video selects it after the reorder so its settings can be inspected and edited.

**Basis for Expected Behavior:**

The same row is selectable before the reorder and again after Undo restores the original order. The source release note explicitly calls broken selection after filter reorder a defect.

**Actual Behavior:**

The blue selection remains on the top Fade Out Video row after two clicks on the lower Fade In Video row. History records Move Fade Out Video filter, and the saved MLT confirms the order changed.

**Affected Workflow and User Impact:**

A filter edit workflow stalls because the user cannot select the other filter after moving one.

**Reproducibility:**
  Consistently reproducible

### BUG-018: SRT import normalizes fullwidth and repeated spaces in saved subtitle text

**Environment and Preconditions:**

Shotcut 26.11.17 at pinned commit f364d007c20eef30fbac975e808f89a636f09a93 on Ubuntu 22.04.3/Xorg, with the app-directory ffmpeg helper installed. Use a color project with a subtitle track. The GUI-exported UTF-8 SRT contains Chinese characters separated by one U+3000; a second two-cue SRT contains A, two U+0020 spaces, B and Chinese characters separated by two U+3000 spaces.

**Steps to Reproduce:**

1. Import the pure-ASCII SRT through Subtitles > Import Subtitle File as a control; confirm its cue appears.
2. Import the GUI-exported U+3000 SRT, save the project as MLT, and compare its subtitle_feed text with the input bytes.
3. In a separate import, use 1840-space-pairs.srt, save the MLT, and compare both saved cues with their input lines.

**Expected Behavior:**

Import preserves the input cue text, including U+3000 and the count of consecutive spaces.

**Basis for Expected Behavior:**

SubRip import brings subtitle text into an editable track; the original GUI-exported SRT retains U+3000 before reimport. The ASCII control confirms the same installed dependency can import cues.

**Actual Behavior:**

The ASCII cue imported. The saved subtitle_feed replaced the exported U+3000 separator with one U+0020. For the second input, A-double-U+0020-B became A-single-U+0020-B, and Chinese-double-U+3000-Chinese became Chinese-single-U+0020-Chinese. Both cues imported.

**Affected Workflow and User Impact:**

Subtitle spacing changes on SRT import and persists in the saved project, affecting typography and text fidelity for these tested inputs.

**Reproducibility:**
  Consistently reproducible

### BUG-019: Blank line in a subtitle cue hides later cues from the subtitle track and burn preview

**Environment and Preconditions:**

Shotcut 26.11.17 at pinned commit f364d007c20eef30fbac975e808f89a636f09a93 on Ubuntu 22.04.3/Xorg. Open the attached 25 fps color project. Its subtitle track has FIRST at 2-4 s, MIDDLE with an interior blank line at 6-8 s, and THIRD at 10-12 s. Subtitle Burn In is on Output.

**Steps to Reproduce:**

1. Open 0129-burn-saved.mlt and inspect the three subtitle entries and Output filter.
2. Seek to 3 s to confirm FIRST burns in, then seek to 11 s and inspect THIRD.
3. Open 0129-no-blank-control.mlt, whose middle cue is MIDDLE LINE without an interior blank line, and seek to 11 s again.

**Expected Behavior:**

The third subtitle THIRD is visible at 11 s in both projects.

**Basis for Expected Behavior:**

The subtitle lane schedules THIRD for 10-12 s; the matched no-blank project renders it at 11 s. The v26.10.30 release note explicitly calls failure to render beyond an item with blank lines a defect.

**Actual Behavior:**

With the blank line, the Subtitles panel lists only FIRST and MIDDLE even before the Burn In filter is added; THIRD is absent at 11 s. FIRST renders at 3 s. Removing only the blank line restores THIRD at 11 s; reopening the original reproduces its absence.

**Affected Workflow and User Impact:**

Scheduled subtitle cues after an item with an interior blank line disappear from the editing list and burned video preview.

**Reproducibility:**
  Consistently reproducible

### BUG-020: Pasted audio transition distorts the mix while copied tone clips remain clean

**Environment and Preconditions:**

Shotcut 26.11.17 at pinned commit f364d007c20eef30fbac975e808f89a636f09a93 on Ubuntu 22.04.3/Xorg. Use the attached 25 fps project and its two 5 s PCM stereo WAV inputs, tone440.wav and tone880.wav. A1 contains a 0.6 s overlap transition; a V2 color clip is present but has no audio.

**Steps to Reproduce:**

1. Place the attached 0142-tone440.wav and 0142-tone880.wav fixtures at the corresponding /home/qa/work paths, open 0142-audio-transition-base.mlt, and verify the A1 transition between the tones.
2. In Timeline, select the group of clips and transition with Ctrl+A. Use Edit > Copy, move the playhead near the end, then paste with Ctrl+V and save the project.
3. Render the saved project to PCM WAV with the bundled melt, or inspect the attached 0142-render.wav. Compare its original transition at 3.20-3.80 s with the pasted transition at 10.72-11.32 s; compare the plain tone clips on either side.

**Expected Behavior:**

The pasted transition retains the clean two-tone crossfade of the source transition; copying it does not add distortion.

**Basis for Expected Behavior:**

The source v26.9.27 release explicitly identifies corrupt audio in a copied/pasted Timeline transition as a defect. The original transition in the same saved project and unchanged PCM tone inputs provide the direct expected-output control.

**Actual Behavior:**

The GUI paste creates a second transition, and the saved MLT points both transitions to the same 440/880 Hz WAVs with matching source in/out positions. The rendered pasted transition contains a large component outside the two intended tones: six 40 ms windows have sine-fit residuals 1592.6 down to 218.5, while the source-transition windows are 55.6. Ordinary source and pasted tone clips are clean at about 0.6. A second render yielded the identical WAV hash.

**Affected Workflow and User Impact:**

A copied timeline group can render a distorted crossfade although its adjacent audio clips remain clean, compromising the final audio mix.

**Reproducibility:**
  Consistently reproducible

### BUG-021: Projects list retains a missing recent project when its grandparent directory exists

**Environment and Preconditions:**

Shotcut 26.11.17 at pinned commit f364d007c20eef30fbac975e808f89a636f09a93 on Ubuntu 22.04.3/Xorg. The recent project /home/qa/Videos/1896-gone/1896-gone.mlt was previously opened; /home/qa/Videos remains present after the project directory is moved.

**Steps to Reproduce:**

1. Open a saved project at /home/qa/Videos/1896-gone/1896-gone.mlt so it appears in Recent Projects, then close Shotcut.
2. Move the whole 1896-gone directory to /home/qa/Videos/1896-gone-moved, leaving /home/qa/Videos present and the old project path missing.
3. Restart the same pinned Shotcut binary without a project, press Ctrl+N, and inspect Projects. Double-click the old entry, then open a still-existing recent project as a control.

**Expected Behavior:**

The missing 1896-gone.mlt entry is removed from the displayed Projects list because its file is absent while its grandparent directory /home/qa/Videos still exists.

**Basis for Expected Behavior:**

In the complete #1896 discussion, the maintainer explicitly defined this safety condition and closed the issue as completed by commit 7c8ad87, whose patch checks missing file plus present grandparent. The source of the pinned 26.11.17 commit lacks that check; the tested path meets the stated condition.

**Actual Behavior:**

The old 1896-gone.mlt entry stayed at the top of Projects. Double-clicking it displayed Failed to open /home/qa/Videos/1896-gone/1896-gone.mlt; an existing project in the same list opened normally. The /home/qa/Videos directory still exists, the old file is absent, and the moved file remains intact.

**Affected Workflow and User Impact:**

The Projects list advertises a known-missing project and leads users into a failed open action despite the directory being available for a safe existence check.

**Reproducibility:**
  Consistently reproducible

### BUG-022: Rejected Add Subtitle near project end creates an empty subtitle track

**Environment and Preconditions:**

Shotcut 26.11.17 at pinned commit f364d007c20eef30fbac975e808f89a636f09a93 on Ubuntu 22.04.3/Xorg. Open the attached saved 25 fps project, which ends at 22.120 s and initially has no subtitle track.

**Steps to Reproduce:**

1. Open Subtitles and confirm that the track selector is empty. Set the playhead to 00:00:22.000, 120 ms before the project end.
2. Click Add Subtitle once. Inspect the status message, track selector, History, and modified-project indicator; save the project as a new MLT.
3. For a control, seek to 00:00:10.000, click the same Add Subtitle button, and save another MLT. Compare the baseline, rejected-add, and valid-add subtitle feeds.

**Expected Behavior:**

The near-end attempt reports insufficient space and leaves the subtitle-track list and saved project unchanged.

**Basis for Expected Behavior:**

The complete #1912 source explicitly calls a rejected Add Subtitle a no-op. The fixed implementation checks the 500 ms minimum after ensureTrackExists(), and the valid 10.000 s action confirms the same button works when space exists.

**Actual Behavior:**

Shotcut displayed Not enough space to add subtitle, but created Subtitle Track 1 (eng), added an Add subtitle track entry in History, and marked the project modified. The rejected-add MLT persists an empty subtitle_feed absent from the baseline. The valid-add control contains a 10.000–12.000 s cue.

**Affected Workflow and User Impact:**

An unsuccessful add leaves an unwanted, savable subtitle track in the project.

**Reproducibility:**
  Consistently reproducible

### BUG-023: Cycle Marker Color shortcut closes Shotcut when no project is open

**Environment and Preconditions:**

Shotcut 26.11.17 at pinned commit f364d007c20eef30fbac975e808f89a636f09a93 on Ubuntu 22.04.3/Xorg. Save and close the current project so the Untitled New Project screen is shown and no marker exists.

**Steps to Reproduce:**

1. On the empty-project screen, press Ctrl+Alt+M once (Cycle Marker Color). Wait two seconds and check whether the Shotcut window and process remain.
2. For a control, relaunch the same pinned binary with the attached nonempty MLT and press Ctrl+Alt+M again.

**Expected Behavior:**

Without an open project or marker, the shortcut does nothing and Shotcut stays open.

**Basis for Expected Behavior:**

The command changes an existing marker's color. The fixed source initializes the marker producer to null, but the Ctrl+Alt+M action calls markerIndexForPosition without the empty-project guard used by nearby marker actions.

**Actual Behavior:**

On the empty-project screen, the original Shotcut PID 158768 disappeared and the desktop showed no Shotcut window. With a saved project open after relaunch, the same shortcut left PID 252260 and the editor window intact.

**Affected Workflow and User Impact:**

A marker shortcut can abruptly close the editor before any project is opened.

**Reproducibility:**
  Consistently reproducible

### BUG-024: Copy All Filters pastes disabled filters as enabled

**Environment and Preconditions:**

Shotcut 26.11.17 at pinned commit f364d007c20eef30fbac975e808f89a636f09a93 on Ubuntu 22.04.3/Xorg. Open the attached two-track MLT: source V1 clip has Fade In Video and Fade Out Video both disabled; target V2 clip has no filters.

**Steps to Reproduce:**

1. Select the first V1 clip. In Filters, open the copy button menu and choose Copy All, not Copy Enabled.
2. Select the V2 target clip and click Paste Filters. Save As a new MLT, then compare the source and target filter checkboxes and disable attributes with the input.

**Expected Behavior:**

Copy All includes both disabled filters and pastes them without changing their enabled state.

**Basis for Expected Behavior:**

The UI offers a distinct Copy Enabled command, so Copy All must include the disabled filters as part of the copied state. The complete forum discussion identifies re-enabling on Copy All/Paste as an unintended behavior.

**Actual Behavior:**

Both disabled source filters are copied, but the target's two new filters are checked and have no disable property in the saved MLT. The source retains disable=1 on each filter, and History records Paste filters.

**Affected Workflow and User Impact:**

Pasting a complete filter set can unexpectedly activate effects the editor intentionally disabled, changing the target clip.

**Reproducibility:**
  Consistently reproducible

### BUG-025: Subtitle item actions remain unavailable after the first selection following a deletion

**Environment and Preconditions:**

Shotcut 26.11.17 at pinned commit f364d007c20eef30fbac975e808f89a636f09a93 on Ubuntu 22.04.3/Xorg. Open the attached MLT containing FIRST and MIDDLE in Subtitle Track 1; show the Subtitles dock.

**Steps to Reproduce:**

1. Select MIDDLE and click the minus button in the subtitle-item toolbar below the list. Confirm that MIDDLE disappears and History records Remove subtitle.
2. Click the remaining FIRST row once, then click that same subtitle-item minus button again.

**Expected Behavior:**

The newly selected FIRST row can be removed immediately, just as MIDDLE was.

**Basis for Expected Behavior:**

The Subtitles dock presents FIRST as selected and the same Remove Subtitle Item command applies to a selected row. The complete forum discussion confirms that the post-delete first-click disablement was unintended.

**Actual Behavior:**

FIRST is visibly selected after the click, but clicking Remove Subtitle Item leaves FIRST in the list and produces no new History entry. The preceding removal of MIDDLE through the same button succeeded. The observed command trace recorded completed Remove clicks at (200, 657) before and after the FIRST-row selection click at (136, 220); the observed dock and History states confirm the failed removal.

**Affected Workflow and User Impact:**

Sequential subtitle editing stalls after a deletion because the selected cue cannot be removed on the first selection.

**Reproducibility:**
  Consistently reproducible

### BUG-026: Undo after a video-mode change corrupts the timeline

**Environment and Preconditions:**

Shotcut 26.11.17 at pinned commit f364d007c20eef30fbac975e808f89a636f09a93 on Ubuntu 22.04.3/Xorg. Open the attached 25 fps MLT with two V1 color clips, one transition and a separate V2 clip. It was saved immediately after creating the transition through the GUI.

**Steps to Reproduce:**

1. Choose Settings > Video Mode > HD 1080p 30 fps and confirm the project-review warning.
2. Confirm that the transition is still present, then click Undo once and save the result as a new MLT.

**Expected Behavior:**

Changing Video Mode should invalidate the earlier Add transition Undo command, or the command should restore a coherent timeline without moving clips or inserting extra blanks.

**Basis for Expected Behavior:**

The complete forum discussion's maintainer reply says video-mode changes reload the project and invalidate Undo tracking; the intended behavior is to clear Undo history. The pre-mode saved project and pre-Undo 30 fps GUI establish the coherent baseline.

**Actual Behavior:**

Undo is still available and applies the old transition command. The saved result reorders V1 from producer0/tractor0/producer1 to tractor0/producer0/producer1, inserts a second blank on V2, and extends total duration from 6.680 s to 9.867 s; the GUI shows displaced timeline strips.

**Affected Workflow and User Impact:**

An editor can unintentionally alter clip placement and project length while using Undo after a frame-rate change.

**Reproducibility:**
  Consistently reproducible

### BUG-027: Export defaults to 9:16 for an exact 203:360 project aspect ratio

**Environment and Preconditions:**

Shotcut 26.11.17 at pinned commit f364d007c20eef30fbac975e808f89a636f09a93 on Ubuntu 22.04.3/Xorg. Open the attached test MLT profile derivative: 406x720, square pixels, exact display aspect ratio 203:360. The project itself contains only generated color clips.

**Steps to Reproduce:**

1. Select Timeline Output and open Properties; note Aspect ratio 203:360.
2. Open Export > Advanced > Video with the default mp4 settings and compare its aspect ratio to Output Properties.
3. As a control, manually enter 203 and 360 into the Export aspect-ratio fields.

**Expected Behavior:**

Export initially uses the project's exact 203:360 display aspect ratio without a mismatch warning.

**Basis for Expected Behavior:**

The complete forum discussion includes the maintainer's statement that Export should use the same aspect-ratio values displayed in Timeline Output Properties. The attached profile explicitly sets that value.

**Actual Behavior:**

Output Properties shows 203:360, while Export initially shows 9:16 and warns that the aspect ratio does not match the project Video Mode. Entering 203:360 manually removes the warning.

**Affected Workflow and User Impact:**

A valid nonstandard display ratio is silently replaced in export defaults, requiring a manual correction to avoid a possible aspect conversion.

**Reproducibility:**
  Consistently reproducible

### BUG-028: Opening a saved project starts the player at frame one

**Environment and Preconditions:**

Shotcut 26.11.17 at pinned commit f364d007c20eef30fbac975e808f89a636f09a93 on Ubuntu 22.04.3/Xorg. The attached Shotcut-saved 25 fps project has its first V1 clip beginning at frame zero.

**Steps to Reproduce:**

1. Open the attached MLT with File > Open and wait until its timeline is fully loaded; do not touch transport controls.
2. Read the player timecode, then click Skip to Beginning and read it again.

**Expected Behavior:**

A just-opened project starts at frame zero, 00:00:00.000.

**Basis for Expected Behavior:**

The first clip begins at zero in the saved project, the normal Skip to Beginning control reaches zero, and the complete forum discussion identifies frame-one startup as an unintended defect.

**Actual Behavior:**

The settled player initially reads 00:00:00.040, one frame at 25 fps. Clicking Skip to Beginning changes it to 00:00:00.000 on the same project.

**Affected Workflow and User Impact:**

Frame-accurate inspection of the opening frame requires an extra transport action after every affected project open.

**Reproducibility:**
  Consistently reproducible

### BUG-029: 10-bit H.264 export keeps a hardware encoder instead of selecting x264 fallback

**Environment and Preconditions:**

The pinned Shotcut GUI used Native 10-bit processing and the same ten-second 1920x1080 color timeline for both H.264 MP4 exports. The owned t3.2xlarge has no CUDA GPU; that limits interpretation of the failed hardware job.

**Steps to Reproduce:**

1. In Export > Advanced, select H.264 High Profile and set pix_fmt=yuv420p10le, vprofile=high10. Leave Use hardware encoder off, export, and inspect the generated job and file with ffprobe.
2. Enable Use hardware encoder, use the compatible hardware profile high and 10-bit p010le format, then export the same timeline. Inspect the generated job MLT, Jobs status, and output with ffprobe.

**Expected Behavior:**

For a 10-bit H.264 request, enabling hardware encoding selects software x264 as the fallback and produces a valid High 10 H.264 file.

**Basis for Expected Behavior:**

The saved Shotcut v26.6.25 release note states that no H.264 hardware encoder supports 10-bit and that this case should use software x264. The unchecked control demonstrates that this fixed runtime can encode the requested format.

**Actual Behavior:**

The unchecked job used libx264 and yuv420p10le, completed, and ffprobe reported H.264 High 10 with yuv420p10le. The checked job used h264_nvenc and p010le instead of x264, failed with exit 11, and left a 48-byte MP4 without a moov atom. Replaying its generated MLT reported Cannot load libcuda.so.1. The failed output is specific to this GPU-less guest; the missing fallback selection is visible in the job MLT.

**Affected Workflow and User Impact:**

On the tested fixed runtime, the hardware-checked route did not deliver the requested 10-bit H.264 file, while the unchecked route did. The generated job requires a hardware encoder even though the documented fallback is software x264.

**Reproducibility:**
  Consistently reproducible

### BUG-030: Playlist Add Files silently omits an MP3 whose filename contains a pipe

- Environment and Preconditions:
  Shotcut 26.11.17, f364d007c20eef30fbac975e808f89a636f09a93, Ubuntu/Xorg GUI

- Steps to Reproduce:

  1. In a user-writable working folder, make two byte-identical copies of /opt/swe-gui/fixtures/shotcut/shotcut/sample.mp3 named literally foo | bar.mp3 and foo-bar.mp3 (quote the complete filename in shell commands). Both copies use the packaged audio bytes. Create separate empty Shotcut projects for the following target/control selections.
  2. In separate empty projects, use Playlist Add files to playlist for byte-identical foo | bar.mp3 and foo-bar.mp3 through the Qt file picker.

- Expected Behavior:
  The selected readable MP3 should appear in the Playlist, or the application should explain why it cannot be added.

- Basis for Expected Behavior:
  The byte-identical plain-name MP3 succeeded through the same dialog and command.

- Actual Behavior:
  The pipe-named MP3 did not appear in Playlist or History with the selected path confirmed in the picker. The plain-name control added one Playlist item and History recorded Insert playlist item 1.

- Affected Workflow and User Impact:
  The chosen clip is unavailable in Playlist, and the add action produces neither an item nor a History insertion.

- Reproducibility:
  Consistently reproducible
