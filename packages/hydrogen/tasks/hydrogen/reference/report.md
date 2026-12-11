# Bug QA Report

## Basic Information

- Software Under Test: Hydrogen
- Software Version: 2.0.0-pre-alpha; source commit 2c4a951f1aafc91134719b12b7772a4e373cd444
- Shared Test Environment: Ubuntu 22.04 x86_64 desktop VMs running the fixed build. Methods and observation times vary by finding; component probes are labeled explicitly.

## Bug List

### BUG-001: Double-clicking a folder closes the Audio File Browser instead of opening it

- Environment and Preconditions:
  The target and control were observed in the installed GUI.
  In the running Hydrogen desktop, open the bundled demo song and select the Kick-Softest.wav layer in Component. Create a folder `qa-dir-probe/child` under `/home/qa/work` and copy bundled GMRockKit `Kick-Softest.wav` into `child/fixture.wav` (SHA256 `43045c87cb4f747f142d7ffb02a4acfa56213506f62b8ed31b120a4d49cc9119`).

- Steps to Reproduce:
  1. Click Replace layer to open Audio File Browser.
  2. Enter `/home/qa/work/qa-dir-probe/` in the browser path bar and press Enter. Confirm that the `child` folder row is visible.
  3. Double-click the `child` folder row (two left clicks about 100 ms apart).
  4. As a control, reopen Audio File Browser and enter `/home/qa/work/qa-dir-probe/child/` directly in the path bar.

- Expected Behavior:
  Double-clicking `child` should navigate into that folder while keeping the browser open and show `fixture.wav` for selection.

- Basis for Expected Behavior:
  Audio File Browser labels the row as a folder and provides a path bar for directory navigation. The normal chooser behavior is to enter a folder to reach files, and the direct-path control confirms this child folder and WAV are available. Hydrogen issue #2287 also describes double-clicking a directory as an attempt to open it.

- Actual Behavior:
  Immediately after the double-click, the Audio File Browser window disappeared and the Hydrogen main window remained. The chooser did not display `fixture.wav`. In the direct-path control, the same folder stayed open and `fixture.wav` appeared in the file list.

- Affected Workflow and User Impact:
  A user navigating folders by double-click while replacing a sample loses the file chooser before selecting a replacement. The same folder can be reached through the path bar.

- Reproducibility:
  Consistently reproducible

### BUG-002: Reopening a Start-trimmed sample subtracts the Start offset again in Sample Editor

- Environment and Preconditions:
  The target and control were observed in the installed GUI.
  In the fixed Hydrogen desktop, open the bundled demo song and its GMRockKit `Kick-Soft.wav` layer in Sample Editor. Use a disposable song. The initial editor shows Start 0 and End 20213 frames.

- Steps to Reproduce:
  1. As a control, move only the upper Loop marker to frame 9261 with Loop Count 0, make no Start/End trim, then click Apply Changes, close and reopen Sample Editor; observe Start 0 and End 20213.
  2. Drag the Start marker in the lower waveform to 9120 frames. Observe End 20213 and the proposed new sample length of 11093 frames.
  3. Click Apply Changes, close Sample Editor, and reopen it on the same layer without another edit.

- Expected Behavior:
  Reopening the applied Start trim should show a consistent current sample range. The editor should not subtract the old Start offset a second time merely because the window reopened.

- Basis for Expected Behavior:
  The editor labels Start, End, and new sample length in frames. Before Apply, 20213 minus 9120 equals the displayed 11093-frame proposal. Issue #2287 describes a cropped waveform and offset Start marker after reopening. The no Start/End trim Apply/reopen control retained the full 20213-frame range.

- Actual Behavior:
  Before Apply, Start was 9120, End was 20213, and the proposed length was 11093. After reopening with no further trim, Start remained 9120 but End became 11093, so the proposed length fell to 1973 frames. The top waveform was cropped. In the no Start/End trim control, Start stayed 0 and End stayed 20213. This check did not establish loss of saved audio data.

- Affected Workflow and User Impact:
  A user revisiting a Start-trimmed sample sees a second, unrequested reduction in the editor's proposed range, which makes subsequent preview and editing decisions unreliable.

- Reproducibility:
  Consistently reproducible

### BUG-003: Reopening a MIDI action row shows a saved negative parameter as zero and overwrites it after another edit

- Environment and Preconditions:
  The target and control were observed in the installed GUI.
  Use the fixed Hydrogen 2.0.0-pre-alpha GUI and a disposable user preferences file. In MIDI Control > Midi Actions, create a NOTE event with E. Para. 0 and action `SELECT_NEXT_PATTERN_RELATIVE`, then manually set Para. 1 to `-1`. This action permits a negative relative offset; the row displays `-1` immediately after editing.

