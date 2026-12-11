# Bug QA Report

## Basic Information

- Software Under Test: PulseView
- Software Version: 0.5.0-git-9e5ccb7 (commit 9e5ccb72d09fe70cda63445aaf3957568567abf5)
- Shared Test Environment: Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic x86_64, GNOME/Xorg :0 at 1920x1080, en_US.UTF-8, Qt 5.15.3, libsigrok 0.5.2.

## Bug List

### BUG-001: PulseView rejects a valid VCD when channel definitions follow a 4 MiB comment

- Environment and Preconditions:
  PulseView 0.5.0-git-9e5ccb7 on the fixed Ubuntu 22.04.3 Xorg desktop. The attached late-header-4m.vcd has a VCD $comment longer than 4 MiB before a single clock channel declaration and three logic values. header-4090k.vcd uses the same structure with a shorter comment.

- Steps to Reproduce:
  1. Generate the attached fixtures with make-vcd-header.py, or use their exact attached bytes.
  2. Run /opt/swe-gui/app/bin/pulseview -c -i /home/qa/work/late-header-4m.vcd -I vcd and observe the window and error dialog.
  3. As controls, open header-4090k.vcd in the same GUI and run sigrok-cli -i late-header-4m.vcd -I vcd -O csv -o late-header-cli.csv.

- Expected Behavior:
  PulseView imports the valid VCD and shows the clock trace and its transitions.

- Basis for Expected Behavior:
  The selected build’s manual/import_export.txt, Data Import/Export > Import, explicitly documents VCD import and loading selected files. The same installed libsigrok 0.5.2 accepted this target file through sigrok-cli; the shorter equivalent input opened in PulseView.

- Actual Behavior:
  Two PulseView launches with the target file opened an empty Session 1 and displayed “Failed to load ... late-header-4m.vcd: not applicable”; the repeat log says “Notifying user of session error: \"not applicable\"”. The 4090 KiB control showed the clock trace, while sigrok-cli exported the target with exit code 0.

- Affected Workflow and User Impact:
  A valid VCD with a long leading comment cannot be inspected in PulseView although the underlying importer reads it.

- Reproducibility:
  Consistently reproducible

### BUG-002: Saving an analog session turns a disabled Autoranging setting back on

- Environment and Preconditions:
  PulseView 0.5.0-git-9e5ccb7 on the fixed Ubuntu 22.04.3 Xorg desktop. The attached analog-autorange.csv is opened with csv:column_formats=a:samplerate=1000, yielding a Voltage analog trace.

- Steps to Reproduce:
  1. Open the Voltage trace popup and uncheck Autoranging; confirm the checkbox is visibly empty.
  2. Use the Save dropdown > Save Session Setup to write analog-autorange-off.pvs and inspect its Voltage\autoranging entry.
  3. In a separate pinned PulseView process, reopen the same CSV with -I csv:column_formats=a:samplerate=1000 -s /home/qa/output/verification/analog-autorange-off.pvs, then inspect the Voltage popup.

- Expected Behavior:
  The setup records Autoranging as false and restores the checkbox to the unchecked state.

- Basis for Expected Behavior:
  The bundled manual/analysis.txt says PVS stores signal configuration, and the GUI presents Autoranging as a persistent setting. Later upstream commit d57022600761c8ed12efc9c5fe9a7692fddf7317 explicitly corrects the saved field from pos_vdivs_ to autoranging_.

- Actual Behavior:
  The checkbox was unchecked before saving, but the GUI-created PVS recorded Voltage\autoranging=1. Reloading the same CSV with that PVS displayed Autoranging checked in a new process.

- Affected Workflow and User Impact:
  Restoring a session silently loses the user's fixed analog voltage range and can alter waveform scaling during analysis.

- Reproducibility:
  Consistently reproducible

### BUG-003: CSV export's Time column contains only zeros

- Environment and Preconditions:
  PulseView 0.5.0-git-9e5ccb7 on the fixed Ubuntu 22.04.3 Xorg desktop with bundled libsigrok 0.5.2. The attached analog-autorange.csv has ten Voltage values and is opened with -I csv:column_formats=a:samplerate=1000, so samples span 0–9 ms.

