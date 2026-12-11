# Bug QA Report

## Basic Information

- Software Under Test: Synfig Studio
- Software Version: 1.5.5, pinned commit 751779eedc3ec18c47e4d2d9f0265b86d3e45afd; installed synfigstudio SHA-256 880635907a8f94d043c9ee531454b74514d393b5648690778e2156a73e6cda1d
- Shared Test Environment: Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic x86_64, GNOME 42.9/Xorg at 1920x1080, English GUI (LANG=en_US.UTF-8). Guest system zone Asia/Hong_Kong; desktop clock UTC+08:00. GTKmm 3.24.5, GLibmm 2.66.2, Cairo 1.16.0 and Pango 1.50.6. All entries use the pinned installed GUI build. For BUG-011 and BUG-012, the classic icon theme inherits Humanity,Adwaita to provide the GTK icons.

## Bug List

### BUG-001: Reopening Toolbox leaves most tools clipped in a small floating panel

- Environment and Preconditions:
  Synfig Studio was open on the 1920x1080 Xorg desktop. The docked Toolbox initially showed its complete grid of selection and drawing tools.

- Steps to Reproduce:
  1. Right-click the Toolbox tab and select Close.
  2. Choose Window > Toolbox to reopen it and inspect the resulting panel.

- Expected Behavior:
  The reopened Toolbox presents its tool buttons without a manual panel resize.

- Basis for Expected Behavior:
  The same Toolbox displayed its complete tool grid before Close; Window > Toolbox is the application's visible command to restore that panel.

- Actual Behavior:
  The Toolbox returned as a small floating Dock Panel at the upper left. Only its first tool rows were visible; the remaining buttons were clipped below its bottom edge. Resizing the panel manually revealed those buttons. Synfig remained running.

- Affected Workflow and User Impact:
  The clipped buttons are initially inaccessible from the reopened Toolbox until the user resizes it.

- Reproducibility:
  Consistently reproducible

### BUG-002: Enabling a second Plant softens unchanged background edges in PNG output

- Environment and Preconditions:
  A disposable 480x270 animation contained a four-color PNG background inside a Group and one visible Plant. The measured red/green boundary at image row 50 was away from the Plant artwork. GUI Render Settings used current-frame PNG, quality 3 and anti-aliasing 1.

- Steps to Reproduce:
  1. Duplicate the Plant layer so two Plant rows are visible above the unchanged background.
  2. Render the current frame to PNG through Synfig's Render Settings.
  3. Disable one Plant, render the same frame with the same settings, and compare row 50 at the red/green and left outer background edges.

- Expected Behavior:
  Adding a second Plant does not change the edge softness of the unchanged background away from the Plant artwork.

- Basis for Expected Behavior:
  The background artwork, frame and render settings were held constant between the two GUI renders; changing only Plant visibility should not blur unrelated background pixels.

- Actual Behavior:
  In the two-Plant PNG, row 50 at x=241 is RGB (179,75,0), versus (127,127,0) in the one-Plant control. At x=243 the two-Plant image is (9,245,0), versus pure green (0,255,0). At the left red edge x=121, alpha is 101 with two Plants versus 163 with one. Both outputs are 480x270, and the two-Plant edge transition spans farther into adjacent pixels.

- Affected Workflow and User Impact:
  For this scene, enabling the second Plant softens exported background edges outside the Plant artwork, reducing edge fidelity in the PNG.

- Reproducibility:
  Consistently reproducible

### BUG-003: Layers panel briefly shows stale Circle Z Depth after a successful edit

- Environment and Preconditions:
  A disposable animation had a selected Circle layer. Its Z Depth was visible in both Layers and Parameters before the edit.

- Steps to Reproduce:
  1. Edit the selected Circle's Z Depth in Parameters to 2.5 and commit it.
  2. Immediately compare the selected row's Z Depth in Layers with Parameters, then reselect the Circle.

- Expected Behavior:
  After a successful commit, the selected Circle's Z Depth in Layers agrees with Parameters, subject to display rounding.

- Basis for Expected Behavior:
  Both panels describe the same selected layer property, and Synfig displayed a successful Set Layer Parameter(Circle):Z Depth status.

