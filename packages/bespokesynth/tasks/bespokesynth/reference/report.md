# Bug QA Report

## Basic Information

- Software Under Test: Bespoke Synth
- Software Version: Pinned development build a99ef727934f0937f43b37e2de551b4fcee367c3; installed userdata format version 1
- Shared Test Environment: Ubuntu 22.04.3 x86_64 GNOME/Xorg and Ubuntu x86_64 Xvfb with dummy JACK at 48 kHz, using the same fixed binary. The two test environments differ in display and audio backend.


## Bug List

### BUG-001: Scrolling the audio-effects list starts unintended audiometer placement

- Environment and Preconditions: The pinned BespokeSynth GUI was open with working.bsk loaded. The audio-effects toolbar list was available and audiometer was its first row.

- Steps to Reproduce:
  1. Click the audio-effects dropdown at desktop coordinate (940,77).
  2. Leave the pointer in place and scroll downward one wheel notch without clicking a row.
  3. Observe the moving-module state, then click the canvas at (1490,345).

- Expected Behavior: Scrolling the open list should scroll it or leave the selection unchanged; it should not create an effect before a row is intentionally selected.

- Basis for Expected Behavior: The dropdown presents effect names as selectable rows. In the same GUI, an explicit click on the first audiometer row initiated ordinary module placement, establishing the selection action distinct from a wheel notch.

- Actual Behavior: The wheel notch displayed '(moving module "audiometer")'. Clicking the canvas placed that audiometer. As a control, explicitly clicking the first row after reopening the list displayed '(moving module "audiometer2")'.

- Affected Workflow and User Impact: A user trying to scroll the effect list can begin placing an unintended module and must cancel or clean up that placement before continuing effect selection.

- Reproducibility: Consistently reproducible

### BUG-002: Forward Delete leaves the next character in a Comment text field

- Environment and Preconditions: The pinned BespokeSynth GUI was open with a Comment module on the canvas. Its text field was focused.

- Steps to Reproduce:
  1. Enter AB in the Comment text field, then press Backspace to remove B.
  2. Press Home and type Z; confirm the field shows ZA, demonstrating insertion before A.
  3. Press Backspace to remove Z, leaving A with the caret before it.
  4. Press Delete and inspect the field.

- Expected Behavior: Delete should remove A, the character immediately after the caret, leaving the field empty.

- Basis for Expected Behavior: The same Comment field accepted text, placed a new character before A after Home, and removed that new character with Backspace. Forward Delete is the corresponding edit for the character after the caret.

- Actual Behavior: The field showed ZA after Home and Z entry, returned to A after Backspace, and still showed A after Delete. The BespokeSynth process remained running.

- Affected Workflow and User Impact: Forward deletion fails during Comment editing; users must use another editing action to remove the following character.

- Reproducibility: Consistently reproducible

### BUG-003: Running a Script with a multiline string inserts instrumentation into the string value

- Environment and Preconditions: The pinned Bespoke Synth build was running on Ubuntu 22.04.3/Xorg with the shipped scripting example open. The Script module's task profile contained a two-line Python literal fixture, med037_multiline.py, and an equivalent single-line escaped-newline control.

- Steps to Reproduce:
  1. In the Script module, select med037_multiline.py from the script dropdown and click Load. Its literal is payload = three double quotes, alpha, a newline, beta, and closing three double quotes; the script displays MED037_MULTI_ plus payload with the newline replaced by a vertical bar.
  2. Click Run and inspect the canvas text and loaded editor content.
  3. Select med037_singleline_string.py, which uses payload = "alpha\nbeta" with the same canvas output expression, then click Load and Run as a control.

- Expected Behavior: Both scripts should display MED037_MULTI_alpha|beta. Runtime instrumentation should preserve the multiline literal's alpha/newline/beta contents.

- Basis for Expected Behavior: The actual two-line Python fixture defines only alpha, newline and beta in payload. Its output expression replaces that newline with '|'; the equivalent escaped-newline control establishes the intended output through the same Script UI. The issue discussion includes the maintainer acknowledging the script-text instrumentation can affect such cases.

- Actual Behavior: The multiline run displayed 'me__1.highlight_line(1,1)' and '###instrumentation###' text between alpha and beta, and the loaded editor showed altered multiline content. The single-line control displayed MED037_MULTI_alpha|beta. Bespoke remained running in both checks.

