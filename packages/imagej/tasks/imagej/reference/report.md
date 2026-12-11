# Bug QA Report

## Basic Information

- Software Under Test: ImageJ
- Software Version: 1.54n (fixed commit 5a2d47f3443d0f6e2e132c7907432c18baeb9319)
- Shared Test Environment: Ubuntu 22.04 x86_64, OpenJDK 8u512 for BUG-001 through BUG-016 and 8u514 for BUG-017 through BUG-029, GNOME/Xorg desktop; fixed ImageJ jar SHA-256 b5d4b580410e36c9a8f7b9015a32ca4630eb0116f5e105a853f8b837f37b5a93

## Bug List

### BUG-001: LZW compressed ten-page TIFF loses its embedded overlay on import

- Environment and Preconditions:
  ImageJ 1.54n on the fixed Linux/Java 8 desktop. Use the supplied four 64×64 8-bit ImageJ TIFF fixtures, each containing the same 144-byte rectangle ROI overlay in ImageJ metadata. The fixtures vary only by LZW versus no compression and one versus ten pages; place them under /home/qa/work/overlay-fixtures.

- Steps to Reproduce:
  1. Open each fixture with the real ImageJ application using the supplied probe_overlay_296.ijm macro. The executed command was /usr/lib/jvm/java-8-openjdk-amd64/bin/java -Xmx2g -jar /opt/swe-gui/app/lib/ij.jar -macro /home/qa/work/probe_overlay_296.ijm.
  2. For each loaded image, call ImageJ's Overlay.size macro property and getDimensions(w,h,c,z,t), then save the returned values to probe-overlay-296.txt. Inspect the ten-page LZW result against the other three files.

- Expected Behavior:
  The ten-page LZW TIFF should retain its one embedded rectangle overlay when ImageJ opens it, as the otherwise identical uncompressed ten-page TIFF and LZW single-page TIFF do.

- Basis for Expected Behavior:
  The supplied TIFFs all contain an ImageJ Overlays metadata field with the same 144-byte ROI. Compression and page count do not remove that field. ImageJ loads the overlay from both comparison files, establishing its interpretation of this metadata for the same ROI and import operation.

- Actual Behavior:
  ImageJ opened all four files at 64×64. Overlay.size returned 1 for uncompressed one-page, LZW one-page, and uncompressed ten-page TIFFs, but 0 for the LZW ten-page TIFF. The ten-page files each loaded as ten channels. The saved macro output records the four values; the screenshot shows the real ImageJ desktop after opening them.

- Affected Workflow and User Impact:
  Opening a compressed multi-page TIFF with an embedded ROI overlay silently drops that annotation in the loaded image. The measured consequence is the missing in-memory overlay.

- Reproducibility:
  Consistently reproducible

### BUG-002: Duplicating an image hides ROI Manager Show All labels until the display is refreshed

- Environment and Preconditions:
  ImageJ 1.54n on the shared fixed desktop. The ROI Manager starts empty. Create one 160×120 black 8-bit image with two rectangular ROIs at (20,20,40,30) and (90,60,30,40). Add both to ROI Manager, clear the active selection, then enable Show All with labels; both yellow outlines and labels are visible on the source image.

- Steps to Reproduce:
  1. Run probe_roi_duplicate_123.ijm in the actual ImageJ desktop. It resets ROI Manager, creates roi-source-123, adds the two ROIs, enables Show All with labels, and executes Image > Duplicate with title roi-copy-123.
  2. Compare the source and new copy while ROI Manager's Show All and Labels checkboxes remain selected (roi-duplicate-123-before.png).
  3. With the copy active, run probe_roi_duplicate_123_refresh.ijm, which selects Show None and then Show All with labels. Compare roi-duplicate-123-after.png.

- Expected Behavior:
  The new image should honor the ROI Manager's already enabled Show All and Labels state, displaying the same two ROI outlines and labels as the source image immediately after duplication.

- Basis for Expected Behavior:
  The ROI Manager's Show All and Labels controls are visibly checked and apply to the active image. The source image displays both ROIs under that state; applying the same controls again to the copy immediately displays them there, confirming that the ROIs exist and can be rendered on the copy.

- Actual Behavior:
  Immediately after Image > Duplicate, roi-source-123 shows two yellow ROI outlines and labels, whereas roi-copy-123 is black with no ROI display, even though Show All and Labels remain checked. After toggling the display off and back on, both outlines and labels appear on the copy without re-adding ROIs. The ROI Manager count stays at 2.

- Affected Workflow and User Impact:
  A user reviewing or annotating a duplicated image cannot see the manager's existing ROI outlines and labels until manually refreshing Show All. The observed loss is visual display state on the copy; the ROI list itself was retained.

- Reproducibility:
  Consistently reproducible

### BUG-003: Gaussian blur leaves a standalone ImageJ library process alive after main completes

- Environment and Preconditions:
  ImageJ 1.54n from the fixed commit, with the supplied ij.jar on Ubuntu 22.04.3 and OpenJDK 8u512. Compile the supplied ProbeThreadPool287.java against that jar. The program creates a 256×256 ShortProcessor and has three modes: no blur, Gaussian blur with sigma 2.0, and blur followed by explicit ThreadUtil.threadPoolExecutor.shutdown().

- Steps to Reproduce:
  1. Compile with /usr/lib/jvm/java-8-openjdk-amd64/bin/javac -cp /opt/swe-gui/app/lib/ij.jar ProbeThreadPool287.java.
  2. From the same working directory, run each mode with /usr/bin/timeout 10s /usr/lib/jvm/java-8-openjdk-amd64/bin/java -Djava.awt.headless=true -cp .:/opt/swe-gui/app/lib/ij.jar ProbeThreadPool287, appending respectively: control; blur; blur shutdown.
  3. Record standard output and the timeout exit code for each process in probe-threadpool-287.txt.

- Expected Behavior:
  A standalone Java process should exit after main returns and the Gaussian blur has completed, without requiring a caller to shut down an ImageJ internal executor.

- Basis for Expected Behavior:
  The control process exits after main, and the same blur process exits when the ImageJ ThreadUtil executor is explicitly shut down. The program prints main_complete only after blurGaussian returns; no application work remains in the test program.

