# Bug QA Report

## Basic Information

- Software Under Test: MusE Sequencer
- Software Version: MusE 4.3.0 at assigned source commit 8d1030d2fe2c57eae4d6316e79d86d4a147778e6; isolated plugin-enabled stages use the same source pin.
- Shared Test Environment: Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic x86_64, Qt 5.15.3 and JACK 1.9.20. GUI runs used the original GNOME/Xorg desktop and isolated Xvfb/Plasma or Cinnamon sessions as specified per finding; audio drivers and plugin prerequisites varied by test. All findings below use real fixed-pin MusE runtime observations.

## Bug List

### BUG-001: Dragging the lower separator of the final arranger track leaves its height unchanged

- Environment and Preconditions:
  MusE 4.3.0 was open in the arranger with Track 5 as the final visible track, about 24 pixels high, and Track 4 directly above it. The final row's lower separator was visible near screen y=419.

- Steps to Reproduce:
  1. In the arranger, grab Track 5's lower separator near (325, 419) and drag it downward to about (325, 469), then release.
  2. Compare by dragging Track 4's lower separator near (330, 345) downward to about (330, 390) with the same pointer action.

- Expected Behavior:
  The final track should grow vertically when its lower separator is dragged, as the preceding track does.

- Basis for Expected Behavior:
  The adjacent Track 4 lower separator responded to the same drag by increasing that track's height; the final row exposes the corresponding resize separator.

- Actual Behavior:
  After the target drag, Track 5 remained about 24 pixels high and its bottom boundary stayed near y=419. The comparison drag expanded Track 4 to roughly 70 pixels; the status bar identified a track-height drag.

- Affected Workflow and User Impact:
  In this layout, the final arranger track cannot be enlarged from its lower separator, limiting space for detailed editing of that track.

- Reproducibility:
  Consistently reproducible

### BUG-002: GM Patch popup clips its lower categories on a 640x360 display and does not scroll

- Environment and Preconditions:
  MusE 4.3.0 was running on the shared Xorg desktop with a MIDI track selected and its inspector Patch field available. Xrandr set the display to 640x360 for the target action; the same menu was first opened at 1920x1080 as a control.

- Steps to Reproduce:
  1. At 1920x1080, select a MIDI track and click the inspector Patch field; observe the GM category menu through Special FX.
  2. Close the menu, set the Xorg display to 640x360, and click the same Patch field.
  3. Scroll down five wheel increments inside the menu and inspect which lower categories can be reached.

- Expected Behavior:
  All categories in the Patch menu should remain reachable when the popup is taller than the screen, for example by splitting into columns or scrolling.

- Basis for Expected Behavior:
  The same MusE Patch menu at 1920x1080 contains Synth Pad, Synth FX, Ethnic, Percussive and Special FX after Synth Lead. MusE exposes the Patch control for selecting these categories; the subsequent fix commit 1ba918ffc0ba35e7ee0da9a51cf9c5b97020b061 explicitly describes correcting large popup menus that failed to split.

- Actual Behavior:
  At 640x360, the popup runs from near y=125 to the bottom edge and stops visibly after Synth Lead. None of the five later categories appears; five downward wheel increments left that range unchanged. At 1920x1080 all categories were visible.

- Affected Workflow and User Impact:
  The selected MIDI track cannot access the lower GM patch categories through this pointer menu or mouse wheel at the tested small display size.

- Reproducibility:
  Consistently reproducible

### BUG-003: Choosing gzip compressed project Save As closes the dialog without creating a project file

- Environment and Preconditions:
  MusE 4.3.0 was open on the shared Ubuntu/Xorg desktop with one MIDI track and a part containing three C4 notes. MusE's project folder under /home/qa/MusE was writable. The application offered gzip compressed med Files (*.med.gz) in Save As.

