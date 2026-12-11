# Bug QA Report

## Basic Information

- Software Under Test: LibreCAD
- Software Version: LibreCAD 2.2.2.6-alpha, pinned commit 6d898caa77547ea03f49af5e0f5dced0811280bd
- Shared Test Environment: Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic x86_64, GNOME/Xorg :0 at 1920x1080, en_US.UTF-8 command locale and bundled Qt 6.7.2 (system Qt 5.15.3). Guest system timezone Asia/Hong_Kong (+08:00); commands run with TZ=UTC.

## Bug List

### BUG-001: Print opens PDF export instead of the available printer dialog

- Environment and Preconditions: Pinned LibreCAD 2.2.2.6-alpha had layer-check.dxf open on Ubuntu/Xorg. CUPS was active and the PDF virtual printer accepted requests after cups-pdf was installed as a diagnostic printer target.

- Steps to Reproduce: 1. Open layer-check.dxf with the CUPS PDF printer available. 2. Press Ctrl+P to enter print preview, then open File > Print and select Print. 3. Check whether the resulting dialog offers the available printer or opens an Export to PDF save dialog defaulting to layer-check.pdf.

- Expected Behavior: With an available CUPS printer target, LibreCAD's Print action should present a printer selection dialog for printer output.

- Basis for Expected Behavior: LibreCAD exposes a separate File > Print command, and the configured CUPS PDF printer accepted requests during the check.

- Actual Behavior: Ctrl+P first entered print preview. Selecting File > Print there opened an 'Export to PDF' file-save dialog, defaulting to layer-check.pdf, without offering the available CUPS PDF printer. Control: The preview rendered the drawing and CUPS reported 'PDF accepting requests'; the File menu visibly exposed a distinct Print command and the resulting dialog was the Export to PDF save dialog.

- Affected Workflow and User Impact: The observed Print route offers PDF export but no direct selection of the configured printer. Physical printer output was not attempted.

- Reproducibility: Consistently reproducible

### BUG-002: A second Ctrl-held Move / Copy placement creates no copy

- Environment and Preconditions: Pinned LibreCAD with a disposable DXF containing one circle; circle selected and Tools > Modify > Move / Copy reached its reference-point prompt.

- Steps to Reproduce: 1. Open the disposable DXF with one circle, select the circle, and choose Tools > Modify > Move / Copy. 2. Click the circle center as the reference point. Hold Ctrl and click the empty destinations (480,430) and (1120,430) in sequence. 3. Save the drawing and check the visible copies and the number of CIRCLE entities in the saved DXF.

- Expected Behavior: The accepted Ctrl-copy behavior places one copy at each destination while keeping Move / Copy active.

- Basis for Expected Behavior: The accepted issue specifies successive Ctrl-held placements in Move / Copy; the first destination demonstrates that copy mode and the reference point worked.

- Actual Behavior: Only the first destination produced a copy. The second click did not create another circle; saved DXF has two CIRCLE entities total, including the original. Control: The first Ctrl-click created a visible circle at the first destination while the original remained, establishing a working selection, reference point and copy action.

- Affected Workflow and User Impact: Repeated Ctrl placement cannot place a second copy without restarting the tool in this observed sequence.

- Reproducibility: Consistently reproducible

### BUG-003: Info Cursor color buttons change the absolute coordinate color

- Environment and Preconditions: Application Preferences > Info Cursor was open with absolute coordinate Yellow and snap info Cyan.

- Steps to Reproduce: 1. Open Application Preferences > Info Cursor with absolute coordinate set to Yellow and snap info set to Cyan. 2. Use the snap-info color button to choose dark red, then check both the snap and absolute-coordinate swatches. 3. Use the absolute-coordinate button to choose another swatch and check those fields again. In separate dialogs, choose red with the active-command prompt button and blue with the relative-distance button; after each choice, check the labeled field and absolute-coordinate swatch.

- Expected Behavior: Each button changes its adjacent field; the claimed failure changes absolute-coordinate color instead.

- Basis for Expected Behavior: The Info Cursor preferences label separate swatches for absolute coordinates, snap information, active-command prompt and relative distance.

- Actual Behavior: Snap stayed Cyan as absolute changed from Yellow to #aa0000; prompt stayed Gray as absolute changed from #00aa00 to #ff0000; relative stayed Orange as absolute changed from #ff0000 to #0055ff. Control: The separate absolute-coordinate color button was then used with another swatch; absolute-coordinate color changed to #00aa00 while snap-info stayed Cyan.

- Affected Workflow and User Impact: The three adjacent color buttons do not configure their labeled Info Cursor fields in this observed preference state.

- Reproducibility: Consistently reproducible

### BUG-004: Snake command input emits unrelated missing-command errors

- Environment and Preconditions: In a disposable drawing, activated Line > Snake from the GUI, clicked its first point at (500,500), and observed the Snake point prompt with the Command Line dock visible.

- Steps to Reproduce: 1. In a disposable drawing, choose Line > Snake, click the first point at (500,500), and leave the Command Line dock visible. 2. Enter x in the Command Line and check the Snake prompt and command history. 3. While the same Snake session remains active, enter z and check the command history for the response to z and any additional errors.

- Expected Behavior: The command history should report the actual entered command or Snake mode transition and should not report an unrelated missing 'pl' command.

- Basis for Expected Behavior: The entered commands were x and z; the GUI recognized x as a Snake distance command and identified z by name, so an unrelated pl error is not the requested feedback.

- Actual Behavior: After x, Snake changed to its X-distance prompt but the history also printed 'Command not found: pl' twice. After z, the history printed 'Unknown command: z' and additional 'Command not found: pl' lines. Control: The GUI Snake action launched normally, x reached its recognized X-distance prompt, and the z input was correctly identified by name in 'Unknown command: z'; these confirm the command path received the entered keys.

