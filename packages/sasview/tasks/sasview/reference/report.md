# Bug QA Report

## Basic Information

- Software Under Test: SasView
- Software Version: 6.2.0, source commit `18c1064ea2703f8d10ade687913a55d5112056c8`
- Shared Test Environment: Ubuntu 22.04.3 LTS x86_64, Xorg, with the pinned SasView 6.2.0 build.

## Bug List

### BUG-001: Calculator action buttons are inaccessible at 960x600

- Environment and Preconditions:
  Fixed SasView 6.2.0 on Ubuntu 22.04.3/Xorg at normal scaling. Start at 1920x1080. Test Tools > Shape2SAS Calculator with one default sphere, and separately Tools > Generic Scattering Calculator with its default shape.

- Steps to Reproduce:
  1. At 1920x1080, open Shape2SAS Calculator, add the default sphere, and observe Plot, Reset, Close and Help at the bottom.
  2. Change XRandR to 960x600; scroll five wheel steps, request a 900x500 window-manager resize, and inspect the bottom edge and window geometry.
  3. Restore 1920x1080. Open Generic Scattering Calculator, observe Compute, Reset, Close and Help, then repeat the 960x600, scrolling and resize actions.
  4. Restore 1920x1080 and click Compute in Generic Scattering Calculator as a control; observe its button change to Cancel.

- Expected Behavior:
  Both calculators should keep their action controls reachable within the available display through scrolling or resizing.

- Basis for Expected Behavior:
  Both action rows are visible in the fixed application at 1920x1080; the Generic Scattering Compute control responds there. SasView issues #4044 and #4043 describe the respective small-display failures. The on-screen controls are necessary for the ordinary calculator workflows.

- Actual Behavior:
  At 960x600, Shape2SAS remained 1200x650 at Y=109, and Generic Scattering Calculator remained 1028x736 at X=236, Y=135. In each window, the bottom action row stayed below the display after five wheel steps and a 900x500 resize request. The rows were visible again at 1920x1080; Generic Scattering Compute changed to Cancel when clicked there. Calculation completion was not assessed.

- Affected Workflow and User Impact:
  Mouse users at 960x600 cannot reach Plot in Shape2SAS or Compute in Generic Scattering Calculator by scrolling or resizing, and cannot reach the adjacent Reset, Close and Help controls. The normal visible action path is blocked until display geometry changes. Keyboard and manual window-move workarounds were not excluded.

- Reproducibility:
  Consistently reproducible

- Additional Observation:
  At screen height 768, the roughly 662×735 Orientation Viewer places Help entirely below the screen; wheel input does not scroll it. The title-bar X still closes the dialog. This extends the existing small-display calculator-controls problem without claiming the whole application is impossible to close.

### BUG-002: A Generic Scattering Calculator 3D plot prevents deleting unrelated loaded data

- Environment and Preconditions:
  Fixed SasView 6.2.0 on Ubuntu 22.04.3/Xorg at 1920x1080. Load the supplied scattering.txt curve in Data Explorer. Open Tools > Generic Scattering Calculator with its default Rectangular shape and 10x10x10 nodes.

- Steps to Reproduce:
  1. Load scattering.txt and confirm the 1D curve appears in Data Explorer and Graph1.
  2. Open Generic Scattering Calculator, click Draw for the default Rectangular shape, and confirm its separate 3D SLD Profile plot appears.
  3. Close the calculator while leaving the 3D plot open. In the main window, click Delete Data with scattering.txt checked, then click Yes.
  4. Inspect Data Explorer and the application log. As a control, in a fresh session load the same file without creating a GSC 3D plot and confirm Delete Data in the same way.

- Expected Behavior:
  Confirming Delete Data should remove the selected 1D dataset and its dependent plot, regardless of an unrelated GSC 3D plot being open.

- Basis for Expected Behavior:
  The fixed Data Explorer confirmation says the operation will remove selected datasets and all dependents. The bundled Data Explorer help describes deleting selected data. In the fresh-session control, the same selection and Yes action remove scattering.txt and its plot.

- Actual Behavior:
  After the GSC 3D Draw action and Yes confirmation, scattering.txt remained in Data Explorer. The application log recorded AttributeError: 'Plotter3D' object has no attribute '_item' from DataExplorer.closePlotsForItem while iterating open plots. In the no-3D control, the entry and plot disappeared without that traceback.

- Affected Workflow and User Impact:
  A user who has drawn a GSC 3D profile cannot remove an ordinary selected 1D dataset through Data Explorer in that session; the data and dependent plot remain.

- Reproducibility:
  Consistently reproducible

### BUG-003: The PDB reader silently drops HETATM records from a GSC structure

- Environment and Preconditions:
  Fixed SasView 6.2.0 runtime on Ubuntu 22.04.3. Use its bundled 2w0o.pdb example, which contains 1381 ATOM and 235 HETATM records. Invoke the supported sas.sascalc.calculator.sas_gen.PDBReader interface with the fixed runtime Python environment.

- Steps to Reproduce:
  1. Copy bundled example_data/coordinate_data/2w0o.pdb to 2w0o-original.pdb and count the ATOM and HETATM records.
  2. Read 2w0o-original.pdb through PDBReader.read; inspect the returned atom count and sum of vol_pix.
  3. Create a control copy changing only each HETATM record prefix to ATOM, read it through the same interface, and compare the returned count and volume.

- Expected Behavior:
  The PDB import should retain the structure atoms represented by HETATM records, or explicitly warn that this valid PDB record type is unsupported before it is used for scattering calculations.

- Basis for Expected Behavior:
  HETATM denotes atomic coordinate records in PDB files, and the fixed application exposes PDB files as a GSC structure input. SasView issue #2968 explicitly identifies the omission as consequential for examples whose iron content is in HETATM records and requests correct handling or disclosure.

- Actual Behavior:
  The original file has 1616 coordinate records, but PDBReader returns only 1381 atoms and 21125.655289887767 A^3 total volume. The control with only record prefixes changed returns all 1616 atoms and 26592.5223404794 A^3. No rejection or warning identifies the 235 omitted records.

- Affected Workflow and User Impact:
  A GSC user importing a PDB with heteroatoms receives a structure missing those atoms. In the tested example 235 of 1616 coordinate records are omitted and the imported volume is 5466.867050591633 A^3 lower than the record-type control; any calculation based on that imported structure lacks those contributions. A full GUI scattering curve was not compared.

- Reproducibility:
  Consistently reproducible

### BUG-004: PDB CONECT bonds vanish when atom serial numbers do not start at one

