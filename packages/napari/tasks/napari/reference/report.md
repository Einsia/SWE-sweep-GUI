# Bug QA Report

## Basic Information

**Software Under Test:** napari

**Software Version:** 0.7.1.dev1+g26e0edadd; pinned commit 26e0edadd41d2b4ae6eaebcb041a58ab964ae39c

**Shared Test Environment:** Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic, x86_64, Xorg 1920x1080, UTC, en_US.UTF-8 guest command environment; Python 3.12.11, PyQt6 6.12.1, Qt runtime package 6.12.0, NumPy 2.5.5, VisPy 0.17.0, magicgui 0.10.2. Optional fixture libraries xarray 2025.7.1 and Zarr 2.18.7 were isolated from the pinned application installation.

## Current Bug List

23 fixed-pin QA groups are reported below.

### BUG-001: Negative image scale produces a blank averaged fractional slice

**Environment and Preconditions:**

A 5x5x5 float32 all-ones image used mean projection, contrast limits (0,1), and axis-0 margins 0.125 on both sides.

**Steps to Reproduce:**

1. Add a 5x5x5 float32 array of ones with mean projection, contrast limits (0,1), scale (-1,1,1), and 0.125 margins on axis 0.
2. Set axis-0 world point to -1.5 and inspect the image and warnings.
3. Repeat with scale (1,1,1) and mirrored point +1.5, keeping the margins.

**Expected Behavior:**

Every nonempty slice stays all ones and visible; no all-NaN blank slice appears.

**Basis for Expected Behavior:**

Every sampled plane of the all-ones array contains value 1; an in-range mean projection should therefore remain white.

**Actual Behavior:**

The negative-scale target displayed a black empty slice and emitted "Mean of empty slice" and "invalid value encountered in divide". The positive-scale control displayed a white all-ones slice.

**Affected Workflow and User Impact:**

An in-range fractional slice of uniform data appears empty during averaged navigation.

**Reproducibility:**
  Consistently reproducible

### BUG-002: Rolling axes with a time-valued surface raises IndexError

**Environment and Preconditions:**

A visible 2D Viewer held a 16-cubed binary sphere image and a marching-cubes surface with ten rows of per-vertex values.

**Steps to Reproduce:**

1. Generate a 16-cubed binary sphere and extract marching-cubes vertices and faces.
2. Add the image and a surface with ten rows of per-vertex values to a 2D Viewer.
3. Invoke Viewer dims.roll(), corresponding to Ctrl+E, and compare with an image-only Viewer.

**Expected Behavior:**

The surface remains displayed and no IndexError interrupts the viewer.

**Basis for Expected Behavior:**

Axis rolling is a supported Viewer action; a surface with additional value dimensions should remain sliceable while spatial axes are reordered.

**Actual Behavior:**

The axis roll raised IndexError: index 2 is out of bounds for axis 0 with size 2, from napari/layers/surface/_slice.py. The image-only control rolled to order (2,0,1).

**Affected Workflow and User Impact:**

The user cannot roll visible spatial axes while inspecting this extra-dimensional surface.

**Reproducibility:**
  Consistently reproducible

### BUG-003: Boolean EnumSchemaWidget rejects a valid true state

**Environment and Preconditions:**

The installed napari Qt JSON-schema EnumSchemaWidget was shown with boolean enum [true,false]; a string enum ["true","false"] was the control.

**Steps to Reproduce:**

1. Construct and show napari's installed EnumSchemaWidget with type boolean and enum [true,false].
2. Set its state to true and capture the exception.
3. Construct the same widget with string enum ["true","false"] and set state to "true" as a control.

**Expected Behavior:**

The Boolean EnumSchemaWidget should accept true, a value explicitly listed in its enum.

**Basis for Expected Behavior:**

The schema explicitly includes boolean true, so the corresponding selection must be accepted by its enum control.

**Actual Behavior:**

The boolean widget raised ValueError: True in EnumSchemaWidget.state. The string enum control accepted "true" and reported state "true".

**Affected Workflow and User Impact:**

The boolean enum Qt control cannot initialize its selected value.

**Reproducibility:**
  Consistently reproducible

### BUG-004: Shapes conversion to labels fails in 3D display mode

**Environment and Preconditions:**

