# Bug QA Report

## Basic Information

- Software Under Test: OpenJUMP
- Software Version: Fixed source commit 3270477871b65312ddd81b06d64057747f4f8c28; running log rev.1[3270477] (source POM 2.2.1).
- Shared Test Environment: Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic, x86_64, GNOME/Xorg 1920x1080, en_US.UTF-8, OpenJDK 17.0.21.0.3, JAI ImageIO TIFF reader 1.4.0. New VM system timezone Asia/Hong_Kong; task commands TZ=UTC. GH-24 has an additional fixed-runtime run on 2026-11-20 with OpenJDK 17.0.21.1 and JAI native acceleration disabled; its individual preconditions state that difference.

## Bug List


### BUG-001: NoData half of a TIFF obscures a same-extent raster beneath it

- Environment and Preconditions:
  In the OpenJUMP desktop, use 20x20 color.tif as a solid green base (RGB 0,200,80) and a same-extent 32-bit nodata.tif above it. The overlay has left-half value 7 and right-half value -9999, with TIFF GDAL_NODATA tag 42113 set to -9999. Keep default opacity and both layers visible.

- Steps to Reproduce:
  1. Open a project and use Open > File to load color.tif; confirm that the full 20x20 extent is green.
  2. Use Open > File to load nodata.tif above the base with the referenced TIFF image reader and inspect both halves of their common extent.
  3. Switch nodata.tif off and compare the same two canvas positions with the base still enabled.

- Expected Behavior:
  The valid left half of nodata.tif renders, and its -9999 NoData right half remains transparent so the green base is visible there.

- Basis for Expected Behavior:
  The fixture's TIFF GDAL_NODATA tag marks -9999, which occupies its right half; NoData pixels should not cover a visible lower layer. The two TIFFs use identical world files.

- Actual Behavior:
  With the base alone, canvas samples (800,500) and (1400,500) were both green (0,200,80). Enabling nodata.tif changed the right sample to opaque black (0,0,0) and the left sample to white (255,255,255). Disabling it restored green at both positions.

- Affected Workflow and User Impact:
  The NoData half hides the lower raster in this overlay workflow, so the underlying map cannot be inspected in that region while the overlay is visible.

- Reproducibility:
  Consistently reproducible

### BUG-002: Saving and reopening a keyed WMS layer drops its API key and makes the map unavailable

- Environment and Preconditions:
  Use a local WMS 1.1.1 endpoint at http://127.0.0.1:8879/wms? whose GetCapabilities is public and whose GetMap returns a green PNG only with api_key=TEST_KEY_047; without the key it returns HTTP 403. The endpoint is supplied by wms_auth_server.py.

- Steps to Reproduce:
  1. Use File > Open > WMS Layer; enter the endpoint, API Key Name api_key and API Key Value TEST_KEY_047; select Auth test tile, EPSG:4326 and image/png.
  2. Confirm a green tile and keyed GetMap HTTP 200, then use File > Save Project As to save wms-auth-project.jmp.
  3. Use File > Open Project to reopen that file, and inspect the map, application log and endpoint requests.

- Expected Behavior:
  Reopening the saved project retains enough of the entered WMS API key configuration to request and display the same authenticated map.

- Basis for Expected Behavior:
  The WMS Layer dialog explicitly accepts API Key Name and API Key Value. The saved project retains the WMS layer and server URL, and the keyed pre-save GetMap response confirms the entered configuration works. Saving and reopening the project should preserve the configuration required for that saved layer to function.

- Actual Behavior:
  The project XML contains WMSLayer and server URL but omits api_key and TEST_KEY_047. Reopening issues GetMap without the key; the endpoint returns HTTP 403, OpenJUMP logs WMSException and Response code: 403, and the green tile is absent. Direct controls returned HTTP 200 with the key and 403 without it.

- Affected Workflow and User Impact:
  The query-key-authenticated WMS map cannot be displayed after reopening this project without reentering the key. The layer object remains listed; the failure concerns lost access to its map.

- Reproducibility:
  Consistently reproducible

### BUG-003: Bundled Display WMS URL command fails under Java 17 instead of showing the request URL

- Environment and Preconditions:
  In the running OpenJUMP desktop with its bundled BeanTools extension and OpenJDK 17.0.21.0.3, open wms-auth-project.jmp and select its Auth test tile WMS layer. The project points to a local WMS 1.1.1 endpoint at 127.0.0.1:8879.

