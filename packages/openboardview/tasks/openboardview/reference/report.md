# Bug QA Report

## Basic Information

- Software Under Test: OpenBoardView
- Software Version: 9.95.2, pinned commit 3bb464e879da454d12385f6bcb09f13787e9e39f
- Shared Test Environment: Ubuntu 22.04.3 LTS, GNOME/Xorg :0, 1920x1080, en_US.UTF-8; pinned OpenBoardView build.

## Bug List

### BUG-001: High DPI information panel width leaves the board window black and busy

- Environment and Preconditions:

Pinned OpenBoardView commit 3bb464e879da454d12385f6bcb09f13787e9e39f on Ubuntu 22.04.3/Xorg at 1920x1080. Use ordinary.brd (SHA256 c5dbcab15802678390226abe60c4dee1082b479b50a0d5cec663601aab0a6142) and a disposable obv.conf with windowX=1200, windowY=700, dpi=200, showInfoPanel=true and infoPanelWidth=652. This observation was captured on 2026-11-18.

- Steps to Reproduce:

1. Launch the installed fixed-build binary with -c pointing to that configuration file and -i pointing to ordinary.brd.
2. At five seconds capture the window and process state; send Right to the actual window and sample process state again at ten seconds.
3. Repeat as a normal control with only infoPanelWidth changed to 300.

- Expected Behavior:

The board should render and remain responsive, or the invalid surface geometry should be clamped to a usable view.

- Basis for Expected Behavior:

The same fixed-build binary and ordinary board render successfully with the width-300 control; opening a board is a documented primary workflow.

- Actual Behavior:

The width-652 window was black at five seconds and its title lacked the board path. Its process was runnable at five and ten seconds. In the width-300 control, the board appeared, the title included ordinary.brd, and the panel showed Pins: 2, Parts: 2, Nets: 2.

- Affected Workflow and User Impact:

The saved geometry prevents board inspection in the observed target window; the same board was inspectable in the control.

- Reproducibility:
  Consistently reproducible

### BUG-002: Asymmetric U1 pin layout produces a skewed component enclosure

- Environment and Preconditions:

Pinned OpenBoardView commit 3bb464e879da454d12385f6bcb09f13787e9e39f on Ubuntu 22.04.3/Xorg at 1920x1080. Use the public issue #302 Arduino.UNO.bvr file (SHA256 0ba9bd8d44b7a896cb906060f19b33f435ac2dd2b4d9645396f413fb599f421b).

- Steps to Reproduce:

1. Launch the fixed-build binary with -i Arduino.UNO.bvr on the desktop.
2. Inspect the U1 component in the lower-left quadrant of the board, then compare its enclosure with J9 and U4 on the same board.
3. Compare U1 with the same-board FlexBV screenshot attached to issue #302.

- Expected Behavior:

The U1 component should have an enclosure that accurately groups its asymmetrically placed pins without cutting across the U1 label, as shown by the same-board reference image.

- Basis for Expected Behavior:

The source issue supplies the exact board and two same-board renderings. J9 and U4 on the fixed-build view provide normal rectangular enclosure controls; the FlexBV reference shows a rectangular U1 boundary around the pins.

- Actual Behavior:

In the observed run, the fixed-build desktop screenshot showed a tilted four-sided U1 enclosure whose diagonal cuts through the U1 label, while J9 and U4 had rectangular outlines. The source reference rendering shows U1 inside a straight rectangle.

- Affected Workflow and User Impact:

The skewed enclosure makes component position and orientation ambiguous during board inspection.

- Reproducibility:
  Consistently reproducible

### BUG-003: Samsung CAD board loses major component outlines

- Environment and Preconditions:

Pinned OpenBoardView commit 3bb464e879da454d12385f6bcb09f13787e9e39f on Ubuntu 22.04.3/Xorg at 1920x1080. Use the exact issue #174 BA41-02176A CAD (SHA256 1f53f18326c7f92fa475ad65d293b67b2ae35290e21c90c1fdfd7dfc9f550707). The issue includes a same-board CAD.EXE reference rendering.

- Steps to Reproduce:

1. Launch the pinned desktop binary with -i BA41-02176A.cad.
2. After eight seconds inspect the full board and compare the locations of major chips and connectors with the issue's CAD.EXE reference image.

- Expected Behavior:

The component enclosures and labels present in the source board should appear along with its pads.

- Basis for Expected Behavior:

The source issue provides the exact file and same-board CAD.EXE rendering with prominent component enclosures; the pinned app itself reports 767 parts and 1530 pins for this input.

- Actual Behavior:

In the observed run, the pinned desktop showed a dense field of pads on a striped white board but omitted the prominent chip and connector enclosures visible in the same-board reference. Its status panel reported 767 parts and 1530 pins; the board window remained open.

- Affected Workflow and User Impact:

Board inspection loses the visible component locations and boundaries needed to orient a repair or measurement.

- Reproducibility:
  Consistently reproducible

### BUG-004: One CAD pin referencing an unknown part aborts board loading

- Environment and Preconditions:

OpenBoardView 9.95.2 at pinned commit 3bb464e879da454d12385f6bcb09f13787e9e39f on Ubuntu 22.04.3/Xorg. Use the public BA41-02176A.cad (SHA256 1f53f18326c7f92fa475ad65d293b67b2ae35290e21c90c1fdfd7dfc9f550707) as a normal control. Create issue379-orphan-pin.cad (SHA256 1029473bdd3687626779724bbeb7cf418ebde42db12be9318a559ab906425c9c) by changing exactly one line, `C_PIN ADD1-1 6.48676 ...` to `C_PIN QA_UNKNOWN_PART-1 6.48676 ...`, leaving all other bytes unchanged. The target is a derived malformed input.

- Steps to Reproduce:

1. Open the unchanged public CAD with the pinned binary and confirm its board window appears.
2. Launch the same binary with -i issue379-orphan-pin.cad and record the process status, window list and stderr within seven seconds.

- Expected Behavior:

The program should skip the orphan pin or show a handled input error and remain available; one unknown part reference should not terminate the process.

- Basis for Expected Behavior:

PR #379 describes and repairs this precise lookup by skipping pins of unknown parts. The unchanged same-board control opens under the same runtime, isolating the one-line input difference.

- Actual Behavior:

In the observed run, the target process terminated with exit code 134 before creating a board window. Its stderr ended `terminate called after throwing an instance of 'std::out_of_range'` and `what(): _Map_base::at`. The unchanged CAD had opened with 767 parts and 1530 pins in the same fixed-build desktop.

- Affected Workflow and User Impact:

A CAD file with an orphan component pin cannot be inspected because the application exits instead of handling that record.

- Reproducibility:
  Consistently reproducible

### BUG-005: GenCAD NUL byte in version line rejects an otherwise loadable board

- Environment and Preconditions:

OpenBoardView 9.95.2 at pinned commit 3bb464e879da454d12385f6bcb09f13787e9e39f on Ubuntu 22.04.3/Xorg. Start from issue376-original.cad SHA256 b95470a2a3dbeaa9d29f9a2376c53c160f63ab31bd2b3ea1b5eb017d229af9ae, a public Dell GenCAD 1.4 board. The target issue376-nul.cad SHA256 a866f65e80d2ad689a88fce440155c86581424413b7067bbcc3d52709ba5cb4d is a derived one-change input.

- Steps to Reproduce:

1. Open the unchanged issue376-original.cad with the pinned desktop binary; confirm the titled board window and 18,257 pins.
2. Insert one NUL byte immediately after `GENCAD 1.4` and before CRLF in the otherwise unchanged control file.
3. Open issue376-nul.cad with the same binary and inspect the file-open dialog and board panel after eight seconds.

- Expected Behavior:

A NUL byte from a text exporter should be ignored so the board remains inspectable.

- Basis for Expected Behavior:

PR #376 identifies NUL bytes in otherwise valid GenCAD text as an exporter behavior and changes the parser to strip them before mpc parsing. The same file without that single byte opens.

- Actual Behavior:

In the observed run, The GUI displayed `Error opening file` with parser error at line 2:11 and `No board currently loaded`; it did not load the 18,257-pin board. The application process remained alive; this is a file-open failure, not a crash.

- Affected Workflow and User Impact:

A GenCAD export containing this stray byte cannot be inspected.

- Reproducibility:
  Consistently reproducible

### BUG-006: GenCAD board without $ENDBOARD is rejected

- Environment and Preconditions:

OpenBoardView 9.95.2 at pinned commit 3bb464e879da454d12385f6bcb09f13787e9e39f on Ubuntu 22.04.3/Xorg. Start from issue376-original.cad SHA256 b95470a2a3dbeaa9d29f9a2376c53c160f63ab31bd2b3ea1b5eb017d229af9ae, a public Dell GenCAD 1.4 board. The target issue376-no-endboard.cad SHA256 a854aff89132da27ecc2c492a26e0e6d1fa9e0c9f012c763883451beff3163fe is a derived one-change input.

- Steps to Reproduce:

1. Open the unchanged issue376-original.cad with the pinned desktop binary; confirm the titled board window and 18,257 pins.
2. Remove only the `$ENDBOARD` token, retaining the rest of the control file byte for byte.
3. Open issue376-no-endboard.cad with the same binary and inspect the file-open dialog and board panel after eight seconds.