A visible Viewer contained a 30-cubed ones image and a four-vertex polygon Shapes layer.

**Steps to Reproduce:**

1. Add a 30x30x30 ones image and a four-vertex polygon Shapes layer.
2. Call Shapes.to_labels() in 2D display and confirm a nonempty labels array.
3. Repeat the same conversion in 3D display mode.

**Expected Behavior:**

Shapes.to_labels() should return a nonempty labels array in 3D display without raising an exception.

**Basis for Expected Behavior:**

Shapes conversion produces a labels array for the polygon in 2D; changing display mode should not make the same shape unconvertible.

**Actual Behavior:**

2D conversion produced an 11x21x21 labels array with sum 121. In 3D display, Shapes.to_labels() raised ValueError: operands could not be broadcast together with shapes (4,3) (2,).

**Affected Workflow and User Impact:**

The selected polygon cannot be converted into a labels layer while the Viewer is in 3D mode.

**Reproducibility:**
  Consistently reproducible

### BUG-005: Converting a shape after reordering axes raises IndexError

**Environment and Preconditions:**

A 50x40x30 ones image and a four-vertex polygon Shapes layer were created in a visible 2D Viewer.

**Steps to Reproduce:**

1. Open a 50x40x30 ones image in a 2D Viewer.
2. Change Viewer axis order to (1,0,2), add the polygon, and call Shapes.to_labels().
3. Repeat with default order (0,1,2) as the control.

**Expected Behavior:**

Shapes.to_labels() should return a correctly aligned labels array after changing the displayed axis order.

**Basis for Expected Behavior:**

The same polygon converts to a nonempty labels array in the default axis order; reordering displayed axes should preserve the conversion.

**Actual Behavior:**

Default order (0,1,2) converted to a 9x17x17 labels array with sum 81. After changing order, conversion raised IndexError: index 1 is out of bounds for axis 1 with size 1.

**Affected Workflow and User Impact:**

A shape drawn after reordering visible axes cannot be converted to labels in the tested workflow.

**Reproducibility:**
  Consistently reproducible

### BUG-006: Fractional transforms make visible slice shapes unpickable

**Environment and Preconditions:**

A visible Viewer held an 84x32x32 zero image and a Shapes layer, both scaled (2.000000185149993,1,1). A separate real-GUI rectangle fixture used scale (0.01,0.01,0.01), swapped displayed axes, and translation 5.0 or 5.1 on the third axis.

**Steps to Reproduce:**

1. Create an 84x32x32 zero image and Shapes layer, both with scale (2.000000185149993,1,1), in a visible Viewer.
2. For each slice 40, 41 and 42, set the step and create a square from (z,5,5) to (z,15,15).
3. Invoke the Shapes component picking method at (z,10,10) and compare the returned shape index.
4. In the separate rectangle fixture, click the same visible top edge at canvas (295,60) with third-axis translation 5.0, then 5.1.

**Expected Behavior:**

Visible editable shapes remain selectable at both fractional-scale and fractional-translation slices.

**Basis for Expected Behavior:**

The square is visibly drawn and the same picking method returns shape index 0 at adjacent slices. A visible editable shape should remain pickable on the middle slice. The integer-translation rectangle control selects at the identical visible canvas edge.

**Actual Behavior:**

All three squares were drawn. Slice 40 returned hit (0,None), slice 41 had slice_key 40.99999999999999 and returned (None,None), and slice 42 returned (0,None). In the real-GUI rectangle control and target, the visible edge occupied the same x263..328, y58..123 canvas bounds. A click at (295,60) selected shape [0] at translation 5.0 but selected nothing at translation 5.1.

**Affected Workflow and User Impact:**

Visible Shapes items can be unselectable for editing under fractional scale or translation.

**Reproducibility:**
  Consistently reproducible

### BUG-007: Single info notification timer does not resume after actual focus return

**Environment and Preconditions:**

Pinned napari 0.7.1.dev1+g26e0edadd in the existing Xorg Qt environment; an empty visible Viewer and a second empty local QWidget in the same QApplication. Notification DISMISS_AFTER=4000 ms and FADE_OUT_RATE=120 ms. The click positions are away from the notification.

**Steps to Reproduce:**

