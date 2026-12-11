# Bug QA Report

## Basic Information

- Software Under Test: LMMS
- Software Version: 1.3.0-alpha; pinned commit e36463ce77ca39cd61f2582d729b50e7316c7978; Linux x86_64, Qt 5.15.3, GCC 11.4.0.
- Shared Test Environment: Ubuntu 22.04.3 LTS x86_64, Xorg desktop at 1920×1080, Qt 5.15.3; GCC 11.4.0.

## Bug List

### BUG-001: Opening Xpressive's default O1 expression crashes LMMS

- Environment and Preconditions:
  Start a new default project, drag Xpressive from the instrument list into a track, and leave its default expressions unchanged. The default O1 expression contains integrate.

- Steps to Reproduce:
  1. Open Xpressive and select W2, then W3.
  2. Click the default O1 tab.
  3. For comparison, open O1 in the supplied project whose O1 expression is the constant 0.25.

- Expected Behavior:
  O1 opens for inspection and editing while LMMS remains running.

- Basis for Expected Behavior:
  Xpressive exposes O1 alongside W2 and W3 as an editable expression tab. Selecting a supplied default expression should preserve the application session.

- Actual Behavior:
  W2 and W3 opened normally. Clicking default O1 terminated LMMS with SIGFPE (exit code -8). The constant-expression comparison opened O1, displayed 0.25 and its graph, and remained running.

- Affected Workflow and User Impact:
  Opening the supplied expression ends the whole editing session and prevents further work on the unsaved project.

- Reproducibility:
  Consistently reproducible

### BUG-002: Soloing the source Mixer channel mutes its required signal route

- Environment and Preconditions:
  Use a sustained TripleOscillator note routed only through FX1 → FX2 → Master. All channels start unmuted. The note lasts 720 ticks at 120 BPM, or 7.5 seconds.

- Steps to Reproduce:
  1. Start Song Editor playback and confirm that Master receives the unsoloed signal.
  2. While the note is still playing, activate Solo on FX1, about 6.55 seconds after playback starts.
  3. Inspect the channel meters and mute indicators before the note ends, then save the project.

- Expected Behavior:
  Soloing FX1 preserves the upstream and downstream channels needed to carry its signal to Master.

- Basis for Expected Behavior:
  The Mixer exposes Solo, Mute, and channel sends. Soloing a signal must retain the serial route required to hear that signal.

- Actual Behavior:
  FX2 became muted and Master fell to zero while the source meter was still active. The screenshot was taken about 6.98 seconds into the 7.5-second note, and the saved Mixer state confirms the mute. Before Solo, the same route produced a nonzero Master signal.

- Affected Workflow and User Impact:
  The selected source channel cannot be auditioned through this serial route because Solo cuts a required channel.

- Reproducibility:
  Consistently reproducible

### BUG-003: Soloing the receiving Mixer channel mutes its required signal route

- Environment and Preconditions:
  Use a sustained TripleOscillator note routed only through FX1 → FX2 → Master. All channels start unmuted. The note lasts 720 ticks at 120 BPM, or 7.5 seconds.

- Steps to Reproduce:
  1. Start Song Editor playback and confirm that Master receives the unsoloed signal.
  2. While the note is still playing, activate Solo on FX2, about 6.55 seconds after playback starts.
  3. Inspect the channel meters and mute indicators before the note ends, then save the project.

- Expected Behavior:
  Soloing FX2 preserves the upstream and downstream channels needed to carry its signal to Master.

- Basis for Expected Behavior:
  The Mixer exposes Solo, Mute, and channel sends. Soloing a signal must retain the serial route required to hear that signal.

- Actual Behavior:
  FX1 became muted and Master fell to zero while the source meter was still active. The screenshot was taken about 6.98 seconds into the 7.5-second note, and the saved Mixer state confirms the mute. Before Solo, the same route produced a nonzero Master signal.

- Affected Workflow and User Impact:
  The selected receiving channel cannot be auditioned through this serial route because Solo cuts a required channel.

- Reproducibility:
  Consistently reproducible

### BUG-004: Logarithmic EQ frequency dragging applies the same additive change as linear mode

- Environment and Preconditions:
  Open the native Equalizer Peak 1 frequency knob with logarithmic mode active; its context menu offers Set linear and the saved scale is logarithmic.

- Steps to Reproduce:
  1. Set Peak 1 frequency to 100 Hz and drag the knob upward exactly 10 pixels; save the result.
  2. Set it to 1000 Hz and make the same 10-pixel upward drag.
  3. In a comparison project, choose Set linear from the knob context menu and repeat the two input values and movements.

- Expected Behavior:
  Equal movement in logarithmic mode produces comparable frequency ratios at these two unclamped starting values.

- Basis for Expected Behavior:
  The knob context menu explicitly distinguishes logarithmic and linear scales. Equal displacement on a logarithmic scale corresponds to equal ratios.

- Actual Behavior:
  Logarithmic mode changed 100 to 299.80002 Hz and 1000 to 1199.8 Hz: an additive increase of about 199.8 Hz in both cases. Linear mode produced the same values.

- Affected Workflow and User Impact:
  The selected logarithmic mode provides no finer low-frequency drag adjustment in this tested control.

- Reproducibility:
  Consistently reproducible

### BUG-005: A newly assigned Mixer channel displays a generic name instead of its track name

- Environment and Preconditions:
  Start with the default TripleOscillator track and a Mixer containing only Master. Retain the default named Sample track for the second-channel comparison.

- Steps to Reproduce:
  1. Open the instrument track menu and choose Assign to new Mixer Channel.
  2. Read the new strip label, then double-click its name to inspect the rename field without editing it; save the project.
  3. Reopen the saved project and inspect the first strip, then assign a new Mixer channel to the Sample track.

- Expected Behavior:
  The new Mixer strip immediately displays the same name as its editable name and saved channel state.

- Basis for Expected Behavior:
  The strip label and rename field represent the same Mixer channel identity and should agree.

- Actual Behavior:
  The first strip initially displayed Channel 1 although its rename field and saved name were TripleOscillator. Reopening displayed the correct name. The second assignment similarly displayed Channel 2 while saving Sample track as its name.

- Affected Workflow and User Impact:
  New channel labels obscure the track-to-Mixer association until the display refreshes through reopening.

- Reproducibility:
  Consistently reproducible

### BUG-006: Creating a clip ignores the selected quarter-bar placement

- Environment and Preconditions:
  Use Song Editor with Snap set to 1/4 Bar and the default instrument track.

- Steps to Reproduce:
  1. Click in the third quarter of the first bar to create a clip; save and reopen the project.
  2. Create a separate clip at the start of bar 3 as a whole-bar comparison.
  3. Drag an existing clip to a quarter-bar position and save its new placement.

- Expected Behavior:
  A new clip uses the indicated quarter-bar position when 1/4 Bar snapping is selected.

