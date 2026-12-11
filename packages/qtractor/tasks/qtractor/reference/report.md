# Bug QA Report

## Basic Information

- Software Under Test: Qtractor
- Software Version: Qtractor 1.6.5, pinned commit 257def3e4cf7d0a3a132514fb9f1ee46426b7683
- Shared Test Environment: Shared fixed build: Qtractor 1.6.5 at commit 257def3e4cf7d0a3a132514fb9f1ee46426b7683, Qt 6.7.2 (xcb), JACK 1.9.20 on Ubuntu 22.04.3 LTS x86_64/GNOME Xorg.

## Bug List

### BUG-001: Delete key leaves two selected Files-pane audio entries in place

- Environment and Preconditions:
  Qtractor 1.6.5 was open on the Audio tab of its Files pane. Two 87 KiB WAV copies of the same ordinary tone, 0024-tone-a.wav and 0024-tone-b.wav, had been added as distinct entries and both were visibly selected with Ctrl-click.

- Steps to Reproduce:
  1. Select both WAV entries in the Files pane, keeping focus on that pane.
  2. Press the keyboard Delete key and observe the selected list for about one second.

- Expected Behavior:
  The selected Files-pane entries are removed or a clear confirmation for the selected set appears.

- Basis for Expected Behavior:
  The Files-pane context menu exposes an enabled Remove command for the same selection and labels its shortcut Del; using that command produced a two-item removal confirmation.

- Actual Behavior:
  The two entries remained selected after Delete, and no confirmation appeared; the before and after desktop captures are byte-identical. As a control, context-menu Remove displayed 'About to remove 2 file item(s). Are you sure?' and emptied the Files pane after confirmation. The WAV files themselves remained on disk.

- Affected Workflow and User Impact:
  The observed keyboard route cannot clear a selected set from the Files pane. The mouse context-menu route remains usable; no audio-file deletion or data loss was observed.

- Reproducibility:
  Consistently reproducible

### BUG-002: LV2 Rescan misses plugins installed while Qtractor remains open

- Environment and Preconditions:
  Pinned Qtractor 1.6.5 was running on Ubuntu 22.04.3 with its LV2 plugin catalog populated. Invada Studio Plugins LV2 1.2.0+repack0-8build1 was installed in /usr/lib/lv2/invada.lv2 while that process remained open.

- Steps to Reproduce:
  1. Open a track's mixer Add Plugin dialog, select LV2 and click Rescan after installing Invada.
  2. Wait 12 seconds for Rescan to settle, then filter the plugin list for Invada.
  3. Exit Qtractor normally, launch the same pinned build, create an audio track, and filter the Add Plugin LV2 list for Invada again.

- Expected Behavior:
  Rescan discovers the newly installed compatible Invada LV2 plugins in the running process.

- Basis for Expected Behavior:
  The Add Plugin dialog exposes a Rescan command, and a fresh process listed the same installed LV2 bundle through that dialog without a fixture or path change.

- Actual Behavior:
  The in-process Rescan left the Invada-filtered list empty after settling. A fresh launch listed Invada Compressor, Delay Munge and other Invada LV2 plugins. The Qtractor binary hash was unchanged.

- Affected Workflow and User Impact:
  The observed LV2 plugins were unavailable for insertion until Qtractor restarted.

- Reproducibility:
  Consistently reproducible

### BUG-003: Mixer track fader Automation remains enabled after a disable selection

- Environment and Preconditions:
  Pinned Qtractor 1.6.5 on Ubuntu 22.04.3/Xorg with a MIDI track open in the real Mixer. The track fader context menu initially showed Automation unchecked.

- Steps to Reproduce:
  1. Right-click the MIDI track fader and select Automation to enable it.
  2. Reopen the same menu and confirm Automation is checked.
  3. Select Automation again to turn it off, then reopen the menu.

- Expected Behavior:
  Automation becomes unchecked and stays off until the user enables it again.

- Basis for Expected Behavior:
  The fader menu presents Automation as a checkbox, and its first selection changed the visible state from unchecked to checked.

- Actual Behavior:
  The enable selection visibly checked Automation. After selecting the same item to disable it, the menu closed, but reopening still showed it checked. A further selection and reopen again showed it checked.

- Affected Workflow and User Impact:
  The observed context-menu route could not leave this track fader's Automation option off.

- Reproducibility:
  Consistently reproducible

### BUG-004: Copying an audio clip changes its Linear fades to Quadratic curves

