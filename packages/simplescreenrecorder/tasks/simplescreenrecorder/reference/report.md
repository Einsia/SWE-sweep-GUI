# Bug QA Report

## Basic Information

- Software Under Test: SimpleScreenRecorder
- Software Version: 0.4.4-5-g8bab657 source snapshot; fixed commit 8bab65713a8cd668a76047fa32059d8df8c7d648; executable identifies itself as 0.4.4.
- Shared Test Environment: Ubuntu 22.04.3 x86_64; Xorg :0, GNOME desktop at 1920x1080; fixed-pin runtime.

## Bug List

### BUG-001: Timestamp option corrupts a UDP destination and prevents streaming

- Environment and Preconditions:
  Use the shared Ubuntu Xorg test desktop and the fixed SSR executable. Start a UDP receiver bound to 127.0.0.1:6000. Select full-screen X11 capture at 10 FPS, H.264 video in MPEG-TS, no audio, and output destination udp://127.0.0.1:6000. Use the output-page Add timestamp option.

- Steps to Reproduce:
  1. Launch SSR with the saved target.conf settings and --start-recording; target.conf has output/add_timestamp=true.
  2. Leave the recording active for seven seconds while the UDP receiver counts datagrams, then send record-save and quit on standard input.
  3. Repeat with control.conf, which differs in output/add_timestamp=false, using the same receiver and destination.

- Expected Behavior:
  The timestamp option should not change the UDP scheme, host, or port. The receiver should obtain an MPEG-TS stream, as it does with the option disabled.

- Basis for Expected Behavior:
  The Output page labels this option Add timestamp and its tooltip says it appends a date and time to a file name. A URL host is not a file name; changing a numeric loopback host violates the destination entered by the user.

- Actual Behavior:
  At StartOutput, SSR logged getaddrinfo(127.0.0-2026-11-19_03.52.40.1, 6000): Name or service not known and then Could not open output file. The target receiver got zero packets; the control got 168 packets (204,168 bytes). Both SSR processes exited normally after the scripted stop.

- Affected Workflow and User Impact:
  The configured UDP streaming workflow fails to initialize and sends no media when Add timestamp is enabled. The observed failure is confined to this URL and option combination.

- Reproducibility:
  Consistently reproducible

### BUG-002: OpenGL launcher replaces an existing LD_PRELOAD entry

- Environment and Preconditions:
  Use the fixed SSR desktop build. Compile the supplied marker.c as libmarker.so; its constructor writes its process ID to marker-loads.txt. Set LD_PRELOAD=/home/qa/work/libmarker.so. Select OpenGL capture with Auto-launch OpenGL application, channel qa-marker, and command /home/qa/work/marker_target.sh. The target script writes its PID and LD_PRELOAD value.

- Steps to Reproduce:
  1. With the stated LD_PRELOAD, run marker_target.sh directly and inspect direct-pid.txt, direct-preload.txt and marker-loads.txt.
  2. Start SSR with glinject.conf and --start-recording; the OpenGL auto-launch invokes the same script. Inspect target-pid.txt and target-preload.txt, then save and quit.

- Expected Behavior:
  The launched application should retain the pre-existing preload entry alongside libssr-glinject.so, so both required libraries can initialize.

- Basis for Expected Behavior:
  The OpenGL page explicitly launches the user-specified command. LD_PRELOAD is an ordered list of libraries; discarding a caller-supplied entry changes the command environment and can remove a required dependency. The direct invocation demonstrates the entry is valid on this host.

- Actual Behavior:
  Direct invocation inherited /home/qa/work/libmarker.so and its PID 20864 appears in marker-loads.txt. SSR launched PID 20896 with LD_PRELOAD containing only libssr-glinject.so; PID 20896 never appears in marker-loads.txt. This check establishes the launcher environment loss, without claiming a particular Wine game was executed.

- Affected Workflow and User Impact:
  A user command that requires an existing preloaded library is launched without that library through SSR OpenGL auto-launch. The test demonstrates that the required marker initialization is omitted.

- Reproducibility:
  Consistently reproducible

### BUG-003: SIGTERM leaves an active MKV recording empty

- Environment and Preconditions:
  Use the fixed SSR X11 desktop build, full-screen capture at 10 FPS, H.264 in MKV, no audio, and Add timestamp disabled. The output file is target-sigterm.mkv. The application is actively recording when the signal arrives.

