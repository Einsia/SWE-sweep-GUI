# Bug QA Report

## Basic Information

- Software Under Test: OpenVSP
- Software Version: OpenVSP 3.53.0, pinned source commit a894bc009622e6bc67e5b4b82c2a22b22b7b221b; installed vsp SHA-256 11b32ac19a8eaf13eff0cb1ca4176a80a7acf5aa860002a17b6fdc87c9f74c55.
- Shared Test Environment: Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic x86_64, Xorg 1920x1080. Guest system timezone Asia/Hong_Kong (sampled offset +08:00); desktop timezone unknown. The GNOME session TZ variable was absent. The VM command runner set TZ=UTC for its processes. Qt 5.15.3 and Mesa 23.0.4.

## Bug List

### BUG-001: Toggling a Prop actuator disk resets its Cp and Ct coefficients

- Environment and Preconditions:
  Two PROP geometries were in PROP_DISK mode. The first disk held RotorCP/RotorCT=0.11/0.21 and the second held 0.33/0.43.

- Steps to Reproduce:
  1. Read both actuator disks' coefficients through the VSPAERO disk API.
  2. Change only the first PROP to PROP_BLADES, update, then change it back to PROP_DISK and read both disks again.

- Expected Behavior:
  Re-enabling the first disk should restore its entered Cp=0.11 and Ct=0.21; the untouched disk should retain its values.

- Basis for Expected Behavior:
  A mode toggle should preserve user-entered analysis coefficients for the same PROP; the untouched second disk is a direct control for the query and update route.

- Actual Behavior:
  The first disk disappeared while blades mode was active and returned with a new disk ID and default Cp/Ct=0.6/0.4. The second disk stayed at 0.33/0.43 throughout.

- Affected Workflow and User Impact:
  A user switching a PROP disk off and on can silently lose its VSPAERO coefficients and must re-enter them before analysis. The observed route was the supported disk API.

- Reproducibility:
  Consistently reproducible

### BUG-002: Binary STL import fails while equivalent ASCII cube imports as Mesh

- Environment and Preconditions:
  Paired ASCII and binary STL fixtures encoded the same twelve-triangle unit cube and were submitted to the installed OpenVSP ImportFile interface.

- Steps to Reproduce:
  1. Generate equivalent cube-ascii.stl and cube-binary.stl fixtures.
  2. Import the ASCII STL, then the binary STL through OpenVSP's ImportFile operation in the same model.
  3. Read returned geometry IDs and types, enumerate model geometries, and save imported-cubes.vsp3.

- Expected Behavior:
  Both valid STL encodings of the same cube should create Mesh geometries.

- Basis for Expected Behavior:
  The two fixtures encode equivalent cube triangles; the successful ASCII import establishes that the geometry and import route are usable.

- Actual Behavior:
  ASCII import returned Mesh ID PQIZHNUMZD. Binary import returned NONE, and GetGeomTypeName reported that it could not find geometry NONE. FindGeoms returned one geometry; the saved model contains only the ASCII cube.

- Affected Workflow and User Impact:
  This binary STL cannot be added to the model through the supported import interface, although its equivalent ASCII encoding imports.

- Reproducibility:
  Consistently reproducible

### BUG-003: Absolute-positioned POD child moves with translated HINGE parent

- Environment and Preconditions:
  A POD child of a HINGE had XForm position mode explicitly set to ABS. An unattached POD in ABS mode served as the control.

- Steps to Reproduce:
  1. Read both PODs' world X bounding boxes.
  2. Set the HINGE X_Rel_Location from 0 to 5 and update.
  3. Read both PODs' world X bounds again.

- Expected Behavior:
  An ABS-positioned child should retain its world X position as its parent moves.

- Basis for Expected Behavior:
  ABS position mode denotes a world position; the unattached ABS POD verifies the world-bound measurement remains stable under the same update.

