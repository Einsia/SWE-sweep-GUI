# Bug QA Report

## Basic Information

- Software Under Test: 3D Slicer
- Software Version: 5.13.0-2026-11-04; pinned source commit feb57a512b51d7eec11a1edb46e00897528e7aa9
- Shared Test Environment: Ubuntu 22.04.3 LTS, x86_64, Xorg/Xvfb, Qt 5.15.3, VTK 9.6.2, Python 3.12.10. The SlicerRT import variant used the official same-revision 35460 Linux package and matching extension.

## Qualified Bug List

- Unicode fixture notation: The `\u` escapes below denote literal Unicode characters. Generate the exact label with `python3 -c 'print("abc \u753b\u50cf \u56fe\u50cf def", end="")'` and paste its output into the label field.

### BUG-001: Logical Operators Copy leaves the target empty with Bypass Masking enabled

- Environment and Preconditions:
  In Segment Editor, a 4x4x4 source volume has intensity 0, the modifier segment contains all 64 voxels, and the editable intensity range is 50-100. The observed route invokes the real Logical Operators GUI effect through its component API.

- Steps to Reproduce:
  1. Select an empty target segment and the 64-voxel modifier segment in Logical Operators.
  2. Choose Copy, enable the intensity mask with range 50-100, set BypassMasking=1, and invoke the effect onApply.

- Expected Behavior:
  Bypass Masking copies all 64 modifier voxels into the selected segment despite the editable intensity range.

- Basis for Expected Behavior:
  The Logical Operators effect exposes a “Bypass Masking” option. Copy fills the target when the editable intensity mask is off; enabling bypass requests the same operation despite the enabled range.

- Actual Behavior:
  The selected target remained at 0 voxels although BypassMasking read back as 1. With the mask disabled, the same Copy route filled all 64 voxels.

- Affected Workflow and User Impact:
  Copying a segment while bypassing masking can leave the selected segment empty when source intensities fall outside the editable range.

- Reproducibility:
  Consistently reproducible

- Reproduction method: application component testing
- Additional Observation:
  A received only 32 voxels despite BypassMasking=1.

  Reproduction script: use separate fresh Slicer processes for the commands in the stated order. Run on the task desktop with its normal DISPLAY and XAUTHORITY. Use Xvfb with software OpenGL; avoid an offscreen Qt backend for this GUI route. Create the script with:
  ```sh
  mkdir -p /tmp/slicer-qa/tmp
  cat > /tmp/slicer-qa/logical_add_bypass_0591.py <<'SLICER_QA_PY'
  import json
  import time
  import traceback
  from pathlib import Path

  import numpy as np
  import slicer

  out = Path('/tmp/slicer-qa') / "tmp" / "logical-add-bypass-0591.json"
  result = {"started_at_epoch": time.time()}
  try:
      slicer.mrmlScene.Clear(0)
      slicer.util.selectModule("SegmentEditor")
      values = np.zeros((4, 4, 4), dtype=np.int16)
      values[:, :, 2:] = 1000
      volume = slicer.mrmlScene.AddNewNodeByClass("vtkMRMLScalarVolumeNode", "two-half source")
      slicer.util.updateVolumeFromArray(volume, values)
      volume.CreateDefaultDisplayNodes()
      segmentation = slicer.mrmlScene.AddNewNodeByClass("vtkMRMLSegmentationNode", "A and B")
      segmentation.CreateDefaultDisplayNodes()
      selected = segmentation.GetSegmentation().AddEmptySegment("A", "A")
      modifier = segmentation.GetSegmentation().AddEmptySegment("B", "B")
      slicer.util.updateSegmentBinaryLabelmapFromArray(np.ones_like(values, dtype=np.uint8), segmentation, modifier, volume)
      editor = slicer.modules.segmenteditor.widgetRepresentation().self().editor
      editor.setSegmentationNode(segmentation)
      editor.setSourceVolumeNode(volume)
      editor.setCurrentSegmentID(selected)
      parameter = editor.mrmlSegmentEditorNode()
      parameter.SetSourceVolumeIntensityMask(True)
      parameter.SetSourceVolumeIntensityMaskRange(0, 500)
      editor.setActiveEffectByName("Logical operators")
      effect = editor.activeEffect()
      effect.setParameter("Operation", "UNION")
      effect.setParameter("ModifierSegmentID", modifier)
      effect.setParameter("BypassMasking", 1)
      effect.self().onApply()
      result["target"] = {
          "operation": effect.parameter("Operation"),
          "bypass": effect.parameter("BypassMasking"),
          "mask_range": [0, 500],
          "modifier_voxels": 64,
          "selected_voxels": int(np.count_nonzero(slicer.util.arrayFromSegmentBinaryLabelmap(segmentation, selected, volume))),
      }
      slicer.util.updateSegmentBinaryLabelmapFromArray(np.zeros_like(values, dtype=np.uint8), segmentation, selected, volume)
      parameter.SetSourceVolumeIntensityMask(False)
      effect.self().onApply()
      result["unmasked_control_voxels"] = int(np.count_nonzero(slicer.util.arrayFromSegmentBinaryLabelmap(segmentation, selected, volume)))
      result["status"] = "completed"
  except Exception as exc:
      result.update(status="test_error", error=repr(exc), traceback=traceback.format_exc())
  result["finished_at_epoch"] = time.time()
  out.write_text(json.dumps(result, indent=2) + "\n")
  slicer.util.exit(0)
  SLICER_QA_PY
  ```

  Run the following commands, each starting a fresh application process:
  ```sh
  /opt/swe-gui/bin/slicer --python-script /tmp/slicer-qa/logical_add_bypass_0591.py
  ```
  The script writes its inputs and results below /tmp/slicer-qa.

### BUG-002: Restore View menu stays empty after a Scene View is stored

- Environment and Preconditions:
  Slicer Scene Views module, with a Scene View node named QA stored scene 0050 containing 15 stored scene nodes. The actual toolbar QMenu was inspected through the running GUI component.

- Steps to Reproduce:
  1. Open the Restore View toolbar menu before saving a Scene View and inspect its actions.
  2. Store the current scene in a Scene View node, then open the same toolbar menu and inspect its actions.

- Expected Behavior:
  The stored Scene View is selectable in the Restore View menu.

- Basis for Expected Behavior:
  The Restore View toolbar tooltip says “Restore or delete saved scene views.” A saved Scene View node with 15 stored nodes exists, so its entry should replace the “No scene views” placeholder.

- Actual Behavior:
  Before and after saving, the menu contained only the No scene views placeholder. The scene held one Scene View with 15 stored nodes.

- Affected Workflow and User Impact:
  The stored view cannot be selected through the Restore View menu in this component route.

- Reproducibility:
  Consistently reproducible

- Reproduction method: application component testing
### BUG-003: Updating a segment labelmap turns off Show 3D and removes its surface

- Environment and Preconditions:
  In Segment Editor on the pinned build, create an 8x8x8 reference volume and one 64-voxel segment. Enable Show 3D so its visible button is checked and a closed-surface representation exists. The observed route uses the real Segment Editor widget and slicer.util update API.

- Steps to Reproduce:
  1. Prepare a second 64-voxel NumPy labelmap shifted one voxel from the first.
  2. Call slicer.util.updateSegmentBinaryLabelmapFromArray(secondArray, segmentationNode, segmentID, referenceVolume), process GUI events, and inspect the visible Show 3D button and closed-surface representation.

- Expected Behavior:
  Updating the segment preserves the active Show 3D state and keeps its 3D surface visible.

- Basis for Expected Behavior:
  The Segment Editor button was explicitly checked before the update, and the update API changes the labelmap data. The source issue identifies a loss of the already-enabled surface after this call as the failure.

- Actual Behavior:
  The visible Show3DButton changed from checked to unchecked and the closed-surface representation disappeared. The segment still contained 64 voxels and display-node Visibility3D remained true.

- Affected Workflow and User Impact:
  A scripted segment update removes the displayed 3D surface until Show 3D is enabled again, even though the segment data remains present.

- Reproducibility:
  Consistently reproducible

- Reproduction method: application component testing
### BUG-004: Adding a hidden Markups node clears the visible current selection

- Environment and Preconditions:
  In the pinned Slicer Markups module, a visible Fiducial with one control point is selected in activeMarkupTreeView. A Markups Line is created with HideFromEditors=True before it is added to the scene. The observed route inspects the real GUI component and Markups logic.

- Steps to Reproduce:
  1. Select the visible Fiducial node in the Markups tree and confirm it is the current node and active list.
  2. Create vtkMRMLMarkupsLineNode, set HideFromEditors(True), add it to mrmlScene, process GUI events, and inspect the tree current node and active-list ID.

- Expected Behavior:
  The hidden Line does not clear or replace the current visible Fiducial selection.

- Basis for Expected Behavior:
  The newly added node is explicitly hidden from editors. The source issue explains that selecting an invisible node unexpectedly removes the existing Markups tree selection; an unrelated scene node leaves the selection intact in the same run.

- Actual Behavior:
  Before insertion the tree current node and active list were the visible Fiducial. After insertion the tree current node was null and the active list was the hidden Line. A scalar volume insertion left the visible selection intact; a visible Line insertion intentionally selected the new Line.

- Affected Workflow and User Impact:
  A workflow that adds a hidden Markups node can unexpectedly clear the user’s current Markups selection and redirect active placement to an invisible node.

- Reproducibility:
  Consistently reproducible

- Reproduction method: application component testing
### BUG-005: Reordering segments blanks visibility and color cells in Segment Editor

- Environment and Preconditions:
  In the pinned Slicer Segment Editor, create a synthetic reference volume and a segmentation with three visible segments. All three rows initially have working visibility and color cells. The observed route uses the real Segment Editor table and segmentation order API.

- Steps to Reproduce:
  1. Click the first row visibility cell and confirm it turns that segment off; restore visibility.
  2. Move the first segment to the end with segmentation.SetSegmentIndex(firstID, 2), switch to Data and back to Segment Editor, and inspect the table.
  3. Click the visibility cell location of the new first row and read that segment’s display-node visibility.

- Expected Behavior:
  The reordered table retains visible and functional visibility and color cells for every segment.

- Basis for Expected Behavior:
  The Segment Editor table provides visibility and color controls for each segment. Reordering changes row order, not segment editability; the same first-row visibility control works before reordering. The issue describes the post-reorder blank cells as abnormal.

- Actual Behavior:
  The first two rows lost their visibility and color icons after the order changed from First/Second/Third to Second/Third/First. A control click before reordering changed First visibility from true to false; the corresponding click after reordering left Second visibility true.

- Affected Workflow and User Impact:
  After moving a segment, users can no longer toggle visibility or inspect color through the affected rows of the Segment Editor table.

- Reproducibility:
  Consistently reproducible

