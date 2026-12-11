# Bug QA Report

## Basic Information

- Software Under Test: ParaView
- Software Version: 6.2.20260928 (fixed commit dab9405d4862f6d35958fc906e76ab47cc4db214)
- Shared Test Environment: Ubuntu 22.04.3 or 22.04.5 x86_64 with the pinned ParaView runtime. Scripting reports use /opt/swe-gui/app/bin/pvpython; MPI reports specify the MPI capable executable. Each report states its tested route and scope.

## Bug List

### BUG-001: Updating a Programmable Filter replaces the caller’s Python max and breaks its default argument

- Environment and Preconditions:

  Use the fixed ParaView pvpython in the shared Ubuntu environment. No external data is needed. The script creates Sphere, then a ProgrammableFilter whose script imports NumPy and shallow-copies its input. The caller imports Sphere and ProgrammableFilter directly, so its initial max is Python builtins.max.

- Steps to Reproduce:

  1. Run the exact archived programmable_max_23382.py with /opt/swe-gui/app/bin/pvpython.
  2. Observe max([], default=-1) and identity with builtins.max before ProgrammableFilter.UpdatePipeline().
  3. Call ProgrammableFilter.UpdatePipeline(), then repeat the identity and max checks; compare an explicit builtins.max call.

- Expected Behavior:

  Executing a Programmable Filter should evaluate its script without replacing the caller’s built-in max binding; max([], default=-1) should continue to return -1.

- Basis for Expected Behavior:

  Python’s built-in max accepts the default keyword for an empty iterable. The same process returned -1 before UpdatePipeline, and its explicit builtins.max still returned -1 afterward. The Programmable Filter script has its own execution context and does not assign max in the caller.

- Actual Behavior:

  In the observed run, the archived log recorded before_is_builtin=True and control_before=-1, followed by post_update_is_builtin=False and TypeError: max() got an unexpected keyword argument default. The explicit builtins.max still returned -1. Evidence: programmable-max-23382.log (SHA-256 8ce4c3f6d8578c33ea54a1195da82e7d1356ff53316e53262b1b7f312a57fe8b).

- Affected Workflow and User Impact:

  A pvpython script that updates a Programmable Filter and then uses Python max(default=...) fails at that later call. The observed failure interrupts that supported scripting workflow; no desktop GUI behavior was tested for this report.

- Reproducibility:
  Consistently reproducible

### BUG-002: First QuerySelect call makes a previously hidden source visible

- Environment and Preconditions:

  Use fixed ParaView pvpython with a RenderView and a new Sphere1 source. Update Sphere1’s pipeline without calling Show. Its view has no representations before the query. No external input file is needed.

- Steps to Reproduce:

  1. Run archived queryselect_23366.py with /opt/swe-gui/app/bin/pvpython.
  2. Record the view representations, then call QuerySelect(QueryString="(id == 0)", FieldType="CELL", InsideOut=0).
  3. Record Sphere1 visibility; hide Sphere1 and repeat the same query as a normal control.

- Expected Behavior:

  A query selection operation should not change a source from hidden to visible. The source should stay hidden unless Show is requested.

- Basis for Expected Behavior:

  The source was created and updated without Show; the script calls only QuerySelect. The second identical QuerySelect after Hide left visibility at 0, providing an in-program control that querying does not require a persistent visible representation.

- Actual Behavior:

  In the observed run, the view had no representations before the first query. After it, SphereSource appeared with Visibility=1. After Hide, the same query left Visibility=0. The API returned None for both query calls; this report concerns visibility, not selection success. Evidence: queryselect-23366.log (SHA-256 516ee54d7a4b7ed7c8c509d5f10a13c59f15b3d2dd00249f28cd1f342fb21d46).

- Affected Workflow and User Impact:

  A pvpython selection workflow unexpectedly displays a source on first query, altering the view state and rendered scene. This was observed through the supported interface; no desktop GUI query was executed.

- Reproducibility:
  Consistently reproducible

### BUG-003: Global Point and Cell Ids reuses the same IDs in separate blocks of one composite dataset

- Environment and Preconditions:

  Use fixed ParaView pvpython on the shared Ubuntu VM. Create two Sphere sources with centers (0,0,0) and (3,0,0), then GroupDatasets and GlobalPointAndCellIds. No external files are needed; output is inspected through paraview.servermanager.Fetch.

- Steps to Reproduce:

  1. Run archived global_ids_23155.py with /opt/swe-gui/app/bin/pvpython.
  2. Inspect the two disjoint output blocks, their GlobalPointIds and GlobalCellIds arrays, and intersections of each array across blocks.

- Expected Behavior:

  Point and cell IDs advertised as global for a composite dataset should distinguish entities in separate nonoverlapping blocks; the cross-block ID intersections should be empty.

- Basis for Expected Behavior:

  A global ID identifies an entity across the dataset, not only within one block. The two output blocks have disjoint bounds, and each block has 50 distinct points and 96 distinct cells, so repeated IDs across blocks cannot identify those separate entities uniquely.

- Actual Behavior:

  In the observed run, both blocks contained point IDs 0–49 and cell IDs 0–95. The log records cross_block_overlap=point 50 and cross_block_overlap=cell 96, while the block bounds are separate. Evidence: global-ids-23155.log (SHA-256 a86b29cbb28e94f770c0d14bf062551d4e836b5f792ce229bed789453ca190e4).

- Affected Workflow and User Impact:

  A user assigning global IDs to a grouped composite dataset receives colliding identifiers. The observed output cannot uniquely identify the two blocks’ entities for downstream operations that rely on global IDs; no downstream selection workflow was executed.

- Reproducibility:
  Consistently reproducible

### BUG-004: Python trace records stale Clip properties and replay loses the configured scalar and offset

- Environment and Preconditions:

  Use fixed ParaView pvpython in the shared Ubuntu environment. Start a ScopedTracer, create Wavelet and Clip inside it, set Clip.Scalars to ["POINTS", "RTData"] and ClipType.Offset to 1.0. The source script and generated trace are archived.

- Steps to Reproduce:

  1. Run archived trace_22940.py with /opt/swe-gui/app/bin/pvpython and inspect its live Clip property values and emitted trace-22940-replay.py.
  2. In a fresh pvpython process, run archived trace_22940_replay_check.py to execute that generated trace and inspect the recreated Clip values.

- Expected Behavior:

  A Python trace of property edits should serialize the final Clip scalar and offset settings, so replay recreates ["POINTS", "RTData"] and Offset=1.0.

- Basis for Expected Behavior:

  The live proxy immediately before trace extraction reported those final values. A trace is intended to reproduce the recorded pipeline; the generated script itself is the replay input. Initial defaults were [None, ""] and Offset=0.0, making omission material.

- Actual Behavior:

  In the observed run, the live Clip reported Scalars=["POINTS", "RTData"] and Offset=1.0, but the trace emitted clip1.Scalars=[None, ""] and no Offset assignment. A fresh replay yielded Scalars=["POINTS", ""] and Offset=0.0. Evidence: trace-22940.log (SHA-256 0e83330e6d4c9c83d9644385c299bb3eac1720f04400dc40cdf8e87064919c48) and trace-22940-replay.log (SHA-256 60f9a2d7b5d47fcbb6144c4484b742cffce86fbad574ca7b7ed4a08caadd7b2a).

- Affected Workflow and User Impact:

  An exported Python trace of an edited Clip cannot restore the tested scalar selection and offset; the fresh replay demonstrably has different settings. This report covers pvpython tracing and replay, not the desktop GUI trace dialog.

- Reproducibility:
  Consistently reproducible

- Additional Observation:
  An archived fixed-pvpython ScopedTracer check created a Glyph with Sphere glyph type, Radius=0.37 and ScaleFactor=2.5. The trace omitted the Sphere type and radius; after Delete(glyph) and exec(trace) in the SAME process, the recreated glyph was Arrow with ScaleFactor=0.1. A directly configured Sphere/R=0.37 control retained its values. This supported-interface trace/replay observation used same-process exec.

- Additional Observation:
  In the observed run, ScopedTracer recorded a StreamTracer configured with Point Cloud seed, Center=[1,2,3] and Radius=1.75. The generated trace instead set SeedType=Line; deleting and replaying the proxy in the same pvpython process yielded Line and no Center/Radius properties. A directly configured Point Cloud control retained the target center and radius. The nested-proxy trace variant was tested through the supported interface.

### BUG-005: Contour ignores vtkImageData direction and places an isosurface outside the reflected input bounds

- Environment and Preconditions:

  Use fixed ParaView pvpython in the shared Ubuntu environment. The archived script creates two 3×3×3 vtkImageData VTI files with identical point scalar x_index=i. The control has identity direction; the target has X direction -1 and Y/Z directions +1. Both use origin (0,0,0), unit spacing, and contour value 0.5.

- Steps to Reproduce:

  1. Run archived contour_direction_23198.py with /opt/swe-gui/app/bin/pvpython.
  2. Read each VTI through XMLImageDataReader; record the input bounds and the Contour output bounds for x_index=0.5.
  3. Compare the identity-direction control with the X-reflected target.

- Expected Behavior:

  The reflected input occupies X=-2..0, so its x_index=0.5 isosurface must be at world X=-0.5. The identity control should be at X=+0.5.

- Basis for Expected Behavior:

  vtkImageData direction maps index coordinate i to world coordinate -i for the reflected fixture. Linear interpolation at scalar 0.5 between i=0 and i=1 therefore yields world X=-0.5. The reader confirms reflected bounds -2..0; the control confirms +0.5 for identity direction.

- Actual Behavior:

  In the observed run, the reflected reader reported bounds X=-2..0, but Contour produced nine points with X bounds +0.5..+0.5, entirely outside that input X range. The identity control also produced +0.5. Evidence: contour-direction-23198.log (SHA-256 3b9b109175cef9d5aa07a2a7813d4d47b36ba7fa60299a8235ca4eee7e1db0f9), plus both archived VTI fixtures.

- Affected Workflow and User Impact:

  Contouring direction-aware image data puts the extracted isosurface in the wrong world position, so it does not align with its own input geometry. This was observed in the supported interface; no desktop rendering comparison was made.

- Reproducibility:
  Consistently reproducible

### BUG-006: Spreadsheet export drops Structured Coordinates when two image blocks are grouped

