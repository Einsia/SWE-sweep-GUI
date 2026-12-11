# Bug QA Report

## Basic Information

- Software Under Test: MeshLab
- Software Version: MeshLab 2025.07, pinned commit af818f4ac74401eea19f1af7b8ad3ef315311033
- Shared Test Environment: Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic, x86_64, GNOME/Xorg at 1920 x 1080; actual MeshLab installed build. Qt 5.15.3.

## Bug List

### BUG-001: Freezing an X-axis reflection writes nonfinite point-cloud normals

- Environment and Preconditions: Verification method: execution in the test virtual machine. cloud.ply contains three points with explicit finite vertex normals (1,0,0). The cloud was imported into a fresh MeshLab project, and the GUI Matrix: Set/Copy Transformation dialog was open for its layer.

- Steps to Reproduce:
  1. In the Matrix: Set/Copy Transformation dialog, change the X diagonal of the identity 4 x 4 matrix from 1 to -1, leave Freeze Matrix checked, and click Apply.
  2. Use File > Export Mesh As to save an ASCII PLY with vertex Normal enabled.
  3. Inspect the exported vertex coordinates and normal triplets.

- Expected Behavior: The reflected cloud retains finite vertex normals transformed from (1,0,0) to (-1,0,0).

- Basis for Expected Behavior: A reflection that is frozen into vertex coordinates should also transform the accompanying direction vectors. The input's three normal triplets are finite, and the identity-freeze GUI control retains them.

- Actual Behavior: The exported PLY contains a vertex at (-1,0,0), confirming that the reflection reached the geometry, but all three exported normal triplets are '-nan -nan -nan'. A fresh-project identity freeze exported through the same GUI PLY path retained (1,0,0) for all three normals.

- Affected Workflow and User Impact: The saved reflected point cloud has unusable nonfinite normal attributes for downstream normal-dependent shading or processing. The observation concerns the exported PLY after this GUI freeze workflow.

- Reproducibility: Consistently reproducible

### BUG-002: Importing a PLY with a ushort face-list count rejects a valid triangle

- Environment and Preconditions: Verification method: execution in the test virtual machine. The actual MeshLab desktop was running. ply-uchar.ply and ply-ushort.ply each contain the same three vertices and one face (indices 0, 1, 2). The sole header difference is property list uchar int vertex_indices versus property list ushort int vertex_indices.

- Steps to Reproduce:
  1. Use Ctrl+I to import ply-uchar.ply and check its layer counts.
  2. Use Ctrl+I to import ply-ushort.ply in the same GUI session and inspect the resulting dialog and layer list.

- Expected Behavior: Both PLY files load the same three-vertex, one-face triangle.

- Basis for Expected Behavior: The PLY File Format specification (Paul Bourke, Data Formats: PLY) lists ushort as a numerical scalar type and defines list properties as property list <numerical-type> <numerical-type> <property-name>. The target count is 3 and all indices are within the declared 0–2 range; only the count type differs from the imported control.

- Actual Behavior: The uchar control loaded with 3 vertices and 1 face. The ushort target produced a Meshlab Opening Error dialog with “Bad vertex index in face” and no target layer was added. MeshLab remained running.

- Affected Workflow and User Impact: This tested PLY mesh cannot be imported until its valid ushort count representation is rewritten, interrupting inspection and editing of that file.

- Reproducibility: Consistently reproducible

### BUG-003: ASCII PLY export rounds float coordinates enough to change their values

- Environment and Preconditions: Verification method: execution in the test virtual machine. The fixed MeshLab desktop imported precision-input.ply, a three-vertex PLY whose first coordinate is (149.0166626, -97.2583542, 51.6963959). The same layer was used for both exports.

- Steps to Reproduce:
  1. Import precision-input.ply with Ctrl+I.
  2. Select File > Export Mesh As (Ctrl+Shift+E), choose precision-export.ply, uncheck Binary encoding, and save.
  3. Export the same layer again as precision-binary.ply with Binary encoding checked.
  4. Compare the first vertex in the ASCII output with the float32 values in the binary output.

- Expected Behavior: The ASCII coordinates retain enough significant digits to recover the same stored float32 positions.

- Basis for Expected Behavior: A PLY export of an unchanged float-coordinate mesh should preserve its stored geometry on a round trip. The same GUI binary export provides a control for the imported values; no filter or transform was applied.

- Actual Behavior: The ASCII PLY writes the first vertex as 149.0167 -97.25835 51.6964. The binary PLY from the same layer retains 149.01666259765625, -97.25835418701172, 51.69639587402344. The ASCII differences are approximately +0.00003740, +0.00000419, and +0.00000413.

- Affected Workflow and User Impact: Saving this point cloud as ASCII PLY changes its coordinates. Reusing the file for precise alignment or measurement can therefore introduce error.

- Reproducibility: Consistently reproducible

### BUG-004: OBJ import loses a texture when its map_Kd filename contains a space

- Environment and Preconditions: Verification method: execution in the test virtual machine. The real MeshLab desktop was running. tex-space.obj is a UV-mapped triangle that references plain-texture.mtl; its map_Kd line names an existing local 16 x 16 red PNG, test texture.png. control.obj uses an otherwise identical red PNG named plain.png through plain.mtl.

