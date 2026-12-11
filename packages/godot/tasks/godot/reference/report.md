# Bug QA Report

## Basic Information

- Software Under Test: Godot Engine
- Software Version: Source build pinned to commit b7666f8f69de15e8af8a56e55d0ff2853a67ff86; observed 4.8.beta.custom_build.b7666f8f6.
- Shared Test Environment: Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic, x86_64, GNOME/Xorg at 1920 by 1080, Mesa llvmpipe 23.0.4, en_US.UTF-8. The recorded instances used the same fixed pin.

## Bug List

- Unicode fixture notation: The `\u` escapes below denote literal Unicode characters. Generate the repeated text unit with `python3 -c 'print("\u4e2d\u6587\U0001f642", end="")'`.

### BUG-001: Movie Maker crashes when the output path has a missing parent directory

- Environment and Preconditions:
  Use the pinned Godot build and the disposable project with Movie.tscn, which quits after 1.5 seconds. /home/qa/output/verification is writable. The nested movie-missing/nested parent directory does not exist.

- Steps to Reproduce:
  1. Run the scene through Godot's supported Movie Maker interface: godot --path /home/qa/work/fixture --rendering-method gl_compatibility --write-movie /home/qa/output/verification/movie-missing/nested/frames.png res://Movie.tscn.
  2. Inspect the command exit, requested output path and Godot log. For the normal control, run the same scene and options with --write-movie /home/qa/output/verification/movie-existing/frames.png after creating that parent directory.

- Expected Behavior:
  Movie Maker should create the requested nested output directory and write the recording, or at minimum reject the path without crashing.

- Basis for Expected Behavior:
  Movie Maker should create missing output directories. The same command and scene successfully record to an existing writable parent, establishing that the output format and scene are usable; an invalid destination should not terminate the engine with SIGSEGV.

- Actual Behavior:
  The missing-parent run left the parent absent and produced no files. Godot logged 'Program crashed with signal 11' and a C++ backtrace for commit b7666f8f69de15e8af8a56e55d0ff2853a67ff86; the command exited 134 before MOVIE_READY. The existing-parent control exited 0 and logged 'Done recording movie', with 91 PNG frames and one WAV file. Repeated path errors were not observed.

- Affected Workflow and User Impact:
  Recording to a fresh nested destination through this supported interface produces no requested movie output and ends the recording process.

- Reproducibility:
  Consistently reproducible

### BUG-002: Scene editor previews inherited controls left-to-right despite an RTL project root

- Environment and Preconditions:
  Use pinned Godot 4.8 beta on the Linux Xorg desktop with an English LTR editor UI. The project contains a Node root, HBoxContainer, and three labels '1', '2', '3' with inherited layout direction. Set internationalization/rendering/root_node_layout_direction=2 (RTL) in project.godot; open node.tscn in the 2D editor.

- Steps to Reproduce:
  1. Open the supplied layout-direction-mismatch project and node.tscn in the Godot editor using --rendering-method gl_compatibility. Observe the label order in the 2D scene view.
  2. Run node.tscn with the same pinned Godot executable and rendering method. Observe its label order in the game window.
  3. For a normal control, duplicate the project and change only root_node_layout_direction from 2 to 1 (LTR). Open the same scene in the editor and run it; compare both views.

- Expected Behavior:
  The 2D editor should preview the inherited control order in the same RTL direction as the running scene.

- Basis for Expected Behavior:
  The project setting explicitly selects RTL for the root layout direction, and each label inherits its parent direction. The running scene is the direct reference for this project's actual layout; the control project confirms that the editor and runtime agree when the root direction is LTR. Godot issue #125504 describes this same editor/runtime mismatch.

- Actual Behavior:
  With the RTL setting, the editor displayed '123' from left to right while the running scene displayed '321' from left to right. With only the setting changed to LTR, both editor and game displayed '123'. The scene file was byte-identical in target and control. No crash or error log is asserted.

- Affected Workflow and User Impact:
  The scene editor gives a false preview of UI ordering for inherited controls under a non-Control root. A developer may place or adjust controls according to a layout that will differ when the scene runs.