- Environment and Preconditions:
  Fixed SasView 6.2.0 runtime on Ubuntu 22.04.3. Use the supported sas.sascalc.calculator.sas_gen.PDBReader interface with two valid carbon ATOM records and a CONECT bond.

- Steps to Reproduce:
  1. Read pdb-bonds-sequential.pdb with ATOM serials 1 and 2 and CONECT 1 2; inspect loaded atoms and line_x/line_y/line_z.
  2. Read pdb-bonds-offset.pdb, which changes only atom serials and CONECT references to 11 and 12; inspect the same returned fields.
  3. Compare the imported bond geometry while confirming both files still load two atoms.

- Expected Behavior:
  CONECT 11 12 should connect the atoms whose PDB serial identifiers are 11 and 12, producing the same single bond geometry as the serial-1/2 control.

- Basis for Expected Behavior:
  PDB CONECT fields identify atom serial numbers, not zero-based row positions. The fixed GSC reader returns bond-coordinate lists and the GSC plot code consumes them for structure lines; the serial-1/2 control retains the bond.

- Actual Behavior:
  The sequential control returns two atoms and one bond line from x=0 to x=1. With only serials offset to 11/12, the reader still returns two atoms and has_conect=true, but line_x, line_y and line_z are all empty.

- Affected Workflow and User Impact:
  Valid PDB files with non-one-based atom serials import without their CONECT bond geometry, so the structure line data passed to GSC is incomplete. This test did not render the full GSC plot or measure scattering intensity.

- Reproducibility:
  Consistently reproducible

### BUG-005: Fitting PDF includes an unrelated open GenSAS plot

- Environment and Preconditions:
  Fixed SasView 6.2.0 on Ubuntu 22.04.3/Xorg. Fit bundled scattering.txt on a sphere FitPage2. Leave a separate Graph4 open containing a GenSAS 2w0o.pdb curve; that curve is not part of the fit.

- Steps to Reproduce:
  1. With Graph4 still open, select FitPage2 for scattering.txt and choose Edit > Report Results.
  2. Save the fitting report as PDF and inspect its embedded plot images, especially page 2.
  3. Close only Graph4, leave the same FitPage2 and its fit result unchanged, and save the report again.
  4. Compare the two PDFs and the images extracted from them.

- Expected Behavior:
  The PDF for scattering.txt FitPage2 should include only plots associated with that fitted data, independent of unrelated open graph windows.

- Basis for Expected Behavior:
  The report heading identifies scattering.txt, its sphere model and fit results. Issue #3966 explicitly states the expected fit-specific plot scope; its maintainer comment confirms the current open-window selection behavior and related issue #2911. Closing an unrelated graph does not change the fitted dataset.

- Actual Behavior:
  The target PDF has two pages and three embedded plot images. One page-2 image contains the GenSAS 2w0o.pdb curve mixed with scattering.txt, although the report is for scattering.txt FitPage2. After only Graph4 was closed, the control PDF has two pages and two images; the two fit-associated images are byte-identical to those in the target. The GenSAS image is absent. Original PDF hashes and screenshots are E055-E058; E059 is an extraction from E057.

- Affected Workflow and User Impact:
  Exporting a fitting report while an unrelated graph is open silently includes that graph. The PDF can misrepresent which observations belong to the fitted data and requires users to close unrelated graph windows before reporting. The underlying fit result was not shown to change.

- Reproducibility:
  Consistently reproducible

- Additional Observation:
  Re-exporting report A after generating report B preserves A’s title and main plots but replaces its fifth diagnostic image with an image byte-identical to B’s last image. This is an additional bounded report-image contamination scenario; the diagnostic image is nearly empty, so no broad dataset mislabelling is claimed.

### BUG-006: Copy Params to Excel exports PD bounds as Nsigs and Npts

- Environment and Preconditions:
  Fixed SasView 6.2.0 on Ubuntu 22.04.3/Xorg. Load bundled scattering.txt into FitPage2, choose the sphere model, enable radius polydispersity with width 0.15, Min 0.0, Max 1.0, Npts 51 and Nsigs 2. This is a single Fit page, not Batch Fit.

- Steps to Reproduce:
  1. Record the enabled radius PD row, including width, Min, Max, Npts and Nsigs.
  2. Choose Edit > Copy Params to Excel on the same Fit page and paste the clipboard into a plain text buffer.
  3. Compare the exported radius.width, radius.nsigmas and radius.npts values with the visible row; compare ordinary radius and radius.width as controls.

- Expected Behavior:
  The exported PD sampling settings should match the values displayed and used on the Fit page: radius.nsigmas 2 and radius.npts 51.

- Basis for Expected Behavior:
  The command is named Copy Params to Excel, and the fixed GUI identifies Npts and Nsigs as editable PD settings. The exported radius and radius.width values match the same page. Trac #672 concerns PD parameter export.

- Actual Behavior:
  The screenshot shows radius PD width 0.15, Min 0.0, Max 1.0, Npts 51 and Nsigs 2. The same-page Excel text contains radius.width=0.15, radius.nsigmas=1.0 and radius.npts=0.0. Thus the export writes Max into Nsigs and Min into Npts, while ordinary radius=50 and PD width=0.15 are correct. The fixed-runtime source excerpt corroborates the column-position mismatch; E061-E063 preserve original output and hashes.

- Affected Workflow and User Impact:
  A user pasting the Excel export into a record or downstream analysis receives false PD integration settings. In this case the exported Npts is zero instead of 51, making the exported parameter record unable to reproduce the configured calculation.

- Reproducibility:
  Consistently reproducible

### BUG-007: Window menu omits a standalone data-only graph

- Environment and Preconditions:
  Fixed SasView 6.2.0 on Ubuntu 22.04.3/Xorg. Load bundled scattering.txt; keep a completed Fit page with Fit-generated M2 graph windows open. In Data Explorer select only scattering.txt to create one new ordinary graph.

- Steps to Reproduce:
  1. With only scattering.txt checked in Data Explorer, click Plot > Create New; confirm Graph20 contains only the scattering.txt data curve.
  2. Minimize Graph20 through its MDI title bar, then open the main Window menu and inspect the graph entries.
  3. Select the listed M2 [scattering.txt] item in that menu as a control and observe which graph activates.

- Expected Behavior:
  Every open graph, including a standalone data-only graph, should have a selectable entry in Window so users can return to it after minimizing it.

- Basis for Expected Behavior:
  The Window menu offers graph selection and the same menu has Minimize All Plots and Close All Plots commands applying to plots generally. Source issue #3017 explicitly says the intended list should cover plots with or without subplot data. In this fixed session the listed M2 item activates its graph.