- Steps to Reproduce:
  1. With the MIDI project open, choose File > Save As, select gzip compressed med Files (*.med.gz), enter qa-0492-current and a project description, then confirm the Create Project dialog.
  2. Inspect the resulting project folder and window title. Save the same song with the uncompressed med Files (*.med) option as qa-0492-plaincontrol; inspect the file and title as a control.
  3. From the saved plain project, choose File > Save As again, select the gzip compressed filter, enter qa-0492-gzip-from-plain, and click Save. Repeat using the explicit filename qa-0492-explicit.med.gz; inspect the folder after each attempt.

- Expected Behavior:
  Each confirmed gzip Save As should create a .med.gz project file containing the track and notes, or visibly report that saving failed.

- Basis for Expected Behavior:
  MusE advertises gzip compressed med Files (*.med.gz) as a Save As format. The same project and writable folder save successfully as an uncompressed .med file; a confirmed Save As command should produce its selected output or report an error.

- Actual Behavior:
  The gzip Create Project dialog closed but left an empty folder and the title untitled <unsaved changes>. The plain control produced a 33,501-byte qa-0492-plaincontrol.med and updated the title. Both subsequent gzip Save As dialogs closed without an error or a .med.gz file; the title stayed qa-0492-plaincontrol. A directory inventory at 06:28:53 UTC contained only the plain .med file.

- Affected Workflow and User Impact:
  Selecting the advertised compressed project format silently leaves no project file, so changes the user expects to have saved can remain unprotected.

- Reproducibility:
  Consistently reproducible

### BUG-004: Mastertrack List reverts a noninitial time-signature position edit

- Environment and Preconditions:
  MusE 4.3.0 at commit 8d1030d2fe2c57eae4d6316e79d86d4a147778e6 was running on the assigned Ubuntu 22.04.3/Xorg desktop. In a disposable song, the Mastertrack List showed a committed 3/4 TimeSig event at bar 10 and a 179 BPM tempo event at bar 18.

- Steps to Reproduce:
  1. In Mastertrack Graphic, place the cursor at bar 10, use Mastertrack List > Signature to add a 3/4 event, and press Enter to commit it; verify it remains at 0010.01.000.
  2. Select that TimeSig row, click Position, press Home then Up so the inline field reads 0011.01.000, and press Enter. Repeat once.
  3. For a control in the same list, select the 179 BPM tempo event at bar 18, click Position, press Home then Up to 0019.01.000, and press Enter.

- Expected Behavior:
  The noninitial TimeSig moves to bar 11 when its Position change is committed, as the same editor moves the tempo event one bar.

- Basis for Expected Behavior:
  The list exposes Position editing for the selected TimeSig. A noninitial signature variation at bar 10 had been committed, and the identical Position workflow committed the tempo control from bar 18 to 19. Issue #208 also describes a user trying to increment a new TimeSig's bar field.

- Actual Behavior:
  The TimeSig inline field displayed 0011.01.000 before commit, then reverted to 0010.01.000 after Enter; the 3/4 event remained in the list. The tempo control committed at 0019.01.000, with the graph boundary moving accordingly.

- Affected Workflow and User Impact:
  Meter changes cannot be repositioned through this exposed editor in the tested workflow, forcing a user to recreate the event at the intended bar.

- Reproducibility:
  Consistently reproducible

### BUG-005: Each MIDI reimport appends a NUL byte to Meta event payloads

- Environment and Preconditions:
  MusE 4.3.0 at commit 8d1030d2fe2c57eae4d6316e79d86d4a147778e6 ran on the assigned Ubuntu 22.04.3/Xorg desktop. A disposable MIDI part contained GUI-created Meta type 0 (Sequence Number) payload 41 42 and type 2 (Copyright) payload 43 44, plus CC21 and notes. MusE's pre-import export 0196-before.mid contained both two-byte payloads; its native med save/reopen left that export byte-identical.

- Steps to Reproduce:
  1. Create those two Meta events with two-byte hexadecimal payloads in the Event List, then export the song through File > Export Midi File; confirm FF 00 02 41 42 and FF 02 02 43 44 in the MIDI file.
  2. Use File > Import Midi File, choose Replace, select that exported file, open the imported part's Event List, and export MIDI again.
  3. Repeat the same Replace import with the first re-export, inspect Event List, and export a second time. Compare both Meta payload lengths and bytes with the original file.