- Steps to Reproduce:
  1. Close Hydrogen normally so the mapping is saved, then restart the same fixed binary with the frozen launcher environment. Confirm the saved `hydrogen.conf` has `<parameter>-1</parameter>` for the action.
  2. Open MIDI Control > Midi Actions. Inspect Para. 1 in the saved row.
  3. Change only E. Para. from 0 to 1 in that row, close the dialog, and exit Hydrogen normally. Compare the before and after preferences XML.

- Expected Behavior:
  The saved relative action parameter remains `-1` when the table is initialized and when an unrelated event parameter is edited. The UI should display the persisted value.

- Basis for Expected Behavior:
  The GUI accepts and initially shows `-1`, the preferences XML saves it, and the action name specifies a relative pattern selection. PR #2329 describes loss of `-1` for `SELECT_NEXT_PATTERN_RELATIVE` on table initialization; the observed XML before/after edit independently establishes persistence loss on this fixed build.

- Actual Behavior:
  After restart, the saved preferences XML still has action parameter `-1`, but the Midi Actions row displays `0`. Merely closing this row without editing leaves the XML at `-1`. After changing only E. Para. from 0 to 1 and exiting normally, the XML contains E. Para. 1 and action parameter `0`; the saved negative offset was overwritten.

- Affected Workflow and User Impact:
  Editing an existing MIDI mapping can silently replace a previously saved previous-pattern offset with zero, changing the mapping without the user changing its action parameter.

- Reproducibility:
  Consistently reproducible

### BUG-004: Sample Editor preview follows an unapplied Start edit visually but plays the original sample

- Environment and Preconditions:
  The target and control were observed in the installed GUI.
  Use the fixed Hydrogen 2.0.0-pre-alpha GUI with the bundled GMRockKit `Kick-Softest.wav` layer (19837 frames) in Sample Editor. The PulseAudio sink monitor `qa_hydrogen.monitor` is available for recording the editor's preview. Work on a disposable song because the final control uses Apply Changes. Neither is an exact UI-event time.

- Steps to Reproduce:
  1. With Start 0 and End 19837, click Play and capture the preview as a baseline.
  2. Set Start to 10000 in the editor, leaving End at 19837. Do not click Apply Changes. Confirm the editor shows `new sample length: 9837 frames` and the Start marker at 10000.
  3. Click Play again, observe the moving playhead, and capture the audio output.
  4. Click Apply Changes and Play once more as a control. Compare the beginning of all three recordings.

- Expected Behavior:
  The preview's audible sample and playhead should use the same pending Start range, or both should remain on the original sample until Apply. A playhead presented as previewing the pending edit should not accompany the untrimmed audio.

- Basis for Expected Behavior:
  The editor displays Start 10000 and the pending 9837-frame length during the second preview. Issue #2287 explicitly describes the playhead following pending Start/End edits while the original sample is played. The baseline and post-Apply controls establish which audible attack belongs to each range on this fixed build.

- Actual Behavior:
  Before Apply, the playhead advanced while the UI still showed Start 10000 and the pending 9837-frame range, but the recorded preview retained the baseline attack. The baseline and unapplied captures had near-identical first 30 ten-millisecond RMS windows after onset, including a large attack at window 19. The post-Apply capture differed in its early waveform, but an attack also appeared later, about 0.302 seconds after onset. That control establishes a changed preview; it does not establish removal of the attack or silence.

- Affected Workflow and User Impact:
  A user previewing a Start trim before committing it hears the old sample while the editor indicates the new range. This can lead to approving or rejecting an edit based on the wrong sound.

- Reproducibility:
  Consistently reproducible

### BUG-005: Hear new notes Off still sounds Pattern Editor sidebar and newly inserted grid notes

- Environment and Preconditions:
  The target and control were observed in the installed GUI.
  Use the fixed Hydrogen 2.0.0-pre-alpha GUI with the bundled GMRockKit, a disposable song, PulseAudio sink `qa_hydrogen.monitor`, and stopped transport. The Pattern Editor has an audible Snare row and a speaker control whose tooltip says `Hear new notes`.

- Steps to Reproduce:
  1. With Hear new notes on, click Snare in the Pattern Editor sidebar and record the monitor output.
  2. Click the speaker control once. Verify the status bar reads `Hear new notes = Off`; click the same Snare row and record the output.
  3. With the pencil tool and Off still shown, click an empty position in the Snare grid to add a note and record the output.
  4. Turn Hear new notes back on, verify `Hear new notes = On`, insert a second Snare note at another position, and record this normal control. Record the monitor with no click while transport remains stopped.

- Expected Behavior:
  When Hear new notes is Off, clicking an instrument in the Pattern Editor sidebar or inserting a note in its grid should not play that instrument. Both actions should be audible when the toggle is On.

- Basis for Expected Behavior:
  The control is labeled `Hear new notes`, the GUI explicitly confirms Off and On states, and the full saved body of Hydrogen PR #2108 says the button affects notes triggered via the sidebar and that the whole pattern editor is muted when unchecked. The fixed-build no-click and On recordings establish the actual output path; hosted PR comments were not independently recovered.