- Steps to Reproduce:
  1. Select Auth test tile in the layer tree.
  2. Choose Customize > BeanShell Tools > 9-Display_WMS_URL from the OpenJUMP menu.
  3. Inspect the BeanTool output window.

- Expected Behavior:
  The command shows the selected WMS layer's request URL.

- Basis for Expected Behavior:
  The bundled menu item and script are named Display WMS URL; the script calls createRequest(...).getURL() for the selected WMS layer and is intended to display it. The saved WMS project and local request log establish that this layer has a request URL.

- Actual Behavior:
  In the observed run, BeanTool output reported: Unable to make public boolean java.util.ArrayList$Itr.hasNext() accessible: module java.base does not opens java.util to unnamed module. It ended with errors and did not display the URL.

- Affected Workflow and User Impact:
  The selected WMS request URL cannot be inspected or copied using this bundled tool in the tested Java 17 desktop.

- Reproducibility:
  Consistently reproducible

### BUG-004: Shift-then-Ctrl leaves feature selection in additive mode after both keys are released

- Environment and Preconditions:
  Open selection-two-polygons.json through File > Open > File in the OpenJUMP desktop and activate Select Features. The GeoJSON contains two disjoint polygon features, west and east.

- Steps to Reproduce:
  1. Click west and then east without modifiers; confirm that only east remains selected.
  2. Press Shift, then press Ctrl. Click west while both are down, release Shift and Ctrl, and click east without either modifier.
  3. Press Ctrl alone to reset. As a control, press Ctrl then Shift, click east, release both, and click west without modifiers.

- Expected Behavior:
  After the modifier keys are released, a plain click replaces the selected feature regardless of the order in which Shift and Ctrl were pressed.

- Basis for Expected Behavior:
  The Select Features tool's normal unmodified click replaces the selection in the same fixture. Temporary modifier-key behavior should end when those keys are released; source issue #115 documents the intended contrast between press orders.

- Actual Behavior:
  The initial plain click selected one feature. After Shift then Ctrl, the plain click left both polygons selected; the status bar showed Number Selected: 2 [10 pts]. Ctrl alone reset this state. The reverse Ctrl then Shift control ended with one selected feature, Number Selected: 1 [5 pts].

- Affected Workflow and User Impact:
  Later unmodified clicks unexpectedly add features instead of replacing the selection, so users may apply subsequent feature operations to more geometry than intended until they reset the mode.

- Reproducibility:
  Consistently reproducible

### BUG-005: The default file picker hides valid .geojson files while accepting the same data as .json

- Environment and Preconditions:
  Place selection-two-polygons.json and selection-two-polygons.geojson side by side in the work directory. Both are byte-identical 402-byte GeoJSON FeatureCollections containing two disjoint polygons (SHA-256 41e00c889fc8c3770e671ccaab217e8cb9f7ec28c124a4d43fc227bbb00daf36). Use the default All supported file types filter in File > Open > File.

- Steps to Reproduce:
  1. Open File > Open > File and browse the work directory with All supported file types selected; compare the visible names of the two fixture files.
  2. Select selection-two-polygons.json through the list and load it as a control.
  3. Open the file picker again, type selection-two-polygons.geojson into File Name although it is absent from the list, and click Finish; inspect the layer tree and map.

- Expected Behavior:
  The standard .geojson extension should be listed as a selectable supported GeoJSON file, just like the identical .json file.

- Basis for Expected Behavior:
  The two files have identical valid GeoJSON content, and OpenJUMP parses and displays the manually entered .geojson path. The File > Open > File picker advertises All supported file types; the later project change titled 'accept geojson as a valid file extension' confirms the intended extension handling.

- Actual Behavior:
  In the observed run, the picker listed only selection-two-polygons.json in that directory. Typing the existing .geojson path and clicking Finish loaded a second layer displaying the same two polygons. Guest-side SHA-256 hashes of the two source files were identical.

- Affected Workflow and User Impact:
  Normal browse-and-select import hides files using the standard GeoJSON extension. Users must manually type the path or rename the file to discover and load it.

- Reproducibility:
  Consistently reproducible

### BUG-006: Saving a project after Save Dataset As (testing) fails on a java.net.URI XML Binder exception

- Environment and Preconditions:
  In the fixed OpenJUMP desktop, load selection-two-polygons.json as a vector layer and select it in the layer tree. The File menu includes Save Dataset As (testing) and Save Project.

- Steps to Reproduce:
  1. Save the loaded project normally as qa41-control.jmp and confirm that the file exists.
  2. Choose File > Save Dataset As (testing), enter the clean filename qa41-clean with JUMP GML selected, and click Finish. Confirm that qa41-clean.jml exists.
  3. Press Ctrl+S to save the same project again and inspect the dialog and application log.

