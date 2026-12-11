# Bug QA Report

## Basic Information

- Software Under Test: Natron
- Software Version: Natron 2.6, fixed source build at f605382aa1daa41af761fadbbdb68f9b65ad9554
- Shared Test Environment: Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic x86_64, GNOME/Xorg at 1920x1080, Natron 2.6 fixed source build. The guest system timezone was observed as Asia/Hong_Kong (HKT +0800); desktop-session timezone was not directly sampled and is unknown. Driver commands used TZ=UTC.

## Bug List

### BUG-001: Keyed Roto item is absent from the Dope Sheet

- Environment and Preconditions:
  The native other-project.ntp project contained a GardenMask Roto node with a named GardenSquare item. Its Roto Properties panel showed two spline keys, saved at frames 1 and 67.

- Steps to Reproduce:
  1. Select GardenMask and GardenSquare in Properties.
  2. Open the Dope Sheet and inspect its item hierarchy.
  3. Set a key on Merge1 Mix through its Properties context menu, then inspect the same Dope Sheet as a control.

- Expected Behavior:
  The named keyed Roto item appears in the Dope Sheet hierarchy for timeline inspection.

- Basis for Expected Behavior:
  The Roto Properties panel and saved project show an animated item; the Dope Sheet is the application timeline view for animated items, and a keyed Merge Mix parameter appears there in the same session.

- Actual Behavior:
  The Dope Sheet listed Merge1 > Mix after the control key was set, but no GardenMask or GardenSquare row appeared. The Roto Properties panel and saved project still showed the two spline keys.

- Affected Workflow and User Impact:
  The named Roto item could not be located for timeline inspection in this Dope Sheet view.

- Reproducibility:
  Consistently reproducible

### BUG-002: Sorting the Open File dialog empties its project list

- Environment and Preconditions:
  Natron Open File was pointed at /home/qa/output/verification with the *.ntp filter. It listed graph-test.ntp and other-project.ntp, and both files remained on disk. The executable is linked to the assigned source pin through the saved build and archived-executable receipts; its embedded version text names d9dcaf1cf836b8f4cd15b2ed13e01b82c834dbe2, and no contemporaneous process-executable hash was captured for this screenshot sequence.

- Steps to Reproduce:
  1. Open the project file dialog at /home/qa/output/verification with filter *.ntp and observe graph-test.ntp and other-project.ntp.
  2. Click the Name column header at the recorded position 945,404; inspect the list after the recorded 0.5-second wait.
  3. Dismiss the dialog, reopen it, click Name again, and inspect the list after the recorded 2-second wait.
  4. Read the saved version-probe file listing to confirm that both named .ntp files were still present on disk.

- Expected Behavior:
  The two entries remain visible and reorder by the selected Name sort direction.

- Basis for Expected Behavior:
  The Name header is a sort control; the unchanged directory and *.ntp filter had just listed both existing matching files. The same-dialog pre-action control supports the expected visible entries. The recovered full body of issue #816 explicitly expects a column-header click to sort the listing, although its report concerns Windows 10 and Natron 2.4.3 rather than this fixed Ubuntu build.

- Actual Behavior:
  The first post-sort screenshot shows an empty list after a recorded 0.5-second wait. A later screenshot is also empty after reopening and another Name-header click followed by 2 seconds. All three screenshots show the same directory and *.ntp filter; the saved file listing still contains both .ntp files. The later screenshot does not isolate reopening without a second sort click.

- Affected Workflow and User Impact:
  Neither existing project could be selected from that file list after requesting a sort.

- Reproducibility:
  Consistently reproducible

### BUG-003: Clicking a Dope Sheet hierarchy item exits Natron

- Environment and Preconditions:
  Pinned Natron 2.6 was running on the Ubuntu 22.04 GNOME/Xorg desktop. The garden.ntp graph had a Merge1 node. Its Mix value was 1.0; Set Key was invoked from the Mix context menu at frame 1. The Dope Sheet then visibly listed Merge1 and its Mix child.

- Steps to Reproduce:
  1. Open garden.ntp in the fixed Natron 2.6 desktop build.
  2. At frame 1, right-click Merge1 Mix and choose Set Key.
  3. Open the Dope Sheet and confirm its Merge1 > Mix hierarchy.
  4. Left-click the Merge1 hierarchy row.

