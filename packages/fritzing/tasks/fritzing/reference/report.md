# Bug QA Report

## Basic Information

- Software Under Test: Fritzing
- Software Version: Pinned commit 30fb247092eff5f8eff17ccf4d7dd354652cccdb
- Shared Test Environment: Ubuntu 22.04.3 LTS, x86_64, GNOME/Xorg or isolated Xvfb, Qt 6.8.3.

## Bug List

### BUG-001: Pasted curved apostrophe leaves PICAXE trailing text outside comment highlighting

- Environment and Preconditions: Fritzing Code view was set to PICAXE/PICAXE-08M. A synthetic UTF-8 line used U+2018 (the Windows-1252 0x91 curved apostrophe); the original PDF bytes and conversion path were unavailable.

- Steps to Reproduce:
  1. Enter `let b0 = 1 ' hello` in the PICAXE editor and observe the trailing text.
  2. Select the line and paste the UTF-8 fixture `let b0 = 1 ‘ hello` through the desktop clipboard.
  3. Inspect the trailing `hello` text in the same editor.

- Expected Behavior: Per the accepted issue's explicit expectation, text following the curved apostrophe is treated as a comment, as it is after the straight apostrophe control.

- Basis for Expected Behavior: GitHub fritzing-app issue #1173 says both Windows-1252 0x91 and straight 0x27 should introduce PICAXE comments; its July 2010 follow-up says file-load conversion does not fix pasted text. The 0x91 input boundary here was represented by UTF-8 U+2018 in the Code editor; the same editor's straight apostrophe control colored the following text as a comment.

- Actual Behavior: With the straight apostrophe, `hello` appeared in muted comment color. With the pasted U+2018 line, `hello` remained white code text, so the editor did not highlight it as a comment.

- Affected Workflow and User Impact: Pasted source using this curved quote can appear to contain active code where the accepted workflow expects a comment.

- Reproducibility: Consistently reproducible

### BUG-002: Double-row female header remains a single row in Breadboard view

- Environment and Preconditions: In the pinned Fritzing build, an eight-pin Generic Female Header (J1) was placed in an editable sketch. Its Row setting initially read single; the same part was inspected in PCB and Breadboard views.

- Steps to Reproduce:
  1. Place a Generic Female Header and set Pins to 8.
  2. In PCB view set Row from single to double, and observe the footprint.
  3. Switch to Breadboard view without changing J1 or Row, and inspect its drawing and the Row value.

- Expected Behavior: The same eight-pin connector set to double row should show two rows of four contacts in both PCB and Breadboard views.

- Basis for Expected Behavior: The J1 inspector explicitly offers Row=single and Row=double for the same part; PCB view reflects the selected double row. GitHub fritzing-app issue #3085, comment dated 2015-10-30, reports the same cross-view mismatch. The cross-view representation of one selected part should agree on its contact arrangement.

- Actual Behavior: Before the change, PCB showed eight pads in one row. After Row=double, PCB showed two rows of four pads, while Breadboard still showed eight contacts in one row and its inspector said double.

- Affected Workflow and User Impact: The Breadboard drawing misrepresents the connector's selected contact arrangement and can mislead placement and wiring planning. No fabricated physical board was examined.

- Reproducibility: Consistently reproducible

### BUG-003: Keypad digit insertion selects the rest of a resistor value and loses the edit

- Environment and Preconditions: On the pinned Ubuntu/Xorg Fritzing desktop, select a resistor whose resistance inspector reads 100 ohms. Use a numeric keypad to edit the property in place.

- Steps to Reproduce:
  1. Click the resistor's resistance value and place the caret after the first digit of 100 ohms.
  2. Press keypad 0 once and inspect the field selection.
  3. Press Tab to commit and inspect the displayed resistance.

- Expected Behavior: The inserted zero should produce 1000 ohms without selecting or replacing the text to the right of the caret.

- Basis for Expected Behavior: GitHub fritzing-app issue #4173 specifies this caret and keypad sequence and explicitly expects the digit to be added without selecting trailing characters. The inspector is an editable resistance property; a separate same-build whole-field edit was saved in the native sketch.

- Actual Behavior: After KP_0, the suffix after the leading 1 was selected. After Tab, the inspector again displayed 100 ohms rather than 1000 ohms.

- Affected Workflow and User Impact: In-place single-digit correction of resistance fails in this sequence, forcing users to replace the value by another editing route. No saved-circuit change from this failed edit was claimed.

- Reproducibility: Consistently reproducible

- Additional Observation:
  A capacitor Inspector edit also selected the suffix. This observation concerns field selection; the demonstrated committed value loss is the resistor case described above.

### BUG-004: Rotated and flipped net label is mirrored in Schematic SVG export

- Environment and Preconditions: In the pinned Fritzing build on Ubuntu/Xorg, a new Schematic sketch contains two default net labels. One remains unchanged as a control; the other is selected for the transform sequence.

- Steps to Reproduce:
  1. Add two net labels in Schematic view and leave one unmodified.
  2. Select the other net label, use Part > Rotate > Rotate 180 degrees, then Part > Flip Horizontally.
  3. Confirm the transformed label's text is upright in the Fritzing canvas, and export the Schematic as SVG through File > Export > as Image > SVG.
  4. Open the exported SVG in a browser and compare both labels with the canvas.