- Affected Workflow and User Impact: The Command Line reports unrelated missing-command errors during a Snake drawing session, obscuring the actual command feedback. No geometry corruption or crash was observed in this check.

- Reproducibility: Consistently reproducible

### BUG-005: Horizontal scrollbar thumb stays fixed while the drawing pans

- Environment and Preconditions: Pinned LibreCAD had second-drawing.dxf open with a visible horizontal scrollbar thumb and the drawing border in view.

- Steps to Reproduce: 1. Open second-drawing.dxf with the drawing border and horizontal scrollbar thumb visible. 2. Press and hold the left mouse button on the thumb at (450,1028), drag 40 screen pixels right to (490,1028), and release. 3. Compare the drawing border's position and the thumb's position before the drag, while held, and after release.

- Expected Behavior: The HSB thumb should move graphically with the drag so its position indicates the changed horizontal viewport.

- Basis for Expected Behavior: A scrollbar thumb represents the viewport position. The canvas moved during the drag, so the thumb should reflect that movement.

- Actual Behavior: The drawing border moved out of the viewport during the held drag, but the HSB track region (x=112..1494, y=1022..1034) was pixel-identical before, during and after release. Control: The canvas changed between the before and held frames and stayed at that new position after release, confirming that the drag reached the scrolling behavior.

- Affected Workflow and User Impact: A user dragging the HSB receives no visual thumb-position feedback despite the drawing moving, making the current horizontal scroll position misleading in this observed path.

- Reproducibility: Consistently reproducible

### BUG-006: Wheel input over vertical scrollbar zooms the drawing

- Environment and Preconditions: Pinned LibreCAD with rectangle.dxf open, drawing scrollbars enabled and the rectangle visible in the viewport.

- Steps to Reproduce: 1. Open rectangle.dxf with drawing scrollbars enabled and the rectangle visible. 2. Put the pointer over the vertical drawing scrollbar at (1489,600) and send one downward wheel notch (X button 5). Compare the rectangle's width and left-edge position before and after. 3. With the resulting view unchanged, put the pointer over the horizontal scrollbar at (800,1028), send one downward notch, and compare the rectangle's width and horizontal position again.

- Expected Behavior: Wheel over the vertical scrollbar pans vertically while keeping the drawing scale fixed; the claim predicts zoom instead.

- Basis for Expected Behavior: The drawing view has separate horizontal and vertical scrollbars. The horizontal-bar wheel control shifted the view without changing scale.

- Actual Behavior: The rectangle's rendered width shrank from about 1104 to 972 pixels, and its left edge moved from x=328 to x=467; this is zoom-out behavior rather than a pure vertical pan. Control: With the resulting state unchanged, moved the pointer to the horizontal scrollbar at x=800,y=1028 and sent one downward notch. The rectangle kept approximately the same 972-pixel width and shifted left from x=467 to x=317, consistent with horizontal scrolling.

- Affected Workflow and User Impact: A user trying to scroll vertically over the vertical bar changes drawing scale and loses the intended view position.

- Reproducibility: Consistently reproducible

### BUG-007: Print preview ignores a drawing-specific DASHED length

- Environment and Preconditions: Two DXF drawings have the same line geometry and named DASHED pen. One file defines DASHED as 20-unit dash/10-unit gap; the second defines 40-unit dash/10-unit gap.

- Steps to Reproduce: 1. Open the DXF with the 20-unit dash/10-unit gap DASHED definition and view Print Preview at 1.05:1. 2. Open the otherwise matching DXF with the 40-unit dash/10-unit gap DASHED definition and view Print Preview at the same scale. 3. Compare the rendered dashed line and continuous reference line on the two page canvases, including whether the dash count or pattern changes.

- Expected Behavior: The named pen should use each file's saved DASHED definition, so doubling the dash length should visibly change dash count and pattern along the fixed line.

- Basis for Expected Behavior: The two saved DXF files define the same named DASHED pattern with different dash lengths. Their identical geometry and preview scale isolate the pattern definition.

- Actual Behavior: Both page-canvas images were pixel-identical, including the rendered dash segments, despite different saved DASHED records. The comparison returned a null difference bounding box. Control: Both previews rendered the continuous reference line and a repeating dashed line at the same fixed scale, so loading and line display worked; the saved DXF parser confirmed 20/-10 versus 40/-10 pattern records.

- Affected Workflow and User Impact: The drawing-specific dash length is ignored in this print-preview route, so the displayed pattern does not represent the file's named pen definition.

- Reproducibility: Consistently reproducible

### BUG-008: Line Gap aliases activate Break/Divide

- Environment and Preconditions: The pinned LibreCAD desktop had second-drawing.dxf open and the Command Line dock available. Line Gap and Break/Divide were present as separate tools.

- Steps to Reproduce: 1. Open second-drawing.dxf with the Command Line dock available, cancel any active tool, enter gapline, and press Enter. Check the toolbar options and command prompt. 2. Cancel that tool, enter gl, and press Enter; check the toolbar and prompt again. 3. Activate Line Gap from its menu item and compare its toolbar options and prompt with the states reached through both aliases.

- Expected Behavior: Both command aliases should activate Line Gap, whose menu control exposes Gap Size, Free, Line Snap, Snap Distance and Gap Snap options.

- Basis for Expected Behavior: LibreCAD presents Line Gap and Break/Divide as distinct menu tools with different toolbars and prompts; the menu-launched Line Gap control establishes the intended state.

- Actual Behavior: Both aliases instead activated the Break/Divide state: the toolbar showed Remove Segments and Remove Selected and the prompt said 'Select line, arc or circle:'. Control: Activated Line Gap through its menu item; its toolbar showed Gap Size, Free, Line Snap, Snap Distance and Gap Snap, and the prompt said 'Select line:'.

- Affected Workflow and User Impact: Entering either advertised Line Gap alias starts a different editing command, so a drawing user cannot begin Line Gap through those aliases in this checked session.

- Reproducibility: Consistently reproducible