- Expected Behavior:
  A project that saved normally before the dataset export should still save after the visible export workflow.

- Basis for Expected Behavior:
  The normal save control succeeded with the same vector layer, and Save Dataset As (testing) completed an actual .jml export. Project saving should serialize the retained dataset reference rather than reject its java.net.URI value; issue #41 reports this save-project failure.

- Actual Behavior:
  The normal project save produced a 5,028-byte .jmp file. The clean dataset export produced a 1,729-byte .jml file. The subsequent Ctrl+S opened XML Binder Exception, saying it could not find a java2xml file for java.net.URI; application.log recorded the error at 2026-11-19 05:13:44 UTC.

- Affected Workflow and User Impact:
  The project cannot be saved after this dataset export path, so the user cannot retain subsequent project state through the normal save command.

- Reproducibility:
  Consistently reproducible

### BUG-007: Feature Info keyboard shortcut creates duplicate windows instead of reusing one

- Environment and Preconditions:
  In the fixed OpenJUMP desktop, load selection-two-polygons.json and select its west polygon with Select Features. The status bar shows one selected feature. Feature Info is available through Alt+I and the toolbar information cursor.

- Steps to Reproduce:
  1. Press Alt+I once with the task frame active, then inspect the Feature Info window.
  2. Refocus the task frame, press Alt+I again without changing the selected feature, and count Feature Info entries under Window.
  3. Close the shortcut-created windows. Use the information cursor on west and then east polygons; inspect the frame content and count Feature Info entries under Window.

- Expected Behavior:
  The second keyboard request reuses the existing Feature Info frame, as the information cursor does when the selected feature changes.

- Basis for Expected Behavior:
  The toolbar information cursor updated one Feature Info frame from west to east in the same fixed desktop. OpenJUMP issue #71 describes one shared InfoFrame as the intended behavior; its subsequent repair PR #195 explicitly targets reuse of the task frame’s single InfoFrame.

- Actual Behavior:
  After one Alt+I request, one Feature Info frame showed the west polygon. After the second request, Window listed two separate Feature Info: qa41-control entries. The cursor control left only one Feature Info entry and its content changed to east.

- Affected Workflow and User Impact:
  Repeated keyboard requests accumulate overlapping information windows, obscuring which one reflects the current feature and cluttering the map workspace.

- Reproducibility:
  Consistently reproducible

### BUG-008: Single-value raster classification uses out-of-range classes and blanks the map

- Environment and Preconditions:
  In the fixed OpenJUMP desktop, use three-values.tif, a 20x20 one-band TIFF with only values 1, 2 and 3 (140, 140 and 120 pixels), and its same-name world file. Import through Open > Sextante Raster Image; ordinary Open > File creates a referenced image layer and does not expose the tested Raster Styles command.

- Steps to Reproduce:
  1. Select the Sextante grid layer and open Raster > Raster Color Editor; note the Stretched tab's minimum and maximum.
  2. Open Single values and click Ramp all. Inspect the class values in its table.
  3. Click Apply and inspect the map extent that displayed the grid before the classification.

- Expected Behavior:
  The single-value table contains classes for the actual 1, 2 and 3 pixel values, and applying the style still displays the three data regions.

- Basis for Expected Behavior:
  The independently checked TIFF histogram contains only 1, 2 and 3; the same fixed desktop's Stretched tab reports min 1.0 and max 3.0. Issue #112 describes Single values classification and a legend outside a discrete raster's real range.

- Actual Behavior:
  The Stretched tab showed 1.0–3.0. Single values was empty on entry; Ramp all produced only 0.0 and 128.0. After Apply at 05:36:43 UTC, the selected grid layer's map extent was blank white instead of the previously visible data.

- Affected Workflow and User Impact:
  The discrete-raster styling workflow produces classes unrelated to the source data and removes the thematic raster from the visible map.

- Reproducibility:
  Consistently reproducible

### BUG-009: Paste Styles silently replaces the target layer's SRID

- Environment and Preconditions:
  In the fixed OpenJUMP desktop, load two copies of the provided two-polygon GeoJSON as separate vector layers. Name the second style-target. Set the source layer's SRID to 3857 and leave style-target at 4326. Give the source a green fill and the target a red fill.