- Environment and Preconditions:

  Use fixed ParaView pvpython in the shared Ubuntu environment. Create two Wavelet sources, each vtkImageData. Export a Point Data SpreadSheetView for WaveletA alone, a one-block GroupDatasets control, and a two-block GroupDatasets target. No external data is needed.

- Steps to Reproduce:

  1. Run archived spreadsheet_composite_23029.py with /opt/swe-gui/app/bin/pvpython.
  2. Inspect the exported CSV headers and row counts for plain, single-group, and two-block group views.

- Expected Behavior:

  Structured point coordinates remain available for each vtkImageData block when two such blocks are grouped; the spreadsheet export should retain Structured Coordinates:0, :1, and :2 columns as it does for one block.

- Basis for Expected Behavior:

  The input and both group children are vtkImageData, and the two-block export retains all 18,522 data rows. The plain and one-block controls contain the same structured coordinate columns, showing the coordinate information exists before the second block is grouped.

- Actual Behavior:

  In the observed run, plain CSV had Point ID, three Structured Coordinates columns, and RTData; one-block group had the same coordinate columns plus Block Name. Two-block group had 18,522 data rows but its header was only Block Name,Point ID,RTData. Evidence: spreadsheet-composite-23029.log (SHA-256 fded1164dc0be6d28a9b5723534614b052f8391591cc9aec32f76e46d27a2006) and three archived CSV exports.

- Affected Workflow and User Impact:

  A user exporting point data from a grouped multi-block image dataset loses index coordinates needed to locate rows, although all data rows remain. This was observed through ParaView SpreadSheetView and ExportView, not a manually coded table substitute.

- Reproducibility:
  Consistently reproducible

### BUG-007: PLY export silently drops all triangle-strip faces

- Environment and Preconditions:

  Use the fixed ParaView pvpython on the shared Ubuntu VM. Create a default Sphere, pass it through TriangleStrips, then export that output to PLY using SaveData. The input has 50 points and 18 triangle-strip cells. No external fixture is needed.

- Steps to Reproduce:

  1. Run archived ply_strip_22886.py using /opt/swe-gui/app/bin/pvpython.
  2. The script saves the TriangleStrips output as ply-strip-22886.ply, reopens it with PLYReader, and compares cell and point counts.
  3. As a control, it saves the original polygonal Sphere as ply-polys-control-22886.ply and reopens that file with the same reader.

- Expected Behavior:

  Exporting a surface represented by triangle strips should preserve its faces, converting strips to PLY polygon faces if needed. Reopening the PLY should yield nonzero surface cells.

- Basis for Expected Behavior:

  The TriangleStrips filter output has 18 surface cells and 50 points. A PLY export of the matched polygonal Sphere preserves all 96 polygon cells and 50 points through the same SaveData and PLYReader path. An exported geometry file with no faces cannot represent the original surface.

- Actual Behavior:

  In the observed run, the strip output had 18 strips and 18 cells before SaveData. The reopened PLY retained 50 points but had zero strips, zero polygons, and zero cells. The control preserved 96 polygon cells. Evidence: ply_strip_22886.log (SHA-256 d6ac5e20dee92ce5f1cc1a07e7bfeb61c2e2cf442d00b47ecc2961f1602ab74b), with both PLY files and exact script archived.

- Affected Workflow and User Impact:

  A user exporting triangle-strip geometry to PLY obtains a point cloud with no surface faces. This corrupts the mesh for downstream viewing or processing. The observation covers ParaView SaveData and PLYReader through pvpython, not the desktop Save Data dialog.

- Reproducibility:
  Consistently reproducible

### BUG-008: A second Connectivity pass leaves stale cell RegionId values after a region splits

- Environment and Preconditions:

  Use the fixed ParaView pvpython on the shared Ubuntu VM. The archived script builds three tetrahedra joined in a chain, with a middle cell connecting the two ends. The first Connectivity pass labels all three cells RegionId=0. Extracting the two end cells makes two disconnected islands while retaining the old point and cell arrays.

- Steps to Reproduce:

  1. Run archived connectivity_stale_region_23203.py with /opt/swe-gui/app/bin/pvpython.
  2. The script applies Connectivity in Extract All Regions mode to connectivity-chain-23203.vtu, selects end cells 0 and 2, writes connectivity-islands-23203.vtu, then applies Connectivity again.
  3. Compare the second pass point and cell RegionId arrays. Also run the same second pass over an equivalent two-island VTU without old RegionId arrays as a control.

- Expected Behavior:

  After the middle cell is removed, the second Connectivity pass should assign distinct region IDs to both point and cell data for the two disconnected islands.

- Basis for Expected Behavior:

  The two end tetrahedra share no point after extraction. The same filter labels the clean two-island control with point RegionId 0/1 and cell RegionId [0,1]. A fresh connectivity result must describe current topology rather than retain old cell labels.

- Actual Behavior:

  In the observed run, the first pass returned cell RegionId [0,0,0]. After extracting its two end cells, the second pass returned point RegionId [0,0,0,0,1,1,1,1] but cell RegionId [0,0]. The clean control returned cell RegionId [0,1]. Evidence: connectivity-stale-region-23203.log (SHA-256 df1c49151c16c5691900b155d2ea8ffa0c96fea024f2e4e1c3733c342e690d1f), the exact script and four VTU files.

- Affected Workflow and User Impact:

  A pipeline that reruns Connectivity after separating cells gives a stale cell-based region classification. Cell-region coloring, thresholding, or counts can merge distinct islands in subsequent analysis. This observation covers the supported pvpython filter path; the extraction between passes uses VTK cell selection to prepare the same two-island geometry.

- Reproducibility:
  Consistently reproducible

### BUG-009: Python Calculator silently omits its result for a misspelled input array

- Environment and Preconditions:

  Use the fixed ParaView pvpython on the shared Ubuntu VM. A Wavelet source exposes point-data array RTData. Two Python Calculator filters use otherwise identical expressions, one referencing RTData and one referencing the nonexistent name RTDatas.

- Steps to Reproduce:

  1. Run archived python_calc_missing_23058.py with /opt/swe-gui/app/bin/pvpython, redirecting both stdout and stderr to one log.
  2. The script applies a Python Calculator expression inputs[0].PointData['RTData'] and checks for its result array.
  3. Apply the same expression with RTDatas, fetch its output, and inspect the result array, complete log, and process exit code.

- Expected Behavior:

  A Python Calculator expression that names an absent input array should report an error identifying the invalid reference rather than silently finish without its requested result array.

- Basis for Expected Behavior:

  The same Wavelet and calculator route succeeds with the actual RTData array. The RTDatas key is absent from the input, so the requested expression cannot produce the named result. The source issue explicitly requires a diagnostic for this misspelling.

- Actual Behavior:

  In the observed run, the RTData control produced its result array, but the RTDatas target produced no result array while retaining 9,261 points. Complete captured stdout/stderr contained no warning, error or traceback, and pvpython exited 0. Evidence: python-calc-missing-23058-current.log (SHA-256 17cbe63e087d51589ab258a6dbf364727460fd20ada4808653c6fb22a76548e3) and the archived script.

- Affected Workflow and User Impact:

  A scripted analysis can continue successfully with a missing derived array, making the typo easy to mistake for a valid empty calculation. This observation establishes silent failure in pvpython.

- Reproducibility:
  Consistently reproducible

### BUG-010: Python Shell Run Script fails when a directory name contains an apostrophe

- Environment and Preconditions:

  Use the fixed ParaView 6.2.20260928 desktop on the shared Ubuntu VM. Two otherwise identical pvplot.py files each write an executed marker: one in /home/qa/work/QA plain/ and one in /home/qa/work/QA's Docs/. The Python Shell is open through View > Python Shell.

- Steps to Reproduce:

  1. In the Python Shell, click Run Script and choose /home/qa/work/QA plain/pvplot.py. Confirm the plain marker is written and the shell prints SCRIPT_23152_EXECUTED.
  2. Click Run Script again and choose /home/qa/work/QA's Docs/pvplot.py with the same file-dialog route.
  3. Inspect the Python Shell traceback and whether the quoted-path marker was created.

- Expected Behavior:

  Run Script should execute the selected Python file regardless of an apostrophe in a parent directory name, as it does for the otherwise identical ordinary path.

- Basis for Expected Behavior:

  Both selected files exist and contain the same three-line marker-writing script. The ordinary-path control executes through the same GUI dialog. A pathname character should be passed as data to the script loader rather than inserted unescaped into Python source.

- Actual Behavior:

  In the observed run, the quoted-path dialog closed but the script did not run. The shell showed `__file__ = r'/home/qa/work/QA's Docs/pvplot.py'` followed by `SyntaxError: unterminated string literal (detected at line 1)`. The quoted marker was absent; the ordinary-path control marker existed and its execution text appeared in the shell. Evidence: gui-quoted-script-23152.png (SHA-256 3cd73b03b4567ac4ef86a54f567683de8a2f52774729010377d184742cee4948), gui-control-marker-23152.png, quote-path-23152.log and both exact script files.

- Affected Workflow and User Impact:

  Users cannot run Python scripts from a directory with an apostrophe through the desktop Python Shell. The failure occurs before their script starts, so the intended analysis or automation is skipped. This was observed in the actual GUI on Linux; the original source described Windows, so the current report establishes the Linux fixed-build behavior directly.

- Reproducibility:
  Consistently reproducible

### BUG-011: Default Slice rendering shrinks a 2D image after Point Data to Cell Data

- Environment and Preconditions:

  Use fixed ParaView 6.2.20260928 pvpython on the shared Ubuntu VM. Create a Wavelet with WholeExtent [-2,2,-2,2,0,0], then Point Data to Cell Data. Both outputs are vtkImageData with bounds X/Y=-2..2 and dimensions 5x5x1. Render each in an 800x600 RenderView with the same reset camera.

- Steps to Reproduce:

  1. Run archived slice_2d_23339.py with /opt/swe-gui/app/bin/pvpython.
  2. For the original Wavelet and converted output, render the default Slice representation and a Surface control; save all four 800x600 screenshots.
  3. Measure the nonbackground data rectangle in the central image area using archived slice-2d-23339-measurements.log, and compare the unchanged data bounds.

- Expected Behavior:

  Point Data to Cell Data changes array association, not the geometry. The default Slice representation should cover the same X/Y extent as the original image and its Surface control.

- Basis for Expected Behavior:

  The fixed application reports identical vtkImageData bounds (-2,2,-2,2,0,0) and dimensions (5,5,1) before and after conversion. The converted output rendered as Surface covers the original 410x410-pixel image rectangle under the same camera.