- Steps to Reproduce:
  1. Open analog-autorange.csv in the pinned GUI with the stated import options and confirm the Voltage waveform against the millisecond ruler.
  2. Open the Save dropdown, choose Export Comma-separated values, name the file analog-exported.csv, select Time column, and set Label values to off; accept the dialog.
  3. Inspect the ten rows of analog-exported.csv. As backend controls, export the same input through installed sigrok-cli at samplerate=1 with csv:time=true:label=off, then with time=false; also export the attached irregular-time.vcd to CSV with time=true.

- Expected Behavior:
  The Time column records distinct sample times 0, 0.001, 0.002, ..., 0.009 seconds for the GUI's 1000 Hz capture; the 1 Hz backend control records 0 through 9 seconds.

- Basis for Expected Behavior:
  The exporter option is explicitly named Time column. The pinned GUI ruler places the ten samples across millisecond positions, and a timing column must distinguish them to describe this capture.

- Actual Behavior:
  The GUI-created CSV has ten analog values but its first column is 0 on every row. The installed libsigrok CLI exporter writes zero in every Time cell at explicit 1 Hz and for VCD input too, while time=false omits that column and preserves the values. This excludes subsecond rounding and CSV import as sole explanations, locating the symptom in the bundled CSV export path.

- Affected Workflow and User Impact:
  A downstream CSV analysis cannot reconstruct sample timing from the exported Time column.

- Reproducibility:
  Consistently reproducible

### BUG-004: Restoring a session setup twice duplicates its generated math signals

- Environment and Preconditions:
  PulseView 0.5.0-git-9e5ccb7 on the fixed Ubuntu 22.04.3 Xorg desktop. Import the attached analog-autorange.csv with -I csv:column_formats=a:samplerate=1000. The attached math-after-expression.pvs has generated_signals=2, Math1 expression Voltage*2, and Math2.

- Steps to Reproduce:
  1. Start a fresh pinned PulseView process with the CSV and -s math-after-expression.pvs; confirm that the displayed tracks are Voltage, Math1, and Math2.
  2. In the same window open the Open dropdown, choose Restore Session Setup, and select math-after-expression.pvs again.
  3. Inspect the track list after the dialog closes and compare it with the first-restore screenshot and the two generated-signal sections in the PVS.

- Expected Behavior:
  Restoring the same setup again leaves one Math1 and one Math2 trace, matching its two saved generated signals.

- Basis for Expected Behavior:
  The saved setup explicitly declares two generated signals. Reapplying that same setup to the same session should restore those two signal definitions without adding another copy.

- Actual Behavior:
  The first restore showed Voltage, Math1, Math2. The second restore in that same process showed Voltage, Math1, Math2, Math1, Math2; the new pair appeared beneath the original pair.

- Affected Workflow and User Impact:
  Repeatedly loading a saved setup duplicates calculated traces, occupies additional view space, and can confuse inspection of the capture.

- Reproducibility:
  Reproduced

### BUG-005: Channel-name presets merge SCL and SCLK into one invalid option

- Environment and Preconditions:
  PulseView 0.5.0-git-9e5ccb7 on the fixed Ubuntu 22.04.3 Xorg desktop. Open the attached bundled sample.vcd and use a logic trace such as clk.

- Steps to Reproduce:
  1. Click the clk trace label to open its settings popup.
  2. Expand the editable Name list and scroll to the entries after SDA.
  3. Compare the list with adjacent independent options such as MOSI and MISO.

- Expected Behavior:
  SCL and SCLK appear as separate selectable names.

- Basis for Expected Behavior:
  Both are standard channel names and neighboring presets are independent. The post-pin upstream correction 3919e81 adds the missing source separator between the two literals.

- Actual Behavior:
  The pinned GUI shows a single SCLSCLK entry between SDA and MOSI. Neither SCL nor SCLK is selectable separately from this preset list.

- Affected Workflow and User Impact:
  Selecting a common clock-channel name from the preset menu is impossible; the user must type SCL or SCLK manually.

- Reproducibility:
  Reproduced

### BUG-006: A saved session setup loses the Demo device sample rate and sample count

- Environment and Preconditions:
  PulseView 0.5.0-git-9e5ccb7 on the fixed Ubuntu 22.04.3 Xorg desktop, using its built-in Demo device. The device defaults are 1 M samples and 200 kHz. The attached demo-rate-count.pvs was saved by the GUI after selecting 100 k samples and 100 kHz.

