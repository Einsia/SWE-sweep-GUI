# Bug QA Report

## Basic Information

- Software Under Test: QuPath
- Software Version: 0.8.0-SNAPSHOT (commit `4657a94c5e67054ef99901115ad66448047124df`)
- Shared Test Environment: Ubuntu 22.04.3 LTS, x86_64, GNOME on Xorg, 1920x1080; bundled Java 25.0.1 and JavaFX 27.0.1.

## Bug List

### BUG-001: A Groovy slashy string ending in '$' colors the next code line as string content

- Environment and Preconditions:
  QuPath's Rich script editor was open in Groovy mode with an empty script tab on the pinned build.

- Steps to Reproduce:
  1. Enter 'def value = /abc$/' followed by 'println 123' on the next line in the GUI script editor.
  2. Inspect the second line's syntax colors and run the script.
  3. Replace only the first line with 'def value = /abc/' and inspect the same second line as the control.

- Expected Behavior:
  The slashy string closes at '/', so the next println statement should be colored as Groovy code.

- Basis for Expected Behavior:
  The actual Groovy script executed and printed 123, establishing valid syntax; the otherwise identical /abc/ control showed code and numeric highlighting on the next line.

- Actual Behavior:
  For /abc$/, the entire 'println 123' line was green like string content, while execution printed 'INFO: 123'. In the /abc/ control, println appeared as dark code text and 123 as orange numeric text.

- Affected Workflow and User Impact:
  Users inspecting valid scripts after this slashy string can misread subsequent code because its syntax coloring is wrong.

- Reproducibility:
  Consistently reproducible

### BUG-002: Project import includes annotations when 'Import objects' is unchecked

- Environment and Preconditions:
  A disposable source project-import-source.qpproj had one gradient image with a saved rectangle annotation named SOURCE_ANNOTATION. An empty writable destination project was open in QuPath. The real Import images to project dialog was opened using project-import-dialog.groovy in QuPath's GUI script editor; project-import-setup.groovy creates the input projects.

- Steps to Reproduce:
  1. In the real project import dialog, leave 'Import objects' unchecked and import the source .qpproj into the destination project.
  2. Read back the newly imported image entry's saved image data and object hierarchy.
  3. As a control, import the same source with 'Import objects' checked and read back that entry's hierarchy.

- Expected Behavior:
  With 'Import objects' unchecked, the image should be imported without its source annotation.

- Basis for Expected Behavior:
  The dialog's explicit 'Import objects' checkbox distinguishes the object-import choice; the checked control confirms the source contains an importable object.

- Actual Behavior:
  The unchecked import added one image entry whose saved hierarchy still contained SOURCE_ANNOTATION. The checked control entry also contained SOURCE_ANNOTATION.

- Affected Workflow and User Impact:
  A user combining projects cannot use this unchecked option to add just the image; source annotations enter the saved destination image data.

- Reproducibility:
  Consistently reproducible

### BUG-003: Centroid distance calculation omits plain detections when cells coexist

- Environment and Preconditions:
  Pinned QuPath 0.8.0-SNAPSHOT with colors.png open in Ubuntu/Xorg. Use mixed-distance-probe.groovy in its real GUI script editor to create two Stroma cells and two Other plain detections in the same image plane.

- Steps to Reproduce:
  1. Run mixed-distance-probe.groovy in QuPath's GUI script editor; it adds the four named objects and calls detectionCentroidDistances(false).
  2. Inspect the measurement names recorded for each of the four objects.
  3. Remove the two cells, run the same command again, and inspect the two remaining detections as a control.

- Expected Behavior:
  The two ordinary detections should receive centroid distance measurements in the mixed hierarchy.

- Basis for Expected Behavior:
  QuPath’s detectionCentroidDistances script command is applied to a hierarchy containing four detection objects; the same two ordinary detections receive distance measurements when the cells are removed. The source issue #1550 describes the same mixed-type omission.

- Actual Behavior:
  With cells present, the two cells received Distance to detection Stroma px while both ordinary detections had no measurements. After removing the cells, both ordinary detections received Distance to detection Other px.

- Affected Workflow and User Impact:
  Spatial analysis on mixed cell and ordinary detection data silently leaves the ordinary detections without distance columns.

- Reproducibility:
  Consistently reproducible

### BUG-004: Dark ordinary RGB photograph is estimated as Fluorescence