- Actual Behavior:

  In the observed run, the converted output still reported the original bounds, but its default Slice screenshot occupied only 322x322 pixels (X 239..560, Y 139..460). The original Wavelet in Slice and Surface and the converted output in Surface each occupied 410x410 pixels (X 195..604, Y 95..504). Thus the default Slice clips roughly 21% of each rendered dimension after conversion. Evidence: slice-2d-point-to-cell-slice-23339.png (SHA-256 e3561ad44a734d5d15bc2761e547987748f10a41921f240f5a29bdac792d84f6), the three control screenshots, slice-2d-23339.log and slice-2d-23339-measurements.log (SHA-256 fd578a6817cffd8c030c625dc35a07922838c18af9a533fd9c2cb7aebc11c377).

- Affected Workflow and User Impact:

  The default visualization of a 2D image after point-to-cell conversion understates its spatial coverage even though the data bounds remain unchanged. This can mislead visual inspection or screenshot export. The result was observed with the actual ParaView rendering interface under pvpython; the desktop GUI was not driven for this report.

- Reproducibility:
  Consistently reproducible

### BUG-012: 3D Glyphs ignores the orientation option for cell vector data

- Environment and Preconditions:

  Use fixed ParaView 6.2.20260928 pvpython on Ubuntu. The archived glyph-cell-23102.vtu contains two triangle cells with cell Direction vectors (1,0,0) and (0,1,0). Its matched control glyph-point-control-23102.vtu has the same geometry and corresponding point Direction vectors. Use a 700x500 RenderView looking down the Z axis.

- Steps to Reproduce:

  1. Run archived glyph_cell_vectors_23102.py with the fixed pvpython.
  2. For the cell-data input, set representation to 3D Glyphs, GlyphType Arrow, SelectOrientationVectors Direction, then save screenshots with Orient off and on.
  3. Repeat the same off/on screenshots for the point-data control; compare pixels and arrow directions.

- Expected Behavior:

  With Orient on, arrows for cells carrying Y Direction should turn toward Y, while cells carrying X Direction should remain pointed toward X.

- Basis for Expected Behavior:

  The representation offers Direction in its SelectOrientationVectors domain for the cell-data input and accepts Orient=1. The otherwise identical point-data control turns the right-hand arrows toward Y when Orient is enabled. The source issue explicitly identifies cell vector orientation as the failed workflow.

- Actual Behavior:

  In the observed run, the cell input had two cells with Direction vectors (1,0,0) and (0,1,0), and the 3D Glyphs property accepted Direction and Orient=1. Its off/on screenshots were byte-identical (SHA-256 3b3483f4fd4e9db1a2a31cc9894e4a6142682e8eb79e579f9c3f8c833d0420ea); all arrows remained horizontal. The point-data control off/on screenshots differed in 8,471 pixels and its Y-vector arrows turned vertical (on SHA-256 36bc034e5899a6c1ac5f622a37e59a9991618608e3e2031fe706d1d1a6383f57). The complete script and log are archived.

- Affected Workflow and User Impact:

  Analysts cannot use 3D Glyphs to show direction vectors attached to cells; the display silently suggests all arrows have the same X direction. The actual ParaView rendering interface was checked under pvpython, not the full desktop GUI.

- Reproducibility:
  Consistently reproducible

### BUG-013: VTK.js export loses distinct source names inside Group Datasets

- Environment and Preconditions:

  Use fixed ParaView 6.2.20260928 pvpython on Ubuntu. Create two Spheres registered as Sphere 1 and Sphere 2 at centers (0,0,0) and (1,0,0), then Group Datasets as vtkMultiBlockDataSet and show the group in a RenderView.

- Steps to Reproduce:

  1. Run archived vtkjs_group_names_22704.py with the fixed pvpython.
  2. Export the grouped view as group-names-22704.vtkjs and inspect scene[].name in the archive index.json.
  3. Hide the group, show the two original Sphere sources individually, export individual-names-control-22704.vtkjs, and inspect its scene[].name as a control.
  4. Compare the grouped data block metadata names with both exported scene name lists.

- Expected Behavior:

  The two exported datasets should retain distinct names that identify Sphere 1 and Sphere 2, or at least their distinct block names, so a VTK.js/Glance user can select the correct object.

- Basis for Expected Behavior:

  The actual Group Datasets output metadata names are Block 0_Sphere 1 and Block 0_Sphere 2. The individual-source control exports Sphere 1 and Sphere 2. The source issue describes the same two-Sphere Group Datasets export and the need for meaningful block names.

- Actual Behavior:

  In the observed run, the group export contained two dataset entries, but both scene[].name values in index.json were "Group Datasets" despite the distinct block metadata. The individual-source control exported scene names "Sphere 1" and "Sphere 2". Evidence: group-names-22704.vtkjs (SHA-256 edaf87393c7157a908c5026a7d3a8e18bcd632b3ee60a16d35e648e540dc7a17), individual-names-control-22704.vtkjs (SHA-256 97d906fd94bcb38d8f6c4c313967d35da3f6e22baf0dae2c42572f220a449668), and the fixed-build log.

- Affected Workflow and User Impact:

  The VTK.js export contains both geometries but labels them identically, making it hard to identify and toggle a specific block in a web viewer. The actual ParaView exporter was exercised through pvpython; a browser UI was not driven.

- Reproducibility:
  Consistently reproducible

### BUG-014: VTK.js scene export drops a visible volume representation

- Environment and Preconditions:

  Use fixed ParaView 6.2.20260928 pvpython on Ubuntu. Create a Surface Wavelet and a Volume Wavelet with identical WholeExtent [-3,3,-3,3,-3,3] and Volume Wavelet Center=[8,0,0] (a Gaussian parameter) in one 600x400 RenderView; show both with representations Surface and Volume, each Visibility=1.

- Steps to Reproduce:

  1. Run archived vtkjs_surface_volume_23150.py with the fixed pvpython.
  2. Export the mixed visible view as vtkjs-mixed-23150.vtkjs and inspect scene entries in index.json.
  3. Export a volume-only view and a surface-only view using the same sources and inspect their index.json scene entries.

- Expected Behavior:

  Exporting a view with a visible volume should preserve that volume as a dataset in the VTK.js scene, alongside the visible surface when both are shown.

- Basis for Expected Behavior:

  Both representations are visible in the actual ParaView RenderView before export. The VTK.js scene archive is the output of ExportView for the current view, and the source issue specifically reports missing volume data when exporting a surface and volume together.

- Actual Behavior:

  In the observed run, both displays reported Visibility=1 and modes Surface/Volume. The mixed archive index.json contained only "Surface Wavelet"; the volume-only archive contained an empty scene, while the surface-only control contained "Surface Wavelet". The mixed and surface-only archives were byte-identical (SHA-256 7bb718bea46829b3815f1589630af6ac8255031e3b9438817e9a0e0a51e8295d); the volume-only archive had only 294 bytes. The source script and complete log are archived.

- Affected Workflow and User Impact:

  A user exporting a volume visualization to VTK.js or Glance loses the visible volume without an export error, so the shared scene is incomplete. The actual ParaView exporter was exercised through pvpython.

- Reproducibility:
  Consistently reproducible

### BUG-015: EnSight Reader silently drops a constant per case variable

- Environment and Preconditions:

  Use fixed ParaView 6.2.20260928 pvpython on Ubuntu. The archived EnSight Gold ASCII geometry defines one valid tetrahedron. The target case file contains VARIABLE / constant per case: myconst 4.3. A matched scalar per element case defines weight=7.0, and an empty-variable case checks geometry parsing.

- Steps to Reproduce:

  1. Run archived ensight_constant_23250.py with the fixed pvpython.
  2. Open ensight-control-23250.case, ensight-constant-23250.case, and ensight-scalar_control-23250.case with EnSightReader.
  3. Fetch each output; inspect geometry cell count, root and block FieldData arrays, and the scalar control CellData arrays.

- Expected Behavior:

  The target case should expose myconst=4.3 as field data for the tetrahedron or its root dataset; the EnSight Gold constant per case declaration is a defined case-level variable.

- Basis for Expected Behavior:

  The EnSight Gold VARIABLE declaration in the archived target case explicitly defines myconst 4.3. The same valid geometry yields one tetrahedron in all three reads, and a regular scalar per element variable in the matched control is exposed as weight.

- Actual Behavior:

  In the observed run, the target reader produced the valid one-cell tetrahedron, but neither the root nor the block had any FieldData array; myconst was absent without an error. The scalar control read the same one-cell geometry and exposed weight in CellData. Evidence: ensight-constant-23250.log (SHA-256 eda6c137c32a6ebc2f1c756ddfa4c8488530bf44d4c05a305ce7b722f9e73515), target case (SHA-256 a241d2a3d9f045049f9578a060e03e7b7a001b29ca61dd5a7a77f280f20679c4), control case and geometry fixtures.

- Affected Workflow and User Impact:

  Case-level constants in EnSight data cannot be inspected or used in downstream calculations after import, although the geometry and other variables load. This was checked with the actual ParaView EnSightReader supported interface; the GUI Information tab was not driven.

- Reproducibility:
  Consistently reproducible

### BUG-016: VTK.js export omits an imported PBR base color texture

- Environment and Preconditions:

  Use fixed ParaView 6.2.20260928 pvpython on Ubuntu. Import the archived Khronos DamagedHelmet.glb (SHA-256 a1e3b04de97b11de564ce6e53b95f02954a297f0008183ac63a4f5974f6b32d8) into a RenderView; its visible Surface representation has a BaseColorTexture. Enable WriteTextures when exporting VTK.js. A separate flat-textured sphere with checker-22984.png is the control.

- Steps to Reproduce:

  1. Run archived vtkjs_pbr_22984.py with the fixed pvpython; inspect the input screenshot and the imported display BaseColorTexture.
  2. Export that view with WriteTextures=1 to vtkjs-pbr-22984.vtkjs, then inspect the ZIP member list and scene entry in index.json.
  3. In a fresh pvpython process run vtkjs_flat_control_22984.py to export a flat Texture-mapped sphere with the same WriteTextures setting; inspect its ZIP members and scene texture field.

- Expected Behavior:

  The VTK.js export should include the visible PBR base color texture when WriteTextures is enabled, just as it includes a flat texture.

