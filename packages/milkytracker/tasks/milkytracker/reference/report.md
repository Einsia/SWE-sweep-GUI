# Bug QA Report

## Basic Information

**Software Under Test:** MilkyTracker

**Software Version:** v1.05.01, pinned build ec05806e83c760bc92a3c779d81b0245cc5f4e7c

**Shared Test Environment:** Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic x86_64, GNOME/Xorg at 1920x1080, en_US.UTF-8 command locale. Guest system timezone was directly observed as Asia/Hong_Kong (+08:00). The test-command timezone override was UTC. SDL 2.0.20 and PulseAudio 15.99.1 packages were installed.

## Bug List

The findings below use the pinned build. Each finding states its observed behavior, reproducibility, and limits.

### BUG-001: GUI Save uses the launch directory for a module opened by absolute CLI path

Environment and Preconditions:

Pinned MilkyTracker v1.05.01 on Ubuntu 22.04.3/Xorg. The process was started in /home/qa/output/verification with /home/qa/work/revision22-cli-source.xm as its absolute command-line module argument.

Steps to Reproduce:

1. Launch MilkyTracker from /home/qa/output/verification with the absolute XM path in /home/qa/work.
2. Confirm the module title, then use the GUI Disk op Save action without changing the directory.
3. Inspect the saved file path and compare with a same-directory GUI Save control.

Expected Behavior:

The unchanged save destination follows the opened module's directory, /home/qa/work.

Basis for Expected Behavior:

The module was opened by an absolute path and the GUI did not request a different destination. A same-directory control wrote into /home/qa/work when the process started there.

Actual Behavior:

GUI Save wrote revision22-cli-source.xm into /home/qa/output/verification, the process working directory. The opened source remained in /home/qa/work unchanged; the saved file contents matched the same-directory control's saved bytes.

Affected Workflow and User Impact:

A user opening a module by CLI path can save into the launch directory instead of the source directory, leaving the original file unchanged and making the saved work easy to misplace.

Reproducibility:
  Consistently reproducible

### BUG-002: The module load browser shows a Save-labelled action

Environment and Preconditions:

The pinned MilkyTracker desktop GUI was open with the bundled milky.xm module. A valid 28 KB copy named load-control.xm was available in /home/qa/work. The internal Disk op browser had the .xm type and type filter enabled.

Steps to Reproduce:

1. Press Ctrl+O in the tracker to open the song load browser.
2. Refresh Disk op, select the listed load-control.xm file, and inspect the lower-left action label.
3. Double-click load-control.xm to confirm that this browser route loads a song.

Expected Behavior:

The action presented for a song-loading operation should say Open or Load, so it identifies the operation being requested.

Basis for Expected Behavior:

Ctrl+O is the application's Load song route; the selected XM subsequently loaded through this browser. A Save label names the opposite file operation in this context.

Actual Behavior:

With load-control.xm listed in Disk op, the lower-left button read `save`. Double-clicking the file loaded it and changed the window title to `MilkyTracker - load-control.xm`. The load operation worked; the observed defect is the label shown during that operation. The Save button itself was not clicked.

Affected Workflow and User Impact:

The load browser presents a Save-labelled action while the user is choosing a file to open, making the available action ambiguous. No unintended write or data loss was observed.

Reproducibility:
  Consistently reproducible

### BUG-003: WAV and GUI sample renders add silent frames before a row-zero note

Environment and Preconditions:

Pinned MilkyTracker v1.05.01 on Ubuntu 22.04.3/Xorg. The first-row-onset.xm fixture has a note in the first pattern row and a source instrument sample with nonzero PCM at frame 0.

Steps to Reproduce:

1. Render first-row-onset.xm to 44100 Hz WAV through the pinned binary's supported headless output interface and measure the first nonzero PCM frame.
2. In the GUI, render the same pattern to an instrument sample and save the resulting XM.
3. Decode that saved sample's PCM and compare its onset with the source sample and an external decoder WAV of the same XM.