- Expected Behavior: The exported SVG should preserve the canvas appearance: both label texts should be upright and readable, including the rotated and flipped label.

- Basis for Expected Behavior: GitHub fritzing-app issue #3640 specifies this exact transform and SVG export sequence and states that the exported image should match Schematic view. The unchanged label in the same sketch and SVG supplies a same-build export control.

- Actual Behavior: In Fritzing the transformed label reads `net label` left to right. In the SVG opened by Firefox it appears horizontally mirrored, while the unchanged label in the same exported SVG reads normally. The SVG stores the transformed label text under nested mirror transforms.

- Affected Workflow and User Impact: Exported schematics can contain unreadable reversed net names even when the editable canvas appears correct, so the exported drawing cannot be trusted for review or sharing.

- Reproducibility: Consistently reproducible

### BUG-005: PCB X coordinate edit is reflected around the original position in View from Below

- Environment and Preconditions: On the pinned Fritzing build on Ubuntu/Xorg, a Core resistor R1 is selected in PCB view with Align to Grid off. The original native sketch stores x=283.465 SVG px (3.149611 in), displayed as 3.150 in.

- Steps to Reproduce:
  1. Open the original sketch in PCB View from Above, enter 3.000 in in R1's X location field, commit, and save a control FZZ.
  2. Reopen the same original sketch, select the same R1, and switch PCB to View from Below.
  3. Enter the same 3.000 in in R1's X location field, commit, and save a target FZZ.
  4. Compare the committed Inspector values and the resistor's stored PCB x coordinates in both native FZZ files.

- Expected Behavior: The X location field sets the resistor's model coordinate to 3.000 in in either PCB view; both saved sketches should store x=270 SVG px at 90 px/in.

- Basis for Expected Behavior: GitHub fritzing-app issue #4299 and its complete one-comment discussion explicitly expect an entered X coordinate to remain the same model coordinate when editing from below. The same original sketch, part, field, and input from above provide a direct control. The source's numerical example uses millimeters; this check uses the equivalent inch-mode operation.

- Actual Behavior: View from Above displayed 3.000 in and saved x=270 SVG px. View from Below instead displayed 3.299 in and saved x=296.93 SVG px (3.29922 in). That is approximately 2 times the original 3.149611 in minus the entered 3.000 in.

- Affected Workflow and User Impact: A user entering a precise PCB X coordinate while inspecting the underside places the part at a different model coordinate, requiring correction or switching views.

- Reproducibility: Consistently reproducible

### BUG-006: 3 mm Red LED PCB footprint puts square anode pad opposite cathode-side silk flat

- Environment and Preconditions: In the pinned Fritzing build on Ubuntu/Xorg, place a generic Red (633nm) LED in a new sketch. Select the same LED and set its package to 5 mm [THT], then to 3 mm [THT]. View the PCB from above. The installed core parts are the ones bundled with this selected runtime.

- Steps to Reproduce:
  1. Place a generic Red LED and select package 5 mm [THT] in its Inspector. Open PCB View from Above and hover the square and round pads to read their polarity labels.
  2. Change that LED's package to 3 mm [THT], keeping the color and PCB unchanged.
  3. In PCB view compare the silkscreen flat, square pad, and round pad; hover both pads to read their polarity labels.
  4. Save the 3 mm sketch and compare its part module with the installed LED-generic-3mm.fzp and 3mm_LED.svg assets.

- Expected Behavior: The silkscreen flat marks the cathode, as the original issue's maintainer comment explains. A square pad used for polarity identification should agree with that cathode-side flat. In the same build the 5 mm footprint has a square cathode pad beside the flat.

- Basis for Expected Behavior: GitHub fritzing-app issue #4295 reports that the through-hole Red LED square pad and silkscreen do not match; its complete first comment confirms that the flat marks cathode and that a square anode pad is the problem. The installed 5 mm variant is a same-app normal control, while FZP connector names independently identify both pins.

- Actual Behavior: For 3 mm [THT], the flat is at the top beside the round pad, whose GUI tooltip says cathode. The lower square pad's tooltip says anode. Its FZP maps connector0 to cathode and connector1 to anode; its PCB SVG draws the square at connector1 and the flat at the opposite side. For 5 mm [THT], the square pad and flat are both on the cathode side and the round pad is anode.

- Affected Workflow and User Impact: The 3 mm footprint gives conflicting physical polarity cues. A user relying on the common square-pad cue can orient or wire the LED opposite to the silk flat and connector labels. No manufactured board was examined.

- Reproducibility: Consistently reproducible

### BUG-007: DRC names only Wire13 for an overlap in the reporter's U1 sketch

- Environment and Preconditions: On the pinned Ubuntu/Xorg Fritzing build, open issue #3665's original `drc max7219-report-r2.fz` attachment. In PCB view it contains U1 MAX7219, R1, and diagonal Wire13 from R1 to the U1 area.

- Steps to Reproduce:
  1. Open the original r2 FZ, switch to PCB view, and run Routing > Design Rules Check (DRC).
  2. Read the complete results list, click its finding, and compare the selected name and highlighted geometry with U1 and Wire13 on the board.
  3. For a control, delete Wire13 while retaining U1 and R1, rerun DRC, and save this modified sketch separately.

- Expected Behavior: A DRC finding for the wire/U1 overlap should identify both involved objects, including U1, as issue #3665 explicitly requires.