- Environment and Preconditions:
  Qtractor 1.6.5 on Ubuntu 22.04.3/GNOME Xorg had a one-second tone.wav clip in garden.qtr. In Clip Properties, Fade In and Fade Out were each set to 00:00:00.200 and Linear.

- Steps to Reproduce:
  1. Open the source clip's Properties and confirm both 0.200-second fades use Linear.
  2. Copy the clip with Ctrl+C, set the playhead to bar 3 and paste with Ctrl+V.
  3. Open Properties for the pasted clip and compare its fade curves.

- Expected Behavior:
  The pasted clip keeps Linear for both fade curves.

- Basis for Expected Behavior:
  The source clip's properties explicitly stored Linear for both curves; a clip copy should retain those authored settings.

- Actual Behavior:
  The pasted clip kept both 0.200-second fade durations, but its Fade In was Quadratic 2 and Fade Out was Quadratic 3. The second clip and its ordinary waveform were visible in the arranger.

- Affected Workflow and User Impact:
  Copying the clip changes its fade envelope, requiring the user to reset both curves manually to preserve the intended transition.

- Reproducibility:
  Consistently reproducible

### BUG-005: Pasting stereo audio into a mono clip editor closes Qtractor

- Environment and Preconditions:
  Pinned Qtractor 1.6.5 on Ubuntu 22.04.3/GNOME Xorg with a native two-track session. stereo.wav is two-channel 48 kHz and mono.wav is one-channel 48 kHz; both are opened as audio clips. The source interval is copied in the stereo audio editor.

- Steps to Reproduce:
  1. Open the stereo clip editor, select a visible interval and copy it with Ctrl+C.
  2. Open the mono clip editor; confirm Edit > Paste is enabled despite the channel-count mismatch.
  3. Choose Paste and click inside the mono editor to commit the floating preview.

- Expected Behavior:
  The target editor either accepts a valid paste or rejects an incompatible one without closing Qtractor or losing the session.

- Basis for Expected Behavior:
  A normal edit should not terminate the application. In the same pinned GUI, a stereo-to-stereo paste control completed and Qtractor remained open; the channel mismatch is an input difference, not a reason to close the editing session.

- Actual Behavior:
  Paste was enabled in the mono editor. After clicking to commit, the Qtractor window disappeared and no Qtractor process remained. Relaunching the same fixed binary and repeating the mismatched action gave the same result. The original stereo and mono WAV hashes stayed unchanged. No core dump or termination signal was identified.

- Affected Workflow and User Impact:
  An apparently available audio edit can close the session and risk unsaved work. The original audio inputs were intact in the observed trials.

- Reproducibility:
  Consistently reproducible

### BUG-006: A full-length fade handle at a trimmed clip edge cannot be dragged normally

- Environment and Preconditions:
  Qtractor 1.6.5 at fixed commit 257def3e4 was running on Ubuntu 22.04.3/Xorg with JACK. The supplied native target QTR was saved from a real edge resize of a 44.1 kHz source tone in a 48 kHz Qtractor session: its clip length and fade-in are both 12,000 frames. Use horizontal zoom 360; the matched control differs only by a 6,000-frame fade-in.

- Steps to Reproduce:
  1. Open fade-boundary-zoom-before.qtr and inspect the audio clip and its full-length fade-in at zoom 360 (or open fade-boundary-zoom-exact.qtr, which saves that zoom).
  2. Try to drag the fade-in handle left from the clip's top-right edge. In the archived 1920x1080 layout, x=666,y=227 had no effect; starting just inside at x=662,y=227 and dragging left selected clip trim.
  3. Save the target session and compare its clip length and fade-in length with the supplied target result QTR.
  4. For a matched control, open fade-boundary-zoom-control.qtr, whose only content change is a 6,000-frame fade-in. At the same zoom, drag the interior fade-in handle right from approximately x=638,y=227 to x=654,y=227 and save.

- Expected Behavior:
  After an edge resize, the fade handle remains inside the clip and edits fade duration without altering the clip's audio length.

- Basis for Expected Behavior:
  The same fixed GUI's matched interior-handle control edits the fade-in while retaining the clip's 12,000-frame length. A fade-duration gesture should not silently perform a clip trim on the otherwise matching target.

- Actual Behavior:
  The full-length fade target offered no normal interior handle. The exact edge attempt left the QTR at 12,000-frame clip and fade-in; the near-edge drag instead saved a 6,000-frame clip and 6,000-frame fade-in. The matched control saved a 12,000-frame clip and a fade-in changed from 6,000 to 10,425 frames. The application did not exit.

