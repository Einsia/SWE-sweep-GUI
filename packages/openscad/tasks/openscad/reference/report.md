# Bug QA Report

## Basic Information

- Software Under Test: OpenSCAD
- Software Version: OpenSCAD 2026.11.17, commit bf28796bd10dfef69026e6e5c79fe7b993d531b1
- Shared Test Environment: Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic x86_64, OpenSCAD 2026.11.17 from pinned commit bf28796bd10dfef69026e6e5c79fe7b993d531b1. The reported desktop and CLI checks used the pinned build. Xorg/GNOME desktop is 1920x1080. System timezone is Asia/Hong_Kong; CLI process TZ=UTC. Actual check scope is stated per bug.

## Bug List

### BUG-001: STL export with a bare filename omits the default .stl extension

- Environment and Preconditions:
  OpenSCAD GUI with a rendered sphere(4); STL (ASCII) export dialog in a writable directory.

- Steps to Reproduce:
  1. Choose Export as STL.
  2. Replace the suggested name with export-no-ext-a and save.
  3. Export the same rendered model explicitly as export-control.stl.

- Expected Behavior:
  The STL export saved under a bare name should receive the default .stl suffix.

- Basis for Expected Behavior:
  The STL export dialog selects an STL file type and suggests a .stl name. Issues #5620 and #7214 identify the missing suffix; the later export-filename fix narrows the same behavior.

- Actual Behavior:
  The GUI reported successful export, but export-no-ext-a exists without a suffix. Its 54,161 bytes have the same SHA-256 as export-control.stl.

- Affected Workflow and User Impact:
  The saved STL requires a manual rename for tools and file filters that select files by .stl extension.

- Reproducibility:
  Consistently reproducible

### BUG-002: An offset SVG viewBox displaces geometry imported with center=true

- Environment and Preconditions:
  offset.svg has viewBox="100 200 100 100" and a rectangle at (110,220); zero.svg has an equivalent zero-origin viewBox and rectangle. Both SCAD files import with center=true.

- Steps to Reproduce:
  1. Run openscad -o zero.svg.out zero.scad.
  2. Run openscad -o offset.svg.out offset.scad.
  3. Compare the two exported viewBox centers.

- Expected Behavior:
  Equivalent geometry should be centered at the origin in both cases.

- Basis for Expected Behavior:
  The import(center=true) argument requests centering. Issue #5670 and the subsequent viewBox-origin fix explicitly describe centering on geometry when the viewBox origin is nonzero.

- Actual Behavior:
  The zero-origin control exported viewBox -4 -2 8 4 (center 0,0); the offset-origin input exported -39 68 8 5 (approximately center -35,70).

- Affected Workflow and User Impact:
  Imported artwork is displaced from origin-aligned model geometry and requires manual repositioning.

- Reproducibility:
  Consistently reproducible

### BUG-003: A malformed OBJ face index aborts the import process

- Environment and Preconditions:
  obj-invalid.obj contains a valid three-vertex triangle but face `f 1 2 bad`; obj-valid.obj differs only in using `f 1 2 3`.

- Steps to Reproduce:
  1. Run openscad obj-valid.scad -o obj-valid.stl.
  2. Run openscad obj-invalid.scad -o obj-invalid.stl through the same installed binary.

- Expected Behavior:
  A malformed face index should produce a bounded import error without aborting the OpenSCAD process.

- Basis for Expected Behavior:
  OBJ face indices must be numeric. PR #7232 is titled "OBJ import: don't crash on unparsable face indices"; an invalid model should be rejected as an input error.

- Actual Behavior:
  The valid control exited 0 and produced a 161-byte STL. The invalid input terminated with SIGABRT (-6) and boost::bad_lexical_cast.

- Affected Workflow and User Impact:
  A malformed OBJ terminates the model conversion job.

- Reproducibility:
  Consistently reproducible

### BUG-004: 3MF export to a stdout pipe aborts and leaves an invalid ZIP

- Environment and Preconditions:
  cube.scad contains cube(1); stdout is connected to a pipe; the installed build has 3MF export enabled.

