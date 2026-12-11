# Bug QA Report

## Basic Information

- Software Under Test: Pixelorama
- Software Version: v1.2.5-dev, pinned commit e2529b4e21a63d56ce0b1c5c7e91da6bfbe00957
- Shared Test Environment: Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic x86_64, GNOME/Xorg 1920x1080. Guest system zone Asia/Hong_Kong (+08:00); desktop session zone unknown. Pixelorama's interface was English for the retained GUI checks.

## Bug List

### BUG-001: Selection-limited Gaussian Blur mixes colors from outside the selected area

- Environment and Preconditions:
  Pixelorama v1.2.5-dev was open on Ubuntu 22.04.3/Xorg. The 320x240 colors.png project contained a uniformly blue left half (51,102,153,255) and an orange right half (221,136,68,255), starting at x160. A rectangular selection in the blue half ended approximately at x157, before the orange boundary.

- Steps to Reproduce:
  1. Open colors.png and draw a rectangular selection entirely within the blue half, approximately x106-157 and y65-185.
  2. Choose Effects > Image Effects > Gaussian Blur. Keep Only affect selection checked; set Blur amount to 16 and Blur radius to 8, then click OK.
  3. Export the project as a PNG and compare RGBA values in the exported PNG with the source colors.png.

- Expected Behavior:
  The selected uniformly blue area remains blue after a selection-limited Gaussian blur; orange pixels outside the selection do not contribute to its color.