- Basis for Expected Behavior:
  Song Editor's Snap control explicitly selects 1/4 Bar. Creation and movement at a displayed grid position should use that selected resolution.

- Actual Behavior:
  The clip created in the third quarter was stored at tick 0 and remained there after reopening. Creation at bar 3 correctly stored tick 384, and dragging an existing clip allowed an intra-bar quarter-grid placement.

- Affected Workflow and User Impact:
  New clips cannot be placed directly at the selected quarter-bar position; their initial position must be corrected afterward.

- Reproducibility:
  Consistently reproducible

### BUG-007: Peak Controller attenuation settles slowly with Attack and Decay set to zero

- Environment and Preconditions:
  Open peak-step-target.mmp: a 440 Hz rhythmic source is panned left, an 880 Hz sustained carrier is panned right, and the source Peak Controller drives the carrier Volume. Attack and Decay are both 0; Base is 1, Amount is -1, and Amount multiplier is 4.

- Steps to Reproduce:
  1. Export the project to WAV through the GUI, including the four source transients.
  2. Align the right-channel RMS envelope to each measured left-channel source onset.
  3. Compare the supplied disconnected-controller project and the project with Attack set to 0.5.

- Expected Behavior:
  Zero Attack and Decay allow attenuation to settle without the material extra envelope delay measured here.

- Basis for Expected Behavior:
  Peak Controller labels Attack and Decay as response-time controls. Their zero settings should avoid an additional tens-of-milliseconds settling envelope.

- Actual Behavior:
  The carrier took 22.1–24.7 ms to fall below 10% of its preceding output RMS and 44.1–48.7 ms to fall below 1%. The disconnected carrier stayed steady. Attack 0.5 delayed the first transient further. The initial carrier clipped, so these are output-RMS settling measurements, not unclipped gain or initial controller latency.

- Affected Workflow and User Impact:
  Fast sidechain attenuation retains a measurable low-level tail despite zero response-time settings.

- Reproducibility:
  Consistently reproducible

### BUG-008: Playing Pattern Editor without a Pattern track aborts LMMS

- Environment and Preconditions:
  Open the installed Empty.mpt project template, which contains no Pattern track.

- Steps to Reproduce:
  1. Open Pattern Editor.
  2. Press its Play button.
  3. Compare with Play in a default project that contains Pattern 0.

- Expected Behavior:
  Playing an empty pattern leaves LMMS running, with no notes to play.

- Basis for Expected Behavior:
  Play is an exposed transport action. Empty content should be handled without terminating the application.

- Actual Behavior:
  The empty-template action aborted LMMS with SIGABRT (exit code -6); the application log reports std::out_of_range. In the default project, Play changed to Pause and LMMS remained running.

- Affected Workflow and User Impact:
  The ordinary transport action ends the entire project session when no Pattern track exists.

- Reproducibility:
  Consistently reproducible

### BUG-009: Flanger Invert appears enabled but remains disabled in the saved model

- Environment and Preconditions:
  Use the native Flanger with active wet processing, Feedback 0.6, LFO Amount 0.0008, White Noise 0, and Invert initially off. The source volume is 10%.

- Steps to Reproduce:
  1. Export with Invert off.
  2. Click the Invert switch so it appears cyan/on, save the project, and export again.
  3. Inspect the saved Invert value and compare the supplied bypass and unchanged-off exports.

- Expected Behavior:
  Selecting Invert updates the effect parameter and persists the selected state.

- Basis for Expected Behavior:
  The native Flanger's Invert switch represents an effect setting. Its visible enabled state and stored model value should agree.

- Actual Behavior:
  The switch visibly turned on, but the saved Flanger model still contained Invert=0. The effect itself was active, as shown by the wet-versus-bypass spectral difference. Off/on exports were not sample-identical; the recorded audio does not establish an absolute absence of sonic difference.

- Affected Workflow and User Impact:
  The visible Invert selection is not represented in the saved processing state, so the UI cannot be trusted to show that parameter accurately.

- Reproducibility:
  Consistently reproducible

### BUG-010: Sample clip names discard distinguishing text after the first dot

- Environment and Preconditions:
  Use the supplied distinct WAV files alpha.beta.wav and alpha.gamma.wav in Sample tracks; alpha.wav and beta.wav provide ordinary-name comparisons.

- Steps to Reproduce:
  1. Load alpha.beta.wav and alpha.gamma.wav into separate sample clips.
  2. Play, save, and reopen the project; compare clip labels with their source filenames.
  3. Load alpha.wav and beta.wav in the comparison project.

- Expected Behavior:
  Auto-generated clip names retain the distinguishable basenames alpha.beta and alpha.gamma.

- Basis for Expected Behavior:
  A filename extension is the final .wav suffix. Earlier dots are valid basename characters and distinguish these two source files.

- Actual Behavior:
  Both multi-dot files were labeled alpha, including after reopening. Their saved source paths remained complete and different. The ordinary filenames produced the distinct labels alpha and beta.

- Affected Workflow and User Impact:
  Different sample sources become visually indistinguishable by their generated clip names, although the audio paths remain distinct.

- Reproducibility:
  Consistently reproducible

### BUG-011: Recorded logarithmic cutoff automation replays with excessive attenuation

- Environment and Preconditions:
  Use eq-record-saw.mmp: a sustained TripleOscillator saw through the native Equalizer low-pass filter, with logarithmic frequency scaling and an attached recording clip. The actual saved filter response is 12 dB per octave in both target and controls.

- Steps to Reproduce:
  1. Enable Record from the automation clip context menu.
  2. Start playback and drag the cutoff from 1000 Hz to 4996 Hz; stop and save the recorded automation.
  3. Clear Record and export playback through the GUI.
  4. Compare with the supplied projects using the same filter and saw at constant manual cutoffs of 1000 and 4996 Hz.

- Expected Behavior:
  Automation playback applies the cutoff range that was recorded from the knob.

- Basis for Expected Behavior:
  An automation recording is expected to reproduce the recorded parameter values; logarithmic scaling should not reinterpret their physical frequency units.

- Actual Behavior:
  Eight saved nodes ranged from 1000 to 4996 Hz. Playback was much darker than the matched manual settings: initial 1–2 kHz power was 62.64 dB lower, and final 4–8 kHz power was 38.46 dB lower than the corresponding manual references.

- Affected Workflow and User Impact:
  The recorded filter sweep materially changes during replay and export, preventing the recorded cutoff motion from reproducing its intended sound.

- Reproducibility:
  Consistently reproducible

### BUG-012: An upward-opening Piano Roll key menu marks the wrong semitone

- Environment and Preconditions:
  Open the supplied Piano Roll note and move its window near the screen bottom so the same piano key is at approximately y=924 and its context menu opens upward.

- Steps to Reproduce:
  1. Right-click that piano key and choose Mark current semitone from the upward-opening menu.
  2. Inspect the highlighted guide row.
  3. In a fresh comparison, place the same key near y=388 so its menu opens downward and choose the same command.