- Actual Behavior:
  Immediately after the success status, Parameters showed 2.5 but the selected Layers row still showed 0.0. After reselecting the Circle, Layers refreshed to about 2.50025 while Parameters remained 2.5. The mismatch was transient.

- Affected Workflow and User Impact:
  Until selection is refreshed, the stale Layers value can mislead a user inspecting layer depth and ordering. Persistence beyond reselection was not observed.

- Reproducibility:
  Consistently reproducible

### BUG-004: General Restore Defaults leaves a customized Redo shortcut unchanged

- Environment and Preconditions:
  Preferences > Shortcuts initially showed Redo bound to Shift+Ctrl+Z. The English Preferences dialog also had a general Restore Defaults control.

- Steps to Reproduce:
  1. Double-click Redo's shortcut and change it to Ctrl+Alt+R.
  2. Click the general Restore Defaults button and confirm Restore.
  3. Close Preferences with OK, reopen it, and inspect Redo under Shortcuts.

- Expected Behavior:
  The general Restore Defaults action restores Redo to its initial Shift+Ctrl+Z binding.

- Basis for Expected Behavior:
  Redo's initial binding was observed in the same dialog, and the general restore confirmation said settings would be restored to default.

- Actual Behavior:
  Redo accepted Ctrl+Alt+R, but still showed Ctrl+Alt+R after the restore confirmation and after Preferences was closed and reopened. The separately selected Centimeters preference also persisted on the System page.

- Affected Workflow and User Impact:
  A user who chooses the general restore command still has a customized Redo binding and may invoke the wrong key combination.

- Reproducibility:
  Consistently reproducible

### BUG-005: Importing an SVG rectangle with 50% width produces a nearly zero-width shape

- Environment and Preconditions:
  A fresh 480x270 animation was open. percent-rect.svg has a 210x297 SVG viewBox and a rectangle with width="50%" and height="50%". fixed-rect.svg is identical except width="105" and height="148.5".

- Steps to Reproduce:
  1. Create a new animation and use File > Import to add percent-rect.svg. Save the animation as percent-import.sifz.
  2. Create another new animation, import fixed-rect.svg through File > Import, and save it as fixed-import.sifz.
  3. Compare the imported Rectangle point1 and point2 values in the saved Synfig files.

- Expected Behavior:
  The percentage rectangle spans half of the 210x297 SVG viewport, matching the numeric 105x148.5 rectangle.

- Basis for Expected Behavior:
  SVG 2 Geometry Properties defines rect width and height percentages relative to the SVG viewport. Here 50% of 210 is 105 and 50% of 297 is 148.5; the numeric control tests those exact dimensions in the same importer.

- Actual Behavior:
  The imported 50% rectangle saved with width 0.0083327294 and height 0.0083332062 Synfig canvas units. The numeric control saved with width 1.75 and height 2.474998951 units. The percentage width is about 1/210 of the equivalent numeric width, and the shape is nearly invisible.

- Affected Workflow and User Impact:
  An SVG that sizes artwork with percentages imports with a nearly invisible rectangle, so its intended composition is lost in the Synfig animation.

- Reproducibility:
  Consistently reproducible

### BUG-006: SVG gradient disappears when its referenced definition follows it