- Affected Workflow and User Impact:
  The apparent fade edit can trim the audio clip, changing its duration and alignment. A user must first create room inside the clip or use another edit route to reach the fade safely.

- Reproducibility:
  Consistently reproducible

### BUG-007: Updating a Tempo Map marker reverts after adding a later marker or navigating

- Environment and Preconditions:
  Pinned Qtractor 1.6.5 on Ubuntu 22.04.3/Xorg with an imported 15-track MIDI session. Initially, Tempo Map has bar 1 at 246 BPM, an existing bar-9 marker, and bar 20 at 210 BPM; bar 30 is not yet present. The bar-9 edit and bar-30 addition occur in the steps below.

- Steps to Reproduce:
  1. In Tempo Map, select bar 9, enter 180 BPM and click Update; confirm the row shows 180.
  2. Add the bar-30 marker at 190 BPM and inspect bar 9 again.
  3. Restore bar 9 to 180 with Update, close the dialog, navigate the timeline without editing tempo, and reopen Tempo Map.

- Expected Behavior:
  The edited bar-9 marker retains 180 BPM until explicitly edited again.

- Basis for Expected Behavior:
  Update visibly commits 180 BPM, and other marker values persist; navigation should leave authored marker values intact.

- Actual Behavior:
  Bar 9 returned to 246 BPM after the later marker was added and again after the dialog was closed and the timeline navigated. The saved native session also records bar 9 at 246 BPM while bars 20 and 30 retain 210 and 190 BPM.

- Affected Workflow and User Impact:
  An authored tempo marker can change without a direct edit, altering the session's tempo map.

- Reproducibility:
  Consistently reproducible

### BUG-008: Audio editor offers MP3 Save As but creates no revision file

- Environment and Preconditions:
  Pinned Qtractor 1.6.5 on Ubuntu 22.04.3/Xorg. An eight-second CBR MP3 is imported into a named session and opened in the audio clip editor. A separate named session with an eight-second WAV is the control.

- Steps to Reproduce:
  1. Open the imported MP3 clip's audio editor and choose File > Save As.
  2. Accept the suggested tone_8s_cbr192-1.mp3 path without changing its suffix, then inspect the session directory and saved media reference.
  3. In a separate named session, perform the same Save As action on the WAV control and inspect its output.

- Expected Behavior:
  The offered default Save As path produces a usable revised file, or the editor clearly rejects the unsupported output.

- Basis for Expected Behavior:
  The dialog offers an MP3 revision filename. The same editor's WAV path writes a valid revised file and updates the native session reference.

- Actual Behavior:
  Accepting the suggested MP3 filename closed the dialog but created no revision file; the native session remained linked to the original MP3. The WAV control produced a 1,536,044-byte RIFF PCM output and linked it from the saved session.

- Affected Workflow and User Impact:
  A user can believe an MP3 audio-editor revision was saved when no new media file exists.

- Reproducibility:
  Consistently reproducible

### BUG-009: VBR MP3 import truncates the arranged clip to under five seconds

- Environment and Preconditions:
  Pinned Qtractor 1.6.5 on Ubuntu 22.04.3/Xorg. The target is an eight-second VBR MP3; an equal-duration CBR MP3 is imported in a separate fresh Qtractor process. Both decode independently to 384,000 PCM frames.

- Steps to Reproduce:
  1. Import the VBR MP3 into an empty audio track and inspect the initial clip extent and audio editor range.
  2. Save and reopen the native session, then inspect its clip end and media reference.
  3. In a separate fresh process, import the equal-duration CBR MP3 and inspect its corresponding extent.

- Expected Behavior:
  The imported clip exposes the full eight-second decodable source interval for arranging and editing.

- Basis for Expected Behavior:
  Independent decoding gives 384,000 frames for both inputs, and the equal-duration CBR control spans about eight seconds in Qtractor.

- Actual Behavior:
  The VBR target became a 234,125-frame (4.877-second) clip; its editor and reopened native session retained that end. The CBR control became a 387,150-frame (8.065-second) clip. The VBR clip excludes more than three seconds of valid source audio from its arranged extent.

- Affected Workflow and User Impact:
  The user cannot arrange or edit the excluded tail as part of the imported VBR clip.

- Reproducibility:
  Consistently reproducible