- Expected Behavior:
  A MIDI export/import/export round trip preserves each Meta event's payload bytes and length.

- Basis for Expected Behavior:
  The GUI-created events and native-project control retain exact two-byte payloads. MIDI Meta lengths delimit content, and the same GUI import/export workflow can round-trip notes and CC21 without adding bytes to those event values. Type 0 Sequence Number is defined as a two-byte Meta payload.

- Actual Behavior:
  Both Meta events survived import, but the first Event List showed Len 3 with one trailing 0x0; exported MIDI contained FF 00 03 41 42 00 and FF 02 03 43 44 00. After importing that export, both rows showed Len 4 with two trailing 0x0 bytes; the second export contained FF 00 04 41 42 00 00 and FF 02 04 43 44 00 00. CC21 and notes remained visible.

- Affected Workflow and User Impact:
  Exchanging MIDI through MusE silently alters Meta content on each import; the Sequence Number event also acquires an invalid length, and repeated round trips accumulate corruption.

- Reproducibility:
  Consistently reproducible

### BUG-006: Bar-snap copy collapses the relative timing of selected MIDI parts

- Environment and Preconditions:
  Pinned MusE 4.3.0 on Ubuntu 22.04.3/Xorg. Open the included 0136-offset-parts.med fixture: its two MIDI parts on separate tracks start at ticks 1536 and 1632, one sixteenth note (96 ticks) apart at division 384. Set arranger Snap to Bar and select both parts using a click followed by Ctrl+click.

- Steps to Reproduce:
  1. With both original parts selected and Bar snap active, Ctrl-drag one selected part from bar 2 to bar 7 so the two-part selection is copied together; save the project and inspect the copied part start ticks.
  2. Undo the copy, select both original parts again, change Snap to 1/16, repeat the same Ctrl-drag to bar 7, and save as a control. Compare the two copied part start ticks.

- Expected Behavior:
  The copied group should retain the originals' 96-tick relative offset when its placement is snapped to a bar.

- Basis for Expected Behavior:
  The two original parts have a confirmed 96-tick offset. Issue #179 explicitly asks that relative positions within a multi-part selection survive cloning/copying. The 1/16-snap control in the same GUI preserves that offset.

- Actual Behavior:
  The Bar-snap output contains two copies both starting at tick 9216; their relative offset becomes zero. In the 1/16 control, the copies start at ticks 9216 and 9312, retaining the 96-tick offset. The native project files show the two original and two copied parts in each case.

- Affected Workflow and User Impact:
  Copying a grouped arrangement at coarse snap can silently alter the timing between tracks, requiring manual repair of the copied parts.

- Reproducibility:
  Consistently reproducible

### BUG-007: Toggle Track Heights leaves visible rows small when synth tracks are hidden

- Environment and Preconditions:
  MusE 4.3.0 at commit 8d1030d2fe2c57eae4d6316e79d86d4a147778e6 on Ubuntu 22.04/Xorg. An unsaved song has four non-synth rows and three SimpleDrums synth rows, all about 24 px high.

- Steps to Reproduce:
  1. In the arranger toolbar, turn off Show synth tracks so the three SimpleDrums rows disappear.
  2. Choose Display > Toggle Track Heights and inspect the remaining visible rows.
  3. Turn Show synth tracks back on and choose the same Display command; observe the rows enlarge. Choose it again to restore small rows.
  4. Hide synth tracks again and repeat the Display command twice, inspecting after each invocation.

- Expected Behavior:
  The visible non-synth rows enlarge when Toggle Track Heights is selected, regardless of the synth-track visibility filter.

- Basis for Expected Behavior:
  The command is offered with the synth filter enabled or disabled. In the same song, showing synth tracks makes the identical command enlarge the visible rows; issue #1111 reports this hidden/show distinction.

- Actual Behavior:
  With synth tracks hidden, the visible rows stayed about 24 px high on the initial toggle and on two later hidden-state toggles. Showing synth tracks let the command enlarge all rows to about 100 px; the next invocation shrank them again.