1. Open the empty Viewer, click its main window at local (75,150), and use napari.utils.notifications.show_info to show a single control notification. Process Qt events while checking the actual notification registry until it dismisses.
2. Click the Viewer again, show a fresh single info target, then show and click the second empty QWidget at local (180,120). Record delivered focus events, activeWindow/focusWidget, registry membership and timer state; wait 5.120 seconds while away.
3. Click the Viewer at local (75,150), verify WindowActivate and FocusIn plus actual Viewer active/focused state, and process events for another 5.120-second timeout/fade/margin window. Inspect the same target and its timer.

**Expected Behavior:**

A single temporary notification should resume or restart its timeout on return to the Viewer and complete its automatic dismissal, as the continuously focused control does.

**Basis for Expected Behavior:**

The fixed NapariQtNotification class documents automatic disappearance after DISMISS_AFTER unless hovered or clicked; the constants are 4000 ms and 120 ms fade. The fixed focus handler explicitly contains notification timer start/stop handling. The same public show_info control actually dismisses in this invocation. Source establishes the contract and separate event boundaries, without substituting for runtime focus proof.

**Actual Behavior:**

The continuously focused control was registered with timer active at elapsed t=1.900 and dismissed at t=5.741. The fresh target was registered with timer active at t=6.442. While away, the other QWidget was active/focused and the target timer was inactive. The Viewer received WindowActivate at t=12.267 and FocusIn/focusChanged at t=12.268; actual returned state at t=12.527 confirmed Viewer active/focused. At t=17.653 it was still active/focused, but the same target remained registered with timer inactive and target_dismissed_at=null. The residual interval after FocusIn was 5.385 seconds, beyond the 5.120-second timeout/fade/margin window.

**Affected Workflow and User Impact:**

After a normal focus transition, the temporary GUI notification does not complete its automatic dismissal lifecycle within the observed interval. The notification remains registered with an inactive timer.

**Reproducibility:**
  Consistently reproducible

### BUG-008: Command palette image-writer entry raises a missing-arguments TypeError

**Environment and Preconditions:**

A visible Viewer contained a 10x10 uint8 image. The real Qt command palette listed napari.write_image as "napari built-in image writer".

**Steps to Reproduce:**

1. Add a 10x10 uint8 image to a visible Viewer and open the Qt command palette.
2. Filter for "napari built-in image writer" and execute the listed napari.write_image entry.
3. Save the same selected layer through the normal layer-save path as a control.

**Expected Behavior:**

The writer should be hidden from palette or invoked with required file/data context.

**Basis for Expected Behavior:**

A command offered in the palette should either collect the required save path/data context or be unavailable there; the normal save path demonstrates valid image export.

**Actual Behavior:**

Palette execution raised TypeError: After injecting dependencies for NO arguments, napari_write_image() missing 3 required positional arguments: path, data, and meta. Normal layer save created writer-control.tif.

**Affected Workflow and User Impact:**

The listed palette action cannot export the image and instead interrupts the workflow with a traceback.

**Reproducibility:**
  Consistently reproducible

### BUG-009: Covered warning remains after the top stacked notification times out

**Environment and Preconditions:**

A visible napari Qt window showed 4000 ms warning notifications.

**Steps to Reproduce:**

1. Show a single timed warning and confirm it closes after about 5.5 seconds.
2. Show warnings "first" and "second" in sequence in the same visible napari Qt window.
3. Wait 5.5 seconds for the top warning, then another 5.5 seconds and inspect the first warning.

**Expected Behavior:**

Both temporary warnings eventually close after their timeout.

**Basis for Expected Behavior:**

Each temporary warning has a 4000 ms dismissal timer. When the top warning closes, the covered warning should resume its timeout and eventually clear.

**Actual Behavior:**

The single warning closed. In the stacked case the second warning closed by 5.5 seconds, but the first remained after 11 seconds total.

**Affected Workflow and User Impact:**

The covered warning remained over the Viewer through the observed 11-second stacked-warning check, while a single warning cleared within 5.5 seconds.

**Reproducibility:**
  Consistently reproducible

### BUG-010: Empty class-colored Points layer raises KeyError during creation

**Environment and Preconditions:**

Visible Viewer with an empty 2D Points input and an empty class property; face_color refers to that property.

**Steps to Reproduce:**