- Actual Behavior:
  Graph20 was created and visibly displayed only scattering.txt. After it was minimized, its MDI title strip remained, but Window listed Fit-generated M2/residual entries without Graph20 or the standalone scattering.txt series. Selecting listed M2 [scattering.txt] activated Graph18.

- Affected Workflow and User Impact:
  A user with a minimized ordinary data-only graph cannot select it from the Window menu, even though the menu can activate Fit-derived graphs in the same session. This breaks that navigation path for plots without subplot data; the MDI title strip and other navigation commands may provide workarounds.

- Reproducibility:
  Consistently reproducible

### BUG-008: Adding hard-sphere S(Q) resets fitted core_multi_shell parameters

- Environment and Preconditions:
  Fixed SasView 6.2.0 on Ubuntu 22.04.3/Xorg. Load bundled scattering.txt into a Fit page. Select Sphere > core_multi_shell with n=1 and no structure factor; use radius=80 A, sld1=3.5 (10^-6/A^2), thickness1=25 A, and fit only scale.

- Steps to Reproduce:
  1. In FitPage2, set the one-shell core_multi_shell fields to radius 80, sld1 3.5 and thickness1 25; leave the structure factor at None and check only scale for fitting.
  2. Click Fit and confirm completion. Record the fitted scale and unchanged form-factor fields.
  3. Select hardsphere in Structure factor, then inspect scale, radius, sld1 and thickness1.
  4. For a control on the same loaded data, select core_shell_sphere with Structure factor None, configure radius 80, thickness 25 and shell SLD 3.5, fit scale, and select hardsphere again.

- Expected Behavior:
  Adding a structure factor should retain the fitted scale and customized form-factor parameters; only the new S(Q) fields should receive initial values.

- Basis for Expected Behavior:
  Issue #2866 explicitly identifies parameter retention as expected and names core_shell_sphere as the equivalent control. The fixed GUI's core_shell_sphere control retains its fitted scale and three custom values when the same hardsphere option is selected.

- Actual Behavior:
  The core_multi_shell Fit completed successfully with scale about 0.12299 and radius 80, sld1 3.5, thickness1 25 (E094-E095). Immediately after selecting hardsphere, scale became 1 and those three values became defaults 200, 1.7 and 40. In the same dataset/session, fitted core_shell_sphere had scale about 0.12835 and radius 80, thickness 25, shell SLD 3.5; all four persisted after selecting hardsphere.

- Affected Workflow and User Impact:
  A user who adds S(Q) after fitting core_multi_shell silently loses fitted scale and manually entered geometry/contrast values. Subsequent model calculations use a different physical model unless the user notices and re-enters those parameters.

- Reproducibility:
  Consistently reproducible

### BUG-009: An unchecked Fit page blocks simultaneous fitting of two selected pages

- Environment and Preconditions:
  Fixed SasView 6.2.0 on Ubuntu 22.04.3/Xorg. Load bundled scattering.txt into three separate sphere Fit pages. Select radius as a fitting parameter on FitPage1 and FitPage2; leave every fitting parameter unchecked on FitPage3.

- Steps to Reproduce:
  1. Open Fitting > Constrained and Simultaneous Fit and select Single fits.
  2. Keep FitPage1 and FitPage2 checked in the page table and uncheck FitPage3.
  3. Click Fit and record the warning.
  4. Close only FitPage3, leaving FitPage1 and FitPage2 unchanged, then click Fit again as the matched control.

- Expected Behavior:
  Only checked Fit pages should be validated and included. The selected FitPage1 and FitPage2 should fit while the unchecked FitPage3 remains open.

- Basis for Expected Behavior:
  Source issue #4193 explicitly says unticked pages should not participate. In the fixed runtime the same two selected pages fit successfully as soon as the third, excluded page is closed; both have radius selected.

- Actual Behavior:
  With M1 and M2 checked and M3 unchecked, Fit displayed 'Fitting cannot be performed. Not all tabs chosen for fitting have parameters selected for fitting'. After closing only FitPage3, the two-page control retained M1 and M2 checked; Fit completed in 0.0747 seconds and produced M2 fit and residual plots.

- Affected Workflow and User Impact:
  Keeping an unrelated, inactive Fit page open prevents a valid two-page simultaneous fit. Users must close that page and later rebuild it, disrupting multi-dataset analysis.

- Reproducibility:
  Consistently reproducible

### BUG-010: Saving two fits for one dataset silently drops the first Fit page

- Environment and Preconditions:
  Fixed SasView 6.2.0 on Ubuntu 22.04.3/Xorg. Load bundled scattering.txt into two sphere Fit tabs on the same dataset. Set FitPage1 scale to 0.3; FitPage2 has scale 1.0. Both tabs have a populated model and data before saving.

- Steps to Reproduce:
  1. With both Fit tabs present, select File > Save Project and save a JSON project in a writable directory.
  2. Inspect the saved file's fit_params entries, then File > Close Project, discard later changes, and open that exact JSON via File > Open Project.
  3. Inspect FitPage1 and FitPage2 for their data, model and scale settings.
  4. As a control, keep only one populated Fit page, set scale 0.3, save a second project, close it, and reopen it. Inspect the serialized and restored scale and radius.

- Expected Behavior:
  A saved project should restore both fits for the same dataset, including each page's independent parameters.

- Basis for Expected Behavior:
  Save Project is the application's command for preserving the current analysis. The source issue specifically reports that only one Fit tab loads per dataset. In the fixed build the one-page control saves and restores its fit parameters correctly.

- Actual Behavior:
  Before saving, FitPage1 showed scale 0.3 and a second populated FitPage2 was open. The saved JSON contained just one fit_params entry, with scale 1.0. After closing and opening that file, FitPage1 had no data or model; only FitPage2 carried a fit, with scale 1.0. In a one-populated-page control, the JSON stored scale 0.3 and radius 15.578, and the reloaded page showed both values (E122-E124). All seven original VM files match local SHA-256.

- Affected Workflow and User Impact:
  Users who compare multiple fits of the same dataset lose the first analysis state when they save and reopen a project. They must reconstruct its model and parameter choices; the project file gives no warning that a Fit page was omitted.

- Reproducibility:
  Consistently reproducible

### BUG-011: Add constraints throws an IndexError when data-bearing Fit pages have no models

- Environment and Preconditions:
  Fixed SasView 6.2.0 on Ubuntu 22.04.3/Xorg. Load the bundled scattering.txt into two separate Fit pages; leave both model selectors at Choose category. Open Fitting > Constrained or Simultaneous Fit.

- Steps to Reproduce:
  1. Confirm both Fit pages show scattering.txt and no selected model.
  2. Open Const./Simul. Fit; observe that its page table is empty but Add constraints is enabled.
  3. Click Add constraints once and inspect the dialog state and current SasView launch log.
  4. As a control, select Sphere > sphere on both same Fit pages and click Add constraints again.

