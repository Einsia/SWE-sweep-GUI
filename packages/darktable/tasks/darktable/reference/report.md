# Bug QA Report

## Basic Information

- Software Under Test: darktable
- Software Version: darktable 03eff75; pinned commit 03eff7533cec65d96d755ee6832cdf53013d4937
- Shared Test Environment: Ubuntu 22.04.3 LTS x86_64, GNOME/Xorg 1920x1080, en_US.UTF-8.

## Bug List

### BUG-001: Color Equalizer hue node jumps when dragged from its lower edge

- Environment and Preconditions:
  Pinned darktable on Ubuntu/Xorg; synthetic PNG open in Darkroom with Color Equalizer > Hue expanded. The target node is at screen x=1625, center near y=543.

- Steps to Reproduce:
  1. Record the neutral hue node position. Press at its lower edge (1625,548), drag the pointer to (1625,553), release and record the node position.
  2. Double-click the node to restore its baseline position.
  3. Press at the upper edge (1625,541), drag to (1625,546), release and record the node position.

- Expected Behavior:
  Both 5-pixel pointer drags should move the node by approximately 5 pixels without a large change based on where the circle was grabbed.

- Basis for Expected Behavior:
  The same node and same pointer displacement should produce the same relative change. Issue #18552 reports a jump specifically when its lower part is grabbed.

- Actual Behavior:
  The lower-edge 5-pixel drag shifted the node center from about y=543 to y=556 (13 pixels); after reset, the upper-edge 5-pixel drag shifted it to about y=549 (6 pixels). The lower-edge path therefore added about 7–8 pixels of unintended displacement.

- Affected Workflow and User Impact:
  Small Color Equalizer adjustments can overshoot when users begin a drag on the lower part of a node.

- Reproducibility:
  Consistently reproducible

### BUG-002: Single-row rating autocomplete discards a typed comparison operator

- Environment and Preconditions:
  Pinned darktable on Ubuntu 22.04/Xorg. Lighttable Collections is set to rating, with one visible three-star rating row; the selected image is already rated three stars.

- Steps to Reproduce:
  1. In the rating filter entry type >=3 and capture the entry before confirming.
  2. Press Return while only the three-star rating row is visible; inspect the entry.
  3. Assign four stars to the visible matching image and inspect the collection.
  4. As a control, enter >=2 while the rating list has both three- and four-star rows; press Return and inspect the entry and collection.

- Expected Behavior:
  The >=3 operator remains in the filter, so promoting a three-star image to four stars keeps it visible.

- Basis for Expected Behavior:
  Issue #23139 explicitly specifies preservation of a typed rating operator. A four-star image satisfies >=3, and the multirow control confirms the operator is supported by this widget.

- Actual Behavior:
  Return silently changed >=3 to exact 3 in the one-row case. Promoting that image to four stars made the collection empty. With multiple rating rows, >=2 remained intact and displayed qualifying images.

- Affected Workflow and User Impact:
  A rating-based culling collection can lose images as they are promoted, interrupting review and making the selected set misleading.

- Reproducibility:
  Consistently reproducible

### BUG-003: Collections history loses a saved film-roll wildcard query

- Environment and Preconditions:
  Pinned darktable on Ubuntu 22.04/Xorg. Lighttable Collections has four film rolls whose names include med009 and five additional images in rolls outside that pattern. The top filter is all images.

- Steps to Reproduce:
  1. Set Collections property to film roll; type %med009% and press Return. Record the input and collection count.
  2. Clear the filter to switch to all images, then open the Collections history menu and locate film roll: %med009%.
  3. Click that saved history item and inspect the filter input and collection count.

- Expected Behavior:
  Selecting the saved %med009% history item restores the same wildcard expression and the same 1642-image result as direct entry.

- Basis for Expected Behavior:
  Issue #23093 describes history restoring a wildcard expression as a collection rule; the same expression works when entered directly, and the saved menu displays it verbatim.

- Actual Behavior:
  Direct entry retained %med009% and returned 1642 images. The history menu saved the exact expression, but selecting it cleared the input and restored all 1647 images.

- Affected Workflow and User Impact:
  Saved wildcard searches cannot reliably restore a working collection; the user may review or act on five unintended images.

- Reproducibility:
  Consistently reproducible

### BUG-004: Underscore in a hierarchical export style name suppresses its hover preview