1. Open a visible Viewer and prepare an empty (0,2) NumPy points array and an empty string-valued class property.
2. Call viewer.add_points(data, properties={'class': values}, face_color='class').
3. As a control, repeat with one point and one class value.

**Expected Behavior:**

An empty classified Points layer is created so points can be added later.

**Basis for Expected Behavior:**

An empty Points layer is a supported starting state for later annotation; the original #930 workflow creates its class property before points exist.

**Actual Behavior:**

The one-point control was created; the empty target raised KeyError: np.float64(nan) from categorical color mapping during add_points.

**Affected Workflow and User Impact:**

An annotation workflow cannot initialize an empty class-colored Points layer before the first annotation.

**Reproducibility:**
  Consistently reproducible

### BUG-011: Affine identity transform fails on integer coordinates

**Environment and Preconditions:**

Installed napari.utils.transforms.Affine; 2x2 integer identity linear matrix.

**Steps to Reproduce:**

1. Create Affine(linear_matrix=np.eye(2, dtype=int)).
2. Call the transform on np.array([1.0,2.0]) as control.
3. Call the same transform on np.array([1,2], dtype=int).

**Expected Behavior:**

The identity transform returns coordinates [1,2] for either numeric input dtype.

**Basis for Expected Behavior:**

An identity affine mapping preserves coordinates regardless of the integer or float representation of its input.

**Actual Behavior:**

Float coordinates returned [1,2]; integer coordinates raised NumPy UFuncOutputCastingError: Cannot cast ufunc 'add' output from dtype('float64') to dtype('int64').

**Affected Workflow and User Impact:**

Image/shape code supplying integer pixel coordinates to this transform cannot obtain their transformed positions.

**Reproducibility:**
  Consistently reproducible

### BUG-012: Replaced transform still triggers TransformChain change events

**Environment and Preconditions:**

TransformChain with one Affine(scale=[2,2]); old Affine kept as a separate Python reference.

**Steps to Reproduce:**

1. Create old = Affine(scale=[2,2]) and chain = TransformChain([old]).
2. Replace chain[0] with Affine(scale=[3,3]); attach a counter to chain.changed.
3. Set old.scale = [4,4] and inspect the counter and active scale.
4. Repeat with del chain[0] instead of replacement as control.

**Expected Behavior:**

After replacement, the removed transform has no connection to the live chain and emits no chain.changed event.

**Basis for Expected Behavior:**

A chain change event should represent changes to a transform currently in the chain; deletion already disconnects removed items.

**Actual Behavior:**

Deletion left zero old listeners and emitted no chain event. Replacement left one old listener; changing the removed Affine emitted one chain.changed event although the current chain scale stayed [3,3].

**Affected Workflow and User Impact:**

Consumers of chain.changed receive an update for a transform no longer in the chain, causing needless or misleading redraw/update work.

**Reproducibility:**
  Consistently reproducible

### BUG-013: Painting a shorter Labels layer on a longer image slice raises IndexError

**Environment and Preconditions:**

Visible Viewer with a 60x32x32 Image and a 16x32x32 Labels layer; shared axis-0 slider can reach slice 29.

**Steps to Reproduce:**

1. Add a 60x32x32 Image and a 16x32x32 Labels layer to a visible Viewer.
2. Set axis-0 slice to 10 and call labels.paint((10,12,12),1); verify pixels change.
3. Set axis-0 slice to 29 and call labels.paint((29,12,12),1).

**Expected Behavior:**

Painting beyond the Labels layer extent leaves it unchanged without an uncaught IndexError.

**Basis for Expected Behavior:**

The Labels data has only slices 0–15. A Viewer position supplied by another layer must not cause an uncaught internal bounds error in the paint workflow.

**Actual Behavior:**

The slice-10 control painted 97 pixels. The slice-29 target raised IndexError: Coordinate 29 for non-painted dimension 0 is out of bounds for axis with size 16.

**Affected Workflow and User Impact:**

A longer image can leave the Viewer on a slice outside a shorter segmentation, where painting or erasing interrupts annotation.

**Reproducibility:**
  Consistently reproducible

### BUG-014: New Vectors revert to an obsolete edge color after data growth

**Environment and Preconditions:**

One 2D vector in a visible Viewer; edge color later set to red before data grows to three vectors.