- Actual Behavior:
  With Off displayed, the sidebar click and grid insertion each produced a Snare sound on the Pulse monitor. The pre-click portions were silent or near silent, while the post-click peaks were 13,573 and 13,024 PCM counts respectively. With On displayed, the corresponding peaks were 13,570 and 13,393. The no-click recording had peak 0. After waiting two seconds with Off displayed, a second sidebar click again produced a 13,024 PCM peak from a near-silent pre-click segment. The grid screenshots show a note at each clicked position; transport was stopped throughout.

- Affected Workflow and User Impact:
  A user who turns off note audition to edit a pattern quietly still hears both sidebar selection and new notes. This report concerns Pattern Editor audition only; it does not claim transport, Sample Editor, MIDI output, or saved-song corruption.

- Reproducibility:
  Consistently reproducible

### BUG-006: MIDI export crashes when a loaded song contains a note with no matching instrument

- Environment and Preconditions:
  The target and control were observed in the installed GUI.
  Use the fixed Hydrogen 2.0.0-pre-alpha desktop on Ubuntu 22.04.3/Xorg. Start from the attached GUI-saved `r029-base.h2song`, which has one Kick note at position 24 in Pattern 1 and the bundled GMRockKit. Make a local copy in which only that note's `<instrument>` changes from `0` to `999` and `<type>` changes from `Kick` to `Missing_QA_R029`; the drumkit has no such ID or type. This edited song is an explicit missing-instrument fixture, not a song produced by ordinary GUI note entry.

- Steps to Reproduce:
  1. In the GUI, create the one-Kick-note song. Export MIDI in SMF1 single-track mode first with Kick MIDI Channel 2, then with that channel Off. Both exports use distinct writable paths and should complete. Save this Channel-Off song as `r029-base.h2song`.
  2. Open `r029-unmapped-instrument.h2song` in the same fixed GUI. Confirm the title changes to that file and the Hydrogen log says no instrument was found for type `Missing_QA_R029` and ID `999`.
  3. Choose Project > Export MIDI File, keep the same SMF1 mode, choose a distinct writable local `.mid` path, and click Export.

- Expected Behavior:
  Export should either skip the unresolved note or report that it cannot export it while keeping Hydrogen running. A loaded song with one unmatched instrument reference should not terminate the application.

- Basis for Expected Behavior:
  The same note exports successfully with a valid Kick instrument at both MIDI Channel 2 and Off. The fixed loader accepts and retains the edited fixture, explicitly logs that its note has no matching instrument, and exposes Export MIDI File. The full saved body of Hydrogen PR #2266 says an unmapped note caused a MIDI export crash; its January 9, 2026 merge is not an ancestor of this January 5 fixed pin. Hosted PR comments remain unknown. The subsequent fix is supporting context, while the fixed-build target/control establishes the failure.

- Actual Behavior:
  The valid-Kick controls produced 99-byte MIDI files with Channel 2 and with Channel Off, and the Hydrogen window remained open. With the missing-instrument fixture, clicking Export produced no target MIDI file. The child GUI process exited, the parent displayed `Hydrogen exited abnormally`, and the original log recorded `Fatal signal 11` in `SMFWriter::save` at `Instrument::getMidiOutChannel`. Changing only the instrument ID while retaining type `Kick` mapped back to Kick and exported normally.

- Affected Workflow and User Impact:
  Exporting MIDI from a song that contains a note whose former instrument is absent can close the GUI and lose unsaved work. This report is limited to a GUI-loaded, locally edited missing-instrument song; it does not claim that the normal GUI can create that exact orphan state, nor that merely setting MIDI Channel to Off triggers the crash.

- Reproducibility:
  Consistently reproducible

### BUG-007: Sample Editor's main waveform disappears when one stereo channel is silent

- Environment and Preconditions:
  The target and control were observed in the installed GUI.
  Use the fixed Hydrogen 2.0.0-pre-alpha desktop on Ubuntu 22.04.3/Xorg, source commit `2c4a951f1aafc91134719b12b7772a4e373cd444`. Attach the four supplied 44.1 kHz, signed 16-bit PCM WAV fixtures through the Kick layer's Replace command in a disposable song. Each contains the same 8 Hz, 0.8-second signal at about 10669 PCM RMS where active: `r031-left-low.wav` has a silent right channel, `r031-right-low.wav` has a silent left channel, `r031-both-low.wav` has the signal in both channels, and `r031-mono-low.wav` is mono. The generated files and their hashes are included with this report.

- Steps to Reproduce:
  1. In Component, select Kick's first layer and use Replace to load `r031-left-low.wav`. Open that layer in Sample Editor and inspect the two large waveform rows and the processed preview at the bottom.
  2. Close the editor without applying changes. Repeat Replace and Sample Editor for `r031-right-low.wav`.
  3. As matched controls, repeat with `r031-both-low.wav` and `r031-mono-low.wav`, without changing the editor or display settings.