- Actual Behavior:
  The no-blur control printed main_complete and exited with code 0. Gaussian blur also printed main_complete but remained alive until the 10-second timeout killed it (code 124). The same blur followed by ThreadUtil.threadPoolExecutor.shutdown() exited with code 0. The behavior was observed through the real fixed ImageJ jar in a supported Java API test.

- Affected Workflow and User Impact:
  A short-lived Java program using ImageJ Gaussian blur can remain running after its own work finishes, delaying process completion until the caller explicitly shuts down the ImageJ executor. The observed bound is at least 10 seconds.

- Reproducibility:
  Consistently reproducible

### BUG-004: Setting ROI fill after stroke silently clears the stroke color

- Environment and Preconditions:
  ImageJ 1.54n fixed ij.jar on Ubuntu 22.04.3 with OpenJDK 8u512. Use the supplied ProbeRoiColors269.java and a 40×30 rectangular Roi at (10,10). Yellow is the requested stroke color and red is the requested fill color.

- Steps to Reproduce:
  1. Compile ProbeRoiColors269.java against /opt/swe-gui/app/lib/ij.jar using the Java 8 javac.
  2. Run the compiled class against that same jar. It creates four separate real ImageJ Roi objects: stroke only, fill only, stroke then fill, and fill then stroke. Read getStrokeColor() and getFillColor() after each sequence in probe-roi-colors-269.txt.

- Expected Behavior:
  Setting both ROI properties should retain yellow stroke and red fill regardless of setter order.

- Basis for Expected Behavior:
  The Roi API exposes independent stroke and fill properties. Both single-property controls retain their requested color, and the reverse setter order retains both on the same ROI object, proving that the combination is representable by this ImageJ build.

- Actual Behavior:
  The stroke-only ROI retained yellow, and the fill-only ROI retained red. With setStrokeColor(YELLOW) followed by setFillColor(RED), getStrokeColor() returned null while fill remained red. Reversing the order retained yellow stroke and red fill. This is a supported Java API observation; the ROI Manager Properties dialog was not driven in this test.

- Affected Workflow and User Impact:
  Code or GUI workflows that apply ROI stroke before fill lose the requested stroke property, so an annotated ROI cannot retain the intended outline color under that operation order. The observed impact is the property loss.

- Reproducibility:
  Consistently reproducible

### BUG-005: Stack histogram equalization throws ArrayIndexOutOfBoundsException on a calibrated 16-bit stack

- Environment and Preconditions:
  ImageJ 1.54n fixed ij.jar with OpenJDK 8u512. The supplied ProbeEqualize271.java creates three 258×258 16-bit slices. For each pixel in slice s (0 to 2), the raw unsigned short value is (linear pixel index + 13s) modulo 65536. It applies a straight-line calibration of raw value minus 32768, with unit Gray Value.

- Steps to Reproduce:
  1. Compile ProbeEqualize271.java against the fixed /opt/swe-gui/app/lib/ij.jar with Java 8 javac and run it against the same jar.
  2. The driver constructs two independent copies of the same stack. For each, it calls the actual ImageJ ContrastEnhancer with equalize=true and processStack=true. The first uses useStackHistogram=false as a control; the second uses useStackHistogram=true. Read probe-equalize-271.txt.

- Expected Behavior:
  Equalization with a stack histogram should process the valid 16-bit stack without indexing past its histogram, as the per-slice histogram mode does.

- Basis for Expected Behavior:
  All pixel values are valid unsigned 16-bit values, the stack has consistent slice dimensions, and the same ImageJ equalization operation succeeds on an independent copy when only the stack histogram option changes. The option is exposed by ContrastEnhancer for stacked images.

- Actual Behavior:
  Per-slice histogram equalization completed and reported first calibrated pixel -32768.0. With useStackHistogram=true, the fixed ImageJ jar threw java.lang.ArrayIndexOutOfBoundsException: 256 at ContrastEnhancer.getWeightedValue line 333, followed by equalize lines 316 and 273. The captured output contains the complete stack trace.

- Affected Workflow and User Impact:
  A user or program equalizing a calibrated 16-bit stack with the stacked histogram option has the operation aborted by an exception. The observed failure is the exception; no saved output was examined.

- Reproducibility:
  Consistently reproducible

### BUG-006: Two-slice TIFF roundtrip clears slice positions of point overlays

- Environment and Preconditions:
  ImageJ 1.54n fixed ij.jar on Ubuntu 22.04.3 with OpenJDK 8u512. The supplied ProbePointOverlay68.java creates black 60×60 images of one and two slices. It adds one yellow PointRoi at a distinct coordinate for each slice, calls setPosition(slice number), and attaches them as an ImageJ Overlay. It saves ordinary uncompressed ImageJ TIFF files.

- Steps to Reproduce:
  1. Compile ProbePointOverlay68.java against the fixed /opt/swe-gui/app/lib/ij.jar with Java 8 javac and run it against the same jar.
  2. The driver reads each PointRoi position and counts colored pixels in each slice rendered by the real ImagePlus.flatten() operation before saving. It saves point-overlay-1.tif and point-overlay-2.tif through ImageJ FileSaver, reopens both through ImageJ Opener, and repeats the position and per-slice rendering checks. Inspect probe-point-overlay-68.txt.

- Expected Behavior:
  The two-slice TIFF should retain each overlay point's slice position, so the first point is rendered only on slice 1 and the second only on slice 2 after reopening.

- Basis for Expected Behavior:
  Before saving, ImageJ records point positions 1 and 2 and renders 118 colored pixels on each slice, corresponding to one marker per slice. TIFF roundtrip should preserve the attached overlay's per-slice scope; the same ImageJ API can save and reopen a one-slice point overlay without losing the point itself.

- Actual Behavior:
  After opening the two-slice TIFF, the overlay still contains two PointRoi objects, but their positions have both changed from 1/2 to 0/0. ImageJ flattening then renders 236 colored pixels on each slice, twice the pre-save count, so both points appear on both slices. The one-slice control retains one visible marker. This test uses ImageJ's supported Java APIs and rendering operation; a full desktop save/open flow was not driven.

- Affected Workflow and User Impact:
  A saved multi-slice image with slice-specific point annotations shows points on unrelated slices after reopening. The measured outcome is loss of slice scoping and duplicated visible markers.

- Reproducibility:
  Consistently reproducible

### BUG-007: Line ROI pixel sampling duplicates an interior pixel and omits the terminal pixel

