# Bug QA Report

## Basic Information

- Software Under Test: ilastik
- Software Version: 1.4.2rc1; pinned commit 2edff03909280350d1f8810599a2c2049428c668
- Shared Test Environment: ilastik 1.4.2rc1 at pinned commit 2edff03909280350d1f8810599a2c2049428c668 on Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic x86_64, GNOME/Xorg 1920x1080, LANG=en_US.UTF-8, Python 3.11.18, Qt 5.15.15, PyQt 5.15.11. Guest system zone was directly sampled as Asia/Hong_Kong (+08:00); GNOME session timezone is unknown, while the displayed clock showed a +08:00 offset and host-side command execution used TZ=UTC.

## Bug List

### BUG-001: Autocontext invalid feature scale shows an AttributeError instead of a scale correction dialog

- Verification Method: execution in the test virtual machine (selected-build VM).

- Environment and Preconditions:
  An Autocontext (2-stage) project with a 16x16 uint8 image from small.h5 and Gaussian Smoothing sigma 10.0 selected in Feature Selection. This was exercised in the actual desktop GUI.

- Steps to Reproduce:
  1. Create an Autocontext (2-stage) project and add the 16x16 small.h5 image through Input Data.
  2. Open Feature Selection, select Gaussian Smoothing sigma 10.0, and apply the selection.

- Expected Behavior:
  The oversized scale should produce the feature-scale constraint message identifying sigma 10.0 as too large and allowing correction in Feature Selection.

- Basis for Expected Behavior:
  Pinned runtime opFeatureSelection.py lines 167-185 explicitly calls getInvalidScales() and raises FeatureSelectionConstraintError; featureSelection/__init__.py defines its user message as 'Some of your selected feature scales are too large for your dataset.' Autocontext's pinned workflow stores featureSelectionApplets as a list, so the singular attribute lookup is inconsistent. The sigma 0.3 GUI control completed normally.

- Actual Behavior:
  The GUI instead displayed AttributeError("'AutocontextTwoStage' object has no attribute 'featureSelectionApplet'"). The separate sigma 0.3 control completed with one selected feature and no error dialog.

- Affected Workflow and User Impact:
  The invalid selection did not complete, and the raw exception did not tell the user which scale to change or provide the expected navigation.

- Reproducibility:
  Consistently reproducible

### BUG-002: Failed new-project creation leaves an existing project path as an empty file without an error

- Verification Method: execution in the test virtual machine (selected-build VM).

- Environment and Preconditions:
  A scratch Pixel Classification project, nickname.ilp, was open in one ilastik instance. A second ilastik instance created a new project at the same path. An intact HDF5 copy measured 2,356,404 bytes before the conflicting action.

- Steps to Reproduce:
  1. Keep nickname.ilp open in the first ilastik window.
  2. In the second window, choose New Project and enter the same nickname.ilp path.
  3. Accept the replace confirmation, then inspect the resulting window and the project file with stat, sha256sum, file and h5py.

- Expected Behavior:
  After the user confirms replacement, the resulting path should contain a readable new project, or a creation failure should be explained and leave a recoverable valid project file.

- Basis for Expected Behavior:
  The replace prompt authorizes overwriting the prior project; it does not authorize a zero-byte unusable result. The pinned manual USER_WORKFLOW.md describes .ilp projects as HDF5 files storing workflow data. A preserved pre-action copy is readable HDF5, while both the observed target path and subsequent h5py read show no valid project.

- Actual Behavior:
  After the user confirmed replacement, the second window showed No Project Loaded without an explanatory error. The target path became 0 bytes with SHA256 e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855. A subsequent h5py open reported 'truncated file: eof = 96, sblock->base_addr = 0, stored_eof = 2356404'. The preserved baseline remained 2,356,404 bytes.

- Affected Workflow and User Impact:
  The confirmed replacement left neither a loadable new project nor a readable prior project at that path, and the GUI offered no explanation of the failure.

- Reproducibility:
  Consistently reproducible

### BUG-003: Multicut probability threshold resets to 0.5 after project serialization

- Verification Method: execution in the test virtual machine (selected-build VM).

- Environment and Preconditions:
  ilastik 1.4.2rc1 at pinned commit 2edff03909280350d1f8810599a2c2049428c668 on the Ubuntu 22.04 VM. The real Multicut operator and serializer were tested with a valid HDF5 project group; the user-facing GUI exposes a Threshold spinbox wired to the operator's ProbabilityThreshold slot.

- Steps to Reproduce:
  1. In the pinned environment, create OpMulticut and set Beta=0.42, ProbabilityThreshold=0.23 and SolverName=qa-solver-marker.
  2. Serialize the operator with MulticutSerializer to an HDF5 file and inspect the multicut group keys.
  3. Create a fresh OpMulticut, deserialize from the same file and compare all three settings.

- Expected Behavior:
  The user-set probability threshold should restore as 0.23, alongside the other Multicut settings.

- Basis for Expected Behavior:
  The pinned GUI labels the control Threshold and writes it to ProbabilityThreshold; the Multicut applet registers MulticutSerializer for project persistence. Issue #3203 explicitly specifies save/reopen persistence and has no comments, while Beta and SolverName persist in the same actual round trip. The later fix commit is context, not the sole contract.

- Actual Behavior:
  The saved multicut group contains Beta, SolverName and StorageVersion but omits ProbabilityThreshold. On a fresh operator, Beta remains 0.42 and SolverName remains qa-solver-marker, while ProbabilityThreshold resets from 0.23 to its default 0.5.

- Affected Workflow and User Impact:
  Project persistence loses the user's selected Multicut threshold, so a subsequent load can use the default setting. This check did not execute a complete GUI workflow or compare final segmentations.

- Reproducibility:
  Consistently reproducible

### BUG-004: WSDT Invert Probabilities setting resets to false after project serialization

- Verification Method: execution in the test virtual machine (selected-build VM).