- Reproduction method: application component testing
- Additional Observation:
  After the Data-tree drag, its visible order changed to Second/Third/First. The immediate GetNthSegmentID readback still had First/Second/Third, but the later final_order became Second/Third/First; persistent internal-order disagreement is not claimed. After returning to Segment Editor and processing its delayed refresh, the first two rows lacked visibility/color icons, and clicking the first visibility cell left Second visible. A separate table move-down observation changed seg0/seg1/seg2 to seg1/seg2/seg0 while the first two rows lost these cells.

  Reproduction script: use separate fresh Slicer processes for the commands in the stated order. Run on the task desktop with its normal DISPLAY and XAUTHORITY. Use Xvfb with software OpenGL; avoid an offscreen Qt backend for this GUI route. Create the script with:
  ```sh
  mkdir -p /tmp/slicer-qa/tmp
  cat > /tmp/slicer-qa/data-reorder-0587.py <<'SLICER_QA_PY'
  import ctypes
  import json
  import time
  import traceback
  from pathlib import Path

  import numpy as np
  import qt
  import slicer

  root = Path('/tmp/slicer-qa')
  out = root / 'tmp' / 'data-reorder-0587'
  out.mkdir(parents=True, exist_ok=True)
  record = {
      'target_commit': 'feb57a512b51d7eec11a1edb46e00897528e7aa9',
      'started_at_epoch': time.time(),
  }


  def rows(model, parent=qt.QModelIndex()):
      found = []
      for row in range(model.rowCount(parent)):
          index = model.index(row, 0, parent)
          found.append((str(model.data(index, qt.Qt.DisplayRole)), index))
          found.extend(rows(model, index))
      return found


  def xdrag(start, end):
      x11 = ctypes.CDLL('libX11.so.6')
      xtst = ctypes.CDLL('libXtst.so.6')
      x11.XOpenDisplay.restype = ctypes.c_void_p
      display = x11.XOpenDisplay(None)
      if not display:
          raise RuntimeError('XOpenDisplay failed')
      xtst.XTestFakeMotionEvent.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_int, ctypes.c_int, ctypes.c_ulong]
      xtst.XTestFakeButtonEvent.argtypes = [ctypes.c_void_p, ctypes.c_uint, ctypes.c_int, ctypes.c_ulong]
      x11.XFlush.argtypes = [ctypes.c_void_p]
      def motion(x, y):
          xtst.XTestFakeMotionEvent(display, -1, int(x), int(y), 0)
          x11.XFlush(display)
      loop = qt.QEventLoop()
      state = {'step': -2}
      timer = qt.QTimer()

      def advance():
          step = state['step']
          if step == -2:
              motion(start.x(), start.y())
          elif step == -1:
              xtst.XTestFakeButtonEvent(display, 1, 1, 0)
              x11.XFlush(display)
          elif step < 12:
              motion(start.x() + (end.x() - start.x()) * step / 11,
                     start.y() + (end.y() - start.y()) * step / 11)
          else:
              xtst.XTestFakeButtonEvent(display, 1, 0, 0)
              x11.XFlush(display)
              timer.stop()
              loop.quit()
          state['step'] += 1

      timer.connect('timeout()', advance)
      timer.start(40)
      loop.exec()
      slicer.app.processEvents()


  def xclick(point):
      x11 = ctypes.CDLL('libX11.so.6')
      xtst = ctypes.CDLL('libXtst.so.6')
      x11.XOpenDisplay.restype = ctypes.c_void_p
      display = x11.XOpenDisplay(None)
      if not display:
          raise RuntimeError('XOpenDisplay failed')
      xtst.XTestFakeMotionEvent.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_int, ctypes.c_int, ctypes.c_ulong]
      xtst.XTestFakeButtonEvent.argtypes = [ctypes.c_void_p, ctypes.c_uint, ctypes.c_int, ctypes.c_ulong]
      x11.XFlush.argtypes = [ctypes.c_void_p]
      xtst.XTestFakeMotionEvent(display, -1, int(point.x()), int(point.y()), 0)
      xtst.XTestFakeButtonEvent(display, 1, 1, 0)
      xtst.XTestFakeButtonEvent(display, 1, 0, 0)
      x11.XFlush(display)
      slicer.app.processEvents()


  def segment_table(widget):
      tables = [item for item in widget.findChildren(qt.QTableView)
                if str(item.objectName) == 'SegmentsTable' and bool(item.visible)]
      if not tables:
          raise RuntimeError('Segment Editor segments table unavailable')
      return tables[0]


  def table_rows(table):
      model = table.model()
      return [
          [{'display': str(model.data(model.index(row, col), qt.Qt.DisplayRole)),
            'decoration_type': str(type(model.data(model.index(row, col), qt.Qt.DecorationRole))),
            'check': str(model.data(model.index(row, col), qt.Qt.CheckStateRole))}
           for col in range(model.columnCount())]
          for row in range(model.rowCount())]


  def click_first_visibility(table):
      rect = table.visualRect(table.model().index(0, 0))
      if rect.height() <= 0:
          raise RuntimeError('Segment Editor visibility cell unavailable')
      xclick(table.viewport().mapToGlobal(rect.center()))


  try:
      slicer.util.mainWindow().resize(1400, 900)
      slicer.app.processEvents()
      slicer.mrmlScene.Clear(0)
      volume = slicer.mrmlScene.AddNewNodeByClass('vtkMRMLScalarVolumeNode', 'reference')
      slicer.util.updateVolumeFromArray(volume, np.zeros((8, 8, 8), dtype=np.uint8))
      segmentation = slicer.mrmlScene.AddNewNodeByClass('vtkMRMLSegmentationNode', 'three segments')
      segmentation.CreateDefaultDisplayNodes()
      segmentation.SetReferenceImageGeometryParameterFromVolumeNode(volume)
      ids = [segmentation.GetSegmentation().AddEmptySegment(name, name) for name in ('First', 'Second', 'Third')]
      slicer.util.selectModule('SegmentEditor')
      editor_widget = slicer.modules.segmenteditor.widgetRepresentation()
      editor = editor_widget.self().editor
      editor.setSegmentationNode(segmentation)
      editor.setSourceVolumeNode(volume)
      editor.setCurrentSegmentID(ids[0])
      slicer.app.processEvents()
      record['before_order'] = [segmentation.GetSegmentation().GetNthSegmentID(i) for i in range(3)]
      record['editor_before_saved'] = bool(editor_widget.grab().save(str(out / 'editor-before.png')))
      editor_table = segment_table(editor_widget)
      record['control_visibility_before'] = bool(segmentation.GetDisplayNode().GetSegmentVisibility(ids[0]))
      click_first_visibility(editor_table)
      record['control_visibility_after'] = bool(segmentation.GetDisplayNode().GetSegmentVisibility(ids[0]))
      segmentation.GetDisplayNode().SetSegmentVisibility(ids[0], True)
      slicer.app.processEvents()
      slicer.util.selectModule('Data')
      slicer.app.processEvents()
      data_widget = slicer.modules.data.widgetRepresentation()
      trees = [widget for widget in data_widget.findChildren(qt.QTreeView)
               if str(widget.className()) == 'qMRMLSubjectHierarchyTreeView']
      record['tree_count'] = len(trees)
      if not trees:
          raise RuntimeError('Subject Hierarchy tree unavailable')
      tree = trees[0]
      record['tree_methods'] = [name for name in dir(tree) if any(term in name.lower() for term in ('segment', 'hidden', 'hide', 'show', 'expand'))]
      tree.setMinimumHeight(320)
      tree.expandAll()
      slicer.app.processEvents()
      entries = rows(tree.model())
      record['tree_rows'] = [name for name, _ in entries]
      record['data_order_before'] = [name for name, _ in entries if name in ids]
      first = next(index for name, index in entries if name == 'First')
      third = next(index for name, index in entries if name == 'Third')
      tree.expand(first.parent())
      slicer.app.processEvents()
      record['first_index_valid'] = bool(first.isValid())
      record['first_parent_text'] = str(tree.model().data(first.parent(), qt.Qt.DisplayRole))
      record['first_row_hidden'] = bool(tree.isRowHidden(first.row(), first.parent()))
      record['first_parent_expanded'] = bool(tree.isExpanded(first.parent()))
      record['data_before_saved'] = bool(data_widget.grab().save(str(out / 'data-before.png')))
      first_rect = tree.visualRect(first)
      target_rect = tree.visualRect(third)
      record['viewport_size'] = [int(tree.viewport().width), int(tree.viewport().height)]
      record['row_rects'] = [[int(first_rect.x()), int(first_rect.y()), int(first_rect.width()), int(first_rect.height())],
                             [int(target_rect.x()), int(target_rect.y()), int(target_rect.width()), int(target_rect.height())]]
      if first_rect.height() <= 0 or target_rect.height() <= 0:
          record['coordinate_fallback'] = 'Visible Data-widget screenshot shows First at (80,123) and Third at (80,164); proxy visualRect returns zero.'
          start = data_widget.mapToGlobal(qt.QPoint(80, 123))
          end = data_widget.mapToGlobal(qt.QPoint(80, 174))
      else:
          start = tree.viewport().mapToGlobal(first_rect.center())
          end = tree.viewport().mapToGlobal(qt.QPoint(target_rect.center().x(), target_rect.bottom() - 2))
      record['drag_points'] = [[int(start.x()), int(start.y())], [int(end.x()), int(end.y())]]
      xdrag(start, end)
      record['data_order_after'] = [name for name, _ in rows(tree.model()) if name in ids]
      record['data_after_saved'] = bool(data_widget.grab().save(str(out / 'data-after.png')))
      record['after_drag_order'] = [segmentation.GetSegmentation().GetNthSegmentID(i) for i in range(3)]
      slicer.util.selectModule('SegmentEditor')
      slicer.app.processEvents()
      time.sleep(0.3)
      slicer.app.processEvents()
      table = segment_table(editor_widget)
      record['editor_cells_after'] = table_rows(table)
      record['editor_after_saved'] = bool(editor_widget.grab().save(str(out / 'editor-after.png')))
      record['final_order'] = [segmentation.GetSegmentation().GetNthSegmentID(i) for i in range(3)]
      record['target_visibility_before_click'] = bool(segmentation.GetDisplayNode().GetSegmentVisibility(ids[1]))
      click_first_visibility(table)
      slicer.app.processEvents()
      record['target_visibility_after_click'] = bool(segmentation.GetDisplayNode().GetSegmentVisibility(ids[1]))
      record['editor_cells_after_click'] = table_rows(table)
      record['editor_after_click_saved'] = bool(editor_widget.grab().save(str(out / 'editor-after-click.png')))
      record['status'] = 'completed'
  except Exception as exc:
      record.update(status='test_error', error=repr(exc), traceback=traceback.format_exc())
  record['finished_at_epoch'] = time.time()
  (out / 'probe.json').write_text(json.dumps(record, indent=2) + '\n')
  slicer.util.exit(0)
  SLICER_QA_PY
  ```

  Run the following commands, each starting a fresh application process:
  ```sh
  /opt/swe-gui/bin/slicer --python-script /tmp/slicer-qa/data-reorder-0587.py
  ```
  The script writes its inputs and results below /tmp/slicer-qa.

### BUG-006: Loaded Markups ROI is marked Modified without an edit

- Environment and Preconditions:
  In pinned Slicer, use the original issue 8603 Transformed_ROI_Test archive containing 2025-06-17-Scene.mrml, R.mrk.json and LinearTransform.h5. Start from a fresh scene; the observed route inspects the real Save Data dialog.

- Steps to Reproduce:
  1. Extract the archive, load 2025-06-17-Scene.mrml, and make no edits.
  2. Open Save Scene and Unsaved Data and inspect the R.mrk.json, scene and transform rows.

- Expected Behavior:
  All just-loaded files are Not Modified; the ROI is not selected for resaving until the user changes it.

- Basis for Expected Behavior:
  The Save Data status should reflect changes since the file was read. The scene and transform from the same archive correctly show Not Modified, and the ROI was not edited after load.

- Actual Behavior:
  The R.mrk.json row was prechecked and showed Modified, while the scene MRML and LinearTransform.h5 rows showed Not Modified. The ROI node returned GetModifiedSinceRead=true immediately after load.

- Affected Workflow and User Impact:
  The Save Data dialog presents an untouched ROI as changed and offers to resave it, making real unsaved edits harder to identify.

- Reproducibility:
  Consistently reproducible

- Reproduction method: application component testing
### BUG-007: NRRD micrometer units load at a spacing one thousand times too large

- Environment and Preconditions:
  In pinned Slicer, use the attached 2x2x2 NRRD fixtures. The micrometer file declares space directions (1000,0,0), (0,1000,0), (0,0,1000) and space units "um"; the millimeter control declares directions of 1 and units "mm".

- Steps to Reproduce:
  1. Load probe-0379-um.nrrd with Slicer's volume reader and inspect its spacing and RAS bounds.
  2. Load probe-0379-mm.nrrd in the same process and inspect the same properties.

- Expected Behavior:
  Both files represent 1 mm voxel spacing and should load with the same physical size.

- Basis for Expected Behavior:
  The NRRD space units field declares the unit of space directions; 1000 micrometers equal 1 millimeter, Slicer's spatial unit.

- Actual Behavior:
  The micrometer file loaded with spacing about 1000 in each axis and x bounds near -1500 to 500. The millimeter control loaded with spacing 1 and x bounds -1.5 to 0.5.

- Affected Workflow and User Impact:
  A volume with explicit micrometer geometry is placed at a spatial scale one thousand times too large, affecting measurements and overlays.

- Reproducibility:
  Consistently reproducible

- Reproduction method: supported_interface
### BUG-008: Point-only PLY loads as a model but renders no points

- Environment and Preconditions:
  In pinned Slicer, use the attached ASCII PLY with eight vertices and no faces. Set the loaded model visible with Points representation and point size 15; the control has the same coordinates as explicit vtkVertex cells.

- Steps to Reproduce:
  1. Load probe-0382-points.ply as a model and capture the real 3D view.
  2. Hide the loaded model, create the same eight points with explicit vertex cells, and capture the same view.

- Expected Behavior:
  The accepted PLY model displays its points or reports that point-only PLY content is unsupported.

- Basis for Expected Behavior:
  The PLY declares eight valid vertex coordinates. A same-coordinate model with explicit vertex cells renders those points in the same viewer; accepting a visible model while drawing nothing conceals its content.

- Actual Behavior:
  The PLY loaded with eight points, zero cells and visible Points display, but the 3D capture contained zero red point pixels, equal to baseline. The explicit-vertex control contained eight cells and rendered 1,762 red pixels.

- Affected Workflow and User Impact:
  Users can load a point cloud successfully yet see an empty 3D model, with no indication that its points were omitted from rendering.

- Reproducibility:
  Consistently reproducible

- Reproduction method: application component testing
### BUG-009: Markups view labels omit Unicode characters retained by the control-point table

- Environment and Preconditions:
  In pinned Slicer, use two Markups fiducial points at x=-30 and x=30. Label them abc def and abc \u753b\u50cf \u56fe\u50cf def, enable point labels, and set text scale to 4. The guest has CJK fonts available.

- Steps to Reproduce:
  1. Select the Markups module and inspect the Control Points table for both labels.
  2. Inspect the real 3D view and slice views with both point labels visible.

- Expected Behavior:
  The complete Unicode label abc \u753b\u50cf \u56fe\u50cf def appears beside the second point in views, as it does in the control-point table.

- Basis for Expected Behavior:
  The Markups point label is stored as Unicode text and the module table retains it. With point labels enabled, the view should display the stored label; the ASCII control demonstrates that view labels are active.

- Actual Behavior:
  The node and table model held abc \u753b\u50cf \u56fe\u50cf def, but the 3D and slice view captures omitted the Chinese/Japanese characters and showed only ASCII text. The abc def point label rendered.

- Affected Workflow and User Impact:
  Spatial annotations containing non-Latin text appear incomplete in the rendered views while remaining intact in the edit table.

- Reproducibility:
  Consistently reproducible

- Reproduction method: application component testing
### BUG-010: Markups curve title disappears after reloading a scene with all points hidden

- Environment and Preconditions:
  In pinned Slicer, create a visible Markups curve named Curve Title with four control points. Enable its properties label, hide every control point, and use the attached MRB scene.

- Steps to Reproduce:
  1. Confirm the curve title is visible in the 3D view while all control points are hidden.
  2. Save the scene as MRB, clear it, reload the saved MRB, and inspect the 3D view and display-node label setting.
  3. Make one control point visible and inspect the same view again.

- Expected Behavior:
  The visible curve retains its Curve Title label after scene reload even when its control points are hidden.

- Basis for Expected Behavior:
  The properties-label visibility setting remains true after reload. Before saving, the same visible curve renders its title with all control points hidden; hiding points is used to reduce clutter without hiding the curve.

- Actual Behavior:
  The pre-save hidden-point capture showed Curve Title. After MRB reload, the title was absent despite PropertiesLabelVisibility=true and all four points still hidden. Making one point visible immediately restored the title.

