# Bug QA Report

## Basic Information

- Software Under Test: Tiled
- Software Version: Tiled 1.12.2, pinned commit d29ff96287aefe024e8ee514fa878ad4dc98a2e8
- Shared Test Environment: Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic x86_64, Xorg; 1920x1080 for most GUI tests and 1024x768 for BUG-008; Qt 5.15.3. The guest system timezone is Asia/Hong_Kong (+08:00); runner commands applied TZ=UTC.

## Bug List

### BUG-001: Lua export flattens nested object references to integers

- Environment and Preconditions:
  Pinned Tiled 1.12.2 command-line Lua exporter with two valid maps: lua_refs.tmx has object A (id 1) referencing B (id 2) in top_ref and a list; lua_refs_class.tmx plus its project defines RefClass and references B in top_ref and class_ref.member_ref.

- Steps to Reproduce:
  1. Run tiled --export-map lua lua_refs.tmx lua_refs.lua with the pinned binary; compare A's list_ref and top_ref in the output.
  2. Run tiled --project lua_refs_class.tiled-project --export-map lua lua_refs_class.tmx lua_refs_class.lua; compare A's class_ref.member_ref and top_ref.
  3. Confirm object B retains id 2 in each output.

- Expected Behavior:
  Nested object references in lists and class members should retain the Lua reference table { id = 2 }, matching top_ref in each same-map control.

- Basis for Expected Behavior:
  Issue #4601 includes the list input and an expected Lua output that distinguishes an object reference from an integer. PR #4640 identifies the same top-level-only conversion path for both list and class members and says nested references should be written as { id = n } at any depth. Each actual export also writes top_ref as { id = 2 }.

- Actual Behavior:
  For lua_refs.tmx, list_ref became { 2 } while top_ref was { id = 2 }. For lua_refs_class.tmx, class_ref.member_ref became bare 2 while top_ref was { id = 2 }; object B remained id 2 in both outputs.

- Affected Workflow and User Impact:
  Lua consumers cannot distinguish the nested object references from ordinary integer values using the exported data shape. The list and class-member examples are two inputs to the same conversion failure, counted once.

- Reproducibility:
  Consistently reproducible

### BUG-002: Scripted map format loses its tileset reference after JavaScript GC

- Environment and Preconditions:
  Pinned Tiled 1.12.2 GUI on Ubuntu 22.04 Xorg, with the Console visible and empty test.gcrepro and test.gcnormal files. The provided Console scripts register equivalent map formats; the target calls gc() inside read() after adding a tileset, while the control omits gc().

- Steps to Reproduce:
  1. Paste and run gc_format_probe.js in the GUI Console.
  2. Let it open test.gcrepro and inspect gc-format-result.txt.
  3. Paste and run gc_normal_probe.js; inspect gc-normal-result.txt as the matched control.

- Expected Behavior:
  After read() returns, the opened map should retain the tileset added by map.addTileset(), regardless of JavaScript GC.

- Basis for Expected Behavior:
  The map-format API adds the tileset before returning; GitHub issue 4646 states that the added tileset should remain valid. The matched no-GC control returns the scripted tileset by name.

- Actual Behavior:
  The target reported asset_present=true and tileset_count=1, but tileset_0_null=true and tileset_0_name=null. The control reported tileset_0_null=false and tileset_0_name=scripted.

- Affected Workflow and User Impact:
  A map format extension cannot reliably access the tileset it added. The reporter describes later crashes, but this test established only the null reference.

- Reproducibility:
  Consistently reproducible

### BUG-003: Resizing an isometric map leaves an image layer 16 pixels too high

- Environment and Preconditions:
  Pinned Tiled 1.12.2 GUI, with the supplied 4×4 isometric TMX (64×32 tiles), a 64×32 image layer at offset (0,0), and the matched orthogonal control TMX.

- Steps to Reproduce:
  1. Open iso_resize.tmx in Tiled.
  2. Click Resize Map in Properties; set Width 5, Height 4, Offset X 1 tile, Offset Y 0; confirm and save.
  3. Inspect the image layer offset in the saved iso_resize.tmx.
  4. Perform the same resize and save on ortho_resize.tmx as a control.

- Expected Behavior:
  The isometric image layer should move to offset (32,16), the inverse shift of the map bounding rectangle; the orthogonal control should move to (64,0).

- Basis for Expected Behavior:
  The post-pin fix commit explicitly corrects image-layer movement to the map bounding-rectangle screen shift. For this exact isometric geometry, the pinned renderer yields old top-left (0,0) and new top-left (-32,-16), hence screen offset (32,16). The matched orthogonal route checks the same GUI action.