- Expected Behavior:
  The large main waveform view should show the nonzero signal in the active stereo channel. A silent other channel must not make both displayed rows flat.

- Basis for Expected Behavior:
  The four WAVs have the same active-channel samples and their channel RMS values were checked from the files. The fixed GUI's bottom processed preview displays the active signal even in both single-sided stereo cases. Mono and identical-channel stereo controls draw the same waveform in the large view. PR #2303's saved full body explicitly describes a later correction to the Sample Editor's left/right envelope rendering; that later change is context, while the fixed-build controls establish the observed failure. The saved issue #2287 body does not itself describe this stereo variant, and hosted PR discussion completeness is unknown.

- Actual Behavior:
  With either one-sided stereo fixture, both large main waveform rows appear as flat horizontal lines, although the bottom processed preview shows the signal. With the same signal in both stereo channels, both main rows draw a clear sine wave; the mono control does too. The two target files reverse which channel is silent and produce the same loss. This observation concerns display only.

- Affected Workflow and User Impact:
  A user editing a stereo sample with a silent channel cannot use the large Sample Editor waveform to locate active-channel transients or set trim markers accurately, even though the sample has nonzero data.

- Reproducibility:
  Consistently reproducible

### BUG-008: Undo after a toolbar BPM change removes the previous note instead of restoring tempo

- Environment and Preconditions:
  Hydrogen 2.0.0-pre-alpha at fixed commit 2c4a951f1aafc91134719b12b7772a4e373cd444, running in the Ubuntu 22.04 Xorg VM. The bundled demo song starts at 115 BPM. A Kick note is added at the second visible grid position as the prior undoable edit.

- Steps to Reproduce:
  1. Click the empty Kick grid position at x=350, y=492 and confirm a new note at the second visible position.
  2. Enter 125 in the main toolbar BPM field and press Return.
  3. Press Ctrl+Z once while the Hydrogen window remains active; compare the note and BPM with the earlier screenshots.

- Expected Behavior:
  Undo of the most recent BPM edit returns the tempo to 115 before removing the earlier note.

- Basis for Expected Behavior:
  The application exposes Undo for song edits and the BPM field is an editable song control. A prior note edit is a matched control: undoing the latest edit should not silently skip the newer tempo change and remove that earlier note.

- Actual Behavior:
  The field changed from 115 to 125. After one Ctrl+Z, BPM still read 125, while the newly added Kick note at x=385 disappeared. The three screenshots preserve the two state changes.

- Affected Workflow and User Impact:
  Undo during tempo adjustment can remove an earlier note while leaving the tempo change in place; the user must discover and repair both changes.

- Reproducibility:
  Consistently reproducible

### BUG-009: Draw remains active in the editor but the saved song records Select mode

- Environment and Preconditions:
  The same fixed Hydrogen VM. The matched song files r148-select-control.h2song and r148-draw-target.h2song differ in their action_mode XML value, 0 versus 1; other song contents match. The former is a disposable copy in /home/qa/work.

- Steps to Reproduce:
  1. Open r148-draw-target.h2song (action_mode=1) and inspect the active toolbar tool: Select is highlighted.
  2. Open r148-select-control.h2song (action_mode=0), click the Draw pencil, and confirm the pencil becomes highlighted.
  3. Draw a blue pattern block in the Song Editor and save with Ctrl+S. Inspect the saved song XML action_mode field.

- Expected Behavior:
  The saved action_mode represents the selected Song Editor tool, and opening action_mode=1 restores Draw.

- Basis for Expected Behavior:
  The song format includes action_mode and the UI presents Select and Draw as Song Editor modes. The two matched inputs and the user-selected pencil give an exact saved-state comparison.

- Actual Behavior:
  The action_mode=1 file opened with Select highlighted. After Draw was selected and a new blue block was saved, the saved control file still contained <action_mode>0</action_mode>. The downloaded saved song and screenshots show both the selected tool and persisted value.

- Affected Workflow and User Impact:
  The selected Song Editor mode is not retained in the song. Reopening a Draw-mode project returns the editor to Select, so a subsequent click can select rather than draw a pattern.

- Reproducibility:
  Consistently reproducible

### BUG-010: Velocity-gap fallback plays the farther sample layer

- Environment and Preconditions:
  Fixed Hydrogen h2cli in the Ubuntu 22.04 VM, CLI installed build (the fixed GUI binary is c3ceb84061efa94f2210734a50f6d02ae4b00a06fad86f8697fdd02b131c1e77). Three matched one-note songs have Kick-Softest.wav on [0,0.4] and Snare-Softest.wav on [0.6,1] in one Kick component, with note velocities 0.35, 0.65 and 0.45. Humanization is zero.