Expected Behavior:

The row-zero note begins at the start of both renders, without an added silent prefix.

Basis for Expected Behavior:

The first row contains the note, the XM's source instrument sample is nonzero at frame 0, and FFmpeg/libopenmpt's comparison WAV of this XM is nonzero at frame 0.

Actual Behavior:

The pinned WAV's first nonzero frame is 880 at 44100 Hz (19.95 ms). The GUI-rendered sample saved in the XM has 86016 16-bit frames and first becomes nonzero at frame 881. The source sample and comparison WAV begin at frame 0.

Affected Workflow and User Impact:

The checked WAV starts 19.95 ms late at 44100 Hz. The GUI-rendered sample begins after 881 silent frames.

Reproducibility:
  Consistently reproducible

### BUG-004: GUI sample Save changes an imported 8000 Hz WAV header to 7999 Hz

Environment and Preconditions:

Pinned MilkyTracker v1.05.01 on Ubuntu 22.04.3/Xorg. The sample editor loaded a known 8000 Hz, five-frame, 16-bit mono WAV through its GUI Load browser.

Steps to Reproduce:

1. Load revision22-five.wav into a sample slot using the GUI sample browser.
2. Without editing the sample, save it to a new WAV through the GUI sample Save browser and reopen that saved WAV.
3. Compare the source and saved WAV sample-rate headers and decoded PCM frames.

Expected Behavior:

The WAV retains its 8000 Hz sample-rate header after a save with no sample edit.

Basis for Expected Behavior:

The imported file is a valid 8000 Hz WAV and the unchanged five PCM frames show that this operation did not change the sample content.

Actual Behavior:

The imported WAV was 8000 Hz; the GUI-saved WAV was 7999 Hz. Both files contained the same five 16-bit PCM frames [0, 1387, 2610, 3525, 4022]. The saved file was reopened through the GUI. The filename field concatenated the requested new name with the prior name; the exact resulting file was measured.

Affected Workflow and User Impact:

The sample roundtrip changes the nominal rate by one Hz for this five-frame fixture.

Reproducibility:
  Consistently reproducible

### BUG-005: Internal browser renders Cyrillic module filenames as unreadable glyphs

Environment and Preconditions:

Pinned MilkyTracker v1.05.01 on Ubuntu 22.04.3 with GNOME/Xorg and en_US.UTF-8. The working directory contains byte-identical ascii-control.xm and cyrillic-Привет.xm.

Steps to Reproduce:

1. Place the two supplied byte-identical XM files in the same directory under their supplied names.
2. Open MilkyTracker’s Disk op browser in that directory and compare the listed filenames.
3. Double-click cyrillic-Привет.xm and inspect the desktop window title; load ascii-control.xm as a control.

Expected Behavior:

The browser shows the Cyrillic characters in the UTF-8 filename, or an unambiguous readable representation, so the named module can be identified.

Basis for Expected Behavior:

The host filesystem and window manager show cyrillic-Привет.xm correctly under the same UTF-8 locale; the internal browser lists filenames for users to identify modules before opening them.

Actual Behavior:

The internal browser displays the Cyrillic segment as box-like, unrelated glyphs while ascii-control.xm is legible. The Cyrillic module still loads and the desktop title displays its actual filename.

Affected Workflow and User Impact:

Users cannot reliably distinguish Cyrillic-named modules in the internal Open or Save browser, increasing the chance of opening or saving the wrong file.

Reproducibility:
  Consistently reproducible

### BUG-006: MOD export zeroes the beginning of a short nonlooping chip sample

Environment and Preconditions:

Pinned MilkyTracker v1.05.01 on Ubuntu 22.04.3 with GNOME/Xorg. The supplied chip16-source.xm contains one nonlooping 16-frame signed 8-bit sample with decoded PCM [-64, -32, 0, 32, 64, 96, 64, 32, 0, -32, -64, -96, -64, -32, 0, 32].