- Steps to Reproduce:
  1. Import control.obj using Ctrl+I, hide any other layers, and verify the red texture.
  2. Import tex-space.obj using Ctrl+I and acknowledge the opening warning.
  3. Hide the other layers and inspect tex-space.obj with Texture Coord On.

- Expected Behavior: The map_Kd reference resolves to the existing file with a spaced basename and displays its red pixels, as the no-space control does.

- Basis for Expected Behavior: The MTL map_Kd line names a real image beside the MTL file; changing only the image basename to a no-space name loads the same image content. The importer accepts the referenced OBJ and UV coordinates.

- Actual Behavior: The target import showed a Meshlab Opening Warning saying textures had not been loaded. With the other layers hidden, the target triangle displayed a gray-and-white checkerboard. The matched no-space control displayed the red texture.

- Affected Workflow and User Impact: An OBJ that uses a spaced map_Kd texture filename loses its intended appearance during inspection; this check establishes the import/render failure for the tested PNG reference.

- Reproducibility: Consistently reproducible

### BUG-005: Rapid double-click on a layer eye also expands its information panel

- Environment and Preconditions: Verification method: execution in the test virtual machine. The actual MeshLab desktop was open with a PNG-textured OBJ triangle in one visible layer. In the Project dock, the layer's information section was collapsed, its disclosure arrow pointed right, and its eye indicated visible. The eye and arrow were distinct controls in the same row.

- Steps to Reproduce:
  1. Click the layer eye once and observe the visibility and information state.
  2. At the same eye position, quickly double-click with about 120 ms between clicks.
  3. Observe the information section and eye; click the separate disclosure arrow once to compare its action.

- Expected Behavior: Eye clicks change the layer's visibility only. Expansion of layer information changes only when the separate disclosure arrow is clicked.

- Basis for Expected Behavior: The Project dock presents separate eye and disclosure-arrow controls. A single eye click hid the layer without expanding its information, while the arrow control later collapsed the information without hiding the layer.

- Actual Behavior: The initial eye click hid the layer and left information collapsed. After the rapid double-click on the eye, the layer was visible again but its information expanded to show file, vertex, face and texture details. A click on the arrow collapsed those details while preserving visibility.

- Affected Workflow and User Impact: Quickly toggling visibility also changes the Project dock layout, forcing the user to restore the information state while managing layers. The observation concerns this specific rapid-click sequence.

- Reproducibility: Consistently reproducible

### BUG-006: Split in Connected Components loses a source texture on both output layers

- Environment and Preconditions: Verification method: execution in the test virtual machine. In the actual pinned MeshLab 2025.07 desktop, texture-components.obj contains two disconnected UV-mapped triangles and references texture-components.mtl. That material has map_Kd plain.png, a red PNG in the same directory. The imported source layer displays both triangles in red with Texture Coord On.

- Steps to Reproduce:
  1. Open texture-components.obj and confirm that both source triangles are red.
  2. Select Filters > Mesh Layer > Split in Connected Components, keep Delete source mesh unchecked, and click Apply.
  3. Hide the source layer and CC 0 to inspect CC 1 alone; then hide CC 1 and show CC 0 alone.

- Expected Behavior: Each output component keeps the source texture association and displays its triangle in red.

- Basis for Expected Behavior: The filter dialog says it splits the current layer into one layer per connected component. Splitting geometry should retain the source UV/material appearance on each result; the original layer is the direct appearance control.

- Actual Behavior: MeshLab reported two connected components and created CC 0 and CC 1, each with three vertices and one face. Both isolated output triangles displayed the gray checkerboard missing-texture pattern instead of red, even though the original triangles had been red and Texture Coord was still On.

- Affected Workflow and User Impact: Separating a textured model into components removes their visible texture in the new layers, requiring manual material repair before visual inspection or further editing.

- Reproducibility: Consistently reproducible

### BUG-007: Selecting the installed slicing-plane shader fails to compile

- Environment and Preconditions: Verification method: execution in the test virtual machine. A generated Box/Cube mesh is visible in the pinned MeshLab 2025.07 Xorg desktop. The installed Render > Shaders menu lists slicingplane.gdp and phong.gdp. The tested desktop uses the recorded Mesa/OpenGL stack.

- Steps to Reproduce:
  1. Open Render > Shaders and choose slicingplane.gdp.
  2. Read the resulting dialog and shaders.log in the MeshLab working directory.
  3. Dismiss the error, then choose phong.gdp from the same menu as a control.

- Expected Behavior: The listed slicing-plane shader compiles and applies its rendering effect to the visible mesh.

- Basis for Expected Behavior: MeshLab exposes slicingplane.gdp as an installed selectable shader in Render > Shaders. A successful selectable shader should compile in the active OpenGL context and affect rendering; the same menu's phong.gdp control loads without error.

- Actual Behavior: Immediately after selecting slicingplane.gdp, MeshLab displayed 'An error occurred during shader's compiling.' The generated shaders.log contains GLSL errors including 'if-statement condition must be scalar boolean' and 'assignment to read-only variable Cs'. The mesh stayed visible without a slice-plane effect. Selecting phong.gdp afterward did not open an error dialog.