- Environment and Preconditions:
  ilastik 1.4.2rc1 at pinned commit 2edff03909280350d1f8810599a2c2049428c668 on the Ubuntu 22.04 VM. The real WSDT operator and serializer were used with a valid HDF5 project group; the GUI exposes an Invert Probabilities checkbox wired to this operator setting.

- Steps to Reproduce:
  1. Create the pinned OpCachedWsdt and set InvertPixelProbabilities=True, Threshold=0.37 and MinSize=37.
  2. Serialize with the pinned WsdtSerializer to an HDF5 file and inspect the wsdt group keys.
  3. Create a fresh OpCachedWsdt, deserialize the same file and compare the three settings.

- Expected Behavior:
  The user's Invert Probabilities selection should restore as true along with other WSDT settings.

- Basis for Expected Behavior:
  The pinned GUI labels and wires an Invert Probabilities checkbox to InvertPixelProbabilities, and WsdtApplet registers WsdtSerializer for project persistence. Issue #3252 expressly asks that this state be saved and loaded and has zero comments. Threshold and MinSize actually persist in the same round trip; the later fix is supporting context only.

- Actual Behavior:
  The saved wsdt group contains Threshold and MinSize but no InvertPixelProbabilities. A fresh operator restores Threshold=0.37 and MinSize=37 while InvertPixelProbabilities changes from true to its default false.

- Affected Workflow and User Impact:
  Project persistence loses the WSDT input inversion choice. This check did not perform a desktop save/reopen or compare resulting watershed output.

- Reproducibility:
  Consistently reproducible

### BUG-005: WSDT Threshold editor discards a replacement digit after Backspace

- Verification Method: execution in the test virtual machine (selected-build VM).

- Environment and Preconditions:
  Pinned ilastik 1.4.2rc1 on Ubuntu 22.04. The real WsdtGui, OpCachedWsdt and a 10x10x1 input ran inside an offscreen Qt application with en_US locale. Its Threshold box has two decimals, range 0–1 and step 0.1.

- Steps to Reproduce:
  1. Set the real WSDT Threshold box to 0.10, focus it, and place the cursor immediately after the digit 1.
  2. Press Backspace, then type 2, then press Return.
  3. Compare the editor text and operator value against a plain QDoubleSpinBox with the same decimals, range and step receiving the same keystrokes.

- Expected Behavior:
  Deleting the 1 should leave the partial decimal 0.0 and typing 2 should produce 0.20, as in the matched plain Qt control.

- Basis for Expected Behavior:
  The Threshold box is a user-editable numeric setting. A matched plain Qt box accepts the exact edit sequence, while PR #3258 describes the same zero-padding and ignored next keystroke; the visible maintainer comment agrees it is troublesome. The later fix does not by itself define the expectation.

- Actual Behavior:
  In the pinned WSDT widget, Backspace changed 0.10 immediately to 0.00 and the following 2 and Return left 0.00 (operator 0.0). The matched plain Qt control showed 0.0 after Backspace and 0.20 after typing 2.

- Affected Workflow and User Impact:
  Natural delete-and-replace editing of this threshold fails and can leave the operator at an unintended value. The test used the real GUI widget under offscreen Qt, not a full desktop workflow.

- Reproducibility:
  Consistently reproducible

### BUG-006: Reloaded WSDT pixel pitch causes superpixel generation to fail

- Verification Method: execution in the test virtual machine (selected-build VM).

- Environment and Preconditions:
  Pinned ilastik 1.4.2rc1 on Ubuntu 22.04. A real WsdtSerializer round trip with nonempty PixelPitch=[1.0,1.0] changes the slot value to ndarray; real OpWsdt processes a 32x32x1 yxc probability image with BlockwiseWatershed=False, Sigma=0.3 and MinSize=2.

- Steps to Reproduce:
  1. Set PixelPitch=[1.0,1.0] on OpCachedWsdt, serialize it with the pinned WsdtSerializer to HDF5, and deserialize into a fresh operator.
  2. Pass the reloaded PixelPitch into the pinned OpWsdt and request Superpixels for the 32x32x1 image.
  3. Repeat with the identical image, parameters and pixel-pitch values supplied as the original list.

- Expected Behavior:
  The same numeric pixel pitch should allow WSDT superpixel generation after project deserialization.

- Basis for Expected Behavior:
  The pinned serializer writes and reloads PixelPitch, so stored settings are intended to remain usable. PR #3237 expressly identifies ndarray after deserialization and a broken Multicut path. The same-value list control actually generated labels; this expectation does not rest only on the later fix.

- Actual Behavior:
  The saved list reloaded as ndarray [1.0,1.0]. The output request failed with RequestError caused by ValueError at pinned opWsdt.py line 195: `PixelPitch.value == []` could not broadcast shapes (2,) and (0,). The list control returned a 32x32x1 label array.

- Affected Workflow and User Impact:
  A reloaded nonempty pixel-pitch setting blocks WSDT superpixel generation in this component path.

- Reproducibility:
  Consistently reproducible

### BUG-007: Updating default blockwise WSDT fails because Blocking lacks numberOfBlocks

- Verification Method: execution in the test virtual machine (selected-build VM).

- Environment and Preconditions:
  The selected ilastik 1.4.2rc1 build at commit 2edff03909280350d1f8810599a2c2049428c668 on Ubuntu 22.04, with its installed ELF dependency. Real OpWsdt received a 32x32x1 yxc probability image, Sigma=0.3, MinSize=2 and default empty PixelPitch. BlockwiseWatershed=True is the pinned default. To reach the applet computation path, OpCachedWsdt.FreezeCache was set to False, matching the pinned GUI's Update Watershed behavior.