- Steps to Reproduce:
  1. Run openscad cube.scad -o cube-direct.3mf.
  2. Run openscad cube.scad -o - --export-format 3mf with stdout captured as cube-pipe.3mf.
  3. Validate both files as ZIP archives and inspect entries.

- Expected Behavior:
  Both supported 3MF export routes should produce a valid ZIP container with a 3D model.

- Basis for Expected Behavior:
  The 3MF package format is ZIP based. Issue #6895 supplies the stdout command and requires an archive equivalent to direct file export.

- Actual Behavior:
  The direct export exited 0 and produced a valid 1,690-byte ZIP with 3D/3dmodel.model. The pipe export emitted only 780 bytes, aborted with SIGABRT (-6), and reported `NMR::CNMRException: Seeking in a stream was not possible`; its bytes are not a ZIP.

- Affected Workflow and User Impact:
  A pipeline that streams 3MF to another tool cannot consume the incomplete model.

- Reproducibility:
  Consistently reproducible

### BUG-005: Nested SVG use elements inside defs crash model import

- Environment and Preconditions:
  use-nested.svg defines a rectangle, references it with two use elements inside a group in defs, then references that group twice. The SCAD input linearly extrudes the imported SVG.

- Steps to Reproduce:
  1. Run openscad svg-use-control.scad -o svg-use-control.stl.
  2. Run openscad svg-use-target.scad -o svg-use-target.stl.

- Expected Behavior:
  The SVG should import its referenced shapes or return a bounded parse error without crashing.

- Basis for Expected Behavior:
  SVG use and defs are standard SVG reference constructs. PR #7233 identifies a crash on a use element inside defs.

- Actual Behavior:
  The simple control imported and exited 0 with a 2,073-byte STL. The nested-use input terminated with SIGSEGV (-11), no diagnostic, and no STL.

- Affected Workflow and User Impact:
  A valid SVG reference pattern terminates the model conversion job.

- Reproducibility:
  Consistently reproducible

### BUG-006: SVG fill-color option writes an unintended onload attribute

- Environment and Preconditions:
  square.scad contains square(10); the CLI SVG export uses export-svg/fill=true and a fill-color string.

- Steps to Reproduce:
  1. Run openscad square.scad -o svg-normal.svg -O export-svg/fill=true -O export-svg/fill-color=red.
  2. Repeat as svg-quote.svg with `-O export-svg/fill-color=red" onload="x`.
  3. Parse the output path element attributes.

- Expected Behavior:
  The supplied option value should remain data in the SVG fill attribute, or be rejected; it must not create a separate attribute.