- Affected Workflow and User Impact:
  Users who hide curve control points to present an uncluttered 3D view lose the identifying title when they reopen the saved scene.

- Reproducibility:
  Consistently reproducible

- Reproduction method: application component testing
### BUG-011: NIfTI import rejects an unrounded affine translation accepted when rounded

- Environment and Preconditions:
  In pinned Slicer, use nibabel 5.3.2 to generate the attached 100x100x100 NIfTI pair from the source issue code. Both use rotation 4.683045966258175 and 0.05 in-plane spacing; the script's translation inputs are [364049, 5991031, 0] and [364049.08509937, 5991031.44814528, 0]. Stored header translations are float32-rounded values, not these exact input doubles.

- Steps to Reproduce:
  1. Generate both NIfTI files with the attached nibabel script and identical image data.
  2. Load the rounded file, then the unrounded file through Slicer's installed volume reader.

- Expected Behavior:
  Both NIfTI files load as scalar volumes; fractional spatial translation is valid and should not prevent import.

- Basis for Expected Behavior:
  The affine's rotation and scale are unchanged between the two valid files, and nibabel saves both. Rounding only the translation must not determine whether a volume is readable.

- Actual Behavior:
  The rounded file loaded with 0.05 in-plane spacing. The unrounded file did not load and produced vtkITKArchetypeImageSeriesReader: ITK only supports orthonormal direction cosines.

- Affected Workflow and User Impact:
  NIfTI volumes at large fractional world coordinates can be rejected unless the creator rounds their position, sacrificing positional accuracy.

- Reproducibility:
  Consistently reproducible

- Reproduction method: supported_interface
### BUG-012: Add Data dialog body becomes black after window-manager close and reopen

- Environment and Preconditions:
  Pinned Slicer desktop on Ubuntu 22.04.3/Xorg. The Add Data toolbar icon opens the initial dialog normally; no data file is needed.

- Steps to Reproduce:
  1. Click Add Data and observe its file chooser, file list, OK and Cancel controls.
  2. Close that dialog using its window-manager X, then click the same Add Data toolbar icon.
  3. Inspect the reopened dialog immediately and after about 46 seconds; click the former Choose File(s) location.

- Expected Behavior:
  The reopened Add Data dialog renders its controls and accepts normal visible file selection.

- Basis for Expected Behavior:
  The first opening in the same Slicer process displays the complete Add Data interface. Closing and reopening the dialog should not make its contents invisible.

- Actual Behavior:
  The first dialog rendered normally. The reopened dialog body was entirely black, with 295,470/295,470 near-black pixels in the measured body rectangle both immediately and about 46 seconds later; the first opening had 84. A blind click at the old Choose File(s) location still opened a file chooser, so the controls exist but are not drawn.

- Affected Workflow and User Impact:
  Users cannot see the Add Data controls after this close/reopen sequence and must rely on guessed positions to choose files.

- Reproducibility:
  Consistently reproducible

- Reproduction method: desktop_e2e
### BUG-013: Reflection transform severely darkens a colored surface model

- Environment and Preconditions:
  Pinned 3D Slicer 5.13.0 on Ubuntu 22.04.3/Xorg. Create a red 35 mm vtkSphereSource model with ambient 0.3, diffuse 0.7 and specular 0.1 in a one-up 3D view. The attached script and screenshots capture the exact setup.

- Steps to Reproduce:
  1. Show the model without a transform and apply a +10 mm X translation as a normal control.
  2. Apply a linear transform with matrix diag(-1,1,1,1) to the same model without changing its display color or visibility.
  3. Compare the 3D view and restore the translation to confirm the appearance returns.

- Expected Behavior:
  A reflected model remains visibly red and shaded, consistent with its unchanged display material.

- Basis for Expected Behavior:
  The source issue specifies that a negative-determinant transform should retain model color and lighting. The same fixed-build model remains bright under a positive-determinant transform and recovers when the reflection is removed.

- Actual Behavior:
  The reflection changed the sphere from bright red to a very dark maroon. In the same central image ROI, mean RGB fell from (250.7,39.2,31.3) under translation to (77.0,17.0,33.0); restoring translation returned it to (250.7,39.2,31.3). Display-node color and visibility did not change.

- Affected Workflow and User Impact:
  Mirrored surface models become hard to inspect or compare by color in the 3D view.

- Reproducibility:
  Consistently reproducible

- Reproduction method: application component testing
### BUG-014: A 2D-only distant model expands the 3D view bounds and hides visible anatomy

- Environment and Preconditions:
  Pinned 3D Slicer 5.13.0 on Ubuntu 22.04.3/Xorg. The attached script creates a radius-10 sphere at the origin and a second sphere at x=10000. The second model remains visible in 2D but has 3D visibility disabled.

- Steps to Reproduce:
  1. Set One Up 3D layout, reset the 3D view with only the visible origin sphere, and capture the view and camera state.
  2. Add the distant sphere, set its overall/2D visibility true and 3D visibility false, then reset and capture again.
  3. Remove the distant model, reset the view, and compare the final camera and screenshot with the initial control.

- Expected Behavior:
  The 2D-only model does not affect 3D framing or the 3D orientation box; the visible origin sphere remains centered after reset.

- Basis for Expected Behavior:
  The source issue reports that the 3D orientation bounds include nodes without 3D visibility. The initial and removed-model controls show the expected framing of the same visible sphere.

- Actual Behavior:
  After adding the 2D-only sphere, camera focal x shifted from 0.068 to 4992.363 and camera y grew from 75.7 to 22373.4. The target screenshot contained a long orientation-box line and no visible origin sphere. Removing the distant node returned focal x to 0.067 and camera y to 75.7, with the origin sphere visible again.

- Affected Workflow and User Impact:
  Resetting a 3D view in a scene with distant 2D-only objects can hide the actual 3D anatomy and make orientation framing unusable.

- Reproducibility:
  Consistently reproducible

- Reproduction method: application component testing
### BUG-015: Opening VectorToScalarVolume before loading a scene selects the wrong saved input

- Environment and Preconditions:
  Pinned 3D Slicer 5.13.0 on Ubuntu 22.04.3/Xorg. The attached 12,907-byte MRB contains vector volumes input1 and input2; its VectorToScalarVolume parameter node was saved with input2 selected.

- Steps to Reproduce:
  1. Create or load the attached MRB and confirm the stored input selection was input2.
  2. In a fresh Slicer process, load the MRB first and then open VectorToScalarVolume; inspect the input selector.
  3. In another fresh process, open VectorToScalarVolume first and then load the same MRB; inspect the input selector and compare.

- Expected Behavior:
  The stored input2 selection is restored for either module/scene order.

- Basis for Expected Behavior:
  Issue #7492 describes the two loading orders and expects the saved MRML node selection to persist. The load-first control restores input2 from this same MRB.

- Actual Behavior:
  The load-first control selected input2, matching the saved UI and parameter node. The module-first run selected input1 in both the UI and parameter node even though input2 remains in the scene.

- Affected Workflow and User Impact:
  Users who reopen a saved vector conversion scene after opening the module can silently prepare to convert the first vector volume instead of the saved second one.

- Reproducibility:
  Consistently reproducible

- Reproduction method: application component testing
### BUG-016: Imported RTSTRUCT planar contour disappears from the transverse slice

- Environment and Preconditions:
  3D Slicer 5.13.0-2026-11-04 on Ubuntu 22.04, official revision 35460 reporting source revision feb57a5, the seven-character prefix of the assigned pin feb57a512b51d7eec11a1edb46e00897528e7aa9. Build-time Git history supports that correspondence, but the preview package itself embeds only the short revision. Install matching public SlicerRT extension revision 046505b. Import the public Protons_01 fixture containing 148 CT slices and a matching RTSTRUCT with 22 segments through the local DICOM database.

- Steps to Reproduce:
  1. Load the CT series and RTSTRUCT with Slicer's DICOM and SlicerRT importer; select only the Spinal Cord segment.
  2. In Four-Up layout, set the Red transverse slice to z=-907.62 mm, where the imported segment has 40 planar contour points at its densest level.
  3. Display the same segment first as Closed surface and then as Planar contour in 2D, without changing the slice or visibility settings. Compare Red with Green and Yellow.

- Expected Behavior:
  The imported planar contour intersecting the transverse slice remains visible in Red when Planar contour is selected.

- Basis for Expected Behavior:
  The imported Spinal Cord segment contains 2387 planar contour points across 87 cells, including the tested axial level. The same segment renders in Red at the same level under the Closed surface 2D representation; Planar contour is an offered 2D representation of those imported contours.

- Actual Behavior:
  With Closed surface selected, the measured Red view crop contained 49 orange segment pixels. After switching only the 2D representation to Planar contour, it contained zero. Green and Yellow still contained colored contour pixels, and the segmentation display remained enabled. A separate synthetic core Planar contour check showed the same axial absence, but this report is grounded in the imported RTSTRUCT route.

- Affected Workflow and User Impact:
  Radiotherapy users inspecting imported RTSTRUCT boundaries in transverse CT slices can miss the contour while the same segmentation remains visible in other slice orientations.

- Reproducibility:
  Consistently reproducible

- Reproduction method: application component testing
- Additional Observation:
  Planar contour absent in Red; intersections appeared in Green/Yellow.

  Reproduction script: use separate fresh Slicer processes for the commands in the stated order. Run on the task desktop with its normal DISPLAY and XAUTHORITY. Use Xvfb with software OpenGL; avoid an offscreen Qt backend for this GUI route. Create the script with:
  ```sh
  mkdir -p /tmp/slicer-qa/tmp
  cat > /tmp/slicer-qa/planar-contour-0039.py <<'SLICER_QA_PY'
  import json
  import time
  import traceback
  from pathlib import Path

  import numpy as np
  import slicer
  import vtk

  root = Path('/tmp/slicer-qa')
  out = root / 'tmp' / 'planar-contour-0039'
  out.mkdir(parents=True, exist_ok=True)
  record = {
            'pin': 'feb57a512b51d7eec11a1edb46e00897528e7aa9',
            'started_at_epoch': time.time()}


  def square():
      points = vtk.vtkPoints()
      for x, y in ((-30, -30), (30, -30), (30, 30), (-30, 30)):
          points.InsertNextPoint(x, y, 0)
      poly = vtk.vtkPolyData()
      poly.SetPoints(points)
      lines = vtk.vtkCellArray()
      lines.InsertNextCell(5)
      for index in (0, 1, 2, 3, 0):
          lines.InsertCellPoint(index)
      poly.SetLines(lines)
      return poly


  def control_surface():
      cube = vtk.vtkCubeSource()
      cube.SetXLength(60)
      cube.SetYLength(60)
      cube.SetZLength(2)
      cube.Update()
      poly = vtk.vtkPolyData()
      poly.DeepCopy(cube.GetOutput())
      return poly


  try:
      slicer.mrmlScene.Clear(0)
      volume = slicer.mrmlScene.AddNewNodeByClass('vtkMRMLScalarVolumeNode', 'Geometry control')
      volume.SetOrigin(-32, -32, -32)
      volume.SetSpacing(1, 1, 1)
      slicer.util.updateVolumeFromArray(volume, np.zeros((64, 64, 64), dtype=np.int16))
      volume.CreateDefaultDisplayNodes()
      slicer.util.setSliceViewerLayers(background=volume)
      manager = slicer.app.layoutManager()
      manager.setLayout(slicer.vtkMRMLLayoutNode.SlicerLayoutFourUpView)
      segment_node = slicer.mrmlScene.AddNewNodeByClass('vtkMRMLSegmentationNode', 'Planar test')
      segment_node.CreateDefaultDisplayNodes()
      segment_node.SetReferenceImageGeometryParameterFromVolumeNode(volume)
      segmentation = segment_node.GetSegmentation()
      contour_name = slicer.vtkSegmentationConverter.GetPlanarContourRepresentationName()
      surface_name = slicer.vtkSegmentationConverter.GetSegmentationClosedSurfaceRepresentationName()
      segment_id = segmentation.AddEmptySegment('Planar test', 'Planar test', (1, 0, 0))
      segment = segmentation.GetSegment(segment_id)
      contour = square()
      segment.AddRepresentation(contour_name, contour)
      segment.AddRepresentation(surface_name, control_surface())
      segmentation.SetSourceRepresentationName(contour_name)
      display = segment_node.GetDisplayNode()
      display.SetPreferredDisplayRepresentationName2D(contour_name)
      display.SetVisibility2D(True)
      display.SetVisibility(True)
      display.SetSegmentVisibility(segment_id, True)
      display.SetOpacity2DFill(0.5)
      display.SetOpacity2DOutline(1.0)
      for name in manager.sliceViewNames():
          manager.sliceWidget(name).sliceLogic().SetSliceOffset(0)
      slicer.app.processEvents()
      time.sleep(0.5)
      slicer.app.processEvents()
      record['representation_names'] = [contour_name, surface_name]
      record['contour_cells'] = contour.GetNumberOfCells()
      record['contour_points'] = contour.GetNumberOfPoints()
      record['display_before'] = {'visible': display.GetVisibility(),
                                  'visible2d': display.GetVisibility2D(),
                                  'preferred2d': display.GetPreferredDisplayRepresentationName2D(),
                                  'source': segmentation.GetSourceRepresentationName()}
      record['observed'] = {}
      for name in ('Red', 'Green', 'Yellow'):
          view = manager.sliceWidget(name).sliceView()
          path = out / (name + '-planar.png')
          record['observed'][name] = {'size': [view.width, view.height],
                                      'saved': bool(slicer.util.mainWindow().grab().save(str(path)))}
      display.SetPreferredDisplayRepresentationName2D(surface_name)
      segmentation.SetSourceRepresentationName(surface_name)
      slicer.app.processEvents()
      time.sleep(0.5)
      slicer.app.processEvents()
      for name in ('Red', 'Green', 'Yellow'):
          view = manager.sliceWidget(name).sliceView()
          path = out / (name + '-surface.png')
          record['observed'][name]['surface_saved'] = bool(slicer.util.mainWindow().grab().save(str(path)))
      display.SetVisibility(False)
      binary_node = slicer.mrmlScene.AddNewNodeByClass('vtkMRMLSegmentationNode', 'Binary control')
      binary_node.CreateDefaultDisplayNodes()
      binary_node.SetReferenceImageGeometryParameterFromVolumeNode(volume)
      binary_id = binary_node.GetSegmentation().AddEmptySegment('Binary control')
      binary = np.zeros((64, 64, 64), dtype=np.uint8)
      binary[31:33, 16:48, 16:48] = 1
      slicer.util.updateSegmentBinaryLabelmapFromArray(binary, binary_node, binary_id, volume)
      slicer.app.processEvents()
      time.sleep(0.5)
      slicer.app.processEvents()
      record['binary_control_saved'] = bool(slicer.util.mainWindow().grab().save(str(out / 'binary-control.png')))
      record['display_after'] = {'visible': display.GetVisibility(),
                                 'visible2d': display.GetVisibility2D(),
                                 'preferred2d': display.GetPreferredDisplayRepresentationName2D(),
                                 'source': segmentation.GetSourceRepresentationName()}
      record['stage'] = 'completed'
  except Exception as exc:
      record.update(stage='test_error', error=repr(exc), traceback=traceback.format_exc())
  record['finished_at_epoch'] = time.time()
  (out / 'probe.json').write_text(json.dumps(record, indent=2) + '\n')
  slicer.util.exit(0)
  SLICER_QA_PY
  ```

  Run the following commands, each starting a fresh application process:
  ```sh
  /opt/swe-gui/bin/slicer --python-script /tmp/slicer-qa/planar-contour-0039.py
  ```
  The script writes its inputs and results below /tmp/slicer-qa.