- Steps to Reproduce:
  1. Create the pinned OpWsdt, connect the image, and request Superpixels with its default BlockwiseWatershed=True.
  2. Inspect the nested exception and the Blocking object returned by the installed elf.parallel.common.get_blocking.
  3. Repeat with only BlockwiseWatershed=False as a compatibility-mode control.
  4. For the applet wrapper, repeat both mode requests on real OpCachedWsdt with FreezeCache=False so cached output is actually recomputed.

- Expected Behavior:
  The default blockwise branch should generate superpixels for this valid small image, as the compatibility branch does.

- Basis for Expected Behavior:
  The pinned OpWsdt explicitly defaults BlockwiseWatershed to True and exposes Superpixels as its output. The exact same image and other parameters produced a 32x32x1 label array when the mode was False. The original blockwise source commit documents a parallel watershed path; the actual target/control and installed API establish the defect in this build. The pinned WSDT GUI's Update Watershed handler unfreezes OpCachedWsdt, and the real unfrozen wrapper was checked with the same control.

- Actual Behavior:
  The default request failed with RequestError caused by AttributeError at pinned opWsdt.py line 76: 'Blocking' object has no attribute 'numberOfBlocks'. Direct inspection confirmed that absence. The nonblockwise control produced a 32x32x1 label array. The real OpCachedWsdt with FreezeCache=False produced the same nested error on blockwise True and a 32x32x1 array on False.

- Affected Workflow and User Impact:
  Updating WSDT superpixels through the selected build's unfrozen cached-operator path fails with the default blockwise setting before block processing. The full desktop button was not clicked.

- Reproducibility:
  Consistently reproducible

### BUG-008: Float Prediction Mask visualization raises NotImplementedError

- Verification Method: execution in the test virtual machine (selected-build VM).

- Environment and Preconditions:
  Selected ilastik 1.4.2rc1 on Ubuntu 22.04 with its bundled Volumina and an offscreen Qt application. A 2x2 binary mask has float32 values 0.0/1.0; the matched control uses uint8 values 0/1. The pinned ilastik binary-mask helper constructs a non-normalized ColortableLayer.

- Steps to Reproduce:
  1. Pass the float32 binary mask through the pinned Volumina ColortableImageRequest with a 256-entry color table and no normalization.
  2. Request a QImage, then repeat with the identical binary values as uint8 through the same request class.
  3. Inspect the pinned LayerViewerGui binary-mask helper and ColortableLayer configuration to map this request to the Prediction Mask display path.

- Expected Behavior:
  A float-valued binary Prediction Mask should display, or be handled without a raw image-request exception, as the matching uint8 mask displays.

- Basis for Expected Behavior:
  Open issue #3104 describes this exact float-mask display failure and expects rendering or safe hiding. Its full eight-comment discussion was checked; no maintainer marked the error intentional. The pinned ilastik helper uses ColortableLayer without normalization, and the same-value uint8 control rendered successfully.

- Actual Behavior:
  The float32 image request raised NotImplementedError at pinned volumina colortable.py line 121; the uint8 request returned a 2x2 QImage.

- Affected Workflow and User Impact:
  The Prediction Mask visualization path fails for float mask data.

- Reproducibility:
  Consistently reproducible

### BUG-009: NPY input under a .zarr-named parent is rejected as an unrecognized format

- Verification Method: execution in the test virtual machine (selected-build VM).

- Environment and Preconditions:
  Selected ilastik 1.4.2rc1 at commit 2edff03909280350d1f8810599a2c2049428c668 on Ubuntu 22.04. Two byte-identical valid 8x8 uint8 NPY files exist at sample.zarr/image.npy and sample_plain/image.npy.

- Steps to Reproduce:
  1. Create the two NPY paths with the provided driver; only the parent-directory name differs.
  2. Pass sample.zarr/image.npy to a fresh pinned OpInputDataReader and request its Output.
  3. Repeat with sample_plain/image.npy, then inspect the installed PathComponents classification of each path.

- Expected Behavior:
  Both valid .npy file paths load the same 8x8 image; a parent directory name should not change the file format.

- Basis for Expected Behavior:
  The selected input reader supports NPY, the exact same NPY bytes load from the ordinary parent, and a .zarr suffix on a directory does not change the child file format. Later commit f614cbb also explains the problematic .zarr convention; it is context, not the sole expectation basis. Public PR #3202 HTML was captured; API comment/review completeness remains unknown.

- Actual Behavior:
  PathComponents classified the target path as external sample.zarr, extension .zarr, internal /image.npy. The real reader raised RuntimeError: unrecognized format; the ordinary-parent control classified as .npy and returned shape 8x8, sum 2016.

- Affected Workflow and User Impact:
  An otherwise readable NPY image inside a .zarr-named directory cannot be added through this input-reader path. This test exercised the real component, not the desktop file chooser.

- Reproducibility:
  Consistently reproducible

### BUG-010: Boolean binary mask is rejected by object connected-component labeling

- Verification Method: execution in the test virtual machine (selected-build VM).

- Environment and Preconditions:
  Selected ilastik 1.4.2rc1 at commit 2edff03909280350d1f8810599a2c2049428c668 on Ubuntu 22.04. An 8x8 binary NPY mask has two components; target stores bool values, matched control stores the same values as uint8.

- Steps to Reproduce:
  1. Generate the two binary NPY masks with the supplied driver.
  2. For each file, connect real pinned OpInputDataReader.Output to OpLabelVolume.Input and request labels.
  3. Compare the dtype, exception and output; inspect pinned Object Extraction wiring for this labeler.

- Expected Behavior:
  The boolean binary mask should enter the connected-components path, or be converted to a supported binary dtype, as the same mask stored as uint8 does.

- Basis for Expected Behavior:
  Open issue #2865 reports boolean masks cannot be used and includes a screenshot of the exact OpLabelVigra dtype error; its public page shows zero comments. The pinned NPY reader accepts the target, and a same-value uint8 mask labels successfully. Object Extraction in the selected build connects SegmentationImage to OpLabelVolume.

