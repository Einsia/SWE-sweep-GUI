# Bug QA Report

Fixed MyPaint commit: `e1c9305a0f98a43e2cb0de970beadd5e49346319`.

## Bug List

### BUG-001: Exporting a brushset with an epoch-mtime brush raises a ZIP timestamp error

- Environment and Preconditions: The fixed MyPaint build is installed on Ubuntu 22.04.3. A disposable BrushManager group contains a copied stock brush (ramon/B-pencil) with both .myb and preview mtimes set to Unix epoch 0. The ZIP destination is writable. This check calls the installed GUI BrushManager component; it does not click the desktop Export menu. Confirmed for the epoch-mtime brush through the installed BrushManager export_group component; the otherwise equivalent normal-mtime control created a valid ZIP. The desktop Export menu was not clicked.
- Steps to Reproduce:
  1. Copy the stock brush's .myb and preview into a disposable qa_epoch group, set both mtimes to 0, and confirm the .myb mtime with stat.
  2. Call the installed gui.brushmanager.BrushManager.export_group('qa_epoch', 'brush-export-epoch.zip').
  3. For a matched control, use an otherwise equivalent copied brush with both mtimes set to 1700000000 and export its qa_control group to brush-export-control.zip.
- Expected Behavior: Both groups export as readable zipped brushsets containing the brush and order.conf.
- Basis for Expected Behavior: MyPaint's Export as Zipped Brushset action promises a zipped brushset. A file's earlier modification timestamp does not change its brush content; the matched normal-time export verifies the installed method and destination can create a readable archive.
- Actual Behavior: The epoch-mtime call raised ValueError: ZIP does not support timestamps before 1980 at brushmanager.py:867. Its destination was a 22-byte ZIP with no brush entries. The normal-time control exported successfully; ZipFile.testzip returned null, and the archive contained qa_control.myb, qa_control_prev.png and order.conf.
- Affected Workflow and User Impact: A group containing a brush file with this timestamp cannot be exported as a usable zipped brushset through this installed component.
- Reproducibility: Consistently reproducible

### BUG-002: Right-clicking an empty color palette raises ZeroDivisionError instead of opening its menu

- Environment and Preconditions: The installed MyPaint PaletteView was displayed in a real GTK window at 240 by 220 pixels. Its ColorManager palette was cleared; the palette size and layout column count were both 0. A one-swatch palette in the same widget was used as the control. The original issue #1147 explicitly requires clearing all palettes before right-clicking. Confirmed with a real right-click in the installed GTK PaletteView: the one-swatch control opened the menu, while the empty palette logged ZeroDivisionError and opened none. A standalone GTK component window was used.
- Steps to Reproduce:
  1. Create the installed gui.colors.paletteview.PaletteView with its ColorManager, display it in a GTK window, and first add one red swatch with one column.
  2. Send a real right-button click to the widget using xdotool; observe the context menu.
  3. Clear the same palette, confirm palette size and layout columns are 0, and right-click the same widget area again. Inspect the GTK process log and screenshot.
- Expected Behavior: Right-clicking the empty palette should open its context menu or otherwise handle the empty state without an uncaught exception, so the user can add a slot or row.
- Basis for Expected Behavior: The control widget exposes Add Empty Slot, Insert Row and Insert Column in its right-click context menu. Issue #1147 specifies the empty-palette state as the trigger. A GUI control should handle an empty collection without arithmetic failure when asked to open its menu.
- Actual Behavior: The one-swatch control opened a context menu with Add Empty Slot, Insert Row and Insert Column. After clearing the palette, the right-click produced no menu and the GTK log recorded ZeroDivisionError: integer division or modulo by zero in paletteview.py:get_position_for_index, reached from _popup_context_menu. The empty widget remained visible.
- Affected Workflow and User Impact: The empty palette's right-click menu cannot be used in this component, blocking the demonstrated context-menu route to add slots or rows after clearing it. The observation did not establish full desktop process termination.
- Reproducibility: Consistently reproducible

### BUG-003: An ORA layer group saved in Pass-through mode reloads as Pigment

- Environment and Preconditions: The installed fixed MyPaint document model is used on Ubuntu 22.04.3. A disposable 64x64 document contains a group named qa_group with one painting child. Its mode is set to Pass-through (-1). A matched document uses Normal (0) for the same group. This check invokes the installed document save/load interface; the desktop Save and Open menus were not used. Confirmed by one Pass-through and one Normal group save/reload pair through the fixed installed Document interface. Both ORA archives passed ZIP integrity checks; no desktop menu path or rendered blend pixels were tested.
- Steps to Reproduce:
  1. Create a real lib.document.Document, set a 64x64 frame, add qa_group with one painting child, and set its mode to lib.modes.PASS_THROUGH_MODE (-1).
  2. Save it through Document.save_ora as ora-group-pass_through.ora; inspect the group element in the archive's stack.xml.
  3. Load that archive into a new Document with Document.load_ora and read qa_group's mode. Repeat the same sequence with mode CombineNormal (0) as a control.
- Expected Behavior: The reopened group retains Pass-through mode, as the normal-mode control retains Normal.
- Basis for Expected Behavior: The group-mode selector is part of the saved painting state. Issue #1188 explicitly reports that Pass-through has to be reapplied after each project load. The saved ORA group carries isolation=auto, the OpenRaster representation used by MyPaint for Pass-through; a save/load round trip should restore the selected mode.
- Actual Behavior: The Pass-through group was -1 before saving. Its valid ORA stored isolation=auto, but the reopened group mode was 21 (Pigment), so the selection was lost. The matched Normal group was 0 before and after loading, with isolation=isolate; both archives passed ZipFile.testzip.
- Affected Workflow and User Impact: Reopening an ORA painting loses the group's chosen compositing mode, requiring the painter to reapply Pass-through to each affected group before continuing edits. The probe used an empty painting child, so it did not measure a changed rendered pixel.
- Reproducibility: Consistently reproducible

### BUG-004: Trim Layer leaves out-of-frame pixels when the frame edge is tile-aligned

- Environment and Preconditions: The installed fixed MyPaint Document model is used on Ubuntu 22.04.3. A 150x150 opaque red painting layer has an enabled frame at [0,0,128,149], with pixels at x=127 and x=129 on row 70. A matched control uses an enabled [0,0,137,149] frame with pixels at x=136 and x=138. The real Document.trim_current_layer action is invoked through the installed document interface.
- Steps to Reproduce:
  1. Create a real Document, load an opaque 150x150 GdkPixbuf into its painting layer, set the frame to [0,0,128,149], and enable the frame.
  2. Save the layer to a 150x150 PNG before trimming and confirm alpha 255 at x=127 and x=129 on row 70.
  3. Call Document.trim_current_layer, save the layer again over the same 150x150 rect, and inspect both alpha values. Repeat with width 137 and x=136/x=138 as a non-tile-aligned control.
- Expected Behavior: Trimming to the enabled frame preserves pixels inside x<128 and clears the painting layer at x>=128, regardless of whether the edge lies on a tile boundary.
- Basis for Expected Behavior: The MyPaint Trim Layer action discards painting-layer content outside the enabled document frame. The exact-frame comparison in issue #145 and the normal width-137 control establish that the operation should clear off-frame pixels rather than merely hide them.
- Actual Behavior: With width 128, alpha at the inside x=127 and outside x=129 both remained 255 after the real trim action. With width 137, the inside x=136 stayed 255 while the outside x=138 changed from 255 to 0.
- Affected Workflow and User Impact: A painter using a frame edge aligned to the tile grid retains unwanted paint outside the chosen frame in the layer data; later expansion or export of a wider layer region can expose it. The wider-region PNG inspection directly observed the retained pixels.
- Reproducibility: Consistently reproducible

### BUG-005: A defined but disabled frame is replaced by content bounds during save and export

- Environment and Preconditions: The fixed MyPaint Document interface is installed on Ubuntu 22.04.3. In one case a 64x64 painting layer has a custom [0,0,200,180] frame that is disabled before ORA save. In another, a fully opaque 800x600 PNG is loaded with its [0,0,800,600] frame disabled by default. Both exercise installed Document IO methods, not desktop File menus. Confirmed by fixed installed Document save/load and raster export interfaces using disabled-frame targets and enabled-frame or tile-aligned controls. The two size symptoms share the same user-bounds path.
- Steps to Reproduce:
  1. Create a 64x64 painting document, set frame [0,0,200,180], disable it, save_ora and load_ora in a fresh Document; compare a matched enabled-frame round trip.
  2. Load an opaque 800x600 PNG without edits, then save_png and save_jpg; inspect output pixel dimensions.
  3. Compare an otherwise identical tile-aligned 1024x768 import and the same 800x600 import with frame explicitly enabled.
