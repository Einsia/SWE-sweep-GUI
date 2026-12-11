# Bug QA Report

## Basic Information

- Software Under Test: LibreSprite
- Software Version: LibreSprite 1.2-dev (local build), source commit a53586cc6f48e5491a13589243a76976086b15e4.
- Shared Test Environment: Ubuntu 22.04.3 LTS x86_64, Linux 5.15.0-100-generic, GNOME on Xorg at 1920 by 1080, SDL2 2.0.20, libpng 1.6.37, en_US.UTF-8. Guest timezone was Asia/Hong_Kong; saved CLI commands used TZ=UTC.

## Bug List

### BUG-001: Symmetry guides fall outside a 16 x 16 imported sprite-sheet frame

- Environment and Preconditions:
  The 64 x 64 color-grid.png sheet contained 16 x 16 color cells. Import Sprite Sheet used By Rows with X=0, Y=0, Width=16, Height=16. The first imported red frame was displayed at 600% zoom; a normally opened 16 x 16 red PNG served as the control.

- Steps to Reproduce:
  1. Choose Import Sprite Sheet with Ctrl+Alt+I, select color-grid.png, keep By Rows and the 16 x 16 cell settings, and click Import.
  2. On the imported first red frame at 600% zoom, enable the horizontal and vertical symmetry controls.
  3. Open control_frame_001.png normally, skip sequence loading, keep 600% zoom, and enable its horizontal symmetry guide for comparison.

- Expected Behavior:
  The symmetry guides for the imported 16 x 16 frame should cross its center, as the guide does on the ordinary 16 x 16 image.

- Basis for Expected Behavior:
  Symmetry is defined relative to the active image canvas; the same-size ordinary image provides a direct center-position control at the same zoom.

- Actual Behavior:
  The imported red frame occupied screen x=1018..1113 and y=575..670, while its horizontal guide appeared at y=767 and its vertical guide at x=1210, about 96 screen pixels (16 image pixels) beyond the frame. The ordinary red control occupied x=989..1084 and y=551..646; its horizontal guide crossed at y=599, the canvas center.

- Affected Workflow and User Impact:
  The displaced guides provide no centered visual reference for symmetry on this imported frame.

- Reproducibility:
  Consistently reproducible

### BUG-002: Failed batch scripts return success status

- Environment and Preconditions:
  LibreSprite 1.2-dev at the pinned commit was invoked through its installed command-line interface on Ubuntu 22.04. The three inputs were a valid no-op JavaScript file, a nonexistent file, and a file containing `function {`.

- Steps to Reproduce:
  1. Run `libresprite --batch --script valid.js` with the valid no-op script and record stdout and the shell exit status.
  2. Run the same command with `does-not-exist.js`, a path that does not exist, and record stdout and exit status.
  3. Run the same command with `invalid.js` containing exactly `function {`, and record stdout and exit status.

- Expected Behavior:
  The valid script exits 0. A script that cannot be opened or parsed reports the error and exits non-zero.

- Basis for Expected Behavior:
  The installed --help advertises --script for batch execution. In a shell workflow, exit status 0 signals successful completion; LibreSprite itself reports that the requested script could not be opened or parsed, so that operation did not complete.

- Actual Behavior:
  The valid run exited 0. The missing-file run printed `Could not open` and still exited 0. The invalid run printed `SyntaxError: function name expected` at line 1 and also exited 0.

- Affected Workflow and User Impact:
  A shell job using LibreSprite batch scripting receives success status after a script error, so its status check cannot detect that the requested operation failed.

- Reproducibility:
  Consistently reproducible

### BUG-003: Script NewLayer returns 0 and creates no layer with an open sprite

- Environment and Preconditions:
  The pinned LibreSprite binary opened the ordinary 320 x 240 colors.png with layer 0 present and layer 1 absent. The controlled reproduction uses --batch and new-layer.js. A GUI-started script also produced the same NewLayer before/after values under a different condition.

- Steps to Reproduce:
  1. Run libresprite --batch colors.png --script new-layer.js on the pinned build.
  2. Observe layer 0 present and layer 1 absent before the call; inspect command.NewLayer() and layer 1 after the call.
  3. Confirm the same script can change sprite.width and Undo that width change.