**Steps to Reproduce:**

1. Create one vector with edge_color="yellow" in a visible Viewer.
2. Set layer.edge_color = "red" and verify its existing edge is red.
3. Replace layer.data with three copies of the vector and inspect the three edge colors.
4. Repeat with initial red as control.

**Expected Behavior:**

After setting red, all three vectors remain red when data grows.

**Basis for Expected Behavior:**

The public edge_color setter chooses the displayed vector color. Newly added vectors should use that current selection; the uniform-red control confirms the growth operation itself works.

**Actual Behavior:**

The control stayed all red. The target had one red vector and two yellow vectors after growth, despite the red edge_color setter having been applied.

**Affected Workflow and User Impact:**

Resampled or streaming vector overlays silently render newly added vectors in the old color, misrepresenting the user-selected color.

**Reproducibility:**
  Consistently reproducible

### BUG-015: A list of None colormaps blacks out nonzero image channels

**Environment and Preconditions:**

Visible Viewer with two 16x16 float channels containing 1.0 and 0.5.

**Steps to Reproduce:**

1. Create two 16x16 float channels containing 1.0 and 0.5.
2. Add them with channel_axis=0 and colormap=[None,None].
3. Repeat without the colormap argument and inspect both channel thumbnails.

**Expected Behavior:**

Both nonzero channels receive visible default colors.

**Basis for Expected Behavior:**

None ordinarily requests default colormap selection; the same data is visible when the colormap parameter is omitted.

**Actual Behavior:**

Default colormap produced magenta/green thumbnails with maxima 255/128. The [None,None] route created two unnamed colormaps and both thumbnail RGB maxima were 0.

**Affected Workflow and User Impact:**

A two-channel image appears black even though both channels contain nonzero signal.

**Reproducibility:**
  Consistently reproducible

### BUG-016: Initially empty Vectors layer retains a transparent current-color swatch after data arrives

**Environment and Preconditions:**

Visible Viewer with an initially empty Vectors layer requested in yellow.

**Steps to Reproduce:**

1. Add an empty(0,2,2) Vectors layer with edge_color="yellow".
2. Assign three2D vectors and a phase feature as in the recorded fixture.
3. Inspect the current-color swatch and public layer.edge_color array.
4. Compare with the recorded control that starts with one yellow vector and receives the same data assignment.

**Expected Behavior:**

The current-color swatch shows yellow, consistent with the public yellow edge_color array and the initially populated control.

**Basis for Expected Behavior:**

The current-color control represents the layer color. Both variants expose yellow public edge_color arrays, and the initially populated control displays a yellow swatch; only the initially empty layer retains its transparent swatch.

**Actual Behavior:**

Both public edge_color arrays are yellow[1,1,0,1]. The initially populated control swatch remains yellow[1,1,0,1], while the initially empty target remains transparent[0,0,0,0] after data arrives.

**Affected Workflow and User Impact:**

The initially empty Vectors layer shows a misleading transparent current-color swatch despite its public yellow edge_color value.

**Reproducibility:**
  Consistently reproducible

### BUG-017: Built-in TIFF writer raises TypeError on a multiscale Image

**Environment and Preconditions:**

Visible Viewer with a two-level Image pyramid of 10x10 and 5x5 uint8 arrays.

**Steps to Reproduce:**

1. Add an Image pyramid [ones((10,10),uint8), ones((5,5),uint8)] with multiscale=True.
2. Call layer.save("multi.tif").
3. Compare a single-level 10x10 Image saved to single.tif.

**Expected Behavior:**

The save operation writes a TIFF or reports multiscale as unsupported without an internal TypeError.

**Basis for Expected Behavior:**

The layer save command accepts TIFF output; the issue permits a clear unsupported-format message, while a low-level __array__ exception does not complete or explain the export.

**Actual Behavior:**

Single-level TIFF was written (268 bytes). The multiscale save raised TypeError: MultiScaleData.__array__() takes 1 positional argument but 2 were given inside tifffile.

**Affected Workflow and User Impact:**

A user cannot export the multiscale Image using the built-in TIFF writer.

**Reproducibility:**
  Consistently reproducible

### BUG-018: Keybinding-only app-model Action does not run

**Environment and Preconditions:**