- Affected Workflow and User Impact:
  A user who hides synth rows to preserve arranger space must reveal them to enlarge the remaining tracks with this command.

- Reproducibility:
  Consistently reproducible

### BUG-008: FluidSynth instance count stays at two after one of two synth tracks is deleted

- Environment and Preconditions:
  An isolated same-pin FluidSynth MESS module is available; a blank song has two FluidSynth synth tracks. The MESS module is built from the assigned MusE pin; no SoundFont is required for the instance-count comparison.


- Steps to Reproduce:
  1. Add two FluidSynth synth tracks and check the Instances column in MIDI Ports/Soft Synths.
  2. Delete FluidSynth-0 through its track context menu, then reopen MIDI Ports/Soft Synths and compare the remaining device rows with the count.

- Expected Behavior:
  The Instances count should fall from two to one when only FluidSynth-1 remains.

- Basis for Expected Behavior:
  The same dialog initially reports two for two actual instances; after deletion the usable-device list and arranger each retain only one.

- Actual Behavior:
  Before deletion the list showed FluidSynth Instances=2 with FluidSynth-0 and FluidSynth-1. After deleting FluidSynth-0, the arranger and usable-device list retained only FluidSynth-1, but the available-synthesizer Instances column still displayed 2. The claimed stale count was reproduced in this route.

- Affected Workflow and User Impact:
  A stale count misstates available synth instances while arranging and routing MIDI.

- Reproducibility:
  Consistently reproducible

### BUG-009: A newly drawn MIDI part retreats on release in the mixed-meter fixture

- Environment and Preconditions:
  The same-pin GUI has a 3/4 first bar, 4/4 from bar 2, and a guitar MIDI track; an all-4/4 project is the control.

- Steps to Reproduce:
  1. In the provided 3/4-to-4/4 fixture, draw a new guitar MIDI part from bar 2 toward the visible right endpoint with the Pencil tool.
  2. Release the pointer, save the native project and inspect the part position and length.
  3. Repeat the fresh-part gesture in the all-4/4 control project.

- Expected Behavior:
  The newly drawn part should retain the right endpoint shown while the Pencil drag is held.

- Basis for Expected Behavior:
  The held endpoint reached the intended ruler position; the control saved a 3072-tick part, while the mixed-meter release saved a 2880-tick part, a difference of 192 saved ticks.

- Actual Behavior:
  All three existing parts extended to saved length 3072 ticks in the mixed-meter fixture, so the existing-part expansion subclaim did not reproduce. For a fresh guitar part, the held Pencil edge reached the target ruler position, but on release its edge retreated. The fixed-pin GUI-saved native project has guitar pos=576,len=2880; the drum and bass parts remain pos=576,len=3072. The all-4/4 fresh-part control has pos=768,len=3072. The 192 difference is in saved ticks; no musical-unit conversion is inferred. Existing parts expanded correctly in this fixture.


- Affected Workflow and User Impact:
  The newly drawn guitar part does not retain the endpoint the user held in this mixed-meter fixture.

- Reproducibility:
  Consistently reproducible

### BUG-010: Transport stops before the end of imported audio after tempo rises with Master disabled

- Environment and Preconditions:
  A six-minute 44.1 kHz PCM is imported into a 120 BPM song; Master is disabled before changing tempo to 170 BPM. The audio backend is DummyAudio.


- Steps to Reproduce:
  1. Observe the song Length and wave-part endpoint before the tempo change.
  2. Raise the tempo with Master disabled and play from near bar 177 toward the visible end.
  3. Compare the transport stop with the imported part endpoint in Wave Editor.

- Expected Behavior:
  Transport and song Length should still allow the remaining imported audio to be traversed.

- Basis for Expected Behavior:
  The imported part extended to bar 256 in Wave Editor, while song Length stayed at 181 and transport stopped at that boundary.

- Actual Behavior:
  Bars stayed 181 after the tempo change while Wave Editor labeled the imported part (1-256). Transport advanced from bar177 through bar180, then stopped and returned to bar177 instead of traversing the remaining part. This is a GUI transport/Length observation.