- Expected Behavior:
  NewLayer should create a second layer and report success while an editable sprite is active.

- Basis for Expected Behavior:
  Pinned SCRIPTING.md, command list at lines 598-600, exposes NewLayer. An active, writable sprite with one layer is present in the recorded batch run, and the same script changes its width and successfully undoes that change. The advertised command should create a new layer in that state.

- Actual Behavior:
  The controlled batch run logged before 320 240 true false, new_layer_result 0, and after 320 240 true false. The same run logged width_control 321 and width_undo 1 320, and exited 0.

- Affected Workflow and User Impact:
  A script that adds layers through the advertised command cannot create a layer in this observed open-document state; workflows depending on that layer do not proceed.

- Reproducibility:
  Consistently reproducible

### BUG-004: The 4-bit ICO sample opens with lost transparency and changed colors

- Environment and Preconditions:
  Pinned LibreSprite 1.2-dev on the Ubuntu 22.04/Xorg desktop. Input is the source issue's exact ase.ico with a 16 x 16, 4-bit entry containing white, blue and transparent pixels.

- Steps to Reproduce:
  1. Open ase.ico in the desktop editor and inspect the 16 x 16 image.
  2. Run the same installed binary with `-b ase.ico --save-as ase-ico.png` and compare the resulting pixels with the explicit 16 x 16 entry decoded from the ICO.
  3. As a format control, open and round-trip the separate valid 24-bit ICO.

- Expected Behavior:
  The loaded 16 x 16 icon should retain the ICO entry's transparent and colored pixels when displayed or exported to PNG.

- Basis for Expected Behavior:
  The input's explicit 16 x 16 entry independently decodes to 58 transparent pixels and 198 colored pixels. The same pinned application can round-trip a separate valid 24-bit ICO, so ICO loading is an advertised working path.

- Actual Behavior:
  The GUI showed a dark blue icon. Its application-exported PNG contained zero transparent pixels although the source entry had 58, and 163 source-opaque pixels changed color. The output had 113 opaque black, 142 opaque dark blue and one pale blue pixel.

- Affected Workflow and User Impact:
  Opening this 4-bit icon in LibreSprite changes its visible content; saving the loaded image as PNG loses the original transparency and colors.

- Reproducibility:
  Consistently reproducible

### BUG-005: Indexed ASE sheet export leaves a malformed PNG and reports success

- Environment and Preconditions:
  Pinned LibreSprite 1.2-dev command-line interface on Ubuntu 22.04. The target is the issue's 596-byte, 32 x 48 indexed tux.ase; a separate valid 8 x 8 indexed ASE is the control.

- Steps to Reproduce:
  1. Run `libresprite -b --sheet tux-issue353-sheet.png --data tux-issue353-sheet.json tux-issue353.ase` and record stdout and exit status.
  2. Decode and verify the generated PNG, then inspect its palette and pixel indices.
  3. Run the same sheet/data export on the separate indexed ASE control and verify that PNG.

- Expected Behavior:
  A successful sheet export should produce a decodable PNG. If the input cannot be exported, the command should report failure and avoid leaving a malformed success artifact.

- Basis for Expected Behavior:
  The command's `--sheet` option requests a PNG sprite sheet and the `--data` option requests its metadata. The same pinned binary produces a verified PNG with the indexed control. A PNG with pixel indices beyond its declared palette and a decode error is not a usable sheet.

- Actual Behavior:
  LibreSprite loaded the target, printed `libpng: Wrote palette index exceeding num_palette` and `Error saving frame 1`, but exited 0 and left a 321-byte PNG. That file has four PLTE entries while 356 pixels use index 21; Pillow verification raises `truncated PNG file`. The JSON still names a 32 x 48 I8 sheet. The indexed control exported and verified without warning.

- Affected Workflow and User Impact:
  A batch sprite-sheet job can treat this failed export as successful and pass an unusable PNG to downstream tools.

- Reproducibility:
  Consistently reproducible

### BUG-006: File > New accepts a Space shortcut that does not open New Sprite

- Environment and Preconditions:
  Fixed-pin LibreSprite 1.2-dev GUI on Ubuntu/Xorg with a focused open sprite document; the Keyboard Shortcuts dialog visibly listed both Ctrl+N and Space for File > New.

