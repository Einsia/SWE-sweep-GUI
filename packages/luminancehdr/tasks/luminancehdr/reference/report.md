# Bug QA Report

## Basic Information

- Software Under Test: Luminance HDR
- Software Version: 2.6.1_GIT-e1c7cc, pinned commit e1c7cc3a9d9258133e54c6774e2fd2285fa4ea5f
- Shared Test Environment: BUG-001 through BUG-005 used Ubuntu 22.04.3 x86_64, Linux 5.15.0-100-generic, GNOME/Xorg 1920x1080, Qt 5.15.3. BUG-006 through BUG-008 used the same fixed-pin GUI/CLI in a Ubuntu 22.04 container with Xvfb 1920x1080 and Openbox. Verification commands used en_US.UTF-8 and TZ=UTC.

## Bug List

### BUG-001: Saving OpenEXR without a typed filename extension fails

- Environment and Preconditions:
  An unsaved HDR was created in the GUI from exposure-1.jpg, exposure-2.jpg and exposure-3.jpg. The Save As dialog targeted writable /home/qa with OpenEXR selected.

- Steps to Reproduce:
  1. Open Save As for the unsaved HDR and select OpenEXR.
  2. Enter `med047-extensionless` as the filename, with no suffix, and click Save.

- Expected Behavior:
  The HDR should save as a valid OpenEXR image, appending `.exr` when needed or accepting the selected format without requiring a manually typed suffix.

- Basis for Expected Behavior:
  The Save As dialog offers OpenEXR as the selected file type. Saving the same HDR with an explicit `.exr` suffix succeeds; the selected format should determine the output format.

- Actual Behavior:
  The GUI displays `Failed to save /home/qa/med047-extensionless`, and no file with that basename appears. As a control, `med047-control.exr` saves successfully as a 3,340-byte OpenEXR file.

- Affected Workflow and User Impact:
  A user selecting OpenEXR cannot save this HDR with an extensionless name and must correct the filename before saving.

- Reproducibility:
  Consistently reproducible

### BUG-002: Accepting a small HDR blocks the main window during preview rendering

- Environment and Preconditions:
  Use the fixed Ubuntu/Xorg build on an eight-vCPU t3.2xlarge. The ten 320x240 JPEGs in `exif177-standard-fixtures.tar.gz` contain two five-shot EXIF brackets. Keep the Preview panel visible and use the HDR Wizard default Profile 1 (Debevec, Triangular, Linear), with automatic anti-ghosting off.

- Steps to Reproduce:
  1. Load all ten JPEGs into New HDR Image and click Next.
  2. Click Compute HDR, wait for HDR Preview, then click Accept This HDR.
  3. When the main window appears, click File and observe whether its menu opens for at least five minutes.

- Expected Behavior:
  The main window should accept File-menu and Save As actions promptly after Accept This HDR returns.

- Basis for Expected Behavior:
  Accept This HDR completes the Wizard. The same fixed GUI previously accepted a three-JPEG HDR and opened File > Save As to produce an OpenEXR file. A 320x240 image should not make the main window unresponsive for minutes.

- Actual Behavior:
  HDR Preview appeared and Accept This HDR returned to the main window by 06:57:33 UTC. File clicks did not open its menu. At 07:03:23 UTC, at least 5 min 49 s later, the window was still unresponsive. PID 40667 remained alive and used CPU. A 07:01:34 main-thread stack showed `PreviewPanel::updatePreviews` and Ferradans tone mapping inside `MainWindow::load_success`. The process was stopped after this bounded observation; eventual completion was not determined.

  This failure occurs after a JPEG HDR has been accepted. The sampled preview path is a possible downstream stall; the observation does not establish eventual completion.

- Affected Workflow and User Impact:
  The newly created HDR cannot be saved or edited through the GUI during the measured multi-minute stall.

- Reproducibility:
  Consistently reproducible

### BUG-003: Auto Levels threshold updates thumbnails but not the main HDR preview

- Environment and Preconditions:
  Use the fixed Ubuntu/Xorg GUI at 1920x1080. Open the supplied 320x240 `autolevel-gradient.hdr` (made with `convert -size 320x240 gradient:black-white autolevel-gradient.hdr`). Select Gamma 2.2 Mapping and keep Auto Levels checked.