### BUG-017: Subject Hierarchy reparenting collapses its selection popup to zero height

- Environment and Preconditions:
  3D Slicer 5.13.0 at source pin feb57a512b51d7eec11a1edb46e00897528e7aa9 on Ubuntu 22.04. Two MR-head volumes loaded in separate Study branches; noneEnabled=true and showEmptyHierarchyItems=false.

- Steps to Reproduce:

  1. Loaded two MR-head volumes under separate Subject/Study branches, opened the real qMRMLSubjectHierarchyComboBox, reparented Study1 under Subject2, and reopened the same combo.
  2. Open the populated qMRMLSubjectHierarchyComboBox, reparent Study1 under Subject2 leaving Subject1 empty, then reopen the same combo.
  3. Inspect the recorded target and matched control outputs listed in the evidence.
  4. ````text
     Reproduction script: use separate fresh Slicer processes for the commands in the stated order. Run on the task desktop with its normal DISPLAY and XAUTHORITY. Use Xvfb with software OpenGL; avoid an offscreen Qt backend for this GUI route. Create the script with:
     ```sh
     mkdir -p /tmp/slicer-qa/tmp
     cat > /tmp/slicer-qa/hierarchy-combo-0022-0513.py <<'SLICER_QA_PY'
     import json
     import time
     import traceback
     from pathlib import Path

     import qt
     import slicer

     root = Path('/tmp/slicer-qa')
     out = root / 'tmp' / 'hierarchy-combo-0022-0513-repeat'
     out.mkdir(parents=True, exist_ok=True)
     result = {
               'target_commit': 'feb57a512b51d7eec11a1edb46e00897528e7aa9',
               'started_at_epoch': time.time()}


     def settle():
         for _ in range(12):
             slicer.app.processEvents()
             time.sleep(0.03)


     def count_tree(model, parent=qt.QModelIndex()):
         return sum(1 + count_tree(model, model.index(row, 0, parent))
                    for row in range(model.rowCount(parent)))


     def inspect(label):
         combo.showPopup()
         settle()
         view = combo.view()
         tree = combo.findChild(qt.QTreeView)
         value = {'popup_visible': bool(view.isVisible()),
                  'popup_size': [view.width, view.height],
                  'row_count': view.model().rowCount(view.rootIndex()),
                  'model_root_rows': view.model().rowCount(),
                  'root_valid': bool(view.rootIndex().isValid()),
                  'tree_rows': tree.model().rowCount(tree.rootIndex()) if tree else None,
                  'tree_root_rows': tree.model().rowCount() if tree else None,
                  'tree_total_rows': count_tree(tree.model()) if tree else None,
                  'tree_size': [tree.width, tree.height] if tree else None,
                  'tree_visible': bool(tree.isVisible()) if tree else None,
                  'tree_window_visible': bool(tree.window().isVisible()) if tree else None,
                  'tree_visual_rows': [
                      {'name': str(tree.model().data(tree.model().index(row, 0, tree.rootIndex()), qt.Qt.DisplayRole)),
                       'height': int(tree.visualRect(tree.model().index(row, 0, tree.rootIndex())).height())}
                      for row in range(tree.model().rowCount(tree.rootIndex()))] if tree else None,
                  'current_item_id': combo.currentItem()}
         value['screenshot_saved'] = bool(slicer.util.mainWindow().grab().save(str(out / (label + '.png'))))
         value['popup_image_saved'] = bool(view.grab().save(str(out / (label + '-popup.png'))))
         value['combo_image_saved'] = bool(combo.grab().save(str(out / (label + '-combo.png'))))
         value['tree_image_saved'] = bool(tree.grab().save(str(out / (label + '-tree.png')))) if tree.width > 0 and tree.height > 0 else False
         combo.hidePopup()
         settle()
         return value


     try:
         slicer.mrmlScene.Clear(0)
         slicer.util.selectModule('Data')
         sh = slicer.mrmlScene.GetSubjectHierarchyNode()
         scene = sh.GetSceneItemID()
         volume_path = '/opt/swe-gui/fixtures/slicer/MR-head.nrrd'
         for name in ('MRHead', 'MRHead_1'):
             volume = slicer.util.loadVolume(volume_path)
             volume.SetName(name)
         subject1 = sh.CreateSubjectItem(scene, 'Subject1')
         subject2 = sh.CreateSubjectItem(scene, 'Subject2')
         study1 = sh.CreateStudyItem(subject1, 'Study1')
         study2 = sh.CreateStudyItem(subject2, 'Study2')
         sh.SetItemParent(sh.GetItemByName('MRHead'), study1)
         sh.SetItemParent(sh.GetItemByName('MRHead_1'), study2)
         combo = slicer.qMRMLSubjectHierarchyComboBox(slicer.util.mainWindow())
         combo.show()
         combo.noneEnabled = True
         combo.showEmptyHierarchyItems = False
         combo.setMRMLScene(slicer.mrmlScene)
         combo.move(450, 65)
         combo.resize(300, 36)
         result['children'] = [{'class': str(w.className()), 'name': str(w.objectName)}
                               for w in combo.findChildren(qt.QWidget)]
         settle()
         result['before'] = inspect('before')
         if result['before']['tree_total_rows'] < 5 or not result['before']['tree_visible']:
             raise RuntimeError('Baseline combo has no selectable hierarchy rows')
         sh.SetItemParent(study1, subject2)
         settle()
         result['study1_parent_after'] = sh.GetItemParent(study1)
         result['subject2_id'] = subject2
         result['after'] = inspect('after')
         result['status'] = 'completed'
     except Exception as exc:
         result.update(status='test_error', error=repr(exc), traceback=traceback.format_exc())
     result['finished_at_epoch'] = time.time()
     (out / 'probe.json').write_text(json.dumps(result, indent=2) + '\n')
     slicer.util.exit(0)
     SLICER_QA_PY
     ```
     ````
  5. ````text
     Run the following commands, each starting a fresh application process:
     ```sh
     /opt/swe-gui/bin/slicer --python-script /tmp/slicer-qa/hierarchy-combo-0022-0513.py
     ```
     The script writes its inputs and results below /tmp/slicer-qa.
     ````

- Expected Behavior:
  The hierarchy selector keeps its selectable rows visible after a valid item reparent.

- Basis for Expected Behavior:
  The same real tree displayed eight model rows and measured 298x149 before reparenting; afterward it retained model rows but had zero visible height.

- Actual Behavior:
  After reparenting, the combo's actual subject-hierarchy tree shrank from 298x149 to 298x0 and could not display selectable rows. The runtime emitted QSortFilterProxyModel inconsistent-changes and negative popup-size warnings. After reparenting, the combo's actual subject-hierarchy tree had zero height despite retaining eight model rows; reopening emitted negative popup-size warnings.

- Affected Workflow and User Impact:
  Users cannot select hierarchy items from the affected popup.

- Reproducibility:
  Consistently reproducible

### BUG-018: Exporting a plot with circle markers terminates Slicer and leaves an empty SVG

- Environment and Preconditions:
  3D Slicer 5.13.0 at source pin feb57a512b51d7eec11a1edb46e00897528e7aa9 on Ubuntu 22.04. Real Slicer Plot view, fixed-pin build and both bundled GL2PS modules loaded in fresh control and target processes.

- Steps to Reproduce:

  1. Use a three-point Plot with MarkerStyleCircle as the target and MarkerStyleNone as the matched control.
  2. In two fresh fixed-pin Slicer processes, explicitly loaded the bundled vtkIOExportGL2PS and vtkRenderingGL2PSOpenGL2 modules, constructed the same three-point Plot, and called real plotView.saveAsSVG with MarkerStyleNone versus MarkerStyleCircle.
  3. Inspect the recorded target and matched control outputs listed in the evidence.
  4. ````text
     Reproduction script: use separate fresh Slicer processes for the commands in the stated order. Run on the task desktop with its normal DISPLAY and XAUTHORITY. Use Xvfb with software OpenGL; avoid an offscreen Qt backend for this GUI route. Create the script with:
     ```sh
     mkdir -p /tmp/slicer-qa/tmp
     cat > /tmp/slicer-qa/plot-svg-0023-0514.py <<'SLICER_QA_PY'
     import json
     import os
     import time
     import traceback
     from pathlib import Path

     import slicer
     import vtk

     root = Path('/tmp/slicer-qa')
     style = os.environ['SQA_MARKER_STYLE']
     out = root / 'tmp' / ('plot-svg-' + style)
     out.mkdir(parents=True, exist_ok=True)
     record = {
         'target_commit': 'feb57a512b51d7eec11a1edb46e00897528e7aa9',
         'style': style,
         'started_at_epoch': time.time(),
         'stage': 'setup',
     }


     def save():
         (out / 'probe.json').write_text(json.dumps(record, indent=2) + '\n')


     try:
         import vtkmodules.vtkIOExportGL2PS
         import vtkmodules.vtkRenderingGL2PSOpenGL2

         record['gl2ps_modules_loaded'] = True
         slicer.mrmlScene.Clear(0)
         table = slicer.mrmlScene.AddNewNodeByClass('vtkMRMLTableNode')
         column_x = vtk.vtkFloatArray()
         column_x.SetName('X')
         column_y = vtk.vtkFloatArray()
         column_y.SetName('Y')
         for x, y in ((0, 2), (1, 4), (2, 7)):
             column_x.InsertNextValue(x)
             column_y.InsertNextValue(y)
         table.AddColumn(column_x)
         table.AddColumn(column_y)
         table.GetTable().SetNumberOfRows(3)
         series = slicer.mrmlScene.AddNewNodeByClass('vtkMRMLPlotSeriesNode')
         series.SetAndObserveTableNodeID(table.GetID())
         series.SetXColumnName('X')
         series.SetYColumnName('Y')
         series.SetPlotType(slicer.vtkMRMLPlotSeriesNode.PlotTypeLine)
         marker = (slicer.vtkMRMLPlotSeriesNode.MarkerStyleNone if style == 'none'
                   else slicer.vtkMRMLPlotSeriesNode.MarkerStyleCircle)
         series.SetMarkerStyle(marker)
         chart = slicer.mrmlScene.AddNewNodeByClass('vtkMRMLPlotChartNode')
         chart.AddAndObservePlotSeriesNodeID(series.GetID())
         slicer.modules.plots.logic().ShowChartInLayout(chart)
         slicer.app.processEvents()
         view = slicer.app.layoutManager().plotWidget(0).plotView()
         record.update(stage='before_export', marker_style=int(marker), plot_view_exists=view is not None)
         save()
         svg = out / (style + '.svg')
         view.saveAsSVG(str(svg))
         record.update(stage='completed', svg_exists=svg.exists(), svg_bytes=svg.stat().st_size if svg.exists() else None)
     except Exception as exc:
         record.update(stage='test_error', error=repr(exc), traceback=traceback.format_exc())
     record['finished_at_epoch'] = time.time()
     save()
     slicer.util.exit(0)
     SLICER_QA_PY
     ```
     ````
  5. ````text
     Run the following commands, each starting a fresh application process:
     ```sh
     env SQA_MARKER_STYLE=none /opt/swe-gui/bin/slicer --python-script /tmp/slicer-qa/plot-svg-0023-0514.py
     env SQA_MARKER_STYLE=circle /opt/swe-gui/bin/slicer --python-script /tmp/slicer-qa/plot-svg-0023-0514.py
     ```
     The script writes its inputs and results below /tmp/slicer-qa.
     ````

- Expected Behavior:
  A supported circle-marker plot exports an SVG without terminating the application.

- Basis for Expected Behavior:
  The same three-point plot exported valid 7434-byte SVG with MarkerStyleNone after loading the same bundled GL2PS modules.

- Actual Behavior:
  The circle-marker target exited abnormally with code 1 at saveAsSVG and left a zero-byte SVG. MarkerStyleCircle reached before_export, then Slicer exited abnormally with code 1 and left a zero-byte SVG.

- Affected Workflow and User Impact:
  The circle-marker SVG export fails and ends the running Slicer process.

- Reproducibility:
  Consistently reproducible