### BUG-009: Line Join rejects a replacement second line after backtracking

- Environment and Preconditions: Pinned LibreCAD with join-break.dxf open and Line Join active; horizontal (0,0)-(100,0), first vertical (50,20)-(50,60), and alternative vertical (80,20)-(80,60).

- Steps to Reproduce: 1. Open join-break.dxf and activate Line Join. Select the horizontal (0,0)-(100,0) line, then the vertical (50,20)-(50,60) line. 2. At the first-line trim-side prompt, right-click once to return to Select second line. 3. Click the alternative vertical (80,20)-(80,60) line and check the prompt and command history to see whether it is accepted as the replacement second line.

- Expected Behavior: Backtracking from the trim-side prompt should retain the first line and accept a replacement second line.

- Basis for Expected Behavior: Backtracking explicitly returns to Select second line. The initially accepted second line and visible alternative establish the replacement selection route.

- Actual Behavior: The tool prompted 'Select second line', but the x=80 click produced 'No line selected' in command history; the replacement was not accepted. Control: The same tool accepted the original first and second lines and reached the trim-side prompt. The alternative x=80 line remained visible.

- Affected Workflow and User Impact: A user cannot substitute another second line after this backtrack without restarting the Line Join selection sequence.

- Reproducibility: Consistently reproducible

### BUG-010: Left-aligned MText discards leading-space indentation

- Environment and Preconditions: Pinned LibreCAD 2.2.2.6-alpha with bundled Qt 6.7.2 on Ubuntu 22.04/Xvfb; a new drawing with left-aligned, left-to-right MText in unicode font at height 10.

- Steps to Reproduce: 1. In MText, enter three spaces followed by Main with unicode font, height 10, left alignment; place the object and save the drawing. 2. Create a second MText containing Main with the same unicode font, height, alignment and insertion x=39.75; save and view both with Draft off. 3. Compare visible glyph positions and inspect both GUI-saved MTEXT records in the DXF.

- Expected Behavior: The three leading spaces should advance the first visible letter to the right of the insertion x coordinate.

- Basis for Expected Behavior: The dialog accepts and the DXF preserves the three spaces; identical font, height, alignment and insertion x isolate their expected advance before M.

- Actual Behavior: The GUI-saved DXF retains '   Main' and 'Main' at equal insertion x=39.75 with unicode font; in the fixed GUI, both visible M glyphs begin at the same screen x, so the leading spaces add no indentation.

- Affected Workflow and User Impact: Leading spaces cannot be used to indent the first line of left-aligned MText in this checked drawing.

- Reproducibility: Consistently reproducible

### BUG-011: Auto Zoom clips corners under a rotated UCS

- Environment and Preconditions: qa-rotated-ucs.dxf contained a 200 by 80 closed rectangle and a 45-degree UCS; the LibreCAD status bar displayed the UCS at 45 degrees. A matched qa-wcs-control.dxf retained the same geometry with world axes.

- Steps to Reproduce: 1. Open qa-rotated-ucs.dxf, confirm the status bar shows a 45-degree UCS, and invoke View > Auto Zoom (Ctrl+F). Check whether all four rectangle corners fit inside the viewport. 2. Under the same window layout, open qa-wcs-control.dxf and invoke Ctrl+F. 3. Compare the visibility of all four corners in the rotated-UCS and world-coordinate drawings.

- Expected Behavior: Zoom Extents/Auto Zoom should include all four drawing corners within the viewport for both coordinate systems.

- Basis for Expected Behavior: View > Auto Zoom is the GUI command for fitting drawing extents. An identical rectangle under WCS fitted all four corners after the same command.

- Actual Behavior: The rotated drawing's top and bottom corners extended beyond the viewport after Auto Zoom. The world-coordinate control fitted all four corners inside the viewport with a small margin. Control: The world-coordinate control used the same single closed polyline and Auto Zoom action; its four corners were visible inside the canvas.

- Affected Workflow and User Impact: A rotated-UCS drawing cannot be inspected in full through Auto Zoom without additional manual zoom or pan in this case.

- Reproducibility: Consistently reproducible

### BUG-012: Renaming a layer is not saved by the ordinary Save command

- Environment and Preconditions: Pinned LibreCAD 2.2.2.6-alpha on Ubuntu 22.04.3/Xorg. Open rename-test.dxf, which has SOURCE, DEST and HIDDEN layers and one line on each. The source layer is initially named SOURCE.

- Steps to Reproduce: 1. Open rename-test.dxf in LibreCAD and confirm SOURCE, DEST and HIDDEN in the Layers Tree. 2. Use the Layers Tree Rename action to change SOURCE to RENAMED_SOURCE. Confirm the new name appears in the tree. 3. Press Ctrl+S for ordinary Save, close the drawing, and reopen rename-test.dxf. 4. Inspect the reopened Layers Tree and the saved DXF LAYER table.

- Expected Behavior: Saving the renamed layer should leave RENAMED_SOURCE in the drawing and its DXF LAYER table after reopening.

- Basis for Expected Behavior: The Layers Tree Rename action edits a named drawing object. The normal Save command should persist a drawing edit. This is the stated workflow and expected behavior in LibreCAD issue #3221.

- Actual Behavior: After Rename, the tree displayed RENAMED_SOURCE but the window title showed no modified marker. Clicking Save left the new name visible in the current session. Reopening the same file showed SOURCE; the saved DXF LAYER table contains SOURCE and no RENAMED_SOURCE. DEST, HIDDEN and the original three line entities remained in the reopened file as a same-file control.

- Affected Workflow and User Impact: A user can lose a layer-name change without a warning when using the ordinary Save and reopen workflow.

- Reproducibility: Consistently reproducible

### BUG-013: Application Preferences Defaults labels overlap their controls

- Environment and Preconditions: Pinned LibreCAD 2.2.2.6-alpha on Ubuntu 22.04.3/Xorg at 1920x1080, with Application Preferences opened from Options in a normal desktop session.