- Steps to Reproduce:
  1. Open the Auto Levels threshold popover and observe the default 0.985 value.
  2. Drag its slider to 0.888, then close and reopen the popover to verify that the valid new value persists.
  3. Compare the central HDR preview with the right-side thumbnails before and after the change.

- Expected Behavior:
  A threshold change that alters the Auto Levels thumbnails should also update the central preview of the same HDR.

- Basis for Expected Behavior:
  Auto Levels is a display control for this HDR. Issue #58 describes this exact discrepancy. The same central preview updates when Mapping is changed from Gamma 2.2 to Linear, confirming that it is live.

- Actual Behavior:
  The threshold persisted at 0.888. In paired full-desktop screenshots, 57,828 RGB pixels changed in the thumbnail crop while zero pixels changed in the central image crop. The main image remained identical. As a normal control, switching to Linear Mapping changed 765,604 pixels in that central crop.

- Affected Workflow and User Impact:
  Users cannot judge their Auto Levels threshold adjustment from the main working image, although thumbnails show its effect.

- Reproducibility:
  Consistently reproducible

### BUG-004: Opening the supplied tiled TIFF blocks the HDR image loader for minutes

- Environment and Preconditions:
  Use the fixed Ubuntu/Xorg GUI at commit `e1c7cc3a9d9258133e54c6774e2fd2285fa4ea5f`. Start a fresh process with no HDR open. The original issue #289 attachment `issue289-myfile.tif` is a 600x650 four-sample tiled TIFF. The strip-TIFF control also changes ExtraSamples from 0 to 2.


- Steps to Reproduce:
  1. Press Ctrl+O for Open HDR image, enter the path to `issue289-myfile.tif`, and confirm.
  2. Wait at least two minutes, then click File in the main window.
  3. In a separate fresh process, open `issue289-control-rgba-strip.tif` by the same path and click File.

- Expected Behavior:
  The original TIFF should open or be rejected promptly with a format error, leaving the main window responsive.

- Basis for Expected Behavior:
  Issue #289 links this exact file. Pillow decodes it. The fixed GUI opens the four-channel strip control with identical visible RGB pixels and accepts File-menu input. The original encoding should not leave the main window unusable for minutes.

- Actual Behavior:
  The fresh target process logged 651 lines, including repeated `Can not read scanlines from a tiled image.` errors. More than two minutes after selection, the loading progress bar remained, no file tab appeared, and File did not open its menu. The process was alive and using CPU. A main-thread sample showed preview generation in Ferradans/FFTW after the read errors. The process was stopped at 10:32:10 UTC; eventual completion was not determined. The separate strip control opened in about eight seconds and its File menu responded.

  The observed failure begins during tiled-file import with repeated decoder errors and no file tab.

- Affected Workflow and User Impact:
  A user cannot open the supplied TIFF or use the main window during the observed multi-minute stall, and the GUI gives no actionable error.

- Reproducibility:
  Consistently reproducible

### BUG-005: Reinhard 02 Use Scales adds a mirrored artifact to a one-highlight HDR

- Environment and Preconditions:
  Use the fixed Ubuntu 22.04/Xorg Luminance HDR 2.6.1_GIT-e1c7cc at commit `e1c7cc3a9d9258133e54c6774e2fd2285fa4ea5f`. The supplied `issue281-flat.exr` is a 320x240 float RGB image generated by `make_issue281_exr.cpp`: one bright Gaussian spot centered near (88,72) on a flat dark background, with no second object near the opposite corner. The GUI uses a 256x192 preview; the CLI outputs are 320x240.


- Steps to Reproduce:
  1. Open `issue281-flat.exr` with Ctrl+O and select Reinhard '02 in Operator.
  2. Keep Key Value 0.18 and Phi 1.00. Leave Use Scales unchecked and click Update preview. Observe the global LDR result.
  3. Return to the same HDR tab, check Use Scales, and click Update preview again without changing the other controls. Compare the local LDR result with the global one.
  4. For a pixel-level comparison, run the fixed CLI on the same EXR with `--tmo reinhard02 --tmoR02Key 0.36 --tmoR02Phi 1.0`, changing only `--tmoR02Scales false` to `true` between outputs.