- Expected Behavior: A defined custom frame persists across ORA save/load even while temporarily disabled; an unchanged imported 800x600 image exports at its source dimensions.
- Basis for Expected Behavior: Issues #1227 and #1127 describe frame-state persistence and unchanged-image export dimensions. The installed loader records exact frames before save. Enabled-frame and tile-aligned controls show the same IO paths retain dimensions when get_user_bbox follows the intended frame.
- Actual Behavior: The disabled custom 200x180 ORA reopened with frame [0,0,64,64], while its enabled control reopened 200x180. The unchanged 800x600 import exported PNG/JPEG at 832x640 because its disabled-frame user bounds expanded to tile boundaries; enabled-frame 800x600 and tile-aligned 1024x768 controls retained exact sizes. All ORA archives passed ZIP integrity checks.
- Affected Workflow and User Impact: Saving while a defined frame is disabled can discard the chosen frame for later reopening and add canvas area or change raster size during export. The two observations are variants of the same installed get_user_bbox behavior.
- Reproducibility: Consistently reproducible

### BUG-006: Page Down does not select the layer below while the Layers list has focus

- Environment and Preconditions: The fixed MyPaint GUI is open on Ubuntu 22.04.3/Xorg at 1920x1080. Its Layers panel shows three painting layers named Layer 2, Layer 1 and Layer, with Layer 2 selected. The installed resource binds Page Down to Go to Layer Below. This is a desktop GUI check in the test window, not a component simulation. Confirmed on the fixed desktop with Layers-list focus and a matched canvas-focus control. Four timed screenshots and selected-row pixel samples record the result.
- Steps to Reproduce:
  1. Open MyPaint, create three painting layers and click the top row (Layer 2) in the Layers list.
  2. Press Page Down while the list retains focus; inspect the selected row.
  3. Click a blank part of the canvas to refocus it, verify Layer 2 is still selected, then press the same Page Down key and inspect the selected row again.
- Expected Behavior: Page Down selects Layer 1, the layer below Layer 2, even immediately after the user clicks the Layers list.
- Basis for Expected Behavior: The installed resources.xml labels Page Down as the accelerator for Go to Layer Below. Issue #1148 describes the list consuming that key after a layer click. The same shortcut changes selection after canvas focus in the matched control.
- Actual Behavior: With the Layers list focused, the selected orange row stayed on Layer 2 after Page Down. Clicking the canvas did not itself move selection; pressing Page Down afterward moved the orange selection from Layer 2 to Layer 1. Four timed screenshots and sampled row pixels record both conditions.
- Affected Workflow and User Impact: Keyboard layer navigation fails directly after selecting a layer in the Layers panel; the artist must move focus back to the canvas before the shortcut works.
- Reproducibility: Consistently reproducible

### BUG-007: Backspace still clears the layer after Clear Layer is remapped to F12

- Environment and Preconditions: The installed fixed MyPaint desktop runs on Ubuntu 22.04.3/Xorg. Start it with a fresh configuration directory containing an accelmap.conf line `(gtk_accel_path "<Actions>/DocumentActions/ClearLayer" "F12")`. The Layer menu must show `Clear Layer    F12`. A painting layer is selected; no modal dialog has focus. This check uses actual desktop keyboard input and visible brush strokes. Confirmed on the fixed desktop with an isolated accelerator configuration: Backspace cleared a stroke despite F12 being shown for Clear Layer, and F12 also cleared the matched second stroke. The built-in key editor was not clicked.
- Steps to Reproduce:
  1. Create a fresh configuration directory, put the exact accelerator line above in accelmap.conf, and launch the installed MyPaint with `-c` pointing to that directory.
  2. Open the Layer menu and verify Clear Layer is labeled F12; close the menu.
  3. Draw a visible stroke on the canvas and press Backspace. Observe the layer.
  4. Draw a second visible stroke on the same layer and press F12 as the configured-key control.
- Expected Behavior: Once Clear Layer is remapped to F12 and that mapping is displayed in the Layer menu, pressing Backspace should leave the painted layer unchanged; F12 should clear it.
- Basis for Expected Behavior: The installed Layer menu displays F12 as the Clear Layer shortcut under this configuration, and issue #1066 specifically reports that the old Backspace action remains active after a key binding is changed. The F12 control confirms that the new binding is loaded.
- Actual Behavior: The first blue stroke disappeared immediately after Backspace although the menu listed only F12. A separately drawn blue stroke disappeared after F12. Time-stamped before/after screenshots show 16,992 and 17,180 changed canvas pixels respectively above grayscale difference 10.
- Affected Workflow and User Impact: An artist pressing Backspace after changing the displayed Clear Layer shortcut can unexpectedly erase the active painting layer and must Undo or repaint.
- Reproducibility: Consistently reproducible

### BUG-008: A Brush Dynamics scale crossing zero discards a custom curve point

- Environment and Preconditions: The fixed installed MyPaint BrushEditorWindow component runs on Ubuntu 22.04.3 in its own standalone test mode. In Basic > Radius, the Pressure dynamics curve has three control points at (0,-0.5), (0.5,0.25), and (1,0.75). The scale adjustment starts at 0.75. This check uses the actual GTK editor component and BrushInfo, not the full application Brush menu. Confirmed in the fixed installed Brush Dynamics GTK component at positive, zero, and negative scale values. The point list and screenshots support this crossing.
- Steps to Reproduce:
  1. Open the installed BrushEditorWindow component and select Basic > Radius.
  2. Configure the Pressure curve with the three points above, then move its scale adjustment to 0.4 and inspect the underlying BrushInfo points.
  3. Move the same scale adjustment to 0.0, inspect the points, then move it to -0.4 and inspect them again.
- Expected Behavior: Adjusting Pressure curve magnitude through zero should preserve the three configured control points so the curve can be inverted or adjusted again without recreating its shape.
- Basis for Expected Behavior: Issue #826 explicitly describes losing input points when the slider passes 0.0 and explains the user workflow of inverting a curve. The same editor and nonzero adjustment retain all three points, establishing that changing magnitude can preserve the shape.
- Actual Behavior: At 0.4, the installed editor retained three points at (0,-0.2667), (0.5,0.1333), and (1,0.4). At 0.0, the BrushInfo point list became empty. After moving to -0.4, only two default endpoints were present: approximately (0,0.2667) and (1,-0.4); the custom middle point was lost. Component-window screenshots show the selected setting and scale states.
- Affected Workflow and User Impact: Crossing zero during a Pressure-dynamics adjustment destroys a custom point in the live brush curve, so the artist must rebuild the intended dynamics. Persistence after saving a brush was not assessed.
- Reproducibility: Consistently reproducible

### BUG-009: An attached brush paints a stroke even when input pressure is zero

- Environment and Preconditions: The fixed MyPaint 2.1.0-alpha build runs on Ubuntu 22.04.3. Use the exact b000.myb brush in issue #863's brushes.zip, a fresh tiled surface, and the installed lib.brush.Brush interface. A fresh BrushInfo.load_defaults() brush is the normal control. The check drives brush strokes through the installed engine, not a physical tablet.
- Steps to Reproduce:
  1. Download issue #863 brushes.zip, verify the archive, and load b000.myb into installed BrushInfo/Brush.
  2. On a fresh surface, send 61 stroke_to samples from x=40 to x=160 at y=100 with pressure=0.0 and 0.02-second intervals; save the surface PNG and count nontransparent pixels.
  3. Repeat after setting this brush's stroke_threshold base value to 0.5. Repeat the zero-pressure trajectory with installed BrushInfo.load_defaults() as control.
  4. Run both brushes once more with pressure=0.5 to verify that the same rendering/output route can paint normally.