- Basis for Expected Behavior: Issue #3665 identifies the `r2` attachment as the case where only the wire is named and says both colliding objects should be reported. An issue comment confirms the problem on Fritzing 0.9.10 Windows. Removing Wire13 from the same source fixture eliminates this DRC finding on the pinned build.

- Actual Behavior: DRC displayed exactly one finding, `Part Wire 'Wire13' is overlapping (top layer)`. Clicking it selected Wire13 and highlighted the diagonal trace, without naming U1. After deleting Wire13, the same board reported no connectors or traces overlapping or too close together; the saved control retains U1 and R1.

- Affected Workflow and User Impact: The result omits the involved U1 name, making the reported clearance problem harder to locate and correct. This report does not cover the other naming variants in issue #3665 or a manufactured PCB.

- Reproducibility: Consistently reproducible

### BUG-008: Gerber aperture includes invisible stroke width on rectangular PCB pads

- Environment and Preconditions: Pinned Fritzing commit 30fb247092eff5f8eff17ccf4d7dd354652cccdb on Ubuntu 22.04/Xorg. Import the issue #4019 original RFM95W FZPZ, place it on a fresh rectangular PCB and save the native FZZ. Its 16 PCB connector rectangles have stroke="none" and nonzero stroke-width. A paired control FZZ keeps the sketch/FZP and substitutes only the reporter corrected PCB SVG, where those widths are zero.

- Steps to Reproduce:
  1. Open original.fzpz.zip in the pinned GUI, place its part on a new PCB and save issue4019-original.fzz. Inspect the 16 rectangular connector pads in its embedded PCB SVG.
  2. Make issue4019-control.fzz by substituting the PCB SVG from corrected.fzpz.zip; confirm the FZP and all other matching sketch members are unchanged.
  3. In separate clean HOME/XDG directories, run the same fixed Fritzing binary with -f /opt/swe-gui/app/share/fritzing -pp /opt/swe-gui/app/share/fritzing/parts -g on each FZZ folder. Compare the exported copperTop.gtl aperture declaration and 16 pad flashes.

- Expected Behavior: A rectangular pad with stroke="none" exports at its specified width and height; an invisible stroke-width must not enlarge its Gerber aperture.

- Basis for Expected Behavior: Issue #4019 explicitly states this expected behavior and supplies original/corrected FZPZ attachments. Their FZP member is byte-identical. SVG stroke="none" means the stroke is not painted, and the paired PCB SVGs retain the same connector rectangle dimensions.

- Actual Behavior: The original fixed-build top copper Gerber defines %ADD10R,0.129025X0.066339*%; the paired corrected-SVG control defines %ADD10R,0.117804X0.055118*%. Each file has 16 D03 pad flashes. The original pad aperture is 0.011221 inch (about 0.285 mm) wider and taller. Fixed SVG2gerber source adds stroke-width to rectangle width/height without checking stroke="none".

- Affected Workflow and User Impact: The top copper pad output is about 0.285 mm larger in each dimension than the no-stroke geometry, reducing clearance in fabrication data. No manufactured board was inspected.

- Reproducibility: Consistently reproducible

### BUG-009: Via fully inside an SMD pad removes that pad from top solder paste Gerber

- Environment and Preconditions: Pinned Fritzing commit 30fb247092eff5f8eff17ccf4d7dd354652cccdb on Ubuntu 22.04/Xorg. Use the original 16-pad RFM95W part from issue #4019 in a GUI-saved PCB sketch. A standard 0.4 mm hole/0.3 mm ring via sits entirely inside its upper-left SMD pad; the paired control shifts the same via down until its ring partly protrudes.

- Steps to Reproduce:
  1. Open issue4304-covered.fzz and issue4304-exposed.fzz. Confirm the embedded RFM95W part and board are identical, the via size is unchanged, and only the via position differs by 2.5 FZ canvas units.
  2. Run the fixed Fritzing binary with -f /opt/swe-gui/app/share/fritzing -pp /opt/swe-gui/app/share/fritzing/parts -g on each FZZ in separate clean HOME/XDG directories.
  3. Compare the top paste-mask GTP D03 pad coordinates and the drill files. The covered target should retain all 16 SMD pad apertures, just as the partly exposed control does.

- Expected Behavior: All 16 SMD pads remain in the solder paste mask regardless of whether a via ring is completely within one pad.

- Basis for Expected Behavior: The full issue #4304 body specifies this exact covered-versus-partly-exposed case; its sole maintainer comment calls the output inconsistent. The board and pad geometry are unchanged between the two FZZ files. The fixed source's paste-mask code is intended to strip via copper leaves, not the larger overlying SMD pad.

- Actual Behavior: The covered target's top paste-mask Gerber contains 15 D03 flashes; X916613Y1814637D03* for the upper-left pad is missing. The partly exposed control contains all 16, including that flash. Both drill files contain one via hit. Fixed PCBSketchWidget::makePasteMask converts the overlapping pad leaf to an empty group when both center-containment conditions hold.

- Affected Workflow and User Impact: The exported stencil lacks paste on a pad that is present in the SMD part, risking an unsoldered pad at assembly. No physical stencil or assembled board was inspected.

- Reproducibility: Consistently reproducible

### BUG-010: Extra hole preset leaves only 0.024 mm between 100 mil header pad rings

- Environment and Preconditions: The pinned Fritzing GUI has an eight-pin Generic Female Header at 100 mil pitch. The same saved sketch and built-in Medium and Extra hole-size options are compared.