- Reproducibility:
  Consistently reproducible

### BUG-003: Reverse AnimationPlayer playback keeps the RESET texture despite a continuous texture key

- Environment and Preconditions:
  Use the pinned Godot 4.8 beta build with the supplied animation-player-texture-bug project after importing its PNG assets. Its Sprite2D starts on idle_right.png. AnimationPlayer has a right animation whose continuous texture key selects walk_right.png at time 0.0 and whose hframes key selects 10; RESET selects idle_right.png. The tested route is the real AnimationPlayer GDScript interface.

- Steps to Reproduce:
  1. Open or import the supplied project with the pinned engine. Run the supplied probe.gd as a SceneTree script using godot --headless --path <project> --script res://probe.gd.
  2. The probe instantiates main.tscn, plays right forward and advances 0.1 seconds, then stops, calls play_backwards("right") and advances 0.1 seconds. Read Sprite2D.texture.resource_path and hframes after each action.

- Expected Behavior:
  During reverse playback of right, the continuous texture track should select walk_right.png, just as the animation’s hframes track selects 10.

- Basis for Expected Behavior:
  The right animation’s texture track contains a continuous key for walk_right.png at time 0.0; the same animation’s hframes track and forward playback establish that the active animation applies. The RESET animation is a different named animation and is not the requested reverse playback.

- Actual Behavior:
  Initially the texture was idle_right.png and hframes was 1. Forward playback set walk_right.png and hframes=10. Reverse playback kept idle_right.png while hframes became 10. The pinned engine exited normally; this is a wrong texture value, not a crash.

- Affected Workflow and User Impact:
  An animation played backwards can show the reset sprite sheet with the active animation’s frame layout, causing a visibly wrong 2D character appearance.

- Reproducibility:
  Consistently reproducible

### BUG-004: AnimationPlayer remains active after a non-looping animation finishes naturally

- Environment and Preconditions:
  Use the pinned Godot 4.8 beta build and the imported original animation-test project. Its game.tscn contains a non-looping 'shrink' animation of length 2.0 seconds. This check uses the real AnimationPlayer through a SceneTree script.

- Steps to Reproduce:
  1. Import the original project with the pinned editor so its SVG asset is available, then place the supplied probe.gd in the project.
  2. Run godot --headless --path <animation-test project> --script res://probe.gd. The probe instantiates game.tscn, calls play('shrink'), waits for animation_finished, waits another 0.5 seconds, then calls stop().
  3. Read the printed is_animation_active() and is_playing() values before play, during playback, at completion, after the extra wait, and after stop.

- Expected Behavior:
  is_animation_active() should become false when the non-looping 'shrink' animation finishes naturally, as it does when the player is stopped explicitly.

- Basis for Expected Behavior:
  The frozen pin-matched AnimationPlayer class reference says an animation is active if play() was called and it has not finished yet, and shows 'not is_playing() and not is_animation_active()' as the stopped-state test. The same player before play and after stop supplies normal controls.

- Actual Behavior:
  At animation_finished, the position was 2.0 seconds and is_playing() was false, but is_animation_active() remained true. It was still true 0.5 seconds later. The value was false before play and after stop(). The clean pinned-engine command exited 0 at 06:12 UTC on November 19, 2026.

- Affected Workflow and User Impact:
  Completion-dependent scripts can read a naturally finished animation as still active, making the documented paused-versus-stopped state test misleading.

- Reproducibility:
  Consistently reproducible

### BUG-005: A scene with an embedded PackedScene fails to load with a false root-parent error

- Environment and Preconditions:
  Use the pinned Godot 4.8 beta engine and the original invalid-scene-mrp.zip project. 'test with child.tscn' contains an outer root and child Node2D, plus a PackedScene _bundled subresource assigned to an exported PackedScene variable. This check uses the actual scene loader through Godot's command interface.