- Expected Behavior: A brush stroke made entirely with zero pressure should leave a blank surface. In particular, increasing Stroke Threshold should prevent unintended low-pressure paint.
- Basis for Expected Behavior: Issue #863 supplies the exact brush archive and reports painting without a click or pen pressure, including the ineffective Stroke Threshold adjustment. The installed default brush leaves the matched zero-pressure surface blank, and both brushes paint at positive pressure.
- Actual Behavior: The attached brush produced 418 nontransparent pixels over a 142-by-58-pixel bounding region at pressure 0.0. Setting stroke_threshold to 0.5 produced the same PNG hash and 418-pixel result. The default brush yielded a blank 1-by-1 output with zero nontransparent pixels at pressure 0.0. At pressure 0.5 the attached and default brushes produced 1,451 and 1,720 nontransparent pixels, respectively.
- Affected Workflow and User Impact: An artist using this brush can create unintended marks while moving a hovering pen.
- Reproducibility: Consistently reproducible

### BUG-010: The footer color picker loses hue when sampling gray, changing the next saturation adjustment

- Environment and Preconditions: Run the installed fixed MyPaint 2.1.0-alpha application on Ubuntu 22.04.3/Xorg with an 80×80 #808080 painted layer and a blue HSV(0.62,1,1) brush. This supported-interface check uses the actual rendered canvas pixel and installed footer ColorPickingGrabPresenter. Only the pointer-device locator is substituted to return that canvas widget and coordinate. Reproduced in the fixed installed application with the same gray canvas sample and matched picker control.
- Steps to Reproduce:
  1. Start the fixed installed application with a disposable profile, load an 80×80 #808080 layer, and sample the actual canvas at model (40,40); confirm the sampled color is #808080.
  2. Set the brush to HSV(0.62,1,1). Pass the sampled color through the installed canvas ColorPickMode.get_new_color route, then invoke the installed Purer action; record brush HSV.
  3. Reset the brush to HSV(0.62,1,1). Give the installed footer ColorPickingGrabPresenter the same real canvas widget/coordinate via a temporary device-locator substitution and call picking_update, then invoke Purer; record brush HSV.
- Expected Behavior: Both picker routes should retain the previous blue hue when sampling an achromatic pixel. Raising saturation after the gray sample should recover a blue tint.
- Basis for Expected Behavior: Issue #838 explicitly asks to preserve the prior brush hue for achromatic canvas picks because later color-wheel and saturation adjustments need it. The installed canvas picker already preserves hue in the matched route, and issue comments favor trying this behavior.
- Actual Behavior: The real canvas sample was #808080. Starting at hue 0.62, the canvas picker yielded HSV(0.62,0,0.50196) and Purer yielded HSV(0.62,0.08,0.50196). The footer presenter yielded HSV(0,0,0.50196) from the same pixel; Purer then yielded HSV(0,0.08,0.50196), changing the resulting tint to red.
- Affected Workflow and User Impact: An artist who samples a neutral tone with the footer picker and then increases saturation loses the intended blue hue and gets a red tint. The observed defect is limited to the installed footer presenter interface.
- Reproducibility: Consistently reproducible

### BUG-011: A damaged autosave thumbnail replaces the recovery prompt with a programming error

- Environment and Preconditions: Installed fixed MyPaint 2.1.0-alpha on Ubuntu 22.04.3 GNOME/Xorg. Copy an actual MyPaint-generated autosave (stack.xml, painting data, settings, mimetype and thumbnail) into separate disposable XDG cache/config roots. Corrupt only the target thumbnail; all seven other backup files remain byte-identical to the valid control. Each route starts the installed application as a fresh process.
- Steps to Reproduce:
  1. Copy the same genuine eight-file MyPaint autosave into control and target `XDG_CACHE_HOME/mypaint/doc.qa-real/autosave` directories. Check SHA256 equality for all files, then replace only the target `Thumbnails/thumbnail.png` bytes with damaged content.
  2. Launch the installed MyPaint executable with a disposable config and the control XDG cache. Observe the startup recovery dialog and its 64×64, one-layer backup entry.
  3. Launch a separate installed MyPaint process with a disposable config and the target XDG cache. Observe the startup window and capture the application log.
  4. For a path-level check, call the installed recovery Presenter against both copied caches; compare the list rows and the `run(startup=True)` result.
- Expected Behavior: A damaged auxiliary preview should not prevent MyPaint from presenting an otherwise intact automated backup for recovery at startup. A missing preview fallback or a clear recoverable warning would preserve access to the backup.
- Basis for Expected Behavior: Issue #1207 reports the same unrecognized-image error while startup recovery scans an autosave thumbnail. The matched control uses a genuine backup written by this fixed MyPaint deployment and displays the normal “Recover interrupted work?” dialog. The target has identical painting, metadata and settings files; only its preview differs.
- Actual Behavior: Control startup displayed “Recover interrupted work?” with one 64×64, one-layer backup. Target startup displayed “Bug Detected” instead. Its log traces `application._at_application_start → Presenter.run(startup=True) → _reload_liststore → AutosaveInfo.new_for_path → lib.pixbuf.load_from_file`, ending in `gdk-pixbuf-error-quark: Unrecognized image file format (3)`. The installed recovery-list component returned one control row but raised on the target, leaving zero rows.
- Affected Workflow and User Impact: An artist with an otherwise intact automated backup but damaged preview sees a programming-error dialog instead of the backup recovery choice at startup, delaying access to unsaved painting work. The copied backup was not actually restored, so this result does not assess painting-data recovery after manually bypassing the preview.
- Reproducibility: Consistently reproducible

### BUG-012: Adding Russian as a secondary XKB layout disables the B brush chooser shortcut

- Environment and Preconditions: Use the fixed installed MyPaint 2.1.0-alpha build on Ubuntu 22.04.3 GNOME/Xorg. The original XKB map is `us,us`; compare it with `us,ru` while US remains the first layout. Launch a separate fresh MyPaint process with a disposable profile in each case. The installed action definition binds B to “Change Brush…”. The desktop XKB map must be restored after the test. Reproduced with independent fixed-app desktop launches, a matched XKB control, actual XTest B presses, visual screenshots, GDK key translation and verified layout restoration. The single-Russian layout also fails to open the chooser, while a single-US layout opens it.
- Steps to Reproduce:
  1. Record the current XKB layout list and start fixed MyPaint under `us,us` with a disposable profile. Activate its main window, position the pointer over the canvas, press B once, and capture the chooser screenshot.
  2. Close that disposable process. Set the XKB layout list to `us,ru` with US first, start a separate fixed MyPaint process with a disposable profile, activate its main window, and press B once at the same pointer location. Capture the target screenshot.
  3. Compare the desktop results. Query GDK translation of physical B keycode 56 for XKB groups 0 and 1 under `us,ru`; restore the exact original `us,us` map after the check.
  4. For the single-layout variant, start a fresh fixed-pin session with single US layout, press B and confirm the chooser; close it, switch to single Russian layout, press the same keycode and inspect the canvas.
- Expected Behavior: The B accelerator should open the quick brush chooser while US is the first layout regardless of whether a second Cyrillic layout is configured.
- Basis for Expected Behavior: The fixed MyPaint action definition labels B as “Change Brush…” and the `us,us` desktop control opens the chooser. Issue #974 reports shortcut failures with non-Latin layouts; later PR #1327 identifies the fixed-pin hard-coded group lookup as the behavior to change. The patch is a lead, while the fixed-build desktop comparison supplies the actual defect evidence.
- Actual Behavior: With `us,us`, B opened the floating Classic brush chooser. With `us,ru`, B left the canvas unchanged and no chooser appeared in the target screenshot. On that XKB map, physical keycode 56 translates to `b` in group 0 but `Cyrillic_i` in group 1; fixed `gui/keyboard.py` requests group 1. Both fresh app processes remained alive during capture and the original map was restored. In the single-Russian target, the same keycode left only the canvas visible, while single-US control opened the chooser.
- Affected Workflow and User Impact: Installing Russian as a secondary keyboard layout disables this quick-brush shortcut even while US is first, interrupting keyboard-driven brush selection. The result is limited to the B action under these two XKB maps.
- Reproducibility: Consistently reproducible

### BUG-013: Dragging a Brush Dynamics endpoint downward reverses the graph output axis