- Affected Workflow and User Impact: The user cannot inspect a mesh with the installed slicing-plane shader on this desktop. The application remained running, so this is a shader-mode failure rather than a crash.

- Reproducibility: Consistently reproducible

### BUG-008: Narrow text-entered Quality Mapper range turns zero-distance mesh regions red

- Environment and Preconditions: Verification method: execution in the test virtual machine. MeshLab 2025.07 at pinned commit af818f4ac74401eea19f1af7b8ad3ef315311033 on Ubuntu 22.04.3/Xorg. Import the two original issue #1040 attachments, renamed low_poly_edited.ply (261 vertices) and low_poly_reference.ply (145 vertices). Keep the edited layer active and hide the reference layer only for viewing.

- Steps to Reproduce:
  1. Run Filters > Sampling > Distance from Reference Mesh on low_poly_edited.ply with low_poly_reference.ply selected as the reference and Compute Signed Distance enabled.
  2. Open Quality Mapper on the edited layer and select the Red-White-Blue Scale preset.
  3. Enter minimum -0.01000, midpoint 0.00000 and maximum 0.01000 in the Equalizer text boxes, commit each field and click Apply.
  4. Without changing the mesh or distance result, enter -0.10000, 0.00000 and 0.10000 and click Apply as a control.

- Expected Behavior: A centered red-white-blue mapping shows the near-zero body of the edited mesh approximately white and the positive-distance raised line blue at the requested narrow range.

- Basis for Expected Behavior: The complete #1040 issue describes using a common colormap across meshes, explicitly requests -0.01/0/0.01, identifies the near-zero body as white and the raised line as blue, and provides the same two input meshes. A wider -0.1/0/0.1 interval is the reporter's working comparison.

- Actual Behavior: The distance filter completed on 261 edited vertices. At -0.01/0/0.01 the Equalizer showed midpoint 0.00000/50%, but its Gamma Correction curve bowed sharply and the near-zero body became pink/red while the edge was blue. The same image pixel (600,620) was RGB (246,149,149). With only the range changed to -0.1/0/0.1, the Gamma Correction line became straight and the same pixel was near white, RGB (246,241,241). Guest and local hashes of both screenshots and the filter log match.

- Affected Workflow and User Impact: A user comparing signed-distance maps cannot trust the chosen narrow common color scale: near-zero regions become red, making the apparent deviation and cross-model comparison misleading.

- Reproducibility: Consistently reproducible

### BUG-009: Self-intersection selection marks two faces in a non-intersecting five-face OBJ

- Environment and Preconditions: Verification method: execution in the test virtual machine. MeshLab 2025.07 at pinned commit af818f4ac74401eea19f1af7b8ad3ef315311033 on Ubuntu 22.04.3/Xorg. Use issue50-exact.obj, copied vertex-for-vertex and face-for-face from the complete 2023 comment on issue #50. Its seven vertices form five coplanar triangles with no pair of overlapping interiors; an exact-rational separating-axis check is included.

- Steps to Reproduce:
  1. Open issue50-exact.obj in a fresh MeshLab project; confirm the status line shows seven vertices and five faces.
  2. Use the filter search to run Select Self Intersecting Faces.
  3. Read the selected-face count. Repeat in a fresh GUI process; then run the same filter on issue50-separated-control.obj and issue50-intersecting-control.obj.

- Expected Behavior: The exact source mesh has zero self-intersecting faces, so the filter selects none. The truly crossing control should select both faces.

- Basis for Expected Behavior: The complete source discussion describes this exact OBJ as a non-intersecting case that the filter misclassifies. Independently, all vertices lie on a common plane and exact-rational separating axes show no face-pair interior overlap; the outer pair is strictly disjoint. Shared edges between neighboring faces are ordinary mesh topology, not self-intersections.

- Actual Behavior: The filter finished and selected 2 of 5 faces in each of two fresh MeshLab processes. On the same pinned build, the widely separated two-face control selected 0 of 2, and the genuinely crossing two-face control selected 2 of 2. The source case is therefore a false positive for this input.

- Affected Workflow and User Impact: Selecting good faces as self-intersecting can cause users to delete or repair valid geometry when cleaning a mesh. The report establishes the wrong selection, not a subsequent deletion.

- Reproducibility: Consistently reproducible

### BUG-010: A valid PLY file with a 520-character comment line is rejected as a header syntax error

- Environment and Preconditions: Verification method: execution in the test virtual machine. MeshLab 2025.07 at pinned commit af818f4ac74401eea19f1af7b8ad3ef315311033 on Ubuntu 22.04.3/Xorg. Use the included ASCII PLY fixtures: each declares three vertices and one triangular face with identical geometry. Their only relevant difference is the length and segmentation of valid header comment lines.

- Steps to Reproduce:
  1. Import g0672-short.ply and g0672-line500.ply, checking that each adds a three-vertex, one-face layer.
  2. Import g0672-line520.ply through the same GUI and inspect the modal and layer list.
  3. Import g0672-split.ply, whose total header is over 1 KiB but whose comment lines are short.
  4. Open g0672-line520.ply as the startup file in another fresh MeshLab process.