- Environment and Preconditions:
  Pinned QuPath 0.8.0-SNAPSHOT on Ubuntu/Xorg. Use photo-issue1178-control.jpg and make two PNGs with make_controlled_photo.py: normal applies round(40 + 0.6 * channel) to each original channel; dark applies round(0.5 * channel) to the normal image. Both retain three RGB channels. The generated inputs are photo-issue1178-normal.png and photo-issue1178-dark.png.

- Steps to Reproduce:
  1. Run image-type-controlled.groovy in QuPath's live GUI script editor; it opens each supplied PNG with ImageServerProvider.buildServer(path, BufferedImage.class).
  2. Call GuiTools.estimateImageType(server, ImageIO.read(file)) for the normal control and dark target, as QuPathGUI does when estimating an image's type.
  3. Record server.isRGB(), server.nChannels() and the returned image type for each file.

- Expected Behavior:
  Both versions of the ordinary photograph should be treated as Other; lower exposure does not make the RGB scene a fluorescence image.

- Basis for Expected Behavior:
  QuPath issue #1178 states that normal photographs should be Other and that dark RGB images should not default to Fluorescence. The Image Type setting exposes Other as a valid category, and QuPathGUI calls this same estimator.

- Actual Behavior:
  The normal control was RGB, three channels, range 40..193 and returned Other. The same photograph at half brightness was RGB, three channels, range 20..96 and returned Fluorescence.

- Affected Workflow and User Impact:
  The automatically chosen image type is wrong for a dark ordinary photo, requiring manual correction before image-type-dependent analysis.

- Reproducibility:
  Consistently reproducible

### BUG-005: Even-sized circular intensity masks shift sampling on a linear image gradient

- Environment and Preconditions:
  Pinned QuPath 0.8.0-SNAPSHOT running on Ubuntu/Xorg. In its GUI script editor, use a 64 × 64 RGB PNG whose red channel equals 3 times the x coordinate. Create an ellipse ROI at x=31, y=31, width=2, height=2 (centroid 32,32).

- Steps to Reproduce:
  1. Load circle-mask-gradient.png with ImageServerProvider and create a fresh ImageData for each check using circle-mask-probe-v2.groovy in the live QuPath script editor.
  2. Call QuPath’s IntensityFeaturesPlugin with Circular tiles, tileSizePixels=4, downsample=1, colorRed=true, doMean=true; record Red Mean.
  3. Repeat with Square tiles at diameter 4, then Circular tiles and Square tiles at diameter 5 as controls, keeping image and ROI identical.

- Expected Behavior:
  For a linear red gradient, circular and square masks centered on the same ROI should have the same mean x position at a given diameter. The odd-size control should agree as well.

- Basis for Expected Behavior:
  The QuPath issue #1239 expected behavior is no apparent circular-mask shift for either even or odd pixel sizes. Equal-centered symmetric masks over a linear gradient share the same mean x coordinate.

- Actual Behavior:
  At diameter 4, the circular mask returned Red Mean 93.5454545 while the square mask returned 94.5. This 0.9545455 red-unit difference represents a 0.31818-pixel leftward shift of the sampled mean x. At diameter 5, both returned 96.0.

- Affected Workflow and User Impact:
  Even-sized circular intensity tiles can change quantitative measurements on small regions.

- Reproducibility:
  Consistently reproducible

### BUG-006: Pasting text copied within the Rich script editor throws a clipboard ClassCastException

- Environment and Preconditions:
  QuPath 0.8.0-SNAPSHOT at commit 4657a94c5e67054ef99901115ad66448047124df, Ubuntu 22.04.3 x86_64 with Xorg. The Rich script editor is open in Groovy mode with an editable tab.

- Steps to Reproduce:
  1. In QuPath's Rich script editor, paste the plain text 'println 123' into the tab; it appears normally.
  2. Select that line with Ctrl+A and copy it using Ctrl+C in the same editor.
  3. Move the caret to the end and press Ctrl+V to paste the editor’s own copied text.

- Expected Behavior:
  A second copy of the selected script text is inserted without an error.

- Basis for Expected Behavior:
  Ordinary editor copy/paste behavior; PR #2235 describes and fixes this RichTextFX clipboard cast defect in a child commit immediately after the fixed pin.