- Basis for Expected Behavior:

  The imported helmet visibly uses a BaseColorTexture in ParaView and the exporter explicitly accepts WriteTextures=1. The flat-texture control with the same export setting includes 1/texture.jpg and a scene texture path. The source issue names this missing PBR texture path.

- Actual Behavior:

  In the observed run, the imported helmet displayed its textured appearance, but the 442,639-byte VTK.js archive contained only geometry and array members, with no texture image and no texture key in its scene entry (SHA-256 357821ead7e1018929fd4442fc26317e71c10d4d9a7ae50965f592a545005574). The fresh flat-texture control archive included 1/texture.jpg and a scene texture path (SHA-256 9ca08b663816fe27f3135743c4389604d556e35dbaa41fc14877a65347eec9dc). The screenshot and both complete exporter logs are archived.

- Affected Workflow and User Impact:

  Exporting a PBR scene to VTK.js strips its material texture, so a web viewer receives visibly altered geometry despite WriteTextures being selected. The actual ParaView importer and exporter were exercised through pvpython.

- Reproducibility:
  Consistently reproducible

### BUG-017: CSV writer emits raw control and delimiter bytes from char point data

- Environment and Preconditions:

  Use fixed ParaView 6.2.20260928 pvpython on Ubuntu. The archived four-point csv-char-22682.vtp has unsigned-char intensity values 0,44,10,65 and char laser_id values with the same byte codes. The matched control VTP omits the char array but keeps identical points and intensity.

- Steps to Reproduce:

  1. Run archived csv_char_22682.py with the fixed pvpython.
  2. Save the target VTP as CSV with ParaView SaveData and inspect the exact bytes of csv-char-22682.csv.
  3. Parse the target with Python csv.reader and compare with csv-char-numeric-control-22682.csv, which was produced with the same writer from the numeric-only control.

- Expected Behavior:

  Each of the four point records should remain one valid CSV row with the same number of fields as the header. A char field containing NUL, comma or newline must be encoded or quoted so that the saved CSV remains readable.

- Basis for Expected Behavior:

  CSV row and field delimiters have defined syntax; embedded comma and newline require quoting, and a raw NUL cannot be accepted by common CSV parsers. The source issue describes the same char-point-array writer failure and unreadable output. The numeric-only control writes four valid rows.

- Actual Behavior:

  In the observed run, the target CSV wrote a raw NUL for char 0, an unquoted comma for char 44, and a raw newline for char 10, splitting records; Python csv.reader raised Error("line contains NUL"). The numeric-only control produced four rows with four fields each and parsed normally. Evidence: target CSV (SHA-256 5901b9496da3d82603918a4a76c5647960952b967cce5a699d8e21a9d48d9fe6), numeric control CSV (SHA-256 57d0ba7cabd1ef1bc912a639a830b9d01edad1f17b82cb6917a27f50b9e3b90e), source VTPs, driver and complete log.

- Affected Workflow and User Impact:

  CSV exports of point clouds with char fields can become malformed and fail to reload or parse, losing row alignment and values. This was observed through ParaView SaveData with actual XMLPolyDataReader input; the GUI Save Data dialog was not driven.

- Reproducibility:
  Consistently reproducible

### BUG-018: Generated Python state fails to replay a configured vector Threshold

- Environment and Preconditions:

  Use the Ubuntu VM and fixed ParaView 6.2.20260928 pvpython. The archived generator constructs Wavelet -> Calculator(Coords=coords) -> Threshold using POINTS/Coords Magnitude and bounds 0..5. After an explicit Calculator update, the live pipeline is valid and yields 304 cells. The Python state is generated by the installed paraview.smstate.get_state() from that live pipeline.

- Steps to Reproduce:

  1. Run archived generated_threshold_state_22635.py on fixed pvpython; preserve its exact generated-threshold-state-22635.py and generator log.
  2. In a fresh pvpython process execute that exact generated state, capture the complete generated-threshold-replay-22635.log, and inspect the SelectedComponent assignment.
  3. As a diagnostic control, replay generated-threshold-state-control-22635.py, which differs only by adding calculator1.UpdatePipeline() before Threshold construction and restoring LowerThreshold=0.0 after its generated Set call; compare completion and cell count.

- Expected Behavior:

  A Python state generated from a valid live pipeline should execute in a fresh process and recreate the vector Threshold with Magnitude selected and its 0..5 bounds, yielding the same 304 cells.

- Basis for Expected Behavior:

  The fixed runtime generated the state from its own live 304-cell pipeline. The source issue reports generated Python state needing an inserted Calculator update before a downstream Threshold can accept Magnitude. A diagnostic two-line edit to the emitted state makes replay complete and restores 304 cells; the second line also restores the separately omitted lower bound, so no independent bug is counted for that omission.

- Actual Behavior:

  In the observed run, a fresh process replay of the unedited generated state failed at line 27 with ValueError: Magnitude is not a valid value for attribute SelectedComponent and exited 1. The generated file places Threshold.Set(SelectedComponent='Magnitude') immediately after Calculator.Set without updating the calculator (generated file SHA-256 0c164bd05affc3b79e49a2ff94be95a5c59ddad0df3387abc9327f4b74365c3c; replay log SHA-256 6e7328b62285c4c942e62a199f86af435fefc541188376f22cb62004cf010ec7). The two-line diagnostic edit completed with Magnitude, lower 0.0, and 304 cells (control log SHA-256 91be0b364100dbbaa11b6abd575883a7e6c3e04e5294f33751e835f1b3a62a60).

- Affected Workflow and User Impact:

  Users exporting a Python state for a vector Calculator followed by Threshold cannot replay the generated state, so the pipeline fails before data is restored. This covers actual fixed-version state generation and fresh-process replay through supported pvpython interfaces; the GUI Save State dialog was not driven.

- Reproducibility:
  Consistently reproducible

### BUG-019: StringListDomain retains stale choices when its plugin returns an empty list

- Environment and Preconditions:

  Use fixed ParaView 6.2.20260928 pvpython. Load the archived Python source plugin, which defines a StringListDomain backed by an information-only GetList property. It initially returns A/B/C, then D/E/F, then an empty list.

- Steps to Reproduce:

  1. Run archived dropdown_domain_22758.py with dropdown_plugin_22758.py on the fixed pvpython.
  2. Inspect the initial List.Available choices and select A; call UpdatePropertyInformation to refresh the plugin domain.
  3. Select B and then D, refreshing each time; compare the plugin GetList printout with List.Available.

- Expected Behavior:

  After GetList returns [], the drop-down domain should remove the D/E/F choices and retain only its optional select-entry placeholder.

- Basis for Expected Behavior:

  The domain is declared as dependent on GetList. Its first nonempty update correctly replaces A/B/C with D/E/F; the original issue documents that an empty return should clear the list and shows a VTK string-array workaround.

- Actual Behavior:

  In the observed run, the plugin printed GetList=[] at counters 3 and 4, but the actual StringListProperty.Available remained [<Select entry>, D, E, F]. The earlier nonempty update had refreshed correctly from A/B/C to D/E/F. Evidence: dropdown-domain-22758.log (SHA-256 60839662fd9c51c4967334a372711a0e18028dac352f42aea57b9ce683acd75f) and both archived exact scripts.

- Affected Workflow and User Impact:

  A dynamic Python-plugin drop-down presents choices that no longer exist, allowing users to select stale values. This was checked through ParaView plugin and server-manager property interfaces; the desktop Qt combo box was not driven.

- Reproducibility:
  Consistently reproducible

### BUG-020: SaveScreenshot reports success when the destination directory does not exist

- Environment and Preconditions:

  Use fixed ParaView 6.2.20260928 pvpython on Ubuntu. Show a Sphere in a 320x240 RenderView. The control path is an existing verification directory; the target path has a deliberately nonexistent child directory.

- Steps to Reproduce:

  1. Run archived screenshot_missing_dir_22445.py with the fixed pvpython.
  2. Call SaveScreenshot for screenshot-control-22445.png in the existing directory and verify the file exists.
  3. Call SaveScreenshot for missing-parent-22445/screenshot.png without creating its parent; compare the return value, file existence and writer stderr.

- Expected Behavior:

  A screenshot save that cannot open its destination should report failure to the caller, or produce the requested file; a successful return with no image is misleading.

- Basis for Expected Behavior:

  The same SaveScreenshot call returns True and produces a valid PNG at the existing path. The target parent is absent, and vtkPNGWriter reports that it cannot open the requested file. The source issue identifies misleading feedback for this exact missing-directory condition.

- Actual Behavior:

  In the observed run, the control returned True and produced a PNG, while the missing-directory call also returned True although no file existed. stderr said vtkPNGWriter: Unable to open file. Evidence: screenshot-missing-dir-22445.log (SHA-256 ac9b45719798832d31ac49f16046704f4c3e14c15ac53ca91fced2790ed24eff), control PNG, and exact script. This is the observed false-success variant; the source issue described a different misleading error string.

- Affected Workflow and User Impact:

  Automation can treat a failed screenshot export as successful and continue without a required image. The actual supported SaveScreenshot interface was tested; the GUI save dialog was not driven.

- Reproducibility:
  Consistently reproducible

### BUG-021: Composite-array where recursion leaves a Programmable Filter without its computed array

- Environment and Preconditions:

  Use ParaView 6.2.20260928 fixed pvpython on the Ubuntu VM. The archived driver creates two FastUniformGrid sources and groups them into a vtkMultiBlockDataSet. Its ProgrammableFilter copies the input, applies paraview.vtk.numpy_interface.algorithms.where(X > 0, X, 0) to point array X, and appends Xpos. A single FastUniformGrid is the matched control.

- Steps to Reproduce:

  1. Run archived composite_where_21164.py with /opt/swe-gui/app/bin/pvpython; inspect the complete composite-where-21164.log.
  2. Compare the single-grid control output class, where result type, and Xpos array to the grouped two-grid target under the same ProgrammableFilter script.
  3. Fetch the target output and check Xpos on both blocks after the logged traceback.

- Expected Behavior:

  The three-argument where operation should return a usable array for each composite block so Xpos can be appended, as it can for the single-grid control.

- Basis for Expected Behavior:

  The source issue provides this same algorithms.where(X > 0, X, 0) composite workflow and identifies the composite wrapper defect. Both blocks contain numeric point array X; the same filter script produces Xpos on the single-grid input. Composite data arrays are accepted by the advertised numpy interface.