- Affected Workflow and User Impact: Scripts that rely on multiline literal contents receive changed values when run in the Script module; text and data derived from those literals can be wrong.

- Reproducibility: Consistently reproducible

### BUG-004: NoteRouter keeps a stale destination label after the destination is renamed

- Environment and Preconditions: Pinned BespokeSynth GUI on Ubuntu 22.04.3/Xorg. A NoteRouter has two rows connected to named NoteDisplayer modules med037routeold and med037routecontrol.

- Steps to Reproduce:
  1. Create a NoteRouter and two NoteDisplayers; name the destinations med037routeold and med037routecontrol.
  2. Connect the router first destination row to med037routeold and the second to med037routecontrol; confirm both labels match.
  3. Rename med037routeold to med037routenew through the live Script module API.
  4. Inspect the first NoteRouter row and the connected cable target.

- Expected Behavior: The connected first row shows med037routenew after the destination is renamed.

- Basis for Expected Behavior: The NoteRouter row initially displays the name of its connected destination, and the in-app cable-path readout identifies that same destination. A row label used to identify a live connection should agree with its current target; the unchanged second destination supplies a same-module control.

- Actual Behavior: The target module header changed to med037routenew and its live cable path returned med037routenew, but the first NoteRouter row still displayed med037routeold. The control row still displayed med037routecontrol.

- Affected Workflow and User Impact: Users can select or inspect a route by an obsolete destination name, obscuring where notes will go.

- Reproducibility: Consistently reproducible

### BUG-005: Resizing Notecanvas leaves stale dimensions in its triangle menu

- Environment and Preconditions: Pinned BespokeSynth GUI on Ubuntu 22.04.3/Xorg. A disposable Notecanvas has canvaswidth and canvasheight fields in its triangle menu; no note playback is needed.

- Steps to Reproduce:
  1. Create a Notecanvas and open its triangle menu; record canvaswidth 390 and canvasheight 200, then close the menu.
  2. Drag the module's lower-right resize handle to enlarge the note grid.
  3. Reopen the triangle menu, inspect the two values, and click Apply without changing them.
  4. As a control, change those same fields to 500 and 250, click Apply, and reopen the menu.

- Expected Behavior: A GUI resize updates the menu dimensions; an unedited Apply preserves the newly selected grid size.

- Basis for Expected Behavior: The selected-pin Notecanvas exposes canvaswidth and canvasheight as editable dimensions in its triangle menu, and dragging its resize handle visibly changes the grid size. Applying that menu without edits should preserve the current grid dimensions. Editing the same fields to 500/250 and reopening the menu supplies a normal control for dimension persistence.

- Actual Behavior: After dragging, the Notecanvas grid was visibly larger but the menu still showed canvaswidth 390 and canvasheight 200. Clicking Apply without edits shrank the grid back. Editing the same fields to 500/250 and applying enlarged the grid and the reopened menu retained 500/250.

- Affected Workflow and User Impact: Applying an unrelated Notecanvas triangle-menu change can discard a user's chosen grid dimensions; the menu also reports stale dimensions.

- Reproducibility: Consistently reproducible

### BUG-006: Snapshots recalls Circle Sequencer controls but loses stored ring notes

- Environment and Preconditions: Pinned BespokeSynth GUI on Ubuntu 22.04.3/Xorg. A Snapshots module is connected to a Circle Sequencer, and slot 0 is empty.

- Steps to Reproduce:
  1. Set the Circle Sequencer first ring's note0 to 60 and click its top step to show an active note dot.
  2. Shift-click slot 0 in Snapshots to store the state; confirm the slot becomes populated.
  3. Change note0 to 62 and click the same ring step again to remove its dot.
  4. Click slot 0 without Shift to recall it; inspect both note0 and the ring step.

- Expected Behavior: Recalling the stored snapshot restores note0=60 and the active top-ring note.

- Basis for Expected Behavior: The Snapshots UI stores and recalls a connected module's state: the same slot restored Circle Sequencer note0 to its stored value. The visible ring-note pattern is part of the sequencer state the user stored, so recalling that slot should restore the stored pattern as well.

- Actual Behavior: After recall, note0 returned from 62 to 60 but the top-ring dot stayed absent. The Snapshots-to-Circle target path was confirmed by the guest Script output, and Bespoke remained running.