- Expected Behavior:
  Mark current semitone highlights the key that opened the menu, independent of menu placement.

- Basis for Expected Behavior:
  The piano-key context menu names the command Mark current semitone; the selected pitch should come from the invoked key.

- Actual Behavior:
  The upward menu marked a row near the grid top, roughly 120 pixels above the invoked key. The downward-menu comparison correctly marked the row containing that key and note.

- Affected Workflow and User Impact:
  The pitch guide points to a different semitone and can misdirect note placement.

- Reproducibility:
  Consistently reproducible

### BUG-013: Replacing an AFP sample leaves its preview forward while Reverse stays enabled

- Environment and Preconditions:
  Open AudioFileProcessor with the supplied asymmetric one-second WAV. The replacement alpha.gamma.wav is two seconds long and has a loud onset fading toward its end.

- Steps to Reproduce:
  1. Enable Reverse for the first sample.
  2. Use the AudioFileProcessor file picker to replace it with alpha.gamma.wav without changing Reverse.
  3. Inspect the waveform preview and save the project.
  4. In the comparison, toggle Reverse off and on with separate clicks, saving each state.

- Expected Behavior:
  The replacement sample preview reflects the enabled Reverse setting.

- Basis for Expected Behavior:
  AudioFileProcessor's Reverse control and waveform preview describe the current sample orientation and should agree.

- Actual Behavior:
  After replacement, Reverse remained selected and saved as reversed=1, but the preview ran loud-to-quiet as in the forward sample. The spaced off/on comparison displayed forward and reversed previews correctly; reopening the reversed project also displayed the reversed shape.

- Affected Workflow and User Impact:
  The preview gives an incorrect orientation for trimming or inspection after sample replacement. This report does not determine whether the played audio was reversed.

- Reproducibility:
  Consistently reproducible

### BUG-014: Editing volume after unlinking and reversing a control link crashes LMMS

- Environment and Preconditions:
  Start with the default TripleOscillator and Sample track. Set their Volume knobs to 80 and 100 respectively.

- Steps to Reproduce:
  1. Ctrl-drag the instrument Volume onto Sample track Volume, then increase Sample track Volume.
  2. Use Remove all linked controls on the instrument knob, then set instrument Volume to 64 while Sample track remains at 84.
  3. Ctrl-drag Sample track Volume onto instrument Volume, reversing the link direction.
  4. Increase Sample track Volume again.

- Expected Behavior:
  Linking, unlinking, and relinking controls leaves them editable without terminating the application.

- Basis for Expected Behavior:
  Ctrl-drag linking and Remove all linked controls are exposed parameter operations; a valid sequence of these operations should preserve application stability.

- Actual Behavior:
  The final increase immediately terminated LMMS with SIGSEGV (exit code -11). In a fresh comparison, a single-direction link responded to increases on both controls and saved both at 86.

- Affected Workflow and User Impact:
  Reversing the link direction and then adjusting volume ends the project session and prevents saving subsequent edits.

- Reproducibility:
  Consistently reproducible

### BUG-015: AFP truncates a one-second 22050 Hz sample used as a beat note

- Environment and Preconditions:
  Use a one-second 440 Hz PCM WAV at 22050 Hz in AudioFileProcessor, with Base Note 69 and no enabled volume envelope. The Pattern Editor fixture uses a beat note of type 1 and length 12 ticks at base pitch.

- Steps to Reproduce:
  1. Load bb-afp-target.mmp and create its Song Editor pattern clip through the GUI.
  2. Play the pattern and export it to a 44100 Hz WAV.
  3. Compare with the equal-duration 44100 Hz beat sample and with the 22050 Hz sample played by an ordinary 192-tick note.

- Expected Behavior:
  A one-second sample plays for approximately one second at base pitch regardless of its source sample rate.

- Basis for Expected Behavior:
  PCM duration is determined by frame count divided by source sample rate. Resampling at base pitch should preserve that duration.

- Actual Behavior:
  The 22050 Hz beat-note output ended at 0.502993 seconds. The 44100 Hz beat-note comparison lasted 1.0 second, and the ordinary long note using the same 22050 Hz sample lasted 1.000023 seconds.

- Affected Workflow and User Impact:
  Beat-pattern playback exported only about half of the lower-rate sample, losing its latter half.

- Reproducibility:
  Consistently reproducible

### BUG-016: First opening an instrument window consumes the next Undo without removing the added clip

- Environment and Preconditions:
  Start a new default project and leave the TripleOscillator instrument panel unopened.

- Steps to Reproduce:
  1. Create an empty clip in the first bar.
  2. Open the TripleOscillator panel for the first time without editing a setting.
  3. Press Ctrl+Z once and inspect the clip.
  4. Close the already-created panel, add a clip in the second bar, and press Ctrl+Z once as a comparison.

- Expected Behavior:
  Viewing the instrument panel does not displace the preceding clip edit as the next content operation to undo.

- Basis for Expected Behavior:
  Undo should reverse a content edit. Merely opening a control panel without changing a parameter should not insert an unrelated content checkpoint.

- Actual Behavior:
  After the first panel opening, one Undo left the first clip in place. In the comparison with the panel already created, one Undo removed the new second-bar clip while preserving the first.

- Affected Workflow and User Impact:
  The first panel opening interrupts the expected Undo sequence for the immediately preceding clip edit.

- Reproducibility:
  Consistently reproducible

### BUG-017: Replacing an AFP sample retains Amplify 200% but plays at roughly 100%

- Environment and Preconditions:
  Open AudioFileProcessor with the supplied one-second asymmetric sample. Use alpha.gamma.wav, a two-second sample with the same peak level, as the replacement.

- Steps to Reproduce:
  1. Set Amplify to 200%, play the first sample, and save.
  2. Replace the sample through its file picker without touching Amplify; play and save again.
  3. Compare complete playback captures of that same replacement WAV after explicitly setting Amplify to 100% and 200%.

- Expected Behavior:
  The displayed Amplify setting applies to the replacement sample.

- Basis for Expected Behavior:
  Amplify is a gain control on the current AudioFileProcessor sample. A retained value should retain its gain when only the input file changes.

- Actual Behavior:
  The replacement retained the visible setting and saved amp=200, but its measured envelope slope matched the 100% control at about 1×. Explicitly setting 200% gave about 2× the 100% slope. Full-note control peaks were 3270 and 6541 in 16-bit PCM units.

- Affected Workflow and User Impact:
  The replacement plays at about half the intended amplitude while the displayed and saved control still indicates 200%.

- Reproducibility:
  Consistently reproducible

### BUG-018: AFP Amplify numeric entry clips valid gains to a 6 dB limit

- Environment and Preconditions:
  Use AudioFileProcessor with a valid loaded WAV and enable Volume as dBFS in the View menu. The Amplify knob itself supports up to 500%.