- Environment and Preconditions: Use the fixed installed MyPaint 2.1.0-alpha build on Ubuntu 22.04.3. Run its actual BrushEditorWindow in standalone component mode, select Basic > Radius, and expand the Pressure curve. Begin with brush mapping endpoints (input 0, output +0.25) and (input 1, output +0.75); the editor magnitude is +0.75. This check covers the GTK editor component, not the full application Brush menu or saved brush files. Observed on the fixed installed GTK editor with an actual XTest drag and matched before/after component screenshots; the press, motion and release events were logged by the curve widget.
- Steps to Reproduce:
  1. Open the installed BrushEditorWindow component and set the Radius / Pressure mapping to the two endpoints above. Observe the output axis labels and current magnitude.
  2. Drag the rightmost curve point from the graph top toward the bottom with an actual pointer press, motion, and release, crossing below the left point.
  3. Compare the graph labels, drawn slope, BrushInfo endpoint values and magnitude before and after the drag; trigger a redraw to see whether the state persists.
- Expected Behavior: The output axis should keep its positive-up orientation as the endpoint crosses below the other point, so a downward drag produces a descending visible curve and consistent output labels.
- Basis for Expected Behavior: Issue #463 describes the exact rightmost-endpoint drag and unexpectedly inverted output y-axis. A maintainer says the behavior has long bothered them and another suggests removing the flip; the fixed editor control supplies the actual initial orientation.
- Actual Behavior: Before the drag, the output axis ran from +0.75 at top to -0.75 at bottom and the line rose toward input 1. The XTest drag delivered press, motion and release to the curve and changed the right endpoint from +0.75 to -0.60. The editor then changed magnitude to -0.60, labeled the top -0.60 and bottom +0.60, and drew a rising line even though the endpoint moved down. The reversed labels and slope persisted after redraw.
- Affected Workflow and User Impact: An artist editing a pressure mapping sees the output scale reverse mid-drag, so the graph visually suggests an opposite response and makes further curve adjustments error prone. No saved-brush or full-application menu behavior is claimed.
- Reproducibility: Consistently reproducible

### BUG-014: A saved Scratchpad painting appears blank after startup until the same file is reopened

- Environment and Preconditions: Use the fixed installed MyPaint 2.1.0-alpha build on Ubuntu 22.04.3 GNOME/Xorg with a disposable profile. Create a real scratchpad .ora containing a 137×109 opaque blue image layer; its stored layer/frame bbox is 192×128 due to tile rounding. Save the file and remember it as `scratchpad.last_opened_scratchpad`. Keep the Scratchpad dock visible. The test uses the actual installed desktop and FileHandler. Each target/control pair has matching file, bbox, frame and dock size, with raw viewport coordinates and desktop screenshots.
- Steps to Reproduce:
  1. Launch fixed MyPaint with the saved profile and scratchpad ORA. Wait for startup, reveal the Scratchpad dock and let it settle to 233×179. Record the visible content and the scratchpad center in model coordinates.
  2. Within the same process, reopen the same ORA via the Scratchpad open path, without changing its bytes or dock geometry. Record the content and center again.
  3. Repeat the fresh launch and reopen comparison with the same profile and ORA to confirm the behavior.
- Expected Behavior: The blue scratchpad painting should be visible at startup in the same centered view obtained by reopening the identical file.
- Basis for Expected Behavior: Issue #597 describes scratchpad content moving on restart. Its follow-up discusses recentering before dock layout completes; a maintainer notes the timing of `open_scratchpad()` relative to GUI initialization. The installed manual reopen is a direct control for the intended visible content, and the saved ORA retains the painting data.
- Actual Behavior: On fresh launch, the Scratchpad dock was blank despite loading the ORA and reporting bbox (0,0,192,128). Startup center-model was (212.5,153.5). Reopening the byte-identical file in the running app displayed the blue painting, with center-model (95.5,63.5). The dock allocation stayed 233×179; no painting data changed.
- Affected Workflow and User Impact: An artist can believe their saved scratchpad reference has disappeared after restarting MyPaint and cannot see it until manually reopening the file.
- Reproducibility: Consistently reproducible

### BUG-015: Saving a palette without its .gpl extension silently overwrites an existing palette

- Environment and Preconditions: Use the fixed installed MyPaint 2.1.0-alpha build on Ubuntu 22.04.3 GNOME/Xorg. In a disposable writable folder, create an existing valid red GIMP palette named `without_extension.gpl`; prepare a different blue palette for saving. This check calls the installed `gui.colors.paletteview.palette_save_via_dialog` component and clicks its real GTK Save button with XTest. It does not click the full desktop palette-editor Save menu.
- Steps to Reproduce:
  1. Open MyPaint’s palette save chooser for the blue palette, set the folder to the disposable directory, type `without_extension` (no suffix), and click Save. Inspect the chooser response and the existing `without_extension.gpl` bytes.
  2. For a matched control, create an equivalent existing red file named `with_extension.gpl`, type that full filename in the same chooser and click Save. Observe the overwrite dialog, choose Cancel, and compare the file hash.
- Expected Behavior: If the destination palette already exists, MyPaint asks for confirmation before replacing it, regardless of whether the user types `.gpl` or MyPaint adds the extension.
- Basis for Expected Behavior: The installed GTK chooser explicitly enables overwrite confirmation. Both pre-existing files are valid GPL palettes. The installed code itself notes that its post-dialog name change can overwrite without prompting; the full-extension control demonstrates the normal confirmation contract.
- Actual Behavior: Typing `without_extension` returned success and silently rewrote the existing `without_extension.gpl` from a red palette (SHA256 60c61c16…) to the blue palette (fd21c298…). No confirm-overwrite signal or warning appeared. Typing `with_extension.gpl` emitted confirm-overwrite and displayed “A file named … already exists. Do you want to replace it?”; after Cancel the control hash stayed 825a239a….
- Affected Workflow and User Impact: A user who omits the extension can lose an existing palette without any replacement warning. The test used disposable files and proves the installed save-dialog component path, not a click through the complete desktop palette editor.
- Reproducibility: Consistently reproducible

### BUG-016: The resized Background chooser returns to its default size after restarting MyPaint

- Environment and Preconditions: Use the fixed installed MyPaint 2.1.0-alpha build on Ubuntu 22.04.3 GNOME/Xorg and a disposable profile. Open the actual Background chooser window; its initial size in this environment is 641×329. The probe requests an 800×700 GTK window resize and records actual window allocations and screenshots.
- Steps to Reproduce:
  1. Launch MyPaint with a disposable profile and show the Background chooser. Record its size; resize the chooser to 800×700.
  2. Hide and reopen the chooser in the same process. Confirm that it is still 800×700, then save the GUI configuration and exit.
  3. Launch a new installed MyPaint process with the same profile, reopen the Background chooser and record its size.
- Expected Behavior: The user-selected 800×700 chooser size survives a normal configuration save and a fresh application launch, as it survives closing and reopening the chooser in the same session.
- Basis for Expected Behavior: Issue #454 reports this exact Background chooser size reset; a maintainer reproduced it on Linux. The same-process reopen is a direct control showing that the resize is accepted. The application saves its GUI configuration to the tested profile before the fresh launch.
- Actual Behavior: The chooser measured 641×329 initially, 800×700 after resize and 800×700 after same-process reopen. A separate process using the saved profile reopened it at 641×329. The profile settings file was written, but its workspace layout contains no Background chooser geometry.
- Affected Workflow and User Impact: Users who enlarge the chooser to see more background patterns must repeat the resize after every restart. The observation concerns this chooser.
- Reproducibility: Consistently reproducible

### BUG-017: Erasing untouched transparent canvas expands PNG export with empty pixels

- Environment and Preconditions: Use the fixed installed MyPaint 2.1.0-alpha build on Ubuntu 22.04.3 GNOME/Xorg. Work in a fresh disposable document with no active frame. Paint one short normal stroke around canvas coordinates (350–420,300); leave the distant area (1050–1120,650) untouched and transparent. The test drives real XTest pointer strokes and the installed Eraser mode action, then calls the installed Document.save_png interface. Compare the opaque and transparent PNG exports before and after the XTest strokes using their bounds and alpha-pixel values.
- Steps to Reproduce:
  1. Draw the short normal stroke and save an ordinary PNG and an alpha PNG as controls. Record the document and layer bounds and alpha pixel extent.
  2. Switch to Paint Mode: Eraser, confirm it is active, and draw a separate eraser stroke entirely on the distant untouched transparent area.
  3. Save ordinary and alpha PNGs again through the same installed save route. Compare dimensions and the nonzero-alpha region with the controls.