- Environment and Preconditions:
  ImageJ 1.54n fixed ij.jar on Ubuntu 22.04.3 with OpenJDK 8u512. The supplied ProbeLinePixels30.java creates a 10×10 8-bit image in which each pixel value equals its x coordinate, then constructs horizontal Line ROIs from (1,2) to (5,2) and in reverse.

- Steps to Reproduce:
  1. Compile ProbeLinePixels30.java against the fixed /opt/swe-gui/app/lib/ij.jar with Java 8 javac and run it against the same jar.
  2. Read the direct ByteProcessor values at x=1..5, the forward Line.getContainedPoints() coordinates, and Line.getPixels() values for both endpoint orders in probe-line-pixels-30.txt.

- Expected Behavior:
  Sampling the line from (1,2) through (5,2) should include its terminal pixel value 5 without duplicating an interior value; reversing the endpoints should include terminal value 1.

- Basis for Expected Behavior:
  The line endpoints are exact integer pixel coordinates, and direct reads of the source image at x=1..5 give the distinct values 1,2,3,4,5. The reverse line covers the same coordinates in reverse order. The reported ROI functions are intended to enumerate or sample pixels on that line.

- Actual Behavior:
  The forward ROI contained points only at x=1,2,3,4. Its getPixels() returned five values 1,2,3,3,4, duplicating x=3 and omitting terminal x=5. The reverse line returned 5,4,3,3,2, omitting its terminal x=1. A single PointRoi iterator control returned its correct point (2,3).

- Affected Workflow and User Impact:
  Measurements or scripts that use Line.getPixels() can omit the requested endpoint and count an interior pixel twice, biasing a line profile or any derived statistic. The measured discrepancy is in the returned coordinates and samples; downstream numeric error was not separately calculated.

- Reproducibility:
  Consistently reproducible

### BUG-008: Cropping a default-origin image fails to shift its spatial origin

- Environment and Preconditions:
  ImageJ 1.54n on the fixed Ubuntu 22.04.3/OpenJDK 8 desktop. The supplied probe_origin_155.ijm creates two separate 200×200 8-bit images. One has the default origin (0,0); the other explicitly sets origin (-5,-10). Both use unit pixel dimensions and the same rectangle ROI (51,67,84,100).

- Steps to Reproduce:
  1. Run probe_origin_155.ijm through the real ImageJ desktop. For each source it invokes Image > Duplicate with the rectangle selected, saves the copied image's ImageJ information, and saves the copy as TIFF.
  2. Inspect probe-origin-155-0.txt and probe-origin-155-1.txt. Then compile and run InspectOrigin155.java against the same fixed jar to reopen the two saved TIFF copies and print their explicit Calibration.xOrigin/yOrigin values in probe-origin-155-reopen.txt.

- Expected Behavior:
  Cropping a source image at offset (51,67) should shift the copied image's calibration origin by (-51,-67), yielding (-51,-67) from the default origin and (-56,-77) from the explicitly nonzero origin.

- Basis for Expected Behavior:
  Both source images undergo the same 51-pixel horizontal and 67-pixel vertical crop. The nonzero-origin control is updated from (-5,-10) to (-56,-77), showing ImageJ's intended coordinate-preserving rule for this operation. Applying that same rule to origin (0,0) gives (-51,-67).

- Actual Behavior:
  Both copies are 84×100. ImageJ's information for the nonzero case reports Coordinate origin -56,-77, and reopening its TIFF confirms (-56,-77). The default-origin copy's information contains no shifted origin, and reopening its TIFF reports (0,0). Its crop offset was not reflected in the calibration. The initial desktop macro performed the Duplicate operation; the Java inspection only read the saved TIFFs.

- Affected Workflow and User Impact:
  A cropped image that began with a default origin retains (0,0) instead of its source-space location. Spatial coordinates derived from the copied image can therefore be offset by the crop amount. The measured failure is the saved calibration metadata; downstream measurements were not run.

- Reproducibility:
  Consistently reproducible

- Additional Observation:
  A Duplicator.run(ImagePlus) API call crops ROI (51,67,84,100) from a 200x200 image and obtains an 84x100 copy while retaining both tested input origins: (0,0) and (-5,-10).

### BUG-009: Array.fourier underreports the first amplitude by a factor of 1/sqrt(2)

- Environment and Preconditions:
  ImageJ 1.54n fixed ij.jar on the Ubuntu 22.04.3/OpenJDK 8 desktop. Use the supplied probe_fourier_262.ijm containing the original issue's 72 numeric input values. The ImageJ macro Array.fourier function is called on that exact array.

- Steps to Reproduce:
  1. Run probe_fourier_262.ijm through the real fixed ImageJ application. It calls Array.fourier on the 72-value array, independently sums the inputs and computes their mean, and writes both the observed first amplitude and the value implied by the function's later clarified amplitude convention to probe-fourier-262.txt.
  2. Compare f0 with expected_dc_under_amplitude_convention and actual_to_expected in the saved output.

- Expected Behavior:
  The first amplitude should be approximately 170.5805 for this input under the same sqrt(H[k]^2 + H[N-k]^2) convention used for other frequency components.

- Basis for Expected Behavior:
  The input mean is 120.6186. At k=0, Hartley-transform periodicity makes H[N-0]=H[0], so the shared amplitude formula gives sqrt(2) times the mean, about 170.5805. The ImageJ 1.54u2 fix for issue 262 explicitly changes the DC calculation from abs(H[0]) to sqrt(H[0]^2+H[0]^2); the preserved patch is supplied as an expectation reference, while the application test remains on the fixed 1.54n build.

- Actual Behavior:
  ImageJ 1.54n returned f0=120.6186, equal to the mean rather than 170.5805. The saved result reports actual_to_expected=0.7071, matching the source issue's 1/sqrt(2) discrepancy. Other Fourier bins were not independently adjudicated.

- Affected Workflow and User Impact:
  A macro using the first Array.fourier amplitude as a DC or baseline spectral component receives a value about 29.3% below the function's corrected amplitude convention. The measured impact is the returned first value.

- Reproducibility:
  Consistently reproducible

### BUG-010: Mean 3D filter mixes adjacent time frames of a hyperstack

- Environment and Preconditions:
  ImageJ 1.54n on the fixed Ubuntu 22.04.3/OpenJDK 8 desktop. The supplied probe_mean3d_time_237.ijm creates a 5×5, one-channel hyperstack with three Z slices and two time frames. Every pixel of frame 1 is 0 and every pixel of frame 2 is 100.