- Steps to Reproduce:
  1. Drag Amplify to 500% and open its Set value dialog.
  2. Inspect the same dialog after setting Amplify to 316% through percentage entry.
  3. Type 10 in the dBFS dialog and accept it.
  4. Compare valid numeric entries of 0 and 6 dB.

- Expected Behavior:
  The numeric dialog displays and accepts the gains supported by the same knob, including approximately 10 dB.

- Basis for Expected Behavior:
  For an amplitude percentage p, gain is 20 log10(p/100) dB. Thus 500% is about 13.979 dB and 316% is about 9.994 dB, both valid values already supported by Amplify.

- Actual Behavior:
  At both 500% and 316%, the dialog displayed 6 dB and exposed 6 as its maximum. Typing 10 retained only 1, then saved 112.20184%. The 0 and 6 dB comparisons correctly saved 100% and 199.52625%.

- Affected Workflow and User Impact:
  The dialog misreports existing high gains and blocks precise entry of supported gains above 6 dB.

- Reproducibility:
  Consistently reproducible

### BUG-019: Very short MIDI recordings become hidden zero-length Piano Roll notes

- Environment and Preconditions:
  Use the supplied MIDI recording project with auto-quantize disabled and Piano Roll grid 1/192. Connect ALSA MIDI Through to the LMMS instrument input. live-target.mid contains eight valid note-on/off pairs, each 1 ms apart, at PPQ 1000 and 500000 microseconds per quarter note.

- Steps to Reproduce:
  1. Arm Piano Roll Record.
  2. Send live-target.mid through the connected MIDI Through port, then stop recording.
  3. Inspect and save the recorded notes, then play the pattern.
  4. Compare the same sequence using live-control.mid, whose note pairs last 50 ms.

- Expected Behavior:
  Recorded short events become visible editable notes, or are safely ignored if their duration cannot be represented.

- Basis for Expected Behavior:
  The recording contains valid paired MIDI note events. A note retained in an editable Piano Roll should have a visible representation.

- Actual Behavior:
  Eight ordinary notes were saved at pitches 60, 62, 64, 65, 67, 69, 71, and 72, all with length 0. No note rectangles appeared in the screenshot. The 50 ms comparison recorded eight visible notes with positive lengths of 4–5 ticks.

- Affected Workflow and User Impact:
  The project retains hidden note events that cannot be manipulated through visible note rectangles.

- Reproducibility:
  Consistently reproducible

### BUG-020: Changing tempo brings trimmed sample content back into playback

- Environment and Preconditions:
  Use markers-sample.mmp with a three-second Sample track WAV containing consecutive one-second 440, 880, and 1320 Hz sections. Start at 120 BPM.

- Steps to Reproduce:
  1. Drag the sample clip left edge to trim away its first second; the resulting position is tick 96, offset -96, and length 192.
  2. Save and export the trimmed baseline.
  3. Change tempo to 180 BPM without moving or retrimming the clip, then export again.
  4. Compare the untrimmed copy across the same tempo change.

- Expected Behavior:
  The tempo change preserves the source segment selected by trimming.

- Basis for Expected Behavior:
  Trimming defines the retained source audio. A tempo change should preserve that selection while updating its relationship to the musical grid.

- Actual Behavior:
  The trimmed baseline began with 880 Hz, but after the tempo change it began with 440 Hz. The saved position and offset stayed at 96 and -96 ticks, shifting the effective source onset from 1 second to about 0.6667 seconds. The untrimmed control began with 440 Hz at both tempos.

- Affected Workflow and User Impact:
  Audio that had been trimmed away becomes audible again after changing tempo.

- Reproducibility:
  Consistently reproducible

### BUG-021: Delay Feedback floating readout reports a value 40 dB too low

- Environment and Preconditions:
  Use the native Delay effect with Feedback 0.5 on its linear 0–1 amplitude scale, and enable Volume as dBFS from View. Use Feedback 1 and ordinary track Volume 50%/100% as comparisons.

- Steps to Reproduce:
  1. Open the Delay controls and save Feedback 0.5.
  2. Drag the Feedback knob by one pixel to expose its floating readout, then double-click to open Set value.
  3. Compare Feedback 1 and the ordinary track Volume values under the same display setting.

- Expected Behavior:
  The floating readout reports approximately -6.0206 dB for amplitude 0.5 and 0 dB for amplitude 1.

- Basis for Expected Behavior:
  The amplitude conversion is 20 log10(a) dB relative to unity. A linear ratio of 0.5 is approximately -6.0206 dB; it is not 0.5 percent.

- Actual Behavior:
  Feedback 0.5 displayed -46.02 dBFS in the floating readout. The Set value dialog also displayed -46.021, and unity Feedback displayed -40 dBFS. The saved model remained 0.5/1. Ordinary Volume 50% and 100% correctly displayed about -6 and 0 dBFS.

- Affected Workflow and User Impact:
  The floating readout misstates Delay feedback level, making its dB value unreliable for adjustment.

- Reproducibility:
  Consistently reproducible

### BUG-022: Delay Feedback Set value dialog reports a value 40 dB too low

- Environment and Preconditions:
  Use the native Delay effect with Feedback 0.5 on its linear 0–1 amplitude scale, and enable Volume as dBFS from View. Use Feedback 1 and ordinary track Volume 50%/100% as comparisons.

- Steps to Reproduce:
  1. Open the Delay controls and save Feedback 0.5.
  2. Drag the Feedback knob by one pixel to expose its floating readout, then double-click to open Set value.
  3. Compare Feedback 1 and the ordinary track Volume values under the same display setting.

- Expected Behavior:
  The Set value dialog reports approximately -6.0206 dB for amplitude 0.5 and 0 dB for amplitude 1.

- Basis for Expected Behavior:
  The amplitude conversion is 20 log10(a) dB relative to unity. A linear ratio of 0.5 is approximately -6.0206 dB; it is not 0.5 percent.

- Actual Behavior:
  The Set value dialog displayed -46.021 dBFS for Feedback 0.5 and -40 dBFS for Feedback 1. The floating readout showed the same 40 dB discrepancy. The saved model remained 0.5/1. Ordinary Volume 50% and 100% correctly displayed about -6 and 0 dBFS.

- Affected Workflow and User Impact:
  The Set value dialog misstates Delay feedback level, making its dB value unreliable for adjustment.

- Reproducibility:
  Consistently reproducible

### BUG-023: LFO Frequency readback hides a stored fine-value difference

- Environment and Preconditions:
  Use fresh native LFO Controllers with Frequency values 2.12345 and 2.12346; use 2.10000 as the ordinary-value comparison.

- Steps to Reproduce:
  1. Enter each value through Set value.
  2. Reopen Set value and read the displayed number.
  3. Cancel the reopened dialog without changing it, then save the project and inspect the stored speed.

- Expected Behavior:
  The reopened numeric field reflects the stored frequency with the precision implied by its displayed digits.