- Actual Behavior:

  In the observed run, the single-grid control produced a numpy.ndarray and Xpos on 9,261 points. On the grouped input, algorithms.where repeatedly re-entered its composite override and raised RecursionError: maximum recursion depth exceeded in comparison; both fetched blocks lacked Xpos. The full 116,264-byte stderr/stdout log is archived (SHA-256 e15f2cc2d85c9e5694c2f0dad2431504ddc8c841391b71d6ae9f793b6951dd61) with the exact driver (SHA-256 15e2c4ab9593fcb58181fdb61262c7019af263d8ee869594366d757fa83e82f5).

- Affected Workflow and User Impact:

  A Programmable Filter expression that works on a single image fails after Group Datasets, so a computed field disappears from every block without the pipeline yielding the requested values. The fixed supported pvpython interface was exercised.

- Reproducibility:
  Consistently reproducible

### BUG-022: Glob with rootDir returns paths outside the matching directory

- Environment and Preconditions:

  Use the fixed ParaView 6.2.20260928 pvpython on the Ubuntu VM. The archived driver creates can_0.cgns, can_1.cgns, and other.cgns under /home/qa/output/verification/glob-root-22570. The files are placeholders because this check concerns path discovery, before any CGNS parsing.

- Steps to Reproduce:

  1. Run archived glob_root_22570.py with /opt/swe-gui/app/bin/pvpython.
  2. Call paraview.util.Glob(path="can_*.cgns", rootDir=<the existing fixture directory>); inspect every returned path with Path.exists().
  3. Call Glob with the same absolute directory included in path as a control, and with a nonmatching pattern as a negative control.

- Expected Behavior:

  Glob should return paths to the two files found under rootDir, so the documented Glob(..., rootDir=...) result can be passed to OpenDataFile. It should not return paths under the filesystem root.

- Basis for Expected Behavior:

  The selected runtime paraview.util.Glob docstring says rootDir sets the directory from which the relative path is defined and the function returns matching files. The source issue gives the same rootDir-to-OpenDataFile use case. The absolute-pattern control finds the same two actual files with usable paths.

- Actual Behavior:

  In the observed run, the rootDir target found two names but returned /can_0.cgns and /can_1.cgns; neither path exists. The absolute-pattern control returned both existing files under the fixture directory. The complete log is glob-root-22570.log (SHA-256 2957a1c5c278b3104bb510979eb52a682c9d96c3b26454e0a23ae1116711bcc1), and the exact driver is glob_root_22570.py (SHA-256 2d6e9dd24e6d010e9aa845628adc422597449675a05473594e2d456bcdebc423).

- Affected Workflow and User Impact:

  A pvpython workflow that uses the documented rootDir argument to enumerate a file series receives nonexistent paths and cannot load those files through OpenDataFile. This is a supported-interface path-discovery check; neither real CGNS parsing nor desktop GUI loading was tested.

- Reproducibility:
  Consistently reproducible

### BUG-023: Point Data to Cell Data segfaults after disabling Process All Arrays with categorical conversion on

- Environment and Preconditions:

  Use fixed pvpython on the Ubuntu VM. The driver creates Sphere with point Normals and a Calculator value array, then applies Point Data to Cell Data with ProcessAllArrays and CategoricalData enabled. The first update succeeds with 96 cells.

- Steps to Reproduce:

  1. Run point_to_cell_categorical_23429.py categorical-target with unbuffered fixed pvpython in a separate process.
  2. After the successful first update, the driver sets ProcessAllArrays=0 and calls UpdatePipeline again.
  3. Run noncategorical-control in a fresh process; it changes only CategoricalData to 0 before the second update.

- Expected Behavior:

  Changing the exposed array-selection mode should either produce valid output or report a recoverable configuration error; it should not terminate ParaView. The noncategorical control continues to produce 96 cells.

- Basis for Expected Behavior:

  The issue specifies the same GUI property sequence. The input is valid and the first categorical update succeeds. The matched noncategorical control completes the mode switch and second update on identical arrays.

- Actual Behavior:

  In the observed run, the target logged two point arrays, 96 control cells, and before_target_update, then SIGSEGV at a null address and exit 139. The noncategorical control logged after_target_update=96 and exit 0. Target log SHA-256 fb4af7f1303d9f75d387b4ed5aaf1f0ee293d885a587b8aeedcf07bc06cbe195; control 90c3442c1795c0bb576e1c031dd49a2b357ce43e3ddbdae11b6e35c99862a82b; driver ee7148c0989516d85da2c2e99db0dd6a443d8cc18eaa716d8acaab7b40154154.

- Affected Workflow and User Impact:

  A user switching from all arrays to selected arrays while categorical conversion is enabled loses the ParaView process and the unsaved session. This was reproduced through the supported filter interface.

- Reproducibility:
  Consistently reproducible

### BUG-024: Annotate Global Data offers a child-block field that its filter cannot read

- Environment and Preconditions:

  Use fixed pvpython on the Ubuntu VM. The archived driver writes a valid one-block VTM: root FieldData has double RootValue=42 and its sphere block has double ChildValue=17. Both are confirmed after readback. The paired VTP file must remain beside the VTM in its archived subdirectory.

- Steps to Reproduce:

  1. Run annotate_global_23419.py with fixed pvpython, or stage both archived VTM and its child VTP under the driver's verification path.
  2. Inspect AnnotateGlobalData.SelectArrays.Available, then select RootValue and fetch its output table.
  3. On the same reader select ChildValue, which the domain also advertises; fetch its table and inspect the error log.

- Expected Behavior:

  Every field shown as selectable should be readable by Annotate Global Data, or the filter should exclude fields it cannot access. Selecting ChildValue should not yield an error annotation when the source contains that value.

- Basis for Expected Behavior:

  The source issue explicitly describes root and child FieldData choices shown together even though the filter reads only one location. Fixed-build readback confirms RootValue=42 and ChildValue=17; the same filter successfully annotates the root field.

- Actual Behavior:

  In the observed run, both fields appeared in Available. RootValue produced "Value is:      42". ChildValue logged Failed to locate array and produced "(error)" despite being present in the child. Full log SHA-256 2dec10f5fe101e54d355e37f886e4b276e9bdc51fbc6e4f2cc69f60ad0b24afb; driver 8b4f23cc1ba8693c4d5be12b8fb560f1478b41d2ad4d9e89e491f99e3fbea69d.

- Affected Workflow and User Impact:

  Users can select a visible composite FieldData option but receive an error instead of its value in an annotation. This is a supported-interface check of the same domain and filter used by the GUI; the GUI dropdown was not separately clicked.

- Reproducibility:
  Consistently reproducible

### BUG-025: Stream Tracer with OBB Tree locator crashes on valid unstructured vector data

- Environment and Preconditions:

  Use fixed pvpython on the Ubuntu VM. The exact driver builds Wavelet, Random Attributes with point vectors, and Append Datasets. Fetch confirms a vtkUnstructuredGrid with 9,261 points, 8,000 cells, and a RandomPointVectors array.

- Steps to Reproduce:

  1. Run stream_obb_23431.py default-control with the fixed pvpython; verify JumpAndWalkCellLocator completes and yields streamlines.
  2. Run stream_obb_23431.py obb-target in a fresh process; it changes only StreamTracer.CellLocator to OBB Tree Cell Locator.
  3. Compare the pre-update input invariant and process result in the archived logs.

- Expected Behavior:

  The OBB Tree locator should trace valid unstructured-grid vectors without crashing, as the same pipeline does with the default locator.

- Basis for Expected Behavior:

  The source issue gives this Wavelet/Random Attributes/Append Datasets/Stream Tracer sequence. The input and vectors are valid, and the matched default-locator run generated 148,101 output points and 1,975 cells with exit 0.

- Actual Behavior:

  In the observed run, the OBB target confirmed the same input and locator=OBBTree, then crashed during UpdatePipeline with SIGSEGV and exit 139; the stack includes vtkOBBTree::ComputeOBB and BuildTree. Target log SHA-256 2bed3d2bc5e737cfd409996d7877d2cb08412f40c69b427b10b20cc7cc8e008d; control 088a978163b8d0b9dc1d422e638513dce4ed22697d812ce9f455cf8a84751ee1; driver ead9192d8d62b212f55407987f0970d921d00de9a0e66b578eacbceb1a1920aa.

- Affected Workflow and User Impact:

  Choosing the OBB Tree locator for a valid vector field terminates the ParaView computation and loses the current process. This was tested through the supported filter interface; desktop controls were not clicked.

- Reproducibility:
  Consistently reproducible

### BUG-026: VTKHDF external time-step export writes a main file that cannot be read back

- Environment and Preconditions:

  Use fixed pvpython on the Ubuntu VM. The driver creates a small Delaunay3D unstructured grid, Generate Time Steps at 0/1/2, and Spatio Temporal Harmonics. The archived VTKHDF main and step files remain together in one directory.

- Steps to Reproduce:

  1. Run vtkhdf_external_time_23411.py with fixed pvpython; write all three time steps once with SplitByTimeSteps=0 and once with SplitByTimeSteps=1.
  2. Confirm the internal control reads back time values 0/1/2. Confirm the external target writes its main file plus _0/_1/_2 step files.
  3. Open the external main file again in a fresh pvpython process and inspect TimestepValues, cell count, and reader diagnostics.

- Expected Behavior:

  The main external-time-step VTKHDF file should reference its step files and reload as a three-step unstructured dataset. The selected runtime writer property explicitly describes this main-file reference behavior.

- Basis for Expected Behavior:

  The source issue uses Write All Time Steps and External Time Steps together. The fixed-build SplitByTimeSteps help says each time step is written to its own file and referenced by the main file. The same source without splitting reloads with all three times.

- Actual Behavior:

  In the observed run, the internal control file reloaded with times [0,1,2]. The external writer created a main file and three step files, but reading the main file reported missing /VTKHDF/NumberOfPoints, no time values and zero cells. A fresh-process read repeated the failure. Full initial log SHA-256 26ee3d72c958661ddbf239f6fe0e98eed4fc0a5fa8aac962dccc03aa154012ca; fresh read 826537370a08c0f073d61fb182d9db311408af71f32cd449a47ad791026f56f3; driver 56ac6f31f8b6280c7684145e0a6e894d3a709e90b2db1618bcedc1b52b282672.

- Affected Workflow and User Impact:

  A user selecting external time-step files for a VTKHDF export obtains files that the same ParaView build cannot reload as the intended time series. The supported writer/reader interface was tested.