- Basis for Expected Behavior:
  XML attribute values must escape quotation marks. The later SVG export fix (#7241) states fill and stroke colors from CLI options were written unchanged and could create extra attributes.

- Actual Behavior:
  The ordinary output path has fill="red". The quoted value yields fill="red" onload="x" in the path element. XML parsing confirms the unintended onload attribute.

- Affected Workflow and User Impact:
  A generated SVG carries an attribute outside the requested color value.

- Reproducibility:
  Consistently reproducible

### BUG-007: Rendering a second edited tab stores its text under the first tab's backup filename

- Environment and Preconditions:
  The OpenSCAD desktop has two writable model files, first.scad and second.scad, opened as tabs in one main window. Both tabs have unsaved edits. The user backup directory is writable.

- Steps to Reproduce:
  1. Open first.scad in the GUI, append cube(2); without saving, and press F6.
  2. Open second.scad in a second tab of the same window, append cube(3); without saving, and press F6.
  3. Inspect the backup directory, the backup filename, and the backup file contents while second.scad is the active tab.

- Expected Behavior:
  The second edited model should have a backup named for second.scad.

- Basis for Expected Behavior:
  The backup name identifies the model it protects. Issue #4767 documents the two-tab operation and the maintainer explains that saveBackup reuses the first tab temporary filename across tabs.

- Actual Behavior:
  After F6 on both edited tabs in one GUI window, the saved backup directory contained only first-backup-cZPTRnwE.scad. Its 26 bytes were the active second tab text, including cube(3);.

- Affected Workflow and User Impact:
  The second model's recovery copy is mislabeled with the first model name, so restoring by filename can select the wrong model.

- Reproducibility:
  Consistently reproducible

### BUG-008: CRLF model files lose Customizer dropdown and slider annotations

- Environment and Preconditions:
  Two byte-identical OpenSCAD models apart from line endings: customizer-lf.scad uses LF and customizer-crlf.scad uses CRLF. Each declares side = "Left" with [Left, Right] and width = 20 with [10:100].

- Steps to Reproduce:
  1. Export customizer-lf.scad with openscad -o customizer-lf.param customizer-lf.scad.
  2. Export customizer-crlf.scad with openscad -o customizer-crlf.param customizer-crlf.scad.
  3. Parse the two JSON parameter lists and compare options, slider bounds, and captions.

- Expected Behavior:
  The CRLF model should preserve the same dropdown choices and slider range as the LF model.

- Basis for Expected Behavior:
  OpenSCAD Customizer annotations [Left, Right] and [10:100] specify a dropdown and slider. Issue #7173 and its later parser fix identify CRLF line endings as a supported source-file condition.

- Actual Behavior:
  Both exports exited 0, but the LF JSON contains two dropdown options and width min=10/max=100; the CRLF JSON lacks options and min/max, and both captions include a stray carriage return.

- Affected Workflow and User Impact:
  Customizer consumers of a CRLF model receive plain parameters instead of constrained dropdown and slider controls.

- Reproducibility:
  Consistently reproducible

### BUG-009: Manifold subtraction of an inside-out polyhedron adds volume instead of removing it

- Environment and Preconditions:
  inside-out.scad subtracts a closed cube-shaped polyhedron with reversed face order from a cube of volume 1000. outward.scad uses the same points and faces without reversal. The two solids overlap by volume 125.

- Steps to Reproduce:
  1. Run openscad --backend=manifold -o manifold-inward.stl inside-out.scad.
  2. Run the outward-face control with --backend=manifold to manifold-outward.stl.
  3. Run the inward-face input with --backend=cgal to cgal-inward.stl.
  4. Compute signed STL triangle volumes from the three exported meshes.

- Expected Behavior:
  The difference should remove the 125-unit overlapping corner and yield volume 875 regardless of face winding or backend.

- Basis for Expected Behavior:
  A set difference removes the intersection; reversing a closed surface winding does not change the solid region. The later Manifold fix #7209 explicitly flips closed inside-out meshes to match CGAL.

- Actual Behavior:
  The inward-face Manifold output has signed volume 1125, so 125 units were added. Both the outward-face Manifold control and the inward-face CGAL control have signed volume 875. All commands exited 0.

- Affected Workflow and User Impact:
  A user rendering this valid closed polyhedron with Manifold receives a geometrically wrong STL despite a successful export; the exported shape can include material intended to be removed.

- Reproducibility:
  Consistently reproducible

- Additional Observation:
  Additional supported-interface observation, 2026-11-19T03:49:27Z–03:49:29Z: export the unchanged archived noodle-test.scad with the fixed OpenSCAD CGAL and Manifold backends, then calculate signed triangle volumes from the saved STL files. Both exports completed with 1336 triangles. CGAL signed volume was +422.83923223542195 and Manifold signed volume was -390.067713749608. This is a backend/winding disagreement for this fixture. It does not independently identify a root cause or establish which Noodle output is geometrically correct; the existing inward/outward subtraction controls remain the decisive evidence for BUG-009.

### BUG-010: An unknown SVG export option silently produces a default-colored file

- Environment and Preconditions:
  square.scad contains square(10). Both CLI exports enable SVG fill; the target uses the misspelled export-svg/fill-colour key, while the control uses the documented export-svg/fill-color key.

- Steps to Reproduce:
  1. Run openscad -o svg-valid.svg -O export-svg/fill=true -O export-svg/fill-color=red square.scad.
  2. Run openscad -o svg-typo.svg -O export-svg/fill=true -O export-svg/fill-colour=red square.scad.
  3. Inspect each path fill attribute, exit code, and stderr.

- Expected Behavior:
  An unrecognized export setting should produce a clear diagnostic instead of silently accepting a wrong output configuration.

- Basis for Expected Behavior:
  The fixed binary advertises the section/key=value -O syntax and --help-export setting list. The later #7240 change specifies warnings for unknown section/key, invalid values, and malformed options.

- Actual Behavior:
  Both commands exited 0. The valid key produced fill="red"; the typo produced fill="white" and emitted only routine render statistics, with no warning on stderr.

- Affected Workflow and User Impact:
  A batch export can silently deliver the wrong SVG color after a spelling mistake in its option key; automation sees success and has no diagnostic to catch the mismatch.

- Reproducibility:
  Consistently reproducible

### BUG-011: Exporting ECHO then STL in one CLI call crashes after the second output

- Environment and Preconditions:
  cube.scad contains cube(1);. The fixed CLI supports multiple -o outputs in one invocation. Separate ECHO and STL exports are the controls.

- Steps to Reproduce:
  1. Run openscad -o echo-control.echo cube.scad and openscad -o stl-control.stl cube.scad.
  2. Run openscad -o multi.echo -o multi.stl cube.scad.
  3. Compare the three process exit statuses and inspect the second output.

- Expected Behavior:
  A multi-output invocation should finish without terminating the CLI process after producing its requested files.

- Basis for Expected Behavior:
  The CLI accepts multiple -o options. Issue #5614 and the later echo-handler fix specify that an ECHO export must release its message handler before another output.

- Actual Behavior:
  Both single-output controls exited 0; the ECHO-then-STL invocation terminated with SIGSEGV (-11). multi.stl was written, but the command failed after export.

- Affected Workflow and User Impact:
  Scripts using one command for ECHO and STL receive a crash exit status, interrupting the export pipeline even when the STL bytes were written.

- Reproducibility:
  Consistently reproducible

### BUG-012: The --trace-depth option is ignored for a recursive assertion trace

- Environment and Preconditions:
  trace.scad recursively calls recurse(20) and asserts false at the bottom. The target CLI advertises --trace-depth as the limit for trace messages.

- Steps to Reproduce:
  1. Run openscad -o trace-default.echo trace.scad.
  2. Run openscad --trace-depth=3 -o trace-three.echo trace.scad.
  3. Count TRACE lines and compare the complete two ECHO files.

- Expected Behavior:
  The explicit depth 3 should shorten the recursive call trace compared with the default depth.

- Basis for Expected Behavior:
  The built-in --help says --trace-depth configures the maximum trace depth. Fix #7189 identifies a mismatch between the registered option name and the key used to read it.

- Actual Behavior:
  Both output files are byte-identical and contain 25 TRACE lines, including recurse(n = 1), recurse(n = 2), and recurse(n = 3), plus 40 excluded frames. The depth-3 request did not change the default trace.

- Affected Workflow and User Impact:
  A user cannot shorten verbose recursive error traces with the documented option, making CLI diagnosis harder and generating more log output than requested.

- Reproducibility:
  Consistently reproducible

### BUG-013: An unreadable include path aborts the CLI with an uncaught filesystem error

- Environment and Preconditions:
  locked/x.scad exists but its parent directory has no permissions for the OpenSCAD process. missing.scad uses the same include syntax with a nonexistent path as the control.

- Steps to Reproduce:
  1. Run openscad -o include-missing.echo missing.scad.
  2. Remove all permissions from locked/ and run openscad -o include-locked.echo locked.scad.
  3. Restore directory permissions and compare exit status and diagnostics.

- Expected Behavior:
  An include file that cannot be inspected should be handled as a missing include with a bounded warning, allowing the command to finish.

- Basis for Expected Behavior:
  The lexer treats failed include resolution as a warning. Commit 6c6b66a49 explicitly catches filesystem_error from find_valid_path and returns an empty path for this condition.

- Actual Behavior:
  The missing-file control exited 0 with a warning. The unreadable path terminated with SIGABRT (-6), std::filesystem::filesystem_error, and Permission denied.

- Affected Workflow and User Impact:
  A project with an unreadable dependency directory can crash a batch conversion instead of producing a diagnostic.

- Reproducibility:
  Consistently reproducible

### BUG-014: SVG circle import ignores $fn=6 and emits a 40-segment circle

- Environment and Preconditions:
  svg-circle.scad imports a 20mm SVG circle with center=true and $fn=6. native-circle.scad creates circle(r=10,$fn=6) in the same fixed binary.

- Steps to Reproduce:
  1. Export native-circle.scad to native-circle.svg.
  2. Export svg-circle.scad to svg-circle.svg.
  3. Count path line segments and compare the generated geometry.

- Expected Behavior:
  The SVG circle import should honor the same $fn=6 segment setting as the native circle primitive.

- Basis for Expected Behavior:
  OpenSCAD $fn controls circle tessellation. Commit a2a67dd5a removes minimum segment floors from SVG circles, arcs, and Beziers; the fixed pin predates that change.

- Actual Behavior:
  Both commands exited 0. The native output contains 5 L segments (six-sided polygon); the imported SVG output contains 39 L segments (40-sided circle), ignoring the requested low $fn.

- Affected Workflow and User Impact:
  Low segment settings are ignored for SVG circles, making predictable low-poly output impossible and increasing output complexity.

- Reproducibility:
  Consistently reproducible

### BUG-015: CSG export to a different directory leaves relative import paths unresolved

- Environment and Preconditions:
  source/main.scad imports mesh.stl from its own directory. The CSG target separate.csg is placed in the parent directory; source/source.csg remains beside the model and STL as a control.

- Steps to Reproduce:
  1. Run openscad -o separate.csg source/main.scad from the parent directory.
  2. Export the same model to source/source.csg from its source directory.
  3. Run openscad -o reopen-separated.stl separate.csg and openscad -o reopen-sourcecwd.stl source/source.csg.
  4. Compare exit codes, import diagnostics, and output files.

- Expected Behavior:
  CSG produced in a separate output directory should preserve a resolvable reference to the imported STL and reopen to the same geometry.

- Basis for Expected Behavior:
  A CSG export should retain its referenced geometry when moved to the chosen output path. The source issue says exported import statements should be relative to the input or output location, and the fixed source comment acknowledges this path issue.

- Actual Behavior:
  Both CSG exports exited 0 and wrote import(file = "mesh.stl"). Reopening separate.csg exited 1, warned it could not open /home/qa/output/verification/cli-batch9/mesh.stl, and produced an empty top-level object. Reopening source/source.csg exited 0 and produced a 1443-byte STL.

- Affected Workflow and User Impact:
  A generated CSG file saved outside the model directory loses imported geometry when reused, breaking downstream rendering or export.

- Reproducibility:
  Consistently reproducible

### BUG-016: SVG use clones referring outside defs are silently omitted on import

- Environment and Preconditions:
  target.svg contains an original 5x5 rectangle outside defs and three use clones, including a forward reference to clone. control.svg explicitly places equivalent rectangles at x=0,10,20,30.

- Steps to Reproduce:
  1. Import control.svg through control.scad and export control.out.svg.
  2. Import target.svg through target.scad and export target.out.svg.
  3. Compare reported contour counts and the exported path coordinates.

- Expected Behavior:
  The target import should contain the original rectangle plus three referenced clones, matching the four-rectangle control.

- Basis for Expected Behavior:
  SVG use/href references elements by id, including elements in the drawing outside defs. The later OpenSCAD commit 63a2855fa explicitly adds support for such Inkscape-style clones and forward references.

- Actual Behavior:
  Both commands exited 0, but target import reported 1 contour and exported one rectangle from x=0 to 5. The explicit control reported 4 contours and exported rectangles at x=0,10,20,30. No import error was emitted.

- Affected Workflow and User Impact:
  Imported SVG artwork with clones silently loses geometry, so exported or extruded models omit intended objects.

- Reproducibility:
  Consistently reproducible

### BUG-017: Copying an XKCD color name omits the xkcd: prefix

- Environment and Preconditions:
  OpenSCAD desktop with Color List open, XKCD Colors checked, name filter adobe, and the adobe swatch selected. An editor tab is available for a color() cube expression.

- Steps to Reproduce:
  1. Click the copy icon next to Color name for the selected adobe swatch.
  2. In an editor tab, enter color() cube(); and paste the copied text inside color(...). The recorded pasted expression is color(adobe) cube();.
  3. Press F5 and inspect the Console warning.
  4. Manually replace the argument with the string "xkcd:adobe", changing both the prefix and quotation marks, then press F5 and compare the Console.

- Expected Behavior:
  Copying the selected XKCD color name should include the full name xkcd:adobe. Automatic quotation marks are not part of this report’s requirement.

- Basis for Expected Behavior:
  The saved issue #7185 body identifies the missing prefix. Comments 6695880365 and 6696324616 support copying the full color name; comment 6698203833 accepts user-supplied quotes, and 6699034772 confirms xkcd:adobe with no space after the colon. Automatic quote insertion is disputed in the visible discussion. The full comment URLs and archived JSON locations are bound in xkcd-source-observation-map.json; source testimony is distinct from the local fixed-pin observations.

- Actual Behavior:
  Pasting yielded color(adobe) cube();, and F5 warned Ignoring unknown variable "adobe". A manually entered color("xkcd:adobe") cube(); completed F5 without that warning. The clipboard contained exactly five bytes, adobe, with the xkcd: prefix absent. The control changed both quotes and prefix; neither change was measured separately, so the warning alone does not establish the missing prefix’s isolated effect.

- Affected Workflow and User Impact:
  The copied name loses the XKCD namespace prefix, so users must restore it when constructing the selected color reference. Direct unquoted paste produced the recorded unknown-variable warning; whether Copy should supply quotation marks is a separate, disputed UI choice.

- Reproducibility:
  Consistently reproducible

### BUG-018: Recompiling a model with a missing DAT file suppresses its warning

- Environment and Preconditions:
  OpenSCAD 2026.11.17 desktop on the fixed pin, with an unsaved model tab containing `scale([1,1,10]) surface(file="somefile.dat", center=true, convexity=5);`. `/home/qa/somefile.dat` is absent.

- Steps to Reproduce:
  1. Enter the model text in a fresh GUI tab and press F5; inspect the new Console lines.
  2. Without changing the model or creating the DAT file, press F5 again; inspect only the new Console lines below the first preview.

- Expected Behavior:
  Each preview of a model that still references an unavailable DAT file should report that the file could not be opened.

- Basis for Expected Behavior:
  The first F5 reports the missing file under the same model and desktop session. The input remains absent on the second F5, so suppressing the diagnostic makes the successful preview completion misleading. Issue #454 describes this missing-file warning disappearing on subsequent compiles.

- Actual Behavior:
  The first screenshot shows `WARNING: The file '/home/qa/somefile.dat' couldn't be opened.` The second screenshot shows a new compile and `Compile and preview finished.` with no new warning. The prior warning is still visible above the new Console block. The path was still absent.

- Affected Workflow and User Impact:
  Repeated previews can appear clean while a surface input is still unavailable, hiding a model-loading problem from the user. Only the observed `surface()` and F5 case is claimed.

- Reproducibility:
  Consistently reproducible

### BUG-019: OBJ vertex colors cause an otherwise valid tetrahedron to import as empty

- Environment and Preconditions:
  Fixed-pin OpenSCAD CLI on Ubuntu 22.04. The target OBJ has four valid tetrahedron vertices with optional RGB fields and four triangular faces; the plain control has the same coordinates and absolute face indices without RGB fields.

- Steps to Reproduce:

  1. Export obj-plain-tetra.scad to obj-plain-tetra.stl with /opt/swe-gui/bin/openscad.
  2. Export obj-vertex-colors.scad to obj-vertex-colors.stl using the same binary and options.
  3. Compare exit codes, stderr, and whether the resulting tetrahedron STL exists.

- Expected Behavior:
  Optional RGB values on OBJ vertex records should not remove otherwise valid tetrahedron geometry; the target should export the same mesh as the plain control.

- Basis for Expected Behavior:
  The OBJ vertex-color extension places RGB values after XYZ without changing face topology. Post-pin OpenSCAD commit d2e4f09df explicitly accepts such vertices; the identical plain geometry is a successful fixed-pin control.

- Actual Behavior:
  The plain control exited 0 and wrote a 563-byte STL with four triangles. The color target exited 1, warned that each six-field v line was unrecognized, then warned that face indices were out of range and reported an empty top-level object. No target STL was produced.

- Affected Workflow and User Impact:
  Users importing vertex-colored OBJ meshes lose all geometry in supported-interface STL conversion.

- Reproducibility:
  Consistently reproducible

### BUG-020: Valid relative OBJ face indices import as an empty mesh

- Environment and Preconditions:
  Fixed-pin OpenSCAD CLI on Ubuntu 22.04. The target OBJ has four ordinary XYZ vertices and four tetrahedron faces written with valid negative relative indices; the plain control uses equivalent absolute indices.

- Steps to Reproduce:

  1. Export obj-plain-tetra.scad to obj-plain-tetra.stl with /opt/swe-gui/bin/openscad.
  2. Export obj-negative-face-index.scad to obj-negative-face-index.stl using the same binary and options.
  3. Compare exit codes, stderr, and mesh output.

- Expected Behavior:
  OBJ negative face indices should resolve relative to the most recent vertex and produce the same tetrahedron as equivalent positive indices.

- Basis for Expected Behavior:
  OBJ face syntax defines negative indices relative to the current vertex list. Post-pin OpenSCAD commit d2e4f09df adds relative-index support; the absolute-index twin is a successful fixed-pin control.

- Actual Behavior:
  The plain control exited 0 and produced a 563-byte four-triangle STL. The relative-index target exited 1, warned that all negative face indices were out of range, reported an empty top-level object, and produced no STL.

- Affected Workflow and User Impact:
  Valid OBJ models using relative face references cannot be converted through the observed OpenSCAD CLI path.

- Reproducibility:
  Consistently reproducible

### BUG-021: Save As during F6 hides render completion from the GUI Console

- Environment and Preconditions:
  OpenSCAD 2026.11.17 desktop on the fixed pin, CGAL backend, with the bundled Old/example024.scad (SHA-256 9f958bcb00753e68446e5ac8d311a793defad0f119fd4e703de4ba18a5f49f76) open in the GUI.

- Steps to Reproduce:

  1. Run one uninterrupted F6 on the bundled model with CGAL selected and capture the GUI Console completion and geometry statistics.
  2. Flush caches, start a second F6 on the unchanged model, and confirm that the Console says Rendering Polygon Mesh using CGAL while the progress bar is active.
  3. Use File > Save As during that active render and save /home/qa/work/ENG004-7119/example024-saved.scad; then wait for the render to finish and inspect the GUI Console and process stderr.

- Expected Behavior:
  Saving the document during F6 should leave the render's completion and geometry statistics visible in the GUI Console, as in the uninterrupted control.

- Basis for Expected Behavior:
  The uninterrupted same-model CGAL F6 displayed geometry statistics and Rendering finished. in the GUI Console. Save As changes the document path, not the expectation that the active render reports completion; issue #7119 describes this loss of Console messages.

- Actual Behavior:
  The control CGAL F6 finished with geometry statistics and Rendering finished. in the GUI Console. The target F6 began at 12:02:50 UTC; a screenshot at 12:02:54 showed 335/1000 progress, and the Save File dialog showed 661/1000. Save As completed at 12:03:48 while render progress remained active. At 12:05:26 the viewport displayed completed geometry and the progress bar was gone, but the GUI Console stopped after Rendering Polygon Mesh using CGAL... and Saved design; it lacked the target render's statistics and Rendering finished. The separate process stderr did contain those completion statistics and Rendering finished., so the loss is limited to the GUI Console.

- Affected Workflow and User Impact:
  A user who saves during a long F6 render cannot see its final geometry and completion diagnostics in the GUI Console even though the render finishes. This does not claim lost mesh geometry or missing process stderr.

- Reproducibility:
  Consistently reproducible