- Steps to Reproduce:
  1. In /home/qa/work, run the actual fixed h2cli three times: LD_LIBRARY_PATH=/opt/swe-gui/app/lib:/opt/swe-gui/app/lib/x86_64-linux-gnu:/opt/swe-gui/app/lib64 /opt/swe-gui/app/bin/h2cli -s /home/qa/work/NAME.h2song -d Auto -o /home/qa/output/verification/NAME.wav, substituting a-control, b-control and gap-target for NAME.
  2. Compare the first 40,000 interleaved PCM samples of the target output with both control outputs after amplitude normalization.

- Expected Behavior:
  The target at velocity 0.45 chooses A, whose upper edge 0.4 is 0.05 away; B begins at 0.6, which is 0.15 away.

- Basis for Expected Behavior:
  The fixed program's sample-layer gap behavior advertises nearest-layer fallback, and PR #640 describes choosing the closest sample layer for velocities in a gap. The two interval boundaries and actual in-range controls provide a measurable selection criterion.

- Actual Behavior:
  The 0.45 target output has cosine similarity 0.9999994193653203 with the B control and -0.07039539004760377 with the A control. It therefore plays the farther high-velocity Snare layer. All three WAVs are 44.1 kHz stereo PCM produced by h2cli.

- Affected Workflow and User Impact:
  A note slightly above the lower layer's boundary can sound the farther, much different sample, causing an unintended timbre jump in a velocity-layered kit.

- Reproducibility:
  Consistently reproducible

### BUG-011: Timing humanization spread halves in seconds when export sample rate doubles

- Environment and Preconditions:
  Fixed Hydrogen h2cli on Ubuntu 22.04. Two matched songs each use one 16-note Kick pattern repeated 20 times in the song sequence, producing 320 evenly spaced notes using the same short click sample. One has humanize_time=0; the other has humanize_time=1. Both set humanize_velocity=0. The only output-rate settings are 44100 and 88200 Hz.

- Steps to Reproduce:
  1. Run the fixed h2cli for each song at each rate: LD_LIBRARY_PATH=/opt/swe-gui/app/lib:/opt/swe-gui/app/lib/x86_64-linux-gnu:/opt/swe-gui/app/lib64 /opt/swe-gui/app/bin/h2cli -s /home/qa/work/MODE.h2song -d Auto -r RATE -o /home/qa/output/verification/many-MODE-RATE.wav. MODE is zero or humanized and RATE is 44100 or 88200.
  2. Run analyze_humanize_many.py over the four actual WAVs. It detects 320 pulse onsets in each and subtracts the same-rate zero-humanization onset from each humanized onset before computing population standard deviation.

- Expected Behavior:
  The same song's timing humanization amount produces comparable onset spread in milliseconds at either output sample rate.

- Basis for Expected Behavior:
  Humanization is a song timing setting, and changing only export sample rate should preserve the musical timing spread in seconds. Saved issue #1686 describes this frame-versus-time discrepancy; the zero-humanization exports establish matched nominal note positions at each rate.

- Actual Behavior:
  The 44.1 kHz output has 625.14 frames or 14.18 ms onset-offset standard deviation; the 88.2 kHz output has 608.29 frames or 6.90 ms. The spread in frames stays similar while the spread in time shrinks by a factor of 2.055. Each rate uses a different random sequence; this is a 320-note distribution comparison, not a same-draw per-note assertion.

- Affected Workflow and User Impact:
  Changing output device or export rate changes the rhythmic looseness of a humanized song without changing its saved humanization setting.

- Reproducibility:
  Consistently reproducible

### BUG-012: MIDI export ignores the enabled global output channel for Kick notes

- Environment and Preconditions:
  Fixed Hydrogen GUI on the Ubuntu 22.04 VM. The song fixture stores Kick MIDI output channel 2 and note 36. Two preference files set global output channel 5, with its enabled flag false or true; the exported event sets are not identical. MIDI Control > Instrument Mapping in the enabled session visibly shows Global Channel checked, value 5, and Kick output channel 5.

- Steps to Reproduce:
  1. Start the fixed Hydrogen executable with --config /home/qa/work/global-off.conf and --song /home/qa/work/mapped-channel-2.h2song. Use Project > Export MIDI File, SMF1 single-track, with Apply humanization unchecked, and save global-off.mid.
  2. Restart with --config /home/qa/work/global-on.conf and the same song. Confirm Global Channel 5 is enabled in MIDI Control > Instrument Mapping. Export the same way to global-on.mid.
  3. Parse both files with parse_midi_channels.py and compare Note-On channel values for Kick pitch 36.

- Expected Behavior:
  When the global output override is enabled at channel 5, the exported Kick Note-On events use channel 5; without it, they use the instrument's stored channel 2.

- Basis for Expected Behavior:
  The GUI explicitly shows the global output-channel override and the Kick row resolves to channel 5 when it is enabled. The same MIDI output mapping should govern a MIDI file intended to represent the song's routed notes; PR #2267 describes applying output mapping to MIDI export.