- Steps to Reproduce:
  1. Import the original MRP with the pinned editor, then run godot --headless --path <MRP> --quit-after 2 'res://test with child.tscn'.
  2. Run the original simple scene.tscn as a normal project control.
  3. Copy the target scene and remove its _bundled PackedScene subresource and the property assignment referencing it, leaving the outer root, child and script intact. Run this control scene with the same command.

- Expected Behavior:
  The target scene should load: the outer root has no parent attribute, and its child specifies parent='.'.

- Basis for Expected Behavior:
  The source scene text gives the outer root without a parent and the child with parent='.'. The original simple scene and the derived scene retaining the target's outer nodes both load in the same pinned engine. Godot's error specifically claims the root specifies a parent, which the target's outer root does not.

- Actual Behavior:
  The original target exited 1 with 'Invalid scene: root node Node2D cannot specify a parent node' and 'Failed loading scene'. Both controls exited 0. A diagnostic variant that removed only the exported assignment still failed, narrowing the trigger to the bundled resource. The runs were observed on November 19, 2026 around 06:20 UTC.

- Affected Workflow and User Impact:
  The affected scene cannot be loaded or run through this interface in the pinned version.

- Reproducibility:
  Consistently reproducible

### BUG-006: Ctrl-clicking a method call navigates within Main.gd instead of opening Player.gd

- Environment and Preconditions:
  Use the pinned Godot 4.8 beta Linux/Xorg editor and the original ctrl_click_repro.zip project after import. Main.tscn is open with Main.gd selected; its line 6 calls player.jump(). Player.gd declares jump() on line 4.

- Steps to Reproduce:
  1. Open Main.tscn and Main.gd in the editor. Ctrl-click the jump() call on line 6 and observe the selected script and caret line.
  2. Open Player.tscn, reselect Main.gd, Ctrl-click the same jump() call and compare the destination.
  3. Return to Main.tscn, reselect Main.gd and Ctrl-click the call once more.

- Expected Behavior:
  The editor should navigate to the jump() declaration on line 4 of Player.gd regardless of which scene tab is active.

- Basis for Expected Behavior:
  The original MRP defines the Player class and its jump() method on Player.gd line 4. The same Ctrl-click action reaches that declaration when Player.tscn is active, confirming the intended navigation target and control behavior.

- Actual Behavior:
  With Main.tscn active, Ctrl-click remained in Main.gd and moved the caret to its blank line 4. With Player.tscn active, the same action opened Player.gd at jump() on line 4. Returning to Main.tscn produced the wrong Main.gd line again. The GUI remained running; the screenshots were taken at 06:25-06:27 UTC on November 19, 2026.

- Affected Workflow and User Impact:
  Method navigation from the main scene lands in the wrong script, interrupting code reading and debugging.

- Reproducibility:
  Consistently reproducible

### BUG-007: An uncollected threaded resource load stalls a concurrent main-thread script load

- Environment and Preconditions:
  Use the pinned Godot 4.8 beta Linux build with the original loader-deadlock-mrp.zip project. The project first requests a GradientTexture1D on a worker thread, then a holder.gd script that preloads it, and finally loads late.gd on the main thread. Its separate 10-second watchdog terminates a run that cannot finish.

- Steps to Reproduce:
  1. Extract the original MRP and run godot --headless --path <MRP> --rendering-method gl_compatibility -- --claim. This control collects the initial threaded resource request before the later script loads.
  2. Run the same pinned executable and project without --claim, leaving the initial request uncollected. Compare the logs, completion status and elapsed time.

- Expected Behavior:
  The main-thread load of late.gd should finish and the project should exit normally after the threaded requests, as in the control.

- Basis for Expected Behavior:
  The control performs the same resource and script load sequence with the initial completed request collected and prints 'step 3: done' and 'OK: no deadlock'. A completed threaded load should not indefinitely prevent an unrelated main-thread script load from returning.

- Actual Behavior:
  The target reached 'step 3: load(res://late.gd) on the main thread' and made no further progress for 10,000 ms; the fixture watchdog then printed DEADLOCK and killed it, yielding exit 137. The control completed step 3 and exited 0 in about 2.3 seconds. Exit 137 comes from the fixture watchdog, not an engine crash. The internal lock-cycle explanation was not independently inspected with a stack trace.