Visible Viewer and two app-model Actions bound to Y, registered separately with and without a menu entry.

**Steps to Reproduce:**

1. Register an app-model Action with callback, Y keybinding and a Layers Visualize menu entry.
2. Focus the visible Viewer and press Y; observe callback invocation.
3. Dispose it, register the same Action without menus, focus the Viewer and press Y.

**Expected Behavior:**

A keybinding-only registered Action invokes its callback.

**Basis for Expected Behavior:**

The Action API accepts keybindings independently of menus; a keybinding is a standalone trigger.

**Actual Behavior:**

The menu-registered Action callback fired; the otherwise equivalent Action without menus had no callback invocation.

**Affected Workflow and User Impact:**

Plugin shortcuts that are intentionally absent from menus do nothing in the Viewer.

**Reproducibility:**
  Consistently reproducible

### BUG-019: Vectors color update raises during 3D-to-2D transition

**Environment and Preconditions:**

Visible Viewer with a 24-vector 3D Vectors layer; a display-mode callback resamples it to 48 vectors and colors it red in 2D.

**Steps to Reproduce:**

1. Add 24 3D vectors and connect a callback to Viewer ndisplay changes.
2. In 3D hide the Vectors layer; when returning to 2D set its data to 48 vectors, edge_color to red and visible to true.
3. Switch ndisplay from 2 to 3 to 2; compare invoking the callback directly while already in 2D.

**Expected Behavior:**

The callback updates the visible Vectors layer to 48 red vectors without an exception.

**Basis for Expected Behavior:**

A public color setter should update the renderer after a display-mode transition; the same resampling and color change succeeds without the mode round trip.

**Actual Behavior:**

The direct 2D callback produced 48 red vectors. On the 3D-to-2D transition, layer.edge_color="red" raised ValueError: incorrect number of colors 48, expected 96 from VisPy MeshData.

**Affected Workflow and User Impact:**

A viewport-responsive vector overlay can fail when changing 2D/3D mode instead of updating its color.

**Reproducibility:**
  Consistently reproducible

### BUG-020: Deleting an Image with its histogram popup open aborts the Viewer

**Environment and Preconditions:**

Visible Viewer with two 16x16 Images; the first Image is selected, its contrast-limits popup is open, and histogram is enabled in the popup.

**Steps to Reproduce:**

1. Add two 16x16 Images and select the first Image.
2. Open its real contrast-limits popup through the Qt control method and enable the histogram checkbox.
3. Remove the selected first Image through Viewer.layers.remove; compare the same method with the popup closed.

**Expected Behavior:**

The first Image is removed and the remaining Image stays usable without a Qt exception or process abort.

**Basis for Expected Behavior:**

Layer removal should leave the other Image and Qt layer list usable; the no-popup control completed that same removal.

**Actual Behavior:**

Normal deletion left the second layer. With the popup shown, deletion reached Qt layer-delegate paint, raised AttributeError: 'NoneType' object has no attribute 'height', and aborted the process (exit 134).

**Affected Workflow and User Impact:**

Deleting an Image while inspecting its histogram can terminate the Viewer and interrupt the session.

**Reproducibility:**
  Consistently reproducible

### BUG-021: Rolling 3D axes visibly separates a Surface from its source Image

**Environment and Preconditions:**

A visible 3D Viewer held an asymmetric 32-cubed binary Image and a marching-cubes Surface generated from that same mask.

**Steps to Reproduce:**

1. Display the matching Image and Surface in 3D and compare their projected positions.
2. Roll displayed axes from (0,1,2) to (2,0,1) and compare the two layers.
3. Restore (0,1,2) as the control and compare alignment again.

**Expected Behavior:**

The Surface remains aligned with the structure in its source Image across axis rolls.

**Basis for Expected Behavior:**

Both layers represent the same mask, coincide before the roll, and coincide again after restoring the original axis order.

**Actual Behavior:**

Before the roll, isolated Image/Surface projected centroids were (245.0,494.49) and (245.0,494.5). After rolling, the Image moved to (148.96,312.99) while the Surface stayed near (238.0,509.5). Restoring the order brought the centroids back to (238.46,509.01) and (238.45,509.0).

**Affected Workflow and User Impact:**