- Actual Behavior:
  The off file contains 37 Kick pitch-36 Note-On events on zero-based channel 2. The on file contains 42 such events, all still on zero-based channel 2 and none on channel 5, despite the enabled GUI mapping. The on file includes 27 extra Note-On events across the song, so the two exports do not prove identical in-memory song state. The channel discrepancy for observed Kick events is the bounded result.

- Affected Workflow and User Impact:
  A MIDI file exported under a global channel override routes Kick notes to the instrument's old channel, so importing it into a channel-specific downstream setup can select a different instrument or miss the intended channel.

- Reproducibility:
  Consistently reproducible

### BUG-013: Recovered autosave closes without warning although the named song remains unchanged

- Environment and Preconditions:
  Same fixed Hydrogen GUI and VM. The named song QA autosave base has one note; its newer hidden autosave QA recovered content has two.

- Steps to Reproduce:
  1. Open the named base song while its divergent, newer hidden autosave exists.
  2. Choose OK in the recovery dialog and confirm the window title displays QA recovered content under the named filename.
  3. Without editing or saving, press Alt+F4; inspect for an unsaved-changes prompt, the remaining windows, and the named file hash and mtime.

- Expected Behavior:
  Recovered content that differs from the named saved file should be marked modified and protected by the normal unsaved-changes prompt on close.

- Basis for Expected Behavior:
  The recovered song contains an extra note and a different song name, so it is not the persisted named file. Hydrogen uses an unsaved-changes prompt for modified songs; saved PR #1962 also describes the need to mark restored autosaves modified.

- Actual Behavior:
  The recovered title appeared, but Alt+F4 immediately removed the Hydrogen windows with no unsaved-changes dialog. The named file still had its original hash and 03:00 UTC mtime. The recovered edits therefore were not saved or protected by a close warning.

- Affected Workflow and User Impact:
  A user can unknowingly discard recovered notes by closing immediately after restoration.

- Reproducibility:
  Consistently reproducible

### BUG-014: Drumkit::save(target) leaves the live sample path in the source kit

- Environment and Preconditions:
  The real Drumkit component from the fixed Hydrogen 2.0.0-pre-alpha binary runs on the Ubuntu 22.04 VM. The bundled GMRockKit is loaded; its first Kick layer uses Kick-Softest.wav. A new writable target directory is used.

- Steps to Reproduce:
  1. Compile drumkit_component_probe.cpp against the installed fixed headers and libhydrogen-core.
  2. Load the bundled GMRockKit and call Drumkit::save('/home/qa/work/kit-copy'). Print the first layer's sample path before and after, and check the destination file.
  3. In a separate same-directory control, load the copied kit and save it back to its own directory. Compare both path logs and the copied WAV hash.

- Expected Behavior:
  After a successful Drumkit::save(target) copy, the live sample object's filepath should point to its copied file in the target kit directory.

- Basis for Expected Behavior:
  The copied drumkit is intended to own its samples. The target WAV exists and matches the source, while the same-directory control establishes the ordinary path behavior. Later PR #2342 also adds a copied-kit path assertion, outside this pin.

- Actual Behavior:
  Drumkit::save(target) returned true and created the target sample, but the live sample filepath remained under the original bundled GMRockKit. The same-directory control reported its own target path.

- Affected Workflow and User Impact:
  After a successful Drumkit::save(target) copy, the live object still names the source sample, so a later operation reading that filepath may use the source directory.

- Reproducibility:
  Consistently reproducible

### BUG-015: Saving two different samples with the same filename conflates their drumkit layers

- Environment and Preconditions:
  The fixed Hydrogen Drumkit component is called on the VM. Two readable WAVs have different audio and hashes but both are named voice.wav in separate input directories. They are assigned to the first two instruments in a newly saved kit.

- Steps to Reproduce:
  1. Compile drumkit_collision_probe.cpp against the fixed installed library. Load bundled GMRockKit, assign the two distinct voice.wav files to its first two instruments, and save to an empty target directory.
  2. Inspect both filename references in drumkit.xml and hash the sole saved voice.wav.
  3. Repeat with the second input renamed voice-b.wav, keeping its audio unchanged, and compare both saved files and XML references.

- Expected Behavior:
  Two different active samples should remain distinguishable after saving the kit, even when their original basenames are identical.

- Basis for Expected Behavior:
  Saving a kit must preserve each assigned layer's audio. Issues #19 and #142 describe sample substitution with duplicate basenames; the renamed control demonstrates preservation when destination filenames differ.

- Actual Behavior:
  The target save succeeded, but both XML layers reference voice.wav and only input A's audio is present under that name. The renamed control saved two distinct files with their original hashes and distinct XML references.

- Affected Workflow and User Impact:
  A shared kit can silently replace one layer's sound with another after save and reload.

- Reproducibility:
  Consistently reproducible

### BUG-016: Output mapping None creates a MIDI Note-On when a global channel is enabled