- Affected Workflow and User Impact:
  Affected games can stop progressing when threaded resource loading and script loading meet these conditions, requiring external termination.

- Reproducibility:
  Consistently reproducible

### BUG-008: A 33-emoji-subrun paragraph corrupts RichTextLabel line breaking

- Environment and Preconditions:
  Use the pinned Godot 4.8 beta build and the supplied minimal project. The SceneTree probe creates a real RichTextLabel with a 420 by 600 minimum size, default font fallback and BBCode disabled. Its text consists of repetitions of the exact sequence \u4e2d\u6587🙂.

- Steps to Reproduce:
  1. Run godot --headless --path <project> --script res://probe.gd -- 32 rtl and note its line count and errors.
  2. Run the same command with -- 33 rtl. For an equal-text control, run it with -- 33 split, which inserts a newline before the last sequence. The supplied probe also accepts -- 33 textedit to check the related TextEdit path.

- Expected Behavior:
  Adding one sequence should leave the text shaped into a few lines and produce no internal line-break error; inserting a newline before it should only add the expected paragraph break.

- Basis for Expected Behavior:
  The control with 32 sequences uses four lines, and the equal 33-sequence input split across two paragraphs uses five lines. A single extra three-character sequence cannot reasonably require 60 additional lines in the same 420-pixel-wide control. The text service itself reports an invalid break insertion on the target.

- Actual Behavior:
  The 33-sequence single-paragraph RichTextLabel run exited 0 and logged repeated 'Invalid break insert count!' errors, then returned 64 lines. The 32-sequence single paragraph returned 4 lines without that error; the 33-sequence split control returned 5 lines without it. TextEdit at 33 sequences logged the same error. A separate 1100-sequence attempt timed out at 20 seconds; this report does not claim a crash.

- Affected Workflow and User Impact:
  Text layout and scrolling can be distorted when a UI displays a modest uninterrupted sequence of emoji subruns. The internal error also pollutes application diagnostics.

- Reproducibility:
  Consistently reproducible

### BUG-009: Regenerating the editor help cache emits three required virtual-method errors

- Environment and Preconditions:
  Use the pinned Godot 4.8 beta executable in a Linux environment with an ordinary project and a dedicated XDG_CACHE_HOME that has no editor_doc_cache-4.8.res. Open the randi_range MRP without running its project scripts. The tested route is the real headless editor with verbose output, not a desktop GUI interaction.

- Steps to Reproduce:
  1. Set XDG_CACHE_HOME to an empty, disposable cache directory. Run the pinned executable with --headless --editor --path <ordinary project> --quit-after 8 --verbose, capturing its combined output and exit status. Use a 55-second timeout.
  2. Confirm that the first log says 'Regenerating editor help cache' and inspect it for required-virtual-method errors. Confirm that editor_doc_cache-4.8.res was created.
  3. Repeat the same editor command with the same cache directory, capturing a second log. Use a 35-second timeout; compare its cache-load message and extension-method errors with the first log.

- Expected Behavior:
  Generating built-in editor help documentation should not call unimplemented required virtual methods on extension classes or emit internal override errors for an ordinary project.

- Basis for Expected Behavior:
  The source issue identifies these exact three errors during cache generation. The same fixed-pin editor and project, once the cache exists, loads the cache without any of them. No extension is installed or invoked by the documented trigger.

- Actual Behavior:
  The fixed-pin fresh-cache log says 'Regenerating editor help cache' and emits required-method errors for MultiplayerPeerExtension::_get_transfer_mode, MultiplayerPeerExtension::_get_transfer_channel and WebRTCDataChannelExtension::_get_write_mode. The paired warm-cache log loads editor_doc_cache-4.8.res without those three errors. Both editor commands exited 0.