- Affected Workflow and User Impact: A user can save a Circle Sequencer scene, then lose its ring-note pattern on snapshot recall while seeing ordinary controls restored.

- Reproducibility: Consistently reproducible

### BUG-007: Snapshots restores Curve input but leaves its edited envelope shape

- Environment and Preconditions: Pinned BespokeSynth GUI on Ubuntu 22.04.3/Xorg. A Snapshots module is connected to a Curve modulator; slot 0 starts empty and Curve input is 0.000.

- Steps to Reproduce:
  1. Shift-click Snapshots slot 0 to store the Curve's initial smooth rising envelope and input=0.000; confirm the slot is filled.
  2. Click the Curve input slider so it reads about 0.643.
  3. Double-click the envelope to insert a middle point, then drag that point upward to make the curve rise early and flatten near the top.
  4. Click slot 0 normally to recall it; compare both the input value and the envelope shape with their stored state.

- Expected Behavior: The stored snapshot restores input=0.000 and the original smooth rising envelope without the added point.

- Basis for Expected Behavior: The Snapshots UI stores and recalls state for the connected Curve; the same slot restored its input slider to the stored value. The edited envelope is the Curve's visible functional shape, so recalling the stored state should restore that shape as well.

- Actual Behavior: After recall, input returned from 0.643 to 0.000 but the added raised point and changed envelope remained. The guest output confirmed Snapshots targeted this Curve, and BespokeSynth PID 28029 survived.

- Affected Workflow and User Impact: Recall can silently play or modulate with the wrong contour after a user edits a Curve, even while the module's ordinary parameter appears restored.

- Reproducibility: Consistently reproducible

### BUG-008: Clicking empty Prefab background leaves a contained module menu open

- Environment and Preconditions: Pinned BespokeSynth GUI on Ubuntu 22.04.3/Xorg. A Gain module is contained inside a Prefab, and space remains both on the grey Prefab background and on the project canvas outside it.

- Steps to Reproduce:
  1. Create a Prefab and a Gain, then drag Gain into Prefab until the Prefab expands around it.
  2. Open the contained Gain's triangle menu.
  3. Click empty grey background inside Prefab, away from Gain and its menu; inspect whether the menu closes.
  4. Click empty project canvas outside Prefab; inspect the same menu again.

- Expected Behavior: An empty-background click dismisses the triangle menu whether it lands inside the Prefab or on the project canvas.

- Basis for Expected Behavior: Clicking empty project background dismissed the same contained Gain menu in the selected-pin GUI. Empty Prefab background is likewise outside the menu and contained control, so the nearby background click should dismiss it.

- Actual Behavior: Clicking the empty Prefab background at (899,600) left Gain's menu open; clicking the empty project canvas at (1550,750) closed it. The Gain later moved together with Prefab, confirming actual containment.

- Affected Workflow and User Impact: A user working inside a Prefab cannot dismiss a contained module's settings menu with the nearby empty area and must move outside the Prefab before continuing.

- Reproducibility: Consistently reproducible

### BUG-009: Alt-dragging a Prefab drops the copied Add-to-Expression connection

- Environment and Preconditions: Pinned BespokeSynth on Ubuntu 22.04.3/Xorg. A Prefab contains Add and Expression, with Add's output targeting the Expression a slider; both child modules and the purple cable are visible.

- Steps to Reproduce:
  1. Create Add and Expression, connect Add output to Expression's a slider, then drag both modules into the same Prefab.
  2. Confirm the original Prefab shows the connection.
  3. Hold Alt and drag the Prefab header to an empty part of the canvas to create a copy.
  4. Compare the original and copied Prefabs' cables; inspect each contained Add target with the in-app Script module.

- Expected Behavior: The duplicate retains Add's modulation connection to the duplicate Expression a slider.

- Basis for Expected Behavior: Alt-drag produced a second Prefab containing copies of both child modules. A duplicate of this connected modular patch should preserve its internal routing, while the original Prefab's intact cable provides the matched control for the connection being copied.

- Actual Behavior: The copied Prefab contained Add and Expression but no cable. The original Add target was `med037copyprefab~med037copyexpression~a`; the copied Add target was empty.

- Affected Workflow and User Impact: A duplicated modular patch can look complete while its modulation route is missing, requiring users to find and reconnect the control cable.