- Expected Behavior:
  Without any models, Add constraints should be disabled or explain the missing prerequisite; a click should not raise an exception. With models, it should open the constraint editor.

- Basis for Expected Behavior:
  SasView issue #3785 explicitly requires disabling Add constraints without models or showing a meaningful message. In the same fixed build, selecting sphere on both pages makes the editor open and explain that a fitting parameter must be selected.

- Actual Behavior:
  With two data-bearing but model-free pages, the C/S table was empty and Add constraints remained enabled. Clicking produced no editor or message; the application log ends with IndexError at ComplexConstraint.setupParamWidgets, called from ConstraintWidget.showMultiConstraint. After adding sphere models, both pages appeared in the C/S table and the same button opened the Complex Constraint editor.

- Affected Workflow and User Impact:
  Users preparing a constrained fit can invoke an enabled action before selecting models, receive no usable feedback, and must diagnose why the editor did not open. The exception leaves the intended constraint creation blocked until models are selected.

- Reproducibility:
  Consistently reproducible

### BUG-012: Selecting a valid composite plugin leaves the Fit parameter table empty and raises TypeError

- Environment and Preconditions:
  Fixed SasView 6.2.0 at commit 18c1064ea2703f8d10ade687913a55d5112056c8 on Ubuntu 22.04.3/Xorg. Put the exact issue #4074 Python definition in ~/.local/share/SasView/plugin_models/composite_mismatch.py, then start the standard python -m sas GUI with a clean data-free Fit page.

- Steps to Reproduce:
  1. Open the Fit page Model tab and choose Plugin Models in Category.
  2. Confirm PowerPlusTwoGaussian is listed, then select it.
  3. Inspect the parameter table and current application log (E187-E188).
  4. In the same session choose Shape Independent > power_law and compare its parameter table.

- Expected Behavior:
  The composite plugin should populate its model parameters and be usable for calculation or fitting, as built-in models do.

- Basis for Expected Behavior:
  The complete issue #4074 report says the plugin definition is valid and selectable, and reports this exact selection failure. The same GUI successfully populates the built-in power_law model in the control.

- Actual Behavior:
  PowerPlusTwoGaussian appears in the Plugin Models dropdown, but selecting it leaves the parameter table empty. The current-launch original log records an uncaught TypeError in FittingWidget.fromModelToQModel: os.path.basename(curr_model.filename) receives None. The built-in power_law selection fills the table normally. Original guest and local SHA-256 values match for all five artifacts.

- Affected Workflow and User Impact:
  A composite model saved as a plugin cannot be selected for calculation or fitting. The GUI gives no usable parameter controls, so the user must modify the plugin definition or use a different model.

- Reproducibility:
  Consistently reproducible

### BUG-013: Changing the third shell SLD of core_multi_shell leaves the calculated GUI curve unchanged

- Environment and Preconditions:
  Fixed SasView 6.2.0 at commit 18c1064ea2703f8d10ade687913a55d5112056c8 on Ubuntu 22.04.3/Xorg. On a fresh data-free Fit page choose Sphere > core_multi_shell, set n=5, retain default radius 200, shell thicknesses 40 and SLDs 1.7.

- Steps to Reproduce:
  1. Click Calculate and then Compute/Plot to establish the n=5 curve; note sld3=1.7.
  2. Set only sld3 to 10, press Enter, click Compute/Plot and compare the graph.
  3. Set sld1 to 10 on the same page, click Compute/Plot and compare.
  4. Restore sld1 to 1.7, leave sld3 at 10, click Compute/Plot and compare again.

- Expected Behavior:
  Changing the SLD of any included shell should alter the calculated scattering curve; sld3=10 at n=5 should differ from the all-default curve.

- Basis for Expected Behavior:
  The complete issue #4085 describes ignored intermediate shells. On this fixed VM, sasmodels.direct_model.Iq with n=5 gives a maximum absolute change of 133814.58 over q=[0.005,0.01,0.02,0.05] when sld3 changes from 1.7 to 10, while the same GUI responds to sld1.

- Actual Behavior:
  The plot-region pixels for baseline E190 and sld3=10 E191 were identical. With sld1=10, the same graph changed visibly. Restoring sld1=1.7 while retaining sld3=10 returned a plot region exactly matching the baseline.

- Affected Workflow and User Impact:
  Users adjusting a middle-shell contrast can see a stale or incorrect theory curve and may fit or interpret a multilayer particle with the third shell's intended contrast omitted from the displayed calculation.

- Reproducibility:
  Consistently reproducible

### BUG-014: Opening Model Editor breaks Enter-key submission in an unrelated Fit page

- Environment and Preconditions:
  Fixed SasView 6.2.0, commit 18c1064ea2703f8d10ade687913a55d5112056c8, on Ubuntu 22.04.3/Xorg. Start a fresh standard GUI session, choose Sphere > sphere on a data-free Fit page, and leave Fitting > Add Custom Model open beside it.

- Steps to Reproduce:
  1. In the fresh session before opening Model Editor, edit sphere radius from 50 to 75 and press Enter; observe that editing ends and 75 is retained.
  2. Open Fitting > Add Custom Model and move its window aside, leaving the Plugin Definition tab open.
  3. On the same Fit page double-click the radius value, replace 75 with valid 80, wait for typing to settle, and press Enter once.
  4. Inspect whether the cell exits edit mode and the original current-session log. Click a different parameter cell as a validity control.

- Expected Behavior:
  The Fit page should accept Enter for a valid radius regardless of another editor window, completing the cell edit without an application exception.

- Basis for Expected Behavior:
  The same fixed Fit page commits radius 75 on Enter before the Model Editor is opened; with the editor open, clicking another cell commits radius 80. The full #4109 maintainer comment identifies the plugin editor's application-wide event filter as the cause, independent of plugin model or structure-factor parameters.

- Actual Behavior:
  With Model Editor open, radius 80 remained in its editing widget after Enter instead of committing as the no-editor 75 control did. The original session log records four uncaught TypeError tracebacks at that Enter action in PluginDefinition.eventFilter/_findParentTable: 'GuiManager' object is not callable. Clicking another Fit cell then committed 80.

- Affected Workflow and User Impact:
  After opening Model Editor, a user cannot finish a valid Fit parameter edit with Enter in this session and the Log Explorer records repeated uncaught errors; mouse navigation is a workaround. This interrupts keyboard-driven fitting even with an ordinary built-in sphere model.

- Reproducibility:
  Consistently reproducible

### BUG-015: Reloading a saved self-constrained Fit parameter raises TypeError and loses its indicator