- Basis for Expected Behavior:
  A numeric setting dialog should accurately read back its stored value or clearly communicate a coarser precision.

- Actual Behavior:
  Both target values displayed 2.12350, although the saved values remained distinct at 2.12345 and 2.1234601. The 2.10000 comparison displayed 2.10000 and saved the ordinary floating-point representation 2.0999999.

- Affected Workflow and User Impact:
  The dialog conceals the fine frequency difference when inspecting settings.

- Reproducibility:
  Consistently reproducible

### BUG-024: Removing or replacing an Automation Editor ghost source leads to SIGSEGV

- Environment and Preconditions:
  Open volume-five-nodes.mmp and use Set as ghost in Automation Editor on its MIDI clip. Confirm that the ghost notes appear above the Volume automation curve.

- Steps to Reproduce:
  1. Deletion variant: close Automation Editor, delete the MIDI source clip, reopen the linked automation, then invoke Save As.
  2. Project-switch variant: from a separately prepared ghost-source project, open the distinct supplied project B containing an automation clip and open that clip.
  3. Compare reopening and saving while the original ghost source remains present.

- Expected Behavior:
  Automation Editor safely clears or replaces ghost data when its source is deleted or the project changes.

- Basis for Expected Behavior:
  Ghost notes are a visual reference to project data. Deleting the reference source or replacing the project must not leave an operation that crashes the editor.

- Actual Behavior:
  The deletion variant exited with SIGSEGV (code -11) after reopening, about 89 ms after Save As was invoked. The valid project-switch variant also exited with SIGSEGV after project B was loaded and its automation clip was opened. Keeping the ghost source allowed reopening and saving normally.

- Affected Workflow and User Impact:
  Both exercised source-lifecycle changes ended the editing session after ghost-note setup.

- Reproducibility:
  Consistently reproducible

### BUG-025: Changing OpulenZ Base Note changes its Reset target

- Environment and Preconditions:
  Open opulenz-base-edit.mmp with Base Note 57 and imported key ranges disabled, making the root-note strip editable.

- Steps to Reproduce:
  1. Read the initial Base Note context menu Reset value of 57.
  2. Choose a different base key so the saved Base Note becomes 64.
  3. Open its context menu, invoke Reset once, and save.
  4. Compare Reset on the unchanged Base Note and on Pan after changing it from 0 to 4.

- Expected Behavior:
  Reset restores the original Base Note default of 57 after an ordinary edit.

- Basis for Expected Behavior:
  The control presents Reset with its default value. Editing the current value should not replace that reset baseline.

- Actual Behavior:
  After choosing 64, the Reset target itself changed to 64; invoking it left the saved Base Note at 64. The unchanged Base Note remained 57, and Pan correctly reset from 4 to 0.

- Affected Workflow and User Impact:
  Reset leaves the instrument transposed to the edited base key instead of restoring its original tuning baseline.

- Reproducibility:
  Consistently reproducible

### BUG-026: Releasing a typing note in Settings leaves it sounding for at least ten seconds

- Environment and Preconditions:
  Open TripleOscillator once to establish typing-key audition, then focus Song Editor. Ordinary release with unchanged focus has been confirmed to stop the note.

- Steps to Reproduce:
  1. Hold the z key while Song Editor has focus.
  2. While holding z, open Edit → Settings.
  3. Release z with Settings open and monitor for 10 seconds.
  4. Dismiss Settings and use Song Editor Play/Stop for cleanup.

- Expected Behavior:
  Releasing the typing key stops its audition note despite the Settings focus change.

- Basis for Expected Behavior:
  A keyboard audition note follows its key-down/key-up lifetime; opening an application dialog should not lose the release.

- Actual Behavior:
  The tone persisted throughout the 10 seconds after release, with captured RMS about 5280–5305 in 16-bit PCM units. It stopped after Settings dismissal and transport cleanup. Starting the same hold → Settings → release sequence from the instrument window instead became exactly silent after release.

- Affected Workflow and User Impact:
  The note continues without a held key and requires explicit cleanup, interrupting editing and monitoring.

- Reproducibility:
  Consistently reproducible

### BUG-027: Undoing source-clip deletion loses a Peak Controller link

- Environment and Preconditions:
  Open peak-volume.mmp with the source Peak Controller named QA source Peak and linked to a second sustained instrument Volume. The source effect is muted so recorded audio isolates the controlled output.

- Steps to Reproduce:
  1. Play and capture the working rhythmic volume modulation, then save the linked state.
  2. Middle-click to delete the source note clip.
  3. Press Undo once, inspect the restored clip and controller, then replay and save.

- Expected Behavior:
  Undo restores the deleted clip while preserving its existing controller identity, name, and destination link.

- Basis for Expected Behavior:
  Undo should reverse the deletion without discarding unrelated controller connections in the restored project.

- Actual Behavior:
  The note clip returned, but QA source Peak became Controller 1 with a changed effect ID and the destination Volume connection disappeared. Before deletion, the output alternated between RMS about 5400 and exact silence; after Undo, it stayed near RMS 5300 throughout.

- Affected Workflow and User Impact:
  The visible clip is restored while its rhythmic modulation is lost, changing project playback after Undo.

- Reproducibility:
  Consistently reproducible

### BUG-028: Echo Delay Line drops echoes from short source notes at its default Decay

- Environment and Preconditions:
  Open echo1-target.mmp at 120 BPM. It uses the installed CMT Echo Delay Line variant delay_1s, delay 500 ms, feedback 0.5, wet level 1, and the default effect Decay of 1 ms. Three source notes of 12 ticks start at ticks 0, 192, and 384.

- Steps to Reproduce:
  1. Play and capture the short notes, then export through the GUI.
  2. Inspect the 500 ms delayed windows following each note.
  3. Compare the supplied project with 48-tick quarter notes through the same effect, and the dry 12-tick source.

- Expected Behavior:
  The chosen delay emits an echo 500 ms after a note, even when the input note ends before that delay.

- Basis for Expected Behavior:
  Echo Delay Line explicitly supplies a delay time and feedback. Delayed output is expected to follow that time rather than require continued input until the echo begins.

- Actual Behavior:
  The short input notes appeared at 0, 2, and 4 seconds, but the expected delayed windows were exact digital zero. The 48-tick comparison produced a clear echo, with RMS 0.04866 from 0.625 to 0.745 seconds. The dry short-note control confirmed the source, with RMS 0.09730.

- Affected Workflow and User Impact:
  Short notes lose their configured echoes with this default Decay setup, while longer notes echo normally.

- Reproducibility:
  Consistently reproducible

### BUG-029: Octave transposition collapses distinct notes at the upper pitch limit

- Environment and Preconditions:
  Open 1367-target.mmp with two selected notes at pitches 107 and 104, starting at ticks 0 and 48. This build supports pitches 0–127.