- Basis for Expected Behavior:
  The option is labeled Only affect selection, and the selected input region is uniformly blue. A later upstream fix titled “Fix Gaussian blur sampling pixels outside the selection” (PR #1669) identifies this boundary behavior.

- Actual Behavior:
  Inside the selected region, pixel (155,120) changed from (51,102,153,255) to (91,110,133,255), and (150,120) changed to (66,105,145,255), toward the orange outside the selection. An unselected blue pixel at (150,40) and the orange pixel at (160,120) remained unchanged.

- Affected Workflow and User Impact:
  A blur intended for an isolated selection pulls neighboring unselected colors into the edited pixels, creating a visible unwanted fringe on this color-block image.

- Reproducibility:
  Consistently reproducible

- Additional Observation:
  Source analysis of the Gaussian blur helper identifies outside-selection color sampling consistent with the pixel changes described above.

### BUG-002: Opening linked cels with different offsets displays frame 2 at frame 1's position

- Environment and Preconditions:
  Pixelorama v1.2.5-dev was open on Ubuntu 22.04.3/Xorg. A two-frame native .pxo project had identical 6x11 cel images, with frame offsets (13,40) and (23,40). One copy linked the two cels; an otherwise matching control copy left them unlinked. The linked copy models a legacy project with different offsets in one link set.

- Steps to Reproduce:
  1. Open offset-unlinked-control.pxo in Pixelorama and select frame 2; note the green mark's horizontal position.
  2. Open offset-linked-2frames.pxo in the same fixed Pixelorama build and select frame 2; compare its position with the control and with linked frame 1.
  3. Inspect each native project's frame 2 offset in data.json and compare the captured canvas regions.

- Expected Behavior:
  Frame 2 retains its (23,40) placement, 10 image pixels right of frame 1, or the application clearly unlinks the incompatible cel before displaying it.

- Basis for Expected Behavior:
  Both native files specify frame 2 offset (23,40), and the unlinked control displays that offset correctly. A later upstream change, PR #1670, explicitly addresses opening linked cels with mismatched offsets by unlinking them.

- Actual Behavior:
  The unlinked control's frame 2 mark starts at screenshot x778. In the linked project, frame 2 starts at x706, the same position as linked frame 1, despite its stored (23,40) offset. The 72-screen-pixel difference at 728% zoom corresponds to the 10-image-pixel offset in the files.

- Affected Workflow and User Impact:
  An animation project that already contains linked cels with separate offsets displays the second frame at the wrong horizontal position when opened.

- Reproducibility:
  Consistently reproducible

### BUG-003: Applying Text Tool content inside an active selection silently discards the glyph

- Environment and Preconditions:
  Pixelorama v1.2.5-dev at pinned commit e2529b4e ran on Ubuntu 22.04.3/Xorg. A blank 64x64 transparent image was open at 728% zoom. Text Tool used white Roboto 16px. A rectangular selection enclosed the intended D glyph.

- Steps to Reproduce:
  1. Open the blank 64x64 project, make a rectangular selection, choose Text Tool, click well inside the selection and type D.
  2. Confirm D is visible in the edit state, then click the Text Tool checkmark to Apply.
  3. Deselect, type and apply D at the same position as a control, and compare the canvas.

- Expected Behavior:
  The D glyph wholly inside the selection remains on the canvas after Apply.

- Basis for Expected Behavior:
  The glyph is visibly inside the selection during editing; applying text without a selection commits it at the same position. A selection should clip outside content while preserving inside content.

- Actual Behavior:
  After Apply with an active selection, D vanishes and the measured canvas rectangle has zero near-white glyph pixels, down from 1,538 in edit state. D remains after Apply without a selection, with 1,497 near-white pixels in the same rectangle.

- Affected Workflow and User Impact:
  Text edits within a selected region can be silently lost.

- Reproducibility:
  Consistently reproducible

- Additional Observation:
  The local fixed-binary GUI displayed text previews inside active selections but committing left the canvas blank; the no-selection control committed black pixels. This corroborates selection-dependent text loss, not the original outside-selection leakage claim.

### BUG-004: Erasing the top pixel of linked cel content shifts only the edited frame's offset

- Environment and Preconditions:
  Pixelorama v1.2.5-dev at pinned commit e2529b4e ran on Ubuntu 22.04.3/Xorg. A 64x64 native project had two frames whose cels were in the same link set and both started at offset (13,40). A thin green diagonal line occupied the shared content.

- Steps to Reproduce:
  1. Open the supplied two-frame native project and confirm both linked cels initially have matching offsets and placement.
  2. On frame 1, choose the 1 px Eraser and remove the green line's uppermost pixel; switch to frame 2 and save the project.
  3. Compare the two frames in the GUI and inspect each cel's offset in the saved .pxo data.json.

- Expected Behavior:
  When content shrinking moves a linked cel to offset (13,41), the other linked cel remains aligned at that offset.

- Basis for Expected Behavior:
  The two cels are linked and initially share placement. The visible content edit applies to the shared line; leaving their offsets different makes linked frames display that content at different canvas positions. Later fix a32d4d8d names this specific offset synchronization path.

- Actual Behavior:
  The saved .pxo still links frames 1 and 2, but its offsets are (13,41) and (13,40), respectively. In fixed GUI screenshots, the first frame's remaining green line starts at screen y571 while the second starts at y563, approximately one project pixel apart at 728% zoom.

- Affected Workflow and User Impact:
  An ordinary erase can make linked animation frames jump vertically, and the mismatch persists in the saved project.

- Reproducibility:
  Consistently reproducible

### BUG-005: Outline preview omits the internal border that appears after applying to overlapping layers

- Environment and Preconditions:
  Pixelorama v1.2.5-dev at pinned commit e2529b4e ran on Ubuntu 22.04.3/Xorg. A 64x64 native project contained a lower red rectangle and an overlapping upper blue rectangle in separate visible pixel layers.

- Steps to Reproduce:
  1. Open outline-two-layers.pxo and choose Effects > Image Effects > Outline.
  2. Set Thickness to 1 px, Fill with color to black, and the affected scope to Current frame; inspect the preview at the overlap.
  3. Click OK and compare the resulting canvas with the preview at the same project-pixel positions.

- Expected Behavior:
  The dialog preview shows the same outline borders that applying its settings produces on the current frame.

- Basis for Expected Behavior:
  Preview and OK use the same visible effect settings on the same project. The issue #750 maintainer says the final layered result is correct and identifies the preview's combined-image rendering as the mismatch.

- Actual Behavior:
  The preview leaves the overlap boundary red, but after OK a black L-shaped internal seam appears along it. Center sampling of the two GUI screenshots finds 34 corresponding project pixels that change from preview red to applied black; the outer rectangles align.

- Affected Workflow and User Impact:
  For overlapping layers, the Outline preview can conceal a border that will appear in the artwork, making effect placement and visual approval unreliable. The final rendering itself was not found incorrect.

- Reproducibility:
  Consistently reproducible

### BUG-006: Holding Shift before starting Rectangular Select fails to constrain the selection to a square

- Environment and Preconditions:
  Pixelorama v1.2.5-dev at pinned commit e2529b4e ran on Ubuntu 22.04.3/Xorg. A 128x128 project was open at 728% zoom; Rectangular Select was assigned to the right mouse button with Replace selection mode.

- Steps to Reproduce:
  1. Clear the current selection. Hold Shift before pressing the right mouse button at screen (700,400); drag to (800,450) without releasing Shift, then release the mouse button.
  2. Observe the live selection dimensions and the committed outline.
  3. Clear the selection and repeat with the same start and end points, but press Shift only after the drag has begun and before the final pointer movement.

- Expected Behavior:
  Shift constrains the rectangular selection to a square even when it was already held before mouse-down.

- Basis for Expected Behavior:
  The shape-perfect modifier is Shift for Rectangular Select in the pinned UI/source, and issue #1381 explicitly describes the expected square when Shift is held. The matched Shift-during-drag control demonstrates this intended constraint in the same fixed GUI.

- Actual Behavior:
  With Shift held before mouse-down, the status showed a 14x8 project-pixel selection and the committed outline remained rectangular. Pressing Shift during an otherwise matched drag produced an 8x8 square selection.

- Affected Workflow and User Impact:
  Users who press Shift before starting a selection can select an unintended rectangular area and must change their key timing or repeat the operation.

- Reproducibility:
  Consistently reproducible

### BUG-007: Right-clicking during Text Tool editing leaves an unintended Pencil stroke

- Environment and Preconditions:
  Pixelorama v1.2.5-dev at pinned commit e2529b4e ran on Ubuntu 22.04.3/Xorg. A 64x64 project was open at 728% zoom; Text Tool was assigned to the left button, a black 1 px Pencil to the right button, and ABC was being edited in a live text box.

- Steps to Reproduce:
  1. While the text box is still active, right-click on the canvas at screen (900,650) to open the text context menu.
  2. Dismiss that menu and move the pointer to (770,700), then apply the text.
  3. Inspect the area below the text box before the right click, after pointer movement and after applying the text.

- Expected Behavior:
  The text editor may show its context menu, but this interaction must not paint with the right-button Pencil while text editing remains active.

- Basis for Expected Behavior:
  The text editor stays active and shows its context menu; a drawing stroke is unrelated to the requested text editing action. The full issue #1159 independently reports that the right-button tool remains active during editing.

- Actual Behavior:
  After the context menu was dismissed and the pointer moved, a black diagonal Pencil stroke appeared behind the still-open text editor. The measured lower-left canvas region changed from zero to 389 near-black screen pixels. The same stroke and count remained after Apply.

- Affected Workflow and User Impact:
  Editing text with the right mouse button can introduce permanent unintended marks into artwork.

- Reproducibility:
  Consistently reproducible

### BUG-008: Reset Default leaves an enabled extension panel blank and covering editor controls

- Environment and Preconditions:
  Pixelorama v1.2.5-dev at pinned commit e2529b4e ran on Ubuntu 22.04.3/Xorg. The issue #1512 PanelBugMRP.zip extension was installed from its original attachment and enabled through Preferences > Extensions.

- Steps to Reproduce:
  1. Open Pixelorama with the extension pack and enable Moveable Panel Reset Bug MRP in Preferences > Extensions.
  2. Close Preferences and verify that its titled This is a new panel area is docked at the left of the editor.
  3. Choose Window > Layouts > Reset Default and wait for the layout to settle.

- Expected Behavior:
  The enabled extension panel stays docked and usable after restoring the default layout, without covering canvas or timeline controls.

- Basis for Expected Behavior:
  Before reset, the same extension is visibly docked with its title. Reset Default is a layout command and should restore a usable editor. Issue #1512 supplies this exact extension and behavior claim.

- Actual Behavior:
  After Reset Default, the extension title disappears; a blank dark rectangle remains over screen x355-579 from y252 to the bottom of the editor, obscuring part of the canvas-side work area and timeline. It persists after a one-second wait.

- Affected Workflow and User Impact:
  An enabled extension panel becomes unusable and covers editing controls when a user resets the default layout.

- Reproducibility:
  Consistently reproducible

### BUG-009: Cloning a linked layer resets the copied second frame's independent offset

- Environment and Preconditions:
  Pixelorama v1.2.5-dev at pinned commit e2529b4e ran on Ubuntu 22.04.3/Xorg. A 64x64 native project had two frames linked in one pixel layer. Both initially used offset (13,40); in the same GUI session, Move shifted frame 2 to (19,40). The pre-clone Save As file confirms these values, and the project was not reloaded before cloning.

- Steps to Reproduce:
  1. Open the supplied equal-offset, two-frame linked project. On frame 2, use Move to shift the green line six project pixels right; save a pre-clone copy and confirm the source layer offsets are (13,40)/(19,40).
  2. While still on frame 2 in the same session, click Timeline > Clone current layer.
  3. Save a post-clone copy and compare the original and cloned layers' frame 2 offsets in the .pxo data.json and their visible positions.

- Expected Behavior:
  The cloned layer preserves both linked cels' independent offsets; its frame 2 line remains at (19,40), matching the source layer.

- Basis for Expected Behavior:
  The source layer's second frame was deliberately moved to (19,40), and cloning a layer should copy its frame-specific placement. The original layer is a same-file control. Issue #1662 explicitly discusses linked cel offsets and cloning.

- Actual Behavior:
  The saved post-clone file keeps the original layer at (13,40)/(19,40), but the cloned layer is (13,40)/(13,40). Both layer link sets still contain frames 1 and 2. The immediate frame 2 GUI shows the line at both x positions instead of a single overlapping copy.

- Affected Workflow and User Impact:
  Cloning a linked animation layer changes the cloned frame's position, causing a copied animation to differ from its source.

- Reproducibility:
  Consistently reproducible

### BUG-010: Switching equal-length frame tags exports three blank PNGs

- Environment and Preconditions:
  Pinned Pixelorama v1.2.5-dev on Ubuntu 22.04.3/Xorg. Open the supplied two-tags-6frames.pxo: Tag-A contains frames 1-3, Tag-B frames 4-6, and both tag ranges have artwork. Use PNG Image export with visible layers, Forward direction and no repeats.

- Steps to Reproduce:
  1. Open File > Export as, select Tag-A in Frames and export to a disposable PNG basename; confirm three nonempty PNGs.
  2. Reopen Export, confirm Frames still shows Tag-A, then change it to Tag-B and export to a different basename.
  3. Inspect all three Tag-B PNGs for alpha content and check the application log; compare with a fresh Export dialog opened while Tag-B is already selected.

- Expected Behavior:
  Both Tag-B export paths produce three PNGs containing the artwork from frames 4-6.

- Basis for Expected Behavior:
  The native project has visible artwork in all six frames, the two tags each span three frames, and a fresh Tag-B dialog successfully exports its content. A later #1666 fix explicitly adds a cache key-presence check for this tag-switch path.

- Actual Behavior:
  After switching from Tag-A to Tag-B in the reopened dialog, three 64x64 PNGs were all transparent; the app stayed open and logged three invalid-Image errors. The initial Tag-A PNGs and fresh-dialog Tag-B control PNGs all had nonempty alpha bounds.

- Affected Workflow and User Impact:
  The tag-switch export silently discards selected animation frames in saved PNGs. The editor did not crash in this run.

- Reproducibility:
  Consistently reproducible

### BUG-011: New project's Fill with color paints only one canvas pixel

- Environment and Preconditions:
  Pinned Pixelorama v1.2.5-dev on Ubuntu 22.04.3/Xorg. In the New dialog specify a 64x64 RGBA blank project named fill143 and set Fill with color to opaque red ff3344ff.

- Steps to Reproduce:
  1. Create the 64x64 project with the opaque red fill swatch and inspect its canvas.
  2. Add one new frame, inspect both frame previews, and save the project as a native .pxo.
  3. Inspect the saved project's size and both cels' image dimensions, offsets and RGBA bytes.

- Expected Behavior:
  The fill color covers the whole 64x64 canvas (4096 pixels) in the initial frame and in the new filled frame.

- Basis for Expected Behavior:
  The New dialog's Fill with color setting applies to the new project, and the fixed source assigns it to Project.fill_color before creating frames. A 64x64 canvas fill must cover that canvas, not only the 1x1 placeholder cel.

- Actual Behavior:
  Only the upper-left canvas pixel was red; the rest stayed checkerboard. The GUI-saved .pxo declares a 64x64 project but each of two frames contains a 1x1 cel at (0,0), with exactly one red RGBA (255,51,68,255) pixel.

- Affected Workflow and User Impact:
  A supposedly filled new project is almost entirely transparent, including newly added frames; saved output lacks the intended colored background.

- Reproducibility:
  Consistently reproducible

### BUG-012: Importing a 2 FPS video sets the project to 6 FPS

- Environment and Preconditions:
  Pinned Pixelorama v1.2.5-dev on Ubuntu 22.04.3/Xorg with FFmpeg installed. The supplied 64x64 MP4 has three distinct frames at 2 FPS (1.5 seconds total); a matching three-frame 6 FPS MP4 is the control.

- Steps to Reproduce:
  1. Open video-2fps.mp4 in Pixelorama as a new project, inspect the timeline's FPS value, and save the imported project as a native .pxo.
  2. In a separate fixed-build GUI process, open and save video-6fps-control.mp4 through the same path.
  3. Use ffprobe on each input and compare its frame rate and frame count with fps and frames in each GUI-saved .pxo data.json.

- Expected Behavior:
  The imported 2 FPS animation keeps 2 FPS project timing, so its three frames still span 1.5 seconds. The 6 FPS control keeps its 6 FPS timing.

- Basis for Expected Behavior:
  Frame rate is part of the source video's playback timing; importing its frames as an animation should preserve that timing. The 6 FPS control demonstrates that the GUI import path and project save retain frame count, while the pinned source explicitly notes that source FPS still needs to be read.

- Actual Behavior:
  Both GUI-saved projects contain three frames and fps=6. The 2 FPS source is assigned 6 FPS, shortening playback from 1.5 to 0.5 seconds; the 6 FPS control matches its input rate.

- Affected Workflow and User Impact:
  Imported low-rate animations play and export three times faster in this tested case unless their FPS is corrected manually.

- Reproducibility:
  Consistently reproducible

### BUG-013: MP4 export reports success but creates no file with Ubuntu FFmpeg 4.4

- Environment and Preconditions:
  Pinned Pixelorama v1.2.5-dev on Ubuntu 22.04.3/Xorg with FFmpeg 4.4.2-0ubuntu0.22.04.1 installed. A 64x64 three-frame project is open; /home/qa/output/verification exists as the export directory.

- Steps to Reproduce:
  1. Choose File > Export as, enter /home/qa/output/verification/video183-export.mp4, confirm the three-frame preview, and press Export. Reopen and repeat once.
  2. Observe the GUI's File(s) exported notification and inspect the destination for video183-export.mp4.
  3. Replay the pinned export command's -fps_mode passthrough option with the installed FFmpeg and a three-frame concat input; compare with an MP4 conversion using the same FFmpeg without that option.

- Expected Behavior:
  The MP4 appears at the selected path, or Pixelorama reports a clear export failure if FFmpeg cannot process its command. A missing output must not be reported as success.

- Basis for Expected Behavior:
  The export dialog's Export command and success notification promise an output at its visible Path. Direct FFmpeg control proves the installed encoder can make MP4; an unsupported command option should be surfaced as an error.

- Actual Behavior:
  Both GUI export attempts closed the dialog and showed File(s) exported, yet the requested MP4 was absent. FFmpeg 4.4.2 rejected the pinned export command's -fps_mode option with exit 1; a normal FFmpeg conversion produced a 1,899-byte MP4. The fixed source accepts exit 1 as success.

- Affected Workflow and User Impact:
  On the tested standard Ubuntu FFmpeg version, users receive a false success indication and no video file, risking lost export work.

- Reproducibility:
  Consistently reproducible

### BUG-014: SVG export makes translucent pixels fully opaque

- Environment and Preconditions:
  Pinned Pixelorama v1.2.5-dev on Ubuntu 22.04.3/Xorg. Open the supplied 32x32 RGBA PNG: the left half has 512 pixels with alpha 155, and the right half has 512 opaque control pixels. The SVG export preview visibly shows the left side translucent.

- Steps to Reproduce:
  1. Open channel7-alpha155.png as a project and choose File > Export as.
  2. Set Path to /home/qa/output/verification/channel7-alpha155.svg and press Export.
  3. Parse the generated SVG's left and right rectangle elements and compare their opacity attributes with the original PNG RGBA values.

- Expected Behavior:
  The SVG preserves the left half's alpha 155/255 while keeping the right half opaque.

- Basis for Expected Behavior:
  SVG supports fill-opacity/opacity for rectangle elements. The source PNG and Pixelorama's export preview both show a translucent left half; an SVG export should preserve that user-visible compositing property.

- Actual Behavior:
  The GUI-exported SVG has 1,024 rects. Its left-half rect for source alpha 155 contains fill='#061964' with neither opacity nor fill-opacity, so it renders at default full opacity. The right opaque control is also fully opaque as expected. All 512 formerly translucent pixels lose alpha.

- Affected Workflow and User Impact:
  Exported SVG artwork loses its translucent areas and becomes visually solid where users expected blending with the background.

- Reproducibility:
  Consistently reproducible

### BUG-015: Adding a frame after Aseprite import makes it six times longer

- Environment and Preconditions:
  Pinned Pixelorama v1.2.5-dev on Ubuntu 22.04.3/Xorg. The supplied native project is one frame at 6 FPS. Export it through the GUI to Aseprite, acknowledge the normal best-effort conversion warning, and open the exported file in a fresh fixed GUI process. Its Aseprite frame header stores 166 ms.

- Steps to Reproduce:
  1. Save the freshly imported Aseprite project as a native .pxo, then click Add Frame in its timeline and save another .pxo.
  2. In a fixed GUI with the original native project, click the same Add Frame control and save a control .pxo.
  3. Compare FPS and frame duration multipliers in both GUI-saved projects; divide each duration multiplier by FPS to get actual seconds.

- Expected Behavior:
  The newly added imported frame uses the source animation's approximately 166 ms frame cadence, as the native control does.

- Basis for Expected Behavior:
  The source project's 6 FPS and exported Aseprite file's 166 ms frame header establish the intended cadence. The same Add Frame action on the original native project produces two approximately 167 ms frames; importing should not make a new neighboring frame six times longer.

- Actual Behavior:
  The imported project stores FPS 1 and first-frame duration 0.166. After Add Frame it stores duration multipliers [0.166,1], or 0.166 and 1 second. The native control stores FPS 6 with [1,1], or about 0.167 seconds for both frames.

- Affected Workflow and User Impact:
  Continuing an Aseprite animation introduces a long pause whenever a default new frame is added, changing playback and later exports unless timing is manually repaired.

- Reproducibility:
  Consistently reproducible

### BUG-016: Headless CLI crashes when loading a project with live Layer FX

- Environment and Preconditions:
  Pinned Pixelorama v1.2.5-dev binary and PCK on Ubuntu 22.04.3. The supplied six-frame native projects are byte-identical except for their Layer FX lists: no effects, Offset & Scale only, or Outline only. Run the documented CLI in an isolated qa profile.

- Steps to Reproduce:
  1. Run `pixelorama --headless --quit -- cli-no-effects.pxo --framecount`; record stdout/stderr and exit status.
  2. Repeat with `cli-offset-only.pxo` and `cli-outline-only.pxo`, using the same installed binary and CLI flags.
  3. Compare the frame count, shader messages and exit codes in the three original logs and shell receipts.

- Expected Behavior:
  All three valid six-frame native projects return frame count 6 and exit 0. Enabled effects may change rendered pixels, but cannot prevent a frame count query.

- Basis for Expected Behavior:
  Pixelorama's fixed-version CLI explicitly documents --headless, --quit and --framecount. The matched no-effects project returns 6 successfully; the fixed GUI opens the valid native Layer FX projects.

- Actual Behavior:
  The no-effects project prints 6 and exits 0. Offset & Scale-only and Outline-only each emit Godot shader compiler errors and exit 139 without printing the requested count. The --export command also emitted the shader errors and exited 139 for the effects project.

- Affected Workflow and User Impact:
  Headless batch inspection and export of artwork with live effects terminate abruptly, disrupting scripts and leaving no reliable command result.

- Reproducibility:
  Consistently reproducible

### BUG-017: Custom OBJ models add a tree entry but render no mesh

- Environment and Preconditions:
  Pinned Pixelorama v1.2.5-dev on Ubuntu 22.04.3/Xorg. Create a 64x64 project and add a 3D Layer. The supplied reporter attachment issue1165-objects.zip contains cube.obj, a six-face Blender cube without its referenced MTL file.

- Steps to Reproduce:
  1. In the 3D Layer choose Add new object > Box; confirm the built-in white Box appears on the canvas.
  2. Choose Add new object > Custom model and open the supplied cube.obj. A CustomMesh entry appears in the object tree.
  3. Remove only the built-in Box, leaving CustomMesh selected and present; inspect the canvas. Repeat with the supplied minimal triangle OBJ as an input variant.

- Expected Behavior:
  The imported cube geometry appears on the canvas after the Box is removed, as the working primitive did in the same camera and layer.

- Basis for Expected Behavior:
  The GUI explicitly offers Custom model and filters for OBJ. The reporter's cube OBJ contains eight vertices and six faces; Pixelorama's built-in Box demonstrates that this layer and camera can render 3D geometry.

- Actual Behavior:
  Opening cube.obj creates CustomMesh2 in the object tree, but it produces no visible custom geometry. Once the Box is removed the canvas is transparent although CustomMesh and CustomMesh2 remain listed. The minimal triangle OBJ also produced a tree entry without a visible mesh. Pixelorama stayed running.

- Affected Workflow and User Impact:
  Imported 3D models appear accepted while the artwork remains blank, so users cannot incorporate the external shapes into the project.

- Reproducibility:
  Consistently reproducible

### BUG-018: New project from App clipboard preserves only one source pixel

- Environment and Preconditions:
  Fixed Pixelorama v1.2.5-dev binary/PCK on the Ubuntu 22.04/Xorg VM. Open the supplied 32x32 RGBA PNG, which has 1024 nontransparent pixels.

- Steps to Reproduce:
  1. In the fixed GUI select all pixels in channel7-alpha155.png and use Edit > Copy (Ctrl+C).
  2. Use File > New, select Content: App clipboard, keep the 32x32 size, and confirm.
  3. Save the new project as clipboard-app-target.pxo; export that GUI-saved project through the fixed Pixelorama CLI to PNG and compare RGBA pixels with the input.
  4. As a control, paste the same clipboard into a normal canvas and observe the full image in the paste preview.

- Expected Behavior:
  The new 32x32 project contains the copied 32x32 image, including all 1024 nontransparent source pixels.

- Basis for Expected Behavior:
  The New dialog offers Content: App clipboard and automatically selects the clipboard's 32x32 dimensions. The same clipboard visibly renders across the full canvas through the ordinary Paste command. The post-pin fix changes this exact New-dialog copy operation.

- Actual Behavior:
  The new project displays a blank checkerboard. Its GUI-saved .pxo, exported by the fixed CLI, is 32x32 but contains only one nontransparent pixel at the upper-left; source pixel (31,0) is opaque while the corresponding exported pixel is transparent.

- Affected Workflow and User Impact:
  Creating a new project from copied artwork silently loses nearly all image data; saving the project preserves the data loss.

- Reproducibility:
  Consistently reproducible

### BUG-019: Headless CLI returns success when its export directory does not exist

- Environment and Preconditions:
  Pinned Pixelorama v1.2.5-dev binary/PCK in the Ubuntu 22.04 VM. Use the supplied 32x32 PNG. The control directory exists and is writable; the target no-such-output-26 directory does not exist.

- Steps to Reproduce:
  1. Run `pixelorama --headless --quit -- channel7-alpha155.png --export --output /home/qa/output/verification/cli-status-control-final.png`; record exit code, file existence and log.
  2. With the same binary, profile and input, change only `--output` to `/home/qa/output/verification/no-such-output-26/cli-status-fail-final.png`; record the same fields.
  3. Compare the saved shell receipt and original stdout/stderr logs.

- Expected Behavior:
  A failed CLI export reports failure to its caller with a nonzero exit status; a successful control exits zero and writes the file.

- Basis for Expected Behavior:
  The documented headless CLI is a command interface for batch export. By normal process exit status semantics, zero means the command completed successfully. The application itself recognizes the invalid target and prints `Directory path is not valid!`.

- Actual Behavior:
  The writable control writes a PNG and exits 0. The invalid-path target writes no file and prints `Directory path is not valid!`, yet its process also exits 0.

- Affected Workflow and User Impact:
  Batch scripts and CI pipelines treat failed exports as successful and continue without the requested artwork.

- Reproducibility:
  Consistently reproducible

### BUG-020: A slash in a layer name prevents that layer from exporting separately

- Environment and Preconditions:
  Pinned Pixelorama v1.2.5-dev GUI and CLI on Ubuntu 22.04/Xorg. Start with the supplied native 64x64 project containing red lower and blue upper pixel layers; the output directory exists and is writable.

- Steps to Reproduce:
  1. In the fixed GUI double-click the upper layer name, rename it `Upper/blue`, and save the project as slash-layer-renamed.pxo. The GUI accepts and displays that name.
  2. Run the documented fixed CLI with `--export --split-layers --output /home/qa/output/verification/slash-final-target.png` on the GUI-saved project.
  3. Run the same command with an otherwise identical control project whose upper name is `Upper blue`, changing only the input project and output base name.
  4. Compare the complete output file listings, original logs, native project and GUI screenshots.

- Expected Behavior:
  Split-layer export produces one PNG per visible pixel layer in the chosen output directory, regardless of a slash in a GUI-accepted layer display name.

- Basis for Expected Behavior:
  The CLI documents `--split-layers` as exporting each layer separately. The GUI permits `Upper/blue` as a layer name, and the saved project retains it. The normal two-layer control produces two PNGs under the same output directory.

- Actual Behavior:
  The control writes two PNGs, one red lower and one blue upper. The renamed project writes only the red lower PNG; no blue upper PNG appears. The fixed source inserts the unescaped slash into the generated path, so it is interpreted as a nonexistent subdirectory.

- Affected Workflow and User Impact:
  Art projects with ordinary slash-separated layer labels silently lose those layers from split export, leaving incomplete assets.

- Reproducibility:
  Consistently reproducible

### BUG-021: Split export overwrites one layer when two layers share a name

- Environment and Preconditions:
  Pinned Pixelorama v1.2.5-dev GUI and CLI on Ubuntu 22.04/Xorg. Use the supplied native 64x64 project with distinct red lower and blue upper pixel layers; the destination directory exists and is writable.

- Steps to Reproduce:
  1. In the fixed GUI rename the upper blue layer from `Upper blue` to `Lower red`, matching the lower red layer's name. Save as duplicate-layer-names.pxo.
  2. Run fixed `pixelorama --headless --quit -- duplicate-layer-names.pxo --export --split-layers --output /home/qa/output/verification/duplicate-final.png`.
  3. Run the same split-layer export on the original distinct-name project into the same writable directory with another output base.
  4. Compare file counts and the SHA-256 identities of the one duplicate-name output and both control outputs.

- Expected Behavior:
  Split-layer export retains both layers as two distinct files even when their GUI display names are the same.

- Basis for Expected Behavior:
  The fixed CLI documents `--split-layers` as exporting each layer separately. The GUI allows equal names and saves both layers in the native project; the distinct-name control exports both red and blue layers.

- Actual Behavior:
  Only one file named for `Lower red` is written, and it is byte-identical to the blue upper-layer control. The red lower-layer output is overwritten without warning, although the CLI exits zero.

- Affected Workflow and User Impact:
  Artists who use repeated layer labels silently lose one or more layers from exported asset sets.

- Reproducibility:
  Consistently reproducible

### BUG-022: Aspect ratio lock changes a clipboard-sized new project to the wrong dimensions

- Environment and Preconditions:
  Pinned Pixelorama v1.2.5-dev GUI on Ubuntu 22.04/Xorg. Copy the supplied 32x32 PNG to Pixelorama's App clipboard. In File > New, set custom dimensions to 64x32 and enable the aspect-ratio lock (2:1).

- Steps to Reproduce:
  1. Open File > New with 64x32 dimensions and the aspect-ratio lock enabled; record the dialog state.
  2. Choose Content: App clipboard, whose detected source image is 32x32; inspect the resulting Width and Height fields.
  3. Unlock the aspect ratio, re-establish 64x32, and choose the same App clipboard again as a control; inspect both fields.
  4. Restore the locked condition, confirm the new project, save it as ratio-clipboard-target.pxo, and inspect its native size_x and size_y fields.

- Expected Behavior:
  Choosing a 32x32 clipboard source sets the new project size to 32x32, independent of a previously configured custom aspect ratio.

- Basis for Expected Behavior:
  The App clipboard content option derives both dimensions from the clipboard image, as the fixed source explicitly requests. The same input with the ratio lock disabled displays 32x32. A saved project using the clipboard preset should not silently crop its dimensions to the prior custom ratio.

- Actual Behavior:
  With the 2:1 lock enabled, choosing App clipboard displays Width 32 and Height 16. The GUI-created and saved .pxo records size_x=32 and size_y=16. With the lock disabled, the same clipboard selection displays 32x32.

- Affected Workflow and User Impact:
  Using a clipboard preset after editing a locked custom size creates an unexpectedly cropped canvas and can discard artwork outside its shortened height.

- Reproducibility:
  Consistently reproducible

### BUG-023: CLI ignores a missing input project and reports default-project data

- Environment and Preconditions:
  Pinned Pixelorama v1.2.5-dev CLI on the Ubuntu 22.04 VM. The supplied cli-no-effects.pxo is a valid six-frame native project. `/home/qa/output/verification/does-not-exist-30.pxo` is confirmed absent before each command.

- Steps to Reproduce:
  1. Run `pixelorama --headless --quit -- cli-no-effects.pxo --framecount` and record stdout/stderr and exit code.
  2. Change only the input path to nonexistent `does-not-exist-30.pxo` and repeat `--framecount`.
  3. With the nonexistent input, run `--export --output cli-missing-export-final.png`; inspect the output PNG's dimensions and alpha pixels.

- Expected Behavior:
  The CLI reports that the requested input is missing and fails without returning project statistics or exporting a substitute project.

- Basis for Expected Behavior:
  The fixed CLI help accepts a project file followed by `--framecount` or `--export`. Those operations are meaningful only for the supplied project; silently processing an unrelated default canvas gives the caller false data.

- Actual Behavior:
  The valid project prints 6 frames and exits 0. The missing path prints 1 frame and exits 0 with no missing-file diagnostic. A missing-input export also exits 0 and creates a blank, fully transparent 64x64 PNG.

- Affected Workflow and User Impact:
  Automated checks and batch exports can report or publish default blank artwork when an expected input file is absent, without detecting the missing source.

- Reproducibility:
  Consistently reproducible