- Affected Workflow and User Impact:
  The later portion of the imported audio cannot be reached by normal playback in this setup.

- Reproducibility:
  Consistently reproducible

### BUG-011: Drum-track recording omits CC4 events accepted by an ordinary MIDI track

- Environment and Preconditions:
  A test virtual JACK MIDI source sends the same channel-0 CC4 stream to an armed ordinary MIDI track and an armed Drum track.

- Steps to Reproduce:
  1. Record CC4 values 20 and 100 on the ordinary MIDI track and inspect native events.
  2. Repeat the same source and route on the Drum track, then record note 38 as an input-path control.
  3. Compare the saved native event lists and independent MIDI input monitor.

- Expected Behavior:
  Both track types should retain CC4 controller events delivered through the same accepted input route.

- Basis for Expected Behavior:
  The ordinary track saved both CC4 values and the Drum track saved the note control, proving that the input was active.

- Actual Behavior:
  The ordinary MIDI track saved controller type 1, controller 4, values 20 and 100 at ticks 9640 and 10024. The Drum track saved note 38 from the same channel-0 input, but its recording part and native event list contained no CC4 after the channel-0 CC4=20/100 stream. A channel-10 CC4 stream likewise produced no Drum controller events. This matches the MIDI-versus-Drum omission in the local virtual-input contract.

- Affected Workflow and User Impact:
  Drum-track recordings lose the tested foot-controller data while ordinary MIDI recording retains it.

- Reproducibility:
  Consistently reproducible

### BUG-012: Closing the DeicsOnze GUI leaves its GUI toggle checked

- Environment and Preconditions:
  The bundled DeicsOnze synth is instantiated from MIDI Ports/Soft Synths and its GUI-column toggle opens the plugin GUI.

- Steps to Reproduce:
  1. Toggle the DeicsOnze GUI on and close its window using xdotool windowclose.
  2. Inspect the GUI-column checkbox after the plugin window disappears.
  3. Click the remaining checked box once and observe whether it reopens.

- Expected Behavior:
  The GUI toggle should reflect that the plugin GUI window is closed.

- Basis for Expected Behavior:
  The checkbox remained checked after the window disappeared; the next click unchecked it rather than reopening the GUI.

- Actual Behavior:
  The DeicsOnze GUI window disappeared after xdotool windowclose, while its GUI-column checkbox remained checked. The next click unchecked it and did not reopen the GUI. The observed failure is the stale checkbox state following the xdotool windowclose action.

- Affected Workflow and User Impact:
  The stale toggle state makes the first subsequent click ineffective for opening the synth GUI.

- Reproducibility:
  Consistently reproducible

### BUG-013: Normalize Selection unexpectedly exits MusE on a six-minute wave

- Environment and Preconditions:
  A test six-minute PCM is loaded in the fixed-pin Wave Editor, with the application running normally before processing.

- Steps to Reproduce:
  1. Select a short interval of the long wave and invoke Functions > Normalize Selection.
  2. Relaunch, import the same wave into a saved song, select the full wave and invoke the same command.
  3. Check the process and source WAV after each action.

- Expected Behavior:
  Normalize Selection should process the selected audio and keep the editor running, or report an error.

- Basis for Expected Behavior:
  The same source WAV was loadable before both actions; its size and modification time stayed unchanged after MusE disappeared.

- Actual Behavior:
  MusE PID 219904 disappeared after Normalize on the short interval. Fresh PID 227085 also disappeared after Normalize on the full six-minute segment, leaving only the desktop. The source WAV retained its original 31,752,078-byte size and 05:35 modification time. The crash is not long-only; no exit signal or root cause was captured.

- Affected Workflow and User Impact:
  The editor closes unexpectedly during a routine audio edit, risking unsaved project work.

- Reproducibility:
  Consistently reproducible

### BUG-014: SimpleDrums loses the missing sample path without an error on project reopen