- Steps to Reproduce:
  1. Open the saved control FZZ in the pinned Fritzing GUI and select its PCB header.
  2. Change Hole Size from Medium to Extra (1.5 mm), save a new FZZ, and run Routing > Design Rules Check.
  3. Compare the PCB SVG generated by Fritzing for Medium and Extra with the retained XML measurement script.

- Expected Behavior: The bundled Extra option should preserve at least the build's 10 mil default copper keepout between adjacent pads, or DRC should warn about the spacing.

- Basis for Expected Behavior: The fixed build defines a 10 mil DRC default keepout. A bundled size preset and its DRC response should agree with that rule; the same header's Medium option gives 22 mil clearance.

- Actual Behavior: The GUI-saved Extra FZZ references the generated 1.5 mm hole, 0.508 mm ring part. Its SVG has 100 mil pitch and 99.0552 mil painted pad diameter, leaving only 0.9448 mil (0.02399792 mm) gap. DRC nevertheless says the sketch is ready for production with no connectors or traces too close together.

- Affected Workflow and User Impact: The built-in header option permits nearly touching pad rings while the GUI reports a production-ready board.

- Reproducibility: Consistently reproducible

### BUG-011: Custom part without PCB layerId is silently omitted from saved FZZ

- Environment and Preconditions: Pinned Fritzing commit 30fb247092eff5f8eff17ccf4d7dd354652cccdb on Ubuntu 22.04/Xorg. Use issue #4013's original DM860A Stepper Motor Driver FZPZ, whose pcbView/layers has no layerId. The control adds layerId="breadboard" and assigns a unique module ID to prevent imported-part cache reuse.

- Steps to Reproduce:
  1. Import issue4013-broken.fzpz.zip as a FZPZ, create a new sketch, and place its DM860A part in Breadboard view.
  2. Save As issue4013-broken-test.fzz; note that the GUI reports no save error. Inspect the FZZ ZIP entries and the .fz instance moduleIdRef.
  3. Import the corrected unique-ID control FZPZ, place it in another new sketch, Save As issue4013-control-test.fzz, and compare its ZIP entries.

- Expected Behavior: A sketch save containing a visible custom part should embed its FZP and required SVG files, or clearly reject the invalid part and warn that the sketch is not self-contained.

- Basis for Expected Behavior: Issue #4013 supplies this exact broken part and states that silent save followed by a missing-part open is wrong; both comments were read, including the maintainer's preference to reject invalid parts at load. The same fixed GUI embeds FZP/SVG for a control with the missing layerId supplied. The saved target .fz still references the omitted custom module.

- Actual Behavior: The broken part rendered and was placed as U1. Its save completed without warning, but the 1,011-byte FZZ contained only issue4013-broken-test.fz; that .fz references prefix0000_911c140c21fa07989d9ddccd6943645a_1.fzp, which is absent. The control 16,689-byte FZZ contained its .fz, custom FZP, and SVG entries.

- Affected Workflow and User Impact: The saved sketch is not portable: a machine without the imported part cannot resolve the referenced DM860A from this FZZ. A clean-profile missing-part dialog was not separately observed.

- Reproducibility: Consistently reproducible

### BUG-012: Opening a mirrored PCB records negative zoom and makes the first zoom click jump

- Environment and Preconditions: Selected Fritzing commit 30fb247092eff5f8eff17ccf4d7dd354652cccdb, using its runtime-bundle binary on Linux/Xvfb 1920x1080 with isolated HOME/XDG. Target is issue #4333's original Negative Zoom Bug.fzz; control is the same native XML with only pcbView viewFromBelow changed from 1 to 0. Both produce the same newer-file warning, which was acknowledged.

- Steps to Reproduce:
  1. Open issue4333-original.fzz in the selected binary, acknowledge the newer-file warning, and select PCB view. Note the fitted board size and bottom-right zoom percentage.
  2. Click the bottom-right plus zoom button once; record the zoom percentage and board extent.
  3. Open issue4333-view-above-control.fzz, acknowledge the same warning, select PCB, and repeat the same plus click. The native XML differs only in PCB viewFromBelow.

- Expected Behavior: The original and control should both start with a positive fitted zoom, and one plus click should zoom incrementally without losing the board from view.

- Basis for Expected Behavior: Issue #4333 provides this original FZZ and complete four-comment discussion. The fixed source loads viewFromBelow, mirrors the view, then incorrectly treats signed transform.m11() as zoom magnitude. The matched local control isolates this one flag; later PR #4341 corroborates but is not needed to establish the fixed-pin behavior.

- Actual Behavior: On the selected binary, the mirrored original opens in PCB view at -299% with a normally sized board. The first plus click jumps to 13%, shrinking the board to a small square. The unmirrored control opens at +299% with the same-sized board and moves to 400% on one plus click. Four screenshots show both before/after pairs.

- Affected Workflow and User Impact: A user opening a mirrored PCB loses the working board view on the first zoom action and must recover the view manually.

- Reproducibility: Consistently reproducible

### BUG-013: Sending a PCB to the back dims silkscreen labels, and bringing it forward leaves them dim

- Environment and Preconditions: Selected Fritzing commit 30fb247092eff5f8eff17ccf4d7dd354652cccdb, its runtime-bundle binary on Linux/Xvfb 1920x1080 with isolated HOME/XDG. Open issue #4255's original FZZ archive containing PCB1 and several Fritzing-generated silkscreen labels.