### BUG-019: Equal transform-handle drags produce different world displacements at unchanged display scale

- Environment and Preconditions:
  3D Slicer 5.13.0 at source pin feb57a512b51d7eec11a1edb46e00897528e7aa9 on Ubuntu 22.04. Pinned Slicer 5.13.0 under Xvfb One Up 3D; camera position (0,500,0), same 637x441 view and same pointer coordinates for all cases.

- Steps to Reproduce:

  1. Use VTK interactor events to drag the real visible transform center handle 30 screen pixels at focal y 0, -1000 and 400, reset to identity each time, and measured world-origin screen projection and transform matrix.
  2. Inspect the recorded target and matched control outputs listed in the evidence.
  3. ````text
     Reproduction script: use separate fresh Slicer processes for the commands in the stated order. Run on the task desktop with its normal DISPLAY and XAUTHORITY. Use Xvfb with software OpenGL; avoid an offscreen Qt backend for this GUI route. The original view was 637 by 441 pixels; record the actual view size and compare equal projection scale within the three cases rather than assuming the measured absolute displacement on another viewport. Create the script with:
     ```sh
     mkdir -p /tmp/slicer-qa/tmp
     cat > /tmp/slicer-qa/camera-focal-drag-0478.py <<'SLICER_QA_PY'
     import json
     import time
     import traceback
     from pathlib import Path

     import slicer
     import vtk

     root = Path('/tmp/slicer-qa')
     out = root / 'tmp' / 'camera-focal-drag-0478'
     out.mkdir(parents=True, exist_ok=True)
     record = {
               'pin': 'feb57a512b51d7eec11a1edb46e00897528e7aa9',
               'started_at_epoch': time.time()}


     def settle(view):
         for _ in range(8):
             slicer.app.processEvents()
             view.renderWindow().Render()
             time.sleep(0.03)


     def display_position(renderer, point):
         renderer.SetWorldPoint(*point, 1.0)
         renderer.WorldToDisplay()
         return list(renderer.GetDisplayPoint())


     def matrix(node):
         value = vtk.vtkMatrix4x4()
         node.GetMatrixTransformToParent(value)
         return [[value.GetElement(row, col) for col in range(4)] for row in range(4)]


     try:
         slicer.mrmlScene.Clear(0)
         manager = slicer.app.layoutManager()
         manager.setLayout(slicer.vtkMRMLLayoutNode.SlicerLayoutOneUp3DView)
         view = manager.threeDWidget(0).threeDView()
         camera = slicer.util.getNode('Camera')
         transform = slicer.mrmlScene.AddNewNodeByClass('vtkMRMLLinearTransformNode', 'drag target')
         transform.CreateDefaultDisplayNodes()
         transform.GetDisplayNode().EditorVisibilityOn()
         camera.SetPosition(0, 500, 0)
         renderer = view.renderWindow().GetRenderers().GetFirstRenderer()
         interactor = view.renderWindow().GetInteractor()
         settle(view)
         record['view_size'] = [int(view.width), int(view.height)]
         record['cases'] = []
         for label, focal in (('default', 0), ('far', -1000), ('near', 400)):
             transform.SetMatrixTransformToParent(vtk.vtkMatrix4x4())
             camera.SetFocalPoint(0, focal, 0)
             settle(view)
             center = display_position(renderer, (0, 0, 0))
             ten = display_position(renderer, (10, 0, 0))
             x, y = int(center[0]), int(view.height - center[1])
             view.grab().save(str(out / (label + '-before.png')))
             interactor.SetEventInformationFlipY(x, y, 0, 0, '0', 0, None)
             interactor.InvokeEvent(vtk.vtkCommand.MouseMoveEvent)
             interactor.InvokeEvent(vtk.vtkCommand.LeftButtonPressEvent)
             settle(view)
             interactor.SetEventInformationFlipY(x + 30, y, 0, 0, '0', 0, None)
             interactor.InvokeEvent(vtk.vtkCommand.MouseMoveEvent)
             settle(view)
             interactor.InvokeEvent(vtk.vtkCommand.LeftButtonReleaseEvent)
             settle(view)
             view.grab().save(str(out / (label + '-after.png')))
             record['cases'].append({'label': label, 'focal_y': focal,
                                     'world_origin_display': center,
                                     'world_x10_display': ten,
                                     'pixels_per_10mm': ten[0] - center[0],
                                     'drag_start': [x, y],
                                     'drag_end': [x + 30, y],
                                     'matrix_after': matrix(transform)})
         record['status'] = 'completed'
     except Exception as exc:
         record.update(status='test_error', error=repr(exc), traceback=traceback.format_exc())
     record['finished_at_epoch'] = time.time()
     (out / 'probe.json').write_text(json.dumps(record, indent=2) + '\n')
     slicer.util.exit(0)
     SLICER_QA_PY
     ```
     ````
  4. ````text
     Run the following commands, each starting a fresh application process:
     ```sh
     /opt/swe-gui/bin/slicer --python-script /tmp/slicer-qa/camera-focal-drag-0478.py
     ```
     The script writes its inputs and results below /tmp/slicer-qa.
     ````

- Expected Behavior:
  The same screen drag at the same projected object scale produces a consistent in-plane transform displacement.

- Basis for Expected Behavior:
  The new fixed-pin probe measured the same 16.4583 pixels per 10 mm at the world origin for all three camera focal settings.

- Actual Behavior:
  The same drag translated x by -18.23, -54.68, and -3.65 mm at focal y 0, -1000 and 400; rendered handle movement appears in the new screenshots.

- Affected Workflow and User Impact:
  The tested transform handle changes alignment by different distances for equal 30-pixel drags.

- Reproducibility:
  Consistently reproducible

### BUG-020: Completing vtkOrientedImageData in the Python console terminates Slicer

- Environment and Preconditions:
  3D Slicer 5.13.0 at source pin feb57a512b51d7eec11a1edb46e00897528e7aa9 on Ubuntu 22.04. Real Slicer Python Console executed a = slicer.vtkOrientedImageData(); ordinary-string Tab completion first worked in the same process.

- Steps to Reproduce:

  1. In the fixed-pin Python Console, confirm ordinary-string Tab completion succeeds before testing the vtkOrientedImageData expression.
  2. Executed a = slicer.vtkOrientedImageData() inside the fixed-pin Python Console, sent Tab on a. to its actual internal QTextEdit using XTest, and captured staged JSON plus outer process exit.
  3. Inspect the recorded target and matched control outputs listed in the evidence.
  4. ````text
     Reproduction script: use separate fresh Slicer processes for the commands in the stated order. Run on the task desktop with its normal DISPLAY and XAUTHORITY. Use Xvfb with software OpenGL; avoid an offscreen Qt backend for this GUI route. Create the script with:
     ```sh
     mkdir -p /tmp/slicer-qa/tmp
     cat > /tmp/slicer-qa/console-tab-target.py <<'SLICER_QA_PY'
     import json
     import os
     import ctypes
     import time
     import traceback
     from pathlib import Path

     import __main__
     import qt
     import slicer

     case = os.environ['SQA_CASE']
     root = Path('/tmp/slicer-qa')
     out = root / 'tmp' / ('console-tab-' + case)
     out.mkdir(parents=True, exist_ok=True)
     record = {'case': case, 'target_commit': 'feb57a512b51d7eec11a1edb46e00897528e7aa9',
               'started_at_epoch': time.time()}


     def save():
         (out / 'probe.json').write_text(json.dumps(record, indent=2) + '\n')


     def key(console, name):
         editors = console.findChildren(qt.QTextEdit)
         if not editors:
             raise RuntimeError('Console input editor unavailable')
         input_editor = editors[0]
         x11 = ctypes.CDLL('libX11.so.6')
         xtst = ctypes.CDLL('libXtst.so.6')
         x11.XOpenDisplay.restype = ctypes.c_void_p
         display = x11.XOpenDisplay(None)
         if not display:
             raise RuntimeError('XOpenDisplay failed')
         x11.XStringToKeysym.argtypes = [ctypes.c_char_p]
         x11.XStringToKeysym.restype = ctypes.c_ulong
         x11.XKeysymToKeycode.argtypes = [ctypes.c_void_p, ctypes.c_ulong]
         x11.XKeysymToKeycode.restype = ctypes.c_uint
         xtst.XTestFakeKeyEvent.argtypes = [ctypes.c_void_p, ctypes.c_uint, ctypes.c_int, ctypes.c_ulong]
         x11.XFlush.argtypes = [ctypes.c_void_p]
         code = x11.XKeysymToKeycode(display, x11.XStringToKeysym(name.encode('ascii')))
         input_editor.setFocus()
         slicer.app.processEvents()
         xtst.XTestFakeKeyEvent(display, code, 1, 0)
         x11.XFlush(display)
         time.sleep(0.07)
         slicer.app.processEvents()
         xtst.XTestFakeKeyEvent(display, code, 0, 0)
         x11.XFlush(display)
         time.sleep(0.2)
         slicer.app.processEvents()


     def execute(console, command):
         console.setCommandBuffer(command)
         key(console, 'Return')
         return {'command': command, 'buffer_after': str(console.commandBuffer)}


     def press_tab(console, label):
         console.setCommandBuffer(label)
         console.findChildren(qt.QTextEdit)[0].setFocus()
         slicer.app.processEvents()
         before = str(console.commandBuffer)
         key(console, 'Tab')
         return {'before': before, 'after': str(console.commandBuffer),
                 'visible_popups': [{'class': str(w.className()), 'size': [w.width, w.height]}
                                    for w in qt.QApplication.topLevelWidgets()
                                    if bool(w.visible) and ('Popup' in str(w.className()) or 'Completer' in str(w.className()))],
                 'image_saved': bool(console.grab().save(str(out / (label.replace('.', '_') + '.png'))))}


     try:
         slicer.util.setPythonConsoleVisible(True)
         console = slicer.util.pythonShell()
         record['input_editors'] = [str(editor.className()) for editor in console.findChildren(qt.QTextEdit)]
         slicer.util.mainWindow().raise_()
         slicer.util.mainWindow().activateWindow()
         record['console_methods'] = [name for name in dir(console) if any(part in name.lower() for part in ('command', 'complet', 'interpret'))]
         record['control_setup'] = execute(console, "qa_control = 'abc'")
         record['stage'] = 'before_control_tab'
         save()
         record['control'] = press_tab(console, 'qa_control.upp')
         record['stage'] = 'control_tab_completed'
         save()
         if case == '0321':
             slicer.util.selectModule('SegmentEditor')
             record['target_setup'] = execute(console, 'editorWidget = slicer.modules.segmenteditor.widgetRepresentation().self().editor')
             __main__.editorWidget = slicer.modules.segmenteditor.widgetRepresentation().self().editor
             record['target_class'] = str(__main__.editorWidget.className())
             prefix = 'editorWidget.'
         elif case == '0468':
             record['target_setup'] = execute(console, "line_node = slicer.mrmlScene.AddNewNodeByClass('vtkMRMLMarkupsLineNode')")
             __main__.line_node = slicer.mrmlScene.GetFirstNodeByClass('vtkMRMLMarkupsLineNode')
             record['target_class'] = __main__.line_node.GetClassName()
             prefix = 'line_node.'
         else:
             record['target_setup'] = execute(console, 'a = slicer.vtkOrientedImageData()')
             __main__.a = slicer.vtkOrientedImageData()
             record['target_class'] = __main__.a.GetClassName()
             prefix = 'a.'
         record['stage'] = 'before_target_tab'
         save()
         record['target'] = press_tab(console, prefix)
         record['stage'] = 'target_tab_completed'
         record['status'] = 'completed'
     except Exception as exc:
         record.update(status='test_error', error=repr(exc), traceback=traceback.format_exc())
     record['finished_at_epoch'] = time.time()
     save()
     slicer.util.exit(0)
     SLICER_QA_PY
     ```
     ````
  5. ````text
     Run the following commands, each starting a fresh application process:
     ```sh
     env SQA_CASE=0565 /opt/swe-gui/bin/slicer --python-script /tmp/slicer-qa/console-tab-target.py
     ```
     The script writes its inputs and results below /tmp/slicer-qa.
     ````

- Expected Behavior:
  Tab completion of an existing supported Slicer object leaves the application running.

- Basis for Expected Behavior:
  An ordinary string-method completion worked with the same console and Tab input before the target.

- Actual Behavior:
  Slicer exited abnormally with process code 1 during the target Tab; staged JSON remained at before_target_tab and the log showed a VTK GetCellTypesArray warning immediately before the abnormal exit. The target run exited abnormally with code 1 before completing the target Tab stage; the application log emitted a vtkStructuredGrid GetCellTypesArray deprecation warning immediately before the abnormal exit.

- Affected Workflow and User Impact:
  The tested console completion terminates the application before completion returns.

- Reproducibility:
  Consistently reproducible

### BUG-021: Ultrasound DICOM roundtrip loses voxel spacing and splits one volume into per-slice sequences

- Environment and Preconditions:
  3D Slicer 5.13.0 at source pin feb57a512b51d7eec11a1edb46e00897528e7aa9 on Ubuntu 22.04. Fixed-pin Slicer 5.13.0; 4x8x8 int16 volume with 0.21239 mm spacing on all axes, one patient/study hierarchy, local SQLite DICOM database.