- Environment and Preconditions:
  A test WAV is loaded into SimpleDrums slot 1 and the MusE project is saved with that path.

- Steps to Reproduce:
  1. Save the project with the sample present, close MusE and move the sample away.
  2. Reopen the saved project and inspect slot 1 and visible error prompts.
  3. Restore the same WAV path and reopen the project as a control.

- Expected Behavior:
  A missing sample should be reported with its saved path so the user can locate or replace it.

- Basis for Expected Behavior:
  The control reopen with the path restored displayed the filename; only the missing-file reopen left the slot blank.

- Actual Behavior:
  With the sample missing, the project opened and SimpleDrums slot 1's filename field was blank, with no visible missing filename or error prompt. With the original path restored, the same saved project showed 0239-sample.wav in slot 1. This establishes the missing-file feedback failure at the GUI level.

- Affected Workflow and User Impact:
  A moved sample appears silently absent, leaving the user without the original path to repair the project.

- Reproducibility:
  Consistently reproducible

### BUG-015: Cancelling a different-rate WAV drop leaves an empty Wave track

- Environment and Preconditions:
  MusE and JACK run at 44.1 kHz; a valid two-second 48 kHz PCM is available in a file manager and the arranger has no Wave track.

- Steps to Reproduce:
  1. Drag the 48 kHz WAV from the file manager onto empty arranger canvas.
  2. Observe the real Import Wavefile rate dialog and click Cancel.
  3. Inspect the arranger and responsiveness; accept the same file through the converter on the resulting track as a validity control.

- Expected Behavior:
  Cancelling import should leave the song without a new Wave track or audio part.

- Basis for Expected Behavior:
  The same WAV imported successfully when accepted; the cancelled import had created a track before the rate decision.

- Actual Behavior:
  The initial drop created Wave Track 1 before presenting the sample-rate decision. Cancel closed the dialog without importing any part, but the new empty Wave Track 1 remained in the arranger and MusE stayed responsive. Accepting the same file through the converter on that track created a visible audio part. The different-sample-rate import leaves an empty track after Cancel. A same-rate direct import does not present a cancelable dialog.

- Affected Workflow and User Impact:
  A cancelled file drop leaves an unwanted empty track that users must remove manually.

- Reproducibility:
  Consistently reproducible

### BUG-016: Closing Vitalium native GUI crashes the fixed-pin MusE host

- Environment and Preconditions:
  Public DISTRHO-Ports Vitalium LV2 with its real X11UI is installed in a test prefix; the fixed-pin LV2/GTK2 MusE stage runs on Xvfb.

- Steps to Reproduce:
  1. Add Vitalium LV2 through the real Synth selector and open its rendered native GUI.
  2. Close that GUI with its normal titlebar button and check the MusE process.
  3. Repeat from a fresh MusE process and capture its exit status.

- Expected Behavior:
  Closing a plugin editor should leave MusE and the song running.

- Basis for Expected Behavior:
  The Vitalium UI rendered and MusE was live before each click; the second fresh process exited with status 139 after the ordinary GUI close.

- Actual Behavior:
  Vitalium native GUI rendered and MusE stayed live before the click. Clicking the GUI close button removed both the plugin and MusE windows, and the MusE process was absent three seconds later. The process exit status was 139 (SIGSEGV).

- Affected Workflow and User Impact:
  A normal plugin-editor close terminates the host, risking unsaved work.

- Reproducibility:
  Consistently reproducible

### BUG-017: Stop and immediate replay after loop laps misses a note at the loop start

- Environment and Preconditions:
  A saved native project has a C4 note at bar 1, JACK MIDI output connected to a test monitor and a bar-1-to-bar-9 loop.

- Steps to Reproduce:
  1. Play through at least one loop wrap, then stop during a later lap.
  2. Immediately play again and inspect the MIDI monitor for the start C4.
  3. Use Home/return-to-start and replay as a control.

- Expected Behavior:
  Restarting from the shown loop start should emit the first note as the baseline and Home control do.

- Basis for Expected Behavior:
  Baseline, loop laps and Home replay emitted the C4 Note On/Off; the immediate post-Stop replay emitted CC74 but no C4.