- Expected Behavior: A blank-area eraser stroke removes no painted pixels and should leave the image’s export bounds and PNG dimensions unchanged.
- Basis for Expected Behavior: Issue #933 reports large blank borders on saved images; a maintainer discussion identifies Eraser mode as a way to expand the canvas despite adding no color. The identical before/after alpha-pixel control proves the erased area contributes no visible painting content, so its inclusion in export bounds has no content basis.
- Actual Behavior: The control PNG was 256×256, with document bounds Rect(256,256,256,256). After the blank-area erase, it was 1024×512, with bounds Rect(256,256,1024,512). Both alpha PNGs had the same nonzero-alpha bbox (93,2,171,92) and 5,687 nonzero-alpha pixels; the entire original control region was byte-identical and the added far region was fully transparent.
- Affected Workflow and User Impact: A stray eraser drag over empty canvas can create large transparent or background-filled margins on exported images and change their dimensions without changing the drawing.
- Reproducibility: Consistently reproducible

### BUG-018: A docked brush panel remains collapsed after shrinking and restoring the main window

- Environment and Preconditions: Use the fixed installed MyPaint 2.1.0-alpha build on Ubuntu 22.04.3 GNOME/Xorg. In a disposable app process, dock Classic brushes above Layers in the right sidebar. Size the main GTK window to 1400×900; the brush widget measures 338 px high and its divider position is 377 px. The probe uses actual GTK window resize/allocations and desktop screenshots, not a pointer drag on the window edge.
- Steps to Reproduce:
  1. With both docked panels visible, record the 1400×900 main window, 338 px brush panel and 377 px divider.
  2. Resize the main window to 1400×500 and record the brush panel and divider.
  3. Resize the main window back to 1400×900 without changing panel order. Compare the brush panel height and divider with the initial view.
- Expected Behavior: Restoring the main window dimensions restores the prior brush-list height or proportion, leaving the brush collection as accessible as before the temporary shrink.
- Basis for Expected Behavior: Issue #298 clarifies that a main-window shrink followed by expansion leaves a docked brush list compressed. The initial and restored views have identical window dimensions and panel arrangement, so the initial 338 px panel is a direct size control.
- Actual Behavior: At 1400×500 the Classic brush widget fell to 46 px high and its divider moved to 85 px. After restoring the main window to 1400×900, both measurements remained 46/85 instead of returning to 338/377. The Layers panel grew from 412 to 704 px and the brush list showed only one row.
- Affected Workflow and User Impact: A brief window resize can hide most brush presets until the user manually drags the sidebar divider back.
- Reproducibility: Consistently reproducible

### BUG-019: A persisted null point in the pressure curve raises a startup programming error

- Environment and Preconditions: Use the fixed installed MyPaint 2.1.0-alpha+git.e1c9305 on Ubuntu 22.04.3 GNOME/Xorg. Prepare two disposable profiles by copying the same valid settings.json. Set input.global_pressure_mapping to five ordered numeric [x,y] pairs in the control. In the target, insert one JSON null between the third and fourth pairs, matching the concrete malformed point in issue #1271. Both settings files are valid JSON; the source of the original null value is unknown. Start each profile in a fresh application process. Inspect its desktop state and log after five seconds, within an 11-second process lifetime.
- Steps to Reproduce:
  1. Start the installed MyPaint executable with -c pointing at the valid-control profile. After five seconds, record the main window and log.
  2. Start the same executable with -c pointing at the null-target profile. After five seconds, record the desktop, Bug Detected window and log.
  3. Compare the input.global_pressure_mapping values, the GUI state and the exception trace from both runs.
- Expected Behavior: A stored pressure preference with one malformed point should be rejected or recovered without interrupting startup; the user should be able to open a painting session.
- Basis for Expected Behavior: Issue #1271 includes a real saved pressure-mapping list containing a null point and the exact TypeError in _apply_pressure_mapping_settings. The matched numeric curve starts normally on the same fixed build.
- Actual Behavior: The numeric control displayed the MyPaint main window with no traceback. The null target displayed a modal Bug Detected dialog. Its log ends at gui/application.py:598 while unpacking the curve with TypeError: cannot unpack non-iterable NoneType object.
- Affected Workflow and User Impact: A profile containing this persisted point cannot start a normal painting session until its pressure setting is repaired or reset. This QA does not claim that the current UI creates the null point, nor that the later segfault in the source is reproduced.
- Reproducibility: Consistently reproducible

### BUG-020: The first click on a palette swatch changes its highlight but leaves the active brush color unchanged