- Environment and Preconditions:
  The real MidiInstrumentMap and MidiMessage components from the fixed Hydrogen library run on the Ubuntu 22.04 VM. A synthetic Instrument and Note pair is mapped to note 36 and channel 2; Output Note Mapping is None and global output channel 5 is enabled.

- Steps to Reproduce:
  1. Compile midi_mapping_probe.cpp against the installed fixed headers and libhydrogen-core.
  2. Set Output mapping to None and Global Output Channel to 5, then call MidiInstrumentMap::getOutputMapping and MidiMessage::from for the constructed note.
  3. Keep Output mapping None but set the global output channel to Off (-1) as a control. Compare mapped values and resulting message type, key and channel.

- Expected Behavior:
  None suppresses an outgoing MIDI note regardless of whether a separate global channel is selected.

- Basis for Expected Behavior:
  The Output Note Mapping control labels None as disabling MIDI note output; a channel override should route an existing note, not create one. The Off-channel control confirms the component's suppression path.

- Actual Behavior:
  With global channel 5, the mapping returned note -1/channel 5 and MidiMessage::from produced Type::NoteOn, key 0/channel 5. With global channel Off, it returned Type::Unknown, key -1/channel -1. No physical MIDI packet or external synthesizer was measured.

- Affected Workflow and User Impact:
  The component can construct a note-0 message despite the None mapping.

- Reproducibility:
  Consistently reproducible

### BUG-017: MIDI Monitor displays ALSA channels one below their user-facing numbers

- Environment and Preconditions:
  Fixed Hydrogen GUI on the Ubuntu 22.04 VM with its real ALSA sequencer input port visible as client 128:0. The MIDI Control dialog is open on Incoming. A small ALSA sequencer sender emits Note-On key 36, velocity 100 with raw channel values 0 and 1, corresponding to standard channels 1 and 2.

- Steps to Reproduce:
  1. Open MIDI Control > Incoming and confirm the list is empty.
  2. Compile alsa_note_sender.cpp against libasound and send to Hydrogen's current Midi-In port with raw channel 0. Inspect the incoming row.
  3. Send the same Note-On with raw channel 1 as a comparison. Inspect both rows and the sender logs.

- Expected Behavior:
  The user-facing monitor should label raw ALSA channels 0 and 1 as MIDI channels 1 and 2, respectively.

- Basis for Expected Behavior:
  MIDI channel numbers shown to users are 1 through 16, while ALSA events carry zero-based channel bytes. The saved PR #2264 explains this display conversion and is later than the fixed pin.

- Actual Behavior:
  The GUI showed the first raw-channel-0 event as Channel 0, and the second raw-channel-1 event as Channel 1. Both rows showed the sent Note-On key 36 and velocity 100, so the monitor received the controlled events but displayed raw channel values.

- Affected Workflow and User Impact:
  Users matching a controller or DAW channel to Hydrogen's monitor may choose the adjacent wrong channel, and the first displayed value 0 does not exist in the normal 1-to-16 UI convention.

- Reproducibility:
  Consistently reproducible

### BUG-018: A short sample sends MIDI Note-Off before the note's custom length

- Environment and Preconditions:
  Fixed Hydrogen GUI and ALSA MIDI output on the VM. sampled.h2song contains a mapped Kick with two 96-tick custom-length notes, approximately one second apart at 120 BPM, and a 0.449819-second sample. longsample.h2song keeps the mapping and note lengths but uses a two-second WAV.

- Steps to Reproduce:
  1. Launch each song in the fixed GUI, capture actual ALSA Midi-Out events with monotonic timestamps, and press Play.
  2. For each first Note-On, measure the first later same-key Note-Off. Compare with the 96-tick spacing to the second Note-On.
  3. Ignore same-timestamp pre-onset Off events and velocity-zero Stop events in the duration comparison.

- Expected Behavior:
  A custom-length MIDI note should remain on for its configured one-second duration regardless of a shorter local audio sample.

- Basis for Expected Behavior:
  The notes explicitly store length=96 ticks, and their observed starts are about 0.997 seconds apart. The long-sample control emits the first length-boundary Note-Off just before the next note; the later PR #2271 describes decoupling MIDI Note-Off from local sample end.

- Actual Behavior:
  With the short sample, the first and second Note-Offs arrived 0.440103 and 0.440495 seconds after their Note-Ons, near the sample duration. In the long-sample control, the first duration was about 0.997 seconds, matching the musical length.

- Affected Workflow and User Impact:
  An external instrument receiving these MIDI notes releases them early whenever Hydrogen's local sample is shorter than the custom note length.

- Reproducibility:
  Consistently reproducible

### BUG-019: An extra MIDI Note-Off follows the next adjacent Note-On

- Environment and Preconditions:
  Fixed Hydrogen GUI with ALSA MIDI output on the VM. longsample.h2song has two same-key Kick notes at ticks 0 and 96, each length 96 ticks and using a two-second sample. separated.h2song changes their lengths to 48 ticks, leaving a half-second gap before the next onset.