- Reproducibility: Consistently reproducible

### BUG-010: NoteCreator Trigger leaves a connected NoteDisplayer empty while on is unchecked

- Environment and Preconditions: Pinned BespokeSynth a99ef727 on Ubuntu 22.04.3/Xorg. Connect NoteCreator directly to NoteDisplayer; set pitch 48, duration 5000 ms and leave NoteCreator's on checkbox unchecked.

- Steps to Reproduce:
  1. Create NoteCreator and NoteDisplayer and connect NoteCreator's note output directly to NoteDisplayer.
  2. Set duration to 5000 ms; confirm on=0 and an empty NoteDisplayer.
  3. Click NoteCreator's Trigger button and inspect NoteDisplayer within one second.
  4. Check on in NoteCreator and inspect the same NoteDisplayer as a control.

- Expected Behavior: Trigger produces a note for the configured duration, so NoteDisplayer temporarily shows pitch 48 even when the separate on checkbox is unchecked.

- Basis for Expected Behavior: The selected-pin GUI tooltip says Trigger starts a note for the specified duration. The separate on checkbox made the same connected NoteDisplayer show pitch 48, confirming that the display path could receive a note.

- Actual Behavior: With initial on=0, Trigger left NoteDisplayer empty. Checking on made the same target show C2 (48) vel:127.

- Affected Workflow and User Impact: Users cannot rely on NoteDisplayer to inspect notes from this Trigger path and may waste time debugging a connected route.

- Reproducibility: Consistently reproducible

### BUG-011: A second MultitrackRecorder Bounce appends another WAV instead of replacing the same file

- Environment and Preconditions: The pinned Linux GUI and 48 kHz JACK backend are running. One MultitrackRecorder track receives a SignalGenerator; the saved patch stem has three hyphens so Bounce reuses a stable output path.

- Steps to Reproduce:
  1. Record about 1.6 seconds at 220 Hz and Bounce to path P; preserve P1.
  2. Clear the track, change the generator to 440 Hz, record about 0.75 seconds, and Bounce again to the same path P; preserve P2.
  3. Save As a different patch stem and Bounce the live 440 Hz recording to a fresh path Q; compare the three RIFF files and ordinary decoded frames.

- Expected Behavior: The second Bounce to P replaces its old WAV with the new 440 Hz recording, as a fresh-path Bounce does.

- Basis for Expected Behavior: Bounce produces a standalone RIFF/WAV for the current track. The fresh-path control decodes the new recording, and a same-path export should remain a single WAV representing that recording.

- Actual Behavior: P1 was a 153,704-byte 220 Hz WAV. P2 grew to 225,488 bytes: its first 153,704 bytes were P1 and its last 71,784 bytes were byte-for-byte the fresh 440 Hz WAV Q, including a second RIFF header. P2's first header still declared the old 76,800 frames, so ordinary decoding returned the old audio.

- Affected Workflow and User Impact: Repeated Bounce to an existing path leaves users with stale playable audio and a file containing an appended second WAV.

- Reproducibility: Consistently reproducible

### BUG-012: Reloading reverse-created DrumPlayer outlets swaps the voices sent to connected recorders

- Environment and Preconditions: The pinned Linux GUI uses two DrumPlayer pads with distinct Kick and Perc samples, two single outputs and two separate MultitrackRecorders on a live 48 kHz JACK backend.

- Steps to Reproduce:
  1. Enable the single outputs in order 7 then 0, connect their upper and lower outlets to separate recorders, and trigger each pad to establish which recorder receives each voice.
  2. Save the patch, quit BespokeSynth and reopen that exact patch in a fresh process.
  3. Trigger pads 7 and 0 again and compare the two recorder waveforms; check a separately saved forward-order 0 then 7 control.

- Expected Behavior: Saving and reopening the patch preserves each pad's connection to its original recorder and therefore its voice routing.

- Basis for Expected Behavior: The pre-save pads produced distinct audio in their connected recorders. A saved patch should restore those functional cable destinations, as the forward-order control did.

- Actual Behavior: Before save, outlet order was 7,0: pad 7 recorded only in the upper recorder and pad 0 only in the lower. After fresh load, displayed order became 0,7 while cable positions remained; pad 7 recorded only in the lower and pad 0 only in the upper. The forward-order control retained its routing.