- Reproducibility:
  Consistently reproducible

### BUG-027: Changing representation in the GUI resets a custom color legend component title

- Environment and Preconditions:

  Use the actual ParaView 6.2.20260928 desktop on the Ubuntu VM. The archived setup script is executed in its GUI Python Shell. It creates Wavelet and Calculator with the three-component PositionVector=coords array, shows the magnitude color legend, and sets ComponentTitle to CUSTOM COMPONENT. The title is set through the GUI shell; the Color Legend Properties dialog was not used.

- Steps to Reproduce:

  1. In the desktop Python Shell, run gui_legend_setup_23446.py to create and show the colored Calculator output; confirm its setup log says component_title='CUSTOM COMPONENT'.
  2. Run gui_legend_exact_23446.py prepare on the desktop. It selects Surface in the GUI representation menu, assigns CUSTOM COMPONENT through the GUI Python Shell, and captures gui-legend-exact-before-23446.png.
  3. Run gui_legend_exact_23446.py target. It selects Surface With Edges from the actual GUI representation menu and captures gui-legend-exact-after-23446.png. Read the legend text and run the archived GUI property recorder.
  4. For a component-level control, run legend_component_23446.py with fixed pvpython; it uses the same array, title, and Surface-to-Surface With Edges change without the GUI menu.

- Expected Behavior:

  Changing only the displayed representation type should preserve the user-defined Component Title while the colored array and magnitude component remain the same.

- Basis for Expected Behavior:

  The issue gives this precise Surface-to-Surface With Edges reproducer. In both GUI screenshots the colored array remains PositionVector and the component selection remains Magnitude; the fresh fixed-build pvpython control preserves CUSTOM COMPONENT through the identical proxy representation change. The later linked MR 8011 explicitly describes preserving custom titles across representation changes, corroborating the intended behavior rather than serving as the sole basis.

- Actual Behavior:

  In the observed run, the fixed desktop showed Surface With Edges and the legend title had changed from CUSTOM COMPONENT in the before screenshot to Magnitude. The GUI property read at 09:10:44.662639Z confirmed component_title='Magnitude' and visible=1. The exact screenshot SHA-256 values are f3a8b37aa1fafcda5b681ef7e834b2b584ffa94f7ce32a96baac387672a7604f (before) and 323ad5a8add05d0cbcce380227224f5635915795f46871e9c9576c9f81f8ccdf (after); the property log is 0012ecaa7be1f2936bd6efdcdaf0a2ff670759faa98784126e82b93211fd9ff8. The independent pvpython control retained CUSTOM COMPONENT after the same representation change (log SHA-256 a8ba90b48be6aba05e85ba39cf2f5c07ba80c34f8527b0100626c42c645a71c8).

- Affected Workflow and User Impact:

  A user who customizes a legend component title can lose that annotation when changing a representation in the desktop UI, making saved figures display the generic Magnitude label. This confirms the actual GUI representation-menu path with a shell-set custom title.

- Reproducibility:
  Consistently reproducible

### BUG-028: Saving Python Calculator image data as MHD writes an empty payload

- Environment and Preconditions:

  Use ParaView 6.2.20260928 at fixed commit dab9405d4862f6d35958fc906e76ab47cc4db214 on the Ubuntu VM. The archived pvpython driver uses a built-in Wavelet with 9,261 points and nonzero RTData, a writable local output directory, and Python Calculator in Point Data mode with Copy Arrays off.

- Steps to Reproduce:

  1. Run pass_data_batch.py 0142 with the fixed pvpython. It applies Python Calculator using inputs[0].PointData["RTData"], then saves the result as pass-image-0142.mhd and reopens it.
  2. Check the pre-export Calculated range, the saved .mhd and .zraw files, and the reloaded scalar range.
  3. Run pass_data_batch.py 0142-control in a fresh process to save and reopen the original Wavelet in the same MHD format; compare its range and payload size.

- Expected Behavior:

  Saving the nonzero Python Calculator image as MHD should preserve its point values when reopened, as direct Wavelet export does.

- Basis for Expected Behavior:

  The issue reports this exact Python Calculator identity-expression and MHD round trip. The target has nonzero values before saving, and the matched Wavelet direct-export control retains the same RTData range after reopening.

- Actual Behavior:

  In the observed run, the target had Calculated range (37.35310363769531, 276.8288269042969) before SaveData, but its MHD companion .zraw was zero bytes and reopened MetaImage had range (0, 0). The fresh direct-Wavelet control reopened with range (37.35310363769531, 276.8288269042969) and a 18,921-byte .zraw. Target log SHA-256 9eaa974a76d68308e7a6675f22e57a727aa67036ba1d0655c25492209f95d500; control log 7a412cc0b842dc90dc0f4ae238d7e7b5eae765cb0597c64ec110f5a083f3f02c; driver 715dde7aa2e0a53427e6945af0db3f8b9a0ac1377a611ffa236e03585fd7ba84.

- Affected Workflow and User Impact:

  Saving processed image data for later analysis silently produces an unreadable or zero-valued MHD payload, losing the computed values. The supported writer/reader interface was tested.

- Reproducibility:
  Consistently reproducible

### BUG-029: Auto Apply makes the Properties search field lose focus after its first character

- Environment and Preconditions:

  Use the actual ParaView 6.2.20260928 desktop at fixed commit dab9405d4862f6d35958fc906e76ab47cc4db214 on the Ubuntu 22.04/Xorg VM. A built-in Sphere is applied and selected in Pipeline Browser. The original issue describes Windows 11 / 6.2-RC2; this report documents the observed Ubuntu route.

- Steps to Reproduce:

  1. Open Edit > Settings > General and enable Auto Apply; confirm the checked option, then create and apply a Sphere.
  2. Click the Properties search field once and type Radius without clicking again. The archived run used xdotool type --clearmodifiers --delay 400 Radius.
  3. Inspect the search text. Reopen Settings, turn Auto Apply off, confirm it is unchecked, clear the field, and type the same Radius string at the same delay.

- Expected Behavior:

  The Properties search field should retain keyboard focus while filtering so all typed characters appear, regardless of Auto Apply setting.

- Basis for Expected Behavior:

  Issue 23413 identifies focus loss for each character under Auto Apply as the regression. With the same selected Sphere and the same input sequence, the fixed-build Auto Apply-off control accepts the entire word and leaves the caret in the field.

- Actual Behavior:

  In the observed run, the Auto Apply-on target screenshot showed only R after typing Radius; the matching Settings screenshot confirms Auto Apply was checked. At 12:14:42.067288Z the Auto Apply-off control screenshot showed Radius with the caret, and its Settings screenshot confirms the option was unchecked. Target image SHA-256 b45368dfaaa9b88e6735f179025e7f6ca72461869d5e0773ff80d223cf64f1d3; control image 3d610db37fa02a348f8f09feee7a676f14a77ff85fce045ebbd9a5ef3fba3358.

- Affected Workflow and User Impact:

  With Auto Apply enabled, users cannot type a multi-character Properties query continuously; they must repeatedly refocus the search field. The actual desktop GUI path was exercised with a built-in source.

- Reproducibility:
  Consistently reproducible

### BUG-030: Camera Undo after the +X view-direction button restores an unrelated camera position

- Environment and Preconditions:

  Use the actual ParaView 6.2.20260928 desktop at fixed commit dab9405d4862f6d35958fc906e76ab47cc4db214 on the Ubuntu 22.04/Xorg VM. Create and apply a built-in Sphere in Render View. The toolbar tooltip identifies the clicked button as Set view direction to +X.

- Steps to Reproduce:

  1. Drag in Render View to move the Sphere camera to a recognizable oblique view and capture that view.
  2. Click the +X view-direction toolbar button, then invoke Edit > Camera Undo with Ctrl+B. Compare the result with the oblique view immediately before the button.
  3. For a normal control, click Reset Camera Closest, drag the camera without using a direction button, invoke the same Ctrl+B, and compare the reset and undo views.

- Expected Behavior:

  Camera Undo should restore the immediately preceding camera view after a toolbar direction change, just as it restores the pre-drag view in the ordinary camera control.

- Basis for Expected Behavior:

  Issue 23452 gives the exact move-camera, +X toolbar, Camera Undo sequence. The fixed desktop normal control shows Camera Undo returning the Sphere to its reset framing when no view-direction button intervenes.

- Actual Behavior:

  In the observed run, the Sphere was centered in an oblique view. After clicking +X it was centered front-on; Camera Undo at 12:18:38.036208Z instead placed the object almost entirely above the render viewport, with only magenta geometry at the top. In the control at 12:20:08.936806Z a normal drag changed the view and Camera Undo at 12:20:11.328823Z returned to the reset camera framing. The target after-undo screenshot SHA-256 is 84e6d756643b1769a3775b1dc91bc45d9e2b64c9c9f229a3b130e7dd1c1c5c28; the pre-button view is cb6a8168dbc29a74554abf1acb50af1ea351e5794678ca71d557bc67abddf0b2.

- Affected Workflow and User Impact:

  A user who changes camera orientation with the +X toolbar button cannot rely on Camera Undo to recover the previous framing; the scene can leave the viewport. This was tested in the actual desktop GUI.

- Reproducibility:
  Consistently reproducible

### BUG-031: Contour on a 2D Mandelbrot result drops the Calculator point array

- Environment and Preconditions:

  ParaView 6.2.20260928 at fixed commit dab9405d4862f6d35958fc906e76ab47cc4db214 on the Ubuntu 22.04/Xorg VM. The test uses the installed pvpython supported filter interface. No desktop coloring-menu interaction was performed.

- Steps to Reproduce:

  1. Create the built-in Mandelbrot source and update it; confirm 63,001 points and the Iterations point array.
  2. Apply Calculator with ResultArrayName=Result and Function=Iterations*coordsY. Fetch its output and confirm Result exists with range [-103, 103].
  3. Apply Contour to the Calculator output with ContourBy=[POINTS, Iterations] and Isosurfaces=[50]. Fetch the nonempty output and inspect its point arrays.
  4. For a normal control in the same fixed build, use Wavelet -> Calculator(Result=RTData*2) -> Contour(RTData=100), then inspect the output arrays.

- Expected Behavior:

  Contour should carry the valid Calculator Result point array onto its generated geometry, so downstream coloring or filters can use it.