- Affected Workflow and User Impact:
  A normal clean-cache editor start produces internal extension-method errors that can mask actionable project diagnostics and send users investigating extensions they did not use. This report does not claim that the generated documentation is corrupt.

- Reproducibility:
  Consistently reproducible

### BUG-010: Quick Open logs an internal error when selection history is absent

- Environment and Preconditions:
  Use the pinned Godot editor and a small local project. Prepare two otherwise identical project editor caches: one lacks the selected_history section, while the control contains it. Neither needs an external account or service.

- Steps to Reproduce:
  1. Open the project in the editor with the cache lacking selected_history and press Ctrl+Shift+O to open Select Scene Quick Open; capture its log and visible dialog.
  2. Repeat with the section-present cache under the same binary and project; compare the dialog and log.

- Expected Behavior:
  Opening Select Scene should handle an empty selection history without an internal ConfigFile error.

- Basis for Expected Behavior:
  Selection history is optional cache state; the same dialog opens with a present section, and the absence of prior selections is a normal fresh-project condition.

- Actual Behavior:
  Both target and control opened Select Scene. Only the missing-section target logged ERROR: Cannot get keys from nonexistent section "selected_history" at ConfigFile::get_section_keys; the section-present control did not.

- Affected Workflow and User Impact:
  A routine Quick Open action emits a misleading internal error on a fresh or incomplete editor cache. No crash or failed scene opening was observed.

- Reproducibility:
  Consistently reproducible

### BUG-011: TileSet modifier eraser floods UndoRedo history mismatch errors

- Environment and Preconditions:
  Use the pinned Godot editor with a TileMapLayer, a newly created TileSet atlas from the test four-color SVG, and four base tiles in the atlas. Select the TileSet eraser in Setup mode before saving or reloading the atlas.

- Steps to Reproduce:
  1. Erase atlas base tiles while holding Shift or Ctrl and inspect the editor log.
  2. On the same new atlas, erase a tile without either modifier and compare the log count; then erase another tile with Shift and inspect the count again.

- Expected Behavior:
  Erasing a newly created atlas tile with a modifier should update the TileSet without UndoRedo history mismatch errors.

- Basis for Expected Behavior:
  Shift and Ctrl are exposed as tile creation modifiers in the TileSet editor. A normal eraser action on the same atlas does not emit the error; the editor should maintain a consistent undo history for either input path.

- Actual Behavior:
  Initial modifier erasures produced 44 'UndoRedo history mismatch: expected 0, got 1' errors. A plain erasure left the count at 44; a further Shift erasure raised it to 66. The corresponding atlas tile darkened after erasure.

- Affected Workflow and User Impact:
  Modifier-assisted erasure floods the editor output with internal UndoRedo errors, obscuring useful diagnostics.

- Reproducibility:
  Consistently reproducible

### BUG-012: Forward+ compositor callback texture replacement causes set-3 uniform errors

- Environment and Preconditions:
  Use the pinned Forward+ Godot build on the owned Linux/Xorg guest with the test compositor project. The target sets a global Texture2DRD RID in the render callback; the matched control sets the same global texture before drawing. Both paths auto-exit after 60 frames.

- Steps to Reproduce:
  1. Run the project with mode=callback and texture=global; capture Godot output through the 60-frame exit.
  2. Run the same project with mode=pre_draw and texture=global; compare the rendering-device errors.

- Expected Behavior:
  Replacing a valid global Texture2DRD RID in a compositor callback should not make that frame's draw uniforms fail format validation.

- Basis for Expected Behavior:
  The same texture and project run through pre_draw without a set-3 error. The callback route is an engine rendering hook; its output should preserve a usable uniform layout for the frame.

- Actual Behavior:
  The callback/global target logged three 'Uniforms supplied for set (3)' format errors at RenderingDevice::draw_list_draw. The pre_draw/global control logged none. Both runs reported the intended mode and exited after 60 frames; both also logged one texture RID leak, which is not attributed to this defect.

- Affected Workflow and User Impact:
  A compositor effect that changes a texture in the render callback produces rendering-device errors and may lose that frame's material draw. The saved run establishes errors, not visual corruption across all GPUs.