- Expected Behavior: All files import. PLY comment lines are metadata and do not change the declared mesh or face indices.

- Basis for Expected Behavior: The files use the same ASCII PLY grammar and identical mesh data; a comment line has no geometry semantics. The related #463 discussion suspected a header-length issue, but its Rhino attachments were judged nonconforming. This report uses independently constructed valid files and does not rely on those attachments.

- Actual Behavior: The short, 500-character line, and >1 KiB split-header files loaded. The 520-character single-comment file produced a Meshlab Opening Error with 'Syntax error on header' and no new layer. Opening it in a second fresh MeshLab process produced the same error; an 850-character single-comment variant also failed. Thus the tested failure follows comment-line length, not total header length.

- Affected Workflow and User Impact: MeshLab cannot inspect or edit otherwise valid PLY meshes whose exporter includes a long metadata comment on one line. Users must rewrite the header before import.

- Reproducibility: Consistently reproducible

### BUG-011: Importing a two-material OBJ renders both regions with the first texture

- Environment and Preconditions: Verification method: execution in the test virtual machine. The pinned MeshLab 2025.07 GUI used two-material-control.obj with two separate UV-mapped triangles. Its MTL assigns plain.png (red) to the first face and blue.png (blue) to the second through separate usemtl declarations. Both image files are local; importing flatten-blue.obj alone renders its triangle blue.

- Steps to Reproduce:
  1. In a fresh MeshLab project, import two-material-control.obj with its MTL and both PNG files in the same directory.
  2. Turn Texture Coord On and inspect the two separated triangles.
  3. Import flatten-blue.obj in the same desktop session, hide the two-material layer, and inspect the isolated blue material control.

- Expected Behavior: The first triangle appears red and the second appears blue according to their separate usemtl and map_Kd entries.

- Basis for Expected Behavior: The OBJ assigns different named materials to its two faces, each MTL entry points to a present solid-color PNG, and the second PNG renders blue when imported as a single-material OBJ in the same pinned GUI session.

- Actual Behavior: The direct two-material import shows both triangles red with Texture Coord On. The isolated flatten-blue.obj control renders blue, so the blue PNG is readable in this desktop. A separately observed Flatten Visible Layers result also showed two red regions, but this report does not attribute the defect to that filter.

- Affected Workflow and User Impact: A model with multiple OBJ materials displays the second region with the wrong texture, preventing reliable visual inspection of material boundaries.

- Reproducibility: Consistently reproducible

- Additional Observation:
  In the preserved 2026-11-19 fixed-pin GUI observation, two separate visible triangle layers displayed their red and blue textures correctly. Flatten Visible Layers with Delete Layers unchecked produced a six-vertex/two-face layer whose isolated two regions both rendered red. Its exported OBJ/MTL retained both image names, and reimport showed the same red/red appearance. A directly imported two-material OBJ also rendered both regions red, so this supplements the same multi-material appearance finding and does not establish a separate flatten-filter defect. This is one shared observation.

### BUG-012: Loading a binary PLY with long per-vertex index lists aborts MeshLab

- Environment and Preconditions: Verification method: supported_interface. The original issue #1624 binary PLY has 133278 vertices with x/y/z, RGB and a uint8-counted uint32 view_indices list per vertex. A retained parser walk reached exact EOF and saw list lengths 2-237. The control preserves all coordinates and colors but removes only the list property. Both files' host/guest hashes match. A fixed-pin MeshLab process was launched on the prior Ubuntu/Xorg guest under qa with DISPLAY=:0 and the installed application library path.

- Steps to Reproduce:
  1. Launch the pinned MeshLab GUI executable with the original pointcloud.ply as its startup file and inspect the process and its captured output.
  2. Launch the same executable with pointcloud-no-list.ply in the same guest session as an attribute-only control.
  3. Compare process survival and file-open log messages for the target and control.

- Expected Behavior: The structurally valid PLY loads, or MeshLab reports a recoverable unsupported-property error without terminating the application.

- Basis for Expected Behavior: The per-vertex list count and index values are encoded with declared PLY types and the parsed file ends at the exact declared-record boundary. A foreign attribute should not abort the GUI; the matched no-list control establishes that coordinates, colors and file size alone do not prevent import.

- Actual Behavior: The target process (PID 198769) was gone at the check, and the retained guest log output says '*** buffer overflow detected ***: terminated'. The no-list control (PID 198943) remained alive and logged 'Opened mesh' and 'All files opened in 225 msec'.

- Affected Workflow and User Impact: Opening this MVS point cloud terminates the editing session instead of showing a mesh or recoverable error. The evidence establishes the startup-file import path, not every PLY import route.

- Reproducibility: Consistently reproducible

### BUG-013: Point-based gluing misaligns a layer with an existing transform

- Environment and Preconditions: Verification method: execution in the test virtual machine. Two projects contain the same asymmetric four-point base and translated clone. The target clone has a nonidentity layer matrix; the control clone has identity. Matching colored vertices identify four point pairs.