- Steps to Reproduce:
  1. Run probe_mean3d_time_237.ijm through the real ImageJ application. It records the center pixel on all six planes, invokes Process > Filters > Mean 3D with x radius 0, y radius 0, and z radius 1, and records the six resulting values in probe-mean3d-time-237.txt.
  2. The same macro applies Mean 3D separately to a three-slice all-zero stack and a three-slice all-100 stack as controls.

- Expected Behavior:
  Filtering along Z should keep each time frame separate: all three slices in frame 1 should remain 0 and all three in frame 2 should remain 100.

- Basis for Expected Behavior:
  The selected filter has z radius 1 but no temporal radius; adjacent time frames are separate observations, not neighboring Z slices. The independent all-zero and all-100 three-slice controls each retain their constant value under the same real filter command.

- Actual Behavior:
  Before filtering, the six center values were 0,0,0,100,100,100. After Mean 3D they were 0,0,33,67,100,100. The 33 and 67 at the frame boundary are averages across the two time frames. Single-frame controls remained 0 and 100. The observed values were produced by the fixed ImageJ desktop macro command.

- Affected Workflow and User Impact:
  3D filtering of time-series hyperstacks changes boundary slices using data from another time point, corrupting temporal separation in the processed image. The measured impact is on the two boundary slices.

- Reproducibility:
  Consistently reproducible

### BUG-011: Converting a calibrated RGB stack to composite discards spatial calibration

- Environment and Preconditions:
  ImageJ 1.54n fixed ij.jar with OpenJDK 8u512. The supplied ProbeRGBCompositeCalibration.java creates a two-slice, 4×4 RGB stack with distinct red and blue slices. Its calibration is pixel width 2.5 µm, height 3.5 µm, depth 4.5 µm, and origin (1.25,-2.5).

- Steps to Reproduce:
  1. Compile ProbeRGBCompositeCalibration.java against the fixed /opt/swe-gui/app/lib/ij.jar and run it with Java 8.
  2. The driver records the source stack and calibration, calls the real ImageJ CompositeConverter.makeComposite(source), then records the converted image's bit depth, channels, stack size, voxel dimensions, unit and origin in probe-rgb-composite-calibration.txt.

- Expected Behavior:
  Converting the representation from an RGB stack to a composite should preserve the source image's voxel dimensions, spatial unit, and origin.

- Basis for Expected Behavior:
  The conversion changes color representation, not image geometry or physical coordinate system. The source retains its calibration after conversion. ImageJ's later fix commit d6bfee69e43b80bc551b1175930c2712e7a573a3 explicitly adds setCalibration(source.getCalibration()) to the RGB branch of this same conversion method; its original patch is included as the expectation reference.

- Actual Behavior:
  Before conversion the source was a two-slice 24-bit RGB stack with calibration 2.5,3.5,4.5 µm and origin 1.25,-2.5. The returned composite contained six 8-bit channel planes but reported default calibration 1,1,1 pixel and origin 0,0. The source still reported the original calibration. This is a supported Java API reproduction; the menu dialog was not driven.

- Affected Workflow and User Impact:
  Programs converting calibrated RGB stacks to composites lose physical voxel scale and origin in the converted image, so later spatial measurements on that result can use pixel units or wrong coordinates. The measured result is the calibration metadata loss; downstream measurement commands were not run.

- Reproducibility:
  Consistently reproducible

### BUG-012: Float histogram reports a bin width twice the actual 0-to-1 interval width

- Environment and Preconditions:
  ImageJ 1.54n fixed ij.jar with OpenJDK 8u512. The supplied ProbeFloatHistogramRegression.java constructs a real FloatProcessor containing 257 values from 0 to 1 inclusive in steps of 1/256 and obtains its ImageStatistics through ImageJ.

- Steps to Reproduce:
  1. Compile ProbeFloatHistogramRegression.java against the fixed /opt/swe-gui/app/lib/ij.jar and run it with Java 8.
  2. Read ImageStatistics.histMin, histMax, nBins, and binSize from probe-float-histogram-regression.txt; compare the returned binSize with (histMax-histMin)/nBins.

- Expected Behavior:
  For a histogram spanning 0 to 1 with 256 bins, the reported bin width should be 1/256, or 0.00390625.

- Basis for Expected Behavior:
  Bin width is the represented interval divided by the number of bins. The actual ImageJ statistics reports histMin=0, histMax=1, and nBins=256. The immediate post-pin ImageJ fix e8002ff51fa10b6d04c5151aabdbb55ecb4b40f0 changes FloatStatistics from (histMax-histMin+1)/nBins to (histMax-histMin)/nBins, confirming the intended float-range calculation.

- Actual Behavior:
  The fixed build reports binSize=0.0078125, exactly twice 0.00390625, while its histogram bounds and nBins are correct. The first and last bins contain samples, so the 0-to-1 interval is represented. This test reads a real ImageJ statistics object; GUI histogram drawing was not driven.

- Affected Workflow and User Impact:
  Programs using ImageStatistics.binSize to label float histogram bins or convert a bin index back to a data value receive an incorrect scale. For this input the reported width is 100% too large.

- Reproducibility:
  Consistently reproducible

### BUG-013: Images to Stack drops the smaller image's overlay when input sizes differ

- Environment and Preconditions:
  ImageJ 1.54n fixed ij.jar with OpenJDK 8u512. The supplied ProbeImagesToStackOverlays.java creates two 8-bit images, each with one 3×3 rectangular overlay ROI at (2,2). The control uses two 10×10 images; the target uses a 10×10 first image and a 20×20 second image.

- Steps to Reproduce:
  1. Compile ProbeImagesToStackOverlays.java against the fixed /opt/swe-gui/app/lib/ij.jar and run it with Java 8.
  2. The driver calls the real ImageJ ImagesToStack.run(ImagePlus[]) on the equal-size pair and then the unequal-size pair. For each result, read stack size, overlay count, ROI bounds and slice positions in probe-images-to-stack-overlays.txt.

- Expected Behavior:
  Combining two annotated images into a stack should retain both source overlays, each attached to its corresponding output slice, even when ImageJ pads the smaller image to the larger dimensions.