- Actual Behavior:
  The baseline and loop laps emitted C4 Note On 90 3c 5a and Note Off 80 3c 00 (monitor lines 64/66, 70/72 and 76/78). After stopping following wraps, immediate replay added CC74 events at lines 81-83 but no Note On or Off for the start C4. Explicit Home then replay emitted the same C4 Note On/Off at lines 88/90. The stopped screenshot appeared to show the red playhead at bar 1, so the observation proves a missed start note after this Stop/Play sequence, not a measured visible cursor displacement.

- Affected Workflow and User Impact:
  The next playback can omit the first note even though the transport appears to start at bar 1.

- Reproducibility:
  Consistently reproducible

### BUG-018: Mute Selection unexpectedly exits MusE near the end of a three-minute wave

- Environment and Preconditions:
  A test three-minute mono PCM is imported into a Wave track in the fixed-pin GUI.

- Steps to Reproduce:
  1. Open the part in the internal Wave Editor and select an interval near its end.
  2. Invoke Functions > Mute Selection and inspect the application process and source WAV.

- Expected Behavior:
  Mute Selection should silence the chosen interval and keep MusE open, or report an error.

- Basis for Expected Behavior:
  The wave loaded normally before the action and the original file size remained unchanged after the process disappeared.

- Actual Behavior:
  MusE PID 204590 exited during Mute Selection and the desktop remained. The source WAV remained 15,876,078 bytes.

- Affected Workflow and User Impact:
  The application closes during a near-end audio edit, potentially losing unsaved work.

- Reproducibility:
  Consistently reproducible

### BUG-019: Open with an empty recent-project list prompts to create an untitled directory

- Environment and Preconditions:
  Global Settings uses Start with last project and the task guest's projects list is empty; the configured projects base is /home/qa/MusE.

- Steps to Reproduce:
  1. Start a fresh fixed-pin MusE process with the empty recent-project list.
  2. Choose File > Open and observe the create-directory prompt.
  3. Cancel it and inspect the file dialog location.

- Expected Behavior:
  Open should present a file chooser in the configured project area without creating a new untitled project directory.

- Basis for Expected Behavior:
  The source issue describes the same create-directory prompt; the current GUI generated untitled_2 and then fell back to the app share directory.

- Actual Behavior:
  With the list empty, the fresh process opened an untitled_2 project. File > Open prompted to create the absent /home/qa/MusE/untitled_2/ directory. Canceling that prompt opened the file dialog in /opt/swe-gui/app/share/muse-4.3, not the configured /home/qa/MusE project base. This reproduces the source's unwanted create prompt and wrong fallback location, with a generated untitled_2 name rather than literal untitled.

- Affected Workflow and User Impact:
  Opening an existing project is interrupted by an unrelated directory-creation request and a misplaced file chooser.

- Reproducibility:
  Consistently reproducible

### BUG-020: Latency correction drops a MIDI note at the playback start boundary

- Environment and Preconditions:
  A fixed-pin MusE project has three adjacent C4 notes with velocities 80, 90 and 100, routed to a test JACK MIDI monitor.

- Steps to Reproduce:
  1. Start playback exactly at the first note with latency correction enabled and inspect the monitor.
  2. Disable latency correction and repeat with the same project and route.
  3. Repeat the on/off comparison to confirm the boundary behavior.

- Expected Behavior:
  The first note should be sent whether latency correction is enabled or disabled.

- Basis for Expected Behavior:
  The velocity-90/100 notes and unchanged route show playback proceeded; disabling latency restored the velocity-80 start note.

- Actual Behavior:
  Latency on omitted the first note's velocity-80 Note On while later velocity-90 and velocity-100 notes appeared (monitor lines 136-139). Latency off restored the first velocity-80 Note On and Note Off before the later notes (lines 140-145).

- Affected Workflow and User Impact:
  The first MIDI note can be skipped when playback starts at its exact boundary with latency correction on.

- Reproducibility:
  Consistently reproducible