- Environment and Preconditions:
  Pinned darktable on Ubuntu 22.04/Xorg. One image is selected in Lighttable. Save two hierarchical styles from the same image under QA23018: matchedPlain and matched_Plain. Both use description 'QA matched style' and the same four style items; their names differ only by one underscore.

- Steps to Reproduce:
  1. Create QA23018|matchedPlain and QA23018|matched_Plain from the same selected image history with identical descriptions and included items.
  2. Open the Export module's style selector and enter the QA23018 submenu.
  3. Hover matchedPlain for three seconds, then hover matched_Plain for three seconds and compare their previews.

- Expected Behavior:
  The underscore-bearing style displays the same kind of module and description preview as the plain-name style when hovered.

- Basis for Expected Behavior:
  Issue #23018 isolates an underscore in a hierarchical style name as the condition suppressing the preview. The matched styles differ by only that character and have identical descriptions and style-item rows.

- Actual Behavior:
  Hovering matchedPlain displayed its description, four-item module list and image preview. Hovering matched_Plain in the same submenu highlighted its row but displayed no preview after the same delay.

- Affected Workflow and User Impact:
  Styles containing underscores lose their hover preview in the export selector, making it harder to inspect a style's edits before export.

- Reproducibility:
  Consistently reproducible

### BUG-005: Darkroom sidebar module menu jumps when History is hidden

- Environment and Preconditions:
  Pinned darktable on Ubuntu 22.04/Xorg. One image is open in Darkroom, with History and Snapshots visible in the left sidebar.

- Steps to Reproduce:
  1. Right-click the empty filler area below the left sidebar modules near (220,900) and record the show/hide menu position.
  2. Click the checked History item near (169,806) without moving the window; inspect the open menu position.
  3. Wait two seconds without another action, then click History at its new position near (170,600) to restore it.

- Expected Behavior:
  The show/hide menu remains anchored near the right-click point while modules are toggled, allowing consecutive choices without chasing the menu.

- Basis for Expected Behavior:
  Issue #22960 reports the jumping menu; linked PR #22968 explains that changing the module list should preserve the pointer-position anchor. The direct idle and restore controls establish the fixed-build behavior independently of that later fix.

- Actual Behavior:
  Hiding History moved the still-open menu from approximately y=553..888 to y=347..681, 206 pixels upward. It remained there during an idle control and returned to the original location when History was shown again.

- Affected Workflow and User Impact:
  Repeated sidebar customization requires the user to relocate the menu after each toggle, and the next click may miss the intended item.

- Reproducibility:
  Consistently reproducible

### BUG-006: Separated masking panel intercepts a color-checker handle at the canvas edge

- Environment and Preconditions:
  Pinned darktable on Ubuntu 22.04/Xorg at 1920x1080. Open a color-checker image in Darkroom, set Color Calibration > calibrate with a color checker, and configure the masking panel as a separated panel beside the canvas. The image is fit to the canvas.

- Steps to Reproduce:
  1. Open the color-checker overlay and identify its upper-left corner handle around (519,180).
  2. Drag that handle to the left canvas boundary around (426,210). Then try to drag it inward to (468,240).
  3. Dismiss the panel, then drag the upper-right chart handle away from the edge, around (1476,180) to (1400,210), as a normal control.

- Expected Behavior:
  Dragging the chart handle at the canvas boundary moves that chart corner to the pointer endpoint without opening an unrelated panel.

- Basis for Expected Behavior:
  Issue #23143 describes the edge-handle conflict, and linked PR #23145 identifies a 26-pixel edge halo swallowing chart-handle clicks. The fixed-build away-from-edge drag demonstrates that this same chart can otherwise be adjusted.

- Actual Behavior:
  The first drag placed the upper-left chart handle at the canvas boundary. Starting the next drag there opened the separated masking panel over the chart, and the corner stayed at the edge instead of reaching (468,240). The away-from-edge corner moved to (1400,210) under the same drag action.

- Affected Workflow and User Impact:
  The separated masking panel intercepts a valid color-checker handle near the canvas edge, preventing precise chart alignment unless the user first repositions the overlay from another point.

- Reproducibility:
  Consistently reproducible

### BUG-007: Snapshot split handle disappears after being dragged below the canvas

- Environment and Preconditions:
  Pinned darktable on Ubuntu 22.04/Xorg at 1920x1080. A single imported image is open in Darkroom with a snapshot selected; horizontal split comparison is active.