- Steps to Reproduce:

  1. In Keyboard Shortcuts, add Space to File > New alongside Ctrl+N and confirm the saved row.
  2. Close the dialog and press Space with the open sprite editor focused.
  3. Press Ctrl+N immediately afterward and compare the command result.

- Expected Behavior:
  A shortcut accepted for File > New should dispatch that command in the tested editor focus state, or the dialog should reject the conflicting assignment.

- Basis for Expected Behavior:
  The binding is visibly accepted and the same command works immediately through its existing Ctrl+N shortcut.

- Actual Behavior:
  Space left the editor unchanged and did not open New Sprite. Ctrl+N immediately opened New Sprite. The shortcut dialog accepted Space, but the editor did not dispatch this configured File > New action.

- Affected Workflow and User Impact:
  The accepted custom shortcut does not perform the configured action; Ctrl+N remains a workaround.

- Reproducibility:
  Consistently reproducible

### BUG-007: Editing red for two palette entries also overwrites the second entry's green channel

- Environment and Preconditions:
  Owned Ubuntu/Xorg test VM; fixed LibreSprite 1.2-dev at pin a53586cc6f48e5491a13589243a76976086b15e4; colors.png two-entry palette. Before the range edit entry 0 was RGB 10,102,153 and entry 1 was RGB 221,136,68, as shown by the prior single-entry controls.

- Steps to Reproduce:

  1. Open a writable copy of /opt/swe-gui/fixtures/libresprite/colors.png. In Palette Editor (F4), select entry 0 alone and set RGB to 10,102,153; select entry 1 alone and set RGB to 221,136,68. Verify each value before selecting the range.
  2. Select both entries and open Palette Editor; verify Range: 0-1 and RGB Absolute mode.
  3. Set only R to 40, then select entry 1 alone and inspect its channel values.

- Expected Behavior:
  A red-only range edit should preserve each entry's original green and blue values.

- Basis for Expected Behavior:
  The field edited is R; the earlier single-entry red control preserved green, and the second entry's B remains 68.