- Steps to Reproduce:

  1. Exported the same synthetic scalar volume through Slicer's bundled DICOMScalarVolumePlugin as US and CT, indexed each output in a local ctkDICOMDatabase, and loaded each series through DICOMUtils.
  2. Exported four slices from one scalar volume as US DICOM with Slicer's bundled plugin, imported the four files into the local DICOM database as one series, and loaded that series through Slicer's DICOMUtils.
  3. Inspect the recorded target and matched control outputs listed in the evidence.
  4. ````text
     Reproduction script: use separate fresh Slicer processes for the commands in the stated order. Run on the task desktop with its normal DISPLAY and XAUTHORITY. Use Xvfb with software OpenGL; avoid an offscreen Qt backend for this GUI route. Requires the standard Qt QSQLITE driver at /usr/lib/x86_64-linux-gnu/qt5/plugins/sqldrivers/libqsqlite.so (Ubuntu libqt5sql5-sqlite) and the bundled CreateDICOMSeries CLI. The original execution loaded this dependency from an extracted Qt plugin tree. Install the standard libqt5sql5-sqlite package before running the DICOM script. Create the script with:
     ```sh
     mkdir -p /tmp/slicer-qa/tmp
     cat > /tmp/slicer-qa/dicom-us-roundtrip-0248-0249.py <<'SLICER_QA_PY'
     import json
     import time
     import traceback
     from pathlib import Path

     import ctk
     import numpy as np
     import slicer
     from DICOMLib import DICOMUtils
     from DICOMScalarVolumePlugin import DICOMScalarVolumePluginClass

     root = Path('/tmp/slicer-qa')
     out = root / 'tmp' / 'dicom-us-roundtrip-0248-0249'
     out.mkdir(parents=True, exist_ok=True)
     record = {
               'pin': 'feb57a512b51d7eec11a1edb46e00897528e7aa9',
               'started_at_epoch': time.time(), 'cases': {}}
     try:
         db = ctk.ctkDICOMDatabase()
         db.openDatabase(str(out / 'ctkDICOM.sql'))
         slicer.dicomDatabase = db
         if not db.isOpen:
             raise RuntimeError('Local DICOM database did not open')
         volume = slicer.mrmlScene.AddNewNodeByClass('vtkMRMLScalarVolumeNode', 'US source')
         voxels = np.arange(4 * 8 * 8, dtype=np.int16).reshape(4, 8, 8)
         slicer.util.updateVolumeFromArray(volume, voxels)
         volume.SetSpacing(0.21239, 0.21239, 0.21239)
         volume.CreateDefaultDisplayNodes()
         record['source_spacing'] = list(volume.GetSpacing())
         record['source_shape'] = list(voxels.shape)
         sh = slicer.mrmlScene.GetSubjectHierarchyNode()
         patient = sh.CreateSubjectItem(sh.GetSceneItemID(), 'SQA Patient')
         study = sh.CreateStudyItem(patient, 'SQA Study')
         item = sh.GetItemByDataNode(volume)
         sh.SetItemParent(item, study)
         plugin = DICOMScalarVolumePluginClass()
         known_series = set()
         for modality in ('US', 'CT'):
             case = record['cases'][modality] = {}
             exportables = plugin.examineForExport(item)
             case['exportable_count'] = len(exportables)
             for exportable in exportables:
                 exportable.directory = str(out / modality)
                 exportable.setTag('Modality', modality)
             case['export_error'] = str(plugin.export(exportables))
             case['files'] = [{'name': str(path.relative_to(out)), 'bytes': path.stat().st_size}
                              for path in (out / modality).rglob('*') if path.is_file()]
             case['import_success'] = bool(DICOMUtils.importDicom(str(out / modality), db))
             patients = list(db.patients())
             case['patient_count'] = len(patients)
             series = [uid for patient_uid in patients for study_uid in db.studiesForPatient(patient_uid)
                       for uid in db.seriesForStudy(study_uid)]
             new_series = [uid for uid in series if uid not in known_series]
             known_series.update(new_series)
             case['series_count'] = len(new_series)
             case['series_uids'] = new_series
             loaded_ids = DICOMUtils.loadSeriesByUID(new_series)
             case['loaded_nodes'] = [
                 {'id': node_id, 'class': slicer.mrmlScene.GetNodeByID(node_id).GetClassName(),
                  'spacing': list(slicer.mrmlScene.GetNodeByID(node_id).GetSpacing())
                  if slicer.mrmlScene.GetNodeByID(node_id).IsA('vtkMRMLVolumeNode') else None}
                 for node_id in loaded_ids]
         record['status'] = 'completed'
     except Exception as exc:
         record.update(status='test_error', error=repr(exc), traceback=traceback.format_exc())
     record['finished_at_epoch'] = time.time()
     (out / 'probe.json').write_text(json.dumps(record, indent=2) + '\n')
     slicer.util.exit(0)
     SLICER_QA_PY
     ```
     ````
  5. ````text
     Run the following commands, each starting a fresh application process:
     ```sh
     env QT_PLUGIN_PATH=/usr/lib/x86_64-linux-gnu/qt5/plugins /opt/swe-gui/bin/slicer --python-script /tmp/slicer-qa/dicom-us-roundtrip-0248-0249.py
     ```
     The script writes its inputs and results below /tmp/slicer-qa.
     ````

- Expected Behavior:
  Roundtripping one exported scalar volume preserves its spatial calibration and coherent volume organization.

- Basis for Expected Behavior:
  The same four-slice source exported as CT and loaded through the same local database returned one scalar volume with 0.21239 mm spacing.

- Actual Behavior:
  The US series imported successfully but yielded scalar-volume proxy nodes with 1.0 mm spacing on all axes, losing the source spacing. The one US series loaded as four Sequence nodes, four Sequence Browser nodes and four scalar-volume proxy nodes, one set for each slice.

- Affected Workflow and User Impact:
  The US roundtrip changes the voxel scale and yields four separately managed slice sequences instead of the original one volume.

- Reproducibility:
  Consistently reproducible

### BUG-022: Reloading an MRB leaves a segment referring to a missing custom terminology context

- Environment and Preconditions:
  3D Slicer 5.13.0 at source pin feb57a512b51d7eec11a1edb46e00897528e7aa9 on Ubuntu 22.04. The custom terminology context was loaded before saving and the segment held a terminology entry naming it; saveScene returned true for a 14393-byte MRB.

- Steps to Reproduce:

  1. Created a unique custom terminology JSON from the fixed build's bundled schema, loaded it through the real Terminologies logic, assigned its serialized entry to a segment, saved an MRB, then started a fresh fixed-pin Slicer process and loaded only that MRB.
  2. Inspect the recorded target and matched control outputs listed in the evidence.
  3. ````text
     Reproduction script: use separate fresh Slicer processes for the commands in the stated order. Run on the task desktop with its normal DISPLAY and XAUTHORITY. Use Xvfb with software OpenGL; avoid an offscreen Qt backend for this GUI route. Use the packaged ordinary terminology JSON as the custom-context input. The script loads it through the Terminologies logic and creates a new MRB. Create the script with:
     ```sh
     mkdir -p /tmp/slicer-qa/tmp
     cat > /tmp/slicer-qa/terminology-mrb-0314.py <<'SLICER_QA_PY'
     import json
     import os
     import time
     import traceback
     from pathlib import Path

     import slicer
     import vtk

     root = Path('/tmp/slicer-qa')
     out = root / 'tmp' / 'terminology-mrb-0314'
     out.mkdir(parents=True, exist_ok=True)
     phase = os.environ['SQA_PHASE']
     record = {
               'target_commit': 'feb57a512b51d7eec11a1edb46e00897528e7aa9',
               'phase': phase, 'started_at_epoch': time.time()}


     def names(logic):
         result = vtk.vtkStringArray()
         logic.GetLoadedTerminologyNames(result)
         return [result.GetValue(i) for i in range(result.GetNumberOfValues())]


     try:
         slicer.mrmlScene.Clear(0)
         logic = slicer.modules.terminologies.logic()
         custom_name = 'Sample custom anatomy'
         record['names_before'] = names(logic)
         if phase == 'create':
             original = Path('/opt/swe-gui/fixtures/slicer/custom-terms.term.json')
             data = json.loads(original.read_text())
             data['SegmentationCategoryTypeContextName'] = custom_name
             custom = out / 'custom-terms.term.json'
             custom.write_text(json.dumps(data, indent=2) + '\n')
             record['loaded_custom_name'] = logic.LoadTerminologyFromFile(str(custom))
             record['names_after_custom_load'] = names(logic)
             segment_node = slicer.mrmlScene.AddNewNodeByClass('vtkMRMLSegmentationNode', 'custom terminology segmentation')
             segment_node.CreateDefaultDisplayNodes()
             segment_id = segment_node.GetSegmentation().AddEmptySegment('segment-0314', 'custom bone')
             segment = segment_node.GetSegmentation().GetSegment(segment_id)
             entry = logic.SerializeTerminologyEntry(custom_name, '85756007', 'SCT', 'Tissue',
                                                     '51114001', 'SCT', 'Artery', '', '', '',
                                                     '', '', '', '', '', '', '')
             segment.SetTerminology(entry)
             record['segment_terminology_before_save'] = segment.GetTerminology()
             record['scene_saved'] = bool(slicer.util.saveScene(str(out / 'scene-0314.mrb')))
             record['scene_bytes'] = (out / 'scene-0314.mrb').stat().st_size if record['scene_saved'] else None
         else:
             record['scene_loaded'] = bool(slicer.util.loadScene(str(out / 'scene-0314.mrb')))
             record['names_after_scene_load'] = names(logic)
             segment_node = slicer.util.getNode('custom terminology segmentation')
             segment = segment_node.GetSegmentation().GetSegment('segment-0314')
             record['segment_terminology_after_load'] = segment.GetTerminology()
             record['custom_name_available'] = custom_name in record['names_after_scene_load']
         record['status'] = 'completed'
     except Exception as exc:
         record.update(status='test_error', error=repr(exc), traceback=traceback.format_exc())
     record['finished_at_epoch'] = time.time()
     (out / (phase + '.json')).write_text(json.dumps(record, indent=2) + '\n')
     slicer.util.exit(0)
     SLICER_QA_PY
     ```
     ````
  4. ````text
     Run the following commands, each starting a fresh application process:
     ```sh
     env SQA_PHASE=create /opt/swe-gui/bin/slicer --python-script /tmp/slicer-qa/terminology-mrb-0314.py
     env SQA_PHASE=reload /opt/swe-gui/bin/slicer --python-script /tmp/slicer-qa/terminology-mrb-0314.py
     ```
     The script writes its inputs and results below /tmp/slicer-qa.
     ````

- Expected Behavior:
  A scene bundle retains the custom terminology needed to interpret its saved segment entry, or identifies its missing dependency.

- Basis for Expected Behavior:
  The custom context was loaded and listed before save; after a fresh-process MRB load the entry still references it but the context is missing and its JSON is absent from the bundle.

- Actual Behavior:
  After loading only the MRB in the fresh process, the segment's terminology string still named the custom context but GetLoadedTerminologyNames lacked that context. The MRB contained MRML and segmentation NRRD only, not the JSON definition.

- Affected Workflow and User Impact:
  The loaded scene cannot resolve its saved custom terminology context without separately restoring the definition.

- Reproducibility:
  Consistently reproducible

### BUG-023: A color legend created after Four-Up to six-view switching is absent from slice views

- Environment and Preconditions:
  3D Slicer 5.13.0 at source pin feb57a512b51d7eec11a1edb46e00897528e7aa9 on Ubuntu 22.04. Explicit Four-Up layout before the switch; six Three-over-three slice views each bound to the same visible synthetic scalar volume; legend display node Visibility=true; and 1920x1200 Xvfb in matched runs.