- Basis for Expected Behavior:

  The complete source body of ParaView issue 12530 gives this exact Mandelbrot, Calculator and Contour sequence and identifies missing Result as the failure. The fixed-build Wavelet control shows that Contour normally retains a Calculator-created Result array.

- Actual Behavior:

  In the observed run, Calculator output contained Iterations and Result, with Result range (-103.0, 103.00000000000003). Contour produced 1,961 points but only Iterations remained in point data; Result was absent. The Wavelet control produced 1,654 contour points with Result, RTData and Normals retained. The decisive script and raw log are pass_simple_filters.py and pass-simple-0107.log.

- Affected Workflow and User Impact:

  Users contouring a 2D Mandelbrot-derived field lose a computed point array needed for coloring and later processing. This is a supported-interface output observation.

- Reproducibility:
  Consistently reproducible

### BUG-032: Grouped PVTI series retains the first image extent at later timesteps

- Environment and Preconditions:

  ParaView 6.2.20260928 at fixed commit dab9405d4862f6d35958fc906e76ab47cc4db214. Run the archived public-runtime pvpython locally on an Ubuntu 22.04.5 host with test TBB/Open MPI/PMIx libraries. The script writes two one-piece PVTI images: output_00 has extent 0..2 on each axis and FrameValue=1; output_01 has extent 0..4 and FrameValue=2. No external fixture is needed. Nonfatal MPI component warnings are retained in the logs.

- Steps to Reproduce:

  1. Run archived local_pvti_series_0372.py with the fixed pvpython; it creates the two PVTI/VTI pairs using vtkXMLPImageDataWriter.
  2. Open both PVTI paths together with OpenDataFile and confirm TimestepValues=[0,1]. Fetch the grouped reader at each time and record extent, bounds, point count and FrameValue range.
  3. Open output_01.pvti separately and fetch it as a matched last-frame control. Compare its geometry with the grouped reader at time 1.

- Expected Behavior:

  At time 1, the grouped reader should expose the second file's 0..4 extent, 0..4 bounds and 125 points, matching the individually opened second file.

- Basis for Expected Behavior:

  The second PVTI/VTI fixture contains the larger image, and its independent reader returns 0..4 extent and 125 points. The grouped reader recognizes both times and switches FrameValue from 1 to 2, so time 1 does select the second frame's data. The complete issue 17732 describes this same grouped-versus-individual extent difference.

- Actual Behavior:

  In the observed run, the grouped reader at time 0 returned extent 0..2, 27 points and FrameValue=1. At time 1 it returned FrameValue=2 but still extent 0..2, bounds 0..2 and 27 points. Opening output_01.pvti alone returned extent/bounds 0..4, 125 points and FrameValue=2. Evidence: local-pvti-series-0372.log (SHA-256 138e454f42feccf078515b834eed16e95e52897bb166d20c17c74ff7176cf6e3), local-pvti-series-0372-repeat.log (SHA-256 4316926a5f809ff52db80c311d55b6d2a265a9d5d5c1debd9cfde628c4f70a92), the archived generator and four generated files.

- Affected Workflow and User Impact:

  A grouped time series can report updated scalar values while retaining an earlier frame's geometry, so later frames are spatially incomplete. This was observed through the supported reader interface.

- Reproducibility:
  Consistently reproducible

- Additional Observation:
  The plain-VTI XMLImageDataReader variant uses fixed ParaView 6.2.20260928 on Ubuntu 22.04.5. Two generated frames had extents 0..2 and 0..4 and FrameValue 1 and 2. Grouped OpenDataFile exposed times 0 and 1; at time 1 the value became 2 but extent stayed 0..2 with 27 points. Opening the second frame alone returned 0..4 and 125 points. The ordinary VTI-series route shows the same result. Nonfatal local runtime warnings remain in the logs.

### BUG-033: Default Contingency Statistics on a single-attribute Wavelet aborts the process

- Environment and Preconditions:

  ParaView 6.2.20260928 at fixed commit dab9405d4862f6d35958fc906e76ab47cc4db214, using its archived public-runtime pvpython on Ubuntu 22.04.5 with test libraries. The target is a default Wavelet with one point array, RTData; a reduced 27-point Wavelet is also tested. ContingencyStatistics selects only RTData by default. No external fixture is needed.

- Steps to Reproduce:

  1. Run archived local_pass_batch65.py contingency with the fixed pvpython; it creates default Wavelet and updates default ContingencyStatistics. Observe process exit and stack.
  2. Run contingency_preflight to record the reduced Wavelet's 27 points, sole RTData array and the filter's default VariablesofInterest=[RTData]. Run contingency_small twice to exercise that reduced target.
  3. For a normal control, run contingency_pair: create a small Wavelet, add Calculator Results=RTData*2, set VariablesofInterest=[RTData,Results], and update the same filter.

- Expected Behavior:

  A filter that requires an attribute pair should reject a single selected variable with a recoverable validation error; it should not terminate pvpython.

- Basis for Expected Behavior:

  The full ParaView issue 18495 states that Contingency Statistics needs pairs and reports a crash when applied to the default single-attribute Wavelet. The fixed-build two-variable control completes and returns a statistical partitioned dataset, confirming the executable and filter can work with a valid pair.

- Actual Behavior:

  The default-Wavelet target process exited 134; its crash log was last written at 2026-11-19T16:23:04.321074Z. A reduced 27-point target also exited 134. The C++ exception varied between std::bad_alloc and std::length_error, but each stack includes vtkContingencyStatistics::Learn. The preflight confirmed only RTData selected; the explicit two-variable control returned vtkPartitionedDataSetCollection with four partitioned datasets and exited zero. Evidence: local-pass-batch65-contingency.log (SHA-256 4324c8e5aab05340dc7ecfb20f23d53718c457f1bda3170862bb2b2c890a4eb6), the archived small-target, preflight and control logs.

- Affected Workflow and User Impact:

  Applying the default filter to a common source ends the scripting process instead of allowing the user to correct its selected variables.

- Reproducibility:
  Consistently reproducible

### BUG-034: Empty trailing CSV header aborts the fixed runtime while a named header loads

- Environment and Preconditions:

  ParaView 6.2.20260928 at fixed commit dab9405d4862f6d35958fc906e76ab47cc4db214, using its archived public-runtime pvpython on Ubuntu 22.04.5 with test libraries. The source-matched target is a 23-byte UTF-8 text file with rows 'a,b,c,', '0,1,2,3' and '4,5,6,7'. A 24-byte control differs only by naming the fourth header 'd'.

- Steps to Reproduce:

  1. Run archived local_pass_batch77.py csv target with the fixed pvpython in a separate process. It writes the exact three-line target text and passes it to CSVReader, then attempts to fetch the table and create a SpreadSheetView.
  2. Run local_pass_batch77.py csv control in a fresh process with the same rows and named fourth header. Compare process exits, table rows and view creation.

- Expected Behavior:

  An empty header name should be handled or rejected with a recoverable diagnostic; opening the CSV must not terminate the application process. The named control should produce a two-row table.

- Basis for Expected Behavior:

  The full ParaView merge request 3570 explicitly identifies this three-line file as a crash input when a column has no name description. The matched named-column file loads in the fixed runtime, isolating the header condition.

- Actual Behavior:

  The target process aborted with exit 134 and std::logic_error 'basic_string::_M_construct null not valid' while processing the source-matched CSV; no final table or view result was emitted. The named-header control exited zero, fetched two rows with columns a,b,c,d, and created a SpreadSheetView. The latest target log was written at 2026-11-19T17:03:23.060900Z. Evidence: local-pass-batch77-csv-target-final.log (SHA-256 86a940b4f3a3f9f1cd8ba13943c0bded31400ecbfc83d34289b7e5b6869a815b), local-pass-batch77-csv-control.log (SHA-256 9a77ec772727f7c31f82155387470b1fec4e25987cefc2de7c4b8cd5b9fff6a8), archived script and both exact inputs.

- Affected Workflow and User Impact:

  A malformed but common CSV header can terminate a supported data-loading script rather than letting the user repair the header. The original desktop File Open and Spreadsheet View interaction was not separately observed, so this report is limited to the fixed supported-interface crash.

- Reproducibility:
  Consistently reproducible

### BUG-035: Raw ImageReader aborts when a valid raw volume uses a nonzero extent origin

- Environment and Preconditions:

  Use fixed ParaView 6.2.20260928 pvpython on Ubuntu. The archived raw-extent-23080.raw is a 60-byte 4x3x5 unsigned-char image containing values 0 through 59. Configure ImageReader with FileDimensionality=3, Dimensions=[4,3,5], DataScalarType=unsigned char, and vary only MinimumIndex X. Additional inputs are 64-byte 4x4x4 and 36,962,304-byte 512x512x141 unsigned-char volumes on Ubuntu 22.04.5. Use the fixed MPI-capable binary directly for these inputs.

- Steps to Reproduce:

  1. Run archived raw_extent_23080.py 0 with the fixed pvpython; inspect the 60-point control image and exit status.
  2. Run the same script as a separate process with argument 1, corresponding to X extent 1..4; inspect stderr and exit status.
  3. Optionally run argument -1, corresponding to X extent -1..2, as a second nonzero variant.
  4. Run archived local_pass_batch66.py raw_zero/raw_one and raw_zero_small/raw_one_small in separate fixed-runtime processes; compare the zero-based controls to one-based MinimumIndex targets, including the UpdatePipeline-only target.

- Expected Behavior:

  Changing the image extent origin should relabel the same 4x3x5 samples without aborting the process; the data still has 60 bytes and 60 points.

- Basis for Expected Behavior:

  The reader exposes MinimumIndex separately from Dimensions, so a nonzero start is a supported extent setting. The source issue supplies the same 4x3x5 unsigned-char raw input and nonzero X extents. The zero-start control reads all values 0..59 with 60 points. Independent issue 18756 describes the same ImageReader MinimumIndex trigger for a one-based 512x512x141 volume.

- Actual Behavior:

  In the observed run, the X=0 control returned extent (0,3,0,2,0,4), 60 points, range 0..59, and exit 0. With MinimumIndex X=1, MPI reported MPI_ERR_ARG, called MPI_ABORT on rank 0, and pvpython exited 13. X=-1 produced the same abort. Evidence: raw-extent-status-23080.log (SHA-256 bf915d714889399df4fdf432557010e9d50b8c743a5e5909b66119f85b1ad3a1), the three stdout/stderr logs, raw input (SHA-256 0ddde28e40838ef6f9853e887f597d6adb5f40eb35d5763c52e1e64d8ba3bfff), and exact driver. A 512x512x141 one-based volume and two 4x4x4 one-based variants also exited 13 with MPI_ABORT/MPI_ERR_ARG; matching zero-based controls loaded 36,962,304 and 64 points. The UpdatePipeline-only variant aborted before Fetch. See local-pass-batch66-raw_one.log and the paired zero/small control logs.