- Steps to Reproduce:
  1. Select the source layer and open Layer > Set SRID to confirm 3857; cancel without changing it. Select style-target and confirm 4326 in the same dialog; cancel.
  2. Select the source layer, choose Layer > Style > Copy Styles, then select style-target and choose Layer > Style > Paste Styles.
  3. Confirm that style-target now has the source's green fill, then reopen Layer > Set SRID for style-target and read the value without editing it.

- Expected Behavior:
  The target receives the green visual style and retains its 4326 SRID.

- Basis for Expected Behavior:
  The UI command is explicitly Paste Styles, while SRID is managed by the separate Layer > Set SRID command. Issue #145 describes the unintended SRID copy, and the later repair ab61580 targets this behavior.

- Actual Behavior:
  The target changed from red to green, showing the style paste ran. Its Set SRID value changed from 4326 before the paste to 3857 afterward, matching the source layer.

- Affected Workflow and User Impact:
  A visual styling operation silently alters the target layer's spatial reference metadata. Subsequent coordinate-dependent use can treat that layer under the wrong SRID.

- Reproducibility:
  Consistently reproducible

### BUG-010: Merge polygons fails with a null pointer exception on geometry-only layers

- Environment and Preconditions:
  In the fixed OpenJUMP desktop, use merge-noattr.json: two adjacent valid polygons of areas 1 and 3 with empty GeoJSON properties. Use merge-withattr.json as a control; its coordinates are identical and it adds only a name property. Import each through File > Open > File, select the layer in the tree, and clear feature selection with Edit > Clear Selection.

- Steps to Reproduce:
  1. Select merge-noattr in the layer tree and choose Tools > Edit Geometry > Merge Selected or Small Polygons with Neighbors.
  2. Leave merge with neighbor that has the largest area selected and minimum area at 10.0. Click OK and inspect the dialog/result tree.
  3. Repeat the same menu and parameters on merge-withattr, the paired layer whose features each have a name attribute.

- Expected Behavior:
  The geometry-only layer can use the geometric merge method without a nongeometry attribute; the tool should produce a result or a meaningful input warning.

- Basis for Expected Behavior:
  The dialog presents area and shared-edge merge methods, with Use an attribute as an optional control only when fields exist. The paired attributed fixture succeeds with the same geometry and parameters. The subsequent source repair 80fac237 specifically adds the attribute control even for fieldless layers and disables it there.

- Actual Behavior:
  For merge-noattr, the dialog omitted Use an attribute; clicking OK at 06:17 UTC displayed Null Pointer Exception: the return value of AbstractMultiInputDialog.getValue(String) was null, so Boolean.booleanValue() could not be invoked. No Result layer appeared. For merge-withattr, the dialog included Use an attribute and clicking OK created a Result layer.

- Affected Workflow and User Impact:
  A geometry-only polygon layer cannot complete this merge workflow under otherwise valid inputs.

- Reproducibility:
  Consistently reproducible

### BUG-011: Styling a legacy TIFF image layer leaves the image blank with a TIFF reader exception

- Environment and Preconditions:
  On the fixed OpenJUMP desktop, use three-values.tif and its matching world file. Open it via File > Open > File as a legacy referenced-image layer. In the decisive 2026-11-20 run, use OpenJDK 17.0.21.1 and JAVA_TOOL_OPTIONS=-Dcom.sun.media.jai.disableMediaLib=true; this disables unavailable JAI native acceleration while keeping the fixed OpenJUMP runtime and reader route.

- Steps to Reproduce:
  1. Open three-values.tif through File > Open > File with Referenced Image (Java Advanced Imaging TIFF) selected; confirm the dark 20x20 image displays before styling and the current session log has no TIFFImageReader exception.
  2. Right-click its legacy image layer, choose Style > Change Styles, keep Line enabled, set line width to 3, and click Apply.
  3. Close the style dialog and compare the map and application log with the pre-style state.

- Expected Behavior:
  The displayed TIFF remains visible after the line style is applied, without a reader-construction exception.

- Basis for Expected Behavior:
  The same TIFF had rendered through the same legacy reader before the style operation. Change Styles offers a line-width control for the layer, so applying it should not make the image unreadable.

- Actual Behavior:
  The pre-style image was visible as a near-black patch (source values 1 to 3), with no TIFFImageReader error in the new session log. After line width 3 was applied and the dialog closed at 2026-11-20 10:59:02 UTC, the image disappeared and the log reported TIFFImageReader InstantiationException caused by NoSuchMethodException for its no-argument constructor.

- Affected Workflow and User Impact:
  Styling a TIFF loaded through the legacy referenced-image route can remove its image from the map, preventing inspection of that layer.