- Steps to Reproduce: 1. Open Options > Application Preferences in the pinned desktop build. 2. Inspect Graphic View and note that its setting labels and controls are separated. 3. Click Defaults and inspect the lower-left settings and lower-right Auto-Save Drawings section. 4. Close and reopen the dialog to confirm the Defaults page still has overlapping labels and controls.

- Expected Behavior: Each preference label and value on Defaults should be readable and occupy its own layout space.

- Basis for Expected Behavior: The named settings and section headers in LibreCAD issue #2906 are intended to identify their controls; Graphic View in the same dialog demonstrates the ordinary non-overlapping layout.

- Actual Behavior: The Graphic View page had separated labels and controls. On the Defaults page, the lower-left section headings overprinted each other, the Opening marker depth and Window offset labels crossed checkbox text, and the Auto-Save Drawings controls on the lower right overlaid adjacent setting labels. The same overlap remained on later openings, including with the dialog at 1100x812.

- Affected Workflow and User Impact: Several setting names and values in Defaults cannot be read reliably, so users cannot confidently inspect or change those preferences.

- Reproducibility: Consistently reproducible

### BUG-014: Spline-only CAD toolbar shows the Arc command set

- Environment and Preconditions: Pinned LibreCAD 2.2.2.6-alpha at commit 6d898caa77547ea03f49af5e0f5dced0811280bd on Ubuntu 22.04.3/GNOME Xorg at 1920x1080, with the bottom CAD toolbar visible.

- Steps to Reproduce: 1. Open a drawing and show the bottom CAD toolbar. 2. Open Workspace > CAD Toolbars and leave Arc checked with Spline unchecked. Record the bottom buttons and hover the first curved-geometry button. 3. Uncheck Arc, check Spline, and verify in the menu that Spline is the only checked option. Compare the same bottom buttons and hover the same button. 4. Uncheck Spline too and compare the bottom strip as a toggle control.

- Expected Behavior: A Spline-only toolbar should expose spline commands distinct from the Arc toolbar.

- Basis for Expected Behavior: The application's separate Arc and Spline menu labels imply distinct command sets; the upstream issue #3165 names their identical contents as the defect. The displayed 'Center, Point, Angles' tooltip identifies an Arc command.

- Actual Behavior: With Workspace > CAD Toolbars showing Arc checked and Spline unchecked, the bottom toolbar's first curved-geometry button displayed the tooltip 'Center, Point, Angles'. After unchecking Arc and checking only Spline, the same button strip remained pixel-identical and that button still displayed 'Center, Point, Angles', an Arc command. With both options unchecked, the strip changed to a different set of controls.

- Affected Workflow and User Impact: Selecting the Spline toolbar leaves Arc commands in its place, so the named toolbar does not expose the expected spline tools and misleads users who rely on that toolbar to reach curve commands.

- Reproducibility: Consistently reproducible

### BUG-015: Line Join rejects collinear segments when the right line is selected first

- Environment and Preconditions: Pinned LibreCAD 2.2.2.6-alpha at commit 6d898caa77547ea03f49af5e0f5dced0811280bd on Ubuntu 22.04.3/GNOME Xorg at 1920x1080. Open join-order.dxf, whose lower screen pair consists of LINE A (50,50)-(90,50) and LINE B (110,50)-(150,50), both on layer 0.

- Steps to Reproduce: 1. Open join-order.dxf and locate the lower two horizontal segments A (50,50)-(90,50) and B (110,50)-(150,50). 2. Choose Tools > Modify > Line Join. Leave both Line 1 and Line 2 at Extend/Trim, with Remove originals checked. 3. Click the right segment B first, then the left segment A. Inspect the command pane and the gap. 4. Right-click once to return to Select first line. On the same pair, click A first and then B; save the drawing and inspect the LINE endpoints.

- Expected Behavior: The two separated but collinear lines should join into one line from (50,50) to (150,50) regardless of which one is selected first.

- Basis for Expected Behavior: Line Join exposes Extend/Trim for both input lines. With the same two lines and options, the reverse selection order successfully created a single line with the expected endpoints; collinearity and the desired merged geometry do not depend on click order.

- Actual Behavior: Selecting B then A displayed 'Lines are parallel, can't merge' in the command pane and left both lower line segments separated. After returning to the first-line prompt, selecting A then B joined the same two segments. The GUI-saved DXF contains one line from (50,50) to (150,50) in place of A and B; the drawing's LINE count changed from four to three. Control: The A-then-B route on the exact same input and Extend/Trim settings succeeded; the saved output was parsed as DXF with three LINE entities and the expected merged endpoints. The error route left the GUI pair separated and did not mark the drawing changed.

- Affected Workflow and User Impact: Users joining split collinear segments can be refused depending solely on selection order and must restart the command or reverse their picks; the misleading parallel-lines message offers no explanation of the workaround.

- Reproducibility: Consistently reproducible

### BUG-016: Child-layer dialog puts the parent name in the child name field

- Environment and Preconditions: Pinned LibreCAD 2.2.2.6-alpha at commit 6d898caa77547ea03f49af5e0f5dced0811280bd on Ubuntu 22.04 Xvfb with the Layers Tree visible. A real layer named QA_PARENT_2146-EXISTING exposes the virtual parent QA_PARENT_2146.

- Steps to Reproduce: 1. Create a real layer named QA_PARENT_2146-EXISTING so QA_PARENT_2146 appears as a virtual parent in the Layers Tree. 2. Right-click the virtual QA_PARENT_2146 parent and choose Add Child Layer. 3. Inspect Parent Layers Path and Layer Name before editing either field.

- Expected Behavior: Add Child Layer should identify QA_PARENT_2146 as the parent path and leave the new child Layer Name blank.

- Basis for Expected Behavior: The upstream issue #2146 describes Add Child Layer and the misplaced parent name. The pinned GUI context menu and selected virtual parent establish the tested route.