- Actual Behavior:
  The bool NPY loaded through OpInputDataReader, but connecting its output to OpLabelVolume raised ValueError: OpLabelVigra dtype numpy.bool_ not supported. The uint8 control produced 8x8 uint32 labels with two foreground components.

- Affected Workflow and User Impact:
  Boolean segmentation masks cannot be used through this object connected-components path without external conversion. The test did not drive the full desktop Object Classification import.

- Reproducibility:
  Consistently reproducible

### BUG-011: WSDT Alpha control permits new blend settings above one

- Verification Method: execution in the test virtual machine (selected-build VM).

- Environment and Preconditions:
  Selected ilastik 1.4.2rc1 at commit 2edff03909280350d1f8810599a2c2049428c668 on Ubuntu 22.04 with real offscreen Qt WsdtGui connected to OpCachedWsdt. The same 32x32x1 probability image and non-blockwise computation are used for target and control.

- Steps to Reproduce:
  1. Open the real pinned WSDT Alpha box and inspect its minimum and maximum.
  2. Set Alpha to 1.0, then to 1.5 through the widget; after each change inspect the bound operator value.
  3. With FreezeCache=False, request Superpixels at each value and observe whether the setting is rejected.

- Expected Behavior:
  A newly entered Alpha above 1.0 should be rejected or constrained to the 0..1 blend interval; loading older saved out-of-range values is a separate compatibility concern.

- Basis for Expected Behavior:
  Open issue #2975 explicitly states the blend parameter should be set only in 0..1 while old saved values may still need loading. Its complete public page has zero comments. A real 1.0 setting and calculation provide a working control.

- Actual Behavior:
  The real GUI range was 0..10. Entering 1.5 left the widget and OpCachedWsdt.Alpha at 1.5, and the real operator computed a 32x32x1 output without a range warning. Alpha=1.0 also computed.

- Affected Workflow and User Impact:
  The WSDT controls allow a user to run segmentation with an out-of-range blend factor. This probe establishes acceptance of the invalid setting; it does not claim that this small image visibly segmented incorrectly.

- Reproducibility:
  Consistently reproducible

### BUG-012: Dotted nicknames collapse distinct HDF5 exports onto one filename

- Verification Method: execution in the test virtual machine (selected-build VM).

- Environment and Preconditions:
  Selected ilastik 1.4.2rc1 at commit 2edff03909280350d1f8810599a2c2049428c668 on Ubuntu 22.04. Real OpDataExport uses HDF5 output, internal path exported_data and filename template {dataset_dir}/{nickname}. Three 8x8x1 images contain constant values 1, 2 and 3.

- Steps to Reproduce:
  1. Export value-1 data with nickname iso.2334 using the provided driver and record the actual path and HDF5 sum.
  2. Export value-2 data with nickname iso.5678 to the same directory, then reread both the path and final HDF5 file.
  3. Export value-3 data with no-dot nickname iso2334 through the same operator as a filename control.

- Expected Behavior:
  Nicknames iso.2334 and iso.5678 should yield distinct output files because their period-separated suffixes are part of the nickname, not an existing file extension.

- Basis for Expected Behavior:
  Open issue #2707 explicitly identifies a nickname such as iso.2334 being truncated despite having no file extension and expects the initial filename to preserve the nickname; its full public page has zero comments. The no-dot control preserves its entire nickname. Distinct source arrays must not overwrite each other through a filename collision.

- Actual Behavior:
  Both dotted nicknames resolved to iso.h5/exported_data. The first wrote sum 64, the second replaced it with sum 128, and the final iso.h5 holds the second data only. The no-dot control wrote iso2334.h5 with sum 192.

- Affected Workflow and User Impact:
  Exports of different samples with dotted nicknames can silently overwrite an earlier sample. The observation comes from the real export operator and HDF5 writer; the desktop settings dialog was not used.

- Reproducibility:
  Consistently reproducible

### BUG-013: Before Size Filter splits a connected object across request tiles

- Verification Method: execution in the test virtual machine (selected-build VM).

- Environment and Preconditions:
  Selected ilastik 1.4.2rc1 at commit 2edff03909280350d1f8810599a2c2049428c668 on Ubuntu 22.04. Real OpLabeledThreshold SIMPLE mode receives an 8x8 single-slice probability map with one isolated pixel and a second object crossing the x=4 tile boundary.

- Steps to Reproduce:
  1. Request the entire connected-component output and record labels at the isolated pixel and both sides of the bridge.
  2. Request the identical image as left x=0..3 and right x=4..7 tiles, then concatenate those returned arrays.
  3. Compare labels for the same pixels between whole and tiled requests.

- Expected Behavior:
  The connected bridge should retain one component identity across the tile boundary, distinct from the isolated pixel, regardless of viewer request shape.

- Basis for Expected Behavior:
  Issue #485 explicitly says the Single Threshold Before size filter layer computes components tilewise and that this is wrong. The installed GUI connects BeforeSizeFilter to this exact operator. A whole-image request gives the correct connected-object control.

- Actual Behavior:
  The whole request labels the isolated pixel 1 and both bridge halves 2. Tiled requests label the isolated pixel 1, bridge left half 2 and bridge right half 1, so one bridge is split while the right half shares the isolated object label.

- Affected Workflow and User Impact:
  The Before size filter diagnostic view can misrepresent connected objects depending on tile requests, making threshold results difficult to inspect reliably.

- Reproducibility:
  Consistently reproducible

### BUG-014: Export setup raises TypeError when a retained subregion exceeds replacement input

- Verification Method: execution in the test virtual machine (selected-build VM).

- Environment and Preconditions:
  Selected ilastik 1.4.2rc1 at commit 2edff03909280350d1f8810599a2c2049428c668 on Ubuntu 22.04. Real OpFormattedDataExport uses yxc float32 0.5 data, saved y/x ROI 20..30, and normalization from 0..1 to uint8 0..255.