- Steps to Reproduce:
  1. Open issue4255-original.fzz.zip as a FZZ in the selected binary and switch to PCB view; capture the initial labels.
  2. Click the board background near its lower-left corner and confirm Inspector says PCB1. Right-click it and choose Raise and Lower > Send to Back; deselect and compare the same labels.
  3. Select PCB1 again, choose Raise and Lower > Bring to Front, deselect and compare the labels again without changing the sketch or viewport.

- Expected Behavior: A board stacking action should preserve readable Fritzing-generated silkscreen labels; reversing the action should restore the initial appearance.

- Basis for Expected Behavior: The issue describes this exact original board/action and states that its Fritzing-generated text loses contrast while part text does not. The only saved maintainer comment says the action is 'messing up layers' and that Undo can restore colors. A before/after/restore comparison in the same fixed binary supplies the direct behavior contract.

- Actual Behavior: In the selected binary the initial PCB shows high-contrast BAT1, S1 and RE1 text. After PCB1 Send to Back those labels turn faint; Bring to Front leaves them faint. In the same BAT1 screen crop, dark pixels (max RGB <90) change 107 -> 0 -> 0, while an unchanged part-outline crop stays at 85 -> 85 -> 85. Screenshots include Inspector confirmation of PCB1 and the exact menu selection.

- Affected Workflow and User Impact: Arranging a PCB can leave Fritzing-generated silkscreen labels hard to read, reducing the usefulness of the PCB view for visual inspection and part identification.

- Reproducibility: Consistently reproducible

### BUG-014: Moving a selected schematic group leaves a connected R3 branch visibly detached

- Environment and Preconditions: Selected Fritzing commit 30fb247092eff5f8eff17ccf4d7dd354652cccdb, its runtime-bundle binary on Linux/Xvfb 1920x1080 with isolated HOME/XDG. Open issue #4272's original test.fz, supplied as issue4272-original.zip; it contains R1, R2 and R3 with connected schematic wires.

- Steps to Reproduce:
  1. Open the reporter's native sketch and switch to Schematic view. Confirm the vertical branch from R3 meets the junction between R1 and R2.
  2. Marquee-select the upper row around R1/R2 and its crossing wires, including the top-left bend, as in the reporter's first image; leave R3 below the selection rectangle.
  3. Drag R1 with that selection approximately 80 screen pixels left and 59 pixels up, then deselect. Inspect the moved central junction and the upper end of the R3 branch.
  4. Save As a native FZZ in a writable directory, close it and reopen that FZZ in a clean profile; inspect the same schematic branch.

- Expected Behavior: The R3 branch remains visibly attached to its logically connected upper junction when the selected group moves, including after saving and reopening.

- Basis for Expected Behavior: The original sketch shows R3's vertical wire meeting the R1/R2 junction. Issue #4272 and its two comments specifically describe the upper junction moving while the R3 branch does not follow, although the connection is kept. A schematic should draw a connection at the point represented as connected in its saved native graph.

- Actual Behavior: On the selected binary the top junction moved from about screen (482,179) to (385,131), but the R3 branch still ended at about (482,179), leaving a visible gap. The gap remained after saving and reopening with a fresh HOME/XDG profile. Structured comparison of the original and saved FZZ found 13 instances and 72 connection tuples in each, with no connection tuple added or removed.

- Affected Workflow and User Impact: A schematic may look electrically open even though its saved connection graph still says connected, undermining visual checking and further wire edits.

- Reproducibility: Consistently reproducible

### BUG-015: Breadboard SVG export drops gradient definitions from an imported part

- Environment and Preconditions: Selected Fritzing commit 30fb247092eff5f8eff17ccf4d7dd354652cccdb, its runtime-bundle binary on Linux/Xvfb 1920x1080 with isolated HOME/XDG and test writable temporary storage. Use issue #4195's original Stromversorgung Breadboard FZPZ with 17 linear gradients in its breadboard SVG.

- Steps to Reproduce:
  1. Import the reporter's FZPZ, place the part in a new Breadboard sketch, and observe its component shading on the canvas.
  2. Save the native FZZ, then use File > Export > as Image > SVG from Breadboard view.
  3. Inspect and render the actual exported SVG, counting gradient fill references and definitions.
  4. For an explanatory control, add only the original part's 17 gradient definitions to a copy of the export and render it with the same renderer.

- Expected Behavior: The Breadboard SVG export should define the gradients that its fills reference, preserving the part's visible shading.

- Basis for Expected Behavior: Issue #4195 gives the original custom part and states that gradients render in Fritzing but disappear in SVG export. Its complete two-comment thread includes the maintainer's observation that restoring the original gradient definition to the export renders it. Same-build canvas and definition-only render control corroborate the visual contract.

- Actual Behavior: The selected GUI's exported Breadboard SVG retained 17 url(#SVGID_...) fill references but zero linearGradient definitions, while retaining 2646 ordinary solid-color fills. A copy with only the 17 original definitions restored changed 3297 pixels in the imported part region when both files were rendered at 585x327 by the same librsvg decoder; RGB difference bounds were x=190..282, y=0..188.

- Affected Workflow and User Impact: The exported Breadboard SVG loses shading and detail shown in the editor for this custom part, reducing fidelity when the sketch is shared or printed.