- Steps to Reproduce:
  1. Start SSR with target-sigterm.conf and --start-recording. Wait five seconds after launch.
  2. Send SIGTERM to the SSR process and wait for it to exit. Probe target-sigterm.mkv with ffprobe.
  3. For the control, use the otherwise equivalent control-save.conf, wait five seconds, send record-save then quit on standard input, and probe control-save.mkv.

- Expected Behavior:
  A normal termination request should finalize the in-progress recording or otherwise preserve usable recorded content, rather than silently leave an empty file.

- Basis for Expected Behavior:
  SIGTERM requests orderly process termination. The later upstream commit 504b62b, titled Save record before exit on SIGTERM/SIGINT signals, expressly addresses this workflow; it is after the fixed pin and is cited as intent, not run as the test build. The ordinary Save recording action provides a working same-build control.

- Actual Behavior:
  The target process exited on SIGTERM with code -15 and left a 0-byte MKV; ffprobe failed with EBML header parsing failed. The ordinary-save control exited 0 and produced a 148,244-byte H.264 MKV lasting 4.7 seconds.

- Affected Workflow and User Impact:
  An in-progress recording is lost when this version is terminated by SIGTERM, as can happen in controlled session shutdown. The test does not claim behavior after power loss or SIGKILL.

- Reproducibility:
  Consistently reproducible

### BUG-004: GLInject captures no frames from a live GLX window

- Environment and Preconditions:
  Use the fixed SSR build on the shared Xorg desktop with glibc 2.35. Compile glx_fixture.c with -lGL -lX11; it displays a 400x300 GLX window whose clear color changes every 50 ms. For the target, select OpenGL capture, channel med045-glx, auto-launch /home/qa/work/glx_fixture, scale to 640x360, H.264/MKV, no audio.

- Steps to Reproduce:
  1. Start SSR with glinject-target.conf and --start-recording. After three seconds capture a desktop screenshot showing the live GLX window; leave capture active four more seconds, then send record-save and quit. Probe glinject-target.mkv.
  2. Run the same fixture standalone, start SSR with x11-control.conf for ordinary screen capture, save after seven seconds, and probe x11-control.mkv.

- Expected Behavior:
  OpenGL capture should encode frames from the visible, actively rendering GLX application into a playable MKV file.

- Basis for Expected Behavior:
  SSR offers OpenGL capture and an application auto-launch setting for exactly this task. The fixed pin is the direct parent of upstream commit 83b8f9f, Switch to PLT hooks to make GLInject work with new dlopen/dlsym in libc; this explains a plausible version relationship but does not substitute for the observed run.

- Actual Behavior:
  The screenshot shows the GLX window rendering beside SSR while its Recording page remains at 0 B and 0 FPS in. After Save, the GLInject file is 575 bytes and ffprobe cannot decode it. The ordinary X11 control of the same fixture produced a 105,518-byte, 6.9-second file with 70 decoded H.264 frames.

- Affected Workflow and User Impact:
  The selected OpenGL capture route produced no usable video of the live GLX application. This check does not assert that every OpenGL game or graphics driver behaves identically.

- Reproducibility:
  Consistently reproducible

- Additional Observation:
  Preloading the fixed GLInject library into /bin/true under glibc 2.35 caused SIGSEGV during initialization, with InitGLInject, dlsym and libGLdispatch on the GDB stack. A plain GLX fixture ran successfully. This component-level initialization failure does not establish a game or full GUI workflow crash, or a root cause for the GLX/X11 capture failure described above.

### BUG-005: Super recording hotkey also sends its letter to the focused application

- Environment and Preconditions:
  Use the shared Xorg desktop and fixed SSR build. Focus an X11 keyboard-event test window (xev) while SSR is recording. Enable the recording hotkey as Super+B (record/hotkey_super=true, record/hotkey_key=1). The comparison run uses Ctrl+Shift+B with the same test window and recording settings.

- Steps to Reproduce:
  1. Focus the xev window and press Super+B once without SSR, recording its key events as a baseline.
  2. Start SSR with hotkey-leak/hotkey.conf and --start-recording. Refocus xev, press Super+B once during recording and once after the hotkey pauses recording. Save and quit SSR; inspect xev.log, events.txt, ssr.log, and the saved MKV.
  3. Repeat the SSR recording with hotkey-control/hotkey.conf, changing only the hotkey modifiers to Ctrl+Shift+B. Press that combination at the same two stages and inspect the corresponding event log.

