# Bug QA Report

## Basic Information

**Software Under Test:** GTKWave

**Software Version:** GTKWave Analyzer v4.0.0-prealpha (06a0d44), pinned commit 06a0d4418d1706453b36396ca9340597e90cde18; installed build.

**Shared Test Environment:** Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic x86_64, Xorg desktop at 1920x1080, GTK 3.24.33; desktop session timezone setting unknown (guest system zone Asia/Hong_Kong, observed local offset +08:00; command wrapper TZ=UTC).

## Bug List

### BUG-001: Initial zoom-fit option leaves the 76 us waveform compressed

**Environment and Preconditions:**

GTKWave 06a0d441 on Ubuntu 22.04.3/Xorg; base.vcd has 0-76000 ns transitions and matching initial.gtkw selects top.clk and top.data; the --rcvar=do_initial_zoom_fit 1 option was acknowledged in the startup log.

**Steps to Reproduce:**

1. Open base.vcd and initial.gtkw in GTKWave with --rcvar=do_initial_zoom_fit 1.
2. Inspect the initial time ruler, then choose Time > Zoom > Zoom Full in that window.

**Expected Behavior:**

The do_initial_zoom_fit option should make the initial visible ruler fit the whole 0-76000 ns interval, as the working manual Zoom Full operation does.

**Basis for Expected Behavior:**

The startup option requests a full-range initial view. The same window's Zoom Full command demonstrates that the 0-76 us interval can be fitted.

**Actual Behavior:**

At startup the GUI declared From 0 sec / To 76 us, but the visible ruler covered only about 0-4 ns. After manual Zoom Full, the ruler covered approximately 0-76 us and the late transition was visible. Normal control: Time > Zoom > Zoom Full on the same loaded file and window successfully fitted the complete 76 us interval.

**Affected Workflow and User Impact:**

The opening waveform hides nearly the entire simulation period despite the explicit initial-fit option; a user must manually zoom before inspecting later transitions.

**Reproducibility:**
  Consistently reproducible

### BUG-002: Opening a save file with a missing dump closes the existing window

**Environment and Preconditions:**

Pinned GTKWave opened the valid base.vcd in a dedicated main window; missing.gtkw referenced /home/qa/work/eng034/does-not-exist.vcd, which was absent.

**Steps to Reproduce:**

1. Open base.vcd in a dedicated GTKWave window and confirm its valid time range.
2. Use File > Open New Tab, select missing.gtkw in the file chooser, and click Open. The save file points to the absent does-not-exist.vcd.

**Expected Behavior:**

The invalid save file should be rejected without closing the already open, valid base.vcd window.

**Basis for Expected Behavior:**

A failed new-tab load should report the missing dump and leave the already loaded valid session accessible. A valid Open New Tab operation created a second tab in the control check.

**Actual Behavior:**

The dedicated GTKWave process exited with code 255 and its main window disappeared. The application log printed `GTKWAVE | Could not initialize '(null)' found in '/home/qa/work/eng034/missing.gtkw', exiting.` Normal control: The same pinned build had loaded base.vcd with a populated time range, and a separate valid Open New Tab operation on base.vcd had created a working second tab before this target check.

**Affected Workflow and User Impact:**

Opening one save file with an unavailable dump terminated the existing waveform window instead of leaving its valid session accessible; this check began with one tab.

**Reproducibility:**
  Consistently reproducible

- Additional Observation:
  A separate reload check used a loaded file truncated to zero length. Reload exited with code 1 and its existing window disappeared, while normal reload succeeded. This demonstrates session termination for both the missing-dump new-tab and zero-length reload triggers; a hang was not observed. Reproduction uses the delivered base.vcd copied to /home/qa/work/eng034-recovery/reload.vcd; perform a normal File > Reload Waveform control, truncate only that copy to zero bytes, and invoke Reload Waveform again. The process exited with code 1 and the window disappeared within the six-second observation interval; no hang was observed.

### BUG-003: Logfile Time fields fail to move the waveform cursor

**Environment and Preconditions:**

Pinned GTKWave on Ubuntu/Xorg loaded the Icarus-generated time_log.vcd (1 ns timescale, 0-30 ns) with clk appended and Zoom Full applied. The matching Icarus simulation log contains Time: 10 clk=1 and Time: 20 clk=0.