- Reproducibility: Consistently reproducible

### BUG-016: Large Stripboard stops showing open holes in its lower rows

- Environment and Preconditions: Selected commit 30fb247092eff5f8eff17ccf4d7dd354652cccdb and its runtime-bundle binary on Linux/Xvfb 1920x1080 with isolated HOME/XDG and writable test temporary storage. New Breadboard sketch with the built-in Stripboard.

- Steps to Reproduce:
  1. Remove the default Breadboard, place a built-in Stripboard and set its size to 78 columns by 39 rows in Inspector, accepting the performance warning.
  2. Inspect upper and lower rows in Breadboard view, then save the native FZZ.
  3. Resize the same Stripboard to 30 columns by 20 rows with vertical-strips layout unchanged; inspect all rows as the control and save a separate native FZZ.

- Expected Behavior: All connectors on the 78x39 Stripboard retain visible open centers, including the lower rows.

- Basis for Expected Behavior: Issue #4192 gives the exact 78x39 Ubuntu 22.04 steps and says all donut connectors should show holes. Its sole ordinary comment reports a large-board cutoff in an older version. The same selected-binary board at 30x20 displays open centers across all rows.

- Actual Behavior: At 78x39 upper rows show pale open centers but several lower rows show only board-colored centers and rings; this remains after removing the default Breadboard. At 30x20 every visible row has pale centers. The native target FZZ records size=78.39 and module 78.39Stripboard2ModuleID.

- Affected Workflow and User Impact: The Breadboard view makes usable locations on a large prototyping board look closed, misleading placement and visual checking.

- Reproducibility: Consistently reproducible

### BUG-017: Unconnected DC voltmeter probes lack the red Schematic connector cue

- Environment and Preconditions: Selected Fritzing commit 30fb247092eff5f8eff17ccf4d7dd354652cccdb, installed build, Linux/Xvfb 1920x1080, isolated HOME/XDG. New sketch with built-in Multimeter (DC Voltage), variant Voltmeter (DC), and a Core 220-ohm resistor; leave all their connectors unconnected.

- Steps to Reproduce:
  1. Search for multimeter, place the built-in Multimeter (DC Voltage), and switch to Schematic view.
  2. Search for resistor and place one ordinary 220-ohm resistor beside the voltmeter without wiring either part.
  3. Zoom Schematic to 500%, deselect both parts, and compare the three voltmeter probe ends with the resistor's two ends.

- Expected Behavior: The unconnected voltmeter probe ends receive the same visible red open-connector cue as the unconnected resistor ends.

- Basis for Expected Behavior: Open issue #4165 expressly asks for unconnected instrument connectors to be red, and its first original screenshot compares this exact Voltmeter (DC) with an ordinary red-ended resistor. In the pinned build the selected part's FZP has a display-only PCB partimage and no copper footprint; the issue's literal 'without PCB view' wording is imprecise for this installed variant. The same fixed GUI shows the ordinary resistor's red cue.

- Actual Behavior: In the same deselected 500% Schematic view the resistor's two unconnected ends are visibly red, while all three unconnected Voltmeter (DC) probe ends are gray. The native FZZ contains multimeter_v_dc_1 and the SMD_resistor_0805 control with no added connections.

- Affected Workflow and User Impact: A user wiring a measurement instrument receives no open-connector warning at its probes, which makes missed probe connections harder to notice in the schematic.

- Reproducibility: Consistently reproducible

### BUG-018: Invisible PCB copper blocker intercepts Schematic clicks on an overlapping varistor

- Environment and Preconditions: Pinned Fritzing commit 30fb247092eff5f8eff17ccf4d7dd354652cccdb, installed build, Linux/Xvfb 1920x1080 with isolated HOME/XDG. Open issue #4141's original Project_v2 FZZ, which contains copper-fill blockers and a varistor.

- Steps to Reproduce:
  1. Open the reporter's original FZZ, switch to Schematic view, click the varistor near the left edge, and confirm Inspector says varistor.
  2. Drag that varistor into the schematic area occupied by invisible copper blocker blkr1; save the native sketch.
  3. Click blank space to deselect, then left-click the varistor symbol in the overlap and inspect the selected object in Inspector.

- Expected Behavior: A PCB copper-fill blocker has no visible schematic representation and should not intercept a click on a visible schematic varistor.

- Basis for Expected Behavior: Issue #4141 supplies the original FZZ, describes selecting blkr1 when clicking in Schematic, and says the blocker prevents selecting a varistor moved into its area. The same pinned GUI selected the varistor at its original position before the move. The blocker belongs to copper1 in PCB and has a schematic geometry despite no visible schematic drawing.

- Actual Behavior: At the original position the click selected varistor. After moving it into the blocker's area, a left-click on the visible varistor symbol selected blkr1 instead; Inspector displayed copper fill blocker and 69.77 x 40.35 mm. The saved FZZ records the varistor's Schematic geometry changing from (-130.562,-181.907) to (-80.33,-53.1081), while blkr1 retains its Schematic copper1 geometry.

- Affected Workflow and User Impact: A hidden PCB-only object obstructs ordinary schematic part selection and movement in the overlapping region.

- Reproducibility: Consistently reproducible

### BUG-019: Thick copper traces intrude into drill holes in etchable PCB PDF