- Steps to Reproduce:
  1. In a pinned PulseView Demo device session, select 100 k samples and 100 kHz, then use Save > Save Session Setup to write demo-rate-count.pvs.
  2. Start a separate pinned PulseView process with -c -s /home/qa/output/verification/demo-rate-count.pvs.
  3. Compare the Demo device sample-count and sample-rate selectors with the original process and inspect the attached PVS for those values.

- Expected Behavior:
  Restoring the saved setup retains the selected 100 k sample limit and 100 kHz sample rate.

- Basis for Expected Behavior:
  The GUI offers Save Session Setup for the device configuration. Upstream PR #130 explicitly says the sample rate and count were not part of saved setups and that a restored session fell back to defaults; its proposed patch adds persistence. This source explains the intended workflow, while the fixed-build GUI result establishes the observation.

- Actual Behavior:
  The original process displayed 100 k samples and 100 kHz, and its GUI-created PVS contained neither setting. A fresh process launched with that exact PVS and explicit -s displayed the same Demo device at its defaults, 1 M samples and 200 kHz.

- Affected Workflow and User Impact:
  Users who restore a setup can unknowingly acquire ten times as many samples at twice the intended rate, changing duration, memory use and timing interpretation.

- Reproducibility:
  Reproduced

### BUG-007: A saved Demo session setup loses the D0 rising-edge trigger

- Environment and Preconditions:
  PulseView 0.5.0-git-9e5ccb7 on the fixed Ubuntu 22.04.3 Xorg desktop, using the built-in Demo device with D0 enabled. The attached trigger-d0-rise.pvs was saved through the pinned GUI after selecting a rising-edge trigger on D0.

- Steps to Reproduce:
  1. Open the D0 trace popup in the Demo session and select the rising-edge Trigger icon; confirm the edge icon appears beside D0.
  2. Use Save > Save Session Setup and save trigger-d0-rise.pvs. Inspect the attached exact PVS bytes.
  3. Start a separate pinned PulseView process with -c -s /home/qa/output/verification/trigger-d0-rise.pvs; open D0 trace popup and compare its Trigger selection and trace icon with the original window.

- Expected Behavior:
  The saved setup restores D0 with its rising-edge trigger, so the next acquisition uses the configured edge condition.

- Basis for Expected Behavior:
  The selected manual describes per-channel triggers and their trace icons. Session Setup saves the session configuration, and upstream PR #136 explicitly addresses session-trigger persistence. The real fixed-build GUI and saved file establish the narrower D0 case.

- Actual Behavior:
  The original D0 trace displayed the rising-edge icon. The GUI-created PVS has D0 appearance fields but no trigger setting. In the new process restored from that PVS, D0 displayed no edge icon and its popup selected the no-trigger choice.

- Affected Workflow and User Impact:
  Restoring a setup can silently remove an acquisition trigger, causing captures to begin under a different condition than the user saved.

- Reproducibility:
  Reproduced

### BUG-008: Incomplete exports remain after a full destination or a cancelled Save As

- Environment and Preconditions:
  PulseView 0.5.0-git-9e5ccb7 on the fixed Ubuntu 22.04.3 Xorg desktop. The original ENOSPC observation used a completed built-in Demo capture of 1 M samples at 200 kHz, an ordinary raw-binary destination and an initially empty 64 KiB tmpfs at /home/qa/work/export-limited. The separately recorded cancellation observation used a completed 100 M-sample, 20 MHz Demo capture with eight logic and five analog channels and distinct srzip target/control paths. These are two recorded scenarios, not one shared capture.

- Steps to Reproduce:

  1. ENOSPC scenario: capture 1 M samples with the Demo device in the pinned GUI. Use Save > Export Raw Binary to /home/qa/work/export-control-1m.raw and confirm 1,000,000 bytes.
  2. Mount an empty 64 KiB tmpfs at /home/qa/work/export-limited and use the same GUI export command on the same capture, saving to /home/qa/work/export-limited/export-target-1m.raw.
  3. After the export returns to the waveform, inspect the target size and tmpfs capacity. Compare its bytes with the control prefix and observe the GUI for a write-error dialog.
  4. Cancellation scenario in its separately recorded session: enable D0-D7 and A0-A4 on the built-in Demo device, set 100 M samples at 20 MHz, and run the finite acquisition to completion.
  5. First choose Save As to a distinct cancel-control-100m.sr path and wait until the write completes. The completed control archive passed ZIP integrity checks and contained 100,000,000 logic samples in 197,430,079 bytes.
  6. Keep the same completed capture. Choose Save As to the different cancel-target-repeat-100m.sr path. Observe that the title already adopts this name while the Saving dialog is at 2%, then click Cancel.
  7. Observe the progress dialog close while the target title remains. Inspect the retained target ZIP and sample count: the original target had 10,350,703 bytes and 5,242,880 logic samples. Compare with the previously completed control.