- Steps to Reproduce:
  1. Open Piano Roll and select both notes with Ctrl+A.
  2. Press Ctrl+Up twice, then save and inspect the pitches and start positions.
  3. Compare a lower pair at pitches 50 and 53 transposed upward once.

- Expected Behavior:
  An octave transpose preserves the interval, or safely refuses a move that cannot fit within the available pitch range.

- Basis for Expected Behavior:
  Octave transposition applies the same pitch shift to the selected notes. Preserving their interval is the defining musical invariant of that operation.

- Actual Behavior:
  Both target notes became pitch 127, collapsing their three-semitone interval. Their start ticks remained 0 and 48. The lower comparison became 62 and 65, preserving both its interval and timing.

- Affected Workflow and User Impact:
  A grouped transpose at the upper boundary destroys the selected melodic pitch relationship.

- Reproducibility:
  Consistently reproducible

### BUG-030: A released typing note keeps sounding while the Edit menu remains open

- Environment and Preconditions:
  Open TripleOscillator and confirm typing-key audition works. Open the Edit menu before pressing the note key.

- Steps to Reproduce:
  1. With Edit still open, press and hold z, then release it.
  2. Leave the menu open for about 0.8 seconds after release and inspect the lit key and audio.
  3. Press Escape to dismiss the menu and monitor the output.

- Expected Behavior:
  Key release ends the audition note while the menu has focus.

- Basis for Expected Behavior:
  An audition note should follow the key-down/key-up lifetime. A menu receiving the key release should not leave that note active.

- Actual Behavior:
  The key remained lit and the tone remained audible at the screenshot 0.807 seconds after release. Escape stopped it, and no persistent sound remained after dismissal. An ordinary closed-menu release stopped after about 26 ms.

- Affected Workflow and User Impact:
  Note release is delayed for the duration of the open menu; Escape provides recovery.

- Reproducibility:
  Consistently reproducible

### BUG-031: Dragging Song Editor or Piano Roll above the workspace hides their title controls

- Environment and Preconditions:
  Use movable Song Editor and Piano Roll child windows beneath the main menu and toolbar.

- Steps to Reproduce:
  1. Song Editor variant: first drag the title bar downward within the visible workspace, then drag it upward past the top toolbar boundary.
  2. Try to retrieve the window by dragging the remaining visible upper edge.
  3. Piano Roll variant: open Piano Roll, drag its title bar above the same boundary, and try the same ordinary recovery.
  4. Compare moving each window down and back while its title remains within the visible workspace.

- Expected Behavior:
  Ordinary dragging at the workspace boundary keeps the title controls reachable or allows the window to be retrieved using visible controls.

- Basis for Expected Behavior:
  These child windows are movable through their title bars. Basic window manipulation should preserve access to the handle and controls needed to move them back.

- Actual Behavior:
  Song Editor and Piano Roll titles slid behind the main toolbar and could no longer be grabbed. The attempted drag from the remaining upper edge did not recover them. Song Editor transport controls also became hidden. Movement within the visible region worked.

- Affected Workflow and User Impact:
  Normal window movement makes the editor handles, and in the Song Editor case its transport controls, inaccessible through the tested drag route.

- Reproducibility:
  Consistently reproducible

### BUG-032: Mute automation leaks another instrument into an isolated exported stem

- Environment and Preconditions:
  Open stems-1478-correct-pitch.mmp with pure sine tracks A at 440 Hz and B at 880 Hz. B mute automation alternates 1/0/1/0 each quarter bar. A full-song capture confirms B becomes active in its unmuted quarters.

- Steps to Reproduce:
  1. Use the native Export Tracks command to export WAV stems.
  2. Inspect track A’s stem during the quarters where B automation unmutes B.
  3. Compare the supplied copy with B mute automation disabled.

- Expected Behavior:
  Track A’s isolated stem contains only A, regardless of mute automation belonging to track B.

- Basis for Expected Behavior:
  Export Tracks produces separate track outputs. Automation on another track should not override that isolation.

- Actual Behavior:
  A’s stem contained 880 Hz at essentially the same amplitude as its intended 440 Hz component: both were about 0.2 full scale in B’s unmuted quarters. B also appeared in its own stem. With B automation disabled, A’s 880 Hz component remained below 3.5×10^-6 while 440 Hz remained near 0.2.

- Affected Workflow and User Impact:
  The exported A stem contains another instrument at its normal level, defeating track separation for subsequent mixing.

- Reproducibility:
  Consistently reproducible

### BUG-033: One Undo leaves a clip behind after duplicating two selected clips across tracks

- Environment and Preconditions:
  Open two-clips.mmp with adjacent TripleOscillator tracks A and B, each containing one 192-tick clip with pitches 57 and 64 respectively.

- Steps to Reproduce:
  1. Use the Song Editor selection rectangle to select both clips.
  2. Ctrl-drag the pair to a later position in one grouped duplication gesture.
  3. Press Ctrl+Z once and save.
  4. Compare Ctrl-dragging and undoing a single clip.

- Expected Behavior:
  One Undo removes both clips created by the single grouped duplication action.

- Basis for Expected Behavior:
  A grouped user edit should be reversed as one Undo operation, restoring the preceding arrangement.

- Actual Behavior:
  The duplication produced four clips. One Undo left one clip on A but two on B, including an unwanted B duplicate at tick 432. The single-clip comparison returned to one clip on each track.

- Affected Workflow and User Impact:
  Undo leaves an unintended arrangement copy after the grouped edit.

- Reproducibility:
  Consistently reproducible

### BUG-034: Valve Saturation output falls silent after the initial low-level transient

- Environment and Preconditions:
  Open valve-target.mmp with LB302 track Volume at 1% upstream of a Master Valve Saturation effect, plugin valve_1209/valve. Distortion is 1 and Character is 0. Three one-second notes start at 0, 2, and 4 seconds.

- Steps to Reproduce:
  1. Play and capture the low-level source through Valve Saturation, then export it.
  2. In the same session, bypass the effect and confirm the notes return, then re-enable it.
  3. Compare dry low-level output and live playback with input Volume at 100%.

- Expected Behavior:
  The effect continues processing each note instead of losing all output after the initial transient.

- Basis for Expected Behavior:
  An enabled saturation effect should remain a functioning audio processor across successive valid input notes.

- Actual Behavior:
  Live output contained a brief initial transient and then exact silence through the later notes. Exported output last became nonzero at 0.26120 seconds. Bypass restored note output; re-enabling again gave a brief transient followed by silence. Higher-level live playback processed all three notes, but its separate export also fell silent after an initial transient.

- Affected Workflow and User Impact:
  The effect removes subsequent notes from playback and export in this setup; bypass restores the low-level source.

- Reproducibility:
  Consistently reproducible

### BUG-035: Muting a Song Editor Pattern track removes filtering from a sounding note tail

- Environment and Preconditions:
  Open bb-filter-tail.mmp at 140 BPM with a Pattern Editor 110 Hz saw note, native Envelope/LFO low-pass filter at 350 Hz and wet level 1. The song pattern clip is 768 ticks; the sustained note is 720 ticks, about 6.43 seconds.