- Environment and Preconditions: The pinned Fritzing binary opens paired native PCB sketches whose eleven wire segments differ only in width: 8 mil control and 48 mil target.

- Steps to Reproduce:
  1. Open each native FZZ in the pinned GUI and select PCB view.
  2. Use File > Export > for Production > Etchable (PDF) for each sketch.
  3. Render the bottom-copper PDFs at the same scale and inspect the connected through-hole pads.

- Expected Behavior: Trace width should not alter the white drill-hole opening in a through-hole pad; the 8 mil export retains round openings.

- Basis for Expected Behavior: The target and control use identical pads and drill geometry. Etchable artwork must preserve the drill clearance independently of the connected trace width.

- Actual Behavior: The 48 mil PDF draws trace copper into the white drill openings, leaving small crescents or partial holes. The 8 mil PDF preserves complete white holes at the same pads.

- Affected Workflow and User Impact: The etchable copper PDF misrepresents drill openings for a thick-trace board. Gerber drill files and physical boards were not assessed.

- Reproducibility: Consistently reproducible

### BUG-020: Breadboard heater terminal and wires disappear when zoom changes from 300% to 290%

- Environment and Preconditions: The pinned Fritzing GUI opens the reporter's original heater FZZ and imported PTC air-heater FZPZ in Breadboard view.

- Steps to Reproduce:
  1. Open the reporter's sketch and import its accompanying part.
  2. Pan to the heater terminal and set zoom to 300%.
  3. Change zoom to 290% with the in-app slider while observing the same terminal.

- Expected Behavior: Changing zoom by ten percentage points should scale the terminal and wires without omitting them.

- Basis for Expected Behavior: The exact same native sketch and viewport show the red tab and both black wires at 300%; zoom is a view transform, not an edit to the circuit.

- Actual Behavior: At 290%, the red tab shrinks to a sliver and both black wires disappear, while the blue wires and terminal remain visible.

- Affected Workflow and User Impact: A user inspecting the Breadboard at nearby zoom levels can misread the heater connection as missing.

- Reproducibility: Consistently reproducible

### BUG-021: Gerber export omits both copper layers from a routed PCB with malformed embedded parts

- Environment and Preconditions: Pinned Fritzing commit 30fb247092eff5f8eff17ccf4d7dd354652cccdb, installed build, isolated Linux/Xvfb GUI. Use issue #4245's original reloj_meru.fzz and corrected reloj_meru-fixed.fzz archives.

- Steps to Reproduce:
  1. Open the original FZZ, select PCB view, and confirm routed copper is visible.
  2. Select File > Export > for Production > Extended Gerber and choose an empty output directory. Acknowledge the warnings and inspect the output files.
  3. Restart the same pinned binary with the corrected FZZ and repeat the export to another empty directory.

- Expected Behavior: Visible PCB copper should produce copper Gerber layers. If an embedded part or outline is invalid, export should make the failure clear before yielding an incomplete manufacturing set.

- Basis for Expected Behavior: The PCB canvas displays routed traces on both inputs; the corrected input exports both copper layers through the same GUI path and binary. Copper layers are required to represent those routed traces in a production Gerber set.

- Actual Behavior: The original triggers 'Copper0 layer export is empty (case 2)' and 'Copper1 layer export is empty (case 2)' and produces no bottom/top copper Gerber. The corrected FZZ produces fixed_copperBottom.gbl (3,985 bytes) and fixed_copperTop.gtl (3,836 bytes) without empty-copper warnings.

- Affected Workflow and User Impact: An apparently routed PCB can yield an unusable, incomplete manufacturing export when an embedded part or outline is malformed.

- Reproducibility: Consistently reproducible

### BUG-022: Imported multipart potentiometer has blank Parts bin and schematic Inspector previews

- Environment and Preconditions: Pinned Fritzing commit 30fb247092eff5f8eff17ccf4d7dd354652cccdb, installed build, isolated Linux/Xvfb GUI. Use issue #4073's original Stereo-POT-subparts.fzpz.zip.

- Steps to Reproduce:
  1. Remove the trailing .zip and import the FZPZ into a fresh Fritzing session.
  2. Select My Parts and place the imported potentiometer in Breadboard view.
  3. Select the placed part and switch to Schematic view; inspect the My Parts icon and the Inspector's three view previews.

- Expected Behavior: The imported part's Parts bin icon and Inspector previews should display its supplied artwork for each view.

- Basis for Expected Behavior: The same imported part renders on both the Breadboard and Schematic canvases, and its FZPZ contains nonempty SVG assets for those views. The three Inspector slots correspond to Breadboard, Schematic, and PCB artwork.

- Actual Behavior: The My Parts icon is a blank white square. The Inspector displays Breadboard and PCB thumbnails but its middle Schematic thumbnail is blank, even while the selected part's schematic symbol is visible on the canvas.

- Affected Workflow and User Impact: Missing previews make the imported part difficult to identify in the bin and hide its schematic appearance during inspection. Its canvas rendering and electrical operation were not assessed beyond the visible artwork.

- Reproducibility: Consistently reproducible

### BUG-023: Changing Generic IC package from DIP to SO silently changes a 14-pin part to 16 pins

- Environment and Preconditions: Pinned Fritzing commit 30fb247092eff5f8eff17ccf4d7dd354652cccdb, installed build, isolated Linux/Xvfb GUI. Use a fresh sketch and the built-in Generic IC part.