- Expected Behavior:
  The hotkey should start or pause SSR without delivering the configured letter key press to the focused application.

- Basis for Expected Behavior:
  The Recording page hotkey tooltip states: "The program that you are recording will not receive the key press." The same expectation is quoted in upstream issue #814. The Ctrl+Shift+B comparison shows that this build can intercept a configured hotkey without delivering the B key press to xev.

- Actual Behavior:
  SSR processed each Super+B press by stopping and restarting its input/output threads, and the saved MKV was 90,602 bytes. In the target xev log, a B/b KeyPress with Super state 0x40 reached the focused window during both target presses. In the Ctrl+Shift+B comparison, xev received modifier presses but no B KeyPress during the two SSR hotkey presses; its saved MKV was 91,750 bytes. The no-SSR baseline confirms xev receives B when no application grabs the combination.

- Affected Workflow and User Impact:
  A Super-based recording shortcut can also trigger a letter action in the application being recorded. This was observed with Super+B on this X11 desktop.

- Reproducibility:
  Consistently reproducible

### BUG-006: Save dialog drops most of a valid filename containing quoted text

- Environment and Preconditions:
  Use the shared Xorg desktop and fixed SSR build. On the Output page, choose Matroska/H.264 and a writable directory. The target filename is Ubuntu bug #1532483(Kcrash - "Suggest relationship with this bug" button not responding when clicked.) bug reproduce video.mkv; the control is Simple recording test.mkv.

- Steps to Reproduce:
  1. Open the Output page and click Browse beside Save as. In the Save recording as dialog, press Ctrl+L, type the full path ending in the target filename, and press Enter. Inspect the Output page Save as field and the saved output/file setting.
  2. Repeat from a fresh SSR process with the same path prefix and the control filename. Compare the resulting setting.

- Expected Behavior:
  The selected target path should preserve every character of the valid filename, including its quoted phrase and trailing text, as the control path does.

- Basis for Expected Behavior:
  The file chooser is labeled Save recording as and the Output page is labeled Save as. A quote is valid inside a Linux filename; the chosen file path must identify the file the user entered. Upstream issue #423 reports the same exact filename and truncation.

- Actual Behavior:
  After accepting the target dialog entry, the Output page and saved target.conf contained /home/qa/output/verification/save-dialog-name/Suggest relationship with this bug.mkv. The entered prefix and suffix were discarded. The control dialog preserved /home/qa/output/verification/save-dialog-name/Simple recording test.mkv. Both SSR processes remained alive after the dialog and exited 0. This check concerns path selection; no recording was started.

- Affected Workflow and User Impact:
  Choosing a recording filename containing this quoted phrase redirects the output to a different filename, so the recording would be saved under an unexpected name.

- Reproducibility:
  Consistently reproducible

### BUG-007: An expired recording schedule can be activated without any runnable action

- Environment and Preconditions:
  Use the shared Xorg desktop and fixed SSR build. The saved recording schedule contains one Start entry in UTC, two minutes before the current time, and the schedule is initially inactive. The comparison has the same setup with a Start entry 18 seconds in the future. Output is a writable MKV/H.264 path.

- Steps to Reproduce:
  1. Launch SSR with past-target.conf, advance to the Recording page, and open Edit schedule. Confirm that its single Start entry is already in the past relative to Current time. Close the dialog and click Activate schedule; inspect the status and wait five seconds.
  2. Repeat with future-control.conf, whose single Start entry is 18 seconds ahead. Activate its schedule, wait 23 seconds, save and quit, then probe future-control.mkv.

- Expected Behavior:
  Activation should reject or clearly warn that the only Start event has already passed. A schedule marked active should not silently have no runnable event. The near-future comparison should start recording at its scheduled time.

- Basis for Expected Behavior:
  The Recording page offers Activate schedule for timed recording. Showing an active state with Schedule: (none) for a visible Start entry gives no actionable warning that the recording will never start. Later upstream PR #1079 explicitly adds past-date validation and error messages; it supplies intent, while the fixed-pin run supplies the observation.