- Basis for Expected Behavior:
  Both inputs contain one overlay before conversion. The equal-size control preserves both with positions 1 and 2. The later ImageJ fix in commit 9b91548244ad5727c1ed55e52b305604e70430ce explicitly adds overlay translation and copying in the unequal-size branch of Images to Stack; the original patch is supplied as a reference.

- Actual Behavior:
  The equal-size pair produced a two-slice 10×10 stack with two overlays at positions 1 and 2. The unequal-size pair produced a two-slice 20×20 stack with only one overlay, at position 2; the first image's ROI was absent. Both source images still had one overlay. This is a supported ImageJ Java API reproduction; the menu dialog was not driven.

- Affected Workflow and User Impact:
  Combining annotated images of different dimensions silently removes the smaller image's annotation from the resulting stack. The measured loss is in the output overlay collection.

- Reproducibility:
  Consistently reproducible

### BUG-014: FileInfo virtual stacks ignore slice label assignments

- Environment and Preconditions:
  ImageJ 1.54n fixed ij.jar with OpenJDK 8u512. ProbeFileInfoVirtualLabels.java creates a plain two-page 4×4 8-bit TIFF with no overlay or existing slice labels, then opens the same file once as an ordinary ImageStack and once through FileInfoVirtualStack.openVirtual.

- Steps to Reproduce:
  1. Compile ProbeFileInfoVirtualLabels.java against the fixed /opt/swe-gui/app/lib/ij.jar and run it with Java 8; it saves virtual-labels-input.tif through ImageJ FileSaver.
  2. Call setSliceLabel("renamed-slice-1",1) on both opened ImageJ stacks and read getSliceLabel(1). Inspect probe-fileinfo-virtual-labels.txt.

- Expected Behavior:
  The virtual stack should return the assigned label for its first slice, as the ordinary stack does through the same ImageStack method contract.

- Basis for Expected Behavior:
  Both stacks represent the same TIFF and initially have null labels. The ordinary ImageStack accepts the assignment. ImageJ's later multi-fix commit 9b91548244ad5727c1ed55e52b305604e70430ce explicitly changes VirtualStack.setSliceLabel from a no-op to storing labels, and its release note identifies FileInfoVirtualStacks as affected.

- Actual Behavior:
  The TIFF save succeeded and both opened stacks contained two slices with null initial labels. After the identical setter call, ordinary ImageStack returned renamed-slice-1; FileInfoVirtualStack still returned null. The real fixed ImageJ classes were exercised through the supported Java API, not a GUI menu.

- Affected Workflow and User Impact:
  Code that labels slices of a TIFF virtual stack receives no stored label, leaving downstream slice identification or exported metadata unavailable through getSliceLabel. The observed impact is label loss in memory.

- Reproducibility:
  Consistently reproducible

### BUG-015: Deleting a TIFF virtual-stack slice erases labels of the surviving slices

- Environment and Preconditions:
  ImageJ 1.54n fixed ij.jar on OpenJDK 8u512. ProbeVirtualDeleteLabels.java creates a three-page 4×4 8-bit TIFF, with labels label-1, label-2 and label-3, then opens it as both an ordinary stack and a FileInfo virtual stack.

- Steps to Reproduce:
  1. Compile ProbeVirtualDeleteLabels.java against the fixed ij.jar and run it with Java 8 to save virtual-delete-input.tif.
  2. Read all three initial labels from both stacks, call deleteSlice(1) on each, and read the two surviving labels. Inspect probe-virtual-delete-labels.txt.

- Expected Behavior:
  After deleting slice 1, the surviving slices should retain labels label-2 and label-3 in both stack types.

- Basis for Expected Behavior:
  The labels belong to the image slices that survive deletion. The ordinary ImageStack retains them for the same TIFF. Later ImageJ fixing commit 9b91548244ad5727c1ed55e52b305604e70430ce explicitly shifts FileInfoVirtualStack slice labels during deletion.

- Actual Behavior:
  Both stacks initially read label-1,label-2,label-3. The ordinary stack returned label-2,label-3 after deleteSlice(1), while FileInfoVirtualStack returned null,null. The actual ImageJ classes handled TIFF creation, opening and deletion through the Java API.

- Affected Workflow and User Impact:
  Deleting a slice from a labeled TIFF virtual stack loses identification of remaining slices in memory.

- Reproducibility:
  Consistently reproducible

### BUG-016: File.openAsRawString cannot read the prefix of files larger than 2 GiB

- Environment and Preconditions:
  ImageJ 1.54n fixed ij.jar on OpenJDK 8u512. ProbeRawStringLarge.java creates raw-small.txt (4 bytes) and raw-sparse-over-2g.txt (2,147,483,649 logical bytes, sparsely allocated); both start with ASCII ABCD. The large input is created locally on the guest and is not required to be downloaded.

- Steps to Reproduce:
  1. Compile ProbeRawStringLarge.java against the fixed ij.jar and run it with Java 8. The driver creates the two files and invokes the actual ImageJ macro Interpreter for each, with setIgnoreErrors(true) to record macro errors without a modal dialog.
  2. For each file execute s=File.openAsRawString(path,4), print the returned string and read Interpreter.getErrorMessage(). Inspect probe-raw-string-large.txt and the file stat evidence.

- Expected Behavior:
  Both reads should return ABCD because only the first four bytes are requested and both files begin with those bytes.

- Basis for Expected Behavior:
  The second argument limits the read length to four bytes; the requested prefix is present in each input. The later ImageJ fix 2bfe4ff51a948295cc0a36619a944cf3ee6e7bbc changes internal length and max variables from int to long for files larger than 2 GB.

- Actual Behavior:
  The 4-byte control returned ABCD with no macro error. The 2,147,483,649-byte sparse file returned an empty string and Interpreter.getErrorMessage() reported File open error. The guest stat confirms the large logical size and sparse allocation. This is a supported macro interface check on the real fixed jar; no GUI dialog workflow was tested.

- Affected Workflow and User Impact:
  Macro scripts cannot read even a short prefix of a file whose total size exceeds 2 GiB, preventing header inspection or file-format parsing through this function.

- Reproducibility:
  Consistently reproducible

### BUG-017: Undo fails after a type-converting PlugInFilterRunner operation

- Environment and Preconditions:
  ImageJ 1.54n fixed jar on Ubuntu 22.04 with Java 8u514. Run the supplied ProbeUndo58.java against an 8-bit image whose test pixel is 7. Compare an ordinary type-converting PlugInFilter with the same filter declaring NO_CHANGES.