- Expected Behavior:
  An export that exhausts its destination should report the failed write. A cancelled Save As should not make a partial archive appear to be the completed saved capture; any retained partial output should remain distinguishable from a completed save.

- Basis for Expected Behavior:
  The ordinary raw export supplies a 1,000,000-byte control for the full-destination case, and the uncancelled Save As supplies a 100,000,000-sample control for the cancellation case. Public PR #136 identifies failed or cancelled writes as unsuccessful saves. The fixed source calls store_successful() before closing the stream; source inspection is context for the observed outcomes, not a substitute for the retained output evidence.

- Actual Behavior:
  ENOSPC: the normal export was 1,000,000 bytes. The 64 KiB destination became 100% full and its output stopped at 65,536 bytes, matching the control prefix. Seven seconds later the GUI had returned to the waveform with no error dialog. Cancellation: Save As adopted cancel-target-repeat-100m.sr before cancellation: the pre-click screenshot already shows that title while Saving is at 2%. After Cancel, the progress dialog closed and the title remained unchanged. The retained ZIP-valid archive contains 5,242,880 logic samples, compared with the previously completed uncancelled control's 100,000,000 samples from the same capture. No post-cancel dirty indicator or explicit completed-save notification was captured. The retained target is 10,350,703 bytes; the control is 197,430,079 bytes. The completed control archive passed ZIP integrity checks; its screenshot shows an earlier in-progress state.

- Affected Workflow and User Impact:
  The full-destination export leaves a truncated capture without a visible write-error warning. In the cancellation scenario the saved filename identifies a readable partial archive, so an analyst could mistake it for the full capture. No downstream analysis or data loss beyond the incomplete output was observed.

- Reproducibility:
  Consistently reproducible

### BUG-009: Restoring a changed analog division height leaves the waveform at its old vertical scale

- Environment and Preconditions:
  PulseView 0.5.0-git-9e5ccb7 on the fixed Ubuntu 22.04.3 Xorg desktop. Import the attached ten-value analog-autorange.csv with -I csv:column_formats=a:samplerate=1000. The attached analog-div200-manual.pvs derives from a GUI-saved setup: only Voltage\autoranging was changed to 0 and Voltage\div_height from 90 to 200, so the exact input is a disclosed hand-edited PVS fixture.

- Steps to Reproduce:
  1. In a pinned GUI process, open the CSV, uncheck Autoranging, set Vertical resolution to 0.5 V/div, and leave Div height at its initial 45 pixels. The -1 V sample is about 90 pixels below the zero line.
  2. Use the Open dropdown > Restore Session Setup and select analog-div200-manual.pvs in that same process. Inspect the waveform and the Voltage popup, which now reads 200 pixels and 0.5 V/div with Autoranging off.
  3. In the popup, change Div height to 201 pixels and then back to 200 pixels; inspect the unchanged input sample's vertical distance from zero again.

- Expected Behavior:
  At 200 pixels/div and 0.5 V/div, the -1 V sample lies about 400 pixels below the zero line immediately after restoring the setup.

- Basis for Expected Behavior:
  The GUI presents the division height and vertical resolution as the trace's scale settings; the same pinned GUI reaches the 400-pixel distance after a 201-to-200 pixel height change. Later upstream commit 9b8b734 explicitly adds update_scale() when restoring a changed division height, corroborating the observed path.

- Actual Behavior:
  Immediately after Restore Session Setup, the Voltage popup showed 200 pixels/div and 0.5 V/div, but the -1 V sample at about +7 ms was only about 90 pixels below the zero line (y=452 versus y=362). After changing Div height to 201 then back to 200, the same sample was about 400 pixels below zero (y=762 versus y=362), with input and 0.5 V/div unchanged.

- Affected Workflow and User Impact:
  A restored analog waveform is drawn at a stale voltage scale until the user edits a display setting, so visual amplitude readings can be wrong despite the displayed division settings.