- Steps to Reproduce:
  1. Open the nonidentity project, glue the base layer, and mark the same four colored point pairs in Align > Point Based Gluing.
  2. Complete alignment and save the project; repeat those actions in the identity control.
  3. Compare the saved layer matrices and transformed vertices with the base.

- Expected Behavior: The matched four points coincide with the base after either alignment.

- Basis for Expected Behavior: Both inputs have the same point geometry and corresponding world-space picks; only the preexisting layer matrix differs. The identity control aligns all four points.

- Actual Behavior: The identity control places all four points on the base with maximum residual below 0.0001. The nonidentity target saves translation (-9.97708,-5.04854,1.98008), leaving maximum residual 20.3889; its first point lands near (-19.9888,-0.0810,4.0023).

- Affected Workflow and User Impact: Point-based registration of an already transformed layer produces a visibly misplaced result despite matching picks.

- Reproducibility: Consistently reproducible

### BUG-014: Face sampling ignores the requested sample count

- Environment and Preconditions: Verification method: execution in the test virtual machine. A four-face OFF mesh is loaded in the fixed MeshLab desktop. Mesh Element Sampling is set to Face mode.

- Steps to Reproduce:
  1. Run Mesh Element Sampling in Face mode with a requested count of 2.
  2. Run the same filter on the unchanged mesh with a requested count of 3.
  3. Inspect the generated layer counts and filter log.

- Expected Behavior: The output count follows the requested 2 and 3 samples, subject to the filter's documented count semantics.

- Basis for Expected Behavior: The filter exposes a numerical sample count; distinct valid requested counts below the four available faces should change the number of generated samples.

- Actual Behavior: Both GUI runs create four points, one per source face, despite requests of 2 and 3. The filter log confirms both applications.

- Affected Workflow and User Impact: Face sampling cannot produce the requested density on this mesh, making the count control ineffective in this workflow.

- Reproducibility: Consistently reproducible

### BUG-015: Wireframe-only view omits edges of an imported polygonal OBJ

- Environment and Preconditions: Verification method: execution in the test virtual machine. The original 50-index concave OBJ loads as 50 vertices and 23 faces. A control triangulates the same vertex positions and projected area into 23 triangles. Both layers can be rotated to a visible solid view.

- Steps to Reproduce:
  1. Import and rotate the original OBJ until its solid surface is visible with double-sided rendering.
  2. Enable wireframe and disable solid rendering.
  3. Repeat the view-mode change on the equal-area triangulated control.

- Expected Behavior: Wireframe-only rendering shows the imported polygon's edges after its solid rendering is visible.

- Basis for Expected Behavior: The original layer loads nonzero faces and displays in solid mode; the same geometry's triangulated control exposes visible wireframe edges under the same view mode.

- Actual Behavior: At a rotated view, the original's solid polygon is visible, but wireframe-only leaves no visible mesh edges. The triangulated control shows both solid geometry and edges when switched to wireframe-only.

- Affected Workflow and User Impact: Users cannot inspect this polygonal OBJ's topology in wireframe-only view, despite a loaded visible surface.

- Reproducibility: Consistently reproducible

### BUG-016: Deleting a selected vertex leaves malformed explicit edges

- Environment and Preconditions: Verification method: execution in the test virtual machine. The three-vertex, three-edge PLY imports with all edges visible. Vertex selection isolates the vertex at (2,2,0).

- Steps to Reproduce:
  1. Import edge-triangle.ply and export an untouched OBJ control.
  2. Select the vertex at (2,2,0), run Delete Selected Vertices, and export the remaining layer as OBJ.
  3. Compare the OBJ line records.

- Expected Behavior: Removing one endpoint deletes its incident edges and retains only the edge between the two surviving vertices.

- Basis for Expected Behavior: An edge must reference existing distinct endpoints. The selected-vertex status is V:1, and the untouched OBJ contains the three original lines.

- Actual Behavior: MeshLab reports one vertex deleted and leaves two vertices, but the exported OBJ has self-loop 'l 1 1' and two duplicate 'l 1 2' lines instead of the single surviving edge.

- Affected Workflow and User Impact: Editing an edge mesh can leave invalid or duplicate topology in exported geometry.

- Reproducibility: Consistently reproducible

### BUG-017: Saving an edge-only PLY silently drops its edges

- Environment and Preconditions: Verification method: execution in the test virtual machine. A PLY with three vertices and three explicit edge records imports and displays its triangle lines.

- Steps to Reproduce:
  1. Import edge-triangle.ply in the fixed desktop and confirm its three visible lines.
  2. Use the normal Save As PLY dialog without editing the layer.
  3. Inspect the saved PLY and reimport it.

- Expected Behavior: A no-edit PLY save preserves the explicit edges of the imported mesh.

- Basis for Expected Behavior: The input's edge records are valid and visible before export. Saving the same format should retain the represented geometry.

- Actual Behavior: The saved PLY has three vertices but no edge element; reimport displays three isolated points and none of the original line segments.

- Affected Workflow and User Impact: A normal save irreversibly removes line geometry from this edge-only mesh.

- Reproducibility: Consistently reproducible

### BUG-018: Canceling a multi-layer translation preview persists a nonactive layer change