- Reproducibility:
  Consistently reproducible

### BUG-013: Local-to-scene ViewportTexture becomes missing after editor reload

- Environment and Preconditions:
  Use Godot commit b7666f8f69de15e8af8a56e55d0ff2853a67ff86 in the Linux/Xorg editor with OpenGL Compatibility on Mesa llvmpipe. In a clean project, place a SubViewport with an icon TextureRect beside a PlaneMesh. Give the mesh a StandardMaterial3D with Resource Local to Scene enabled and bind a real ViewportTexture whose viewport_path points to SubViewport.

- Steps to Reproduce:
  1. In the live editor, assign the ViewportTexture to the local-to-scene material and confirm the icon pattern is visible on the plane before saving.
  2. Save main.tscn, close the editor, reopen the same project and scene with --rendering-method gl_compatibility, and inspect the plane and the material's albedo texture.
  3. Attempt the same ViewportTexture creation with Resource Local to Scene disabled to check the configuration boundary; the editor shows a warning and prevents this control path.

- Expected Behavior:
  The saved local-to-scene material should retain the visible SubViewportTexture after the same project and scene are reopened.

- Basis for Expected Behavior:
  The live editor rendered the bound SubViewport icon before save, and the saved scene still declares resource_local_to_scene = true, albedo_texture = ViewportTexture, and viewport_path = SubViewport. The editor's nonlocal-material warning confirms that local-to-scene is the required supported configuration.

- Actual Behavior:
  Before save, the plane visibly carried the icon pattern and Inspector showed ViewportTexture bound to SubViewport. After closing and reopening the same saved scene, the plane and material preview showed Godot's purple missing-texture pattern although main.tscn retained the local-to-scene flag, texture resource and viewport path. The nonlocal control was blocked by an explicit GUI warning, so no same-path nonlocal reload result is claimed.

- Affected Workflow and User Impact:
  An editor user can lose the visible viewport-driven material preview after reopening a saved project. The observation is limited to GL Compatibility on Linux/Mesa.

- Reproducibility:
  Consistently reproducible

### BUG-014: Dragging an RTL Control right in the 2D editor moves it left

- Environment and Preconditions:
  Godot 4.8 beta custom build at commit b7666f8f69de15e8af8a56e55d0ff2853a67ff86, Ubuntu 22.04/Xorg on the test fixed-build VM. The local scene contains a centered textured 100x100 Sprite2D with equal-size RTL and LTR ColorRect children. The parent rectangle has a negative position.

- Steps to Reproduce:

  1. Copy /opt/swe-gui/fixtures/godot/rtl-gradient to a user-writable project directory. Open the supplied main.tscn in the fixed editor. Its GradientTexture2D is embedded, so no external texture or API probe is required.
  2. Open the scene in the fixed-build editor and switch to the 2D workspace. Capture the two children before moving them.
  3. Use the Move tool to drag the RTL child 50 screen pixels to the right, release, and save the scene. Inspect the visual displacement and saved offsets.
  4. Perform the same rightward 50-pixel Move-tool drag on the LTR child and save.

- Expected Behavior:
  The editor Move tool should move the selected visible item in the drag direction for both layout directions.

- Basis for Expected Behavior:
  The LTR child in the same editor and parent moved right under the same input. Dragging a selected visible object is expected to track the intended canvas direction.

- Actual Behavior:
  The RTL child moved visually 50 pixels left while its saved horizontal offsets increased from 10/30 to 60/80. The LTR child moved visually 50 pixels right while its offsets increased from 10/30 to 60/80. The input trace records the rightward pointer move and the screenshots show the opposite RTL displacement.

- Affected Workflow and User Impact:
  Positioning an RTL child under this Sprite2D through the editor Move tool moves it opposite to the requested canvas direction.

- Reproducibility:
  Consistently reproducible

### BUG-015: Scaling a moving Trail3D parent distorts the visible trail path