- Actual Behavior: The exact Add Child Layer dialog showed Parent Layers Path empty and Layer Name prefilled with QA_PARENT_2146, selected for replacement. The earlier Add Dimensions Sub-Layer on a real parent opened Add Secondary Layer with the same field arrangement; that distinct mode is retained only as a control.

- Affected Workflow and User Impact: The child dialog obscures the intended parent and requires replacing its name in the new child field.

- Reproducibility: Consistently reproducible

### BUG-017: Copy/paste removes the rotation of a block instance

- Environment and Preconditions: Pinned LibreCAD 2.2.2.6-alpha, commit 6d898caa77547ea03f49af5e0f5dced0811280bd, on Ubuntu 22.04.3/GNOME Xorg at 1920x1080. Open the supplied DXF containing a ROT_TEST block INSERT at (50,50) with 45-degree rotation and a separate horizontal LINE control.

- Steps to Reproduce: 1. Open the supplied DXF and verify the ROT_TEST block is slanted at 45 degrees. 2. Choose Tools > Select > Select All. 3. Choose Edit > Copy and click the lower block corner as the reference point. 4. Choose Edit > Paste and click a clear canvas position below-left of the original. 5. Compare the orientation of the original and pasted rectangles.

- Expected Behavior: The pasted block instance should retain the original 45-degree rotation.

- Basis for Expected Behavior: The frozen full issue #2957 explicitly says copying and pasting a rotated block loses its angle. A copy operation should preserve the geometric orientation; the source DXF specifies a 45-degree INSERT.

- Actual Behavior: The original appeared as a slanted rectangle. The new pasted instance appeared axis-aligned as a horizontal rectangle in the same canvas, while the original stayed slanted. The title bar showed an unsaved change after the paste. Control: The opened fixture and selected screenshot show the 45-degree source block, and the pasted screenshot shows original and copy simultaneously. The separate horizontal LINE control cannot account for the new rectangular outline.

- Affected Workflow and User Impact: Copying a rotated furniture or symbol block changes its orientation, forcing manual correction and making multi-entity layout transfers unreliable.

- Reproducibility: Consistently reproducible

### BUG-018: Changing the layer of an imported linear dimension crashes LibreCAD

- Environment and Preconditions: Pinned LibreCAD 2.2.2.6-alpha at commit 6d898caa77547ea03f49af5e0f5dced0811280bd on Ubuntu 22.04.3/GNOME Xorg with bundled Qt 6.7.2. Open the supplied R2010 DXF generated by ezdxf: its horizontal linear dimension is on DIM_RED and DIM_BLUE is an existing destination layer. The DXF parser audit reports zero structural errors; LibreCAD renders the dimension and opens its Properties dialog. This imported fixture has a Standard dimension style without an active style marker in the LibreCAD dialog.

- Steps to Reproduce: 1. Open the supplied imported R2010 DXF and confirm its horizontal red dimension is visible. 2. Right-click the dimension and choose Edit Properties. 3. Select DIM_BLUE in the Layer field and click OK. 4. Compare the result with the ordinary LINE and LibreCAD-created dimension controls.

- Expected Behavior: Changing the imported dimension to an existing layer should complete without terminating LibreCAD, as it does for a normal LINE and a LibreCAD GUI-created dimension.

- Basis for Expected Behavior: Upstream #2681 explicitly exercises changing a horizontal dimension layer through Properties; its sole comment narrows the source case to horizontal text. The ordinary LINE and GUI-created dimension controls establish that changing layer is supported. The imported DXF passes a structured audit and is accepted and rendered by LibreCAD.

- Actual Behavior: On this imported fixture, LibreCAD exited after OK. Under gdb, the process stopped on SIGSEGV in LC_DlgDimension::saveDimensionStyles(), called through updateEntity() and the entity-modification action. No saved dimension edit was obtained. Control: In the same imported drawing, changing an ordinary LINE to DIM_BLUE kept the process alive. A separate horizontal dimension created and saved by LibreCAD itself, then given DIM_RED and DIM_BLUE layers without changing its geometry, changed to DIM_BLUE successfully in the GUI. The crash is therefore bounded to the imported fixture/style variant, not all dimensions.

- Affected Workflow and User Impact: A user editing the layer of this otherwise rendered imported dimension loses the session and unsaved changes.

- Reproducibility: Consistently reproducible

### BUG-019: Saving a drawing with a hidden layer permanently hides its entities

- Environment and Preconditions: Pinned LibreCAD 2.2.2.6-alpha at commit 6d898caa77547ea03f49af5e0f5dced0811280bd on Ubuntu 22.04.3/GNOME Xorg with bundled Qt 6.7.2. Start a new drawing, add LAYER_A and LAYER_B, and draw one LINE on visible LAYER_A.

- Steps to Reproduce: 1. Create a drawing with LAYER_A and LAYER_B; draw a LINE on visible LAYER_A. 2. Hide LAYER_A, leave LAYER_B visible and current, and save the drawing as DXF. 3. Reopen the saved DXF, show LAYER_A, and use Auto Zoom or redraw. 4. Inspect the saved LINE invisible tag and compare with the two supplied controls.

- Expected Behavior: Turning LAYER_A visible after reopening should restore its LINE; saving a hidden layer should preserve layer visibility without permanently hiding each entity.

- Basis for Expected Behavior: Upstream #2913 describes the same hide, save, reopen, show sequence. In the fixed GUI, the LINE was visible before hiding LAYER_A. A control that clears only the saved entity invisible flag while leaving the line geometry and layer intact displays the line again.

- Actual Behavior: The reopened drawing stayed blank after LAYER_A was shown and Auto Zoom/redraw. The GUI-saved DXF contains the original LINE with DXF entity invisible=1 (group 60). A control with only the layer set visible still stayed blank. Clearing the entity invisible flag and opening that otherwise matching DXF displayed the line. Control: A structured DXF parse found identical LINE endpoints in the GUI-saved file and both controls. Layer visibility alone did not restore the LINE; removing its independent invisible flag did.