- Actual Behavior:
  The ABS child moved from X bounds 0..10 to 5..15 after the HINGE translation read back as 5. The unattached ABS POD stayed at 0..10.

- Affected Workflow and User Impact:
  A modeler cannot rely on the child's ABS setting to hold its world placement while moving the HINGE. This was measured through supported transform and bounding-box APIs.

- Reproducibility:
  Consistently reproducible

### BUG-004: CompGeom mesh cycles leave Parasite Drag with zero components and zero drag

- Environment and Preconditions:
  The model contained a default POD and WING. CompGeom SubSurfFlag was 0. A baseline ParasiteDrag run returned positive component wetted areas 27.5302 and 83.7163.

- Steps to Reproduce:
  1. Run ParasiteDrag on the unchanged POD/WING model and record its positive component wetted areas.
  2. Run CompGeom three times, deleting each generated Mesh geometry after its run.
  3. Run ParasiteDrag six further times and inspect Comp_Swet arrays and the first full result fields.

- Expected Behavior:
  After generated meshes are deleted, Parasite Drag should again report positive wetted areas for the unchanged POD and WING.

- Basis for Expected Behavior:
  The baseline on the same model establishes two measurable components; deleting transient CompGeom meshes leaves the original POD/WING geometry in place.

- Actual Behavior:
  Each CompGeom call returned a result and its mesh was deleted. All six later ParasiteDrag calls returned result IDs with Comp_Swet count 0. The first full later result had Num_Comp=0, Geom_f_Total=0 and Total_CD_Total=0.

- Affected Workflow and User Impact:
  The post-CompGeom drag buildup omitted both modeled components and reported zero drag. This was observed through the supported analysis API.

- Reproducibility:
  Consistently reproducible

### BUG-005: A right rounded-rectangle corner radius 1e-9 below the semicircle threshold aborts OpenVSP

- Environment and Preconditions:
  In pinned OpenVSP 3.53.0, a FUSELAGE cross section was changed to Rounded Rectangle, width 2.0 and height 1.0. Both left corner radii were 0.2; the two right corner radii were set together. The half-shortest-side threshold is 0.5.

- Steps to Reproduce:
  1. Create that FUSELAGE cross section with the installed vspscript API.
  2. In a separate control process, set both right radii to 0.49, update and read the section.
  3. In a fresh target process, set both right radii to 0.499999999, then update and read the section.

- Expected Behavior:
  The valid radius just below 0.5 should produce a section or a handled validation response without terminating OpenVSP.

- Basis for Expected Behavior:
  The radius is below half of the shortest side, so it is inside the issue reporter’s documented near-semicircle workaround range. The 0.49 control completed through the same installed API and geometry setup.

- Actual Behavior:
  The 0.49 control read back 0.49, completed Update and ComputeXSecPnt, and exited 0. The 0.499999999 target printed “munmap_chunk(): invalid pointer” and exited 134 before its first readback. Separate 0.51 and 0.999999999 probes exited 0.

- Affected Workflow and User Impact:
  The near-threshold adjustment aborts the OpenVSP script process and interrupts section modeling. This test did not establish GUI session data loss.

- Reproducibility:
  Consistently reproducible

### BUG-006: Cp slicer crashes on case 2 of a three-case VSPAERO sweep with a control-surface group

- Environment and Preconditions:
  Pinned OpenVSP 3.53.0 on the shared Ubuntu/Xorg environment. A default WING has one SS_CONTROL subsurface and an automatically created control-surface group. CpSliceFlag=1, with three alpha cases from 0 to 4 degrees.

- Steps to Reproduce:
  1. Create the wing and control-surface group with the installed vspscript API; run VSPAEROComputeGeometry and a three-point VSPAEROSweep.
  2. Check the VSPAERO history and CpSlicer_Case result counts, then invoke the installed vsploads -slice on the generated three-case .adb.
  3. Run the same slicer on a one-case model with a control group and a three-case model without a control group.