- Environment and Preconditions: Verification method: execution in the test virtual machine. Two distinct OBJ triangles are visible; near is active at X 0/2/0 and far is nonactive at X 10/12/10.

- Steps to Reproduce:
  1. Open Transform: Translate, Center, set Origin with X translation 2 and Apply to all visible Layers checked.
  2. Check Preview, uncheck it, then close without Apply; export both layers as OBJ.
  3. In a fresh session, repeat with Apply to all visible Layers unchecked and export the far layer as control.

- Expected Behavior: Unchecking Preview and closing without Apply restores both input layers' coordinates.

- Basis for Expected Behavior: Preview is a reversible inspection state and no Apply action was taken. The one-layer control retains the far coordinates.

- Actual Behavior: After cancellation, the far layer's X values are 12/14/12 rather than 10/12/10, while near remains 0/2/0. With Apply to all visible Layers unchecked, the far control remains 10/12/10.

- Affected Workflow and User Impact: Preview cancellation can silently alter another visible mesh layer and later exports.

- Reproducibility: Consistently reproducible

### BUG-019: OBJ material texture fails to load with a valid map_Kd scale option

- Environment and Preconditions: Verification method: execution in the test virtual machine. Paired UV-mapped OBJ/MTL inputs use the same local blue.png. Their material lines differ only by the valid identity '-s 1 1 1' option before the filename.

- Steps to Reproduce:
  1. Import the plain OBJ/MTL and confirm its blue texture.
  2. Import the paired OBJ/MTL whose map_Kd line includes '-s 1 1 1 blue.png'.
  3. Inspect the rendered triangle and import log.

- Expected Behavior: An identity texture scale preserves the same local image and blue appearance.

- Basis for Expected Behavior: The MTL map_Kd option syntax permits '-s' with three values, and the matched plain input loads the same image, geometry and UVs.

- Actual Behavior: The scaled target renders a checkerboard dummy; the log says 'QFSFileEngine::open: No file name specified' and 'Failed loading ; using a dummy texture'. The plain control renders blue.

- Affected Workflow and User Impact: Standard MTL texture-option input loses its intended appearance at import.

- Reproducibility: Consistently reproducible

### BUG-020: Polygonal OFF export creates holes in a mixed-face OBJ mesh

- Environment and Preconditions: Verification method: execution in the test virtual machine. The original mixed-face mushroom OBJ imports as 224 vertices and 414 triangulated faces. An unrelated absent MTL warning does not prevent geometry loading.

- Steps to Reproduce:
  1. Import the original OBJ and save it as OFF with Polygonal enabled.
  2. Export the same unchanged layer as OFF with Polygonal disabled.
  3. Reimport both files and compare their surfaces; export a small triangle-only control with Polygonal enabled.

- Expected Behavior: Both exports retain the original filled surface when reimported.

- Basis for Expected Behavior: Polygonal export is a representation choice for the same layer. The triangulated export and triangle-only control establish valid reimport paths.

- Actual Behavior: Polygonal output has 224 vertices and 220 polygons; reimport reconstructs 414 triangles but displays holes at the top. The 414-triangle output from the same layer reimports without those holes, and the triangle-only Polygonal control is valid.

- Affected Workflow and User Impact: Saving a mixed-face model through Polygonal OFF can remove visible surface coverage on round trip.

- Reproducibility: Consistently reproducible

### BUG-021: 3DS export omits the material definition of a textured DAE

- Environment and Preconditions: Verification method: execution in the test virtual machine. The original cours.dae and its referenced JPEG import with a visibly correct texture in the pinned GUI.

- Steps to Reproduce:
  1. Import the DAE and verify the texture appears.
  2. Export the layer through the normal 3DS dialog and inspect the saved chunk structure.
  3. Reimport that exact 3DS in the same build.

- Expected Behavior: A textured 3DS export includes a material definition and image reference sufficient to retain appearance.

- Basis for Expected Behavior: The source texture loads before export; a 3DS face-material reference requires a corresponding material definition to identify its appearance.

- Actual Behavior: The 898-byte 3DS has one object and 14 faces referencing 'Material - 0', but no AFFF material-definition or A300 texture-name chunk. Reimport loads white geometry without the image.

- Affected Workflow and User Impact: The DAE-to-3DS workflow loses the image material even though the input texture is healthy.

- Reproducibility: Consistently reproducible

### BUG-022: Closing a vertex-color preview persists the previewed colors

- Environment and Preconditions: Verification method: execution in the test virtual machine. The original five-point PLY imports with green RGB on every vertex. Per Vertex Color Function accepts the three custom color_x/y/z expressions.

- Steps to Reproduce:
  1. Open Per Vertex Color Function and enter r=color_x*255, g=color_y*255, b=color_z*255.
  2. Check Preview, then close without Apply and export the point cloud as PLY.
  3. Compare with an untouched import and with an explicit Apply in a fresh session.

- Expected Behavior: Closing without Apply restores the original green vertex colors.

- Basis for Expected Behavior: Preview is a temporary dialog action. The untouched import establishes green RGB; explicit Apply is the committed-operation control.