- Steps to Reproduce:
  1. Configure the supplied driver with the saved ROI and normalization settings; connect a 32x32x1 input and enable the export transaction.
  2. Repeat the exact configuration with a 16x16x1 input whose dimensions are smaller than the ROI start.
  3. Compare setup exceptions and, where available, preview shape, data range, and pixel value.

- Expected Behavior:
  The smaller replacement input should be rejected as an incompatible dataset or have its export settings corrected with a recoverable, domain-specific error.

- Basis for Expected Behavior:
  Open issue #3097 explicitly identifies the small-image/retained-subregion condition and says a DatasetConstraintError would let Data Selection handle it. The same-value larger input demonstrates that the settings work when the ROI is in bounds.

- Actual Behavior:
  The 32x32 control returns a 10x10x1 uint8 preview with value 128 and range 0..255. The 16x16 target raises TypeError: NoneType object is not subscriptable at output_drange[0] in OpFormattedDataExport.setupOutputs.

- Affected Workflow and User Impact:
  Changing to a smaller dataset can interrupt export configuration with an internal exception instead of a recoverable input validation result.

- Reproducibility:
  Consistently reproducible

### BUG-015: Headless HDF5 rerun fails when an earlier output was truncated

- Verification Method: execution in the test virtual machine (selected-build VM).

- Environment and Preconditions:
  Selected ilastik 1.4.2rc1 at commit 2edff03909280350d1f8810599a2c2049428c668 on Ubuntu 22.04. Use the supplied Pixel Classification project, PNG, and headless script with Probabilities exported to HDF5.

- Steps to Reproduce:
  1. Run the supplied script to export the PNG into a new control.h5, then rerun the identical headless command at that existing valid path.
  2. Copy the valid HDF5 to target.h5 and truncate the copy to 128 bytes, simulating an interrupted prior output.
  3. Run the same headless command at target.h5 and inspect its exit status, log and file hash.

- Expected Behavior:
  A headless batch rerun should recover from or clearly handle a truncated prior output so the requested export can complete without manual filename changes or cleanup.

- Basis for Expected Behavior:
  Open issue #2861 reports failed reruns to corrupted output. Its five-comment discussion records the reporter's overwrite expectation and a maintainer's proposal to recognize truncated-file OSError. Both normal controls show the command can replace a valid existing output.

- Actual Behavior:
  New-file and valid-file rerun each exit 0. The same command at a truncated copy exits 1 with OSError: truncated file: eof = 128 at h5py.File(mode="a"); target.h5 remains 128 bytes with the same hash.

- Affected Workflow and User Impact:
  Batch scripts cannot recover from a previously interrupted HDF5 export and need manual deletion or a changed output path before rerunning.

- Reproducibility:
  Consistently reproducible

### BUG-016: Ordinary local OME-Zarr entry loses selectable resolution levels

- Verification Method: execution in the test virtual machine (selected-build VM).

- Environment and Preconditions:
  Selected ilastik 1.4.2rc1 at commit 2edff03909280350d1f8810599a2c2049428c668 on Ubuntu 22.04. Use the supplied OME-Zarr v0.4 fixture with s0=32x32x1 and s1=16x16x1.

- Steps to Reproduce:
  1. Open the identical OME-Zarr store as a normal local file dataset entry and as a multiscale file-URL entry using the supplied driver.
  2. Inspect each entry's scale list and current lane shape.
  3. Select the full-resolution s0 shape on the multiscale entry and compare its shape with the local-file entry.

- Expected Behavior:
  Both entry routes should expose the store's two levels and allow the user to select the 32x32x1 s0 level.

- Basis for Expected Behavior:
  Issue #3236 reports that Add File remains at a lower resolution while Add Multiscale can switch. The sole maintainer comment identifies FilesystemDatasetInfo missing ActiveScale as the cause; the fixture itself declares both scales.

- Actual Behavior:
  The ordinary FilesystemDatasetInfo has an empty scales map and starts at 16x16x1, with no scale-switch capability. The same store via MultiscaleUrlDatasetInfo exposes s0 and s1 and switches to 32x32x1 s0.

- Affected Workflow and User Impact:
  A locally added OME-Zarr can be processed at reduced resolution without a working level selector.

- Reproducibility:
  Consistently reproducible

### BUG-017: Explicit multiscale URLs give different stores the same stale nickname

- Verification Method: execution in the test virtual machine (selected-build VM).

- Environment and Preconditions:
  Selected ilastik 1.4.2rc1 at commit 2edff03909280350d1f8810599a2c2049428c668 on Ubuntu 22.04. Use two distinct copies of the supplied OME-Zarr v0.4 store with s0=32x32x1 and s1=16x16x1.

- Steps to Reproduce:
  1. Open each store through a root file URL and record its automatically generated nickname.
  2. Open each through an explicit /s1 file URL and record its nickname.
  3. Switch every entry to s0 and compare the nicknames with the selected scale and image shape.

- Expected Behavior:
  Automatic names should distinguish the two containers and reflect the selected resolution level after a scale change.

- Basis for Expected Behavior:
  Issue #3067 describes the scale-key-only nickname as unhelpful; the maintainer's complete ten-comment thread proposes container plus internal path and says the name must update when the scale changes. The two root-URL entries provide a distinct-identity control.

- Actual Behavior:
  Root entries are named two_level.ome and second_store.ome. Both explicit /s1 entries are named s1, and both remain s1 after selecting s0 and receiving 32x32x1 data.

- Affected Workflow and User Impact:
  A project with two multiscale stores can show indistinguishable dataset names, and a displayed scale name can misidentify the data being processed.

- Reproducibility:
  Consistently reproducible

### BUG-018: Mixed HDF5 and TIFF stack selection raises an internal AttributeError

- Verification Method: execution in the test virtual machine (selected-build VM).