- Steps to Reproduce:

  1. In fixed-pin Slicer, explicitly established Four-Up, switched to Three-over-three, then created and displayed the same scalar volume and enabled its real Colors-module default color legend. Compared with direct Three-over-three setup, a fresh process whose initial layout was 0, and the source workaround that enables SliceVisible on each slice before creating the legend.
  2. Inspect the recorded target and matched control outputs listed in the evidence.
  3. Use the four scripts below for the target, direct-six-view control, SliceVisible workaround and initial-layout-0 control. Each uses a new process, the task desktop DISPLAY/XAUTHORITY, software OpenGL, and a writable /tmp/slicer-qa directory. Set Xvfb to 1920 by 1200.
  4. ````text
     Prepare and run the target phase in a fresh Slicer process:
     ```sh
     mkdir -p /tmp/slicer-qa/tmp
     cat > /tmp/slicer-qa/legend-0327-target.py <<'SLICER_QA_PY'
     import json
     import os
     import time
     import traceback
     from pathlib import Path

     import numpy as np
     import slicer


     phase = os.environ.get('SQA_PHASE', 'target')
     out = Path('/tmp/slicer-qa') / 'tmp' / 'legend-0327' / phase
     out.mkdir(parents=True, exist_ok=True)
     record = {
         'phase': phase,
         'target_commit': 'feb57a512b51d7eec11a1edb46e00897528e7aa9',
         'started_at_epoch': time.time(),
     }
     try:
         slicer.mrmlScene.Clear(0)
         layout = slicer.app.layoutManager()
         layout.setLayout(slicer.vtkMRMLLayoutNode.SlicerLayoutFourUpView if phase == 'target' else slicer.vtkMRMLLayoutNode.SlicerLayoutThreeOverThreeView)
         record['initial_names'] = list(layout.sliceViewNames())
         if phase == 'target':
             layout.setLayout(slicer.vtkMRMLLayoutNode.SlicerLayoutThreeOverThreeView)
         volume = slicer.mrmlScene.AddNewNodeByClass('vtkMRMLScalarVolumeNode', 'legend volume')
         slicer.util.updateVolumeFromArray(volume, np.arange(64 * 64 * 4, dtype=np.int16).reshape(4, 64, 64))
         volume.CreateDefaultDisplayNodes()
         slicer.util.setSliceViewerLayers(background=volume)
         slicer.app.processEvents()
         record['after_load_names'] = list(layout.sliceViewNames())
         slicer.util.setSliceViewerLayers(background=volume)
         slicer.app.processEvents()
         legend = slicer.modules.colors.logic().AddDefaultColorLegendDisplayNode(volume)
         legend.SetVisibility(True)
         slicer.app.processEvents()
         record['legend'] = {
             'id': legend.GetID(), 'visible': bool(legend.GetVisibility()),
             'view_ids': [legend.GetNthViewNodeID(i) for i in range(legend.GetNumberOfViewNodeIDs())],
             'title_text': legend.GetTitleText(),
         }
         record['views'] = {}
         for name in layout.sliceViewNames():
             widget = layout.sliceWidget(name)
             node = widget.mrmlSliceNode()
             image_path = out / (str(name) + '.png')
             record['views'][str(name)] = {
                 'id': node.GetID(),
                 'slice_visible': bool(node.GetSliceVisible()),
                 'background_id': widget.sliceLogic().GetSliceCompositeNode().GetBackgroundVolumeID(),
                 'image_saved': bool(widget.sliceView().grab().save(str(image_path))),
             }
         record['status'] = 'completed'
     except Exception as exc:
         record.update(status='test_error', error=repr(exc), traceback=traceback.format_exc())
     record['finished_at_epoch'] = time.time()
     (out / 'probe.json').write_text(json.dumps(record, indent=2) + '\n')
     slicer.util.exit(0)
     SLICER_QA_PY
     env SQA_PHASE=target /opt/swe-gui/bin/slicer --python-script /tmp/slicer-qa/legend-0327-target.py
     ```
     ````
  5. ````text
     Prepare and run the control phase in a fresh Slicer process:
     ```sh
     mkdir -p /tmp/slicer-qa/tmp
     cat > /tmp/slicer-qa/legend-0327-control.py <<'SLICER_QA_PY'
     import json
     import os
     import time
     import traceback
     from pathlib import Path

     import numpy as np
     import slicer


     phase = os.environ.get('SQA_PHASE', 'target')
     out = Path('/tmp/slicer-qa') / 'tmp' / 'legend-0327' / phase
     out.mkdir(parents=True, exist_ok=True)
     record = {
         'phase': phase,
         'target_commit': 'feb57a512b51d7eec11a1edb46e00897528e7aa9',
         'started_at_epoch': time.time(),
     }
     try:
         slicer.mrmlScene.Clear(0)
         layout = slicer.app.layoutManager()
         layout.setLayout(slicer.vtkMRMLLayoutNode.SlicerLayoutFourUpView if phase == 'target' else slicer.vtkMRMLLayoutNode.SlicerLayoutThreeOverThreeView)
         volume = slicer.mrmlScene.AddNewNodeByClass('vtkMRMLScalarVolumeNode', 'legend volume')
         slicer.util.updateVolumeFromArray(volume, np.arange(64 * 64 * 4, dtype=np.int16).reshape(4, 64, 64))
         volume.CreateDefaultDisplayNodes()
         slicer.util.setSliceViewerLayers(background=volume)
         slicer.app.processEvents()
         record['four_up_names'] = list(layout.sliceViewNames())
         if phase == 'target':
             layout.setLayout(slicer.vtkMRMLLayoutNode.SlicerLayoutThreeOverThreeView)
         slicer.util.setSliceViewerLayers(background=volume)
         slicer.app.processEvents()
         legend = slicer.modules.colors.logic().AddDefaultColorLegendDisplayNode(volume)
         legend.SetVisibility(True)
         slicer.app.processEvents()
         record['legend'] = {
             'id': legend.GetID(), 'visible': bool(legend.GetVisibility()),
             'view_ids': [legend.GetNthViewNodeID(i) for i in range(legend.GetNumberOfViewNodeIDs())],
             'title_text': legend.GetTitleText(),
         }
         record['views'] = {}
         for name in layout.sliceViewNames():
             widget = layout.sliceWidget(name)
             node = widget.mrmlSliceNode()
             image_path = out / (str(name) + '.png')
             record['views'][str(name)] = {
                 'id': node.GetID(),
                 'slice_visible': bool(node.GetSliceVisible()),
                 'background_id': widget.sliceLogic().GetSliceCompositeNode().GetBackgroundVolumeID(),
                 'image_saved': bool(widget.sliceView().grab().save(str(image_path))),
             }
         record['status'] = 'completed'
     except Exception as exc:
         record.update(status='test_error', error=repr(exc), traceback=traceback.format_exc())
     record['finished_at_epoch'] = time.time()
     (out / 'probe.json').write_text(json.dumps(record, indent=2) + '\n')
     slicer.util.exit(0)
     SLICER_QA_PY
     env SQA_PHASE=control /opt/swe-gui/bin/slicer --python-script /tmp/slicer-qa/legend-0327-control.py
     ```
     ````
  6. ````text
     Prepare and run the workaround phase in a fresh Slicer process:
     ```sh
     mkdir -p /tmp/slicer-qa/tmp
     cat > /tmp/slicer-qa/legend-0327-workaround.py <<'SLICER_QA_PY'
     import json
     import os
     import time
     import traceback
     from pathlib import Path

     import numpy as np
     import slicer


     phase = os.environ.get('SQA_PHASE', 'target')
     out = Path('/tmp/slicer-qa') / 'tmp' / 'legend-0327' / phase
     out.mkdir(parents=True, exist_ok=True)
     record = {
         'phase': phase,
         'target_commit': 'feb57a512b51d7eec11a1edb46e00897528e7aa9',
         'started_at_epoch': time.time(),
     }
     try:
         slicer.mrmlScene.Clear(0)
         layout = slicer.app.layoutManager()
         layout.setLayout(slicer.vtkMRMLLayoutNode.SlicerLayoutFourUpView if phase in ('target', 'workaround') else slicer.vtkMRMLLayoutNode.SlicerLayoutThreeOverThreeView)
         record['initial_names'] = list(layout.sliceViewNames())
         if phase in ('target', 'workaround'):
             layout.setLayout(slicer.vtkMRMLLayoutNode.SlicerLayoutThreeOverThreeView)
         volume = slicer.mrmlScene.AddNewNodeByClass('vtkMRMLScalarVolumeNode', 'legend volume')
         slicer.util.updateVolumeFromArray(volume, np.arange(64 * 64 * 4, dtype=np.int16).reshape(4, 64, 64))
         volume.CreateDefaultDisplayNodes()
         slicer.util.setSliceViewerLayers(background=volume)
         slicer.app.processEvents()
         record['after_load_names'] = list(layout.sliceViewNames())
         slicer.util.setSliceViewerLayers(background=volume)
         slicer.app.processEvents()
         if phase == 'workaround':
             for name in layout.sliceViewNames():
                 layout.sliceWidget(name).mrmlSliceNode().SetSliceVisible(True)
         legend = slicer.modules.colors.logic().AddDefaultColorLegendDisplayNode(volume)
         legend.SetVisibility(True)
         slicer.app.processEvents()
         record['legend'] = {
             'id': legend.GetID(), 'visible': bool(legend.GetVisibility()),
             'view_ids': [legend.GetNthViewNodeID(i) for i in range(legend.GetNumberOfViewNodeIDs())],
             'title_text': legend.GetTitleText(),
         }
         record['views'] = {}
         for name in layout.sliceViewNames():
             widget = layout.sliceWidget(name)
             node = widget.mrmlSliceNode()
             image_path = out / (str(name) + '.png')
             record['views'][str(name)] = {
                 'id': node.GetID(),
                 'slice_visible': bool(node.GetSliceVisible()),
                 'background_id': widget.sliceLogic().GetSliceCompositeNode().GetBackgroundVolumeID(),
                 'image_saved': bool(widget.sliceView().grab().save(str(image_path))),
             }
         record['status'] = 'completed'
     except Exception as exc:
         record.update(status='test_error', error=repr(exc), traceback=traceback.format_exc())
     record['finished_at_epoch'] = time.time()
     (out / 'probe.json').write_text(json.dumps(record, indent=2) + '\n')
     slicer.util.exit(0)
     SLICER_QA_PY
     env SQA_PHASE=workaround /opt/swe-gui/bin/slicer --python-script /tmp/slicer-qa/legend-0327-workaround.py
     ```
     ````
  7. ````text
     Prepare and run the source_fresh phase in a fresh Slicer process:
     ```sh
     mkdir -p /tmp/slicer-qa/tmp
     cat > /tmp/slicer-qa/legend-0327-source_fresh.py <<'SLICER_QA_PY'
     import json
     import os
     import time
     import traceback
     from pathlib import Path

     import numpy as np
     import slicer


     phase = os.environ.get('SQA_PHASE', 'target')
     out = Path('/tmp/slicer-qa') / 'tmp' / 'legend-0327' / phase
     out.mkdir(parents=True, exist_ok=True)
     record = {
         'phase': phase,
         'target_commit': 'feb57a512b51d7eec11a1edb46e00897528e7aa9',
         'started_at_epoch': time.time(),
     }
     try:
         if phase != 'source_fresh':
             slicer.mrmlScene.Clear(0)
         layout = slicer.app.layoutManager()
         record['startup_layout'] = layout.layout
         if phase != 'source_fresh':
             record['startup_names'] = list(layout.sliceViewNames())
         if phase not in ('source_exact', 'source_fresh'):
             layout.setLayout(slicer.vtkMRMLLayoutNode.SlicerLayoutFourUpView if phase in ('target', 'workaround') else slicer.vtkMRMLLayoutNode.SlicerLayoutThreeOverThreeView)
         if phase != 'source_fresh':
             record['initial_names'] = list(layout.sliceViewNames())
         if phase in ('target', 'workaround', 'source_exact', 'source_fresh'):
             layout.setLayout(slicer.vtkMRMLLayoutNode.SlicerLayoutThreeOverThreeView)
         volume = slicer.mrmlScene.AddNewNodeByClass('vtkMRMLScalarVolumeNode', 'legend volume')
         slicer.util.updateVolumeFromArray(volume, np.arange(64 * 64 * 4, dtype=np.int16).reshape(4, 64, 64))
         volume.CreateDefaultDisplayNodes()
         slicer.util.setSliceViewerLayers(background=volume)
         slicer.app.processEvents()
         record['after_load_names'] = list(layout.sliceViewNames())
         slicer.util.setSliceViewerLayers(background=volume)
         slicer.app.processEvents()
         if phase == 'workaround':
             for name in layout.sliceViewNames():
                 layout.sliceWidget(name).mrmlSliceNode().SetSliceVisible(True)
         legend = slicer.modules.colors.logic().AddDefaultColorLegendDisplayNode(volume)
         legend.SetVisibility(True)
         slicer.app.processEvents()
         record['legend'] = {
             'id': legend.GetID(), 'visible': bool(legend.GetVisibility()),
             'view_ids': [legend.GetNthViewNodeID(i) for i in range(legend.GetNumberOfViewNodeIDs())],
             'title_text': legend.GetTitleText(),
         }
         record['views'] = {}
         for name in layout.sliceViewNames():
             widget = layout.sliceWidget(name)
             node = widget.mrmlSliceNode()
             image_path = out / (str(name) + '.png')
             record['views'][str(name)] = {
                 'id': node.GetID(),
                 'slice_visible': bool(node.GetSliceVisible()),
                 'background_id': widget.sliceLogic().GetSliceCompositeNode().GetBackgroundVolumeID(),
                 'image_saved': bool(widget.sliceView().grab().save(str(image_path))),
             }
         record['status'] = 'completed'
     except Exception as exc:
         record.update(status='test_error', error=repr(exc), traceback=traceback.format_exc())
     record['finished_at_epoch'] = time.time()
     (out / 'probe.json').write_text(json.dumps(record, indent=2) + '\n')
     slicer.util.exit(0)
     SLICER_QA_PY
     env SQA_PHASE=source_fresh /opt/swe-gui/bin/slicer --python-script /tmp/slicer-qa/legend-0327-source_fresh.py
     ```
     ````

- Expected Behavior:
  A newly created, enabled legend appears in slice views that show its associated scalar volume after the layout switch.

- Basis for Expected Behavior:
  Direct six-view startup and enabling the documented SliceVisible workaround display the legend for the same volume.

- Actual Behavior:
  After the Four-Up-to-Three-over-three switch, the legend was missing from Red, Red+ and other captured slices even though the legend node was visible and each slice had the volume as background.

- Affected Workflow and User Impact:
  The newly created color legend is absent in the tested layout sequence, leaving the displayed scalar values without that legend.

- Reproducibility:
  Consistently reproducible

### BUG-024: A solid mesh cross-section renders only its boundary in the slice view

- Environment and Preconditions:
  3D Slicer 5.13.0 at source pin feb57a512b51d7eec11a1edb46e00897528e7aa9 on Ubuntu 22.04. Fixed-pin Slicer 5.13.0 with a 25x25x25 vtkRTAnalyticSource tetrahedral grid and 2D model visibility enabled.