- Environment and Preconditions: Use the fixed installed MyPaint 2.1.0-alpha+git.e1c9305 on Ubuntu 22.04.3 GNOME/Xorg. Open its built-in dockable Palette panel in a fresh process with a saved black (#000000) brush color. The Cadium-yellow (#fce820) swatch is present. A second fresh profile starts at Prussian blue (#003153) as a scope control. The source black-only qualification does not hold for this fixed-build route.
- Steps to Reproduce:
  1. Activate the MyPaint main window and expose the built-in Palette panel. Confirm the saved initial brush color and the yellow swatch at index 12.
  2. Click the yellow swatch once. Inspect its highlighted border and the current brush color/HSV.
  3. Click the same swatch a second time. Inspect the color/HSV again. Repeat the same two clicks in a fresh process using the nonblack profile.
- Expected Behavior: One click on a nonempty palette swatch selects that swatch as the active brush color, so the next brush stroke uses that color.
- Basis for Expected Behavior: The PaletteView contract states that palette entries can be clicked to select their colors; issue #1159 describes a first-click selection that changes the border without changing the drawing color.
- Actual Behavior: Both clicks reached the GTK event box. The first real GTK click selected/highlighted yellow index 12, but the brush color remained #000000 and ColorManager.set_color was not called. The second click set #fce820 and changed brush HSV. A fresh #003153 profile showed the same first-click failure and second-click success.
- Affected Workflow and User Impact: The user must click the swatch twice before the active brush color changes. A user who immediately paints after the first click keeps the old brush setting. This check observed brush HSV and the on-screen color strip, not a sampled painted stroke.
- Reproducibility: Consistently reproducible

### BUG-021: Undo removes the previous layer operation instead of a newly selected document background

- Environment and Preconditions: Use the fixed installed MyPaint 2.1.0-alpha+git.e1c9305 on Ubuntu 22.04.3 GNOME/Xorg. Start from a fresh document with one layer and its default patterned background. Use a valid 64x64 solid red pixbuf as a background selection. This check calls the installed BackgroundWindow component and Document Undo interface. Reproduced on the fixed installed BackgroundWindow and Document interfaces with two fresh disposable app processes. Both initial states, layer counts, background tile pixels, Undo depths and returned command types are recorded.
- Steps to Reproduce:
  1. Add a new painting layer so the document has two layers and one AddLayer command in its Undo stack.
  2. Set a solid red background through BackgroundWindow.set_background, the component used by the Background chooser. Inspect the document background tile pixel and confirm it changes to red.
  3. Invoke Document.undo once and inspect the layer count, background tile and returned command. Repeat the layer-add/Undo sequence without changing the background in a fresh control document.
- Expected Behavior: Undo should reverse the most recent user document change, restoring the previous background while retaining the layer added before the background selection.
- Basis for Expected Behavior: The complete issue #521 explicitly says user background selection should be undoable like other user actions, distinguishing it from automatic background reset on File > New. The installed component is the document-background action path.
- Actual Behavior: The red target changed the background tile to [32768,0,0,32768], but Undo depth stayed at one with AddLayer on top. Undo removed the added layer (two layers to one) while the red background remained. The fresh no-background-change control correctly undid its layer addition.
- Affected Workflow and User Impact: A user who changes the background and then presses Undo cannot restore the previous background; the previous layer edit is reversed instead. This can unexpectedly remove an earlier document change.
- Reproducibility: Consistently reproducible

### BUG-022: A day-old autosave activity marker hides a valid backup from recovery

- Environment and Preconditions: Use the fixed installed MyPaint 2.1.0-alpha+git.e1c9305 on Ubuntu 22.04.3 GNOME/Xorg. Copy a genuine MyPaint autosave with one 64x64 layer into two disposable cache directories. Each cache has an active marker; set its mtime to one hour ago for the control and one day plus five seconds ago for the target. Use the installed recovery components and fresh MyPaint desktop processes to inspect backup discovery. The eight-file backups have identical content; only active-marker mtime differs. The observed result concerns the backup listing before any restore action.
- Steps to Reproduce:
  1. Keep all eight autosave content files byte-identical in the two caches; verify their SHA256 and valid one-layer metadata.
  2. Set the two active-marker mtimes as above, then call installed AutosaveInfo.new_for_path for each backup.
  3. Run the installed recovery Presenter._reload_liststore against each disposable cache and compare cache_in_use and visible recovery row counts.
  4. Start the fixed installed MyPaint normally with each cache and a fresh profile. Compare whether the Recover interrupted work? dialog lists the backup.
- Expected Behavior: Both stale caches should be eligible for recovery. An activity marker older than one day cannot mean another instance is currently updating the document.
- Basis for Expected Behavior: The fixed source declares a ten-second cache update interval and skips a backup only when its activity marker indicates a live instance. Its age check uses timedelta.seconds, which drops whole days.
- Actual Behavior: The one-hour control was valid, cache_in_use=false, and produced one recovery row. The byte-identical day-plus-five-seconds target was also valid but cache_in_use=true and produced zero rows. The fixed implementation compares the day-wrapped seconds remainder (about five) against thirteen seconds. At real desktop startup, the hour-old control showed Recover interrupted work? with the 64x64 one-layer backup; the day-old target showed only the MyPaint main window.
- Affected Workflow and User Impact: A recoverable backup can be hidden during the short window just after each whole-day anniversary of its last activity. A user may conclude unsaved work is gone even though the backup remains intact.
- Reproducibility: Consistently reproducible

### BUG-023: A day-old backup is labeled seconds old in the recovery list

- Environment and Preconditions: Use fixed installed MyPaint 2.1.0-alpha+git.e1c9305 on Ubuntu 22.04.3 GNOME/Xorg. Copy a genuine MyPaint eight-file, 64x64, one-layer autosave into disposable cache/config roots. Leave cache active markers absent. Set only the stack.xml modification time to one hour ago or one day plus five seconds ago. Start a fresh MyPaint desktop process for each isolated profile, using identical autosave content. Inspect the backup listing before any restore action.
- Steps to Reproduce:
  1. Verify all eight backup content files have matching SHA256 in the one-hour and day-old caches; record the exact stack.xml mtimes.
  2. Start a fresh installed MyPaint process with the one-hour cache and note the recovery row age label.
  3. Start another fresh process with the day-old cache and compare its recovery row age label.
  4. For a same-window comparison, place both byte-identical backups under separate doc.* cache directories and start a third fresh process; compare row order, labels and measured file ages.
- Expected Behavior: The recovery dialog should display the full elapsed age of each backup, including days. A backup more than one day old must not be labeled as updated seconds ago.
- Basis for Expected Behavior: The dialog calls AutosaveInfo.get_description for each backup and the fixed fmt_time_period_abbr formatter supports day values. The actual source passes timedelta.seconds, which omits complete days from the elapsed time.
- Actual Behavior: The one-hour control displayed “Backup updated 1h0m ago”. The one-day-plus-five-seconds target displayed “Backup updated 6s ago” even though its stack.xml was over 86,410 seconds old. With both backups in one recovery list, the newer one-hour backup appeared first and the older day-old backup appeared second but was still labeled “6s ago”. Both rows were available for recovery.
- Affected Workflow and User Impact: The false age can make an older backup look like the most recent recovery point when an artist chooses among backups of unsaved work.
- Reproducibility: Consistently reproducible

### BUG-024: A failed Save As to an existing file still replaces its document association and preview

- Environment and Preconditions: Use the fixed installed MyPaint 2.1.0-alpha+git.e1c9305 on Ubuntu 22.04.3 GNOME/Xorg. Start with no current filename and two byte-identical copies of a valid ORA in disposable folders. Keep one folder writable as a control; make the other folder and its existing file unwritable to the MyPaint process. Check recent-file membership and cached-thumbnail bytes after the failed save. Only the error-dialog callback was intercepted.
- Steps to Reproduce:
  1. Using the installed FileHandler.save_file interface, save the current document over the writable existing ORA. Record target SHA256, lastsavefailed, current filename, recent-file membership and cached thumbnail before and after.
  2. Reset FileHandler.filename to None and repeat against the byte-identical existing ORA in the unwritable folder. Record the same fields and the Save failed dialog arguments.
  3. Compare whether the old ORA bytes changed, whether the failed path became the active filename, and whether a new thumbnail/recent-file entry was written despite failure.
- Expected Behavior: A failed save must leave the existing file intact and keep the current document unassociated with that failed target. Its cached preview and recent-file metadata should continue to describe the existing file, not unsaved new content.
- Basis for Expected Behavior: The installed save operation reports lastsavefailed=true and a Save failed error for the permission-denied target, establishing that no new document was written. The fixed source then tests only os.path.isfile(filename), which is true because the old target already exists, before setting filename and publishing recent/thumbnail metadata.
- Actual Behavior: The writable control changes ORA SHA256 dd788813… to b56d3102…, sets the current filename and reports success. The unwritable target retains SHA256 dd788813…, reports lastsavefailed=true and a permission-denied Save failed message, yet FileHandler.filename becomes the failed path, RecentManager adds it and the cached thumbnail SHA256 changes from f0a92d3d… to 3e14535e…. The unchanged ORA contains a blue 192x128 thumbnail while the new cache image reflects the current blank canvas.
- Affected Workflow and User Impact: After a failed Save As, users can see an unchanged older file presented as the current document with a preview of work that was never written. A later Save would address the failed path rather than an unassociated document.
- Reproducibility: Consistently reproducible

### BUG-025: Deleting a read-only recovery backup silently destroys its contents but leaves a valid-looking entry

- Environment and Preconditions: Use fixed installed MyPaint 2.1.0-alpha+git.e1c9305 on Ubuntu 22.04.3 GNOME/Xorg. Copy a genuine recoverable eight-file autosave to two disposable cache roots. Keep one autosave directory writable. Set only the other autosave directory itself to mode 0555, leaving its data and Thumbnails subdirectories writable. Reproduced in the fixed installed GUI callback using actual filesystem permissions and an authentic autosave, with an identical-content writable control. The selected AutosaveInfo was supplied to the callback by a test hook.
- Steps to Reproduce:
  1. Confirm both copies have identical file hashes, one layer, and one visible recovery row.
  2. Select and delete the writable control through the installed recovery Presenter callback; record remaining files and rows.
  3. Select and delete the mode-0555 target through the same callback; record remaining files, rows, validity classification, logs, and error-dialog calls.
- Expected Behavior: If the backup root cannot be deleted, MyPaint should preserve the recoverable backup or clearly report partial failure. It should not silently remove its content and continue to present the entry as valid.
- Basis for Expected Behavior: The backup is initially a valid, visible eight-file MyPaint autosave. The fixed callback calls shutil.rmtree with ignore_errors=True and then unconditionally logs deletion success and reloads the list; the real filesystem can remove files inside writable child directories but cannot remove those child directories from a 0555 parent.
- Actual Behavior: The writable control disappears completely and the recovery list becomes empty. The mode-0555 target retains only stack.xml and mimetype: its six thumbnail/data/settings files are gone, yet the recovery list still has one row, AutosaveInfo.valid remains true and reports one layer. The installed callback logs Deleted successfully and calls no error dialog.
- Affected Workflow and User Impact: Trying to clear an old backup can irreversibly remove its painting data while leaving a plausible recovery entry and no failure notice.
- Reproducibility: Consistently reproducible

### BUG-026: Adding an empty layer records an unused brush color as recently painted

- Environment and Preconditions: Use fixed installed MyPaint 2.1.0-alpha+git.e1c9305 on Ubuntu 22.04.3 GNOME/Xorg with a fresh profile and blank document. The color history has five default entries. Choose a new color absent from history, such as #f00bad, without making a brushstroke. Reproduced in the fixed installed GUI component with an in-process selection-only control and a real nonpainting Add Layer model command. No physical color-picker click, layer-button click or history popup screenshot was tested.
- Steps to Reproduce:
  1. Inspect BrushColorManager.get_history on the fresh document.
  2. Set the new brush color and inspect history again before any document command; confirm it is unchanged.
  3. Add one blank painting layer through the installed Document.add_layer interface and inspect history, layer count and unsaved painting time.
- Expected Behavior: A history explicitly described as previously painted colors should not record the newly chosen color or evict an earlier entry until that color is used for painting.
- Basis for Expected Behavior: The fixed ColorManager docstring defines a short history of previously painted colors, while BrushColorManager pushes color on input_stroke_ended and also on every flushing sync_pending_changes callback. Document.do invokes that sync before Add Layer despite no painting.
- Actual Behavior: Selection alone leaves the five entries unchanged. After Add Layer, #f00aad appears as the newest entry and #ee3333 disappears; layer count rises from one to two and unsaved painting time is still zero. The slight hex difference reflects the brush HSV roundtrip, not a painted stroke.
- Affected Workflow and User Impact: Organizing layers after choosing colors can displace a useful recently painted color from the five-slot picker history, making color recovery harder.
- Reproducibility: Consistently reproducible

### BUG-027: Saving an existing Scratchpad skips a new layer when no painting time accrued

- Environment and Preconditions: Use fixed installed MyPaint 2.1.0-alpha+git.e1c9305 on Ubuntu 22.04.3 GNOME/Xorg. Start from two byte-identical valid one-layer Scratchpad ORAs. Load each into the Scratchpad model and add one blank layer without painting. Use the fixed installed Scratchpad/FileHandler component interfaces, with a forced-write control and fresh reload of each output. This is a component-level route; physical Scratchpad menu interaction and full application restart were not tested.
- Steps to Reproduce:
  1. Confirm each copy starts with the same SHA256 and one layer; add a second blank layer and note unsaved_painting_time remains zero.
  2. Call the installed FileHandler.save_scratchpad interface normally on the first existing ORA, then compare its SHA256 and reload it in a new Document.
  3. Repeat the same edit on the matched ORA but pass export=True to force a write; compare file SHA256 and reloaded layer count.
- Expected Behavior: Ordinary Scratchpad Save should persist the newly added layer even when the edit has no brushstroke time.
- Basis for Expected Behavior: Adding a layer changes the document structure and should survive a save/reload. The fixed FileHandler.save_scratchpad condition only writes an existing file when unsaved_painting_time is nonzero or export=True, omitting structural edits.
- Actual Behavior: The ordinary-save ORA remains at SHA256 dd788813… and reloads with one layer, although the in-memory Scratchpad has two. The forced-export control changes to SHA256 db9aed45… and reloads with two layers. Both edits leave unsaved_painting_time at zero.
- Affected Workflow and User Impact: Artists organizing scratchpad content into layers can lose that organization without any save failure message when the existing scratchpad is later reopened.
- Reproducibility: Consistently reproducible

### BUG-028: File > New discards an unsaved layer edit without a confirmation prompt

- Environment and Preconditions: Use fixed installed MyPaint 2.1.0-alpha+git.e1c9305 on Ubuntu 22.04.3 GNOME/Xorg. Open a real saved one-layer ORA on the main canvas, add a second blank layer, and do not paint; unsaved_painting_time remains zero. Confirmed on the fixed installed main-canvas FileHandler and real ORA, with a real GTK cancel-dialog control.
- Steps to Reproduce:
  1. Load the saved ORA through the installed FileHandler and add a blank layer. Record that the in-memory document now has two layers but the original ORA is still a one-layer file.
  2. Invoke FileHandler.new_cb, the File > New action callback, and check whether a confirmation is shown and whether the second layer survives.
  3. As a confirmation-path control, set unsaved_painting_time to 10 seconds on the same document, call the installed confirmation method with a real GTK dialog, and choose Cancel; then restore the original time before the New test.
- Expected Behavior: The user should be warned before a New canvas discards an unsaved structural edit, as when substantial unsaved painting exists.
- Basis for Expected Behavior: The fixed confirm_destructive_action docstring promises protection against losing work, but its early return depends only on unsaved_painting_time. Adding a layer changes the in-memory document and leaves that counter at zero; the matched painting-time control confirms the dialog branch is otherwise reachable.
- Actual Behavior: With two in-memory layers and zero painting time, confirmation returned True without a dialog and New reset the document to one layer and no filename; the saved ORA hash remained dd788813…. At 10 seconds painting time, a real GTK confirmation dialog appeared and Cancel returned False.
- Affected Workflow and User Impact: A layer organization edit can vanish immediately when an artist starts a new canvas, without the usual warning that unsaved work will be discarded.
- Reproducibility: Consistently reproducible

### BUG-029: Save As writes OpenRaster despite an explicit JPEG format selection

- Environment and Preconditions: Use the fixed installed MyPaint 2.1.0-alpha+git.e1c9305 on Ubuntu 22.04.3 GNOME/Xorg. Start with a blank document and a writable destination folder. In the real GTK Save As chooser, select JPEG 90% quality in "Format to save as"; then manually enter a filename ending in .ora. Invoke the installed GTK FileChooserDialog component directly and submit it using an automated OK response.
- Steps to Reproduce:
  1. Open the installed FileHandler Save As chooser, select format index 7 (JPEG 90% quality), and enter control.jpg. Accept the GTK chooser and inspect the saved file signature.
  2. Repeat in a fresh chooser with the same selected format index 7, but enter mismatch.ora after making the JPEG selection. Accept and inspect the saved file signature and archive entries.
  3. Compare the output files with the JPEG selection recorded before each chooser run and the filename recorded at each accept event.
- Expected Behavior: An explicit JPEG selection should yield a JPEG, or the chooser should clearly reconcile the conflicting .ora filename with the selected format before saving.
- Basis for Expected Behavior: The chooser labels the combo "Format to save as" and explicitly offers JPEG 90% quality. The control proves that selection normally writes JPEG. The fixed Document.save contract chooses its serializer from the filename extension, while FileHandler.save_as_dialog does not reconcile a manually typed conflicting extension with the still-selected combo.
- Actual Behavior: Both cases selected format index 7 before their GTK chooser run. At accept, the recorded names were control.jpg and mismatch.ora. control.jpg was a JFIF JPEG beginning ff d8 ff; mismatch.ora began 50 4b 03 04 and was a valid OpenRaster ZIP containing mimetype, stack.xml and layer PNG files. Both saves reported success. Thus the earlier explicit JPEG selection did not determine the second file format.
- Affected Workflow and User Impact: An artist requesting a flattened JPEG can receive an ORA project instead, which may fail in a JPEG-only handoff or upload workflow while Save As reports success.
- Reproducibility: Consistently reproducible

### BUG-030: An English-first language preference selects Portuguese text instead of English

- Environment and Preconditions: Use the unmodified lib/i18n.py from fixed commit e1c9305a0f98a43e2cb0de970beadd5e49346319 and its Portuguese/Russian gettext catalogs. LANGUAGE=en:pt:ru:tr:th:en_US is the exact issue #389 order. Both checks are component-level; neither establishes a macOS or GTK desktop result.
- Steps to Reproduce:
  1. With the fixed installed-runtime lib/mypaint on Python's import path, import lib.i18n and set LANGUAGE=en:pt:ru:tr:th:en_US.
  2. Call the unmodified module's fixup_i18n_envvars(), then resolve 'Background' through gettext.translation('mypaint', localedir=the same runtime's share/locale, languages=LANGUAGE.split(':'), fallback=True).
  3. Repeat the gettext lookup with the matched order en:C:pt:ru:tr:th:en_US. Use the same pinned module and catalogs for both target and control.