- Environment and Preconditions:
  Selected ilastik 1.4.2rc1 at commit 2edff03909280350d1f8810599a2c2049428c668 on Ubuntu 22.04. Use the supplied valid 4x4 HDF5 and TIFF fixtures in the real offscreen StackFileSelectionWidget.

- Steps to Reproduce:
  1. In Create Volume from Image Stack, select a.h5 and b.h5 and observe the resulting file list and OK state.
  2. Select a.h5 and b.tiff in the same chooser; the supplied driver replaces only the native file-picker return with these paths.
  3. Inspect the selection list, OK state and traceback after _selectFiles handles the two selections.

- Expected Behavior:
  Mixed extensions should produce a meaningful unsupported-formats error, or load if supported, without an internal exception.

- Basis for Expected Behavior:
  Issue #2917 reports this exact mixed TIFF/HDF5 stack chooser failure. Its sole maintainer comment says the meaningful-error route is correct and cites the backend's intended multiple-extensions error.

- Actual Behavior:
  Two HDF5 inputs find /raw, add two entries and enable OK. HDF5+TIFF raises AttributeError: 'NoneType' object has no attribute 'visititems' from lsH5N5 in _selectFiles, leaving no selected entries and OK disabled.

- Affected Workflow and User Impact:
  A supported-looking mixed selection cannot create a volume and provides a developer traceback instead of a usable correction message.

- Reproducibility:
  Consistently reproducible

### BUG-019: Opening a project without saving changes its filesystem modification time

- Verification Method: execution in the test virtual machine (selected-build VM).

- Environment and Preconditions:
  Selected ilastik 1.4.2rc1 at commit 2edff03909280350d1f8810599a2c2049428c668 on Ubuntu 22.04. Use the included valid Pixel Classification .ilp and two byte-identical copies with the same preset mtime.

- Steps to Reproduce:
  1. Set both copies to mtime 1600000000000000000 and record their SHA256 hashes.
  2. Open the first copy via ProjectManager.openProjectFile(forceReadOnly=True), then close its HDF5 handle without saving.
  3. Repeat on the second copy using the default forceReadOnly=False, as used by the GUI; compare both files' mtime and SHA256.

- Expected Behavior:
  Opening and closing a project without saving should preserve its last-modified timestamp.

- Basis for Expected Behavior:
  Issue #2794 explicitly states this expectation. Its sole maintainer comment confirms that the current r+ handle changes mtime even on close and that this is undesirable for users who only inspect a project.

- Actual Behavior:
  Both copies open and return PixelClassificationWorkflow. The read-only control preserves its mtime; the default-open target advances mtime to the experiment time while its content SHA256 remains identical.

- Affected Workflow and User Impact:
  Viewing a project makes it appear modified to filesystem explorers, backups and provenance checks even when no project content was saved.

- Reproducibility:
  Consistently reproducible

### BUG-020: Data Export table retains an HDF5 path after the output format changes to TIFF

- Verification Method: execution in the test virtual machine (selected-build VM).

- Environment and Preconditions:
  Selected ilastik 1.4.2rc1 at commit 2edff03909280350d1f8810599a2c2049428c668 on Ubuntu 22.04. Use the actual offscreen DataExportGui and OpDataExport with one 8x8x1 yxc lane named sample.

- Steps to Reproduce:
  1. Initialize OutputFormat as hdf5 and read the GUI table's Export Location and the operator's ExportPath.
  2. Change the operator OutputFormat to multipage tiff and process Qt events; compare the two paths.
  3. Invoke DataExportGui.updateTableForSlot on that lane as a refresh control and compare again.

- Expected Behavior:
  The visible Export Location should reflect the configured output format and actual export path.

- Basis for Expected Behavior:
  Issue #2906 explicitly reports the HDF5-versus-TIFF table mismatch and expects the displayed extension to match the saved output format. Its sole comment identifies an OutputFormat refresh notifier as the missing mechanism.

- Actual Behavior:
  At baseline both paths are sample.h5/exported_data. After the format slot changes to multipage tiff, actual ExportPath becomes sample.tiff but the table remains sample.h5/exported_data; the table changes to sample.tiff only after explicit row refresh.

- Affected Workflow and User Impact:
  The table misstates where and in what format the configured export will be written, so users may distrust a saved TIFF setting or inspect the wrong destination.

- Reproducibility:
  Consistently reproducible

### BUG-021: A failed input-path repair permanently replaces the project path before axis validation

- Verification Method: execution in the test virtual machine (selected-build VM).

- Environment and Preconditions:
  Selected ilastik 1.4.2rc1 at commit 2edff03909280350d1f8810599a2c2049428c668 on Ubuntu 22.04. Use the included valid external-input Pixel Classification .ilp, then make its former yxc input path missing. The fixture generator supplies compatible 8x8x4 and incompatible 2x8x8x4 NPY replacements.

- Steps to Reproduce:
  1. Make two copies of the project with the same missing old input path; record each .ilp hash.
  2. In the real Data Selection deserializer repair path, choose same_rank.npy for the control copy and extra_axis.npy for the target copy; inspect the load result and saved filePath.
  3. Close and reopen the failed target .ilp, retry its dataset-info read, and check whether the missing-file repair question appears.

- Expected Behavior:
  Rejecting an unsuitable replacement should leave the project unchanged and let the user choose a valid file on a later load.

- Basis for Expected Behavior:
  Issue #3031 explicitly reports that fixing a missing input to an incompatible image modifies the .ilp despite the load error. The selected deserializer writes filePath before validating the new dataset's axes.

- Actual Behavior:
  The same-rank replacement loads. The extra-axis replacement raises UnsuitedAxistagsException, yet its path is already stored in the failed .ilp and the file hash changes. A retry immediately raises the same axis error and calls the repair question zero times.

- Affected Workflow and User Impact:
  A mistaken replacement can make the project persistently unloadable through the ordinary missing-input repair route, even though the first load failed.

- Reproducibility:
  Consistently reproducible

### BUG-022: Save Project As to a deeper directory loses a relative external input path