Steps to Reproduce:

1. Open chip16-source.xm in MilkyTracker.
2. In Disk op, choose .mod, save as chip16-source.mod, and accept the linear-frequency conversion warning.
3. Reopen chip16-source.mod in MilkyTracker and inspect the first sample; compare its signed 8-bit sample bytes with the source. As a control, save the original XM as XM again and compare its decoded sample.

Expected Behavior:

The first 16 sample frames remain the same after MOD export, including the initial -64 and -32 values; signed 8-bit PCM is supported by both formats.

Basis for Expected Behavior:

The MOD sample header declares a 16-byte 8-bit sample; format conversion has no need to replace the representable first PCM frames. The GUI XM resave preserves them, and issue #65 describes this exact short-sample export defect.

Actual Behavior:

The GUI-saved MOD sample decodes to [0, 0, 0, 32, 64, 96, 64, 32, 0, -32, -64, -96, -64, -32, 0, 32]. The first two nonzero frames became zero; the GUI-resaved XM retains all original frames. The MOD loads in MilkyTracker.

Affected Workflow and User Impact:

Saving short chip samples as MOD discards the start of their waveform, altering the instrument data used in playback and further editing.

Reproducibility:
  Consistently reproducible

### BUG-007: Glissando control E31 does not quantize portamento to semitones

Environment and Preconditions:

The one-pattern e3x.xm has E31 at pattern 0, row 0, channel 0 and a later portamento command. Fixed MilkyTracker v1.05.01 commit ec05806e83c760bc92a3c779d81b0245cc5f4e7c on Ubuntu 22.04.3 x86_64; milkycli WAV export at 44100 Hz.

Steps to Reproduce:

1. Use the supplied e3x.xm from issue #70; inspect its E3x cells and the corresponding FT2 reference WAV.
2. At the fixed commit, run milkycli e3x.xm -output e3x-current.wav -sample-rate 44100.
3. Replace only the nonzero E3x parameters with E30 as in e3x-zero-control.xm, render that control through the same milkycli command, and compare WAV bytes and the FT2 reference.

Expected Behavior:

E31 should quantize the ensuing portamento pitch to semitone steps; replacing it with E30 should restore continuous sliding.

Basis for Expected Behavior:

The pinned repository manual, effect E3x, specifies the documented playback meaning and separately lists this command among known unimplemented FT2 compatibility differences. The original issue #70 includes the XM fixture and FT2 reference; the zero-parameter control isolates the command family.

Actual Behavior:

The fixed-pin render of E31 is byte-for-byte identical to the E30 control render (147456 stereo frames at 44100 Hz). The supplied FT2 reference has a different waveform and 146880 frames.

Affected Workflow and User Impact:

The glissando toggle is ignored during export, so an XM using E31 loses the intended stepped slide.

Reproducibility:
  Consistently reproducible

### BUG-008: Vibrato control E4x does not change the pitch-modulation waveform

Environment and Preconditions:

The one-pattern e4x.xm has E40 at row 0 and E41 through E47 on rows 8 through 56 of channel 0. Fixed MilkyTracker v1.05.01 commit ec05806e83c760bc92a3c779d81b0245cc5f4e7c on Ubuntu 22.04.3 x86_64; milkycli WAV export at 44100 Hz.

Steps to Reproduce:

1. Use the supplied e4x.xm from issue #71; inspect its E4x cells and the corresponding FT2 reference WAV.
2. At the fixed commit, run milkycli e4x.xm -output e4x-current.wav -sample-rate 44100.
3. Replace only the nonzero E4x parameters with E40 as in e4x-zero-control.xm, render that control through the same milkycli command, and compare WAV bytes and the FT2 reference.

Expected Behavior:

E41 (ramp down) and E42 (square) should change the subsequent vibrato waveform relative to E40 (default sine).