- Expected Behavior:
  Selecting an existing Dope Sheet hierarchy item leaves the application running and allows keyframe editing.

- Basis for Expected Behavior:
  The row is an enabled hierarchy selection target in Natron’s timeline UI. The full issue #1052 describes the same selection action and crash on Natron 2.6. Basic selection of an existing item must not terminate the project editor.

- Actual Behavior:
  About two seconds after the click, Natron’s application window was gone and `pgrep -x Natron` returned no PID. The after screenshot shows the GNOME desktop.

- Affected Workflow and User Impact:
  The project editor closed during Dope Sheet item selection, interrupting keyframe work. The garden.ntp window was marked unsaved before the exit.

- Reproducibility:
  Consistently reproducible

### BUG-004: Python Effect handles for the same node compare unequal

- Environment and Preconditions:
  The fixed Natron 2.6 NatronRenderer executable was run in its documented -t Python interpreter mode. The script created a real Roto Effect named NodeTwo, retrieved it using app1.getNode("NodeTwo") and app1.NodeTwo, and created a distinct Roto Effect OtherNode.

- Steps to Reproduce:
  1. Run the supplied probe_node_equality.py with the fixed-build NatronRenderer -t interpreter.
  2. Create Roto Effect NodeTwo and retrieve it through app1.getNode("NodeTwo") and app1.NodeTwo.
  3. Compare the three handles with ==; compare the created handle to itself and to a separately created OtherNode as controls.

- Expected Behavior:
  Handles referring to the same underlying Natron node compare equal; a handle to a distinct node does not.

- Basis for Expected Behavior:
  In a public comment on issue #777 dated 2026-11-16, NatronGitHub member devernay says this behavior is still present in RB-2.6 and describes an Effect operator== that compares getInternalNode() as the fix. That later maintainer statement supports node-identity equality as the intended behavior; the fixed-build probe, not the comment, supplies the assigned-pin runtime observation.

- Actual Behavior:
  The three handles all reported script name NodeTwo, yet created == getNode and getNode == attribute were False. Created == itself was True and created == OtherNode was False. The result JSON was written before a separate SIGSEGV during NatronRenderer shutdown.

- Affected Workflow and User Impact:
  Python scripts cannot use == to recognize the same node obtained through different supported lookup routes; scripts need a manual script-name comparison, which can become stale after a rename.

- Reproducibility:
  Consistently reproducible

### BUG-005: Creating a project calls onProjectCreated twice

- Environment and Preconditions:
  The fixed Natron 2.6 GUI was launched with initGui.py in the Natron user configuration directory. The script registered onProjectCreated and wrote one timestamped line containing the GuiApp handle per callback. Natron confirmed loading initGui.py. The initial garden.ntp window was open.

- Steps to Reproduce:
  1. Place the supplied initGui-489.py callback script at /home/qa/.Natron/initGui.py and launch the fixed Natron 2.6 GUI with garden.ntp.
  2. Confirm in the application log that initGui.py loaded.
  3. Press Ctrl+N once; inspect the callback log and new project window.
  4. Press Ctrl+N again; inspect the callback log and project windows.

- Expected Behavior:
  Creating each new project invokes onProjectCreated exactly once for that project's GuiApp.

- Basis for Expected Behavior:
  The application API names this a project-created callback, and source issue #489 explicitly specifies one invocation per new project. One new project window was created by each Ctrl+N.

- Actual Behavior:
  The first Ctrl+N produced two callback lines 0.000361 seconds apart with the same GuiApp handle; the second produced two more lines 0.000328 seconds apart with a different GuiApp handle. The window list showed two new Untitled.ntp project windows total.

- Affected Workflow and User Impact:
  Project-creation automation runs its registered callback twice per new project. Non-idempotent setup, node insertion, or dialogs can be duplicated.

- Reproducibility:
  Consistently reproducible

### BUG-006: Negative Roto feather renders as a hard edge

- Environment and Preconditions:
  A disposable copy of the native keyed Roto project was opened in the fixed-pin GUI with OFX_PLUGIN_PATH set to its installed plugin directory. GardenMask's GardenSquare was selected at frame 67 and the Viewer was switched from RGB to Alpha; its rendered white mask then supplied a visible edge at screen y=400.