- Reproducibility:
  Consistently reproducible

### BUG-012: About lists literal build date placeholders for spatial datastore extensions

- Environment and Preconditions:
  Run the fixed OpenJUMP build and open Help > About > Extensions. The same panel also lists Geometry Converter, which provides a resolved build date for comparison.

- Steps to Reproduce:
  1. Choose Help > About and select the Extensions tab.
  2. Read the version text for Oracle Spatial, MariaDB/MySQL, MySQL, Spatialite, H2GIS and Postgis Datastore Extension; compare the Geometry Converter line in the same panel.

- Expected Behavior:
  Each extension version line contains resolved build/version information, without a raw template variable.

- Basis for Expected Behavior:
  The About > Extensions panel presents version details for troubleshooting. The same panel resolves Geometry Converter to 20261117 mvn build rev.1[3270477]. The later repair 4c95bb9 replaces the spatial datastore extension version formatter with JUMPVersion.CURRENT_VERSION.

- Actual Behavior:
  At 06:44 UTC, all six spatial datastore extension rows displayed rev.1[3270477](${version.buildDate}) literally. Geometry Converter displayed 20261117 mvn build rev.1[3270477] in the same panel.

- Affected Workflow and User Impact:
  The spatial datastore extension build date is unavailable from About, hindering users who need an exact version when diagnosing datastore setup or reporting a problem.

- Reproducibility:
  Consistently reproducible

### BUG-013: Deleting a selected feature is ignored after detaching an uncached PostGIS layer

- Environment and Preconditions:
  Use the fixed OpenJUMP desktop with a local PostGIS qa047 database containing qa_features, two POINT rows (id 1 west and id 2 east) in EPSG:4326. In File > Open > Data Store Layer, select qa_features with Caching unchecked and load it into a new project.

- Steps to Reproduce:
  1. Select the PostGIS layer, choose Editable, and accept the dialog that says it will detach the non-writable datasource.
  2. Select the west point, confirm one selected point in the status bar, then press Delete and inspect the map and View / Edit Attributes.
  3. As a control, make a normal two-feature GeoJSON layer editable, use Select Current Layer Items, press Delete, and inspect its attribute count.

- Expected Behavior:
  The selected point disappears from the detached in-memory layer and qa_features decreases from two displayed features to one.

- Basis for Expected Behavior:
  The visible detach dialog explicitly promises to make the layer editable by detaching its source. Delete removes selected features from an ordinary editable vector layer in the same desktop. Issue #61 reports ignored edit operations after datastore detachment, and later PR #194 materialises streaming layers before detaching.

- Actual Behavior:
  At approximately 07:18 UTC, after accepting detach, the selected point showed Number Selected: 1 [1 pts]. Pressing Delete cleared the selection but left the same point visible; View / Edit Attributes still showed qa_features (2 Features), including both id 1 and id 2. In the normal editable GeoJSON control, Delete removed both selected polygons and its attribute table showed 0 Features.

- Affected Workflow and User Impact:
  A user who accepts the promised editability of an uncached datastore layer cannot delete a feature from its detached in-memory copy, so the apparent edit silently fails.

- Reproducibility:
  Consistently reproducible

### BUG-014: Loading a PostGIS row changes a NULL secondary geometry attribute into an empty collection

- Environment and Preconditions:
  Use the fixed OpenJUMP desktop and its local qa047 PostGIS connection. Create qa_secondary_geom with id, primary geom geometry(Point,4326), and nullable secondary_geom geometry(Point,4326). Row 1 has geom POINT(0 0) and secondary_geom SQL NULL; row 2 has geom POINT(1 1) and secondary_geom POINT(2 2). Grant the connection role SELECT on the table.

- Steps to Reproduce:
  1. In File > Open > Data Store Layer, expand qa047-local and select qa_secondary_geom with geom as the primary geometry; click Finish.
  2. Right-click the loaded layer and open View / Edit Attributes. Inspect secondary_geom for rows id 1 and id 2.
  3. Query the same database table for secondary_geom IS NULL and ST_AsText(secondary_geom), ordered by id, and compare the values.

- Expected Behavior:
  Row 1 retains a null secondary geometry attribute and row 2 displays POINT (2 2). An absent secondary value must remain distinguishable from an explicitly empty geometry.

- Basis for Expected Behavior:
  SQL NULL and GEOMETRYCOLLECTION EMPTY are different PostGIS values. The selected primary geometry is non-null in both rows, so a primary geometry fallback does not apply. The later aed9b9b repair explicitly preserves nullity for a secondary OBJECT geometry attribute.