- Actual Behavior:
  The pinned GUI saved the isometric image layer at offset (32,0), missing 16 vertical pixels. The orthogonal map saved offset (64,0), as expected.

- Affected Workflow and User Impact:
  Image overlays in isometric maps can become vertically misaligned after map resize and require manual correction.

- Reproducibility:
  Consistently reproducible

### BUG-004: Point object rotation is stored and drawn but hidden in Properties

- Environment and Preconditions:
  Pinned Tiled 1.12.2 GUI with point_rotation.tmx open. The point named Point 45 has rotation=45 in TMX; a rectangle named Rectangle 45 in the same layer is the control.

- Steps to Reproduce:
  1. Open point_rotation.tmx in Tiled.
  2. Select Point 45 and inspect the Properties panel.
  3. Select Rectangle 45 and inspect its Rotation field.
  4. Inspect the point rotation in the supplied TMX file.

- Expected Behavior:
  A stored rotation that affects the point should be visible and editable when the point is selected, or the editor should prevent an inaccessible rotation state.

- Basis for Expected Behavior:
  The point has rotation="45" in a valid TMX file and appears rotated on the map. Issue #4649 describes point rotation remaining exportable and possible through a group rotation. The rectangle control exposes its stored rotation in the same Properties panel.

- Actual Behavior:
  Selecting Point 45 showed its Position but no Rotation field. Selecting Rectangle 45 showed Rotation 45.0°. The point remained visibly rotated and its input TMX retained rotation="45".

- Affected Workflow and User Impact:
  A point rotation can exist in map data while its value cannot be inspected or changed through the selected point’s Properties panel.

- Reproducibility:
  Consistently reproducible

### BUG-005: Reference arrows remain visible after hiding their source object

- Environment and Preconditions:
  Pinned Tiled 1.12.2 GUI with object_refs_source.tmj, the TMJ map embedded in issue #4451, open at 400% zoom. obj1 has object-reference items pointing to obj2 and obj3.

- Steps to Reproduce:
  1. Open object_refs_source.tmj and select Object Layer 1 and obj1.
  2. Observe the reference arrows while obj1 and its layer are visible.
  3. Clear the Visible checkbox for obj1, leave Object Layer 1 visible, and save the map.
  4. Hide Object Layer 1 with its eye icon and save again as a matched control.

- Expected Behavior:
  When obj1 is hidden, its reference arrows should also be hidden. The layer visibility control demonstrates that the arrows can be removed.

- Basis for Expected Behavior:
  The Visible checkbox is the editor control for suppressing an object. Issue #4451 states the expected visibility behavior; the same GUI hides the arrows when the whole source layer is hidden.

- Actual Behavior:
  The saved object-hidden map has obj1 visible=false and its layer visible=true, yet the dashed arrows to obj2 and obj3 remain on screen. The saved layer-hidden control has Object Layer 1 visible=false and the arrows disappear.

- Affected Workflow and User Impact:
  Reference lines from hidden objects still clutter the map view and can mislead users who hide objects to inspect other content.

- Reproducibility:
  Consistently reproducible

### BUG-006: Template-inherited object class is empty in the scripting className property

- Environment and Preconditions:
  Pinned Tiled 1.12.2 desktop GUI with class_template_map.tmx and class_template.tx. The template defines EnemyClass; the map has a template instance and a direct EnemyClass object.

- Steps to Reproduce:
  1. Open class_template_map.tmx in Tiled.
  2. Run class_template_probe.js in the built-in Console, reading className and resolvedClassName() for the first object and className for the second object.
  3. Inspect class-template-result.txt from the Console run.

- Expected Behavior:
  The template instance's className should expose its inherited EnemyClass, as the direct object's className does.

- Basis for Expected Behavior:
  Issue #4528 gives this API expectation. The template's class and the pinned API's resolvedClassName() both establish EnemyClass as the effective class.

- Actual Behavior:
  The template instance produced className= (empty) while resolvedClassName=EnemyClass. The direct object produced directClassName=EnemyClass.

- Affected Workflow and User Impact:
  A script that groups or filters map objects by className can silently skip instances created from templates.

- Reproducibility:
  Consistently reproducible

### BUG-007: Orthogonal-map status bar rounds fractional pixel coordinates upward

- Environment and Preconditions:
  Pinned Tiled 1.12.2 GUI on Ubuntu 22.04 Xorg, an orthogonal 32-pixel-tile map open at 400% zoom, status bar and map grid visible.