- Environment and Preconditions:
  Fixed SasView 6.2.0, commit 18c1064ea2703f8d10ade687913a55d5112056c8, on Ubuntu 22.04.3/Xorg. Use a test writable directory and a loaded 1D a-valid.txt data set in a Sphere > sphere Fit page; radius initially 9.2893 after a completed Fit.

- Steps to Reproduce:
  1. Right-click the radius parameter and choose Constrain parameter to its current value. Confirm the blue italic radius label and narrow min/max bounds around 9.2893.
  2. Use File > Save Project to write self-constraint-project.json; inspect the saved radius entry and its self-constraint tuple.
  3. Use File > Close Project and then File > Open Project on that saved JSON. Inspect the radius label, min/max columns and current-session log.
  4. As an isolation control, load an otherwise identical project JSON with only the radius self-constraint tuple removed, retaining the exact same min/max values.

- Expected Behavior:
  The saved project should reopen without an exception, retain the numeric bounds and preserve the visible constrained state of radius.

- Basis for Expected Behavior:
  The fixed GUI offers Constrain parameter to its current value and serializes both bounds and the self-constraint tuple. PR #4207 describes the intended saved/reloaded state and specifically identifies the null-expression TypeError and missing indicator. The matched direct-bounds control loads with the same numeric limits.

- Actual Behavior:
  The GUI-saved project kept radius bounds 9.28837107 and 9.290228930000001, but reopening logged an uncaught TypeError at FittingPerspective.updateFromConstraints > FittingWidget.addConstraintToRow > expression._check_syntax: compile(expr, expr, 'exec') received None. The reopened radius label was ordinary black rather than the blue italic constrained indicator. The structured direct-bounds control loaded with Project loaded and no new constraint TypeError.

- Affected Workflow and User Impact:
  A user who saves a Fit project with the offered self-constraint gets an exception on reopening and loses the visual signal that the parameter is constrained, even though the numeric bounds survive. This makes project reuse and constraint review unreliable.

- Reproducibility:
  Consistently reproducible

### BUG-016: A saved radius polydispersity constraint disappears when the project is reopened

- Environment and Preconditions:
  Fixed SasView 6.2.0, commit 18c1064ea2703f8d10ade687913a55d5112056c8, on Ubuntu 22.04.3/Xorg. Load test 1D a-valid.txt into Sphere > sphere Fitting; enable Polydispersity and set radius.width to 0.08.

- Steps to Reproduce:
  1. Open Fitting > Constrained or Simultaneous Fit. With FitPage1/sphere selected, add the checked expression M1:radius.width = M1.scale*0.08 using the Complex Constraint dialog.
  2. Verify the radius polydispersity row is blue italic and width remains 0.08; save the project as pd-constraint-project.json. Inspect its checked_constraints entry.
  3. Use File > Close Project and File > Open Project on the saved file. Inspect the C/S Constraints list and the radius PD row.
  4. As a workflow control, add M1:radius = M1.scale*9.2893 on the same model, save a second GUI project and reopen it through the same menu commands.

- Expected Behavior:
  Reopening the project should preserve the checked radius.width expression and its constrained indicator, just as it preserves a standard radius constraint.

- Basis for Expected Behavior:
  The fixed C/S dialog allows a radius.width expression, marks it as constrained and serializes the checked expression in project JSON. PR #4207 specifically describes restoring user-defined polydispersity constraints after project reload. The normal radius expression survives the same save/load path.

- Actual Behavior:
  Before save, the radius.width 0.08 row was blue italic and the GUI-saved JSON contained M1:radius.width = M1.scale*0.08 as checked. After reload, the C/S list was empty and the width row was plain black, though width 0.08 and the model/data remained. A normal M1:radius = M1.scale*9.2893 expression survived a second GUI save/load control. Seven original VM/local SHA-256 pairs match.

- Affected Workflow and User Impact:
  A user reopening a project loses a defined PD starting-value constraint without a clear failure message. Later constrained fitting can start from a different parameter relationship than the saved analysis intended.

- Reproducibility:
  Consistently reproducible

### BUG-017: Escape blanks the Invariant perspective content

- Environment and Preconditions:
  Fixed SasView 6.2.0 at commit 18c1064ea2703f8d10ade687913a55d5112056c8 on Ubuntu 22.04.3/Xorg, in a standard desktop session. Select Analysis > Invariant without a modal dialog or field edit.

- Steps to Reproduce:
  1. Open Analysis > Invariant and observe its Invariant and Extrapolation tabs, controls and empty-state buttons.
  2. Click the nonediting I(q) data source heading area and press Escape once.
  3. Wait and click the blank child area; observe that the controls remain absent.
  4. Toggle Invariant off and back on from Analysis as a same-session recovery control.

- Expected Behavior:
  Escape with no active modal or edit should leave the Invariant perspective visible and usable.

- Basis for Expected Behavior:
  The perspective remains selected and its MDI title remains open; the same controls appear both before Escape and after toggling the perspective. The SasView source issue specifically identifies Escape causing perspective content to disappear.

- Actual Behavior:
  One Escape key press removed all Invariant child controls and left a blank white MDI area while the Invariant Perspective title and selected perspective stayed. Waiting and clicking within the blank area did not restore the controls. Toggling the perspective off and on restored them.

- Affected Workflow and User Impact:
  The current Invariant analysis view loses its controls and cannot be used until the user switches the perspective away and back.

- Reproducibility:
  Consistently reproducible

### BUG-018: Close Project aborts with an unhashable data item and leaves loaded data behind

- Environment and Preconditions:
  Fixed SasView 6.2.0 at commit 18c1064ea2703f8d10ade687913a55d5112056c8 on Ubuntu 22.04.3/Xorg. Start a fresh GUI process and use bundled /opt/swe-gui/materials/scattering.txt.

- Steps to Reproduce:
  1. Start SasView and load scattering.txt; verify the single Data Explorer entry.
  2. Choose File > Close Project and confirm Discard at the prompt.
  3. Observe the Fit page reset while scattering.txt remains in Data Explorer and inspect the traceback.
  4. Select the remaining entry and choose Delete Data > Yes; observe that the entry is removed.

- Expected Behavior:
  Close Project clears the loaded dataset and associated analysis state without an uncaught exception.

- Basis for Expected Behavior:
  The command explicitly closes the project after a discard confirmation. Delete Data can remove the same item in the same session, providing a control for the retained row.

- Actual Behavior:
  Close Project raised TypeError: unhashable type: 'PySide6.QtGui.QStandardItem' in DataExplorer.closePlotsForItem during InvariantPerspective.reset. The Fit page reset, but the loaded scattering.txt row remained. Delete Data then removed it normally.