**Steps to Reproduce:**

1. Generate time_log.vcd and time_log.txt from the matching Icarus simulation; open the VCD and append clk.
2. Choose File > Read Sim Logfile and open time_log.txt.
3. Double-click 10 after Time: in the Logfile viewer, then single-click 20. Compare the wave cursor with a direct waveform click.

**Expected Behavior:**

The viewer's own instruction says click-selecting numbers jumps to that time value in the wave viewer; the nonzero Time field should move the cursor or wave view to the matching event.

**Basis for Expected Behavior:**

The Logfile viewer instructs users that clicking numbers jumps to that time in the wave viewer. A direct waveform click verified that the cursor could move.

**Actual Behavior:**

The cursor and marker stayed at 0 ns after the double-click on 10 and after the single-click on 20. The trace and ruler still showed the 0-30 ns VCD interval; no jump to either event was visible. Normal control: A direct click in the same waveform view moved the cursor and marker from 0 ns to 2 ns, showing that the marker/view could respond to user input.

**Affected Workflow and User Impact:**

A user cannot navigate from these Icarus log Time fields to the corresponding waveform transitions through the Logfile viewer and must locate them manually.

**Reproducibility:**
  Consistently reproducible

### BUG-004: Distinct indexed integer signals collapse to one SST row

**Environment and Preconditions:**

Pinned GTKWave desktop opened a syntactically accepted VCD with two distinct 32-bit integer declarations, int[0] and int[1], under top, plus a one-bit control signal. The two integer variables have different value histories.

**Steps to Reproduce:**

1. Open integers.vcd, which declares separate 32-bit int[0] and int[1] variables and a control wire under top.
2. Select top in the live SST and inspect the Signals table.

**Expected Behavior:**

Both separately declared integer signals should remain individually named and selectable in top; the control should also appear.

**Basis for Expected Behavior:**

Separate VCD variable identifiers and value histories must remain individually selectable. The control wire's presence confirms that this scope and Signals table loaded.

**Actual Behavior:**

The Signals table displayed control and only one integer row named int. Neither int[0] nor int[1] appeared as a separately selectable row. Normal control: The same VCD loaded successfully over 0-10 ns, and its separate control declaration appeared as a wire row in the same Signals table.

**Affected Workflow and User Impact:**

The two indexed integer histories cannot both be selected for waveform comparison from the signal tree.

**Reproducibility:**
  Consistently reproducible

### BUG-005: Reload and Zoom Full leave a 100 ns clock compressed to picoseconds

**Environment and Preconditions:**

Icarus Verilog generated clock-icarus.vcd with a 0-100 ns interval; its clk signal was appended to the actual GTKWave waveform view.

**Steps to Reproduce:**

1. Generate clock-icarus.vcd with Icarus Verilog and open it in GTKWave.
2. Append clk, press Ctrl+Shift+R for Reload, then Ctrl+Alt+F for Zoom Full.
3. Compare the ruler and From/To fields before and after each action.

**Expected Behavior:**

Reload and Zoom Full should retain a usable waveform spanning the generated 100 ns interval.

**Basis for Expected Behavior:**

The generated VCD and GTKWave's 0-100 ns bounds establish the intended interval. Reload and Zoom Full should display a usable span of that interval.

**Actual Behavior:**

The window stayed alive, but screenshots before, after Reload, and after Zoom Full show the ruler spanning only about 0-4 ps while the From/To fields show 0-100 ns; clk remains compressed at the top-left. Normal control: The Icarus simulation completed, produced a 394-byte VCD, and GTKWave loaded its clk row and 0-100 ns bounds.

**Affected Workflow and User Impact:**

The checked clock transitions remain inaccessible at ordinary scale after Reload and Zoom Full.

**Reproducibility:**
  Consistently reproducible

### BUG-006: Save-on-exit replaces an existing layout without a decision prompt

**Environment and Preconditions:**

An existing saveonexit-active.gtkw initially contained top.clk; base.vcd provided both clk and data.

**Steps to Reproduce:**