- Actual Behavior:
  At approximately 08:25 UTC, the desktop table displayed GEOMETRYCOLLECTION EMPTY for row 1 secondary_geom. The frozen SQL query output says secondary_is_null=t and has an empty secondary_wkt field for that row. Row 2 displayed POINT (2 2), matching its SQL value and serving as the same-route non-null control.

- Affected Workflow and User Impact:
  Users inspecting or processing a second geometry column receive a fabricated empty geometry for rows whose database value is missing. Null-sensitive filtering or export can therefore change meaning.

- Reproducibility:
  Consistently reproducible

### BUG-015: Copying and pasting a LayerView makes the copied view selectable

- Environment and Preconditions:
  Use the fixed OpenJUMP desktop with a two-polygon vector layer named merge-withattr in a project. Right-click that layer and choose Add A New LayerView. The resulting linked view appears as -> merge-withattr and starts non-selectable.

- Steps to Reproduce:
  1. Right-click the new -> merge-withattr LayerView and observe that Selectable is unchecked.
  2. Use Copy Selected Layers on the view. Right-click the Working category and choose Paste Layers; the copy appears as v (2).
  3. Right-click v (2), observe its Selectable state, clear feature selection, and choose Select Current Layer Items.
  4. Clear selection again; choose Select Current Layer Items on the original -> merge-withattr view as the matching control.

- Expected Behavior:
  Copying a LayerView preserves its non-selectable view behavior; the pasted copy should not select the underlying two polygon features when the original view does not.

- Basis for Expected Behavior:
  The original LayerView has Selectable unchecked in the same desktop and its Select Current Layer Items control yields zero. A copy of a view should retain that view behavior. The later 30ba69a change replaces the generic Layer clone with subclass construction, corroborating the observed type loss.

- Actual Behavior:
  At approximately 08:36 UTC, the pasted v (2) context menu showed Selectable checked. Select Current Layer Items on v (2) highlighted both polygons and the status showed two layer items selected. After clearing selection, the original -> merge-withattr view still showed Selectable unchecked, and the same command selected zero items.

- Affected Workflow and User Impact:
  A copied layer view can unexpectedly take part in selection-driven operations, so a project with duplicate view geometry can select or edit through a layer the user expected to behave as a view.

- Reproducibility:
  Consistently reproducible

### BUG-016: A constant-value TIFF is invisible through the Sextante raster import route

- Environment and Preconditions:
  Use the fixed OpenJUMP desktop. Prepare two 20x20 grayscale TIFFs with identical world files. constant-seven.tif has 400 pixels of value 7; two-values.tif has 200 pixels of 7 and 200 of 8. Both are valid non-NoData data.

- Steps to Reproduce:
  1. Choose File > Open > Sextante Raster Image, select constant-seven.tif, and finish. Zoom to its raster extent.
  2. Repeat the same import route for two-values.tif. Observe its displayed extent in the same task frame and viewport.
  3. Uncheck the two-values layer while leaving constant-seven checked; compare the same map region without changing zoom.

- Expected Behavior:
  The constant-value grid should be visible within its valid 20x20 extent, even though all samples have the same value.

- Basis for Expected Behavior:
  Both TIFFs contain valid samples and use identical dimensions and georeferencing. The two-value control establishes that the Sextante raster route and current viewport can display this grid extent. Issue #113 names the constant-value visibility failure, and the later ed9784b repair addresses that case. The complete 32-comment issue discussion confirms the Sextante import route and records the maintainer decision that a single-value grid should be visibly gray by default.

- Actual Behavior:
  At about 08:48 UTC the two-value raster rendered a black 818x407 map region. After its visibility checkbox was cleared, the checked constant-seven raster left all 332,926 pixels of the identical measured region white. Its TIFF contains 400 value-7 samples and the same world file as the control.

- Affected Workflow and User Impact:
  A homogeneous raster loaded as a Sextante grid appears to contain no map data, preventing visual inspection and comparison with other grid layers.

- Reproducibility:
  Consistently reproducible

### BUG-017: Positive-Y world-file TIFF renders north and south image content reversed

- Environment and Preconditions:
  On the fixed OpenJUMP desktop, place y-north-up.tif and y-south-up.tif in one directory with their same-stem .tfw files. The two 100x100 TIFFs are byte-identical: rows 0-49 are red (220,35,40), rows 50-99 blue (30,75,220). Both world files cover x,y [0,100]; their Y steps are -1 and +1 respectively.