- Actual Behavior:
  The multi-entry editor displayed Range: 0-1 and accepted R=40. On selecting entry 1 alone afterward, it displayed RGB 40,102,68 (#286644): its original G=136 was replaced by entry 0's G=102 even though only R was edited. Entry 0 displayed #286699 (R=40,G=102,B=153) immediately after the range edit.

- Affected Workflow and User Impact:
  The edit unintentionally changes an unedited channel: entry 1 green becomes 102 instead of 136.

- Reproducibility:
  Consistently reproducible

### BUG-008: Canvas double-click does not select a grid tile although the direct Select Tile command works

- Environment and Preconditions:
  Pinned desktop editor; white 32x32 regular PNG, 16x16 grid, Rectangular Marquee selected, no active mask, pointer at desktop (1000,420) inside the first cell. Temporary direct-command binding was shown in Keyboard Shortcuts.

- Steps to Reproduce:

  1. Open a writable copy of /opt/swe-gui/fixtures/libresprite/grid-32-white.png with a 16x16 grid and Rectangular Marquee selected.
  2. Invoke a temporary direct Select Tile binding with the pointer in the first cell; confirm a 16x16 mask, then clear it.
  3. At the same location send two primary clicks 110 ms apart.
  4. Use the same double-click cadence on a Timeline frame header as an application input control.

- Expected Behavior:
  The grid-cell double-click route should select the same cell as Select Tile under these conditions.

- Basis for Expected Behavior:
  The direct command creates the mask, a drag control also selects the cell, and the application recognizes the same double-click cadence on a frame header.

- Actual Behavior:
  Direct Select Tile created a visible 16x16 mask bounded by desktop x=908..1035 and y=344..471. After Ctrl+D removed it, double-clicking the same canvas cell left no mask. The same 110 ms double-click sequence opened Frame Properties on a Timeline frame header.

- Affected Workflow and User Impact:
  The canvas double-click selection gesture produces no mask; users must use another selection route.

- Reproducibility:
  Consistently reproducible

### BUG-009: A snapped one-cell Rectangle outline extends one pixel beyond a 16x16 grid cell

- Environment and Preconditions:
  Owned Ubuntu/Xorg test VM; fixed LibreSprite 1.2-dev build at pin a53586cc6f48e5491a13589243a76976086b15e4; white 32x32 PNG, black foreground, 1px Rectangle Tool, 16x16 default grid and checked Snap to Grid.

- Steps to Reproduce:

  1. Open a fresh writable copy of /opt/swe-gui/fixtures/libresprite/grid-32-white.png, choose the 1px black Rectangle Tool and enable Snap to Grid with a 16x16 grid.
  2. Drag from image pixel (1,1) just into the adjacent grid cell and save the resulting PNG.
  3. On a fresh copy, use the same snapped gesture with Rectangular Marquee; compare the cell extent.

- Expected Behavior:
  A one-cell snapped outline should fit the 16x16 cell, consistently with the snapped 16x16 marquee.

- Basis for Expected Behavior:
  The grid size and same-gesture marquee control establish the intended cell extent; the saved output provides actual raster bounds.

- Actual Behavior:
  The application-saved 32x32 PNG has 64 black outline pixels spanning x=0..16 and y=0..16. The 33 pixels with x=16 or y=16 lie outside the intended first 16x16 grid cell. The GUI screenshot shows the line extending one native pixel right and down of the cell boundary.

- Affected Workflow and User Impact:
  The outline reaches x=16 and y=16, putting 33 black pixels outside the first cell and potentially contaminating adjacent tile artwork.

- Reproducibility:
  Consistently reproducible

### BUG-010: Shift Right moves pixels in an unselected row between two selected rows

- Environment and Preconditions:
  Owned Ubuntu/Xorg test VM, fixed LibreSprite 1.2-dev build at assigned pin, exact 8x8 RGBA fixture fixtures/selection-shift/disconnected-rows-8x8.png at 1600% zoom; selection screenshots show two separate selected rows and the unselected middle row.

- Steps to Reproduce:

  1. Open a writable copy of /opt/swe-gui/fixtures/libresprite/disconnected-rows-8x8.png at 1600% zoom.
  2. Select x=0..7 in row 1 and add row 5, leaving row 3 outside the mask.
  3. Invoke Edit > Shift > Right once and compare row 3 before and after.

- Expected Behavior:
  A selection-scoped shift should leave pixels outside the selection mask unchanged.

- Basis for Expected Behavior:
  The screenshots show two disconnected selected bands and an unselected middle row; the menu command is intended to operate on the selection.

- Actual Behavior:
  The unselected row 3 moved right: green x=0 to x=1, teal x=2 to x=3 and yellow x=6 to x=7; each vacated pixel became transparent checkerboard. The selected top and bottom rows moved too. This is the issue #615 bounding-box shift on the actual fixed GUI.

- Affected Workflow and User Impact:
  Unselected colored pixels move right and their old positions become transparent, changing artwork outside the requested mask.

- Reproducibility:
  Consistently reproducible

### BUG-011: A script pixel edit remains after Undo while a width edit in the same script is undone

- Environment and Preconditions:
  The pinned LibreSprite build opened the ordinary 320 x 240 colors.png in the GUI script path. Its first layer and first cel image were available.

- Steps to Reproduce:

  1. Copy /opt/swe-gui/fixtures/libresprite/colors.png to a disposable working directory as colors.png.
  2. ```text
     Create probe_script_undo_control.js containing the complete recorded controlled script:
     const sprite = app.activeSprite;
     console.log('original_width', sprite.width);
     sprite.width = sprite.width + 1;
     console.log('resized_width', sprite.width);
     console.log('resize_undo_result', command.Undo());
     console.log('width_after_resize_undo', sprite.width);
     const image = sprite.layer(0).cel(0).image;
     const before = image.getPixel(0, 0);
     const changed = before === 4278255360 ? 4294901760 : 4278255360;
     image.putPixel(0, 0, changed);
     console.log('pixel_before', before);
     console.log('pixel_after_write', image.getPixel(0, 0));
     console.log('pixel_undo_result', command.Undo());
     console.log('pixel_after_undo', image.getPixel(0, 0));

     ```
  3. Launch the fixed GUI (without --batch) using /opt/swe-gui/bin/libresprite colors.png --script probe_script_undo_control.js and retain stdout/stderr.
  4. Read the width and pixel markers. The process timed out after these markers; a normal exit and saved output were not observed.

- Expected Behavior:
  For an editor scripting workflow, a pixel mutation should be recoverable through Undo or clearly identified as a non-undoable operation.

- Basis for Expected Behavior:
  The same document has a functioning Undo path for width changes. This expectation concerns editing usability; it does not establish a transaction guarantee for every raw Image API at the pin.

- Actual Behavior:
  Width Undo returned 1 and restored width 320. image.putPixel changed pixel (0,0) from 4288243251 to 4278255360; pixel Undo returned 0, and the pixel remained 4278255360.

- Affected Workflow and User Impact:
  The scripted pixel change remains after Undo in this condition, so Undo cannot recover that edit through the tested interface.

- Reproducibility:
  Consistently reproducible

### BUG-012: Dragging the in-app file picker off the view hides its actionable controls

- Environment and Preconditions:
  Pinned LibreSprite 1.2-dev desktop editor at 1920x1080 on Ubuntu/Xorg, with the Open picker initially centered and its in-app title visible.

- Steps to Reproduce:

  1. Open the in-app file picker in a maximized 1920x1080 editor.
  2. Drag its title from (800,130) to (1100,350), then drag farther toward the right edge.
  3. Inspect the displaced picker; press Escape and reopen with Ctrl+O to check recovery.

- Expected Behavior:
  A movable modal picker should keep a reachable title or controls within the application view.

- Basis for Expected Behavior:
  The initial picker has visible title, filename field and Cancel; the displaced screenshot loses its actionable area. Recoverability does not eliminate the observed loss of mouse access.

- Actual Behavior:
  The actual title drag moved the picker from screen x=164 to x=464; further drags moved it fully out of view. Escape dismissed the offscreen modal and Ctrl+O reopened a centered, fully usable picker.

- Affected Workflow and User Impact:
  The file chooser's controls leave the visible application area; Escape and Ctrl+O recover a centered picker.

- Reproducibility:
  Consistently reproducible

### BUG-013: Batch RemoveFrame exits 139 after a two-frame sprite loads successfully

- Environment and Preconditions:
  Fixed LibreSprite 1.2-dev at a53586cc6f48e5491a13589243a76976086b15e4 on the Ubuntu/Xorg VM; two-frame-inherited.ase is loaded before --script.

- Steps to Reproduce:

  1. Copy /opt/swe-gui/fixtures/libresprite/two-frame-inherited.ase to a disposable working directory. Its native ASE header declares two frames, size 4x4; the printed final number 3 is layerCount, not frame count.
  2. ```text
     Create remove-frame-control.js with the following exact recorded input:
     const sprite = app.activeSprite;
     console.log('control_input', !!sprite, sprite.width, sprite.height, sprite.layerCount);

     ```
  3. ```text
     Create remove-frame-target.js with the following exact recorded input:
     const sprite = app.activeSprite;
     console.log('input', !!sprite, sprite.width, sprite.height, sprite.layerCount);
     console.log('remove_frame_result', command.RemoveFrame());
     console.log('after', !!app.activeSprite);

     ```
  4. Run /opt/swe-gui/bin/libresprite -b two-frame-inherited.ase --script remove-frame-control.js, then the same command with remove-frame-target.js; capture each stdout/stderr and exit status separately. The image path must precede --script.
  5. Compare the printed markers and process exit status. No GUI RemoveFrame result is inferred.

- Expected Behavior:
  An exposed batch scripting command should either complete or return a controlled unsupported-operation result rather than abruptly terminate the application.

- Basis for Expected Behavior:
  The same input loads and is inspected successfully by the control; the target reaches the command after logging an active sprite.

- Actual Behavior:
  The control printed control_input true 4 4 3 and exited 0. The target on the same ASE printed input true 4 4 3 and exited 139 during command.RemoveFrame(), without the remove_frame_result or after output.

- Affected Workflow and User Impact:
  The batch job terminates before returning the RemoveFrame result or running the following script statement.

- Reproducibility:
  Consistently reproducible