- Expected Behavior:
  Local tone mapping may change contrast around the one real highlight, but it should not create a new bright-rim/dark-core object in the otherwise flat region diagonally opposite it.

- Basis for Expected Behavior:
  The supplied generator defines exactly one off-center highlight. Issue #281 reports that Use Scales can overlay a flipped result. The matched global GUI preview and global CLI PNG on the same fixed build contain no second object; tone mapping should change display contrast without inventing scene structure.

- Actual Behavior:
  The global GUI preview shows only the upper-left highlight. With Use Scales checked, the local GUI preview gains a bright-rim/dark-core artifact in the lower-right region near the highlight's 180-degree mirror position. The CLI pair reproduces it: in x=180..279,y=130..219, 510 pixels of the local PNG are over 20 mean RGB levels brighter and 2,143 over 20 levels darker than the global PNG. At (220,160), local RGB is (0,0,0) versus global (26,21,16). A repeat local CLI run has identical decoded RGB pixels despite a different PNG file hash.

- Affected Workflow and User Impact:
  Reinhard 02 local tone mapping inserts false image structure, so the result cannot faithfully represent the source HDR without correction or another mode.

- Reproducibility:
  Consistently reproducible

### BUG-006: Radiance HDR round trip reduces nonzero pixel values by about 179 times

- Environment and Preconditions:
  Use the fixed CLI `luminance-hdr-cli` and the supplied 320x240 `radiance-source.exr` containing nonzero float RGB values. Work in a writable directory. The original issue bracket is unavailable; this is a disclosed substitute EXR test at the supported CLI interface.

- Steps to Reproduce:
  1. In a writable directory such as `/home/qa/output`, run `/opt/swe-gui/apps/luminancehdr/bin/luminance-hdr-cli --load /opt/swe-gui/materials/luminancehdr/radiance-source.exr --save roundtrip.hdr`.
  2. In the same directory, run `/opt/swe-gui/apps/luminancehdr/bin/luminance-hdr-cli --load roundtrip.hdr --save roundtrip.exr` and, as a direct control, `/opt/swe-gui/apps/luminancehdr/bin/luminance-hdr-cli --load /opt/swe-gui/materials/luminancehdr/radiance-source.exr --save direct.exr`.
  3. Decode the source, `roundtrip.exr`, and `direct.exr` as floating-point OpenEXR pixels and compare the same nonzero coordinates.

- Expected Behavior:
  Saving and reloading the same HDR image through the supported Radiance format should approximately preserve its radiometric pixel values, allowing for format quantization.

- Basis for Expected Behavior:
  The CLI help exposes `--load HDR_FILE` and `--save HDR_FILE` without a tone-mapping request. A file-format round trip represents the same HDR scene; the direct EXR save control preserves the source values.

- Actual Behavior:
  All three CLI operations reported success and no tone mapping. At (100,100), source and direct control RGB were (12.5078125, 10, 7.50390625); the Radiance round-trip result was (0.06982422, 0.05566406, 0.04150391), ratios of about 0.00558, 0.00557 and 0.00553.

- Affected Workflow and User Impact:
  Reopening a saved Radiance HDR changes the numeric image data substantially, so downstream HDR processing receives much darker radiometric values than the original.

- Reproducibility:
  Consistently reproducible

### BUG-007: Batch HDR keeps the previous folder's image list after selecting a new input folder

- Environment and Preconditions:
  Use the fixed GUI with Batch HDR bracket count 3. An empty directory is saved as the initial input. A separate writable input directory contains the three JPEGs in supplied `batch-snapshot/`; a three-image EXIF bracket is available as a normal processing control.

- Steps to Reproduce:
  1. Open Batch HDR with the saved empty input directory, then choose the directory containing the three `batch-snapshot/` JPEGs in the same dialog.
  2. Click Start and observe the bracket-count warning.
  3. Close and reopen Batch HDR on the same selected directory, then click Start again; separately run the supplied EXIF bracket to a writable output folder.

- Expected Behavior:
  Start should use the three files in the currently displayed input directory rather than the list from the previously saved empty directory.

- Basis for Expected Behavior:
  The Batch HDR dialog exposes an Input directory selector and Number of bracketed images. Reopening the dialog on the same three-file directory enumerates all three names, and the EXIF bracket control successfully creates an HDR.