- Steps to Reproduce:
  1. Use File > Open > File to import y-north-up.tif with the default Referenced Image (Java Advanced Imaging TIFF Image Reader) choice. Observe it alone in the map: red appears in the upper half.
  2. Import y-south-up.tif through the same route, then turn the north-up layer off so the south-up layer is the only TIFF displayed.
  3. At the same viewport inspect the upper and lower halves; toggle the layers separately to compare their orientation.

- Expected Behavior:
  A +1 Y step maps the TIFF's first red rows to low map Y, so the south-up layer should show red in the southern/lower half and blue in the northern/upper half. The -1 control should show red at the top.

- Basis for Expected Behavior:
  The world-file affine Y equation is y = E*row + F: E=+1 and F=0.5 for the target, E=-1 and F=99.5 for the control. Their TIFF pixel arrays and geographic extents match. SourceForge bug #514 describes positive-Y georeferenced image orientation as unresolved.

- Actual Behavior:
  At approximately 11:22 UTC, both isolated layers displayed red at the map's upper half and blue at the lower half. The paired screenshots sampled (1300,225) as (220,35,40) and (1300,450) as (30,75,220) for both layers. The positive-Y target therefore painted the red first rows at high Y instead of low Y.

- Affected Workflow and User Impact:
  South-up image content is placed at the wrong north/south map positions, which can mislead visual comparison with correctly georeferenced layers.

- Reproducibility:
  Consistently reproducible

### BUG-018: Offered Standard TIFF reader cannot open a valid GeoTIFF on Java 17

- Environment and Preconditions:
  Use the fixed OpenJUMP desktop on OpenJDK 17.0.21.0.3 with the attached SourceForge #498 small_world.tif (400x200 RGB, 240574 bytes). Its SHA-256 is ea15ac8980a9a68a49ae28f9d63cbe098b079b54d625434f4811db92a8ec2ed0.

- Steps to Reproduce:
  1. Choose File > Open > File and select sf498-small_world.tif.
  2. On Select File Types, choose Referenced Image (Standard TIFF image reader, version 1.0, Oracle Corporation) and finish.
  3. Dismiss the error, repeat File > Open > File with the same TIFF, leave the default Java Advanced Imaging TIFF Image Reader 1.4.0 selected, and finish.

- Expected Behavior:
  The offered Standard TIFF reader should import the valid TIFF without a Java module-access error; the alternate reader confirms that the input can be decoded and rendered.

- Basis for Expected Behavior:
  OpenJUMP exposes the Standard TIFF reader as a selectable Referenced Image driver. The same unchanged attachment imports with the default JAI TIFF reader. SourceForge #498 reports this Standard reader's IllegalAccessException among multiple driver outcomes; only this variant is claimed here.

- Actual Behavior:
  At 11:27:17 UTC, the Standard TIFF route showed Referenced Image Exception and did not add the image layer. The application log identifies IllegalAccessException when ImageryLayerDataset accesses com.sun.imageio.plugins.tiff.TIFFImageReaderSpi, which java.desktop does not export to the unnamed module. At 11:31:21 UTC, the default JAI route loaded the same file and displayed the world image as a new layer.

- Affected Workflow and User Impact:
  Choosing the offered Standard TIFF reader blocks this raster import until the user retries with another reader; the default reader remains available.

- Reproducibility:
  Consistently reproducible

### BUG-019: Open File wizard ignores a newly typed filename when Finish is clicked

- Environment and Preconditions:
  Use the fixed OpenJUMP desktop with the attached distinct, valid JSON feature files in /home/qa/work: aaa-sf480-theme.json (229 bytes, SHA-256 3010bdddaff4231d7d821e31e75b08fb5c487b38938057f5c9a7fd919955ffe6) and flash-offscreen-polygon.json (573 bytes, SHA-256 54ada0f35ff9dad51fb8364e5836ef9aa532e956180160fa20b13c61176ea632). Both use the supported .json suffix.

- Steps to Reproduce:
  1. Choose File > Open > File and select aaa-sf480-theme.json in the file list.
  2. Click File Name, replace its contents with /home/qa/work/flash-offscreen-polygon.json, and leave the original list selection in place.
  3. Click Finish and inspect the added layer or application log. Repeat the target once.
  4. As a control, open the wizard again, type flash-offscreen-polygon.json in File Name, and press Enter in that field.

- Expected Behavior:
  Finish opens the valid file displayed in File Name, the same file that Enter opens from that field.