- Steps to Reproduce:
  1. In GardenMask > Shape, set Feather to +100, then -100, then 0 in the GUI, committing each value with Enter and comparing the same Alpha Viewer edge at x=695 after rendering.

- Expected Behavior:
  A negative Feather distance should create a graded transition inside the Roto mask boundary, whereas positive distance grades outside and zero leaves a hard edge.

- Basis for Expected Behavior:
  The signed Feather control expresses distance from the shape boundary; the same positive value creates a gradient outside it, so a negative value should create an inward gradient.

- Actual Behavior:
  At +100, the outside mask pixels at y=380/385/390/395 were 85/134/179/223. At -100 and 0 they were all 0, while y=400/405/410/415/420 stayed 255. The negative value produced the same hard edge as zero, without an inward transition.

- Affected Workflow and User Impact:
  Negative Feather values cannot soften the inside of this Roto boundary in the tested fixed build; compositing masks requiring inward edge falloff remain hard at the boundary.

- Reproducibility:
  Consistently reproducible

### BUG-007: Imported Group user controls are missing until project reload

- Environment and Preconditions:
  On fixed-pin Natron, Group1 had Source 2D, Target 2D and Control 1D user parameters. The GUI's Export as presets action created preset-0135-source.nps. A fresh Group2 of the same built-in plugin initially had only a Node Properties tab.

- Steps to Reproduce:
  1. Used Group2's Import presets GUI action to open the exported .nps, inspected its Properties immediately and after five seconds, closed and reopened the Group2 panel, saved the native project, then loaded a copy in a separate Natron process and inspected Group2 User parameters.

- Expected Behavior:
  The imported User tab and parameter controls appear in Group2's current Properties panel as soon as import finishes, without requiring a project reload.

- Basis for Expected Behavior:
  The Import presets action imports the saved Group user parameters into a compatible Group. The native project contains the parameters, and a fresh process displays their User tab without any further edit.

- Actual Behavior:
  The current process's Group2 panel showed only Node after import, after five seconds, and after panel reopen. The saved native project contained source2d, target2d and control1d under Group2; a separate process loading it showed Group2 User with Source 2D [25,15], Target 2D [25,15] and Control 1D 7.

- Affected Workflow and User Impact:
  Users importing a user-parameter preset cannot edit the new controls in the current Properties panel until a project reload, even though the data is serialized.

- Reproducibility:
  Consistently reproducible

### BUG-008: Dropped file path is not committed to a modal parameter

- Environment and Preconditions:
  On the fixed-pin Natron GUI, documented getGuiInstance(0) returned GuiApp; its PyModalDialog held a visible string parameter field. /home/qa/work/undo-838-base.ntp existed in the guest.

- Steps to Reproduce:
  1. During dialog.exec_(), sent Qt drag-enter and drop events carrying that local file URL to the actual line editor
  2. read the displayed text and Natron parameter. Then typed 'a' into the same editor and moved focus as a control.

- Expected Behavior:
  The parameter receives the path shown in the field.

- Basis for Expected Behavior:
  The visible string field and its Natron parameter represent the same value. Keyboard editing in the same dialog commits after focus loss, so a displayed accepted drop should also be readable by the script.

- Actual Behavior:
  The drop event was accepted and the field displayed /home/qa/work/undo-838-base.ntp, but the parameter returned an empty string. The keyboard control displayed 'a' and the parameter became 'a' after focus changed.

- Affected Workflow and User Impact:
  A dropped file path can appear in a custom modal field without reaching scripts that read its parameter value.

- Reproducibility:
  Consistently reproducible

### BUG-009: Roto Bezier fills before the closing mouse release

- Environment and Preconditions:
  A disposable copy of the native keyed Roto project opened in the fixed-pin Natron GUI with its installed OFX path. GardenMask was connected to Viewer1, the Viewer displayed Alpha at frame 67, and the Bezier drawing tool was selected. The original GardenSquare remained a separate rendered control below the new shape.

- Steps to Reproduce:
  1. Clicked new Bezier points at screen coordinates (550,245), (700,245) and (625,340). Captured the open contour
  2. then pressed and held mouse button 1 on the starting point (550,245), waited one second and captured again without releasing. Released the button and captured the final state.

- Expected Behavior:
  Completion waits until the button is released.