- Actual Behavior:
  The target dialog displayed Start at 2026-11-19 06:28:39 UTC while Current time was 06:30:46 UTC, without a warning. After activation the button read Deactivate schedule but the status read Schedule: (none); no StartOutput appeared in the log and no target MKV was created during the five-second observation. The future control logged the scheduled StartOutput and saved a playable 137,529-byte MKV lasting 13.558 seconds.

- Affected Workflow and User Impact:
  A persisted schedule whose sole Start time has elapsed can appear activated while it will not record, so a user can miss a scheduled capture. This test covers a previously saved expired entry, not every way of editing dates in the dialog.

- Reproducibility:
  Consistently reproducible

### BUG-008: Pausing a recording resets a manually moved PulseAudio input to the configured source

- Environment and Preconditions:
  Use the shared Xorg desktop and fixed SSR build with PulseAudio. Create two null sinks named med045_route_a and med045_route_b; their monitor sources are indices 3 and 4 in this run. Configure SSR audio input as med045_route_a.monitor and Matroska/H.264/Vorbis output. Move the active SSR source-output to med045_route_b.monitor with pactl.

- Steps to Reproduce:
  1. Start recording through SSR --start-recording. Confirm its PulseAudio source-output initially points to A, then run pactl move-source-output on that stream to B. Confirm the stream now points to B.
  2. In the target run, send record-pause and then record-start through SSR stdin; inspect pactl list source-outputs after resume. Save with record-save and quit.
  3. Repeat the same move in a fresh control run, wait for the same interval without pausing, and inspect the route before saving.

- Expected Behavior:
  After resume, the active recording should continue to use the user-selected B monitor, as the uninterrupted control does. Pausing alone should not silently undo a live audio-route change.

- Basis for Expected Behavior:
  PulseAudio move-source-output changes the destination source of the live recording stream. SSR labels its Pause control as a temporary recording-state change, not an audio-source reset. The recovered body of issue #1051 describes loss of manual routing under PipeWire's PulseAudio emulation; this report is scoped to the observed fixed-pin PulseAudio test.

- Actual Behavior:
  Both runs started on source index 3 (A) and were moved to index 4 (B). The uninterrupted control retained source 4 five seconds later. In the target, pause removed the SSR source-output; after resume SSR created a new source-output (index 9) on source 3, silently reverting to A. Both runs exited 0 and saved nonempty MKV files (93,137 and 87,718 bytes).

- Affected Workflow and User Impact:
  A user who routes SSR to a different microphone or monitor after starting will record from the original source after a pause. This can lose intended audio or capture the wrong source for the remainder of the session.

- Reproducibility:
  Consistently reproducible

### BUG-009: Recording a one-pixel fixed rectangle crashes SimpleScreenRecorder

- Environment and Preconditions:
  Use the fixed 0.4.4-5-g8bab657 source build on Ubuntu 22.04.3 Xorg :0. Select X11 Fixed Rectangle at x=100, y=100, width=1, height=1, 10 FPS, scale video to 640x360, H.264/MKV, and no audio. The width and height controls at this pin accept 1 (PageInput.cpp lines 324-334).

- Steps to Reproduce:
  1. Launch the actual SSR executable with target.conf and --start-recording. Wait four seconds and observe its process exit and target.mkv.
  2. Repeat with control.conf, changing only the source rectangle from 1x1 to 2x2, and save normally.
  3. Inspect summary.json, both application logs, and the control media probe.

- Expected Behavior:
  A one-pixel rectangle accepted by the input controls should either record at the requested scaled output size or produce a clear validation error without crashing or losing the recording.

- Basis for Expected Behavior:
  The fixed-pin Input page labels Width and Height as dimensions of the recorded rectangle and permits values from 0 through SSR_MAX_IMAGE_SIZE. The two-pixel control records successfully with the same encoder and scaling configuration; an accepted input must not terminate the application with SIGSEGV.

- Actual Behavior:
  The 1x1 target started output and X11 input, then exited with code -11 (SIGSEGV) before the four-second observation ended. It left a 0-byte MKV that ffprobe rejected. The 2x2 control stayed alive, exited 0 after Save, and produced a 2,461-byte, 3.7-second MKV with 38 video frames.

- Affected Workflow and User Impact:
  An accepted narrow fixed-area selection can crash SSR and lose the active recording in this scaling configuration. The observed claim is limited to the 1x1 target and 2x2 control; it does not identify the exact crash instruction or claim all one-pixel rectangles fail.

- Reproducibility:
  Consistently reproducible