- Expected Behavior: The first English preference should select MyPaint's source English before lower-priority Portuguese or Russian catalogs; the matching control yields 'Background'.
- Basis for Expected Behavior: Issue #389's full discussion explicitly identifies the English-first order and maintainer's en:C:pt:... fix. The pinned function documents C as the source-language fallback, and the same pinned catalogs and gettext lookup give a direct matched control.
- Actual Behavior: The fixed installed-runtime module produced en:pt:ru:tr:th:en_US:C. Its real catalogs translated 'Background' to Portuguese 'Fundo'; the matched en:C:pt:ru:tr:th:en_US control returned English 'Background'.
- Affected Workflow and User Impact: A user whose first preferred language is English can receive translated labels from a lower-priority language in code paths that use this LANGUAGE order and the available catalogs.
- Reproducibility: Consistently reproducible

### BUG-031: A pen stroke continues into the next hover after release outside the canvas

- Environment and Preconditions: Fixed MyPaint e1c9305a0f98a43e2cb0de970beadd5e49346319 on the Ubuntu desktop. Ubuntu/Xorg virtual pen.
- Steps to Reproduce:
  1. Release a virtual pressure pen outside the canvas, then return with zero-pressure hover; compare a fresh no-reentry control.
- Expected Behavior: After release, a zero-pressure hover should not paint a connecting line.
- Basis for Expected Behavior: The pen target/control share the same stroke path except for reentry, so painted extent at reentry height is unexpected.
- Actual Behavior: The reentry run recorded zero-pressure pen motion at y600 and expanded the painted model bbox to [-128,192,768,448]; the no-reentry control stayed [0,192,640,128]. The extra painted extent is at the reentry height. This is a virtual pen/Xorg reproduction, not a claim about the reporter's physical tablet.
- Affected Workflow and User Impact: The extra painted extent creates an unintended line when the pen returns to the canvas.
- Reproducibility: Consistently reproducible