- Basis for Expected Behavior:
  The closing point is a mouse gesture that should finish on release; before release the artist may still reposition the pointer. The open-shape and released-shape captures distinguish the states.

- Actual Behavior:
  Before the final press, triangle interior pixels at (620,270), (625,300) and (600,260) were black. During the held mouse-down they were all white, and stayed white after release. The newly closed Bezier had already produced filled mask pixels before mouse-up.

- Affected Workflow and User Impact:
  A shape is committed while the artist is still holding the closing click, so a release or drag cannot remain part of the intended final-point gesture.

- Reproducibility:
  Consistently reproducible

### BUG-010: Pasting on a node wire leaves the copied node disconnected

- Environment and Preconditions:
  The current test fixed-pin Natron GUI opened a native graph with Roto1 -> Merge1 -> Viewer1; no modal dialog blocked editing.

- Steps to Reproduce:
  1. Selected Merge1, copied with Ctrl+C, clicked the visible Merge1-to-Viewer1 wire near (858,909), and pasted with Ctrl+V at that location
  2. saved and inspected the resulting native NTP.

- Expected Behavior:
  The copied node appears at the selected insertion point in a node tree.

- Basis for Expected Behavior:
  The selected wire is an insertion point in the node graph; a pasted node placed on it should join the processing path. Ordinary empty-space paste confirms the clipboard operation itself works.

- Actual Behavior:
  Merge1_2 appeared over the connection, but Viewer1's saved input remained TargetMerge (Merge1), and TargetMerge_2 (Merge1_2) had no input. The pasted node was not inserted into the tree.

- Affected Workflow and User Impact:
  Pasting a copied node at an existing graph connection does not insert it into the processing path; users must reconnect it manually.

- Reproducibility:
  Consistently reproducible

### BUG-011: Undo removes the original input instead of the new Mask connection

- Environment and Preconditions:
  A disposable native project loaded in the test fixed-pin Natron GUI with Roto1 (SourceRoto) connected to Merge1 (TargetMerge) input A. The Viewer was moved away, Merge1 selected, and its Mask port at (920,915) visibly identified.

- Steps to Reproduce:
  1. Dragged the visible Mask input port to the same Roto1 output at (458,790), saved the project and confirmed its Inputs_map contained both A and Mask pointing to SourceRoto. Invoked Ctrl+Z once, saved again and inspected the Inputs_map.

- Expected Behavior:
  Undo reverses only the most recent connection change.

- Basis for Expected Behavior:
  Undo should reverse the most recent graph change. The saved native pre-state records both A and Mask connected to SourceRoto, so the last-added Mask input is the one to remove.

- Actual Behavior:
  Before Undo, the saved Merge Inputs_map had A -> SourceRoto and Mask -> SourceRoto. After one Undo, it had only Mask -> SourceRoto: the original A connection was removed and the last-added Mask connection remained. Natron remained running after Undo.

- Affected Workflow and User Impact:
  Undo of an accidental duplicate Mask connection removes the original A input and leaves the unwanted Mask input, forcing manual graph repair.

- Reproducibility:
  Consistently reproducible

### BUG-012: Pressing a Dope Sheet keyframe exits Natron

- Environment and Preconditions:
  The fixed-pin GUI loaded the native roto-keyed-current-s.ntp project with its OFX plugins. Merge1 Mix was keyed at frame 67 in the Dope Sheet. The playhead was at frame 91 so the key glyph at (570,644) was separately visible.

- Steps to Reproduce:
  1. Activated the dedicated Natron window and pressed the left mouse button on the visible frame-67 Mix key to begin a drag. Checked the process before moving the pointer or releasing the button


- Expected Behavior:
  A selected keyframe moves to another frame while Natron remains open.

- Basis for Expected Behavior:
  A visible Mix key in the Dope Sheet is an editable timeline item; pressing it to begin a move should keep the editor open. Ordinary graph and timeline interaction worked before the target press.

- Actual Behavior:
  Natron exited on the key press before pointer movement. Its process was absent from /proc after 0.5 seconds, so the keyframe movement did not complete.

- Affected Workflow and User Impact:
  Beginning a Dope Sheet keyframe move by pressing the visible Mix key terminates the GUI, interrupting editing and potentially losing unsaved work.

- Reproducibility:
  Consistently reproducible