- Steps to Reproduce:
  1. Start Song Editor playback.
  2. While the note is still held, mute the Song Editor Pattern track; the recorded action occurred about 1.78 seconds after Play.
  3. Capture the remaining tail.
  4. Compare Ctrl-right-click muting the internal Pattern Editor clip during the same held-note phase.

- Expected Behavior:
  Any note tail allowed to finish after track mute retains the filter already applied to that note.

- Basis for Expected Behavior:
  Mute controls whether a track contributes sound; it should not remove an existing instrument filter from a tail that continues playing.

- Actual Behavior:
  After Song Editor track mute, energy above 1 kHz rose from a fraction of 0.0002217 to 0.060684, and RMS rose from 0.11270 to 0.14407. The tail continued with exposed high harmonics. Muting the internal clip at about 1.97 seconds kept the filtered spectrum and RMS stable.

- Affected Workflow and User Impact:
  Muting the track changes the sound of its continuing tail to a much less filtered signal.

- Reproducibility:
  Consistently reproducible

### BUG-036: ZynAddSubFX export loses a fractional microtonal scale

- Environment and Preconditions:
  Open zyn-scale.mmp with repeated pitch 70 and enable ZynAddSubFX Microtonal tuning. Use the four-tone fractional scale 9/8, 5/4, 3/2, 2/1. The equivalent cents values are 203.910002, 386.313714, 701.955001, and 1200.000000.

- Steps to Reproduce:
  1. Enter the fractional scale through the native Scale/Retune controls and capture live playback.
  2. Export the song through the LMMS GUI to a 44100 Hz WAV.
  3. Compare the equivalent scale entered as the supplied decimal cents values.

- Expected Behavior:
  Export preserves the selected tuning and the note frequency heard in live playback.

- Basis for Expected Behavior:
  Ratios and their equivalent cents values describe the same tuning. Export should preserve the project’s selected scale.

- Actual Behavior:
  Fractional-scale live playback had a fundamental of 3959.92 Hz, while the exported note was 932.32 Hz, matching the equal-tempered output for that note and transposition. Decimal-scale live playback and export both measured 3959.92 Hz.

- Affected Workflow and User Impact:
  Exported music loses the fractional tuning used in live playback.

- Reproducibility:
  Consistently reproducible

### BUG-037: ZynAddSubFX cannot paste a copied Resonance curve into another instance

- Environment and Preconditions:
  Open zyn-two.mmp with separate source and destination ZynAddSubFX instances. In each native GUI, open Edit instrument → ADsynth → Resonance and enable Resonance. The destination starts with a flat curve.

- Steps to Reproduce:
  1. In the source Resonance panel, click RND1 to create a nonflat curve.
  2. Click C and choose Copy to Clipboard.
  3. Open the destination Resonance panel, click P, and inspect Paste from Clipboard; attempt the disabled button and dismiss the dialog.
  4. Save the project. As a separate normal control, drag control.xiz from LMMS MyPresets onto a fresh ZynAddSubFX instrument and inspect its Resonance curve.

- Expected Behavior:
  The Resonance Copy/Paste controls transfer the authored curve to the other instance.

- Basis for Expected Behavior:
  The native Resonance panels explicitly expose Copy to Clipboard and Paste from Clipboard for this data type.

- Actual Behavior:
  Paste from Clipboard was disabled in the destination and its 256 points remained flat at 64. The copied source had 63 distinct point values ranging from 17 to 123. The separate MyPresets instrument-preset load succeeded: all 256 saved Resonance points matched the bundled Resonance Pad2 preset, with 78 distinct values.

- Affected Workflow and User Impact:
  The visible clipboard workflow cannot transfer the authored Resonance curve between these two instances. Ordinary instrument-preset loading can carry a nonflat curve.

- Reproducibility:
  Consistently reproducible

### BUG-038: Record while playing followed by Play/Pause suppresses Piano Roll note preview

- Environment and Preconditions:
  Open the supplied TripleOscillator baseline in Piano Roll. A fresh comparison confirms that holding the mouse down on a newly placed note for one second produces audible preview.

- Steps to Reproduce:
  1. Click Record while playing.
  2. Click Play/Pause twice, with about half a second between actions.
  3. Place a new note by holding the mouse button down for one second and monitor its preview.
  4. Save the edited project and compare the same held placement without the record/play sequence.

- Expected Behavior:
  Mouse placement continues to audition notes after the recording/transport sequence.

- Basis for Expected Behavior:
  Piano Roll note placement provides audition feedback. Changing transport mode should not leave subsequent ordinary note editing silently disabled.

- Actual Behavior:
  The held target placement produced exact digital silence although the new note was retained in the project. The fresh comparison produced a peak of 9677 and RMS 3709.35 in 16-bit PCM units.

- Affected Workflow and User Impact:
  Piano Roll editing loses audible note-placement feedback after the exercised mode sequence.

- Reproducibility:
  Consistently reproducible

### BUG-039: FreeBoy exports nonzero audio with every channel output disabled

- Environment and Preconditions:
  Open freeboy-target.mmp with Bass at 0, all eight channel/stereo output enable switches off, and eight repeated short notes across four bars.

- Steps to Reproduce:
  1. Inspect the FreeBoy channel switches and save the settings.
  2. Export through the GUI to a 44100 Hz WAV.
  3. Compare the supplied copy with channel 1 enabled and the empty-track copy.

- Expected Behavior:
  Disabling every sound-channel output produces digital silence, including at note boundaries.

- Basis for Expected Behavior:
  The channel output switches disable the corresponding sound sources. With every output disabled, no channel audio should enter the export.

- Actual Behavior:
  The disabled-channel export contained note-gated offsets and transients, with peak 0.10546875 full scale, RMS 0.0550904, and 192560 nonzero channel samples. The empty-track export was exactly zero; enabling channel 1 produced ordinary nonzero output.

- Affected Workflow and User Impact:
  Unwanted audio remains in the exported file despite disabling every FreeBoy channel output.

- Reproducibility:
  Consistently reproducible

### BUG-040: Linear gain automation has abrupt block-aligned steps at 300 BPM

- Environment and Preconditions:
  Open gain-ramp-target.mmp at 300 BPM with 44100 Hz audio and a 256-frame buffer. A fixed 440 Hz TripleOscillator carrier passes through the native Amplifier, whose Gain rises linearly from 0 to 100 over one bar.

- Steps to Reproduce:
  1. Export the automated project through the GUI.
  2. Inspect the amplitude envelope after separating the carrier waveform from its gain.
  3. Compare gain-ramp-control.mmp, which uses the same ramp at 120 BPM.

- Expected Behavior:
  The linear automation changes gain smoothly at the selected tempo.

- Basis for Expected Behavior:
  The automation interpolation is explicitly linear; adjacent rendered gain values should follow that ramp without large extra block-boundary jumps.