- Steps to Reproduce:
  1. Run the real PlugInFilterRunner to convert each fresh 8-bit image to 16-bit, then invoke ImageJ Undo.
  2. Read the image bit depth and test pixel before conversion, after conversion, and after Undo in both cases.

- Expected Behavior:
  Undo after the ordinary modifying filter should restore the previous 8-bit image and pixel value 7.

- Basis for Expected Behavior:
  Undo is intended to reverse the last modifying filter. The NO_CHANGES comparison returns to the saved 8-bit state with the same input and Undo action; the two cases isolate filter flag handling.

- Actual Behavior:
  The ordinary filter changed the image from 8-bit/pixel 7 to 16-bit/pixel 16384; Undo left it at 16-bit/pixel 16384. The NO_CHANGES comparison returned to 8-bit/pixel 7 after Undo. This is a component-level observation, not a GUI menu test.

- Affected Workflow and User Impact:
  A plugin performing type conversion through PlugInFilterRunner can leave users unable to undo that conversion through the supported component path.

- Reproducibility:
  Consistently reproducible

### BUG-018: Reslice clears the first time frame of a Z/T hyperstack

- Environment and Preconditions:
  ImageJ 1.54n fixed jar on the current desktop. Create a 32-bit C=1, Z=2, T=2 hyperstack with plane markers 11, 12, 21, and 22. Use matched Z-only and T-only inputs as controls.

- Steps to Reproduce:
  1. Run ImageJ Reslice on the Z/T target and each single-axis control using the supplied fixed-jar probe.
  2. Read the corresponding pixels in every output frame and compare them with the input markers.

- Expected Behavior:
  Reslice should preserve the sampled values from both time frames, including 11 and 12 in the first frame.

- Basis for Expected Behavior:
  Reslicing maps existing image samples to output planes. Both single-axis controls preserve their marker values under the same operation, and no blank first frame was present in the target input.

- Actual Behavior:
  The target output is 7x2 with two frames. Its first frame reads 0,0 instead of 11,12; its second frame reads 21,22. The Z-only control yields 11,12 and the T-only control yields 11,21.

- Affected Workflow and User Impact:
  Reslicing a time series containing Z planes can silently erase the first frame's measured image content.

- Reproducibility:
  Consistently reproducible

### BUG-019: Partial-frame GIF import loses retained pixels between frames

- Environment and Preconditions:
  ImageJ 1.54n fixed jar. Use the supplied validated 12x10 three-frame disposal-keep GIF and a full-frame opaque GIF with the same independently decoded RGB frames.

- Steps to Reproduce:
  1. Open each GIF in ImageJ and convert the resulting stack to RGB.
  2. Read the untouched background at (8,3) in frame 2 and the retained blue block at (2,2) in frame 3; compare both files.

- Expected Behavior:
  A disposal-keep partial frame should retain the previous canvas outside its update rectangle, matching the full-frame control.

- Basis for Expected Behavior:
  The target and control decode to the same three RGB frames in independent decoders. Disposal-keep retains prior pixels; ImageJ reads the full-frame control correctly.

- Actual Behavior:
  The target frame 2 background at (8,3) is black (-16777216) instead of white (-1), and frame 3 loses the prior blue block at (2,2), also reading black. The full-frame control reads white and the retained blue color (-9737365) at those locations. The JVM later timed out after writing these values; process exit is not part of the claim.

- Affected Workflow and User Impact:
  Imported animated GIF stacks can contain silently corrupted pixels outside partial update rectangles.

- Reproducibility:
  Consistently reproducible

### BUG-020: Headless ChannelSplitter fails on grayscale composite images

- Environment and Preconditions:
  ImageJ 1.54n fixed jar and Java 8u514. Build a two-channel, two-slice grayscale CompositeImage with markers 11/21 and 12/22. Compare the same composite with a desktop display and a plain ImagePlus stack without DISPLAY.

- Steps to Reproduce:
  1. Run ChannelSplitter.split on the composite in a headless Java process.
  2. Run the same call on the plain stack headlessly and on the composite with the desktop available; inspect channel counts and marker pixels.

- Expected Behavior:
  ChannelSplitter.split should return the two channels for the composite without requiring a display, as it does for the same composite on the desktop and for the plain stack headlessly.

- Basis for Expected Behavior:
  This public API takes an ImagePlus and returns channel images. The two controls produce the expected marker values, isolating the composite/headless combination.

- Actual Behavior:
  The headless composite throws java.awt.HeadlessException through IJ.init and ChannelSplitter.split at line 89, exit code 1. Both controls return two channels with markers 11/21 and 12/22, exit code 0.

- Affected Workflow and User Impact:
  Headless workflows cannot split this supported composite input through ChannelSplitter.split; the failure occurs before any channel output.

- Reproducibility:
  Consistently reproducible

### BUG-021: ROI Manager selects the wrong plane for a hyperstack point

- Environment and Preconditions:
  ImageJ 1.54n fixed desktop. Use a C=2, Z=2, T=2 hyperstack and a plain stack control. Place a point physically at C2/Z2/T2 in the hyperstack and at slice 2 in the plain stack.

- Steps to Reproduce:
  1. Add each point to ROI Manager, return the image to its first plane, and select the stored ROI from Manager.
  2. Read the resulting C/Z/T position, saved point plane, and actual screen rendering on origin and target planes.

- Expected Behavior:
  Selecting the stored hyperstack point should navigate back to C2/Z2/T2, matching its saved linear plane 8; the plain control should navigate to its saved slice 2.

- Basis for Expected Behavior:
  ROI Manager selection should reveal the selected point on its recorded plane. The plain stack comparison selects its saved slice correctly, and the hyperstack point was placed on C2/Z2/T2 by actual mouse input.

- Actual Behavior:
  The hyperstack point records linear position 8, but Manager selection navigates to C1/Z2/T1. A separately placed explicit overlay is visible at both origin and target hyperstack planes. The plain stack Manager control selects slice 2 as expected. The Manager navigation failure is the report's primary measured result.

- Affected Workflow and User Impact:
  Selecting a saved hyperstack point can take the user to a different channel and time frame, making annotation review unreliable.

- Reproducibility:
  Consistently reproducible

### BUG-022: Macro error dialog truncates the source excerpt before a failing call