- Verification Method: execution in the test virtual machine (selected-build VM).

- Environment and Preconditions:
  Selected ilastik 1.4.2rc1 at commit 2edff03909280350d1f8810599a2c2049428c668 on Ubuntu 22.04. Use the included valid external-input Pixel Classification .ilp and PNG; the driver copies the project and stores a relative PNG path.

- Steps to Reproduce:
  1. Open one copy through HeadlessShell and call ProjectManager.saveProjectAs into the same directory; close and reopen it, inspecting its stored path and DatasetInfo class.
  2. Open another identical copy and call the same Save As method into a directory two levels deeper; inspect the new .ilp path, resolved image location and loaded DatasetInfo class.
  3. Close and reopen the deeper-directory saved project and compare its input class with the same-directory control.

- Expected Behavior:
  Save As should preserve the original image association when changing the project directory, adjusting its relative path if needed.

- Basis for Expected Behavior:
  Issue #104 explicitly reports the unchanged relative path on Save As; its three comments discuss a path-update fix. Issue #527 reports a closely related cross-directory input path error and is treated as the same group. The #527 NPY variant was separately checked on the same selected-build ProjectManager path and is included in this group.

- Actual Behavior:
  Both calls report success. The same-directory control retains a path that resolves to the PNG and reopens with FilesystemDatasetInfo. The deeper-directory target retains the identical relative string, which resolves to a nonexistent location; its input becomes DummyDatasetInfo immediately and on reopen. A separate relative NPY input repeated the same failure: same-directory Save As reopened normally, while deeper-directory Save As retained raw.npy and reopened with DummyDatasetInfo.

- Affected Workflow and User Impact:
  A saved project can appear to move successfully while losing access to its external image, so later processing lacks the intended data.

- Reproducibility:
  Consistently reproducible

### BUG-023: A valid TIFF with a colon in its name is rejected as a missing input file

- Verification Method: execution in the test virtual machine (selected-build VM).

- Environment and Preconditions:
  Selected ilastik 1.4.2rc1 at commit 2edff03909280350d1f8810599a2c2049428c668 on Ubuntu 22.04. Use the supplied byte-identical valid 8x8 uint8 TIFF files, originally named simple.tiff and sample:part.tiff in one directory.

- Steps to Reproduce:
  1. Confirm both TIFF files exist and have the same SHA256; pass simple.tiff to the selected-build input reader and Data Selection's dataset-info creation method.
  2. Pass sample:part.tiff through the same two methods with identical settings.
  3. Compare the dataset-info outcome and the reader's available shape.

- Expected Behavior:
  A valid TIFF with a legal colon in its filename should load like the byte-identical simple name, or receive an accurate actionable filename error.

- Basis for Expected Behavior:
  Issue #2779 reports failures for TIFF names containing special characters and identifies colon as a suspected trigger. The file exists and its bytes are identical to the successful control.

- Actual Behavior:
  simple.tiff reads as 8x8 with pixel sum 2016 and creates RelativeFilesystemDatasetInfo. sample:part.tiff exists with the same hash but the dataset-info creation path raises FileNotFoundError for that exact path; the lower reader has no usable output shape.

- Affected Workflow and User Impact:
  Scientific images with otherwise valid names cannot be selected for analysis, while the false missing-file error suggests the wrong remedy.

- Reproducibility:
  Consistently reproducible

### BUG-024: Headless batch export of a valid untrained Pixel Classification project fails with an internal slot error

- Verification Method: execution in the test virtual machine (selected-build VM).

- Environment and Preconditions:
  Selected ilastik 1.4.2rc1 at commit 2edff03909280350d1f8810599a2c2049428c668 on Ubuntu 22.04. Use the supplied valid untrained.ilp with one PNG and a Gaussian feature but no label names, the supplied trained control project and the same valid one-channel PNG.

- Steps to Reproduce:
  1. Open the supplied untrained project with HeadlessShell and confirm that input and feature output are ready while LabelNames is empty.
  2. Run the supplied driver or the recorded selected-build headless command to export Probabilities from that project and PNG to a new HDF5 path.
  3. Run the identical command and PNG with the supplied trained control project, then compare logs, exit status and HDF5 output.

- Expected Behavior:
  A no-label batch request should receive an actionable labels-required message or another supported empty-model outcome, without an internal traceback and silent lack of output.

- Basis for Expected Behavior:
  Issue #406 reports a user-facing failure when running Pixel Classification batch prediction without labels and asks for clearer handling. Its discussion says the desktop applet is guarded; the selected build still exposes the headless batch command and accepts the valid untrained project before export.

- Actual Behavior:
  The untrained target exits 1 inside BatchProcessingApplet with SlotNotReadyError for OpExportSlot.Input, reports that the project open action aborted, and creates no HDF5. The trained control exits 0 and writes exported_data with shape 1024x1344x2. The old issue's ZeroDivisionError is not the selected-build symptom.

- Affected Workflow and User Impact:
  Automated users get no prediction output and an internal slot traceback instead of the missing-training prerequisite, delaying diagnosis and batch recovery.

- Reproducibility:
  Consistently reproducible

### BUG-025: A selected batch input cannot be removed without clearing the entire file list

- Verification Method: execution in the test virtual machine (selected-build VM).

- Environment and Preconditions:
  Selected ilastik 1.4.2rc1 at commit 2edff03909280350d1f8810599a2c2049428c668 on Ubuntu 22.04. Use the actual Batch Processing Raw Data role list with the supplied two valid TIFF files.

- Steps to Reproduce:
  1. Use Select Raw Data Files to add both TIFFs, then select the first row while keeping the second file in the list.
  2. Press Delete and right-click the selected row; inspect the remaining rows and available commands.
  3. Click Clear Raw Data Files, then use Select Files to add only the desired second TIFF as a control/workaround.

- Expected Behavior:
  The selected mistaken file should be removable while the other batch input remains selected.