- Actual Behavior: Preview visibly turns the points black. Closing without Apply leaves all five exported RGB values (0,0,0), the same values produced by a separate explicit Apply, instead of the original green values.

- Affected Workflow and User Impact: Inspecting a color expression can permanently overwrite mesh colors when the user cancels; the reason the expression produces black is not isolated here.

- Reproducibility: Consistently reproducible

### BUG-023: Signed-distance log reports a minimum inconsistent with saved qualities

- Environment and Preconditions: Verification method: execution in the test virtual machine. A reference plane and crossing target OBJ are loaded. Signed Distance from Reference Mesh writes per-vertex quality values on the target.

- Steps to Reproduce:
  1. Run the filter with Compute Signed Distance enabled and inspect its log.
  2. Export the target as ASCII PLY with quality enabled and open Show Vertex Quality Histogram.
  3. Repeat with signed distance disabled as a comparison.

- Expected Behavior: The reported minimum and maximum describe the qualities produced by that filter run.

- Basis for Expected Behavior: The log, saved quality values and histogram refer to the same completed operation and should agree on extrema.

- Actual Behavior: The signed run logs min 2, max 2, mean 0.333333, but exported qualities are -1, 0, 2 and the histogram shows MinV -1, MaxV 2. The unsigned comparison logs min 2, max 2, mean 1 and exports 1, 0, 2. The observed defect is confined to logged extrema.

- Affected Workflow and User Impact: The filter's log misstates the signed result range, misleading users who inspect quality extrema.

- Reproducibility: Consistently reproducible

### BUG-024: Flattening glTF layers with the same texture basename merges their appearances

- Environment and Preconditions: Verification method: execution in the test virtual machine. Two original Duck glTF files separately import as 2,399 vertices and 4,212 faces; one appears yellow and the other blue. Both name their distinct images DuckCM.png.

- Steps to Reproduce:
  1. Import the two original glTF layers and run Flatten Visible Layers.
  2. Inspect both ducks and export the flattened layer as OBJ with texture coordinates.
  3. Repeat with the second image and glTF URI renamed to DuckCM-control.png, leaving geometry unchanged.

- Expected Behavior: Flattening preserves the two different textures and materials even when source image basenames coincide.

- Basis for Expected Behavior: Each source layer renders correctly before flattening. Renaming only one image basename yields the intended yellow and blue output under the same filter.

- Actual Behavior: The original pair flattens to 4,216 vertices and 8,424 faces, but both ducks appear yellow and the OBJ export lists only DuckCM.png. The renamed-image control keeps yellow and blue ducks and both texture names.

- Affected Workflow and User Impact: Merging separately textured glTF layers can replace one model's appearance when image basenames collide.

- Reproducibility: Consistently reproducible

### BUG-025: WRL indexed vertex colors are omitted on import

- Environment and Preconditions: Verification method: execution in the test virtual machine. The original IndexedFaceSet WRL uses indexed ColorPerVertex data. A paired same-geometry WRL assigns the equivalent colors directly.

- Steps to Reproduce:
  1. Import the indexed-color WRL, inspect its view, and export ASCII PLY with vertex colors.
  2. Import the direct-color control and perform the same inspection and export.
  3. Compare exported RGB attributes.

- Expected Behavior: The indexed WRL resolves its vertex-color indices to the same red, green, blue and yellow colors as the direct control.

- Basis for Expected Behavior: The geometry is the same in both WRL files and the direct assignment control demonstrates valid color import/export.

- Actual Behavior: Both files import as eight vertices and four faces. The indexed target renders two gray squares and its PLY has no RGB properties; the direct control renders colored squares and preserves eight RGB triplets.

- Affected Workflow and User Impact: Indexed WRL color data disappears during inspection and subsequent export.

- Reproducibility: Consistently reproducible

### BUG-026: glTF UNORM16 vertex attributes import without normalization

- Environment and Preconditions: Verification method: execution in the test virtual machine. Paired glTF 2.0 triangles encode equivalent COLOR_0 and TEXCOORD_0 values as normalized unsigned 16-bit integers or floating-point controls.

- Steps to Reproduce:
  1. Import the paired COLOR_0 glTFs in fresh sessions and export ASCII PLY with vertex colors.
  2. Import the paired TEXCOORD_0 glTFs and export OBJ with texture coordinates.
  3. Compare the target attributes with their float controls.

- Expected Behavior: Normalized unsigned 16-bit attributes convert to their declared 0-to-1 values before color and UV use.

- Basis for Expected Behavior: glTF 2.0 permits normalized UNSIGNED_SHORT COLOR_0 and TEXCOORD_0 attributes; the float controls encode the same effective values.

- Actual Behavior: The float color control exports RGB (127,0,0), (0,127,0), (0,0,127), while all target RGB values are (0,0,0). Float UV exports about (0.5,0.5), (0,1), (1,0); UNORM16 UV exports (32768,-32767), (0,1), (65535,-65534).

- Affected Workflow and User Impact: Valid glTF assets lose vertex colors or acquire unusable texture coordinates after import; the two attributes share the missing-normalization failure and are counted once.

- Reproducibility: Consistently reproducible

### BUG-027: Importing a polygonal OFF ball displays broken slivers instead of its surface