- Actual Behavior:
  Immediately after changing the folder, Start warned `Total number of pictures must be a multiple of number of bracketed images` even though the selected directory held three JPEGs and the bracket count was 3. Reopening listed all three files. The first set then stopped for missing EXIF, which limits that control; the separate EXIF set completed and wrote an HDR.


- Affected Workflow and User Impact:
  A user changing the input folder in an open Batch HDR dialog cannot start a valid three-image batch without reopening the dialog.

- Reproducibility:
  Consistently reproducible

### BUG-008: Batch Tone Mapping silently replaces one output when input files share a basename

- Environment and Preconditions:
  Use the fixed GUI with one worker, one Mantiuk06 preset, TIFF output and 100% width. The supplied `batch-a/scene.exr` and `batch-b/scene.exr` are distinct HDR images with the same basename. Use separate writable output directories for the combined and individual runs.

- Steps to Reproduce:
  1. Add both `scene.exr` files to one Batch Tone Mapping run with the same preset and start it.
  2. Inspect the completed status and output directory.
  3. Process A and B separately with identical settings into two other directories, then compare file counts and output content.

- Expected Behavior:
  A batch that accepts two distinct source images should preserve two results or warn before a name collision discards one.

- Basis for Expected Behavior:
  Batch Tone Mapping accepts both paths and reports `All tasks completed`. Each source alone produces a distinct TIFF under the same settings; completing two jobs should retain both distinct outputs or present a collision decision.

- Actual Behavior:
  The combined run reported all tasks completed but left one TIFF. Its SHA-256 and content matched the B-only result (`33c799b5...`), while the A-only result differed (`554afcbf...`). No collision warning appeared.

- Affected Workflow and User Impact:
  One processed image is silently lost from a batch when inputs in different folders share a basename, requiring separate runs or manual renaming.

- Reproducibility:
  Consistently reproducible

### BUG-009: Batch HDR closes its dialog without reporting an output-write failure for an unwritable destination

- Environment and Preconditions:
  Luminance HDR 2.6.1_GIT-e1c7cc, pin e1c7cc3a9d9258133e54c6774e2fd2285fa4ea5f, unmodified fixed installed build. Ubuntu 22.04 x86_64/Xvfb, 1920x1080. The GUI ran as the unprivileged nobody user. Three EXIF JPEGs from /opt/swe-gui/materials/luminancehdr were used with a root-owned mode-0555 destination and a writable mode-0777 control destination. The result is specific to those user and directory permissions.

- Steps to Reproduce:
  1. Prepare a readable input folder by copying A-1-bias-4-t1_8.jpg, A-2-bias-2-t1_32.jpg and A-3-bias+0-t1_128.jpg from /opt/swe-gui/materials/luminancehdr. In an accessible disposable working directory, have the setup user create two empty destination directories: write-target-0555 owned by root with mode 0555, and write-control-0777 with mode 0777. Parent directories must permit nobody to traverse them; the input JPEGs must be readable. Use a separate writable profile and the existing Xvfb/X11 access for nobody. Run the fixed GUI as the archived unprivileged nobody user and open Batch HDR on the prepared three-JPEG folder.
  2. Select the root-owned mode-0555 write-target-0555 directory as output and click Start; the ready screenshot and recorded click establish that Start was selected.
  3. Observe the closed batch dialog and absence of output. The archive includes the same outcome with HDR and EXR formats.
  4. For the control, process the identical bracket into write-control-0777 with the same user; inspect the valid output and success text.

- Expected Behavior:
  When output cannot be written, Batch HDR should retain or present an actionable failure message identifying that the operation failed so the user can choose a writable destination.

- Basis for Expected Behavior:
  The normal writable control creates valid files and reports completion. A failed output operation should give usable failure feedback; silently returning to the main window provides none.

- Actual Behavior:
  For the mode-0555 target, the Batch HDR dialog closed during writing, no output file was created, and no actionable error remained visible. This was observed for HDR and EXR. The main process stayed alive. The writable control produced valid 320x240 HDR and EXR files and displayed Written and Completed without errors.

- Affected Workflow and User Impact:
  The batch produces no deliverable and removes the dialog without explaining the failure, leaving the user without a reported cause or a direct recovery action.

- Reproducibility:
  Consistently reproducible