- Steps to Reproduce:
  1. Open a JPEG or PNG image in Darkroom, make a snapshot, select it, and use the horizontal split comparison mode.
  2. Drag the snapshot split line down while keeping the pointer inside the image; observe that it follows the pointer.
  3. Drag the same line into the lower border outside the canvas, then switch to the side-by-side comparison mode to confirm the snapshot remains selected.

- Expected Behavior:
  The split handle remains reachable within the canvas after a drag reaches the lower border, so the user can keep adjusting the comparison boundary.

- Basis for Expected Behavior:
  Issue #23177 explicitly expects the snapshot handle to remain accessible and describes the same drag-to-border sequence. The fixed-build in-canvas drag control shows the handle normally follows the pointer before leaving the canvas.

- Actual Behavior:
  The horizontal split line moved from roughly y=536 to y=630 while dragged within the canvas. Dragging it onward below the image to y=967 made the line disappear; switching to side-by-side still showed both comparison panes, so the snapshot itself had not been removed.

- Affected Workflow and User Impact:
  A snapshot comparison can become stuck with its split boundary off-canvas; the user loses the on-canvas handle needed to adjust that comparison.

- Reproducibility:
  Consistently reproducible

### BUG-008: Embedded mask header vanishes from an expanded module when another module gains focus

- Environment and Preconditions:
  Pinned darktable on Ubuntu 22.04/Xorg at 1920x1080. In Darkroom preferences disable 'expand a single processing module at a time'. Set the mask panel position to 'embedded within each module'. Enable and expand both Exposure and Color Balance RGB on one image.

- Steps to Reproduce:
  1. Focus the expanded Exposure module and verify that its embedded mask header is visible below its controls.
  2. Expand and focus Color Balance RGB while leaving Exposure expanded, then scroll the Active Modules panel to the Exposure controls.
  3. Observe whether Exposure still has a mask header; click Exposure to refocus it as a normal control.

- Expected Behavior:
  Each expanded mask-capable module retains its embedded mask header even when another expanded module has focus.

- Basis for Expected Behavior:
  Issue #22843's maintainer confirms the multi-expanded-module case was not handled and linked PR #22852 explicitly adds a mask header to each expanded module. The fixed-build focused Exposure control shows that its embedded header exists and can appear in the same module.

- Actual Behavior:
  With Color Balance RGB focused, Exposure remained expanded with its controls visible, but the next module began immediately after 'area exposure mapping'; Exposure's embedded mask header was missing. Refocusing Exposure made that header appear below the same controls.

- Affected Workflow and User Impact:
  When editing several expanded modules, an unfocused module loses its mask entry point and mask-state cue until the user refocuses it.

- Reproducibility:
  Consistently reproducible

### BUG-009: Near-fit color-picker samples stay screen-fixed while the image pans