- Steps to Reproduce:
  1. Place a Generic IC in Breadboard view and select it.
  2. In Inspector, choose DIP (Dual Inline) [THT] and set pins to 14; confirm the DIP part has 14 pins.
  3. Change only the package property to SO; inspect the selected variant and its available alternatives.

- Expected Behavior: Changing to a package with an available 14-pin variant should keep the configured 14-pin count unless the user changes that count.

- Basis for Expected Behavior: The SO variant menu in the same GUI contains SO-14, and selecting it restores the intended 14-pin package. Pin count is an electrical property of the chosen IC, independent of switching its physical package when a matching pin count exists.

- Actual Behavior: The DIP part has 14 pins before the package change. Selecting SO automatically chooses SO-16, giving the part 16 pins even though SO-14 is available in the menu.

- Affected Workflow and User Impact: A package change can silently alter the IC pinout and require manual correction before the board is routed or manufactured. This run did not test wire breakage or custom pin-label retention.

- Reproducibility: Consistently reproducible

### BUG-024: DRC declares an unrouted PCB ready for production

- Environment and Preconditions: Pinned Fritzing commit 30fb247092eff5f8eff17ccf4d7dd354652cccdb, installed build, isolated Linux/Xvfb GUI. Use the native unrouted.fzz fixture or create a fresh sketch with two 220-ohm resistors joined by one Schematic wire.

- Steps to Reproduce:
  1. In Schematic, place two Core resistors and draw a wire from R1's right connector to R2's left connector.
  2. Switch to PCB without routing the resulting ratsnest; confirm the status says 0 of 1 nets routed.
  3. Choose Routing > Design Rules Check (DRC) and read the result dialog.

- Expected Behavior: A production-readiness result should flag the unrouted net, or clearly restrict its success statement to spacing alone.

- Basis for Expected Behavior: The same GUI displays a visible ratsnest and explicitly says '0 of 1 nets routed - 1 connector(s) still to be routed'. A board with that connection absent cannot implement the schematic circuit.

- Actual Behavior: Despite the unrouted net, DRC says 'Your sketch is ready for production: there are no connectors or traces that overlap or are too close together.' The PCB has no copper trace between R1 and R2.

- Affected Workflow and User Impact: A user relying on the DRC success dialog may submit an electrically incomplete board for fabrication.

- Reproducibility: Consistently reproducible

### BUG-025: French Part Editor warning loses the visible help-link text

- Environment and Preconditions: Pinned Fritzing installed build from commit 30fb247092eff5f8eff17ccf4d7dd354652cccdb, isolated Linux/Xvfb GUI. The original bundle's fixed French TS was compiled with its bundled Qt 6.8.3 lrelease into fritzing_fr.qm and loaded under LANG=fr_FR.UTF-8. Use the no-copper SVG fixture.

- Steps to Reproduce:
  1. In the French GUI, place a Core resistor and choose Part > Edit (new parts editor).
  2. Select the Part Editor PCB tab, choose File > Load image for this view, and import issue4200-no-copper.svg.
  3. Compare the resulting warning with the same import in an English session of the same binary; also import issue4200-copper0-control.svg in the French editor.

- Expected Behavior: The French warning should expose a visible, clickable tutorial link for correcting the invalid PCB graphic, matching the English warning.

- Basis for Expected Behavior: The English popup on the exact same SVG and executable shows blue underlined 'this explanation'. The fixed French TS carries the same href but translates its anchor with no text; a help link must have visible text to be usable.

- Actual Behavior: The French popup says 'Consultez cette explication : .' with no visible link text after the colon. The English popup displays 'this explanation' as a blue underlined link. The copper0 control imports without this warning.

- Affected Workflow and User Impact: French users who encounter the missing-copper-layer warning cannot use its promised in-dialog tutorial link to correct the part artwork.

- Reproducibility: Consistently reproducible

### BUG-026: Isolated via appears in J7 pin2's highlighted PCB net

- Environment and Preconditions: Pinned Fritzing commit 30fb247092eff5f8eff17ccf4d7dd354652cccdb, installed build, isolated Linux/Xvfb GUI. Open the reporter's original Untitled Sketch 2.fzz and switch to PCB view.

- Steps to Reproduce:
  1. Open the original attached FZZ and switch to PCB view.
  2. Locate J7, the two-pin screw terminal at the lower right of the board, and press and hold its right connector (pin2).
  3. While holding the connector, compare the highlighted route with the isolated via immediately above and to the right of J7, near the right-hand vertical traces.

- Expected Behavior: Holding J7 pin2 should highlight its routed net without including a spatially isolated via that has no visible copper path to that net.

- Basis for Expected Behavior: The application's own connector tooltip says a held connector highlights all its connections. In the reporter's source screenshot the isolated via is circled beside the highlighted J7 route; the fixed-build baseline view shows it as a separate small dot, without a visible trace to the route.

- Actual Behavior: With J7 pin2 held, its route highlights yellow and the spatially isolated via near x744,y406 also turns yellow. Before the held press the same via is an ordinary green dot. The visual net-membership anomaly matches the reporter's marked location.

- Affected Workflow and User Impact: PCB net inspection can falsely imply that an isolated via belongs to a routed signal. A user may trust this highlighted connectivity when editing or validating a board. This test does not identify when the underlying routing state became inconsistent.

- Reproducibility: Consistently reproducible