- Actual Behavior:
  At 300 BPM the largest normalized gain step was 0.00522985, compared with an ideal per-sample step of 0.0000283447. Of the 50 largest measured events, 45 exceeded 0.001 and all 45 aligned with 256-frame boundaries. At 120 BPM the maximum was 0.0000322494, with no comparable large jumps.

- Affected Workflow and User Impact:
  The rendered linear ramp contains abrupt gain discontinuities of about 0.52 percentage points.

- Reproducibility:
  Consistently reproducible

### BUG-041: Accepting an LFO connection for the Scale dropdown crashes LMMS

- Environment and Preconditions:
  Use a project containing native LFO Controller 1 and open Edit → Scales and keymaps. The Scale dropdown is available; changing it manually from slot 0 to slot 1 selects the 24-tone scale without a crash.

- Steps to Reproduce:
  1. Right-click the Scale dropdown arrow and choose Connect to controller.
  2. In the connection dialog, disable MIDI controller, enable User controller, and select Controller 1.
  3. Click OK to accept the connection.

- Expected Behavior:
  Accepting a connection either applies it safely or declines an unsupported connection without terminating LMMS.

- Basis for Expected Behavior:
  The dropdown itself exposes Connect to controller. Completing that offered operation should preserve application stability.

- Actual Behavior:
  LMMS exited with SIGSEGV (code -11) about 29.8 ms after OK, before playback started. The unlinked manual scale change had updated the visible 24-tone scale and kept the application running.

- Affected Workflow and User Impact:
  Accepting the controller connection immediately ends the editing session, preventing further scale editing or saving.

- Reproducibility:
  Consistently reproducible

### BUG-042: Moving AFP Start after linking it to End crashes LMMS

- Environment and Preconditions:
  Open afp-linked-target.mmp with a valid WAV in AudioFileProcessor, Loop enabled, Start 0.2, End 0.8, and Loop Back 0.2. A separate comparison uses the same bounds with no sample loaded.

- Steps to Reproduce:
  1. Ctrl-drag the Start knob onto End to create a direct parameter link.
  2. Move Start by three mouse-wheel steps.
  3. Compare the same operation in the empty AudioFileProcessor instance.
  4. For normal controls, move Start without linking, and separately link Volume to Pan and move that pair.

- Expected Behavior:
  Linked sample bounds remain editable without terminating the application.

- Basis for Expected Behavior:
  Direct parameter linking is an exposed control operation. Linked bound updates should be validated or rejected safely.

- Actual Behavior:
  Moving linked Start caused SIGSEGV (code -11) in both loaded and empty AudioFileProcessor instances. Unlinked Start movement worked, and the Volume/Pan link could be edited and saved normally.

- Affected Workflow and User Impact:
  Editing the linked sample bounds ends the whole application session. The failure also occurs without a loaded sample.

- Reproducibility:
  Consistently reproducible

### BUG-043: A tempo-synced LFO gradually leads the quarter-note grid

- Environment and Preconditions:
  Open lfo32-target.mmp at a constant 128 BPM for 32 bars, with no tempo automation. A native saw LFO is synced to quarter notes and controls Amplifier Gain on the left channel; the right channel carries the same dry carrier as a reference. The saved synced period is 0.46875 seconds.

- Steps to Reproduce:
  1. Export the 32-bar project through the GUI; the resulting audio is about 59.9946 seconds.
  2. Derive the gain envelope from the left/right ratio and measure successive saw resets against the 128 BPM quarter-note grid.
  3. Inspect the supplied unsynced comparison as a separate modulation control.

- Expected Behavior:
  The synced LFO maintains its selected quarter-note period throughout the fixed-tempo song.

- Basis for Expected Behavior:
  At 128 BPM, one quarter note is exactly 60/128 = 0.46875 seconds. A quarter-note tempo-sync setting should retain that period rather than accumulate drift.

- Actual Behavior:
  The fitted reset period was 0.468651376 seconds. The resets progressively led the grid by about 9.468 ms after 96 quarters, at bar 25, and about 12.5 ms near the end of 32 bars. The unsynced control had a separate period of about 2.134889 seconds.

- Affected Workflow and User Impact:
  Tempo-synced gain modulation drifts relative to the musical grid over the song despite constant tempo.

- Reproducibility:
  Consistently reproducible

### BUG-044: Opening the LMMS file picker replaces an existing shared Qt sidebar bookmark

- Environment and Preconditions:
  This check combines a Qt 5.15.3 QFileDialog component helper with a real LMMS desktop File Open dialog. Both use the same isolated XDG_CONFIG_HOME. The helper adds an existing unique folder through public QFileDialog.setSidebarUrls and verifies it across two helper-only reopenings.

- Steps to Reproduce:
  1. Run the supplied QFileDialog helper to add the unique folder and reopen the dialog twice, retaining the three-URL sidebar baseline.
  2. Open LMMS File → Open and cancel the picker.
  3. Reopen the ordinary Qt helper and inspect its sidebar URLs. The recorded sequence includes a second LMMS Open/Cancel cycle after the first.

- Expected Behavior:
  Opening and canceling an LMMS picker preserves pre-existing shared Qt sidebar bookmarks.

- Basis for Expected Behavior:
  A saved file-picker bookmark is user navigation state. Merely opening another application’s file picker should not remove that existing state.

- Actual Behavior:
  The original helper receipts retained three URLs including the unique folder. After the LMMS action, the shared list contained seven LMMS locations and omitted that bookmark. The snapshot before the second Open/Cancel already contained the replacement list; the final helper confirmed the same loss.

- Affected Workflow and User Impact:
  A pre-existing bookmark disappears from ordinary Qt file dialogs after use of the LMMS picker.

- Reproducibility:
  Consistently reproducible

### BUG-045: Changing time signature hides the second Pattern Editor clip while its notes still play

- Environment and Preconditions:
  Open two-distinct-bb.mmp at 4/4 with two patterns: A contains four quarter steps and B contains three offbeat notes. Select B and confirm its clip is visible.

- Steps to Reproduce:
  1. With B selected, change the song time signature from 4/4 to 5/4.
  2. Select A, then return to B using the Song Editor pattern buttons.
  3. Inspect Pattern Editor, save, and play B.
  4. Compare switching A/B without changing the original 4/4 meter.

- Expected Behavior:
  The meter change preserves B’s visible editable clip and its note content.

- Basis for Expected Behavior:
  Changing time signature should retain the project’s notes and provide a visible representation for the pattern that is selected.

- Actual Behavior:
  B’s note clip disappeared from Pattern Editor after switching back. Its three notes remained in the saved project and played audibly. At unchanged 4/4, B’s three offbeat notes remained visible after switching A/B and played normally.

- Affected Workflow and User Impact:
  The selected pattern still produces audio, but its clip is no longer visible for ordinary editing.

- Reproducibility:
  Consistently reproducible