1. Start GTKWave with --saveonexit, base.vcd, and an existing saveonexit-active.gtkw containing top.clk.
2. Append top.data through the live Signals pane and close the window with Alt+F4.
3. Inspect the exit status, visible prompt state, and the saved .gtkw contents.

**Expected Behavior:**

The claimed documented save decision prompt should appear before replacing the existing layout.

**Basis for Expected Behavior:**

The installed gtkwave.1 manual says --saveonexit brings up a requester at exit to prompt for writing the save file, and Cancel prevents the write. The prior file contained only top.clk; the changed layout contained both traces.

**Actual Behavior:**

No prompt remained and the process exited 0; the existing file was rewritten with both top.clk and top.data and a new save timestamp. Normal control: The screenshot shows both traces in the loaded waveform before exit, and the rewritten .gtkw contains both trace lines.

**Affected Workflow and User Impact:**

Closing this checked session replaced its existing layout without a save decision, so the prior file contents were lost.

**Reproducibility:**
  Consistently reproducible

### BUG-007: VCD loader mislabels signals with inconsistent vector bounds

**Environment and Preconditions:**

Pinned GTKWave opened bounds.vcd, which declares two four-bit signals with inconsistent name ranges: vec4_invalid_bounds[1] and vec4_invalid_bounds[4:15], plus a normal control[3:0] signal. The same VCD was converted to bounds.fst for a loader control.

**Steps to Reproduce:**

1. Open bounds.vcd in the pinned GTKWave desktop, select top in the SST, and record the three Signals labels.
2. Convert that same VCD to bounds.fst with vcd2fst, open it in the same build, and compare the corresponding labels and the normal control[3:0] row.

**Expected Behavior:**

The loader should not present a four-bit declaration as a one-bit range or erase its declared nonzero offset when normalizing inconsistent name bounds.

**Basis for Expected Behavior:**

Both declarations have a four-bit $var width; the one-bit [1:1] label contradicts that width. The second declaration names a low offset of 4, retained in the converted FST control. The ordinary control[3:0] row is stable across both loaders. This is a bounded consistency expectation for deliberately inconsistent bounds, not a claim that the input bounds are valid.

**Actual Behavior:**

In the VCD GUI, the Signals table showed vec4_invalid_bounds[1:1] for the four-bit [1] declaration and vec4_invalid_bounds[0:3] for the [4:15] declaration, while control[3:0] displayed correctly. The converted FST control showed vec4_invalid_bounds[1][3:0] and vec4_invalid_bounds[4:15].

**Affected Workflow and User Impact:**

Signal selection shows the wrong width for one declaration and loses the declared bit offset for the other, so users cannot reliably identify those vector bits from the VCD Signals list.

**Reproducibility:**
  Consistently reproducible

### BUG-008: Appending a scalar-updated four-bit VCD signal terminates GTKWave

**Environment and Preconditions:**

On the pinned GTKWave 4.0.0-prealpha Ubuntu/Xorg desktop, scalar_on_vector.vcd declares top.bus[3:0] as a four-bit wire but contains scalar 0/1 value changes at 0 and 10 ns. valid_vector_control.vcd declares the same width with ordinary b0000/b0001 vector changes.

**Steps to Reproduce:**

1. Open scalar_on_vector.vcd in a fresh GTKWave window, select top in SST, then select bus[3:0] in Signals.
2. Click the GUI Append button to add the selected trace; inspect the window and process log.
3. Repeat those same GUI actions with valid_vector_control.vcd as the matched control.

**Expected Behavior:**

The malformed value change should be ignored or reported without terminating the waveform viewer.

**Basis for Expected Behavior:**

VCD scalar changes apply to scalar declarations; a four-bit wire requires a vector change. The issue #434 source also identifies this input as malformed and calls for a warning in GTKWave 4. Invalid file content must not close an otherwise usable GUI session.

**Actual Behavior:**

At GUI Append, GTKWave logged `ERROR: malformed 'b' signal data for 'top.bus[3:0]' after time_idx = 1`, exited with signal 5 (SIGTRAP), and its window disappeared. Normal control: the valid vector-change file appended and displayed bus[3:0] while the viewer stayed open.

**Affected Workflow and User Impact:**

The checked waveform-inspection session ended as soon as the malformed signal was added; the user could not continue examining the other loaded signals in that window.