- Environment and Preconditions:
  ImageJ 1.54n fixed desktop. Use the supplied short and long test macros; both invoke the same deliberately unknown command, while the long line begins with diagnostic padding.

- Steps to Reproduce:
  1. Run each macro separately with IJ.runMacroFile in the real ImageJ application.
  2. Read the visible Macro Error dialog's text from its MultiLineLabel and compare the command context shown for both cases.

- Expected Behavior:
  The error dialog's source excerpt should show the failing call's location even when the source line is long.

- Basis for Expected Behavior:
  Both dialog headers name the unrecognized command. The short-line control also shows the complete failing run invocation in its source excerpt; omitting that position in the long-line excerpt makes the source location harder to find.

- Actual Behavior:
  Both dialog headers show `Unrecognized command: "ENG-038 deliberately unknown command"`. The short-line source excerpt shows the full `run(...)` invocation; the long-line source excerpt truncates at preceding padding with an ellipsis before that invocation. A Debug window was not observed.

- Affected Workflow and User Impact:
  Macro authors must search the long source line to locate the failing call, although the command name remains visible in the header.

- Reproducibility:
  Consistently reproducible

### BUG-023: Canceling Duplicate crops a rotated-ROI hyperstack source

- Environment and Preconditions:
  ImageJ 1.54n fixed desktop. Create an 80x80 C=2/Z=2 hyperstack with a rotated ROI. Use a rotated plain stack and a rectangular-ROI hyperstack as separate controls.

- Steps to Reproduce:
  1. Open the real Duplicate dialog for each fresh input and press Escape with Robot.
  2. Read the target source image ID, before/after dimensions, image count, ROI type, and retained pixel; read the controls' IDs and retained pixels after the dialog returns Macro canceled.

- Expected Behavior:
  Canceling Duplicate should leave the target source image at its original 80x80 dimensions.

- Basis for Expected Behavior:
  Escape cancels the command before any duplicate is accepted. Both matched controls were constructed at 80x80 and retain their original IDs and pixel value 20 after the same cancel action.

- Actual Behavior:
  After canceling the rotated-ROI hyperstack case, the original image ID remains -2 and the image count remains 1, but its dimensions shrink from 80x80 to 56x12. The former readback pixel lies out of bounds. Both controls retain their original IDs and pixel value 20; their after-dimensions were not logged.

- Affected Workflow and User Impact:
  A canceled Duplicate action can destructively change the source hyperstack when a rotated ROI is active.

- Reproducibility:
  Consistently reproducible

### BUG-024: Color Balance channel selection throws after its image closes

- Environment and Preconditions:
  ImageJ 1.54n fixed desktop. Open a local RGB image and its Color Balance window, whose channel choice has seven options.

- Steps to Reproduce:
  1. Select Green in Color Balance while the RGB image remains open.
  2. Repeat in a fresh process after closing that image but leaving the Color Balance window visible, and select a channel again.

- Expected Behavior:
  The Color Balance window should handle a channel selection after its image closes without an uncaught exception.

- Basis for Expected Behavior:
  The window remains visible and interactive. The same choice operation succeeds while the image is open; a stale image reference should be handled when the image is closed.

- Actual Behavior:
  With the image open, Green is selected normally. After the image closes, the selection throws NullPointerException in ContrastAdjuster.itemStateChanged at line 1200. The process timed out later after the exception, so normal process exit is not claimed.

- Affected Workflow and User Impact:
  A stale Color Balance window can fail when users change channels after closing the associated image.

- Reproducibility:
  Consistently reproducible

### BUG-025: Multipoint Recorder macro replays only the first point

- Environment and Preconditions:
  ImageJ 1.54n fixed desktop. Open a fresh image with the Multipoint tool and Recorder active; prepare an equivalent fresh image with the same title for replay.

- Steps to Reproduce:
  1. Use Robot mouse clicks to place three points while Recorder is active.
  2. Run the exact recorded macro text on the fresh image and compare the resulting point count.

- Expected Behavior:
  Replaying the recorded action should reproduce all three points placed during recording.

- Basis for Expected Behavior:
  The target ROI contains three points after the physical clicks. Recorder is supposed to capture the user action for replay; no manual edits are made to its output.

- Actual Behavior:
  The target ROI has three points, but Recorder emits only the first makePoint(15,15,...) call. Running the unedited macro creates an ROI with one point.

- Affected Workflow and User Impact:
  A recorded multipoint annotation loses later points when a user replays or shares the macro.

- Reproducibility:
  Consistently reproducible

### BUG-026: Recorded Stack to Hyperstack command replays a different plane order

- Environment and Preconditions:
  ImageJ 1.54n fixed desktop. Use equivalent eight-plane stacks with distinct markers 20 through 160. Record a real Stack to Hyperstack dialog conversion with order xyctz, C2/Z2/T2, and Grayscale.

- Steps to Reproduce:
  1. Convert one stack through the GUI command with Recorder enabled; save its unedited macro text and read all output plane markers.
  2. Replay that text on an equivalent fresh stack and read the current output's dimensions and markers.

- Expected Behavior:
  The recorded macro should produce the same C/Z/T plane mapping as the GUI conversion whose options it records.

- Basis for Expected Behavior:
  Recorder emits order=xyctz and the same dimensions and display choice selected in the GUI. The source stack is equivalent; marker positions should agree on replay.

- Actual Behavior:
  Both direct and replay current images report C2/Z2/T2, but direct C1/Z2/T1 is 100 while replay current C1/Z2/T1 is 60. The replay also leaves a second 1x8x1 image.

- Affected Workflow and User Impact:
  Recorded hyperstack conversions can silently permute channels, slices, or frames on replay even though the options text appears complete.

- Reproducibility:
  Consistently reproducible

### BUG-027: Paintbrush width change is ignored after options close

- Environment and Preconditions:
  ImageJ 1.54n fixed desktop with Paintbrush Tool active. Set baseline width 3 using Brush Options; compare closing the options window with leaving it open before calling BrushTool.setBrushWidth(11).

- Steps to Reproduce:
  1. In each fresh image, call the real BrushTool.setBrushWidth(11) after setting the baseline and the specified options-window state.
  2. Draw a Robot mouse stroke and measure its center width and changed pixels.

- Expected Behavior:
  The supported width setter should make the subsequent stroke width 11 whether or not the options window remains open.