- Expected Behavior:

The board should load despite an absent optional end marker.

- Basis for Expected Behavior:

PR #376 separately changes the `$BOARD` grammar to accept an optional `$ENDBOARD`; the unchanged file opens with 18,257 pins.

- Actual Behavior:

In the observed run, The GUI displayed `Error opening file`, reported the `$SHAPES` section was not parsed properly and left `No board currently loaded`. The application process remained alive; this is a file-open failure, not a crash.

- Affected Workflow and User Impact:

A board export missing this end marker cannot be inspected.

- Reproducibility:
  Consistently reproducible

### BUG-007: Fieldless ASC pins stretch the JM21 and JM22 connector enclosures

- Environment and Preconditions:

OpenBoardView 9.95.2 at pinned commit 3bb464e879da454d12385f6bcb09f13787e9e39f on Ubuntu 22.04.3/Xorg. Use the exact five-file issue #289 ASC set in one directory; PINS.ASC SHA256 58bf1742e8865a833b40e1fc5919bf29c16ab67d6c71af6262e26680414347fd has 16 JM21/JM22 pin rows with ID and name but no location fields.

- Steps to Reproduce:

1. Keep FORMAT.ASC, NAILS.ASC, NETS.ASC, PARTS.ASC and PINS.ASC together with their saved hashes.
2. Open FORMAT.ASC with the pinned desktop binary and inspect the full-board view, the pin count and the red JM21/JM22 connector enclosures.
3. Compare pins 59-66 for JM21 and JM22 in PINS.ASC with adjacent pins 57, 58, 67 and 68, which have local nonzero positions.

- Expected Behavior:

Rows with no position should not create drawable pins or extend a connector's enclosure across the board.

- Basis for Expected Behavior:

A fieldless PINS.ASC row contains no board location, while adjacent JM21/JM22 rows do. Other visible component enclosures remain local. PR #377 independently identifies these exact 16 rows as erroneous phantom pins, but its later fix is source context rather than the runtime observation.

- Actual Behavior:

In the observed run, the inherited fixed-pin GUI showed Pins: 9000 and two long red JM21/JM22 enclosures running from their labels toward the upper-left board corner. The input contains 8984 positioned rows plus 16 fieldless rows. The screenshot does not expose individual pin coordinates or probe values.

- Affected Workflow and User Impact:

The false connector geometry and inflated pin count can mislead placement and pin inspection on an otherwise open board.

- Reproducibility:
  Consistently reproducible

### BUG-008: Resized information panel reopens wider at 150 DPI

- Environment and Preconditions:

OpenBoardView 9.95.2 at pinned commit 3bb464e879da454d12385f6bcb09f13787e9e39f on Ubuntu 22.04.3/Xorg at 1920x1080. Use the saved issue67a.brd input and an isolated obv.conf with windowX=1200, windowY=700, dpi=150, showInfoPanel=true and infoPanelWidth=200. The original fixed-pin GUI observation occurred on 2026-11-21T05:39Z.

- Steps to Reproduce:

1. Open issue67a.brd in a 1200x700 fixed-pin GUI window with the isolated configuration; note the information-panel left edge at desktop x=1260.
2. Drag the visible information-panel divider rightward within its active hot zone until its left edge reaches about x=1330; observe the saved infoPanelWidth=230 and do not use Preferences Save.
3. Exit normally with Ctrl+Q and reopen the same board in a fresh fixed-pin process using the saved configuration. Compare with the dpi=100 resize/reopen control.

- Expected Behavior:

After a valid drag, reopening the same board with the saved configuration should preserve approximately the adjusted panel width instead of applying DPI scaling a second time.

- Basis for Expected Behavior:

The dpi=100 same-workflow control reopens at its adjusted boundary with saved width 228. The post-pin repair commit 233570f changes this exact panel-drag write from the scaled surface width to config.infoPanelWidth; the UI's resizable divider and persistence workflow independently support retaining the user's chosen width.

- Actual Behavior:

On the real fixed-pin GUI, the left edge moved from desktop x=1260 to x=1330 during the drag. The app saved infoPanelWidth=230. After normal exit and fresh-process reopen with that same configuration and board, the edge was at x=1215, wider than both the initial and adjusted panel; the board remained visible but had less horizontal space. The dpi=100 control retained its adjusted edge.

- Affected Workflow and User Impact:

A high-DPI user who resizes the information panel loses the chosen layout on restart and gets a wider panel that reduces board inspection space.

- Reproducibility:
  Consistently reproducible