Basis for Expected Behavior:

The pinned repository manual, effect E4x, specifies the documented playback meaning and separately lists this command among known unimplemented FT2 compatibility differences. The original issue #71 includes the XM fixture and FT2 reference; the zero-parameter control isolates the command family.

Actual Behavior:

The fixed-pin render is byte-for-byte identical to a control with all seven nonzero E4 parameters set to E40 (587776 stereo frames at 44100 Hz). The supplied FT2 reference differs.

Affected Workflow and User Impact:

XM instruments using E4x waveform selection lose their intended pitch modulation during export.

Reproducibility:
  Consistently reproducible

### BUG-009: Tremolo control E7x does not change the volume-modulation waveform

Environment and Preconditions:

The one-pattern e7x.xm has E70 at row 0 and E71 through E77 on rows 8 through 56 of channel 0. Fixed MilkyTracker v1.05.01 commit ec05806e83c760bc92a3c779d81b0245cc5f4e7c on Ubuntu 22.04.3 x86_64; milkycli WAV export at 44100 Hz.

Steps to Reproduce:

1. Use the supplied e7x.xm from issue #72; inspect its E7x cells and the corresponding FT2 reference WAV.
2. At the fixed commit, run milkycli e7x.xm -output e7x-current.wav -sample-rate 44100.
3. Replace only the nonzero E7x parameters with E70 as in e7x-zero-control.xm, render that control through the same milkycli command, and compare WAV bytes and the FT2 reference.

Expected Behavior:

E71 (ramp down) and E72 (square) should change the subsequent tremolo waveform relative to E70 (default sine).

Basis for Expected Behavior:

The pinned repository manual, effect E7x, specifies the documented playback meaning and separately lists this command among known unimplemented FT2 compatibility differences. The original issue #72 includes the XM fixture and FT2 reference; the zero-parameter control isolates the command family.

Actual Behavior:

The fixed-pin render is byte-for-byte identical to a control with all seven nonzero E7 parameters set to E70 (587776 stereo frames at 44100 Hz). The supplied FT2 reference differs and is shorter because its capture stops before later effect rows.

Affected Workflow and User Impact:

XM instruments using E7x waveform selection lose their intended volume modulation during export.

Reproducibility:
  Consistently reproducible

### BUG-010: STEP buttons respond only at restricted parts of their visible areas

Environment and Preconditions:

MilkyTracker v1.05.1 at commit ec05806e83c760bc92a3c779d81b0245cc5f4e7c on Ubuntu 22.04.3, Xorg, 1920×1080. In the normal main view, STEP reads 00 and its + and - controls are visible. A module is loaded; playback is not required.

Steps to Reproduce:

1. In the main view, observe STEP 00 and the + and - buttons to its right.
2. Click the visible right portion of STEP + at desktop pixel (682,206); observe STEP. Then click its left portion at (665,206).
3. With STEP 01, click the visible left and middle-right portions of STEP - at (694,206) and (702,206); observe STEP after each.
4. Click the far-right portion of STEP - at (707,206), then click the left portion of STEP + at (665,206) again.

Expected Behavior:

The STEP value changes by one for clicks anywhere inside the visible + or - button.

Basis for Expected Behavior:

The main view labels the numeric setting STEP and places conventional + and - buttons immediately beside it. The full issue #380 body specifically describes the partial hit-area failure; adjacent-button target and control clicks provide a direct GUI oracle.

Actual Behavior:

The right-side + click left STEP at 00; the left-side + click changed it to 01. The first two - clicks left it at 01; the far-right - click changed it to 00. A further left-side + click restored 01. Successive screenshots preserve each display state.

Affected Workflow and User Impact:

Pattern-entry step cannot be adjusted reliably by clicking the visible buttons; users must aim at a narrow responding region.

Reproducibility:
  Consistently reproducible

### BUG-011: MOD export turns an XM note-off into a B-7 note

Environment and Preconditions:

Pinned MilkyTracker v1.05.1 on Ubuntu 22.04.3/Xorg. noteoff179-amiga.xm has four channels, Amiga frequency mode, one 8-bit sample, C-4 at channel-one row 00, and the XM note-off event at row 01.

Steps to Reproduce:

1. Open noteoff179-amiga.xm in the pinned desktop GUI.
2. In Disk op, select .mod and click Save; acknowledge the incompatible-samples warning.
3. Open the saved noteoff179-amiga.mod in a second pinned GUI process and inspect channel-one row 01. Compare the source XM and saved MOD pattern events.

Expected Behavior:

The note-off does not become a playable pitch event in the exported pattern; an unsupported note-off should be preserved with a compatible representation or explicitly identified as lost.

Basis for Expected Behavior:

XM note value 97 is the note-off event. The issue #179 workflow identifies B-7 as an incorrect conversion. A MOD note period is a pitch event, so substituting one changes the event semantics.

Actual Behavior:

The source XM encodes note-off 97 at row 01. After GUI Save as MOD, the exported row 01 event is 00 1a 00 00, and a fresh pinned GUI process displays B-7 there. The save warning named incompatible samples, not this note-off loss. The MOD loaded and adjacent empty row 02 remained empty.

Affected Workflow and User Impact:

Exporting a pattern with note-off changes that event into a note. Reloading the MOD shows B-7 instead of the original stop command.

Reproducibility:
  Consistently reproducible

### BUG-012: Single-order WAV export includes audio from the next order

Environment and Preconditions:

Pinned MilkyTracker v1.05.01 on Ubuntu 22.04.3/Xorg. The two-order-export.xm fixture has 16 rows in each order, a C-4 note at order 00 row 00 and a distinct C-5 note at order 01 row 00. HD Recorder was in FILE mode at 44100 Hz.

Steps to Reproduce:
1. Open two-order-export.xm in the pinned GUI and export HD Recorder range 00..00 to WAV.
2. Export the same module's range 00..01 as a control.
3. Compare the single-order WAV with the full WAV around the order boundary at frame 84672.

Expected Behavior:

A range ending at order 00 excludes the new note beginning at order 01.

Basis for Expected Behavior:

The recorder's 00..00 range names only the first order. At BPM 125, six ticks per row and 16 rows, that order ends at frame 84672 at 44100 Hz; the second-order C-5 note belongs outside the requested range.

Actual Behavior:

The 00..00 WAV contains 86016 frames. Its first 86016 frames exactly match the 00..01 control WAV, including 1344 frames (30.48 ms) after order 01 begins and the new loud note onset at that boundary.

Affected Workflow and User Impact:

A user exporting only one order receives an unwanted fragment of the next order in the WAV.

Reproducibility:
  Consistently reproducible

### BUG-013: milkycli crashes when a required output path is omitted

Environment and Preconditions:

Pinned MilkyTracker v1.05.01 milkycli on Ubuntu 22.04.3 x86_64. The input was the selected build's valid milky.xm module. Core dumps were disabled for the bounded CLI check.

Steps to Reproduce:
1. Run milkycli with the valid milky.xm path but without -output, under a 15-second bound.
2. Run the same executable and input with -output cli-control.wav under a 30-second bound.
3. Compare exit statuses and inspect the control output format.

Expected Behavior:

The missing required output argument is reported as an argument error without a process crash.

Basis for Expected Behavior:

The same valid input renders when -output is supplied; omitting a required destination is a user-input error. A later upstream fix explicitly adds missing-output argument checking.

Actual Behavior:

The missing-output invocation exited 139 without an argument diagnostic. The control exited 0 and produced a valid RIFF WAVE, 16-bit stereo, 44100 Hz.

Affected Workflow and User Impact:

CLI rendering automation gets a crash instead of an actionable usage error when the output path is omitted. No defect is claimed for valid output invocations.