- Expected Behavior:
  All three completed alpha cases should produce Cp slices without a slicer crash.

- Basis for Expected Behavior:
  The three-case VSPAERO history completes; the same slicer produces one slice for a one-case grouped control and three slices for a three-case ungrouped control. The source issue also describes one slice per case.

- Actual Behavior:
  The grouped three-case sweep returned three history results but one CpSlicer_Case result. Standalone vsploads -slice exited 139 during “Slicing solution case: 2”. Its .slc contained 69 lines, while the ungrouped three-case control contained 201 lines. The one-case grouped and three-case ungrouped slicers exited 0.

- Affected Workflow and User Impact:
  Cp slice results beyond the first case are lost in a multi-case control-surface study. The solver itself completed; the observed crash is in the slicer.

- Reproducibility:
  Consistently reproducible

### BUG-007: VSPAERO reads CoreSizeFactor but leaves wake core width unchanged

- Environment and Preconditions:
  Pinned OpenVSP 3.53.0 on the shared Ubuntu/Xorg VM. The public issue’s AR40, chord-1, half-span-20 flat rectangular wing was generated with 31 span nodes and 17 chord nodes as a thin surface. Each steady solve used Mach 0.1, alpha 2, and the same geometry and key files.

- Steps to Reproduce:
  1. Create the wing using the provided vspscript fixture, then save the generated .vspgeom and .vkey.
  2. Create three .vspaero files with identical settings except CoreSizeFactor=0.25, 1, and 2.
  3. Run the installed vspaero binary once per case and compare the logged factor, CoreWidth_, CLtot, and polar outputs.

- Expected Behavior:
  Changing CoreSizeFactor away from its default of 1 should change the reported wake core width.

- Basis for Expected Behavior:
  OpenVSP describes the parameter as “Adjust the wake core size model up or down”; the referenced issue supplies this exact AR40 fixture and expects the corresponding core width to change.

- Actual Behavior:
  All three runs exited 0 and logged their respective factor values. Each logged CoreWidth_=0.166667 and CLi=0.204886911337 and CLtot=0.204532095062; the three polar files were byte-identical (SHA-256 7418552f07f04588232db0c780c29b4d6a66a9ead755af16bc3282680afaf9d0).

- Affected Workflow and User Impact:
  Changing the documented solver input does not change the measured core width, leaving this wake model insensitive to the requested adjustment.

- Reproducibility:
  Consistently reproducible

### BUG-008: VSPAERO -pstab produces NaN coefficients from its second time step

- Environment and Preconditions:
  Pinned OpenVSP 3.53.0 on the shared Ubuntu/Xorg VM. The same flat rectangular thin AR8/NACA0001 wing used for the steady control has chord 1, half-span 4, 48 span nodes and 25 chord nodes; Mach 0.1 and alpha 2.

- Steps to Reproduce:
  1. Generate the wing through the installed vspscript API and save its .vspgeom and .vkey.
  2. Run a steady VSPAERO solve on that geometry and confirm finite lift coefficients.
  3. Run the installed vspaero binary with -pstab on the same geometry; inspect the first rows of wing-pstab.history.

- Expected Behavior:
  The early time-step lift and other aerodynamic coefficients should remain finite.

- Basis for Expected Behavior:
  The steady control on the same geometry returns finite coefficients, and the source issue identifies -pstab NaNs from step 2 as a separate failure from its other time-accurate findings.

- Actual Behavior:
  The steady run exited 0 with finite CLtot. In -pstab, the first saved row at time 0.01 had finite CLtot=0.029720807185; the second row at time 0.02 had CLi and CLtot=-nan, and later saved rows also contained NaN. The command was stopped by the 180-second test timeout after these rows were written; the solver did not independently exit or crash in the observed interval.

- Affected Workflow and User Impact:
  The -pstab time history is invalid from its second step, preventing use of the resulting coefficients. A complete -pstab run was not observed.

- Reproducibility:
  Consistently reproducible