- Steps to Reproduce:
  1. Locate the vertical map grid line for map X=224; in this layout it lies at screen x=636.
  2. Move the pointer at a fixed map Y from screen x=636 to x=639, three screen pixels to the right of that line at 400% zoom.
  3. Compare the status-bar map-pixel X at the integer boundary and the fractional position.

- Expected Behavior:
  The fractional map position X=224.75 should be displayed as floor(224.75)=224; the exact grid boundary X=224 should also display 224.

- Basis for Expected Behavior:
  Issue #3833's saved title explicitly contrasts rounded and floored orthogonal-map status coordinates. The visible 32-pixel grid line and 400% zoom establish the tested fractional position; the boundary is the same-session control.

- Actual Behavior:
  At screen x=636 the status bar displayed map X=224. At x=639, corresponding to X=224.75, it displayed X=225.

- Affected Workflow and User Impact:
  Users reading precise map-pixel coordinates can be shown the next pixel before the pointer crosses its boundary.

- Reproducibility:
  Consistently reproducible

### BUG-008: Tilesets overflow menu extends beyond the screen with many tilesets

- Environment and Preconditions:
  Pinned Tiled 1.12.2 GUI on Ubuntu 22.04 Xorg at 1024x768, with a disposable map containing 96 embedded, individually named tilesets.

- Steps to Reproduce:
  1. Open many-tilesets.tmx and confirm Tileset-001 appears in the Tilesets dock.
  2. Open the dock's overflow menu and try to reach Tileset-096 with ordinary pointer movement and mouse-wheel scrolling.
  3. Use the dock's right-arrow navigation to confirm Tileset-096 exists and can be selected outside the menu.

- Expected Behavior:
  The overflow menu should keep every loaded tileset reachable by ordinary pointer navigation or scrolling within the 1024x768 screen.

- Basis for Expected Behavior:
  Issue #4558 reports an off-screen Tilesets selector. The same-session dock navigation reaches Tileset-096, while Tileset-001 remains visible in the menu, establishing both the target resource and a normal menu control.

- Actual Behavior:
  The overflow menu formed wide columns beyond the right screen edge and displayed entries only through Tileset-066 in the visible area. Mouse-wheel scrolling over it did not expose 096. The dock's right-arrow navigation selected 096, confirming it was loaded.

- Affected Workflow and User Impact:
  A map with many tilesets cannot use the menu to select tilesets positioned beyond the visible desktop area; users must navigate through the dock one item at a time.

- Reproducibility:
  Consistently reproducible

### BUG-009: World Tool outline stays at the old map boundary after resize Undo and Redo

- Environment and Preconditions:
  Pinned Tiled 1.12.2 GUI on Ubuntu 22.04 Xorg at 1920x1080, with world_valid.world loaded and its 10-row hexagonal world_hex_valid.tmx map open. Select the World Tool and target the map so its resize outline is visible.

- Steps to Reproduce:
  1. With the World Tool outlining the 10-row map, choose Map > Resize Map and set Height to 13. Confirm the map and outline both reach the 13-row boundary.
  2. Select the ordinary map tool to expose the map document's Undo Resize Map command, confirm it in Edit, and press Ctrl+Z. Reselect the World Tool using the toolbar without moving the pointer over the map; compare the map boundary and its outline.
  3. Move the pointer into the map as a refresh control. Select the ordinary map tool, press Ctrl+Shift+Z to redo the resize, then reselect the World Tool without canvas pointer movement. Compare boundary and outline again, then move the pointer into the map.

- Expected Behavior:
  After undoing the resize to 10 rows and redoing it to 13, the World Tool outline and resize handles should match the map's current boundary as soon as the tool is visible, without an extra canvas mouse event.

- Basis for Expected Behavior:
  The map's Properties height and rendered boundary establish its actual size. The pinned MapDocument::resizeMap pushes a Resize Map command to the map document undo stack. Post-pin commit 8ee4d2dd explicitly adds a mapResized connection to keep the World Tool selection rectangle current after undo and redo.

- Actual Behavior:
  The first resize set Height to 13 and the outline matched. Undo Resize Map returned Height to 10 and the rendered map ended near screen y=558, but on reselecting World Tool its outline and bottom handles still ended near y=630, the 13-row boundary. Moving the pointer into the map aligned them at y=558. Redo returned Height to 13 and the rendered map ended near y=630, but the reselected outline still ended near y=558 until the same pointer-move control refreshed it.

- Affected Workflow and User Impact:
  After an undo or redo, World Tool resize handles can mark the previous map boundary, so a user may target the wrong edge until the pointer moves over the map.

- Reproducibility:
  Consistently reproducible