- Affected Workflow and User Impact: A drawing saved with a hidden layer can reopen with its geometry inaccessible through normal layer visibility controls, even though the entities remain in the DXF.

- Reproducibility: Consistently reproducible

### BUG-020: Block import discards distinct source line styles

- Environment and Preconditions: Pinned LibreCAD 2.2.2.6-alpha at commit 6d898caa77547ea03f49af5e0f5dced0811280bd on Ubuntu 22.04.3/GNOME Xorg with bundled Qt 6.7.2. The supplied valid DXF has two equal-length LINEs: a red DASHED line on DASHED_THICK (100 hundredths of mm) and a blue CONTINUOUS line on SOLID_THIN (25 hundredths of mm).

- Steps to Reproduce: 1. Open the supplied DXF directly and compare its two lines in model view and Print Preview. 2. Create a new drawing, choose File > Import > Block, and select the same source DXF. 3. Set the import Factor to 0.001, place the block, and save the drawing as DXF. 4. Open Print Preview and inspect the saved INSERT child LINE attributes against the source.

- Expected Behavior: Importing the block should retain the different source-line pen styles so that the red dashed thick line remains distinct from the blue solid thin line.

- Basis for Expected Behavior: Upstream #3014 reports imported blocks losing their source line thickness and dashed style while layer settings remain. The exact source DXF in this check renders both distinct lines when opened directly in the same fixed GUI and Print Preview.

- Actual Behavior: After block import, the GUI-saved DXF retains one INSERT at scale 1, but both child LINEs have layer 0, color ByBlock, linetype ByBlock, and lineweight ByBlock instead of their two original layers and pen differences. The imported drawing Print Preview shows two blue solid lines of matching style. The source drawing Print Preview shows a red dashed line and a blue solid line. The imported model view was blank immediately after placement and after reopen; this report uses the visible Print Preview and saved DXF for the style claim. Control: The same source DXF renders red/dashed and blue/solid in the target GUI before import. Both source and GUI-saved target DXFs pass ezdxf audit with zero errors and fixes, and the import INSERT has X/Y scale 1 after the explicit factor adjustment.

- Affected Workflow and User Impact: Importing multi-style blocks collapses their distinct drafting conventions; printed output no longer distinguishes the thick dashed layer from the thin solid layer.

- Reproducibility: Consistently reproducible

### BUG-021: Linear Dimension loses its angle setting when the tool is re-entered

- Environment and Preconditions: LibreCAD 2.2.2.6-alpha, pinned commit 6d898caa77547ea03f49af5e0f5dced0811280bd, Ubuntu 22.04.3/GNOME Xorg, bundled Qt 6.7.2. An open drawing is visible. The input file may be read-only because this check uses in-memory dimensions.

- Steps to Reproduce: 1. Choose Tools > Dimension > Linear. 2. Replace the Angle option's default 0 with 27 and press Tab; verify that the field reads 27. 3. Click two extension-line origins and a dimension-line position to create a dimension, then press Escape. 4. Choose Tools > Dimension > Linear again and inspect the Angle edit box.

- Expected Behavior: The same Linear Dimension tool should retain the chosen 27-degree angle when re-entered for another dimension.

- Basis for Expected Behavior: Upstream PR #52 is titled 'Edit box in Dimlinear dialog does not retain angle setting' and changes the option initialization branch. Its body repeats that claim and has no discussion comments. The current UI exposes the corresponding Angle edit box in the Linear Dimension options bar.

- Actual Behavior: The Angle edit box showed 27 before a visibly tilted dimension was created. After Escape and re-entering Linear Dimension, it showed 0. A second set-to-27/complete/re-enter cycle produced the same reset. Control: the two dimensions were visibly angled, so the 27 input was applied rather than rejected. An unrelated auto-save warning for the read-only source file appeared after the second placement; it was dismissed before the clean reset screenshot.

- Affected Workflow and User Impact: Creating several dimensions at a nondefault angle requires entering the angle again for each new Linear Dimension action; forgetting that step silently returns the next dimension to 0 degrees.

- Reproducibility: Consistently reproducible

### BUG-022: Entering a circle radius creates a circle before a center is chosen

- Environment and Preconditions: LibreCAD 2.2.2.6-alpha, pinned commit 6d898caa77547ea03f49af5e0f5dced0811280bd, Ubuntu 22.04.3/GNOME Xorg, bundled Qt 6.7.2. Start a new empty drawing and leave the canvas untouched until after entering the radius.

- Steps to Reproduce: 1. Enter `circlecr` in the Command Line to start Circle > Center, Radius. 2. Enter `radius` and press Enter; the command asks for a radius. 3. Enter `50` and press Enter without clicking or entering a center point. 4. Press Escape, save the drawing as DXF, and inspect the modelspace CIRCLE entities.

- Expected Behavior: Only the radius option should change. The tool should still wait for a center point, and no CIRCLE entity should exist yet.

- Basis for Expected Behavior: PR #571 explicitly calls a circle created at relative zero or crosshair position when the radius is entered a bug. The pinned GUI prompts for a circle center, and a control drawing creates its circle only after a deliberate center click.

- Actual Behavior: The drawing became modified immediately after entering 50. The GUI-saved DXF contains one CIRCLE at center (0,0), radius 50, although no center was chosen. The fresh control drawing, after an explicit click, contains one CIRCLE at (160,92.5), radius 50. Both files pass ezdxf audit without errors or fixes.

- Affected Workflow and User Impact: A radius entry adds unintended geometry at the origin, potentially outside the visible drawing area; it persists in the saved DXF and can contaminate later editing or export.

- Reproducibility: Consistently reproducible

### BUG-023: Degree-one spline display cuts corners instead of following control points