A derived 3D surface no longer overlays its source volume after changing displayed axes, misleading spatial interpretation.

**Reproducibility:**
  Consistently reproducible

### BUG-022: Dimension slider leaves the cursor status on the previous slice

**Environment and Preconditions:**

A visible 4D Image Viewer had a populated cursor status readout. The pointer stayed at the same canvas location.

**Steps to Reproduce:**

1. Hover over a known pixel to populate the status bar.
2. Move a non-displayed dimension slider so the current step changes from (2,2,3,3) to (2,3,3,3), without moving the pointer.
3. Move the pointer by one pixel as a refresh control and compare the status text.

**Expected Behavior:**

The displayed slice coordinates and value in the status bar follow the selected image slice.

**Basis for Expected Behavior:**

The slider changes the displayed 4D slice while the status bar still presents coordinates and a value as current cursor data; a one-pixel pointer move refreshes the same field.

**Actual Behavior:**

After the slider move, the status remained '[2, 2, 0, 0]: 768' while the Viewer steps were (2,3,3,3). A one-pixel pointer move changed it to '[2, 3, 0, 0]: 832'.

**Affected Workflow and User Impact:**

A user reading the cursor status immediately after slice navigation sees the previous slice's coordinate and value.

**Reproducibility:**
  Consistently reproducible

### BUG-023: Long axis labels are clipped when the Viewer first appears

**Environment and Preconditions:**

A visible Viewer added an Image with the long axis label 'longitudinal sample position'.

**Steps to Reproduce:**

1. Create a Viewer and add an Image with the long axis label.
2. Process Qt events and inspect the label widget before resizing the window.
3. Resize the window, then compare with a short 'z' label on initial display.

**Expected Behavior:**

An axis label supplied to the Viewer remains readable when the Image first appears.

**Basis for Expected Behavior:**

The same label fits after an ordinary resize, and a short-label control fits initially; the supplied text should be laid out at startup.

**Actual Behavior:**

The initial visible label widget was 36 px wide for text measuring 169 px. After a window resize it became 192 px wide and the text fit. The short 'z' control measured 6 px in a 36 px widget at startup.

**Affected Workflow and User Impact:**

Long dimension names are unreadable until the user resizes the Viewer window.

**Reproducibility:**
  Consistently reproducible

### BUG-024: Shapes.remove_selected raises IndexError after an in-progress path has been initiated

- Environment and Preconditions:
  napari 0.7.1.dev1+g26e0edadd at commit 26e0edadd41d2b4ae6eaebcb041a58ab964ae39c in the pinned Ubuntu/Xorg GUI environment. The recorded component test created real Viewer and Shapes objects. The target entered add_path mode and initialized the drawing state through napari.layers.shapes._shapes_mouse_bindings.initiate_polygon_draw.

- Steps to Reproduce:

  1. In the fixed-build Viewer, create an empty layer with lay = viewer.add_shapes(), then set lay.mode = "add_path".
  2. For the target, call initiate_polygon_draw(lay, np.array([1.,1.])) using the installed internal callback to begin the path.
  3. Call the public lay.remove_selected() method and record the result.
  4. In a separate control Viewer, create the same empty Shapes layer in add_path mode, add the completed path np.array([[1.,1.],[2.,2.]]) with shape_type="path", select index 0, and call lay.remove_selected().

- Expected Behavior:
  Removing selected data through the public layer method should handle the in-progress drawing state without an uncaught internal indexing error; it may remove/cancel the current item or decline the operation cleanly.

- Basis for Expected Behavior:
  The completed-path control exercises the same public removal method successfully. The target reaches installed removal and drawing-finalization code, whose IndexError is an observable API robustness failure. This expectation does not claim that the guarded GUI Delete action permits the same sequence.

- Actual Behavior:
  The completed-path control returned shape_count=0 and is_creating=false. The target raised IndexError: list index out of range inside Shapes._finish_drawing at self._data_view.shapes[index].data, reached through remove_selected -> remove -> _finish_drawing. The saved result spans 2026-11-19T04:48:46Z to 04:48:55Z.

- Affected Workflow and User Impact:
  A script or extension invoking the public removal method during the tested in-progress state receives an uncaught exception instead of a clean cancellation/removal result.

- Reproducibility:
  Consistently reproducible