- Basis for Expected Behavior:
  The wizard presents File Name as the selected path to load and offers Finish to complete that operation. Both JSON files are valid inputs; the Enter control confirms that the second path is readable through this exact wizard.

- Actual Behavior:
  The File Name field visibly contained the second path, but Finish loaded aaa-sf480-theme.json. Pressing Enter with the second name loaded flash-offscreen-polygon.json ; its two features appeared in the attribute table.

- Affected Workflow and User Impact:
  The wizard can silently open the previously selected dataset instead of the one the user typed, risking analysis of the wrong features.

- Reproducibility:
  Consistently reproducible

### BUG-020: Reopening a quantile colour theme resets the method to Equal Interval

- Environment and Preconditions:
  OpenJUMP at fixed commit 3270477871b65312ddd81b06d64057747f4f8c28 on the task Ubuntu 22.04/Xorg desktop. Open the attached sf223-six-points.jml, which has six points and an INTEGER score field with values 1, 2, 3, 4, 100, 101.

- Steps to Reproduce:
  1. Right-click the JML layer, choose Style > Change Styles > Colour Theming, enable it for score, select Quantile / Equal Number and range count 5, then click OK.
  2. Reopen Change Styles > Colour Theming on the same layer and note the method field and existing break values.
  3. Without changing the method, change only range count to 4 and note the new break values.
  4. As a control on the same layer, explicitly choose Quantile / Equal Number again and set range count 4.

- Expected Behavior:
  The non-default Quantile method remains selected when the dialog is reopened, so a later class-count change still uses quantiles.

- Basis for Expected Behavior:
  SourceForge bug #223 reports this exact lost-method behavior, and its maintainer discussion acknowledges that the method is lost where it could persist. The existing quantile breaks are retained on reopen, so the dialog has enough context to avoid silently presenting a different algorithm.

- Actual Behavior:
  Quantile with count 5 initially generated lower breaks 1, 2, 3, 52. On reopen, those breaks remained, but the method field read Equal Interval. Changing only count to 4 then generated 1, 34, 67. Explicitly reselecting Quantile with count 4 generated 1, 2, 3 on the same input.

- Affected Workflow and User Impact:
  A user changing the class count after reopening a map can silently replace quantile classification with equal intervals and change the thematic legend.

- Reproducibility:
  Consistently reproducible

### BUG-021: Selecting the Working category disables Noder commands for an already selected editable polygon

- Environment and Preconditions:
  OpenJUMP fixed source pin 3270477871b65312ddd81b06d64057747f4f8c28, compiled archive SHA-256 264fc33bca6cc716fecc513efb732e689de905cacd5cbea80b59f5682edf75ca, Ubuntu 22.04.3 LTS x86_64, OpenJDK 17.0.21.0.3, GNOME Xorg. Original desktop observation: 2026-11-19T06:55:00Z on test VM. Use the supplied selection-two-polygons.json fixture in a new project. The installer supplies the exact UTF-8 GeoJSON input under /opt/swe-gui/fixtures/openjump/. Save output to a writable working directory.

- Steps to Reproduce:

  1. Start /opt/swe-gui/bin/openjump, create a new project, and use File > Open > File to load /opt/swe-gui/fixtures/openjump/selection-two-polygons.json. Press Enter to commit a typed path before completing the wizard.
  2. Make the polygon layer editable and select the west polygon using Select Features.
  3. Confirm Number Selected: 1 [5 pts], with the polygon layer selected in the layer tree.
  4. Right-click the selected polygon and inspect the six Noder commands, including Node polygons and Split features; they are enabled.
  5. Dismiss the context menu and click the Working category in the layer tree without changing feature selection or layer editability.
  6. Right-click the same selected polygon and inspect the Noder commands again.

- Expected Behavior:
  The canvas context menu should keep Noder operations available for the selected editable feature when only the layer-tree category focus changes.

- Basis for Expected Behavior:
  The paired control uses the identical selected polygon and editable layer. A user invoking a feature context menu reasonably expects available geometry operations to follow that feature's selection and editability. This is a bounded usability expectation, not an asserted upstream specification.

- Actual Behavior:
  All six Noder commands became disabled after Working was selected, although the west polygon remained selected and its layer remained editable. Both screenshots retain a selection count of one.

- Affected Workflow and User Impact:
  Node and split operations cannot be invoked from the selected feature's context menu after the user shifts tree focus to the category. Reselecting the polygon layer in the tree restores the demonstrated enabled state.

- Reproducibility:
  Consistently reproducible