- Environment and Preconditions: LibreCAD 2.2.2.6-alpha, pinned commit 6d898caa77547ea03f49af5e0f5dced0811280bd, Ubuntu 22.04.3/GNOME Xorg, bundled Qt 6.7.2. Use a valid R2010 DXF with a four-point degree-1 SPLINE on the left and the same LWPOLYLINE path translated right.

- Steps to Reproduce: 1. Open a valid R2010 DXF containing the four-point degree-1 SPLINE and translated same-path LWPOLYLINE described above in the pinned LibreCAD GUI. 2. Fit or pan the view so the left spline and right polyline are visible at the same scale. 3. Compare the two 90-degree corners of the spline with the corresponding corners of the polyline.

- Expected Behavior: The degree-1 spline should be a piecewise linear path through its four control points, with sharp 90-degree corners matching the translated polyline.

- Basis for Expected Behavior: PR #538's complete discussion explicitly identifies degree-1 splines' 'strange chopped corners' as incorrect and says they should look like polylines. The fixture has valid degree-1 knots and four explicit control points; the same-path polyline supplies a direct visual contract.

- Actual Behavior: The left spline's two corners are visibly chamfered by short diagonals; the right control polyline's corners are sharp. The fixed renderer samples 32 equally spaced spline parameters, missing the interior knots at 1 and 2 for this 0-to-3 knot span. The fixture passes ezdxf audit with zero errors/fixes.

- Affected Workflow and User Impact: The drawing presents a different shape from the degree-1 spline's control geometry at corners, which can mislead visual inspection and placement near those joins.

- Reproducibility: Consistently reproducible

### BUG-024: Shift angle snap for a dragged line grip uses the opposite endpoint as its origin

- Environment and Preconditions: LibreCAD 2.2.2.6-alpha, pinned commit 6d898caa77547ea03f49af5e0f5dced0811280bd, Ubuntu 22.04.3/GNOME Xorg, bundled Qt 6.7.2. The drawing starts with one selected vertical LINE from (160,67.5) to (160,142.5).

- Steps to Reproduce: 1. In a new drawing, use Line > 2 Points to draw a vertical line, select it, and identify its bottom grip. 2. Drag the bottom grip horizontally right far enough to enter Drag Stretch, then hold Shift and continue the horizontal motion; click the new position while Shift is held. 3. Save the drawing as DXF and compare the edited bottom endpoint with the original bottom grip and the fixed top endpoint. 4. Repeat the same original line and horizontal drag in a fresh drawing without Shift as the control.

- Expected Behavior: Shift should snap the dragged grip's own movement direction from its original bottom point. A horizontal rightward movement has angle 0 degrees and should not be rotated around the opposite top endpoint.

- Basis for Expected Behavior: Issue #3174 states the selected bottom grip should control Shift behavior, and the maintainer calls an opposite-grip anchor a bug. The complete linked fix message explicitly says line grips should snap by their own move, as other grips and Stretch/Move do. The pinned source's angle-snap base and the matched no-Shift control make the target behavior testable.

- Actual Behavior: The no-Shift control moved the bottom from (160,67.5) to (185,67.5), with the top unchanged. Shift instead moved the bottom to (187.039066,68.210775), leaving the top unchanged. The edited line's angle from the fixed top is exactly -70 degrees, while the selected grip's motion is 1.505786 degrees. The pinned preview and commit code both pass the opposite endpoint to angle snapping.

- Affected Workflow and User Impact: Shift snaps to an angle about the wrong point, so a dragged endpoint lands away from the intended grip-motion ray and requires correction in precise drafting.

- Reproducibility: Consistently reproducible

### BUG-025: Drag Stretch Info Cursor reports grip travel as the edited line length

- Environment and Preconditions: LibreCAD 2.2.2.6-alpha, pinned commit 6d898caa77547ea03f49af5e0f5dced0811280bd, Ubuntu 22.04.3/GNOME Xorg, bundled Qt 6.7.2. The drawing starts with one selected vertical LINE from (160,67.5) to (160,142.5). Keep the Info Cursor visible during bottom-grip Drag Stretch.

- Steps to Reproduce: 1. Select the vertical LINE and drag its bottom grip to the right to enter Drag Stretch. 2. Hold Shift, continue moving the grip, and inspect the Info Cursor's Line Length while the preview is active. 3. Click the preview position, save the drawing as DXF, and calculate the LINE length from its two saved endpoints.

- Expected Behavior: The field labeled Line Length should show the length of the edited LINE; the grip's travel belongs in the separate Offset information.

- Basis for Expected Behavior: The complete linked #3174 fix message explicitly distinguishes the edited line's Length/Angle from the grip-move Offset and calls the old Line field incorrect. The pinned GUI's saved entity endpoints give an independent numerical oracle.

- Actual Behavior: The preview's Line Length reads 27.0484, matching the old-to-new bottom-grip travel. The GUI-saved LINE is 79.0569 units long between (187.039066,68.210775) and (160,142.5). Pinned createEditedLineDescription computes the Line field from the old and new grip positions, confirming the mislabel.

- Affected Workflow and User Impact: The editing overlay presents a false line length, which can mislead precise endpoint placement even when the actual saved geometry is available.

- Reproducibility: Consistently reproducible

### BUG-026: Block List context menu can edit the previously active block

- Environment and Preconditions: Pinned LibreCAD 2.2.2.6-alpha binary (SHA-256 dfd3a072...) with bundled Qt 6.7.2 on Ubuntu 22.04 Xvfb; block-filter.dxf contains CONTROL (vertical line) and [0041] (horizontal line).

- Steps to Reproduce: 1. Open block-filter.dxf and show the Blocks dock. 2. Left-click CONTROL, then right-click [0041] and choose Edit Block. 3. Observe the editor title and line orientation; close that editor. 4. Control: left-click [0041] before right-clicking it and choosing Edit Block again.

- Expected Behavior: Edit Block from [0041]'s context menu opens [0041].