- Actual Behavior:
  QuPath displayed a ClassCastException and left only the original println 123 line. Its log records java.nio.HeapByteBuffer cannot be cast to byte[] at org.fxmisc.richtext.ClipboardActions.paste:91 and CustomCodeArea.paste:40.

- Affected Workflow and User Impact:
  Copying and pasting within the script editor fails and interrupts script editing on the tested Linux desktop.

- Reproducibility:
  Consistently reproducible

### BUG-007: Exported project image list is rejected by the path-list importer

- Environment and Preconditions:
  Pinned QuPath 0.8.0-SNAPSHOT at commit 4657a94c5e67054ef99901115ad66448047124df on Ubuntu 22.04.3/Xorg. A disposable project has one image named CONTROL_IMAGE with URI file:/home/qa/work/circle-mask-gradient.png.

- Steps to Reproduce:
  1. Run image_list_probe.groovy in the QuPath GUI script editor to create a one-image source project; use the actual Export image list save chooser to write image-list-export.txt.
  2. Open a disposable empty destination project in QuPath. Click Add images > From path list, choose image-list-export.txt, and inspect the Image paths list.
  3. Click From path list again and choose image-list-path-control.txt, which contains only the same image URI. Inspect the list as the control.

- Expected Behavior:
  The exported list should yield the image URI when read as an image path list.

- Basis for Expected Behavior:
  The Export image list and From path list commands are presented as related project image-list operations. QuPath issue #1177 states the desired round trip; the same importer accepts a plain URI control.

- Actual Behavior:
  The exporter wrote Name, ID and URIs columns plus a CONTROL_IMAGE row. The desktop From path list dialog remained empty for that file, whereas the plain-URI control populated one image path. An earlier invocation of the real importer parser returned 0 versus 1 path for the same pair.

- Affected Workflow and User Impact:
  Users must manually extract URIs from exported project image lists before using them as input to the path-list importer.

- Reproducibility:
  Consistently reproducible

### BUG-008: Saving stale GUI image data overwrites a separate script save without a conflict warning

- Environment and Preconditions:
  Fixed QuPath pin, a copied two-image project, image A open in the GUI and a separate installed QuPath CLI process writing A. The delivered installer places the same frozen runtime and JDK at /opt/swe-gui/apps/qupath/{runtime,jdk} and the ordinary source image at /opt/swe-gui/apps/qupath/colors.png. The preparation below reconstructs the two-image base in a new /tmp/qupath-0280-case; it is a path-adapted recipe, not an additional executed trial.