- Environment and Preconditions:
  Pinned darktable on Ubuntu 22.04/Xorg, 1920x1080. Import the attached 1190x650 PNG, open it in Darkroom with the color picker expanded and no mask being edited. The visible image viewport is approximately 1139 pixels wide, so 100% zoom gives a viewport/image width ratio of 1139/1190 = 0.957 (the source's 0.95 <= box < 1 interval).

- Steps to Reproduce:
  1. Set the navigator to 100% zoom. Activate the color picker, click the image near (500,400) and (900,400), and add both as live samples with 'display samples on image' checked.
  2. Turn off active picking without removing the saved samples. Drag the image 40 screen pixels left; compare the title and both sample crosses before and after.
  3. As a control, set 200% zoom and drag the same image 40 screen pixels right; compare the visible sample cross with the image title.

- Expected Behavior:
  A saved live sample remains attached to its selected image location as a pannable image moves, including when that image nearly fits the viewport.

- Basis for Expected Behavior:
  The later commit 8526fca describes the near-fit condition as an overlay-center error that draws color pickers off the image. On this fixed build the same saved sample tracks the image correctly during the matched 200% pan.

- Actual Behavior:
  At 100% zoom the title shifted about 40 pixels left during the pan, while the two saved sample crosses stayed at x=500 and x=875. At 200% zoom, the title and the visible cross both shifted about 40 pixels right. Thus only the tested near-fit pan detached the displayed sample positions from the image.

- Affected Workflow and User Impact:
  Near-fit Darkroom sampling marks can point to the wrong apparent image location after panning, misleading color inspection.

- Reproducibility:
  Consistently reproducible

### BUG-010: Renaming a style during batch edit reopens it and skips another selected style

- Environment and Preconditions:
  Pinned darktable 03eff7533cec65d96d755ee6832cdf53013d4937 on Ubuntu 22.04/Xorg, Lighttable Styles panel. Create four disposable styles named MED009_0109_A, _C, _E and _G and select them for batch editing in alphabetical order.

- Steps to Reproduce:
  1. Open batch edit for A, C, E and G. In the first A dialog, change the style name from MED009_0109_A to MED009_0109_D and save.
  2. Record the next style-edit dialog. Save it without renaming and record the following dialog.
  3. As a control, batch edit the resulting C and D styles without renaming C; save C and record the next dialog.

- Expected Behavior:
  Batch edit visits each originally selected style exactly once, so renaming A to D does not reopen it or skip C.

- Basis for Expected Behavior:
  Issue #18712 supplies this style-name reorder sequence and its expected per-style traversal. The same fixed-build batch editor advances C to D normally when C is saved without a rename.

- Actual Behavior:
  After A was renamed D, the next dialog was edit style MED009_0109_D again. Saving that D unchanged opened edit style MED009_0109_E, bypassing selected C. In the unrenamed C/D control, saving C opened D as expected.

- Affected Workflow and User Impact:
  Renaming a style during a multi-style edit can make a selected style receive no edit while another style is presented twice, so users cannot trust completion of the batch.

- Reproducibility:
  Consistently reproducible

### BUG-011: Immediate Darkroom navigation after export saves the next image

- Environment and Preconditions:
  Pinned darktable 03eff753 on Ubuntu 22.04/Xorg. A red 800x600 PNG and a blue 800x600 PNG are the only images in one film roll, with red active in Darkroom. Export JPEG 8-bit quality 95 to a writable directory using unique filenames.

- Steps to Reproduce:
  1. With the red image visible, press Ctrl+E and immediately Space, without an inserted delay. Inspect the exported JPEG and the image now visible in Darkroom.
  2. Return to red. Press Ctrl+E, wait three seconds for export, then press Space; inspect this JPEG.
  3. Return to red. Export without switching, then repeat the immediate Ctrl+E/Space sequence and inspect both outputs.

- Expected Behavior:
  Ctrl+E exports the red image active at command time even when Space immediately advances to blue.

- Basis for Expected Behavior:
  Issue #14859 reports this exact key sequence; delayed-switch and no-switch controls on the same pinned build export red correctly.

- Actual Behavior:
  Two immediate sequences exported blue JPEGs, with center RGB=(0,0,254), after starting on red. The delayed-switch and no-switch controls exported red JPEGs, center RGB=(254,0,0).

- Affected Workflow and User Impact:
  Photographers exporting while advancing through edits can silently save the next image and miss the intended one.

- Reproducibility:
  Consistently reproducible

### BUG-012: Tag collection custom order resets visually on restart

- Environment and Preconditions:
  Pinned darktable on Ubuntu/Xorg. Two synthetic red and blue PNGs are tagged qa-med009-0446; Lighttable Collections property is tag, the tag is selected, and sort by is custom sort.

- Steps to Reproduce:
  1. Drag the blue image before the red image and confirm the order is blue/red.
  2. Close and restart darktable with the same catalog and tag collection. Observe order and sort label.
  3. Select Custom Sort again from the sort menu and observe the order.

- Expected Behavior:
  The manually reordered tag collection should still display blue/red immediately after restart while Custom Sort is selected.

- Basis for Expected Behavior:
  The sort control still displays Custom Sort on restart and the stored order is recovered by reselecting that same mode; restarting must not change the meaning of the selected sort mode.

- Actual Behavior:
  After restart the images are red/blue while the sort control says Custom Sort. Reselecting Custom Sort restores blue/red.

- Affected Workflow and User Impact:
  A photographer returning to a tagged collection sees a misleading order until the sorting mode is manually reselected.

- Reproducibility:
  Consistently reproducible

### BUG-013: Skipping an existing disk export still advances the image's export timestamp

- Environment and Preconditions:
  Pinned darktable 03eff753 on Ubuntu 22.04/Xorg. One selected colors.png image has export_timestamp=-1. A pre-existing 1,388-byte JPEG at /home/qa/work/med009-export-skip/skip-case.jpg has SHA-256 7f6e56edcbfe3e5a5243e81ccc0786dd809dfa8b20d231e2521eab5717b97105. Export is JPEG (8-bit), file on disk, filename /home/qa/work/med009-export-skip/skip-case, on conflict: skip.

- Steps to Reproduce:
  1. Record the existing target JPEG checksum and image 1's flags and export_timestamp through a read-only catalog query.
  2. Select the image and press Ctrl+E with the existing filename and skip conflict policy; wait four seconds and inspect the output file, directory and catalog row.
  3. Change only the filename to control-case and press Ctrl+E; wait four seconds and inspect the new JPEG and catalog row.

- Expected Behavior:
  A skipped export that writes no new image should leave its export timestamp unchanged; a successful export to a new filename should update it.

- Basis for Expected Behavior:
  The UI's 'on conflict: skip' setting means the existing output is kept without exporting it. The new-file control demonstrates that the export timestamp tracks a successful write on this build. PR #14973 discusses this exact success-accounting path.

- Actual Behavior:
  The skip target file checksum remained 7f6e56ed... and the directory gained no extra target file, but export_timestamp moved from -1 to 63930744575236151. Flags stayed 4197923. The new-file control wrote a 15,297-byte JPEG and moved the timestamp again to 63930744597145377.

- Affected Workflow and User Impact:
  A user who skips an existing output sees the catalog record the image as exported even though this action saved no new rendition, misleading export tracking.

- Reproducibility:
  Consistently reproducible

### BUG-014: Hot Pixels displays a negative fixed-pixel count for a RAW image

- Environment and Preconditions:
  Pinned darktable 03eff753 on Ubuntu 22.04/Xorg. Import the supplied Fujifilm X-T3 RAW xtransIV.raf into Lighttable, open it in Darkroom, and expose the Hot Pixels module. The module is initially disabled and its counter area blank.

- Steps to Reproduce:
  1. Open the RAW in Darkroom, search for Hot Pixels, expand it, and observe the blank counter while it is disabled.
  2. Enable Hot Pixels and select Mark Fixed Pixels; wait for the image to process, then read the displayed fixed-pixel count.
  3. Lower threshold from 0.0500 to about 0.0188 and raise strength from 0.2500 to about 0.9135; wait for processing and read the counter again.

- Expected Behavior:
  The fixed-pixel counter should display a nonnegative number, including zero when no pixels qualify.

- Basis for Expected Behavior:
  A pixel count cannot be negative. The module processes a RAW and adds a Hot Pixels history entry; its pinned implementation accumulates a nonnegative fixed count. Issue #23113 describes the same invalid -1 display.

- Actual Behavior:
  After enabling the module and Mark Fixed Pixels, the GUI displayed 'fixed -1 pixels' at threshold 0.0500 and strength 0.2500. It still displayed 'fixed -1 pixels' after threshold 0.0188 and strength 0.9135. The disabled control had no count.

- Affected Workflow and User Impact:
  RAW editors cannot use Hot Pixels' displayed count to assess whether its correction found any pixels.

- Reproducibility:
  Consistently reproducible

### BUG-015: Mask shortcut adds an ellipse while its controls stay folded

- Environment and Preconditions:
  Pinned darktable 03eff753 on Ubuntu 22.04/Xorg. A Fujifilm X-T3 RAW duplicate is open in Darkroom, Exposure is active with one circle mask, and its flexible mask controls are folded. Preferences > Shortcuts maps Ctrl+Alt+9 to processing modules/<blending>/shapes/add ellipse.

- Steps to Reproduce:
  1. In Preferences > Shortcuts, assign Ctrl+Alt+9 to Add Ellipse; confirm the mapping in the GUI.
  2. Return to Darkroom with Exposure's flexible mask panel folded. Move the pointer over the image, press Ctrl+Alt+9, then click the image to place the ellipse.
  3. Observe the new ellipse on the canvas and the folded right panel. Manually expand the panel and inspect its shape list.

- Expected Behavior:
  The shortcut-created shape should expose its flexible mask controls and list entry immediately so it can be adjusted.

- Basis for Expected Behavior:
  The shortcut is explicitly an Add Ellipse action and the canvas confirms a new shape. The same GUI exposes that shape's editable controls on manual panel expansion; issue #22944 names this specific missing expansion and links a later repair.

- Actual Behavior:
  The GUI reported '<blending> / shapes / add ellipse: on' and a second ellipse appeared on the canvas, but the right-side mask controls remained folded. After manually opening them, two shape entries were visible.

- Affected Workflow and User Impact:
  Users adding masks with a keyboard shortcut must separately open the mask panel before they can see and tune the new shape.

- Reproducibility:
  Consistently reproducible

### BUG-016: A first-instance Color Calibration shortcut changes columns after restart

- Environment and Preconditions:
  Pinned darktable 03eff753 on Ubuntu 22.04/Xorg. A Fujifilm RAW duplicate is open in Darkroom with two Color Calibration instances. Preferences > Shortcuts assigns Ctrl+Alt+8 to Color Calibration / Illuminant, effect popup, instance first.

- Steps to Reproduce:
  1. Create a second Color Calibration instance and assign Ctrl+Alt+8 to the Illuminant dropdown with effect popup and instance first in Preferences > Shortcuts.
  2. Confirm the row shows instance first and the shortcut opens the Illuminant popup. Close darktable normally with Ctrl+Q.
  3. Relaunch the same fixed build and inspect the Ctrl+Alt+8 row in Preferences > Shortcuts.

- Expected Behavior:
  The shortcut's effect and instance selections should survive an ordinary application restart without changing their columns.

- Basis for Expected Behavior:
  The Preferences row is a saved shortcut assignment. Reopening an unchanged assignment should preserve the selected popup effect and first-instance target; issue #22308 reports this exact serialization error.

- Actual Behavior:
  Before restart the GUI showed effect popup and instance first, and Ctrl+Alt+8 opened the Illuminant popup. After restart, the same row showed effect first and instance preferred. The saved shortcutsrc entry still encoded the first token after Illuminant, indicating it was reinterpreted on load.

- Affected Workflow and User Impact:
  A shortcut aimed at a specific Color Calibration instance loses that target after restart; users must repair the assignment before using it reliably.

- Reproducibility:
  Consistently reproducible

### BUG-017: Legacy daylight white balance leaves finetune inert

- Environment and Preconditions:
  Pinned darktable 03eff753 on Ubuntu 22.04/Xorg, fresh config and in-memory library, OpenCL disabled. The public Sony DSC-RX100M3 hlrecovery.arw and reporter's legacy version-3 hlrecovery.arw.xmp sidecar are adjacent and opened in Darkroom.

- Steps to Reproduce:
  1. Place the supplied hlrecovery.arw.xmp.txt beside hlrecovery.arw without its .txt suffix, then launch the fixed GUI with a new config directory and open the RAW.
  2. Search for White Balance and expand it. Note that Settings is blank, finetune is -1 mired, temperature 5148 K and tint 1.072.
  3. Scroll downward three steps over finetune; compare the displayed finetune, temperature and tint. Then manually select daylight from Settings and adjust finetune again as a control.

- Expected Behavior:
  The legacy daylight edit should identify its matching preset and finetune should change the white-balance temperature and tint.

- Basis for Expected Behavior:
  The same fixed GUI offers a daylight preset whose finetune changes temperature/tint when selected. The legacy sidecar stores multipliers matching that camera preset, and issue #23110 gives the exact old-format fixture and expected values.

- Actual Behavior:
  The legacy sidecar produced blank Settings. Three downward wheel events changed finetune from -1 to -4 mired but temperature remained 5148 K and tint 1.072. Selecting daylight manually restored a named setting; subsequent adjustment reached -7 mired, 3948 K and tint 1.065.

- Affected Workflow and User Impact:
  Users reopening pre-4.8 daylight white-balance edits cannot tell which preset is active or fine-tune it until they reselect the preset.

- Reproducibility:
  Consistently reproducible

### BUG-018: OR collection filter narrows an all-rating collection

- Environment and Preconditions:
  Pinned darktable on Ubuntu/Xorg, three local JPEGs including A.jpg and B.jpg imported into Lighttable. Collection Filters has a rating rule set to all.

- Steps to Reproduce:
  1. Confirm rating=all displays all three images.
  2. Add a filename=A.jpg rule with AND and observe the one-image intersection.
  3. Change only that rule's connector to OR and inspect the result.

- Expected Behavior:
  Rating=all OR filename=A.jpg should include every image already matched by rating=all.

- Basis for Expected Behavior:
  OR is a union. The same GUI shows that rating=all matches all three imported images, while AND narrows to A.jpg; issue #14944 identifies this collection-filter behavior.

- Actual Behavior:
  Rating=all showed three images. AND filename=A.jpg showed only A.jpg, and changing that connector to OR still showed only A.jpg instead of restoring all three.

- Affected Workflow and User Impact:
  A saved collection using an OR condition can silently omit photos that meet another rule.

- Reproducibility:
  Consistently reproducible

### BUG-019: Capture-time edits leave a sorted thumbnail in its old position

- Environment and Preconditions:
  Pinned darktable on Ubuntu/Xorg, 12 local JPEGs in Lighttable sorted by capture time descending; target catalog image 3 and a separate image with a November 21 timestamp.

- Steps to Reproduce:
  1. Use Geotagging date/time Apply to move the selected image's capture time from November 21 to November 20; inspect its catalog timestamp and grid position.
  2. Switch sort away from and back to capture time to compare the correct position.
  3. Move the same image to November 22, inspect its unchanged grid position, then reselect capture-time sort again.

- Expected Behavior:
  The thumbnail should move automatically to its timestamp-correct position after each capture-time edit.

- Basis for Expected Behavior:
  The collection is explicitly sorted by capture time. Issue #18690 requests automatic re-sorting, and reselecting the same sort field in the fixed GUI establishes the correct order.

- Actual Behavior:
  The catalog timestamp changed to November 20 and later November 22, but the thumbnail stayed in its old first and later last positions. Explicitly reselecting capture-time sort moved it to the correct last and then first positions; the control image retained November 21.

- Affected Workflow and User Impact:
  Timestamp correction leaves a chronologically sorted review grid misleading until users manually refresh sorting.

- Reproducibility:
  Consistently reproducible

### BUG-020: Copying onto a same-named photo creates a version of the wrong image

- Environment and Preconditions:
  Pinned darktable on Ubuntu/Xorg. A destination film roll contains a green 900x600 JPEG named 08-noexif.jpg with three catalog versions; a separate source film roll contains a red 320x240 JPEG with the same basename.

- Steps to Reproduce:
  1. Select the red source JPEG in Lighttable and choose Copy from actions on selection.
  2. Choose the film roll already containing the green same-named JPEG and confirm.
  3. Inspect the destination film roll, its physical files and the source film roll; compare with a non-collision Move control.

- Expected Behavior:
  Copy should create a separate destination file for the selected red image or reject the collision without adding a misleading catalog entry.

- Basis for Expected Behavior:
  The selected source has different dimensions and pixels from the existing destination. The non-collision control created its corresponding physical file and sidecar; issue #4427 describes the same-name catalog mismatch.

- Actual Behavior:
  The destination count rose from four to five and gained a green thumbnail. Its base JPEG remained the original 6644-byte green file, and a new _03.xmp sidecar appeared, but no red JPEG was copied. The 1188-byte red source remained in its source film roll.

- Affected Workflow and User Impact:
  A user may believe a distinct photo was copied while the catalog instead adds a version of an unrelated same-named destination photo.

- Reproducibility:
  Consistently reproducible

### BUG-021: Metadata edit leaves a collection search showing an outdated match

- Environment and Preconditions:
  Pinned darktable on Ubuntu/Xorg, two local JPEGs imported into Lighttable. One selected JPEG has Title med009_before, and the Collection Filters Search rule contains med009_before.

- Steps to Reproduce:
  1. Confirm the old-title search narrows the collection to the selected JPEG.
  2. In Metadata Editor change its Title to med009_after and Apply; leave the search query unchanged for more than five seconds.
  3. Re-enter med009_after and then med009_before in the same rule as a query-refresh control.

- Expected Behavior:
  After the Title edit, the unchanged old-title search should stop displaying the edited image.

- Basis for Expected Behavior:
  Search membership depends on the current Title. Manual query refresh found the new title and excluded the old one; PR #4540 identifies collection refresh after metadata changes.

- Actual Behavior:
  Metadata Editor showed med009_after, but the old-title search still displayed the JPEG after more than five seconds. Re-entering med009_after returned it, while re-entering med009_before returned zero images.

- Affected Workflow and User Impact:
  Metadata-based collections can show photos that no longer match until users manually refresh their query.

- Reproducibility:
  Consistently reproducible

### BUG-022: Collections folder scroll position resets after a Darkroom round trip

- Environment and Preconditions:
  Pinned darktable on Ubuntu/Xorg, 30 numbered local folders recursively imported into an isolated Lighttable catalog. Collections shows a scrollable film-roll folder list.

- Steps to Reproduce:
  1. Scroll Collections to folders 11 through 30 and select folder-25; confirm its one-image film roll remains visible.
  2. Open that image in Darkroom and wait for it to render.
  3. Return to Lighttable without touching the Collections list and inspect its position after a short idle period.

- Expected Behavior:
  The active folder should remain visible at the previous Collections scroll position after returning from Darkroom.

- Basis for Expected Behavior:
  Issue #10446 asks that returning to Lighttable restore the previous Collections scroll position and keep the folder being browsed visible. The before/after list positions provide the observed comparison.

- Actual Behavior:
  The list originally showed folders 11 through 30 with folder-25 highlighted. On return it showed folders 1 through 19 from the top, leaving folder-25 offscreen while the center still showed one image. The reset persisted after two seconds idle.

- Affected Workflow and User Impact:
  Reviewing images across many folders repeatedly loses the user's place in the folder tree.

- Reproducibility:
  Consistently reproducible

### BUG-023: A shortcut uses the first keyboard layout instead of the active layout

- Environment and Preconditions:
  Pinned darktable on Ubuntu/Xorg Lighttable with a selected local image and f bound to preview. The XKB layout order is fr(bepo),fr(oss), with fr(oss) actively selected as group 1.

- Steps to Reproduce:
  1. Confirm physical keycode 41 opens preview under a single US layout.
  2. With fr(oss) active as the second XKB group, send keycode 41, which maps to f in that group and e in the first group.
  3. Switch to fr(oss) as the only layout and send the same keycode as a matched control.

- Expected Behavior:
  The active layout's f mapping should trigger the image preview in both dual-layout and single-layout configurations.

- Basis for Expected Behavior:
  XKB reports group 1 active and maps keycode 41 to f there. The single-fr(oss) control opens preview, and issue #14897 identifies first-layout shortcut interpretation.

- Actual Behavior:
  With fr(oss) active in the second group, preview stayed closed and darktable displayed e not assigned. The same keycode opened preview under single fr(oss) and the initial US control.

- Affected Workflow and User Impact:
  Users with multiple keyboard layouts can lose application shortcuts when switching to their active layout.

- Reproducibility:
  Consistently reproducible

### BUG-024: French OK shortcut fails in the Shortcuts Export dialog

- Environment and Preconditions:
  Pinned darktable on Ubuntu/Xorg with actual fr_FR.UTF-8 locale and French labels loaded; a separate English fixed GUI provides the same Shortcuts Export choice dialog control.

- Steps to Reproduce:
  1. Open Shortcuts > Export in the French GUI and press Alt+O in its Annuler/Ok choice dialog.
  2. Click French Ok with the mouse to confirm that dialog can advance; cancel the following file chooser.
  3. Open the same choice dialog in the English GUI, press Alt+O, and cancel its file chooser.

- Expected Behavior:
  Alt+O should activate the French Ok button and advance to file selection, as it does in the matching English dialog.

- Basis for Expected Behavior:
  The French button displays Ok and the matching English dialog responds to Alt+O. PR #1399 concerns the OK mnemonic.

- Actual Behavior:
  French Alt+O left the Annuler/Ok choice dialog open. French mouse Ok and English Alt+O each advanced to a file chooser. Both processes stayed alive; no shortcut file was written.

- Affected Workflow and User Impact:
  In the tested French export dialog, Alt+O does not advance to file selection; clicking Ok is a confirmed workaround.

- Reproducibility:
  Consistently reproducible

### BUG-025: Held shortcut key types into the Bauhaus popup it opens

- Environment and Preconditions:
  Pinned darktable on Ubuntu/Xorg with Exposure visible in Darkroom and an unmodified 8 plus horizontal-motion shortcut mapped to its value/edit popup.

- Steps to Reproduce:
  1. Open the popup with keydown 8, a short starting movement and a 38-pixel horizontal move; release 8 immediately as a control.
  2. Close it, repeat the same opening movement and keep 8 held for 1.3 seconds after the popup appears, then release it.
  3. Compare popup text and Exposure value between the two paths.

- Expected Behavior:
  The shortcut key held during popup opening should not be inserted as repeated popup text.

- Basis for Expected Behavior:
  The immediate-release control opens an empty popup, and PR #14991 describes repeating shortcut characters entering a key-plus-move popup.

- Actual Behavior:
  The immediate-release popup stayed empty at +1.311 EV. With 8 held after the same opening movement, the popup filled with repeated 8 characters that remained after keyup while Exposure still showed +1.311 EV.

- Affected Workflow and User Impact:
  Numeric popup editing can be corrupted by the key used to invoke it, requiring users to clear accidental text before entering a value.

- Reproducibility:
  Consistently reproducible