Reproducibility:
  Consistently reproducible

### BUG-014: Pattern editor reverses horizontal two-finger scroll direction

Environment and Preconditions:

Pinned MilkyTracker v1.05.01 on Ubuntu 22.04.3/Xorg with a 34-channel XM open. A test virtual two-contact uinput touchpad was recognized by Xorg/libinput; natural scrolling was disabled. Firefox displayed a local horizontally overflowing control page under the same input setting.

Steps to Reproduce:
1. Place the pointer over the pattern editor with channels 1-7 visible, then move two touchpad contacts left together.
2. From the resulting channel view, move both contacts right together.
3. Repeat both directions over the local Firefox horizontal-scroll control and compare the visible content direction.

Expected Behavior:

The pattern editor follows the system's horizontal touchpad direction, as the same device does in the comparison application.

Basis for Expected Behavior:

With natural scrolling disabled, the same libinput two-finger right gesture moved Firefox's page right, while its left gesture at the left boundary did not advance. Both programs received the same Xorg touchpad input policy.

Actual Behavior:

MilkyTracker advanced from channels 1-7 to 8-14 on a left-moving gesture and returned to 1-7 on a right-moving gesture. Firefox moved right on the right-moving gesture. libinput reported horizontal finger-scroll deltas -4.21 and +4.21 for the respective motions.

Affected Workflow and User Impact:

Horizontal navigation across a wide pattern moves opposite to the desktop's touchpad convention, making multi-channel editing harder.

Reproducibility:
  Consistently reproducible

### BUG-015: Channel 1 record-selection right-clicks are ignored while Config is closed

- Environment and Preconditions:
  MilkyTracker v1.05.01, fixed commit ec05806e83c760bc92a3c779d81b0245cc5f4e7c, Ubuntu 22.04/Xorg on owned test VM. The nonclassic fixed-pin GUI has milky.xm loaded. The scope-row channel numbers and red recording markers are visible.

- Steps to Reproduce:

  1. Open the packaged ordinary example module /opt/swe-gui/fixtures/milkytracker/milky.xm; its bytes match resources/music/milky.xm in the fixed source archive. Use the normal nonclassic layout. Match the recorded screenshot layout, whose application client surface starts at desktop (320,97). The original channel-1 point (334,350) is client-relative (+14,+253); use the same displayed point with Config open and closed.
  2. With Config closed, right-click channel 1 at the recorded point (334,350).
  3. Open Config and right-click the same point, then close Config and right-click that point again.
  4. With Config closed, right-click channel 9 at (1360,350) as a separate responsive control.

- Expected Behavior:
  The visible scope control should accept the same recording-channel selection click regardless of whether the unrelated Config panel is open.

- Basis for Expected Behavior:
  The same point responds with Config open, and channel 9 responds with Config closed. Right-click toggles recording-channel selection, shown by the red marker; it does not mute the channel.

- Actual Behavior:
  Channel 1’s red marker did not change with Config closed, changed with Config open, and stayed unchanged on the closed-Config retry. Channel 9’s red marker changed with Config closed.

- Affected Workflow and User Impact:
  The tested location on channel 1 cannot change record selection in the normal closed-Config layout. No audio-mute malfunction is claimed.

- Reproducibility:
  Consistently reproducible

### BUG-016: Ctrl+H opens Help instead of performing the documented BPM decrement

- Environment and Preconditions:
  MilkyTracker v1.05.01, fixed commit ec05806e83c760bc92a3c779d81b0245cc5f4e7c, Ubuntu 22.04/Xorg on owned test VM. The fixed-pin GUI has milky.xm loaded and BPM 133 visible; the pattern editor is focused. The relevant key map is Config > misc. > Edit mode MilkyTracker; the documented BPM binding and observed Help result concern that map.