- Affected Workflow and User Impact:
  A user attempting to clear the current project gets a partial reset and stale loaded data, so the next analysis can start with unintended project state.

- Reproducibility:
  Consistently reproducible

### BUG-019: A multi-target PDB CONECT record creates a bond between the wrong atoms

- Environment and Preconditions:
  Fixed SasView 6.2.0 at commit 18c1064ea2703f8d10ade687913a55d5112056c8 on Ubuntu 22.04.3, using its installed Python runtime and supported interface.

- Steps to Reproduce:
  1. Run interface-probe-script.py with the fixed runtime and inspect interface-two-bonds.pdb.
  2. Read the target with PDBReader and observe x-coordinate bond pairs (1,2) and (1,3) in interface-results.json.
  3. Read the same atoms with CONECT 3 1 and CONECT 3 2 on separate lines; observe the expected pairs (1,3) and (2,3).

- Expected Behavior:
  CONECT 3 1 2 represents bonds from atom 3 to atoms 1 and 2, regardless of whether the two targets are on one line or separate lines.

- Basis for Expected Behavior:
  All three atoms loaded in both cases; a single CONECT 3 1 record yielded the correct 1-to-3 bond.

- Actual Behavior:
  The single-record target produced bonds between x=1 and 3 and between x=1 and 2. The split-record control produced the intended x=1 to 3 and x=2 to 3 bonds.

- Affected Workflow and User Impact:
  Imported molecular connectivity can show an invented bond and omit a real one, misleading Generic Scattering Calculator structure inspection.

- Reproducibility:
  Consistently reproducible

### BUG-020: Slit Size Calculator raises IndexError on a valid six-point beam profile

- Environment and Preconditions:
  Fixed SasView 6.2.0 at commit 18c1064ea2703f8d10ade687913a55d5112056c8 on Ubuntu 22.04.3, using its installed Python runtime and supported interface.

- Steps to Reproduce:
  1. Run interface-probe-script.py in the fixed runtime; both beam fixtures have positive Q and a single intensity peak.
  2. Confirm Loader returns all six points for six-point-beam.txt, then call SlitlengthCalculator.calculate_slit_length with its Q/I arrays.
  3. Observe IndexError for six points and a finite 0.028 result for the twelve-point control.

- Expected Behavior:
  A supported, loadable six-point profile should yield a slit estimate or a clear validation result without an uncaught index error.

- Basis for Expected Behavior:
  The twelve-point profile has a comparable single peak and descending half-height crossing; the same fixed calculator returned a finite slit length.

- Actual Behavior:
  The six-point profile was loaded with all six Q values but calculate_slit_length raised IndexError: index 6 is out of bounds for axis 0 with size 6. The twelve-point control loaded all points and returned 0.028.

- Affected Workflow and User Impact:
  Short but valid beam-profile datasets cannot be processed by the slit-size calculation path.

- Reproducibility:
  Consistently reproducible

### BUG-021: VTK reader rejects a valid grid containing only CELL_DATA

- Environment and Preconditions:
  Fixed SasView 6.2.0 at commit 18c1064ea2703f8d10ade687913a55d5112056c8 on Ubuntu 22.04.3, using its installed VTKReader interface.

- Steps to Reproduce:
  1. Run vtk-probe-script.py in the fixed runtime; inspect the matching tetrahedral geometry in both VTK fixtures.
  2. Read tetra-both-sections.vtk with VTKReader and observe one cell with volume 1/6.
  3. Read tetra-cell-only.vtk and observe None plus the recorded load_data_attributes NoneType.split traceback.

- Expected Behavior:
  A VTK grid may carry CELL_DATA without a POINT_DATA section; the nuclear SLD tetrahedron should load without requiring unrelated zero magnetization attributes.

- Basis for Expected Behavior:
  Valid VTK 3.0 ASCII unstructured-grid geometry with a matched tetrahedron control; for volume, the exact unit-cube dimensions provide the physical oracle.

- Actual Behavior:
  The two-section control loaded with one 1/6-volume tetrahedron. The CELL_DATA-only file returned None; the reader log shows AttributeError: 'NoneType' object has no attribute 'split' in load_data_attributes.

- Affected Workflow and User Impact:
  A common, valid VTK unstructured grid containing per-cell SLD alone cannot be imported into the Generic Scattering Calculator reader path.

- Reproducibility:
  Consistently reproducible

### BUG-022: VTK reader cannot import a valid wedge cell

- Environment and Preconditions:
  Fixed SasView 6.2.0 at commit 18c1064ea2703f8d10ade687913a55d5112056c8 on Ubuntu 22.04.3, using its installed VTKReader interface.

- Steps to Reproduce:
  1. Run vtk-probe-script.py with the fixed runtime and inspect wedge-both-sections.vtk.
  2. Confirm tetra-both-sections.vtk imports with the same two-section attribute layout.
  3. Read the wedge and observe None and the get_faces AttributeError in vtk-results.json.

- Expected Behavior:
  The documented CELL_TYPES 13 wedge geometry should import as a triangular prism with its attributes, as supported tetrahedra do.

- Basis for Expected Behavior:
  Valid VTK 3.0 ASCII unstructured-grid geometry with a matched tetrahedron control; for volume, the exact unit-cube dimensions provide the physical oracle.

- Actual Behavior:
  The tetrahedron loaded. The wedge returned None; the reader log records AttributeError: 'int' object has no attribute 'e' at the wedge get_faces expression e[0]. e[2].

- Affected Workflow and User Impact:
  Users cannot import wedge-cell VTK structures into the GSC reader path even when the file has valid points, cells and attributes.

- Reproducibility:
  Consistently reproducible

### BUG-023: VTK reader overstates the volume of a unit hexahedron

- Environment and Preconditions:
  Fixed SasView 6.2.0 at commit 18c1064ea2703f8d10ade687913a55d5112056c8 on Ubuntu 22.04.3, using its installed VTKReader interface.

- Steps to Reproduce:
  1. Run vtk-probe-script.py in the fixed runtime and inspect the eight unit-cube points and CELL_TYPES 12.
  2. Read cube-both-sections.vtk with VTKReader and inspect vol_pix in vtk-results.json.
  3. Compare the reported 1.1666666666666667 against the geometric volume 1 and the tetrahedron 1/6 control.

- Expected Behavior:
  A 1x1x1 cube has geometric volume 1, independent of vertex labels, and should be assigned that volume by the VTK reader.

- Basis for Expected Behavior:
  Valid VTK 3.0 ASCII unstructured-grid geometry with a matched tetrahedron control; for volume, the exact unit-cube dimensions provide the physical oracle.