- Basis for Expected Behavior:
  Issue #217 records a user's need to remove a selected batch input. Its comments say the old Data Selection applet changed; the selected-build BatchRoleWidget still offers multi-file selection, so correcting a single chosen file is a normal batch-edit operation.

- Actual Behavior:
  The first row remains after Delete and right-click. No per-row action or context menu is attached, and the role widget exposes only Select Files and Clear Files. Clear removes both files; reselecting the second is required to retain it alone.

- Affected Workflow and User Impact:
  Correcting one mistaken file requires rebuilding the entire batch input list, increasing work and selection errors for larger batches.

- Reproducibility:
  Consistently reproducible

### BUG-026: Failed project loading leaves its HDF5 handle open and blocks reuse of the same filename

- Verification Method: execution in the test virtual machine (selected-build VM).

- Environment and Preconditions:
  ilastik 1.4.2rc1 at pinned commit 2edff03909280350d1f8810599a2c2049428c668 on the Ubuntu VM. Use the supplied valid Pixel Classification baseline .ilp and the supplied corrupted copy whose FeatureSelections/Scales is a malformed scalar. All files are test copies.

- Steps to Reproduce:
  1. In one Python process on the selected build, call HeadlessShell.openProjectFile on the supplied corrupt .ilp and catch the FeatureSelectionSerializer assertion.
  2. Inspect shell.projectManager.closed and shell.projectManager.currentProjectFile.id.valid; then call createAndLoadNewProject at that same filename.
  3. Explicitly close only the retained HDF5 handle and retry same-path creation; also create a new Pixel Classification project at an independent fresh path as a control.

- Expected Behavior:
  After an unsuccessful project load, the project file should be closed, allowing a later creation or save at the same user-chosen path.

- Basis for Expected Behavior:
  PR #771 describes failed-load HDF5 cleanup and the same-file reopen consequence. In the pinned ProjectManager, loadProject's exception branch calls _closeCurrentProject, whose purpose is to close the current project file; a manual close is sufficient to restore the subsequent operation.

- Actual Behavior:
  The malformed feature matrix raises AssertionError before load completes. The manager still has an open HDF5 id despite closed=true. Same-path creation raises OSError 'unable to truncate a file which is already open'. After closing that handle, same-path creation succeeds; fresh-path creation also succeeds.

- Affected Workflow and User Impact:
  After a failed load, a user cannot reuse the affected filename for a new project in the same process even though the failed project is reported closed.

- Reproducibility:
  Consistently reproducible

### BUG-027: Hiding the last visible Labels layer leaves its strokes on the canvas until an applet refresh

- Verification Method: execution in the test virtual machine (selected-build VM).

- Environment and Preconditions:
  ilastik 1.4.2rc1 at pinned commit 2edff03909280350d1f8810599a2c2049428c668 on the Ubuntu 22.04 GNOME/Xorg VM. Open the supplied trained Pixel Classification project in Training with its colored Labels strokes visible. Hide Raw Input and all other image layers so Labels is the last visible layer.

- Steps to Reproduce:
  1. In Training, confirm Raw Input is hidden and only colored Labels strokes are visible on the white canvas.
  2. Click the Labels layer eye icon once to hide this last visible layer; inspect the eye icon and canvas immediately.
  3. Scroll over the canvas, then switch to Input Data and back to Training without showing Labels again.

- Expected Behavior:
  The colored strokes should disappear immediately when the last visible Labels layer is hidden.

- Basis for Expected Behavior:
  Issue #464 explicitly states that data should disappear as soon as the last layer is hidden. Its two comments discuss background cache invalidation and low priority. The eye icon and applet round trip supply independent checks of layer state versus canvas contents.

- Actual Behavior:
  The Labels eye icon changed to hidden, but the same colored strokes remained on the white canvas. They also remained after a canvas scroll in this run. Switching to Input Data and back cleared the canvas while Labels remained hidden.

- Affected Workflow and User Impact:
  The viewer temporarily displays labels that the user has hidden, so the canvas no longer reflects the layer visibility controls.

- Reproducibility:
  Consistently reproducible

### BUG-028: Carving restores an object after preprocessing warned that it would be deleted

- Verification Method: execution in the test virtual machine (selected-build VM).

- Environment and Preconditions:
  ilastik 1.4.2rc1 at pinned commit 2edff03909280350d1f8810599a2c2049428c668 on the Ubuntu 22.04 GNOME/Xorg VM. A fresh Carving project has a synthetic 64x64x64 HDF5 Raw image, completed bright lines (smoothed image) preprocessing with filter scale 0.5, and one segmented, saved Object 1.

- Steps to Reproduce:
  1. Save and reopen the baseline Carving project; confirm Object 1 appears in Object Manager and can be loaded.
  2. Change the preprocessing filter scale from 0.5 to 0.6, click Run, and accept the dialog stating that the one saved segmented object will be deleted.
  3. Wait for preprocessing to complete, open Object Manager, and confirm the list is empty.
  4. Save and close the project, reopen it, inspect Object Manager, and load any returned object.

- Expected Behavior:
  Object 1 should remain deleted after save and reopen, consistent with the accepted deletion warning and the empty Object Manager immediately after the completed rerun.

- Basis for Expected Behavior:
  The fixed-pin dialog says that changing preprocessing settings makes existing segmentations invalid and that all saved objects will be deleted. The baseline project retained Object 1 before the changed rerun; the immediately empty Object Manager shows the deletion was applied in memory.

- Actual Behavior:
  Object Manager was empty immediately after the completed 0.6 rerun, but the saved project still contained carving/objects/Object 1. After save and reopen, Object 1 reappeared in Object Manager and loaded successfully.

- Affected Workflow and User Impact:
  A segmentation that the user was told had been deleted returns after reopening, so old objects can be mistaken for results of the new preprocessing settings.

- Reproducibility:
  Consistently reproducible