- Reproducibility:
  Reproduced

### BUG-010: Saving a selected time marker replaces another marker's name with relative time

- Environment and Preconditions:
  PulseView 0.5.0-git-9e5ccb7 on the fixed Ubuntu 22.04.3 Xorg desktop. Open the attached markers-5ms.vcd in the pinned GUI. Create two time markers at about 0.976 ms and 3.268 ms and name them Ref and Probe using their editable Text fields.

- Steps to Reproduce:
  1. Click empty trace space so neither marker is selected. Confirm both labels are visible, then use Save > Save Session Setup to write clean-unselected.pvs.
  2. Select Ref. The second marker now displays the relative time +2292 us. Without changing either marker's Text field or position, save another setup as clean-selected.pvs.
  3. Inspect the two GUI-created PVS files, then reopen each with the same VCD in separate fresh pinned PulseView processes using -c markers-5ms.vcd -s <setup>. Compare the second marker label.

- Expected Behavior:
  Both saved setups retain the user-entered marker names Ref and Probe. The relative time is a temporary display value, not the saved name.

- Basis for Expected Behavior:
  PulseView provides separate editable Text fields for marker names, and the unselected save/restore control preserves the same two names and marker positions. Later upstream commit ef6cbaa21144ff25a74d5940bbe1c11ab2717e42 explicitly distinguishes a marker's raw text from its relative display text when saving a session.

- Actual Behavior:
  The unselected PVS contains text=Ref and text=Probe, and its fresh restore displays both names. With Ref selected, the second PVS serializes a Qt-escaped +2292 microsecond label in place of text=Probe while both marker times are unchanged. Its fresh restore displays +2292 us as the second marker's name.

- Affected Workflow and User Impact:
  Saving a session while reviewing relative timing silently replaces a user's timing annotation, so reopening the setup loses the marker name needed to identify that event.

- Reproducibility:
  Consistently reproducible

### BUG-011: CSV export omits a visible evaluated Math1 signal

- Environment and Preconditions:
  PulseView 0.5.0-git-9e5ccb7, commit 9e5ccb72d09fe70cda63445aaf3957568567abf5, on Ubuntu 22.04.3 LTS x86_64, GNOME/Xorg. The fixed GUI has analog-autorange.csv imported with csv:column_formats=a:samplerate=1000. The attached math-after-expression.pvs retains enabled Math1 with expression Voltage*2 and a second deliberately unconfigured Math2. Export after Math1 has been evaluated and its curve is visible.

- Steps to Reproduce:

  1. ````text
     Create analog-autorange.csv in a writable directory with exactly this UTF-8 content, then open it in the fixed GUI with csv:column_formats=a:samplerate=1000.

     ```csv
     Voltage
     0
     0.25
     0.5
     1
     0.5
     0
     -0.5
     -1
     -0.5
     0
     ```
     ````
  2. Create Math1 and Math2, enter Voltage*2 for Math1, and leave Math2 without an expression. Save math-after-expression.pvs and reopen it in a separate fixed GUI process; confirm that Math1's evaluated curve is visible beside the input Voltage curve.
  3. From that GUI, choose CSV export, save as math-after-expression-export.csv, and accept the presented export options.
  4. Inspect the resulting CSV and compare its columns with the visible input and evaluated Math1 traces.

- Expected Behavior:
  The CSV export should provide a way to carry the enabled evaluated Math1 values along with the original analog signal, or clearly identify that calculated signals are excluded.

- Basis for Expected Behavior:
  The existing GUI presents a named, enabled and evaluated analog Math1 trace, and CSV export successfully transfers the original analog values from the same session. This is a bounded workflow expectation for moving the displayed calculation into external analysis; it is not a claim that the fixed version documents generated-channel export support.

- Actual Behavior:
  Math1's Voltage*2 curve is visible in the archived pre-export screenshot and its expression is preserved in the PVS. The actual GUI-created CSV contains only the header V and ten original input values: 0, 0.25, 0.5, 1, 0.5, 0, -0.5, -1, -0.5, 0. There is no Math1 column or calculated-value series.

- Affected Workflow and User Impact:
  A user who calculates an analog waveform in PulseView cannot transfer that observed Math1 result through the exercised CSV export route for external analysis; only the original analog values are exported.

- Reproducibility:
  Consistently reproducible