- Affected Workflow and User Impact:

  Opening raw image data with a legitimate shifted index terminates the entire ParaView Python process instead of loading the image or reporting a recoverable validation error. The actual fixed-build ImageReader supported interface was checked; the desktop file dialog was not driven.

- Reproducibility:
  Consistently reproducible

### BUG-036: GUI Python Shell compatibility mode fails to resolve Reflect while pvpython resolves it

- Environment and Preconditions:

  Use the fixed ParaView 6.2.20260928 desktop GUI on Ubuntu 22.04.3/Xorg and its original /opt/swe-gui/app/bin/pvpython. The script compat_reflect_23084.py sets paraview.compatibility to 5.13 before importing Reflect, creates Reflect(Input=Sphere()), and updates it. The ordinary GUI control script uses the same compatibility setting but imports Sphere only.

- Steps to Reproduce:

  1. In the GUI, open View > Python Shell, press Run Script, and choose compat_reflect_23084.py; read the Python Shell output.
  2. Run the identical script in a fresh fixed pvpython process and record its cell count.
  3. Use GUI Python Shell Run Script with full_s_compat_control.py and record its ordinary Sphere cell count.

- Expected Behavior:

  The supported 5.13 compatibility alias for Reflect should resolve in the GUI Python Shell as it does in the same fixed runtime's pvpython; Run Script should create and update the proxy.

- Basis for Expected Behavior:

  The identical compatibility script succeeds in the fixed pvpython and creates 192 cells. The GUI Run Script path succeeds with the ordinary Sphere control, so the failure is specific to the compatibility proxy resolution rather than file selection or the shell itself.

- Actual Behavior:

  At approximately 2026-11-20T11:39:51Z, GUI Run Script printed ImportError: cannot import name 'Reflect' from paraview.simple. The same script in pvpython printed COMPAT_REFLECT_23084_CELLS 192; the GUI Sphere control printed GUI_RUN_SCRIPT_SPHERE_CELLS 96. The GUI target and control screenshots and current fixed-runtime command log are retained.

- Affected Workflow and User Impact:

  A user running a legacy ParaView Python script through the desktop Python Shell cannot load its Reflect compatibility proxy, although the same script runs from pvpython. This interrupts that GUI scripting workflow.

- Reproducibility:
  Consistently reproducible

### BUG-037: Default UpdatePipeline followed by Show executes a temporal filter twice at the same scene time

- Environment and Preconditions:

  Use original fixed ParaView pvpython on Ubuntu 22.04.3. The archived temporal_update_23440.py builds Wavelet -> GenerateTimeSteps([0,1]) -> ProgrammableFilter -> PointDatatoCellData. A probe prints each RequestData call. The scene and view are at time 0; separate processes run default and explicit-time modes.

- Steps to Reproduce:

  1. Run temporal_update_23440.py default-target with fixed pvpython; count PROBE_REQUEST_DATA lines before and after Show.
  2. In a fresh process run temporal_update_23440.py explicit-time-control, which calls last.UpdatePipeline(0.0) before the same Show and Render.
  3. Run full_s_temporal_diagnostic.py in default and explicit modes to inspect UPDATE_TIME_STEP on each RequestData request and the scene/view time.

- Expected Behavior:

  Updating the temporal source for the current time and then showing it without changing time should reuse that completed update rather than execute the same filter again.

- Basis for Expected Behavior:

  Both runs have scene/view time 0. The explicit-time control performs one RequestData at time 0, then Show does not request another update. The default route first omits the time key and Show immediately requests time 0, demonstrating that the public default call leaves avoidable work for Show.

- Actual Behavior:

  In the observed run, default UpdatePipeline logged one RequestData before Show and another during Show, while explicit UpdatePipeline(0.0) logged only one. A diagnostic confirmed the default requests were first has_time=0 and then has_time=1,time=0.0; explicit mode had only has_time=1,time=0.0. No memory or elapsed-time increase was measured.

- Affected Workflow and User Impact:

  A supported pvpython workflow that updates then displays a time-aware pipeline executes an additional ProgrammableFilter RequestData at the same scene time, repeating potentially expensive computation. This report is limited to observed execution count, not quantified performance or GUI behavior.

- Reproducibility:
  Consistently reproducible

### BUG-038: OpenFOAM reader substitutes a .orig backup value for the primary field

- Environment and Preconditions:

  Use the fixed ParaView 6.2.20260928 OpenFOAMReader in original pvpython on Ubuntu 22.04.3. The test one-cell case contains an alpha.water primary field with internalField uniform 1 and an alpha.water.orig backup with the same object header but internalField uniform 0. Both files are present in time directory 1; sim.foam is the case marker.

- Steps to Reproduce:

  1. Stage the archived one-cell polyMesh and copy the two archived 0/alpha.water files into a time-1 directory; open sim.foam using OpenFOAMReader, call UpdatePipeline(1.0), Fetch the first block and read its alpha.water cell value.
  2. Move only 1/alpha.water.orig outside the time directory and repeat the same read in a fresh pvpython process.
  3. Restore the .orig file and repeat the target read in another fresh process.

- Expected Behavior:

  The alpha.water output should reflect the primary alpha.water file's value 1 regardless of whether an .orig backup is present; the backup is a different filename.

- Basis for Expected Behavior:

  The primary and backup files differ only in filename and their uniform scalar values. The primary's object header names alpha.water, and removing only the backup makes the fixed reader return the primary value 1. A backup must not silently replace the named primary field.

- Actual Behavior:

  In the current fixed runtime, the reader listed alpha.water and alpha.water.orig but returned alpha.water=0 while the backup was present. Removing only the backup returned alpha.water=1; restoring it returned 0 again. The three completed reader commands, fixture and source issue are retained.

- Affected Workflow and User Impact:

  OpenFOAM users who retain .orig backups can visualize and analyze backup scalar values under the primary field name without a warning. The result is returned by the installed reader interface.

- Reproducibility:
  Consistently reproducible

### BUG-039: Second GUI client segfaults when joining a multi-client server with temporal data

- Environment and Preconditions:

  Use the fixed ParaView 6.2.20260928 GUI and pvserver on the Ubuntu 22.04.3/Xorg VM. Start pvserver --multi-clients --server-port=9090 without MPI. Client A is a GUI connected over localhost and has opened the archived PVD with two time points, 0 and 1, and two VTU frames. Client B is a separate fixed GUI process.

- Steps to Reproduce:

  1. Connect GUI client A to the multi-client server, open full-s-temporal.pvd from a path visible to the server, call UpdatePipeline and confirm TimestepValues [0.0,1.0].
  2. Launch another fixed GUI process and connect it to the same localhost:9090 session through its Python Shell; inspect client B's process exit and log.
  3. As a control, connect a fresh fixed pvpython client to the same live server, list the shared sources, then disconnect.

- Expected Behavior:

  A second GUI should join an existing multi-client session containing temporal data without crashing, as another supported client can join and inspect the shared source.

- Basis for Expected Behavior:

  The first GUI and server remained active, and the second pvpython client connected, observed PVDReader1, and disconnected cleanly. Thus the server/session and temporal input were usable; the failure is confined to the second GUI's join path.

- Actual Behavior:

  At approximately 2026-11-20T11:48Z, GUI client B PID 28183 died with SIGSEGV during Connect. Its native stack shows QStandardItemModel::indexFromItem followed by pqTimelineWidget::setAdvancedMode and pqTimeManagerWidget::updateWidgetsVisibility. The server logged a receive error after that client died. The pvpython control connected and listed PVDReader1. The first GUI and server stayed up.

- Affected Workflow and User Impact:

  A collaborator cannot join a running GUI multi-client session after a temporal source is loaded. The observed crash is in the desktop GUI client; the server and Python client did not crash in this test.

- Reproducibility:
  Consistently reproducible

### BUG-040: Properties panel wheel scrolling stalls over the Piece Distribution dropdown

- Environment and Preconditions:

  Use the fixed ParaView 6.2.20260928 desktop GUI on the Ubuntu 22.04.3/Xorg VM. Open the archived full-s-scroll-23443-group.vtpc, a two-block vtkPartitionedDataSetCollection generated from an ordinary two-cell VTU. Its reader Properties panel shows Assembly Selectors, Cell/Point Array Status, and the Piece Distribution dropdown. Keep the Properties pane short enough to have a vertical scrollbar, with no dropdown menu open.

- Steps to Reproduce:

  1. Open full-s-scroll-23443-group.vtpc in the GUI, select its reader, and leave the Properties pane at an intermediate scroll position where Piece Distribution is visible and further downward scrolling is possible.
  2. Without opening the menu, place the pointer over the Piece Distribution dropdown and send five downward mouse-wheel steps. Compare the pane position before and after.
  3. Reset the pane to the top by scrolling upward over the Properties label, then send five downward wheel steps over that label as a control. Also test the visible Assembly Selectors and Cell/Point Array Status rows with the same label-area control.

- Expected Behavior:

  Wheel scrolling over the closed Piece Distribution dropdown should move the surrounding Properties pane when it has more content below, as wheel scrolling over the adjacent label does.

- Basis for Expected Behavior:

  The same fixed GUI, reader, pane and wheel input move the Properties content when the pointer is over its label. The pane has a visible vertical scrollbar and more properties below the dropdown. The dropdown is closed, so the wheel action is a request to navigate the containing panel rather than to select a menu item.

- Actual Behavior:

  At approximately 2026-11-20T12:40:34Z, five downward wheel steps over Piece Distribution left the panel at the same position, while the label-area control moved it. The side-by-side target and control crops are archived. On the same fixture, five wheel steps over Assembly Selectors and Cell/Point Array Status did move the panel; this report claims only the dropdown dead zone, not a failure across every named widget in the source issue.

- Affected Workflow and User Impact:

  A user navigating a long reader Properties pane must move the pointer away from this dropdown before wheel scrolling works. This is a fixed-build desktop GUI observation for one ordinary composite fixture and this dropdown, not a claim about every ParaView dropdown or trackpad behavior.

- Reproducibility:
  Consistently reproducible