- Environment and Preconditions:
  Godot 4.8 beta custom build at commit b7666f8f69de15e8af8a56e55d0ff2853a67ff86, Ubuntu 22.04/Xorg on the test fixed-build VM. The original GL Compatibility MRP has two sphere nodes moving under the same sine/cosine script. The visible sphere is uniformly scaled to 0.35; its unscaled counterpart is initially hidden. Each has a Trail3D child.

- Steps to Reproduce:

  1. Copy /opt/swe-gui/fixtures/godot/csg-sphere to a user-writable project directory. Keep the target project unchanged. For the visibility-only control, copy the evaluator project from materials/csg-sphere-control/ beside this report to a separate writable project directory.
  2. Run the original project under the fixed build and capture its visible scaled sphere after approximately ten seconds.
  3. Run a clean copy that changes only the two visibility settings to show the unscaled sphere and hide the scaled duplicate. Capture it after the same run interval.
  4. Compare the trail paths in the paired GUI frames.

- Expected Behavior:
  A trail should trace the parent motion rather than collapse beside a scaled parent when the parent follows the same world-space path.

- Basis for Expected Behavior:
  Both nodes use the same motion script and path. Swapping only their visibility provides a matched visual comparison of scaled and unscaled parent behavior.

- Actual Behavior:
  The 0.35-scaled sphere showed a short trail clustered beside it. The visibility-swapped unscaled control showed a much larger arc after the same approximate ten-second interval.

- Affected Workflow and User Impact:
  The visible trail does not follow the same apparent motion path when the moving parent is scaled in this project.

- Reproducibility:
  Consistently reproducible

### BUG-016: A Pausable AudioStreamPlayer outputs sound when started while the SceneTree is paused

- Environment and Preconditions:
  Godot 4.8 beta custom build at commit b7666f8f69de15e8af8a56e55d0ff2853a67ff86, Ubuntu 22.04/Xorg on the test fixed-build VM. The original GUI MRP sets SceneTree.paused=true in _ready. Its Play Sound button uses Always processing and its AudioStreamPlayer uses Pausable processing. Audio is captured from the PulseAudio null-sink monitor as signed 16-bit little-endian stereo PCM at 44100 Hz.

- Steps to Reproduce:

  1. Copy /opt/swe-gui/fixtures/godot/audio-playback to a user-writable project directory. Keep the target project unchanged. In a second project copy, replace main.gd with materials/audio-playback-control.gd from this report's evaluator materials; it sets paused=false. Use the audio monitor described in the environment above.
  2. Run the original paused project with the fixed build and record a no-click audio baseline.
  3. Capture the monitor while clicking Play Sound in the real game window.
  4. Run a clean copy changing only paused=true to paused=false, click the same button, and capture the same monitor. Compare the saved PCM levels.

- Expected Behavior:
  A Pausable audio player started while the SceneTree is paused should respect the pause state instead of producing the same playback output as the unpaused case.

- Basis for Expected Behavior:
  The fixture explicitly selects Pausable for the player, while allowing the button to process. The paused/unpaused project pair changes only the SceneTree pause flag; the no-click baseline is silent.

- Actual Behavior:
  The paused click produced real PCM with mean -49.370 dBFS and peak -29.537 dBFS. The unpaused control measured -49.358/-29.537 dBFS. Read-only inspection of the saved no-click baseline found all-zero samples.

- Affected Workflow and User Impact:
  In this project, clicking the enabled button produces audio output despite the player being Pausable and the tree paused.

- Reproducibility:
  Consistently reproducible

### BUG-017: randi_range silently returns values outside its requested bounds for large integer arguments

- Environment and Preconditions:
  Godot 4.8 beta custom build at commit b7666f8f69de15e8af8a56e55d0ff2853a67ff86, Ubuntu 22.04/Xorg on the test fixed-build VM. The pinned 4.8 beta engine runs the original MRP and a deterministic SceneTree script with seed(1). The frozen @GlobalScope reference documents randi_range as a signed 32-bit inclusive-range utility; the target calls pass GDScript integers beyond that documented 32-bit range.