- Steps to Reproduce:

  1. Open the packaged ordinary example module /opt/swe-gui/fixtures/milkytracker/milky.xm; its bytes match resources/music/milky.xm in the fixed source archive. Use the normal nonclassic layout.
  2. In Config > misc. select Edit mode MilkyTracker and apply it. Use the BPM buttons to set 133 before the target keypress, then focus the pattern editor. The report concerns this key map; it makes no claim about Fasttracker II mode.
  3. Press Ctrl+H in the focused pattern editor.
  4. Inspect the opened panel and BPM value.
  5. Close Help and click the BPM plus button as the recorded responsiveness control.

- Expected Behavior:
  Ctrl+H should decrease BPM by one according to the fixed-pin manual.

- Basis for Expected Behavior:
  The pinned manual explicitly lists Ctrl-H as Decrease BPM by 1 at lines 1113-1114 and decrease BPM at line 1196.

- Actual Behavior:
  Ctrl+H opened Help while BPM stayed 133. After closing Help, the BPM plus control changed the value to 134.

- Affected Workflow and User Impact:
  The documented keyboard operation does not decrease the tempo and instead opens an unrelated panel.

- Reproducibility:
  Consistently reproducible

### BUG-017: Loading an excessive persisted resolution places the Config controls outside the visible desktop

- Environment and Preconditions:
  MilkyTracker v1.05.01 fixed commit ec05806e83c760bc92a3c779d81b0245cc5f4e7c on Ubuntu/Xorg, 1920x1080 desktop, owned test VM. A separate test process used an isolated XDG_CONFIG_HOME with the application serialized keys XRESOLUTION=3360 and YRESOLUTION=2100. The original loaded-module process remained alive.

- Steps to Reproduce:

  1. In a user-writable directory run Python 3: from pathlib import Path; import struct; p=Path('/home/qa/work/geometry-profile/milkytracker/config'); p.parent.mkdir(parents=True,exist_ok=True); fields=[('XRESOLUTION','3360'),('YRESOLUTION','2100')]; p.write_bytes(struct.pack('<I',len(fields))+b''.join(struct.pack('<I',len(k))+k.encode()+struct.pack('<I',len(v))+v.encode() for k,v in fields)). This writes the 50-byte configuration. Launch with XDG_CONFIG_HOME=/home/qa/work/geometry-profile /opt/swe-gui/apps/milkytracker/runtime/bin/milkytracker on a 1920x1080 Xorg desktop.
  2. Inspect the application surface and X11 window dimensions on the 1920x1080 desktop. Close that test window normally and relaunch with the unchanged configuration.
  3. Close only this isolated test window. Re-run the same serialization with fields=[('XRESOLUTION','1280'),('YRESOLUTION','960')] and relaunch with the same XDG_CONFIG_HOME as the recorded external-configuration comparison. This is the external-configuration comparison, using the same 49-byte serialization for the 1280x960 control.

- Expected Behavior:
  When loading a persisted resolution that exceeds the available screen, the application should retain an accessible settings or recovery interface rather than place its Config controls outside the visible desktop.

- Basis for Expected Behavior:
  This is a bounded usability/recovery expectation for the application configuration-loading interface. The saved screenshot and reported geometry show its ordinary Config controls are not visible in the resulting desktop view; the same executable responds to smaller configuration values. No GUI-setting-entry success or upstream crash contract is assumed.

- Actual Behavior:
  The isolated process opened a 6720x4200 window at (-2400,101) on a 1920x1080 desktop and printed that minimum size. The screenshot shows only a portion of the tracker surface; Config and normal settings controls are outside the visible desktop. Closing and restarting with the same configuration repeated that state. Externally changing the resolution to 1280/960 changed the resulting window to 2560x1920 and the process remained alive.

- Affected Workflow and User Impact:
  On the recorded launch, normal settings controls are outside the visible desktop and cannot be selected in the currently visible application surface. External configuration editing changes the resolution. This report does not claim that every window-manager or keyboard recovery route fails.

- Reproducibility:
  Consistently reproducible