**Reproducibility:**
  Consistently reproducible

### BUG-009: A colon in a VCD signal name prevents the waveform from opening

**Environment and Preconditions:**

Pinned GTKWave 4.0.0-prealpha on Ubuntu 22.04.3/Xorg. name-colon.vcd declares top.plain and top.sig:0 as one-bit wires and changes both at 0 and 10 ns. The control VCDs use the same structure and transitions with an escaped colon or an ordinary dotted signal name.

**Steps to Reproduce:**

1. Open name-colon.vcd with GTKWave and inspect the application window and startup log.
2. Open name-colon-escaped.vcd and name-dot.vcd in separate fresh GTKWave processes; inspect the Signals list and time bounds.

**Expected Behavior:**

The colon-containing signal name should not prevent the waveform dump from opening; its signals should remain available for inspection.

**Basis for Expected Behavior:**

Upstream issue #443 documents EDA-generated VCD signal names containing a colon. Commit 80c24de8 fixed this parser case on a separate line in 2025, before the selected 2026 pin but outside its ancestry. The matched controls establish that the other VCD structure and value changes load. Applicability of the unescaped spelling to the pinned format contract remains a review question.

**Actual Behavior:**

GTKWave exited with code 1 before opening a waveform window and logged `$VAR parse error encountered with top\x1fsig` near byte 138. Normal controls: the escaped-colon VCD opened with a visible `\sig:0` Signals row, and the ordinary dotted-name VCD opened with `sig.dot`; both showed 0–10 ns bounds.

**Affected Workflow and User Impact:**

The tested EDA-style VCD cannot be opened, so none of its waveforms can be inspected in this build.

**Reproducibility:**
  Consistently reproducible

### BUG-010: Multiline VCD string values overprint adjacent waveform rows

**Environment and Preconditions:**

Pinned GTKWave 4.0.0-prealpha on Ubuntu 22.04.3/Xorg. multiline_string.vcd is the exact VCD from issue #460: phantom_const.out contains string signals [0] and [1], each with escaped newline characters in its value. singleline_string.vcd keeps the same hierarchy and two strings but uses a one-line value.

**Steps to Reproduce:**

1. Open multiline_string.vcd in GTKWave, expand phantom_const > out, select both string signals in turn and click Append for each.
2. Inspect the two adjacent waveform rows. Repeat the same actions with singleline_string.vcd as the control.

**Expected Behavior:**

Each string value should remain readable within its own waveform row, without drawing over another signal value.

**Basis for Expected Behavior:**

A trace row represents one signal, so drawing a value across neighboring rows destroys the visible association between value and signal. Issue #460 supplies this exact multiline VCD and reports incorrect display; the same two signals with one-line values render separately in the control.

**Actual Behavior:**