- Actual Behavior:
  The cube loaded, but its reported pixel volume was 1.1666666666666667 instead of 1. The unit tetrahedron control loaded with the correct 1/6 volume.

- Affected Workflow and User Impact:
  GSC calculations based on imported hexahedral structures use overstated cell volumes, changing calculated scattering weights.

- Reproducibility:
  Consistently reproducible

### BUG-024: SLD reader raises TypeError for a valid single-pixel structure

- Environment and Preconditions:
  Fixed SasView 6.2.0 at commit 18c1064ea2703f8d10ade687913a55d5112056c8 on Ubuntu 22.04.3, using the Generic Scattering Calculator SLDReader interface.

- Steps to Reproduce:
  1. Run sld-probe-script.py against the fixed runtime and inspect the four-column one-pixel.sld input.
  2. Call SLDReader.read on that file and observe the scalar-length TypeError in sld-results.json.
  3. Read two-pixel.sld with the same format and calculate 2D intensity at qx=qy=0.01; observe a finite result.

- Expected Behavior:
  A one-pixel SLD structure should be represented as a length-one array and accepted, or rejected with explicit validation before a scalar-length TypeError.

- Basis for Expected Behavior:
  The SLDReader format describes n data points without a minimum, and the same format works with two points and downstream GenSAS calculation.

- Actual Behavior:
  SLDReader.read raised TypeError: object of type 'numpy.float64' has no len() for the one-row file. The two-row control loaded and calculated a finite 2D intensity.

- Affected Workflow and User Impact:
  Single-pixel GSC structures cannot be imported through the SLD text reader, even for a minimal valid nuclear structure.

- Reproducibility:
  Consistently reproducible

### BUG-025: OMF reader ignores a declared magnetization value multiplier

- Environment and Preconditions:
  Pinned SasView 6.2.0 (18c1064ea2703f8d10ade687913a55d5112056c8) on Ubuntu 22.04.3 x86_64, invoking the installed sas.sascalc.calculator.sas_gen interface on the VM.

- Steps to Reproduce:
  1. Run omf-probe.py using the installed fixed runtime and inspect multiplier-before-end.omf.
  2. Read the file through OMFReader.read and record sld_mx in omf-probes/results.json.
  3. Read plain.omf with identical two A/m values and no multiplier; compare sld_mx.

- Expected Behavior:
  A declared value multiplier of 2 should double the two magnetic values and their converted magnetic SLD relative to the unscaled input.

- Basis for Expected Behavior:
  The OOMMF header explicitly declares valuemultiplier: 2; a value multiplier scales the following data values, and the installed parser recognizes that field.

- Actual Behavior:
  Both files returned the same magnetic SLD [2.90636e-07, 5.81272e-07] despite the multiplier of 2.

- Affected Workflow and User Impact:
  Imported OMF magnetization and subsequent GenSAS scattering use the wrong magnetic amplitude for files with non-unit multipliers.

- Reproducibility:
  Consistently reproducible

### BUG-026: OMF reader places cell centers at xmin instead of xbase

- Environment and Preconditions:
  Pinned SasView 6.2.0 (18c1064ea2703f8d10ade687913a55d5112056c8) on Ubuntu 22.04.3 x86_64, invoking the installed sas.sascalc.calculator.sas_gen interface on the VM.

- Steps to Reproduce:
  1. Inspect shifted-base.omf: xmin=0 m, xbase=5e-10 m, xstepsize=1e-9 m, and xnodes=2.
  2. Read it through OMFReader.read in omf-probe.py and inspect positions_x in omf-probes/results.json.
  3. Compare the declared cell center and spacing with the returned coordinates.

- Expected Behavior:
  The first x cell center should be 5 angstroms and the second 15 angstroms, following xbase and xstepsize.

- Basis for Expected Behavior:
  The fixed source includes OOMMF fixtures with xbase half a step beyond xmin, and its parser retains xbase as a separate coordinate field; the header names the first cell base and lower mesh bound separately.

- Actual Behavior:
  The reader returned positions_x [0.0, 10.0] angstroms, exactly xmin and xmin plus one step, ignoring xbase=5 angstroms.

- Affected Workflow and User Impact:
  Imported magnetic structures are spatially shifted by half a cell in GenSAS; alignment with a separately loaded nuclear structure can be wrong.

- Reproducibility:
  Consistently reproducible

### BUG-027: VTK reader rejects a magnetic-only cell with UnboundLocalError

- Environment and Preconditions:
  Pinned SasView 6.2.0 (18c1064ea2703f8d10ade687913a55d5112056c8) on Ubuntu 22.04.3 x86_64, invoking the installed sas.sascalc.calculator.sas_gen interface on the VM.

- Steps to Reproduce:
  1. Run vtk-magnetic-probe.py against the fixed VTKReader and inspect magnetic-only.vtk.
  2. Read its valid tetrahedral CELL_DATA VECTORS and empty POINT_DATA section.
  3. Compare with magnetic-with-point-nuclear.vtk and nuclear-only.vtk controls.

- Expected Behavior:
  A magnetic-only vector attribute should import with zero nuclear SLD, as the reader branch for a lone vector prepares magnetic components.

- Basis for Expected Behavior:
  The VTK reader has an explicit one-vector attribute branch, while the same tetrahedral geometry imports when a nuclear scalar is also present.

- Actual Behavior:
  magnetic-only.vtk returned no data and logged UnboundLocalError: local variable sld_n was not associated with a value; both controls imported.

- Affected Workflow and User Impact:
  Users cannot import a magnetic-only VTK mesh into GenSAS without adding an artificial nuclear attribute.

- Reproducibility:
  Consistently reproducible

### BUG-028: VTK reader discards a valid tetrahedron when a mixed file includes an unsupported triangle

- Environment and Preconditions:
  Pinned SasView 6.2.0 (18c1064ea2703f8d10ade687913a55d5112056c8) on Ubuntu 22.04.3 x86_64, invoking the installed sas.sascalc.calculator.sas_gen interface on the VM.

- Steps to Reproduce:
  1. Run vtk-mixed-probe.py and inspect tetra-only.vtk and tetra-and-triangle.vtk.
  2. Read the mixed two-cell file through fixed VTKReader; inspect the skip message and exception in results.json.
  3. Read tetra-only.vtk with the same tetrahedron as the control.

- Expected Behavior:
  The reader should skip the unsupported triangle and retain the supported tetrahedron and its scalar data, as its own message promises.

- Basis for Expected Behavior:
  The fixed reader explicitly logs that unsupported CELL_TYPE=5 is being skipped; the tetra-only file imports with nuclear SLD 1.0.