- Affected Workflow and User Impact: A reloaded drum patch sends voices to the wrong recorder or effects chain when single outputs were created in reverse order.

- Reproducibility: Consistently reproducible

### BUG-013: Editing a connected LFO range also changes the disconnected LFO's range

- Environment and Preconditions: The pinned Linux GUI has two independently visible LFOs A and B beside the main Gain slider. Only B is connected to Gain for the decisive edits.

- Steps to Reproduce:
  1. Connect A to Gain and edit A's low limit while B remains independent; inspect both LFOs.
  2. Disconnect A, connect B to the same Gain slider, and record the immediate A/B low and high values as the target baseline.
  3. Click B's high limit and then B's low limit, inspecting A and B after each edit.

- Expected Behavior: Editing B's limits changes B's stored range only; disconnected A retains its values from immediately before each B edit.

- Basis for Expected Behavior: The GUI presents separate low/high controls on each LFO. Before retargeting, editing A changed A while B remained at its initial value; disconnected A was no longer the slider's active modulation source.

- Actual Behavior: With only B wired, both modules initially read 0.580 for the compared limits. Clicking B's high changed both A and B to 1.277; clicking B's low changed both A and B from 0.580 to 0.035. The target changes include A despite its disconnected cable.

- Affected Workflow and User Impact: Switching modulators can silently rewrite the range shown for a disconnected LFO, altering a user's stored modulation setup.

- Reproducibility: Consistently reproducible

### BUG-014: A MultitrackRecorder instantiated from a Prefab records silence from a connected generator

- Environment and Preconditions: The pinned Linux GUI and live 48 kHz JACK backend have a saved Prefab containing a MultitrackRecorder, a 220 Hz SignalGenerator and a separate ungrouped recorder.

- Steps to Reproduce:
  1. Instantiate the saved MultitrackRecorder Prefab in a new patch, create a 220 Hz SignalGenerator at volume 0.450 and an ordinary ungrouped recorder, then save the pre-audio patch.
  2. With live JACK processing, connect the generator to the ordinary recorder's track, record about 1.4 seconds, and inspect its waveform.
  3. Shift-drag the same generator into the corresponding track inside the instantiated Prefab; observe the automatic Send route, record for the same duration, and Bounce the flat target track to a fresh WAV path.
  4. Use Save As to avoid overwriting that target Bounce, then Bounce the already recorded ordinary control track to a distinct path and compare decoded samples.

- Expected Behavior: The instantiated recorder track captures the connected nonzero generator, as the equivalent ungrouped recorder does.

- Basis for Expected Behavior: The audio cable ends at the actual child track; the matched ungrouped track records the same source and produces a nonzero WAV on the same live backend.

- Actual Behavior: The Prefab-instanced track remained flat and its mono 48 kHz Bounce contained 67,584 zero-valued frames. The matched ungrouped recorder's 67,584-frame Bounce had RMS 4692.64 and peak magnitude 6636.

- Affected Workflow and User Impact: Recording through a saved Prefab can silently lose input audio while presenting a connected track.

- Reproducibility: Consistently reproducible

### BUG-015: A MacroSlider's eleventh destination stops receiving input changes

- Environment and Preconditions: The pinned Linux GUI has one MacroSlider mapping outlet connected to eleven individually named Gain controls, all initially reading 0.380.

- Steps to Reproduce:
  1. Connect the first MacroSlider modulation outlet to Gain 01, then Shift-drag that same outlet to Gains 02-11; set MacroSlider input to 0.190.
  2. Change input to 0.700 and inspect all eleven Gain values.
  3. Disconnect Gain 11, change input to 0.151 and inspect the remaining ten as a control.

- Expected Behavior: All eleven visible, connected destinations follow the one MacroSlider input change.

- Basis for Expected Behavior: All eleven cables are visible from the same outlet. The first ten destinations follow the target change, and all ten remaining destinations follow the later control change; the UI gives no limit or rejection for the eleventh cable.

- Actual Behavior: Input 0.700 changed Gains 01-10 from 0.380 to 1.400, while connected Gain 11 stayed 0.380. With Gain 11 disconnected, all ten remaining connected gains changed to 0.301 at input 0.151.

- Affected Workflow and User Impact: An apparently connected eleventh modulation destination does not follow automation, leaving one parameter unexpectedly stale.

- Reproducibility: Consistently reproducible