- Basis for Expected Behavior: The context menu is invoked on [0041]; the matching left-click control and the block labels establish the intended target.

- Actual Behavior: The target opens Block 'CONTROL' with a vertical line. The matched left-click control opens Block '[0041]' with a horizontal line.

- Affected Workflow and User Impact: Right-click editing can change a different block definition than the one under the pointer.

- Reproducibility: Consistently reproducible

### BUG-027: A pasted polyline remains visible after its layer is hidden

- Environment and Preconditions: Pinned LibreCAD 2.2.2.6-alpha binary (SHA-256 dfd3a072...) and bundled Qt 6.7.2 on Ubuntu 22.04/Xvfb. The supplied R2010 DXF contains one open LWPOLYLINE and one LINE on layer A.

- Steps to Reproduce: 1. Open the DXF, select the polyline, and set A as current layer. 2. Copy with Ctrl+C, choose a reference point, paste with Ctrl+V, and click a nearby destination. 3. Hide layer A in Layers Tree and invoke View > Redraw (F5); inspect the copied polyline and the original line. 4. Use Tools > Modify > Properties on the still-visible polyline to inspect its layer.

- Expected Behavior: All entities on hidden layer A, including a pasted polyline, should disappear from the canvas after redraw.

- Basis for Expected Behavior: Layer visibility is a layer-wide display rule. PR #777 explicitly identifies copied objects remaining visible with other objects of the same hidden layer as the fault it fixes.

- Actual Behavior: The original LINE and original polyline disappeared when A was hidden, but the pasted polyline remained visible after Redraw and Auto Zoom. Its Properties dialog reported Layer Name A while the Layers Tree showed A hidden.

- Affected Workflow and User Impact: Hidden-layer geometry can remain on screen after copy/paste, confusing visual checks and exports based on layer organization.

- Reproducibility: Consistently reproducible

### BUG-028: Layers Tree duplication replaces an explicit red pen with the active By Layer pen

- Environment and Preconditions: Pinned LibreCAD 2.2.2.6-alpha (commit 6d898caa77547ea03f49af5e0f5dced0811280bd) with bundled Qt 6.7.2 on Ubuntu 22.04/Xvfb. The supplied DXF has an explicit Red circle on SOURCE and a Blue DEST layer.

- Steps to Reproduce: 1. Open the supplied DXF and make DEST current in Layers Tree; verify the active pen reads Blue By Layer. 2. Select the red SOURCE circle, right-click DEST, choose Duplicate Selection to Layer, and answer No to the By Layer prompt. 3. Hide SOURCE and press Escape twice to clear selection. Inspect the visible circle's color and use Modify Generic > Edit Properties to read its layer and pen. 4. Show SOURCE and hide DEST; use Edit Properties on the original circle as a matched control.

- Expected Behavior: The duplicated circle on DEST retains its explicit Red pen, regardless of the prompt answer about By Layer pens.

- Basis for Expected Behavior: An explicitly assigned entity color is independent of its layer color. The dialog says its Yes/No alternatives resolve only By Layer values; issue #3100 documents that the active pen should not affect an explicitly colored source.

- Actual Behavior: With DEST current and its Blue By Layer pen active, Duplicate Selection to Layer followed by No creates a circle on DEST whose Properties say Color: By Layer (blue). Hiding SOURCE and clearing selection leaves a blue circle. The original SOURCE circle still shows Color: Red in its Properties.

- Affected Workflow and User Impact: Copying geometry between layers silently changes explicit colors, making color-coded CAD drawings misleading.

- Reproducibility: Consistently reproducible

### BUG-029: Layers Tree marks a layer current without activating it for drawing

- Environment and Preconditions: Pinned LibreCAD 2.2.2.6-alpha (commit 6d898caa77547ea03f49af5e0f5dced0811280bd) with bundled Qt 6.7.2 on Ubuntu 22.04/Xvfb. The supplied DXF has red ACTIVE_TARGET and blue BASE_VISIBLE layers, each with a line.

- Steps to Reproduce: 1. Open the supplied two-layer DXF. In Layers Tree, single-click ACTIVE_TARGET; the status bar says Current Layer: ACTIVE_TARGET and the active By Layer pen turns red. 2. Hide ACTIVE_TARGET with its eye icon. Start Tools > Line > Parallel at distance 1 and click the visible blue BASE_VISIBLE line near (50,20). 3. Exit the action, select the new parallel at y=21, and inspect its layer in Properties. The same wrong-layer result is visible with ACTIVE_TARGET shown and parallel distance 2. 4. Control: in the traditional Layers dock, click ACTIVE_TARGET, then draw a separate 2 Points line. Inspect the active layer and the new line in Properties.

- Expected Behavior: Selecting ACTIVE_TARGET in Layers Tree makes it the document's actual active layer; a new line should belong to ACTIVE_TARGET, even if that layer is hidden.

- Basis for Expected Behavior: The Layers Tree selection changes the status bar to Current Layer: ACTIVE_TARGET and the By Layer pen to red. The ordinary Layers dock makes the same selection effective, and a 2 Points line then belongs to ACTIVE_TARGET. Issue #3229 describes the user consequence while drawing a parallel into an invisible active layer.

- Actual Behavior: After Layers Tree selection, the status bar says ACTIVE_TARGET but Properties still identifies Active Layer as 0. A Parallel at (10,21)-(90,21) belongs to layer 0, and a separate 2 Points line also belongs to layer 0. Clicking ACTIVE_TARGET in the traditional Layers dock changes Properties Active Layer to ACTIVE_TARGET; the control 2 Points line belongs to ACTIVE_TARGET. The fixed run did not show the upstream issue's claimed automatic switch to the nearest entity layer.

- Affected Workflow and User Impact: Layers Tree users can silently place new CAD geometry on layer 0 while the status bar tells them a different layer is current; hiding or exporting by layer then gives the wrong result.

- Reproducibility: Consistently reproducible