- Actual Behavior:
  The mixed file returned no data: after logging the triangle as skipped, it raised ValueError: cannot delete array elements. The tetra-only control imported.

- Affected Workflow and User Impact:
  A valid tetrahedral cell is lost when an unrelated unsupported cell is present in the same VTK mesh.

- Reproducibility:
  Consistently reproducible

### BUG-029: VTK hexahedron faces use crossed diagonals instead of polygon edges

- Environment and Preconditions:
  SasView 6.2.0 at the fixed commit on Ubuntu 22.04.3 x86_64, installed by the standalone Harbor package with the same public runtime archive (harbor-install-receipt.json).

- Steps to Reproduce:
  1. Run vtk-faces-probe.py on the installed VTKReader and inspect hexahedron.vtk and voxel.vtk.
  2. Read both unit-cube files and inspect the first returned face_coordinates in results.json.
  3. Compare each face edge sequence with the corresponding unit-square boundary.

- Expected Behavior:
  Each face of the unit hexahedron should list adjacent boundary vertices in cyclic order; the first bottom face can be 0-1-2-3 or its reverse.

- Basis for Expected Behavior:
  A VTK hexahedron and voxel are the same physical cube with different mandated vertex ordering; a face polygon cannot cross its own diagonals. The voxel control returns the bottom boundary in cyclic order.

- Actual Behavior:
  The hexahedron bottom face is returned as vertices 0-2-3-1, coordinates (0,0)-(1,1)-(0,1)-(1,0), crossing the square diagonals. The voxel control returns (0,0)-(0,1)-(1,1)-(1,0).

- Affected Workflow and User Impact:
  Generic Scattering Calculator receives self-crossing hexahedron face geometry, corrupting the rendered/processed finite-element mesh even though the file imports.

- Reproducibility:
  Consistently reproducible

### BUG-030: Stop Fit on a participating page starts another fit during constrained fitting

- Environment and Preconditions:
  Fixed SasView 6.2.0 at commit 18c1064ea2703f8d10ade687913a55d5112056c8 on Ubuntu 22.04.3/Xorg. Two sphere Fit pages participate in a DREAM constrained fit with M9.scale=M8.scale and M9.radius=M8.radius; additional configured pages are present in the same session.

- Steps to Reproduce:
  1. Prepare the two participating sphere pages and add the scale and radius constraints in Constrained or Simultaneous Fit.
  2. Start the DREAM constrained run and wait until its log shows active progress and the participating M9 page displays Stop fit.
  3. Click Stop fit on M9, then choose Deactivate in the Existing Constraints prompt. Observe the M9 control and both fit progress streams.
  4. For comparison, allow a separate constrained fit with the same ties to complete without using the page-local Stop fit button.

- Expected Behavior:
  Stop fit should stop the active constrained run or clearly reject a page-local stop without starting a second fit.

- Basis for Expected Behavior:
  The participating page presents the command as Stop fit while constrained fitting is active. The separate no-stop control completes as one constrained run; starting an additional fit is inconsistent with the stop command's visible state and purpose.

- Actual Behavior:
  Clicking Stop fit opened Existing Constraints instead of stopping the constrained run. After Deactivate, a new M9 single-page fit started at 03:37:58 while the constrained fit also logged progress at that time. The M9 fit completed after about 51 seconds. The original constrained run was not stopped by the page-local action.

- Affected Workflow and User Impact:
  A user trying to stop a costly constrained fit can launch a separate fit on a participating page and leave the original work running, consuming additional time and making fit progress and results ambiguous.

- Reproducibility:
  Consistently reproducible

### BUG-031: Unchecking Magnetism leaves a magnetic 2D sphere result active

- Environment and Preconditions:
  Fixed SasView 6.2.0 at the pinned commit on Ubuntu 22.04.3/Xorg. A GUI sphere 2D theory page has scale=1, background=0.001, sld=1, sld_solvent=6, radius=50 and magnetic sld_M0=10 with mtheta=90.

- Steps to Reproduce:
  1. Enable Magnetism, compute the 2D sphere theory and export its qx/qy/intensity rows.
  2. Uncheck Magnetism on the same page, compute again and export the off-state result on the same grid.
  3. Compare the two GUI exports point by point; calculate the same q grid with M0=0 through the installed sasmodels interface as a nonmagnetic control.

- Expected Behavior:
  With Magnetism unchecked, the 2D result should use nonmagnetic sphere scattering rather than retain the magnetic-on asymmetric intensity field.

- Basis for Expected Behavior:
  The GUI checkbox explicitly disables Magnetism. The installed sphere backend with M0=0 supplies an independent nonmagnetic calculation on the same q grid; changing the enabled state should change a result that depends on nonzero magnetic parameters.

- Actual Behavior:
  Both GUI exports contain 22,500 qx/qy/intensity rows and all corresponding intensities are identical, even though the second screenshot shows Magnetism unchecked. The off-state export ranges from 0.001 to 6003.04; the installed M0=0 calculation on the same grid peaks near 1301.646, with a maximum pointwise difference of 4786.902 from the unchecked GUI result.

- Affected Workflow and User Impact:
  Users comparing magnetic and ordinary 2D scattering can unknowingly keep the magnetic result after disabling the option, producing incorrect visual and exported intensity comparisons.

- Reproducibility:
  Consistently reproducible

### BUG-032: A project containing 2D image data fails to reopen and loses its datasets

- Environment and Preconditions:
  Fixed SasView 6.2.0 at the pinned commit on Ubuntu 22.04.3/Xorg. Load a test 2D PNG through the GUI image reader and bundled scattering.txt as 1D data; both appear in Data Explorer before saving.

- Steps to Reproduce:
  1. Save a JSON project containing the displayed 2D image data and the 1D scattering.txt curve.
  2. Restart SasView cleanly in the same guest and open that saved project through File > Open Project.
  3. Inspect Data Explorer and the application log; as a control, save and reopen a separate project with only the same 1D curve.

- Expected Behavior:
  Open Project should restore the saved 2D and 1D datasets from its JSON state.

- Basis for Expected Behavior:
  The JSON saved by the GUI contains entries for both datasets. File > Open Project is the application's restore workflow, and the same command restores a separate 1D-only project after the clean restart.

- Actual Behavior:
  The 2D-plus-1D project file was written with both data entries, but reopening it after restart left Data Explorer empty and logged Project load failed with 'NoneType' object has no attribute 'encode'. Neither dataset returned. The 1D-only control project reopened and restored its curve without that error.

- Affected Workflow and User Impact:
  A user who saves an analysis containing imported 2D image data cannot restore that project, and the accompanying 1D work also disappears from the reopened session.

- Reproducibility:
  Consistently reproducible