- Environment and Preconditions:
  Synfig Studio was running on the pinned Ubuntu/Xorg desktop. gradient-forward.svg and gradient-backward.svg each contain a 200x100 viewport, one rectangle filled by url(#alias), a red-to-blue base linearGradient and an alias using xlink:href="#base". Only the order of the two gradient definitions differs.

- Steps to Reproduce:
  1. Create a new animation and use File > Import to import gradient-forward.svg, where alias appears before base. Save as gradient-forward.sifz.
  2. Create another new animation and import gradient-backward.svg, where base appears before alias. Save as gradient-backward.sifz.
  3. Compare the rectangle on the canvas and the linear_gradient layer and stops in the two saved documents.

- Expected Behavior:
  The same red-to-blue gradient is resolved for the rectangle in either definition order.

- Basis for Expected Behavior:
  Both SVGs use the same xlink:href target and geometry. SVG fragment references identify a gradient by ID regardless of document order; swapping only definitions is a direct control for order dependence.

- Actual Behavior:
  The forward-reference import showed a black rectangle and its saved document had no linear_gradient layer. The reversed-order control produced a linear_gradient layer with red and blue stops and displayed nonblack fill.

- Affected Workflow and User Impact:
  Importing artwork with a forward gradient reference loses its intended colors and leaves the affected shape black.

- Reproducibility:
  Consistently reproducible

### BUG-007: Playback exits Synfig Studio when the supplied animation has active Spherize layers

- Environment and Preconditions:
  Run the pinned Synfig Studio build on Ubuntu 22.04/Xorg. Use on.sifz from issue #3791 or off.sifz from the same source. Both have three active Spherize layers; they differ in Free Time state. Each paired no-spherize derivative changes only those three Spherize active flags to false.

- Steps to Reproduce:
  1. Open off.sifz using File > Open and click Play from frame 0. Observe the editor window and process after eight seconds.
  2. Restart Synfig Studio after the exit. Open off-no-spherize.sifz and click Play from frame 0; observe the same interval.
  3. Repeat the pair with on.sifz and on-no-spherize.sifz, which have Free Time active.

- Expected Behavior:
  The editor remains open and previews the animation in both Spherize states.

- Basis for Expected Behavior:
  Play is the editor command for animation preview. The paired derivatives keep the same document structure and disable only the three Spherize layers; both derivatives play without closing the editor. The issue comment also identifies Spherize as a possible trigger.

- Actual Behavior:
  With Spherize active, clicking Play made the Synfig Studio window and process disappear for both Free Time states. The disabled-Spherize derivatives stayed open after Play, including the one with Free Time active. Restart after the exit displayed Synfig Studio’s unsaved-change recovery prompt.

- Affected Workflow and User Impact:
  Previewing the affected animation exits the editor, interrupting work and risking unsaved changes. The evidence covers this supplied animation.

- Reproducibility:
  Consistently reproducible

### BUG-008: A directly referenced SVG linear gradient imports with coincident endpoints and renders as a solid fill

- Environment and Preconditions:
  Use pinned Synfig Studio 1.5.5 on Ubuntu 22.04/Xorg. clip-gradient.svg has a 200x100 viewport, one rectangle filled with url(#fill), and a direct red-to-blue linearGradient. clip-solid.svg differs only by replacing that fill with #ff0000.

- Steps to Reproduce:
  1. Create a new animation; use File > Import for clip-gradient.svg, then save the document as clip-gradient.sifz.
  2. In a separate new animation, import clip-solid.svg and save as clip-solid.sifz.
  3. Render each saved document at frame 0 with the pinned synfig command-line renderer and inspect the rectangle. Examine the linear_gradient p1 and p2 in clip-gradient.sifz.

- Expected Behavior:
  The gradient rectangle transitions from red to blue across its width; the solid-fill control stays red.

- Basis for Expected Behavior:
  The SVG linearGradient has red and blue stops and no x1/y1/x2/y2 override, so its standard default runs from 0% to 100% across the object bounding box. The control isolates the fill while keeping the rectangle and viewport identical.

- Actual Behavior:
  The saved linear_gradient has red/blue stops, but p1 and p2 are both (-1.6666669846, 0.8333330154). The rendered gradient PNG is byte-identical to the solid-red control PNG; both are uniformly red in the rectangle. Changing only p2.x in a diagnostic copy of the saved document causes the same renderer to draw multiple red/blue pixel values.

- Affected Workflow and User Impact:
  Imported SVG artwork using this direct linear gradient loses its fill transition and displays a single color.

- Reproducibility:
  Consistently reproducible

### BUG-009: SVG page dimensions in millimeters displace a rectangle without scaling it

- Environment and Preconditions:
  Pinned Synfig Studio 1.5.5 on Ubuntu 22.04/Xorg. page-px.svg and page-mm.svg have the same 0 0 210 297 viewBox and the same red 30x30 rectangle at (80,150); only the root width/height units differ.

- Steps to Reproduce:
  1. In a fresh document, use File > Import for page-px.svg and save the result as page-px.sifz.
  2. In another fresh document, import page-mm.svg and save it as page-mm.sifz.
  3. Compare the red rectangle in the GUI and its Rectangle point1/point2 coordinates in the two saved documents.

- Expected Behavior:
  The SVG viewBox and child coordinates keep the rectangle in the same relative location and at 30/210 of the page width. Honoring millimeters may change absolute size, but page and child geometry must scale together.

- Basis for Expected Behavior:
  SVG viewBox maps one 210x297 user-coordinate rectangle to the declared viewport. Changing only the viewport's physical units does not change the normalized position or size of child geometry. This paired control holds the viewBox and rectangle attributes fixed.

- Actual Behavior:
  The unitless-page import saves the rectangle at x=-0.416667..0.083333 with width 0.5 canvas units and shows it on the canvas. The millimeter-page import saves it at x=-5.280840..-4.780840 with the same width 0.5, shifting it 4.864173 units left; the red rectangle is no longer visible in the GUI viewport.

- Affected Workflow and User Impact:
  Physical-unit SVG pages can lose visible artwork on import because its position changes without a matching size transform.

- Reproducibility:
  Consistently reproducible

### BUG-010: Extract Layer closes Synfig Studio after exporting from an unsaved canvas

- Environment and Preconditions:
  Pinned Synfig Studio 1.5.5 on Ubuntu 22.04/Xorg. Create a fresh unsaved document, import the supplied 32x32 red extract-input.png, and select its image child layer.

- Steps to Reproduce:
  1. Right-click the imported image child and choose Extract Layer.
  2. In the Extract Layer dialog enter extract-probe as the name and click Export once.
  3. Observe the Synfig Studio window and process immediately after the command.

- Expected Behavior:
  The command exports the layer or reports an actionable destination error; the editor remains open.

- Basis for Expected Behavior:
  Extract Layer is offered in the image layer's context menu and presents an Export dialog. A failed export must not terminate the editing session, especially for an unsaved document.

- Actual Behavior:
  The dialog opened and Studio PID 34425 was alive at 05:47:07Z. After Export, the 05:47:33Z check found no synfigstudio process or window; the desktop screenshot also showed the editor gone. No extract-probe file was found in the searched home directory.

- Affected Workflow and User Impact:
  Confirming Extract Layer can close the editor and discard unsaved work in this tested route.

- Reproducibility:
  Consistently reproducible

### BUG-011: Ctrl-scroll zoom shifts an off-center canvas relative to a centered control

- Environment and Preconditions:
  Open BirchLeaf.sif with its off-center canvas origin in the pinned GUI. Open a control copy whose only changed canvas property is a centered view box. Keep both tabs at 100% zoom in the same 1920x1080 window.

- Steps to Reproduce:
  1. With BirchLeaf.sif active, place the pointer at screen position (850,505) and apply one Ctrl+scroll-up notch.
  2. Return to the 100% baseline, activate the centered control, and apply one Ctrl+scroll-up notch at the same pointer position.
  3. Compare the canvas bounds and artwork positions at 125%.

- Expected Behavior:
  The off-center canvas zoom remains anchored to the intended viewport point, as the centered control does under the same pointer and zoom change.

- Basis for Expected Behavior:
  The paired documents differ only in canvas origin/view-box placement. A Ctrl-scroll zoom at the same pointer location should preserve that viewport anchor; the centered control provides a working reference for this operation.

- Actual Behavior:
  Both tabs zoom from 100% to 125%, growing from 128x128 to 160x160 pixels. The off-center canvas top remains at screen y=444 while the centered control's top moves from y=444 to y=428. The off-center artwork therefore shifts down relative to the same viewport anchor.

- Affected Workflow and User Impact:
  Repeated zooming on a document with an offset canvas origin can move the artwork away from the pointer and interrupt close editing.

- Reproducibility:
  Consistently reproducible

### BUG-012: Bone-linked PNG moves its marked off-center pivot during rotation

- Environment and Preconditions:
  Open issue 1127's actor_V4_linked.sifz and its PNG assets in the pinned GUI. The right-arm actor_braccio_dx.png Group has Origin and Transformation linked to Bone 2, which begins at -90 degrees. Its red end marker is near screen (1028,360), away from the bone origin.

- Steps to Reproduce:
  1. In the Skeleton layer's Bones list, change Bone 2 Angle from -90 to -45 degrees and inspect the right-arm image and marked end.
  2. For a control, reopen the untouched attachment, disconnect the same right-arm Group's Origin and Transformation using the GUI parameter menus, and save that -90-degree baseline.
  3. Change the control's Bone 2 to -45 degrees and compare the image and marker with the linked state; inspect the saved parameter references.

- Expected Behavior:
  The linked image rotates around its specified off-center pivot, keeping the marked pivot at its configured location while the artwork follows the bone.

- Basis for Expected Behavior:
  The source attachment defines an off-center image marker and explicit bone links. A rotation about that designated point should not move the point itself. Disconnecting the links in the same document isolates bone-driven image motion from the static PNG control.

- Actual Behavior:
  With both bone links intact, changing Bone 2 to -45 degrees moves the right-arm image's red end marker from near (1028,360) to (945,288), away from its configured pivot. The unlinked control's PNG and red end stay at the original horizontal position while the same bone rotates. Saved SIFZ confirms bone_link Origin/Transformation in the target and plain vector/composite parameters in the control.

- Affected Workflow and User Impact:
  A rigged PNG can leave its intended rotation pivot, causing visible misalignment of character artwork during bone animation.

- Reproducibility:
  Consistently reproducible

### BUG-013: Alt-dragging the first keyframe leaves it in place while later keyframes can move

- Environment and Preconditions:
  Synfig Studio 1.5.5 at commit 751779eedc3ec18c47e4d2d9f0265b86d3e45afd on Ubuntu 22.04.3 LTS, Linux x86_64, Xorg 1920x1080. The recorded GUI binary SHA-256 is 880635907a8f94d043c9ee531454b74514d393b5648690778e2156a73e6cda1d. The recorded Keyframes panel test used keyframes-zero.sif with keys at 0f, 25f and 48f, and keyframes-shifted.sif with keys at 10f, 35f and 58f. The target row was selected before each drag.

- Steps to Reproduce:

  1. Copy keyframes-zero.sif and keyframes-shifted.sif from /opt/swe-gui/fixtures/synfig into a user-writable directory. These are the exact archived input files. Use fresh working copies for each target/control sequence and save outputs under separate names.
  2. Open keyframes-zero.sif and show the Keyframes panel. Select the second keyframe at 25f, hold Alt and drag its triangle approximately ten frames to the right. Save the resulting document as the recorded control.
  3. Open a fresh copy of keyframes-zero.sif. Select the first keyframe at 0f, hold Alt and drag its keyframe-bar triangle approximately ten frames right. Inspect the keyframe rows and save.
  4. Open keyframes-shifted.sif, select its first keyframe at 10f, and perform the same Alt-drag. Inspect and save the keyframe times.

- Expected Behavior:
  A sequence-shift gesture should preserve the spacing of the selected keyframe and its followers, or make any special first-keyframe restriction clear without silently moving only the followers.

- Basis for Expected Behavior:
  The same recorded gesture on the second keyframe moves that selected keyframe and its followers together. This control supports a discovery-level usability expectation; it does not prove an upstream or fixed-version contract requiring first-keyframe movement.

- Actual Behavior:
  The second-keyframe control saved 0f, 35f and 58f. Alt-dragging the first keyframe in the zero-start fixture saved the same 0f, 35f and 58f sequence: the first key stayed at zero while the later keys moved. With the nonzero-first fixture, the keys stayed at 10f, 35f and 58f.

- Affected Workflow and User Impact:
  The observed first-keyframe gesture did not shift the full sequence. In the zero-start fixture it changed the interval between the first and second keys from 25 to 35 frames, while the second-to-third interval remained 23 frames.

- Reproducibility:
  Consistently reproducible