### BUG-032: Separate virtual-pen strokes acquire short diagonal start dashes

- Environment and Preconditions: Fixed MyPaint e1c9305a0f98a43e2cb0de970beadd5e49346319 on the Ubuntu desktop. Ubuntu/Xorg virtual pen.
- Steps to Reproduce:
  1. Draw ten separate short vertical strokes with the installed digital brush and virtual pen, lifting between each; repeat with the same brush and XTEST mouse.
- Expected Behavior: Independent stroke boundaries should produce ten isolated marks.
- Basis for Expected Behavior: The application's own start/end notifications show ten separate pen strokes, and the same brush's mouse control produces isolated marks.
- Actual Behavior: The fixed-pin application identified the target as GDK_SOURCE_PEN, received 111 pen motion events and ten pen-sourced Button1 stroke starts plus ten ends, and saved bbox [192,256,1344,256]. The target PNG visibly has a short diagonal mark from the previous stroke toward the beginning of each subsequent vertical line despite independent application stroke boundaries. The same installed brush with ten separate mouse starts and ten ends saved bbox [192,256,1280,192] and ten isolated vertical lines with no inter-stroke marks. This reproduces the short-start-dash symptom in an Ubuntu/Xorg virtual-pen condition.
- Affected Workflow and User Impact: Short diagonal marks contaminate the start of repeated pen strokes.
- Reproducibility: Consistently reproducible

### BUG-033: A NAVONLY touchscreen drag invokes Color Pick instead of the mapped pan

- Environment and Preconditions: Fixed MyPaint e1c9305a0f98a43e2cb0de970beadd5e49346319 on the Ubuntu desktop. Linux/Xorg virtual touchscreen.
- Steps to Reproduce:
  1. In fresh fixed-pin sessions, set touch usage NAVONLY, map Button2 to PanViewMode for control or ColorPickMode for target, and deliver the same touchscreen drag.
- Expected Behavior: A navigation-only touch drag should pan without changing the brush color.
- Basis for Expected Behavior: The pan control delivered touch events and moved the view; the target delivered touch events but entered ColorPickMode and changed brush RGB.
- Actual Behavior: Control: 19 delivered touch-source canvas events entered PanViewMode, moved center from [924,458.5] to [690,405.5], and left bbox empty. Target: touch Button1 entered ColorPickMode, center stayed [924,458.5], bbox stayed empty, and brush RGB changed from [0,0.192,0.325] to background [0.936,0.945,0.900]. This reproduces the NAVONLY/Button2 picker conflict in the fixed Linux/Xorg build.
- Affected Workflow and User Impact: A navigation gesture samples canvas color instead of moving the view.
- Reproducibility: Consistently reproducible

### BUG-034: Mouse drawing stops after a virtual pen is removed

- Environment and Preconditions: Fixed MyPaint e1c9305a0f98a43e2cb0de970beadd5e49346319 on the Ubuntu desktop. Ubuntu/Xorg virtual pen and XTEST mouse.
- Steps to Reproduce:
  1. Draw with XTEST mouse, draw with a pressure pen, remove that pen, then try a disjoint later mouse stroke; check X server button delivery separately.
- Expected Behavior: Mouse drawing should still reach MyPaint after the pen device is removed.
- Basis for Expected Behavior: The X server still received XTEST button presses, while MyPaint's model bbox did not grow for the later mouse stroke.
- Actual Behavior: Fixed-pin Ubuntu Xorg virtual-pen equivalent reproduced the device-switch symptom: mouse-before bbox [320,512,256,128], pen-after bbox [320,192,960,448], and unchanged bbox after a disjoint later mouse stroke. Only one GDK master-pointer motion was recorded after pen removal. A separate XInput control confirmed XTEST button press/release still reached the X server. The input transition is from a Linux uinput pen to an XTEST mouse.
- Affected Workflow and User Impact: Switching devices can leave subsequent mouse drawing ineffective in this Linux condition.
- Reproducibility: Consistently reproducible

### BUG-035: Edit Key captures an Arabic key while the US layout is active

- Environment and Preconditions: Fixed MyPaint e1c9305a0f98a43e2cb0de970beadd5e49346319 on the Ubuntu desktop. KDE/X11 multi-layout component.
- Steps to Reproduce:
  1. In KDE/X11 with us,ara and US active, send keycode 52 to the real Edit Key dialog; compare a fresh us-only session.
- Expected Behavior: The dialog should record Z for the delivered US-layout z event.
- Basis for Expected Behavior: The target GDK event was z in group 0, yet AccelMapEditor stored Arabic_hamzaonyeh; the us-only control stored Z.
- Actual Behavior: With us,ara, actual GDK event was keyval 122 ('z'), group 0, state 0, yet installed AccelMapEditor wrote keyval 1478 and displayed Shift+Arabic_hamzaonyeh. With us-only control, the same key gave keyval 122 and display Z. This is an observation from the installed application component under KDE/X11 with multiple layouts, without establishing that per-window layout policy was enabled.
- Affected Workflow and User Impact: A user can bind the wrong shortcut despite pressing the intended key.
- Reproducibility: Consistently reproducible

### BUG-036: A released pen with stale pressure keeps painting during hover

- Environment and Preconditions: Fixed MyPaint e1c9305a0f98a43e2cb0de970beadd5e49346319 on the Ubuntu desktop. Ubuntu/Xorg virtual pressure device.
- Steps to Reproduce:
  1. Compare matched virtual-pen strokes and post-release hover, leaving pressure nonzero in the target and setting it to zero in the control.
- Expected Behavior: Releasing BTN_TOUCH should stop painting while the pen hovers, even when a device retains stale pressure data.
- Basis for Expected Behavior: The zero-pressure control stopped its painted extent; the nonzero-pressure target continued to the hover endpoint.
- Actual Behavior: The target's GDK_SOURCE_PEN hover motions retained pressure 0.5645 and painted model bbox reached x1472; the otherwise matching zero-pressure control reported pressure 0 and stopped painted extent at x1024. This is a virtual pressure-device reproduction of the stale-pressure input path, not a claim about a physical pen driver.
- Affected Workflow and User Impact: A stale-pressure device can leave unwanted paint beyond the intended stroke.
- Reproducibility: Consistently reproducible

### BUG-037: StraightMode starts a shape at the mouse pointer instead of the drag event

- Environment and Preconditions: Fixed MyPaint e1c9305a0f98a43e2cb0de970beadd5e49346319 on the Ubuntu desktop. Actual fixed-pin GUI component with synthetic event coordinates.
- Steps to Reproduce:
  1. On the installed StraightMode component, call drag_start_cb with event (430,370) while pointer is (250,250); compare a matched event/pointer control.
- Expected Behavior: The shape start should use the drag-start event coordinates.
- Basis for Expected Behavior: The divergent target assigned (250,250), matching the pointer rather than event; the matched control also assigned (250,250).
- Actual Behavior: Divergent case assigned shape start (250,250), the core pointer, instead of event (430,370). Matched control assigned (250,250) as expected. This is an observation from the installed application component with synthetic event coordinates.
- Affected Workflow and User Impact: When input-device event and client pointer positions differ, a line can start at the wrong location.
- Reproducibility: Consistently reproducible