- Steps to Reproduce:
  1. Prepare a new disposable directory without overwriting existing data: test ! -e /tmp/qupath-0280-case && mkdir -p /tmp/qupath-0280-case/project
  2. Copy the package input image: cp /opt/swe-gui/apps/qupath/colors.png /tmp/qupath-0280-case/colors-a.png
  3. Make the second image: cp /opt/swe-gui/apps/qupath/colors.png /tmp/qupath-0280-case/colors-b.png
  4. Create the two-image project using the original supported-interface preparation command with relocated paths: env JAVA_HOME=/opt/swe-gui/apps/qupath/jdk PATH=/opt/swe-gui/apps/qupath/jdk/bin:/usr/bin:/bin /opt/swe-gui/apps/qupath/runtime/bin/QuPath script --image=/opt/swe-gui/apps/qupath/colors.png '--cmd=import qupath.lib.projects.Projects; import qupath.lib.images.servers.ImageServerProvider; import qupath.lib.objects.PathObjects; import qupath.lib.roi.ROIs; import qupath.lib.regions.ImagePlane; import java.awt.image.BufferedImage; def p=Projects.createProject(new File("/tmp/qupath-0280-case/project"), BufferedImage.class); ["a","b"].each{ n -> def s=ImageServerProvider.buildServer("/tmp/qupath-0280-case/colors-"+n+".png",BufferedImage.class); def e=p.addImage(s.getBuilder()); e.setImageName("colors-"+n); def d=e.readImageData(); [0,1].each{ i -> def o=PathObjects.createDetectionObject(ROIs.createRectangleROI(10+i*30,10,20,20,ImagePlane.getDefaultPlane())); o.getMeasurementList().put("Synthetic score",n=="a"?11+i:21+i); d.getHierarchy().addObject(o); }; e.saveImageData(d); println "ENTRY="+e.getImageName()+" DETECTIONS="+e.readImageData().getHierarchy().getDetectionObjects().size(); s.close(); }; p.syncChanges(); println "PROJECT="+p.getPath();'
  5. Launch /opt/swe-gui/bin/qupath and open /tmp/qupath-0280-case/project/project.qpproj with File > Open project. Open colors-a and draw a rectangle to make its GUI data dirty. Leave that image open.
  6. From a separate terminal save SCRIPT-0280B while image A remains loaded in the GUI: env JAVA_HOME=/opt/swe-gui/apps/qupath/jdk PATH=/opt/swe-gui/apps/qupath/jdk/bin:/usr/bin:/bin /opt/swe-gui/apps/qupath/runtime/bin/QuPath script --project=/tmp/qupath-0280-case/project/project.qpproj --image=colors-a --save '--cmd=import qupath.lib.objects.PathObjects; import qupath.lib.roi.ROIs; import qupath.lib.regions.ImagePlane; def h=getCurrentImageData().getHierarchy(); def a=PathObjects.createAnnotationObject(ROIs.createRectangleROI(140,100,30,30,ImagePlane.getDefaultPlane())); a.setName("SCRIPT-0280B"); h.addObject(a); println "SAVED="+h.getAnnotationObjects().collect{it.getName()};'
  7. In the GUI switch to colors-b and answer Yes to Save changes for A; observe whether a distinct newer-disk conflict notification appears.
  8. Inspect A through a fresh CLI read: env JAVA_HOME=/opt/swe-gui/apps/qupath/jdk PATH=/opt/swe-gui/apps/qupath/jdk/bin:/usr/bin:/bin /opt/swe-gui/apps/qupath/runtime/bin/QuPath script --project=/tmp/qupath-0280-case/project/project.qpproj --image=colors-a '--cmd=def h=getCurrentImageData().getHierarchy(); println "REOPENED="+h.getAnnotationObjects().collect{it.getName()}; println "HAS_SCRIPT_B="+h.getAnnotationObjects().any{it.getName()=="SCRIPT-0280B"};'
  9. For the control, reopen colors-a in the GUI and save SCRIPT-0280C from the separate CLI: env JAVA_HOME=/opt/swe-gui/apps/qupath/jdk PATH=/opt/swe-gui/apps/qupath/jdk/bin:/usr/bin:/bin /opt/swe-gui/apps/qupath/runtime/bin/QuPath script --project=/tmp/qupath-0280-case/project/project.qpproj --image=colors-a --save '--cmd=import qupath.lib.objects.PathObjects; import qupath.lib.roi.ROIs; import qupath.lib.regions.ImagePlane; def h=getCurrentImageData().getHierarchy(); def a=PathObjects.createAnnotationObject(ROIs.createRectangleROI(180,100,30,30,ImagePlane.getDefaultPlane())); a.setName("SCRIPT-0280C"); h.addObject(a); println "SAVED_CONTROL="+h.getAnnotationObjects().collect{it.getName()};'
  10. Use GUI File > Reload data and confirm, then switch to colors-b. Inspect A through a fresh CLI read: env JAVA_HOME=/opt/swe-gui/apps/qupath/jdk PATH=/opt/swe-gui/apps/qupath/jdk/bin:/usr/bin:/bin /opt/swe-gui/apps/qupath/runtime/bin/QuPath script --project=/tmp/qupath-0280-case/project/project.qpproj --image=colors-a '--cmd=def h=getCurrentImageData().getHierarchy(); println "CONTROL_REOPENED="+h.getAnnotationObjects().collect{it.getName()}; println "HAS_SCRIPT_C="+h.getAnnotationObjects().any{it.getName()=="SCRIPT-0280C"};'

- Expected Behavior:
  Saving the stale GUI data detects a newer disk save or preserves the separately saved object rather than silently replacing it.

- Basis for Expected Behavior:
  The CLI save completed; fresh readback after the GUI save loses B, while the explicit Reload data control preserves C.

- Actual Behavior:
  A separate installed QuPath script saved SCRIPT-0280B to the loaded project image A, but the GUI's subsequent Save changes Yes on switching to B overwrote it; fresh readback had HAS_SCRIPT_B=false. Reload data before switching preserved SCRIPT-0280C in the control.

- Affected Workflow and User Impact:
  A script-created annotation is lost when the already-open GUI subsequently saves stale project image data.

- Reproducibility:
  Consistently reproducible