- Basis for Expected Behavior:
  The same active tool, setter call, and stroke work when options stays open. A brush setting should control drawing independently of the dialog's visibility.

- Actual Behavior:
  With options closed the stroke remains width 3 and changes 159 pixels. With options open the stroke is width 11 and changes 647 pixels.

- Affected Workflow and User Impact:
  Macros or UI workflows that close Brush Options before changing width can draw strokes at the previous size.

- Reproducibility:
  Consistently reproducible

### BUG-028: Require Control Key setting fails to block bare Up zoom

- Environment and Preconditions:
  ImageJ 1.54n fixed desktop with the real ImageCanvas focused. Enable Prefs.requireControlKey; compare bare Up and Ctrl+Up key presses, plus bare Up with the option disabled.

- Steps to Reproduce:
  1. Set the zoom to 1.0 and use Robot to press bare Up while the requirement is enabled.
  2. Repeat from 1.0 with Ctrl+Up enabled and bare Up disabled; read canvas magnification and focus each time.

- Expected Behavior:
  With Require Control Key enabled, bare Up should not zoom; Ctrl+Up should zoom.

- Basis for Expected Behavior:
  The binary preference explicitly requires Control for this keyboard zoom action. The Ctrl+Up and option-disabled cases establish the intended zoom path and key focus.

- Actual Behavior:
  All three cases zoom from 1.0 to 1.5. Each readback reports focus on ij.gui.ImageCanvas, so the enabled option did not block bare Up in this path.

- Affected Workflow and User Impact:
  Users who enable the modifier requirement can still trigger unintended zoom by pressing Up alone.

- Reproducibility:
  Consistently reproducible

### BUG-029: Pixel Inspector throws after its image is closed and reopened

- Environment and Preconditions:
  ImageJ 1.54n fixed jar on Ubuntu 22.04 with Java 8u514 and a valid local 64x64 TIFF. Use separate desktop processes with Java2D XRender disabled for target and control.

- Steps to Reproduce:
  1. Open the TIFF, register and select the real Pixel Inspection Tool, then click the ImageCanvas with Robot until the Pixel Values inspector window opens.
  2. In the target, leave that inspector open while closing and reopening the image. In the control, close the inspector through its window-closing event before closing and reopening the same image.

- Expected Behavior:
  Reopening a valid image should not throw an uncaught exception in the Pixel Inspector background thread.

- Basis for Expected Behavior:
  The same valid TIFF reopens with a window and no exception after the inspector is closed normally. The tool successfully opens on the first image in both cases, so the failure is in the inspector's image lifecycle.

- Actual Behavior:
  With the inspector left open, its background thread throws NullPointerException in PixelInspector.addImageListeners at line 238 via writeNumbers and run. The reopened image has a window but the inspector has closed. The normally closed-inspector control reopens without an exception.

- Affected Workflow and User Impact:
  Users inspecting pixels can lose the inspector session and see a background exception when they close and reopen an image.

- Reproducibility:
  Consistently reproducible

### BUG-030: A printable prefix makes the file-type detector classify a raw image as text

- Environment and Preconditions:
  ImageJ 1.54n fixed ij.jar at pin 5a2d47f3443d0f6e2e132c7907432c18baeb9319, OpenJDK 8 on Ubuntu 22.04. Two 256-byte 16x16 raw inputs differ in their first-byte printable/binary content.

- Steps to Reproduce:

  1. Use the delivered fixed ImageJ 1.54n jar and Java 8 runtime. The staged ordinary inputs are ascii-prefix.raw and binary-prefix.raw under /opt/swe-gui/fixtures/imagej/raw-inputs/. Each is 256 bytes for a 16x16 unsigned 8-bit image; the former starts with ten spaces then 246 bytes of 0x40, and the latter starts with zero then 255 bytes of 0x40.
  2. ```text
     Create a report-side component script in a disposable working directory using this complete command: cat > /tmp/imagej-raw-dispatch.js <<'IMAGEJ_JS'
     // ImageJ built-in JavaScript component recipe; no extra application plugin.
     var Opener = Java.type('ij.io.Opener');
     var FileInfo = Java.type('ij.io.FileInfo');
     var FileOpener = Java.type('ij.io.FileOpener');
     var Prefs = Java.type('ij.Prefs');
     var System = Java.type('java.lang.System');
     Prefs.skipRawDialog = false;
     var directory = '/opt/swe-gui/fixtures/imagej/raw-inputs/';
     ['ascii-prefix.raw', 'binary-prefix.raw'].forEach(function(name) {
         var type = new Opener().getFileType(directory + name);
         var info = new FileInfo();
         info.fileFormat = FileInfo.RAW;
         info.fileType = FileInfo.GRAY8;
         info.width = 16;
         info.height = 16;
         info.directory = directory;
         info.fileName = name;
         var explicit = new FileOpener(info).openImage();
         if (explicit === null) throw new Error('Explicit raw import returned null for ' + name);
         System.out.println('file=' + name + ' detected_type=' + type
             + ' TEXT=' + Opener.TEXT + ' RAW=' + Opener.RAW
             + ' explicit_width=' + explicit.getWidth() + ' explicit_height=' + explicit.getHeight()
             + ' first=' + explicit.getProcessor().get(0, 0)
             + ' later=' + explicit.getProcessor().get(15, 15));
     });
     IMAGEJ_JS
     ```
  3. Run the installed built-in script route: /opt/swe-gui/bin/imagej -batch /tmp/imagej-raw-dispatch.js . The script calls the same Opener.getFileType and FileOpener APIs as the original Java probe and prints detected file types, dimensions and sample pixels. This script route has not been executed.
  4. Compare the printable and binary input classifications and explicit raw-import dimensions. The recorded Java observation is the evidence for the result; the script above is a reproduction recipe that has not been run.

- Expected Behavior:
  The raw detector respects the raw-image route for the supplied valid .raw input.

- Basis for Expected Behavior:
  The binary-prefix same-size control is RAW (19), and the printable file is valid under explicit Raw import; the source proposal documents the extension/signature precedence concern.

- Actual Behavior:
  Printable prefix dispatches as TEXT (12) instead of RAW (19); binary-prefix control dispatches RAW, and explicit import reads printable data at 16x16

- Affected Workflow and User Impact:
  A valid raw-image input is routed as TEXT (12), preventing callers relying on this classification from treating it as the expected raw image.

- Reproducibility:
  Consistently reproducible