- Environment and Preconditions:
  MeshLab 2025.07 at pin af818f4ac74401eea19f1af7b8ad3ef315311033 on the Ubuntu desktop. The original issue #1664 soccerball_welded.off has 60 vertices and 32 convex polygon faces; its control triangulates those same faces using the same vertex positions. Package inputs are available at /opt/swe-gui/fixtures/meshlab/polygon-off/soccerball_welded.off and /opt/swe-gui/fixtures/meshlab/polygon-off/soccerball_welded-triangles.off with their preserved hashes.

- Steps to Reproduce:

  1. Start a fresh installed MeshLab GUI using /opt/swe-gui/bin/meshlab. Import /opt/swe-gui/fixtures/meshlab/polygon-off/soccerball_welded.off and inspect its solid surface and loaded mesh counts.
  2. In another fresh session with the same displayed rendering settings, import /opt/swe-gui/fixtures/meshlab/polygon-off/soccerball_welded-triangles.off.
  3. Compare the rendered coverage and vertex/face counts. Both installed inputs are read-only; no export or input rewriting is required.

- Expected Behavior:
  Both representations of the same closed ball should display the complete surface.

- Basis for Expected Behavior:
  The files encode the same 60 vertex positions and convex face boundaries; triangle-fan subdivision changes the representation without removing the represented surface. The triangle-only control renders a complete ball under the same visible render settings.

- Actual Behavior:
  The original soccerball_welded.off displayed only thin broken slivers, while the triangulated control displayed the complete ball. Both GUI sessions reported 60 vertices and 116 triangular faces. The original was accepted as a mesh rather than rejected as a missing or unreadable file. The separate synthetic convex-pentagon input rendered correctly.


- Affected Workflow and User Impact:
  The user cannot correctly inspect the surface of this valid polygonal OFF input in the tested import workflow. The observation establishes a visible rendering/loaded-geometry discrepancy, without identifying the responsible internal component.

- Reproducibility:
  Consistently reproducible

### BUG-028: Saving an OBJ after a missing-texture import replaces its original image reference with dummy.png

- Environment and Preconditions:
  MeshLab 2025.07 at the assigned fixed pin in fresh test desktop sessions. Paired one-triangle OBJ/MTL inputs use identical geometry and materials; one references absent missing.png, and the control references the present blue.png. The five packaged input assets are installed under /opt/swe-gui/fixtures/meshlab/texture-inputs/. Keep each OBJ beside its referenced MTL and blue.png. The target missing.png is deliberately absent; it is not a missing packaging dependency. Use separate fresh input and output folders as specified below.

- Steps to Reproduce:

  1. ```text
     Prepare a fresh writable copy of the five installed inputs with these shell commands, in the same shell, and retain the printed working-directory path:
     qa_mesh_texture_dir=$(mktemp -d /tmp/meshlab-texture-reference.XXXXXXXX)
     mkdir -m 0700 "$qa_mesh_texture_dir/input" "$qa_mesh_texture_dir/output"
     cp /opt/swe-gui/fixtures/meshlab/texture-inputs/missing-texture.obj /opt/swe-gui/fixtures/meshlab/texture-inputs/missing-texture.mtl /opt/swe-gui/fixtures/meshlab/texture-inputs/control-texture.obj /opt/swe-gui/fixtures/meshlab/texture-inputs/control-texture.mtl /opt/swe-gui/fixtures/meshlab/texture-inputs/blue.png "$qa_mesh_texture_dir/input/"
     test ! -e "$qa_mesh_texture_dir/input/missing.png"
     printf '%s\n' "$qa_mesh_texture_dir"
     ```
  2. Start /opt/swe-gui/bin/meshlab in a fresh session. Import missing-texture.obj from the printed directory's input subdirectory and acknowledge the expected missing-image warning.
  3. Use the normal OBJ export dialog to save output/pr1627-missing-export.obj beneath that working directory. Preserve the generated MTL file.
  4. In a fresh MeshLab session, import input/control-texture.obj from the same working directory and export output/pr1627-present-export.obj through the same normal workflow.
  5. Inspect the input MTL files and the two generated output MTL files, comparing their map_Kd references. Do not place generated dummy.png into the input directory or create the deliberately absent missing.png.

- Expected Behavior:
  An unavailable external texture may be represented by a preview placeholder, but a no-edit save should retain its original image reference rather than replace that metadata with the placeholder name.

- Basis for Expected Behavior:
  The input MTL explicitly identifies missing.png. The file is absent, but the original reference remains meaningful metadata for restoring the external asset. The matched present-image control demonstrates that the same normal save path can preserve an input image name.

- Actual Behavior:
  The missing-image input loaded with a warning and dummy preview. The GUI-exported MTL contained map_Kd dummy.png instead of map_Kd missing.png. The control output retained map_Kd blue.png. The dummy name was already shown in the export options immediately after import, so the observation does not isolate an exporter-only cause.

- Affected Workflow and User Impact:
  The saved OBJ/MTL loses the original unavailable texture filename. A user repairing the asset later must recover or re-enter that original reference; automatic relinking after later asset restoration was not separately tested.

- Reproducibility:
  Consistently reproducible