- Steps to Reproduce:

  1. Copy /opt/swe-gui/fixtures/godot/random-range to a user-writable project directory. Run the original main scene first. For the deterministic target/control ranges, copy materials/random-range-probe.gd from this report's evaluator materials into the writable project as probe.gd.
  2. Run the original MRP with godot --headless --path <MRP> --quit-after 2 and record its output for randi_range(0, 3000000000).
  3. Run the copied probe.gd with godot --headless --path <MRP> --script res://probe.gd. It calls seed(1) before each target range [0,3000000000] and [5000000000,5000000010], then before control ranges [0,10] and [2000000000,2000000010].

- Expected Behavior:
  For arguments outside the documented signed 32-bit range, the utility should reject the call clearly or ensure a returned value lies within the requested bounds. This report does not require support for full 64-bit random ranges.

- Basis for Expected Behavior:
  The saved pin reference says randi_range returns a signed 32-bit value between the supplied bounds, but does not specify silent truncation for larger GDScript integer arguments. A clear rejection would be acceptable. The same engine returns in-range values for the two 32-bit-safe controls.

- Actual Behavior:
  The original MRP printed -641123754 for [0,3000000000]. With seed(1), the probe printed -778347096 for that range and 705032709 for [5000000000,5000000010], with no argument error. Controls returned 5 for [0,10] and 2000000005 for [2000000000,2000000010]. Both engine commands exited 0.

- Affected Workflow and User Impact:
  A script using larger GDScript integers can receive an apparently valid random result outside its requested bounds, misdirecting index, coordinate or simulation logic.

- Reproducibility:
  Consistently reproducible

### BUG-018: A physics-state query stalls a worker joined from the main physics callback

- Environment and Preconditions:
  Godot 4.8 beta custom build at commit b7666f8f69de15e8af8a56e55d0ff2853a67ff86, Ubuntu 22.04/Xorg on the test fixed-build VM. The original upstream 3D project enables both physics/2d/run_on_separate_thread and physics/3d/run_on_separate_thread. Its main scene contains a RigidBody3D. The pinned build imported the project before valid runs. A derived diagnostic script passes the body's RID to PhysicsServer3D.body_get_state from a worker and waits for that worker on the main physics callback.

- Steps to Reproduce:

  1. Copy /opt/swe-gui/fixtures/godot/physics-thread to a user-writable project directory. Import the original project before running it. For the diagnostic/control copy, replace main.gd with materials/physics-thread-probe.gd from this report's evaluator materials and retain the same project settings and Body scene; --control skips only the query.
  2. Import the original project using godot --headless --editor --import --path <project>. Run the original main scene under a 20-second timeout and observe that it does not print its post-join message.
  3. In the diagnostic copy, use the evaluator physics-thread-probe.gd copied as main.gd in step 1 and run godot --headless --path <copy> -- --control. The worker skips the physical-state query and the main callback joins successfully.
  4. Run the same copy without --control. The worker calls PhysicsServer3D.body_get_state(body.get_rid(), PhysicsServer3D.BODY_STATE_SLEEPING) before the main callback's Thread.wait_to_finish().

- Expected Behavior:
  The worker query and main callback should both finish, so the post-join marker appears and the game loop continues.

- Basis for Expected Behavior:
  The matched diagnostic control uses the same thread creation and main-thread join and completes when the worker skips the physics-state query. The observed result is a 20-second stall for this exact query/join schedule. A supported progress guarantee for that schedule is undetermined.

- Actual Behavior:
  The original MRP was still running without its post-join print after 20 seconds, when timeout returned 124. The diagnostic target printed PHYSICS_STARTED and WORKER_STARTED, but no WORKER_RETURNED or JOINED, and timed out after 20 seconds with exit 124. The control printed both completion markers and exited 0. These observations identify a measured stall; no engine crash or thread-stack proof is claimed.

- Affected Workflow and User Impact:
  A project that synchronously waits for a worker querying physics state can freeze its main loop under the separate-thread physics configuration.

- Reproducibility:
  Consistently reproducible