- Additional Observation:
  An additional archived supported-interface test used a 1x360 X11 fixed rectangle with the same scaling/encoder workflow. The target exited with SIGSEGV (-11) before four seconds and left a zero-byte MKV. A 2x360 control remained alive, exited 0 after Save, and produced 38 decoded frames over 3.7 seconds. This extends the demonstrated boundary from 1x1 to one pixel wide by 360 high.

### BUG-010: OpenGL auto-launch silently fails for an unusable working directory while recording remains active

- Environment and Preconditions:
  SimpleScreenRecorder 0.4.4-5-g8bab657, fixed commit 8bab65713a8cd668a76047fa32059d8df8c7d648, on Ubuntu 22.04.3 x86_64, GNOME/Xorg :0 at 1920x1080. Use the archived executable and its GLInject auto-launch setting. A writable /home/qa/med045-workdir exists. The target working-directory value is ~/med045-workdir, which this launcher does not expand. Each executable wrapper first writes its current directory to a separate marker, then executes the same GLX fixture. Use H.264/MKV, no audio, and 640x360 scaling.

- Steps to Reproduce:

  1. Prepare /home/qa/med045-workdir, /home/qa/work, and /home/qa/output/verification/tilde-glx as writable directories for qa. Copy /opt/swe-gui/fixtures/simplescreenrecorder/glx_fixture to /home/qa/work/glx_fixture and chmod 0755 that working copy. For evaluator replay, copy materials/tilde-target.conf and materials/absolute-control.conf from this reference directory to /home/qa/output/verification/tilde-glx on the task desktop. Each config already points at the following literal paths; do not expand the target working-directory value ~/med045-workdir inside the configuration.
  2. ```text
     Create /home/qa/output/verification/tilde-glx/tilde-target.sh with these exact contents, and chmod 0755 it:

     #!/bin/sh
     printf "%s\n" "$PWD" > /home/qa/output/verification/tilde-glx/tilde-target.marker
     exec /home/qa/work/glx_fixture

     Create absolute-control.sh in the same directory with the same three lines except that its marker filename is absolute-control.marker; chmod 0755 it. Ensure neither marker pre-exists before its case. This preserves the original marker-before-GLX execution order.
     ```
  3. Launch the actual SSR executable with tilde-target.conf and --start-recording; the settings enable OpenGL auto-launch and point to the marker-writing wrapper with working directory ~/med045-workdir. The executable installed by the current package is /opt/swe-gui/apps/simplescreenrecorder/bin/simplescreenrecorder; pass --no-systray --no-redirect-stderr --settingsfile=/home/qa/output/verification/tilde-glx/tilde-target.conf --start-recording and keep stdin available for save/quit commands.
  4. After four seconds inspect the target marker, take the recording-page screenshot, and retain the complete SSR log. Send the exact archived stdin commands record-save followed by quit, each terminated by a newline, and wait for the process to exit.
  5. Use the otherwise matching absolute-control configuration with /home/qa/med045-workdir. After four seconds inspect its independent marker and screenshot, then save and quit.

- Expected Behavior:
  If the configured command cannot be launched because its working directory is unusable, SSR should report that launch failure and give the user an actionable indication rather than silently continuing as though the requested launch succeeded. This does not require shell-style tilde expansion.

- Basis for Expected Behavior:
  The OpenGL settings promise to execute the command in the configured working directory. A failed requested launch needs feedback so that the user can correct the setting. The same pinned application has a The application could not be launched message for the manual Launch now path. The absolute-path control demonstrates that the command wrapper can run in the intended directory; successful video encoding is not needed to establish whether that command launched.

- Actual Behavior:
  The target wrapper marker was absent after four seconds, while the absolute-directory control marker existed and contained /home/qa/med045-workdir. The target screenshot showed the Recording page with Pause recording, 0 FPS input/output and 0 B, without a visible launch-error dialog. Its complete log reported Started page, Started output and Started input and contained no command-launch failure. Both SSR processes subsequently exited 0 after Save/Quit. The absolute control is evidence of successful command launch, not successful GLInject video capture.

- Affected Workflow and User Impact:
  A user relying on automatic application launch receives no actionable feedback that the configured command did not start and can remain in an apparently active recording session with no input. The observation covers this unusable working-directory value; it does not assert that every launch failure is hidden.

- Reproducibility:
  Consistently reproducible