- Steps to Reproduce:
  1. Launch longsample.h2song and record the actual ALSA Midi-Out events while playing both notes.
  2. Inspect event order around the second onset and measure the subsequent same-key Note-Off.
  3. Play separated.h2song through the same route and compare the Off/On sequence around its second onset.

- Expected Behavior:
  At the shared boundary, the first note may end before the second begins, but no stale Note-Off should follow and cancel the newly started second note almost immediately.

- Basis for Expected Behavior:
  A Note-Off for an older same-key note after a new Note-On ends the new external voice. The separate-gap control shows ordinary 48-tick durations with no immediate post-onset Off; the saved follow-up issue/PR describes this same-cycle ordering case.

- Actual Behavior:
  The first length-boundary Off occurred immediately before the second On at 5853.654779. Another same-key Off arrived at 5853.677847, only 0.023068 seconds after that On. With the 48-tick separated control, the second Off arrived 0.510192 seconds after the second On; no such quick Off appeared. No external synth audio was captured. The event intervals use the recorder's monotonic timestamps.

- Affected Workflow and User Impact:
  An external MIDI voice started at an adjacent note boundary can be cut after only a few milliseconds instead of playing its configured length.

- Reproducibility:
  Consistently reproducible

### BUG-020: Ordinary Stop sends Note-Off for every mapped instrument in an empty song

- Environment and Preconditions:
  Fixed Hydrogen GUI on the Ubuntu 22.04 VM with a real ALSA Midi-Out port. The disposable empty-mapped.h2song has no pattern notes but two instruments mapped to MIDI notes 36 and 38 on raw channel 1.

- Steps to Reproduce:
  1. Open the empty mapped song and subscribe alsa_event_capture.cpp to Hydrogen's ALSA Midi-Out port.
  2. Press Play, wait about one second, then press ordinary Stop. Record the emitted MIDI events.
  3. Repeat a four-second capture without any transport action as an idle control.

- Expected Behavior:
  With no Note-On or active voice in the empty song, ordinary Stop should not send a blanket Note-Off for every mapped drumkit instrument. Ordinary Stop permits already playing audio to finish; blanket mapped Note-Off output is the panic behavior.

- Basis for Expected Behavior:
  The song has no note events, and the idle capture is empty. A blanket per-instrument Note-Off can terminate unrelated sustained voices sharing those MIDI notes. The fixed implementation calls sendAllNoteOffMessages from ordinary Stop, which is also described in issue #2285 and later PR #2288.

- Actual Behavior:
  The Play/Stop capture contained channel-1 Note-Off for note 36 and note 38 at the same instant, despite no song Note-On. The idle control contained no events. The test does not claim an external synthesizer was heard.

- Affected Workflow and User Impact:
  The extra Note-Off messages could interrupt matching notes held by another MIDI source on a shared external instrument. No external synthesizer interruption or audio result was observed.

- Reproducibility:
  Consistently reproducible

### BUG-021: Playback Track waveform leads its audio when file and output sample rates differ

- Environment and Preconditions:
  Fixed Hydrogen GUI and h2cli on the VM. Two matched ten-second mono WAVs contain a 0.1-second pulse at exact file time five seconds, one at 44,100 Hz and one at 48,000 Hz. The enabled Playback Track is displayed at 128 pixels per two-second bar while the JACK output and h2cli export both use 48,000 Hz.

- Steps to Reproduce:
  1. Open track-44100.h2song in the fixed GUI under the 48 kHz JACK server and capture the Playback Track waveform. Export it with fixed h2cli at 48 kHz.
  2. Repeat with track-48000.h2song, changing only the input WAV rate and matching frame count for a five-second pulse.
  3. Compare the dark waveform peak's x coordinate against the five-second grid position and inspect the first nonzero PCM frame in each exported WAV.

- Expected Behavior:
  A transient five seconds into the Playback Track appears at the five-second position of the Song Editor and sounds at five seconds, independent of its WAV sample rate.

- Basis for Expected Behavior:
  The waveform is a time representation of the same Playback Track. The 48 kHz matched-rate file gives the normal grid alignment, and fixed h2cli outputs establish the actual audio time for both rates. Later commit 37e4a2f3f adds a rate factor to this display path outside the pin.

- Actual Behavior:
  At 128 pixels per two-second bar, the 44.1 kHz waveform peak spans x=575-579 while the matched 48 kHz peak spans x=601-606. The grid origin is about x=281, making x=601 the five-second position; the 44.1 kHz peak is about 0.4 seconds early. Both 48 kHz exports begin their pulse at frame 239999 or 240000, effectively five seconds.

- Affected Workflow and User Impact:
  A user aligning drum patterns to imported Playback Track transients can place notes early when the file rate differs from the output rate, even though the audio itself plays on time.

- Reproducibility:
  Consistently reproducible