The target screenshot shows PhantomConst( on both adjacent rows, with following text drawn across the rows and below the second row; the two values visually overlap. Normal control: both one-line values stay on their own rows and are legible.

**Affected Workflow and User Impact:**

When multiple multiline string signals are inspected together, their values cannot be reliably read or attributed to the correct trace in the waveform pane.

**Reproducibility:**
  Consistently reproducible

### BUG-011: GHW-to-VCD export omits the VCD variable type

**Environment and Preconditions:**

GTKWave Analyzer v4.0.0-prealpha at pinned commit 06a0d441 on Ubuntu 22.04.3/Xorg. GHDL creates ghw-array.ghw from ghw-array-tb.vhd, which declares an array (natural range <>) of std_logic_vector and an ordinary std_logic signal.

**Steps to Reproduce:**

1. Run GHDL on ghw-array-tb.vhd to create ghw-array.ghw, then open that GHW in GTKWave.
2. Append array_sig[0][3:0] and ordinary, choose File > Write VCD File As, name the output ghw-export.vcd, and click Save.
3. Inspect the $var declarations in ghw-export.vcd and open that file in the same GTKWave build. Compare with ghw-array-control.vcd, generated directly by GHDL from the same VHDL.

**Expected Behavior:**

Each exported VCD $var declaration includes a variable type such as wire or reg, and the VCD remains importable.

**Basis for Expected Behavior:**

The VCD $var declaration requires var_type before size. Issue #153 identifies the missing type as the export defect. The same design’s GHDL VCD has $var reg 1 and opens in GTKWave.

**Actual Behavior:**

The GTKWave export writes $var  1 for array bits and ordinary, leaving var_type blank. The 433-byte file causes the same pinned GTKWave to exit 1 without a window and log “No symbols in VCD file.” Normal control: GHDL’s VCD from the same design uses $var reg 1 ordinary, opens a GTKWave window and logs the 0–20 ns interval.

**Affected Workflow and User Impact:**

The exported VCD cannot be reopened in this build, preventing use of the exported GHW waveforms through the VCD workflow.

**Reproducibility:**
  Consistently reproducible

### BUG-012: Combined-down transaction filter omits the second event

**Environment and Preconditions:**

Pinned GTKWave 06a0d441 on Ubuntu 22.04.3/Xorg; base.vcd provides a bus and two scalar traces. The same transaction_next.py translation filter emits First event and Second event using its $next protocol. Both recorded filter input streams ended with data_end; the combined stream declared max_seqn 2.

**Steps to Reproduce:**

1. Open base.vcd in GTKWave, append the bus, and apply transaction_next.py as a transaction filter; note both displayed events.
2. In a separate window on the same pinned build, append two scalar traces, select both and choose Combine Down.
3. Apply the same transaction filter to the combined trace and inspect its translated event rows; reapply once as a control.

**Expected Behavior:**

The combined trace should display both event lines emitted by the filter, as the single-signal control does.

**Basis for Expected Behavior:**

The filter produces both First event and Second event in the working single-signal control. The combined input stream reaches data_end and declares max_seqn 2, so the second emitted event is expected to remain visible after the same filter is applied.

**Actual Behavior:**

The single-signal trace displayed First event and Second event. The combined trace displayed only First event after applying and reapplying the filter; the second transaction line was absent. This is a bounded comparison for this filter and two-signal Combine Down route.

**Affected Workflow and User Impact:**

A user can miss a transaction event when viewing a combined trace through this filter, even though the same event appears in the single-signal view.

**Reproducibility:**
  Consistently reproducible

### BUG-013: The main window cannot shrink below 1344 pixels and extends off-screen at scale two

- Environment and Preconditions:
  GTKWave fixed commit 06a0d4418d1706453b36396ca9340597e90cde18 on the Ubuntu 22.04/Xorg guest. On the loaded pinned GTKWave desktop, requested 850px window width; compared xwininfo with an accepted 1500px resize in the same window.

- Steps to Reproduce:

  1. On a1920x1080 Xorg desktop run /opt/swe-gui/app/bin/gtkwave /opt/swe-gui/fixtures/gtkwave/integers.vcd .
  2. Find the current window ID with wmctrl -lpG. Request xdotool windowsize WINDOW_ID 850 600 and measure with xwininfo -id WINDOW_ID; then request1500 600 and measure the same window.
  3. For the separate recorded scale variant run GDK_SCALE=2 /opt/swe-gui/app/bin/gtkwave /opt/swe-gui/fixtures/gtkwave/base.vcd . Select SST top, Signals clk and Append, then measure the window and inspect its right-side controls.

- Expected Behavior:
  The window layout should allow controls to remain reachable on the tested desktop.

- Basis for Expected Behavior:
  The resize control proves requests reach the window manager; the scale-two desktop capture demonstrates inaccessible off-screen controls. The report does not prescribe exactly 850 pixels.

- Actual Behavior:
  The 850 request left the window at 1344 pixels while the 1500 request succeeded. At GDK_SCALE=2 the window measured 2688 pixels on a 1920-pixel desktop, placing the right-hand controls beyond the screen.

- Affected Workflow and User Impact:
  The minimum width prevents compact side-by-side use, and the tested scale-two layout leaves controls off-screen.

- Reproducibility:
  Consistently reproducible

### BUG-014: TwinWave ignores Ctrl+X and Delete on a selected trace

- Environment and Preconditions:
  GTKWave fixed commit 06a0d4418d1706453b36396ca9340597e90cde18 on the Ubuntu 22.04/Xorg guest. In an operational TwinWave frame, appended and selected clk, invoked Delete and Ctrl+X with keyboard focus on the trace; compared the visible mouse Cut command on that selected trace.

- Steps to Reproduce:

  1. Run PATH=/opt/swe-gui/app/bin:$PATH /opt/swe-gui/app/bin/twinwave /opt/swe-gui/fixtures/gtkwave/base.vcd + /opt/swe-gui/fixtures/gtkwave/base.vcd . Both the PATH addition and + separator belong to the successful recorded setup.
  2. In the upper session select SST top and Signals clk, click Append, then click the added clk trace to select it and focus the trace frame.
  3. Press Delete and then Ctrl+X, inspecting whether clk remains after each. Use the mouse Cut button in the same session as control.
  4. For the independent control run /opt/swe-gui/app/bin/gtkwave /opt/swe-gui/fixtures/gtkwave/base.vcd, append/select clk in the same way and press Ctrl+X.

- Expected Behavior:
  The same editing action should remove the selected trace through the keyboard shortcut.

- Basis for Expected Behavior:
  Mouse Cut removes the target trace and standalone GTKWave responds to the same Ctrl+X shortcut.

- Actual Behavior:
  The trace remained in TwinWave after both keys, while mouse Cut removed it; standalone Ctrl+X also removed it.

- Affected Workflow and User Impact:
  Keyboard editing in the tested TwinWave frame fails while the equivalent mouse operation works.

- Reproducibility:
  Consistently reproducible

### BUG-015: SST pointer actions discard a multiple-signal selection

- Environment and Preconditions:
  GTKWave fixed commit 06a0d4418d1706453b36396ca9340597e90cde18 on the Ubuntu 22.04/Xorg guest. On the pinned GTKWave desktop, dragged clk alone from Signals into the trace frame, then in a fresh window selected clk and data and dragged from clk into the same frame.

- Steps to Reproduce:

  1. Run /opt/swe-gui/app/bin/gtkwave /opt/swe-gui/fixtures/gtkwave/base.vcd and select SST top. Select only clk in Signals, hold the left mouse button and drag it into the right trace frame; confirm clk inserts.
  2. Open a fresh window on the same input, select top, click clk then Ctrl-click data and release Ctrl. Confirm both rows selected; drag from the selected clk row into the same trace frame.
  3. For the recorded right-click variant reselect clk and data, then right-click the already selected data row; inspect whether only data remains selected.

- Expected Behavior:
  A supported drag of selected signals should transfer the selected signals, preserving a useful multiple selection.

- Basis for Expected Behavior:
  The bundled quickstart explicitly describes multiple selection and drag/drop of Signals; the single-row control works.

- Actual Behavior:
  Single-row drag inserted clk. The two-row selection drag inserted only clk. The separate right-click changed selected rows from [clk,data] to [data].

- Affected Workflow and User Impact:
  A requested multi-signal drag omits a selected signal; the related pointer-selection gesture also loses one selected row.

- Reproducibility:
  Consistently reproducible

### BUG-016: Installed RTLbrowse cannot find libfst under the custom installation prefix

- Environment and Preconditions:
  GTKWave fixed commit 06a0d4418d1706453b36396ca9340597e90cde18 on the Ubuntu 22.04/Xorg guest. Launched the pinned GTKWave binary with --stems, the same simple.stems and bounds.fst, and its installed rtlbrowse on PATH. Compared the default runtime library path with LD_LIBRARY_PATH pointing at the installed private library directory.

- Steps to Reproduce:

  1. Target the original installed raw entry with its private library repair unset: env -u LD_LIBRARY_PATH PATH=/opt/swe-gui/app/bin:/usr/bin:/bin timeout 5 /opt/swe-gui/app/bin/gtkwave --stems /opt/swe-gui/fixtures/gtkwave/simple.stems /opt/swe-gui/fixtures/gtkwave/bounds.fst .
  2. Use the same files for control: env PATH=/opt/swe-gui/app/bin:/usr/bin:/bin LD_LIBRARY_PATH=/opt/swe-gui/app/lib/x86_64-linux-gnu timeout 5 /opt/swe-gui/app/bin/gtkwave --stems /opt/swe-gui/fixtures/gtkwave/simple.stems /opt/swe-gui/fixtures/gtkwave/bounds.fst .
  3. Compare stderr for rtlbrowse: error while loading shared libraries: libfst.so.1 . The valid117-byte stems file was present for the final control. Timeout124 is the observation bound, not an application crash.

- Expected Behavior:
  An installed helper should locate the libraries installed with it under the supported custom prefix.

- Basis for Expected Behavior:
  The project installation instructions support a custom prefix, and adding the existing installed library path removes the loader failure.

- Actual Behavior:
  The FST loads, but rtlbrowse fails to load libfst.so.1 under the default search path. With the installed private library path supplied, that error disappears and the GUI enters its event loop until the bounded timeout.

- Affected Workflow and User Impact:
  The source-browsing helper cannot start from the original installed entry until the library path is manually supplied. The package launch wrapper supplies this library path; the failure concerns the raw installed entry.


- Reproducibility:
  Consistently reproducible

### BUG-017: A 700000-facility FST remains in loading after 70 minutes

- Environment and Preconditions:
  Fixed GTKWave commit 06a0d4418d1706453b36396ca9340597e90cde18 on the Ubuntu 22.04/Xorg guest. Recorded synthetic 700000-facility FST using jtag_tb > uut > mprj; matched 70000-facility GUI control and the installed fst2vcd decoder.

- Steps to Reproduce:

  1. ```text
     Create the exact recorded hierarchy sizes with this complete report-side recipe; no precomputed large input or substitute dot_scope fixture is claimed:
     python3 - <<'PYGEN'
     from pathlib import Path
     import subprocess
     root = Path('/home/qa/work/eng034-new')
     root.mkdir(parents=True, exist_ok=True)
     for n, suffix, label in [(700000, '700k', 'target'), (70000, '70k', 'control')]:
         vcd = root / ('hierarchy-' + suffix + '.vcd')
         with vcd.open('w') as f:
             f.write('$date 2026-11-20 $end\n' + '$version ENG-034 scale ' + label + ' $end\n' + '$timescale 1ns $end\n$scope module jtag_tb $end\n$scope module uut $end\n$scope module mprj $end\n')
             for i in range(n):
                 f.write('$scope module cell%06d $end\n$var wire 1 v%d state $end\n$upscope $end\n' % (i, i))
             f.write('$upscope $end\n$upscope $end\n$upscope $end\n$enddefinitions $end\n#0\n0v0\n#10\n1v0\n')
         subprocess.run(['/opt/swe-gui/app/bin/vcd2fst', str(vcd), str(vcd.with_suffix('.fst'))], check=True)
     PYGEN
     ```
  2. The generated target/control VCD original sizes were52389119 and5169120 bytes. Launch the70k control with /opt/swe-gui/app/bin/gtkwave /home/qa/work/eng034-new/hierarchy-70k.fst and expand jtag_tb > uut > mprj.
  3. In a separate process launch /opt/swe-gui/app/bin/gtkwave /home/qa/work/eng034-new/hierarchy-700k.fst . Record its PID, FSTLOAD log, CPU use and X window list through bounded observation.
  4. Read the same synthetic target through /opt/swe-gui/app/bin/fst2vcd -f /home/qa/work/eng034-new/hierarchy-700k.fst -o /dev/null . The original completed converter result is362ms. Do not infer indefinite behavior from the GUI observation.

- Expected Behavior:
  A decoder-readable waveform input should reach a usable GUI within a practical loading interval or expose a recoverable bounded outcome.

- Basis for Expected Behavior:
  The same decoder reads the synthetic input in 362 ms and the 70000-facility control opens and navigates successfully; the observation is a large loading cost, not a claim of invalid input.

- Actual Behavior:
  The700000-facility GUI process remained at FSTLOAD Processing700000 facs. with99.9% of one CPU at elapsed1h10m03s; the latest explicit absent-window check was1h08m00s. The converter read the same file in362ms. The70000-facility GUI control already had a window at the35-second check and displayed/expanded mprj;35seconds is an observation time, not an exact loading duration.

- Affected Workflow and User Impact:
  The tested larger input prevents waveform inspection for at least the documented 70-minute interval.

- Reproducibility:
  Consistently reproducible