- Steps to Reproduce:

  1. Rendered a 69,120-cell tetrahedral grid on Red slice at z=0.5 and 1.5, changed opacity, and compared a surface model in the same view.
  2. Inspect the recorded target and matched control outputs listed in the evidence.
  3. ````text
     Reproduction script: use separate fresh Slicer processes for the commands in the stated order. Run on the task desktop with its normal DISPLAY and XAUTHORITY. Use Xvfb with software OpenGL; avoid an offscreen Qt backend for this GUI route. Create the script with:
     ```sh
     mkdir -p /tmp/slicer-qa/tmp
     cat > /tmp/slicer-qa/volumetric_mesh_slice.py <<'SLICER_QA_PY'
     """Probe volumetric mesh slicing behavior in Slicer."""

     import datetime
     import json
     import os
     from pathlib import Path
     import traceback

     import slicer
     import vtk


     output_dir = Path(os.environ.get("SQA_OUTPUT_DIR", "/home/qa/output/verification/volumetric-mesh-slice"))
     record = {
         "target_pin": "feb57a512b51d7eec11a1edb46e00897528e7aa9",
         "observed_at": datetime.datetime.now(datetime.timezone.utc).isoformat(),
         "geometry": "vtkRTAnalyticSource extent [-12,12] on all axes, then vtkDataSetTriangleFilter",
         "stages": [],
     }


     def write_mesh(path, mesh, writer_class):
         writer = writer_class()
         writer.SetFileName(str(path))
         writer.SetInputData(mesh)
         if writer.Write() != 1 or not path.is_file():
             raise RuntimeError(f"Could not preserve mesh fixture: {path}")


     def direct_cut_polygons(mesh, z):
         plane = vtk.vtkPlane()
         plane.SetOrigin(0, 0, z)
         plane.SetNormal(0, 0, 1)
         cutter = vtk.vtkCutter()
         cutter.SetInputData(mesh)
         cutter.SetCutFunction(plane)
         cutter.Update()
         return cutter.GetOutput().GetNumberOfPolys()


     def add_model(mesh, name):
         node = slicer.mrmlScene.AddNewNodeByClass("vtkMRMLModelNode", name)
         node.SetAndObserveMesh(mesh)
         node.CreateDefaultDisplayNodes()
         display = node.GetDisplayNode()
         if display is None:
             raise RuntimeError(f"No display node for {name}")
         display.SetVisibility(True)
         display.SetVisibility2D(True)
         display.SetColor(0.0, 0.8, 0.2)
         return node, display


     def capture(name, model_name, slice_node, slice_view):
         slicer.app.processEvents()
         render_window = slice_view.renderWindow()
         render_window.Render()
         renderer = render_window.GetRenderers().GetFirstRenderer()
         actors = renderer.GetActors2D()
         actors.InitTraversal()
         actor_results = []
         while True:
             actor = actors.GetNextActor2D()
             if actor is None:
                 break
             mapper = vtk.vtkPolyDataMapper2D.SafeDownCast(actor.GetMapper())
             if mapper is None:
                 continue
             algorithm = mapper.GetInputAlgorithm()
             if algorithm is not None:
                 algorithm.Update()
             mesh = mapper.GetInput()
             actor_results.append({
                 "visible": bool(actor.GetVisibility()),
                 "polygons": mesh.GetNumberOfPolys() if mesh is not None else None,
                 "lines": mesh.GetNumberOfLines() if mesh is not None else None,
             })
         screenshot = output_dir / f"{name}.png"
         if not slice_view.grab().save(str(screenshot), "PNG"):
             raise RuntimeError(f"Could not capture {screenshot}")
         record["stages"].append({
             "name": name,
             "model": model_name,
             "slice_offset": slice_node.GetSliceOffset(),
             "field_of_view": list(slice_node.GetFieldOfView()),
             "actors_2d": actor_results,
             "screenshot": str(screenshot),
             "screenshot_bytes": screenshot.stat().st_size,
         })


     try:
         output_dir.mkdir(parents=True, exist_ok=True)
         slicer.mrmlScene.Clear(0)
         layout = slicer.app.layoutManager()
         layout.setLayout(slicer.vtkMRMLLayoutNode.SlicerLayoutOneUpRedSliceView)
         red = layout.sliceWidget("Red")
         slice_node = red.mrmlSliceNode()
         slice_node.SetFieldOfView(50.0, 50.0, 1.0)
         slice_node.UpdateMatrices()
         slice_view = red.sliceView()

         source = vtk.vtkRTAnalyticSource()
         source.SetWholeExtent(-12, 12, -12, 12, -12, 12)
         tetrahedra = vtk.vtkDataSetTriangleFilter()
         tetrahedra.SetInputConnection(source.GetOutputPort())
         tetrahedra.Update()
         grid = tetrahedra.GetOutput()
         record["tetrahedron_cell_count"] = grid.GetNumberOfCells()
         record["mesh_class"] = grid.GetClassName()
         if grid.GetNumberOfCells() < 1000:
             raise RuntimeError("Fixture did not reach the many-cell locator precondition")
         write_mesh(output_dir / "target-tetrahedra.vtu", grid, vtk.vtkXMLUnstructuredGridWriter)

         surface_filter = vtk.vtkDataSetSurfaceFilter()
         surface_filter.SetInputData(grid)
         surface_filter.Update()
         surface = surface_filter.GetOutput()
         write_mesh(output_dir / "control-surface.vtp", surface, vtk.vtkXMLPolyDataWriter)
         record["control_surface_polygon_count"] = surface.GetNumberOfPolys()
         record["direct_full_mesh_cut_polygons"] = {
             "z_0_5": direct_cut_polygons(grid, 0.5),
             "z_1_5": direct_cut_polygons(grid, 1.5),
         }

         target, target_display = add_model(grid, "SQA volumetric mesh target")
         slice_node.SetSliceOffset(0.5)
         capture("target-initial", target.GetName(), slice_node, slice_view)
         target_display.SetOpacity(0.8)
         target_display.SetOpacity(0.5)
         capture("target-after-display-update", target.GetName(), slice_node, slice_view)
         slice_node.SetSliceOffset(1.5)
         capture("target-after-slice-move", target.GetName(), slice_node, slice_view)

         target_display.SetVisibility(False)
         control, _ = add_model(surface, "SQA surface model control")
         slice_node.SetSliceOffset(0.5)
         capture("surface-control", control.GetName(), slice_node, slice_view)
         record["status"] = "completed"
     except Exception as exc:
         record.update(status="driver_error", error=repr(exc), traceback=traceback.format_exc())
     finally:
         record["finished_at"] = datetime.datetime.now(datetime.timezone.utc).isoformat()
         if output_dir.is_dir():
             (output_dir / "result.json").write_text(
                 json.dumps(record, indent=2, sort_keys=True) + "\n", encoding="utf-8"
             )
         slicer.util.exit(0 if record["status"] == "completed" else 2)
     SLICER_QA_PY
     ```
     ````
  4. ````text
     Run the following commands, each starting a fresh application process:
     ```sh
     env SQA_OUTPUT_DIR=/tmp/slicer-qa/mesh-output /opt/swe-gui/bin/slicer --python-script /tmp/slicer-qa/volumetric_mesh_slice.py
     ```
     The script writes its inputs and results below /tmp/slicer-qa.
     ````

- Expected Behavior:
  The filled cross-section of the supplied volumetric mesh displays the interior area.

- Basis for Expected Behavior:
  A direct cutter of the identical solid grid produced 3456 polygons, while the actual Slicer slice actor contained 192 lines and no polygons. The source PR 9535 regression test explicitly requires polygons after display changes and slice movement for volumetric cells; source notes are cited only for this expected behavior, not as runtime evidence.

- Actual Behavior:
  The target slice actor had 192 lines and zero polygons; the direct grid cutter had 3,456 polygons at each offset.

- Affected Workflow and User Impact:
  The tested solid mesh cannot be inspected as a filled cross-section through this slice display route.

- Reproducibility:
  Consistently reproducible

### BUG-025: Hardening a nonlinear transform chain changes mapped world coordinates

- Environment and Preconditions:
  3D Slicer 5.13.0 at source pin feb57a512b51d7eec11a1edb46e00897528e7aa9 on Ubuntu 22.04. Fixed-pin Slicer 5.13.0; two thin-plate spline and linear transforms in a parent chain, with a corresponding linear control chain.

- Steps to Reproduce:

  1. Hardened the innermost transform node under a three-node composite nonlinear parent chain and compared 64 mapped points before and after; repeated with an all-linear chain.
  2. Inspect the recorded target and matched control outputs listed in the evidence.
  3. ````text
     Reproduction script: use separate fresh Slicer processes for the commands in the stated order. Run on the task desktop with its normal DISPLAY and XAUTHORITY. Use Xvfb with software OpenGL; avoid an offscreen Qt backend for this GUI route. Create the script with:
     ```sh
     mkdir -p /tmp/slicer-qa/tmp
     cat > /tmp/slicer-qa/transform_hardening_chain.py <<'SLICER_QA_PY'
     """Probe nonlinear transform hardening behavior in Slicer."""

     import datetime
     import json
     import math
     import os
     from pathlib import Path
     import traceback

     import slicer
     import vtk


     output_dir = Path(os.environ.get("SQA_OUTPUT_DIR", "/home/qa/output/verification/transform-hardening-chain"))
     record = {
         "target_pin": "feb57a512b51d7eec11a1edb46e00897528e7aa9",
         "observed_at": datetime.datetime.now(datetime.timezone.utc).isoformat(),
         "cases": [],
     }


     def linear_transform(seed):
         transform = vtk.vtkTransform()
         transform.Translate(5.0, -3.0 * seed, 2.0)
         transform.RotateWXYZ(10.0 + 5.0 * seed, 1.0, seed, 2.0)
         return transform


     def displacement(point, seed):
         x, y, z = point
         return (
             4.0 * math.sin(y / 25.0 + seed),
             4.0 * math.cos(z / 30.0 + 2.0 * seed),
             4.0 * math.sin(x / 20.0 + 3.0 * seed),
         )


     def thin_plate_spline(seed):
         source = vtk.vtkPoints()
         target = vtk.vtkPoints()
         for x in range(-60, 61, 40):
             for y in range(-60, 61, 40):
                 for z in range(-60, 61, 40):
                     point = (float(x), float(y), float(z))
                     delta = displacement(point, seed)
                     source.InsertNextPoint(*point)
                     target.InsertNextPoint(*(point[i] + delta[i] for i in range(3)))
         transform = vtk.vtkThinPlateSplineTransform()
         transform.SetBasisToR()
         transform.SetSourceLandmarks(source)
         transform.SetTargetLandmarks(target)
         return transform


     def test_points():
         return [
             (x + 0.3 * y, y - 0.2 * z, z + 0.1 * x)
             for x in (-30.0, -10.0, 10.0, 30.0)
             for y in (-30.0, -10.0, 10.0, 30.0)
             for z in (-30.0, -10.0, 10.0, 30.0)
         ]


     def mapped_points(node, method_name, points):
         transform = vtk.vtkGeneralTransform()
         getattr(node, method_name)(transform)
         return [list(transform.TransformPoint(point)) for point in points]


     def largest_delta(before, after):
         return max(math.dist(a, b) for a, b in zip(before, after))


     def run_case(name, nonlinear):
         slicer.mrmlScene.Clear(0)
         nodes = [
             slicer.mrmlScene.AddNewNodeByClass("vtkMRMLTransformNode", f"SQA {name} {index}")
             for index in range(3)
         ]
         if nonlinear:
             first = vtk.vtkGeneralTransform()
             first.PreMultiply()
             first.Concatenate(thin_plate_spline(0))
             first.Concatenate(linear_transform(0))
             middle = vtk.vtkGeneralTransform()
             middle.PreMultiply()
             middle.Concatenate(thin_plate_spline(1))
             middle.Concatenate(linear_transform(2))
         else:
             first = linear_transform(0)
             middle = linear_transform(1)
         outer = linear_transform(3)
         for node, transform in zip(nodes, (first, middle, outer)):
             node.SetAndObserveTransformToParent(transform)
         nodes[0].SetAndObserveTransformNodeID(nodes[1].GetID())
         nodes[1].SetAndObserveTransformNodeID(nodes[2].GetID())

         points = test_points()
         case = {
             "name": name,
             "nonlinear_composite_parent": nonlinear,
             "first_transform_class": first.GetClassName(),
             "node_ids": [node.GetID() for node in nodes],
             "parent_ids_before": [node.GetTransformNodeID() for node in nodes],
             "input_points": points,
             "to_world_before": mapped_points(nodes[0], "GetTransformToWorld", points),
             "from_world_before": mapped_points(nodes[0], "GetTransformFromWorld", points),
             "own_transform_before": [list(first.TransformPoint(point)) for point in points],
         }
         case["harden_return"] = bool(nodes[0].HardenTransform())
         case["parent_after"] = nodes[0].GetTransformNodeID()
         case["to_world_after"] = mapped_points(nodes[0], "GetTransformToWorld", points)
         case["from_world_after"] = mapped_points(nodes[0], "GetTransformFromWorld", points)
         case["own_transform_after"] = [list(first.TransformPoint(point)) for point in points]
         case["max_to_world_delta_mm"] = largest_delta(case["to_world_before"], case["to_world_after"])
         case["max_from_world_delta_mm"] = largest_delta(case["from_world_before"], case["from_world_after"])
         case["max_caller_owned_delta_mm"] = largest_delta(case["own_transform_before"], case["own_transform_after"])
         if not case["harden_return"] or case["parent_after"]:
             raise RuntimeError(f"HardenTransform did not complete for {name}")
         record["cases"].append(case)


     try:
         output_dir.mkdir(parents=True, exist_ok=True)
         run_case("nonlinear-composite-chain", nonlinear=True)
         run_case("all-linear-control", nonlinear=False)
         record["status"] = "completed"
     except Exception as exc:
         record.update(status="driver_error", error=repr(exc), traceback=traceback.format_exc())
     finally:
         record["finished_at"] = datetime.datetime.now(datetime.timezone.utc).isoformat()
         if output_dir.is_dir():
             (output_dir / "result.json").write_text(
                 json.dumps(record, indent=2, sort_keys=True) + "\n", encoding="utf-8"
             )
         slicer.util.exit(0 if record["status"] == "completed" else 2)
     SLICER_QA_PY
     ```
     ````
  4. ````text
     Run the following commands, each starting a fresh application process:
     ```sh
     env SQA_OUTPUT_DIR=/tmp/slicer-qa/transform-chain-output /opt/swe-gui/bin/slicer --python-script /tmp/slicer-qa/transform_hardening_chain.py
     ```
     The script writes its inputs and results below /tmp/slicer-qa.
     ````

- Expected Behavior:
  Hardening a transform preserves the transformed geometry while removing the parent link.

- Basis for Expected Behavior:
  The same hardening operation preserves world coordinates in the linear control; nonlinear target shifts them despite returning true.

- Actual Behavior:
  HardenTransform returned true and removed the parent link, but mapped world coordinates changed by up to 2.0005 mm and inverse coordinates by up to 2.2737 mm.

- Affected Workflow and User Impact:
  Geometry moves by up to 2.0005 mm during the tested hardening operation.

- Reproducibility:
  Consistently reproducible
