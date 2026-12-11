# Bug QA Report

## Basic Information

- Software Under Test: HandBrake (GTK and HandBrakeCLI)
- Software Version: HandBrake 20260109112720-fcf9ddf, pinned commit fcf9ddf49ede82f803d755cc5e2b039222d5d9ca
- Shared Test Environment: Fixed HandBrake GTK4 and HandBrakeCLI build 20260109112720-fcf9ddf, commit fcf9ddf49ede82f803d755cc5e2b039222d5d9ca, Ubuntu 22.04 x86_64. Per-report conditions apply: BUG-014 used a German GUI; BUG-015 used the local CLI environment described below.

## Bug List

### BUG-001: Saving a preset in category Ren'Py closes HandBrake and prevents relaunch

- Environment and Preconditions:
  A 640x360, 25 fps garden.mp4 was loaded in the pinned GTK application. The task guest profile stored presets in /home/qa/.ghb/presets.json; the --config argument did not redirect this storage.

- Steps to Reproduce:
  1. Open the New Preset dialog and choose Add New Category.
  2. Enter ApostrophePreset as the preset name and Ren'Py as the category name; verify the apostrophe is visibly present.
  3. Click Save, then launch the same installed ghb binary with the saved profile and source file.

- Expected Behavior:
  The preset saves without closing HandBrake, and the saved category remains usable on the next launch.

- Basis for Expected Behavior:
  The New Preset dialog offers category creation and an enabled Save action. A plain RenPy category saves and allows the same binary to reopen; an apostrophe in a category is ordinary text rather than a request to terminate the application.

- Actual Behavior:
  Immediately after Save, the HandBrake window and process disappeared. presets.json contained ApostrophePreset under the exact category Ren'Py. Relaunch with that profile exited with status 133. Editing only the saved category text from Ren'Py to RenPy allowed the same binary to stay open for eight seconds with its main window visible.

- Affected Workflow and User Impact:
  Creating this preset interrupts the GUI, and the saved category prevents that profile from reopening until the category name is repaired.

- Reproducibility:
  Consistently reproducible

### BUG-002: Subtitle passthrough can set Forced display flag incorrectly

- Environment and Preconditions:
  Pinned HandBrakeCLI; synthetic MKV with an SRT subtitle track marked Default=1, Forced=0 by ffprobe.

- Steps to Reproduce:
  1. Passed subtitle track 1 through to MKV with --subtitle-default=1 and --subtitle-burned=none, without -F; probed the output disposition.

- Expected Behavior:
  The selected default subtitle remains Default=1, Forced=0 when Forced was not requested.

- Basis for Expected Behavior:
  In HandBrakeCLI, --subtitle-default=1 selects the default track while -F selects forced subtitles. The logged job has Forced=false. The input subtitle is Default=1, Forced=0, and the no-default control remains Forced=0; adding a default flag alone should not create a forced flag.

- Actual Behavior:
  HandBrake logged subtitle Passthru, Default and its job JSON set Forced=false, yet the resulting MKV subtitle disposition was Default=1, Forced=1. Control: A no-default pass-through control yielded Default=0, Forced=0; an explicit -F 1 control yielded Default=1, Forced=1. The input remux itself had Default=1, Forced=0.

- Affected Workflow and User Impact:
  Players honoring the forced flag can display this default subtitle when only forced subtitles were intended.

- Reproducibility:
  Consistently reproducible

### BUG-003: Changing a Seconds range can leave the Linux Summary duration stale

- Environment and Preconditions:
  Pinned HandBrake GTK desktop on Ubuntu 22.04/Xorg; a generated 600-second, 320x180 video was loaded with Seconds range controls and Summary visible.

- Steps to Reproduce:
  1. Entered a Seconds range from 00:02:00.00 to 00:03:30.00 and moved focus to the preset area.
  2. Inspected the main Summary, added the job to the queue, and inspected the queued range.
  3. Clicked Edit on that queued job and inspected the main Summary again.

- Expected Behavior:
  The main Summary duration updates to 00:01:30 for the selected 90-second interval.

- Basis for Expected Behavior:
  The Summary duration should describe the range shown in the same window. The selected end 00:03:30 minus start 00:02:00 is 90 seconds; Queue Edit of that saved range makes the same Summary show 00:01:30.

- Actual Behavior:
  After focus moved, the main Summary still showed 00:10:00, the full source duration. Queue Summary retained 00:02:00.00 to 00:03:30.00. As a control, Edit on that saved job refreshed the main Summary to 00:01:30.

- Affected Workflow and User Impact:
  While preparing a job, the main Summary can misstate its selected output duration. The queued range was retained; output loss was not observed in this check.

- Reproducibility:
  Consistently reproducible

### BUG-004: Align A/V start can fail when passthrough audio is present

- Environment and Preconditions:
  Pinned HandBrakeCLI; synthetic MP4 with video start 0.000 s and AAC audio start 0.478 s.

- Steps to Reproduce:
  1. Encoded with AAC passthrough and --align-av, then probed output stream start times.

- Expected Behavior:
  --align-av adds silence or black frames so video and audio start at the same time.

- Basis for Expected Behavior:
  HandBrakeCLI's tested --align-av option is intended to align the initial video and audio timestamps by adding black video or silent audio when needed. The input has a measured 0.478-second audio start offset, and the paired run without the option provides a direct comparison.

- Actual Behavior:
  The output video still starts at 0.000 s and AAC audio at 0.478 s, leaving the source offset unchanged. Control: The same input encoded with AAC passthrough without --align-av also had audio start 0.478 s, showing the target option had no observed effect on this offset.

- Affected Workflow and User Impact:
  The output retains a roughly 478 ms A/V start mismatch that the selected alignment option promises to remove.

- Reproducibility:
  Consistently reproducible

### BUG-005: Exact 60-to-30 fps CFR conversion samples source frames unevenly

- Environment and Preconditions:
  Pinned HandBrakeCLI on Ubuntu 22.04.3. A lossless FFV1 AVI has exactly 240 frames at 60 fps over four seconds; each 160x90 frame encodes its source index as uniform luma. Comb detection and decomb were disabled.

- Steps to Reproduce:
  1. Generate cfr60.avi with the frame-index construction in batch_cli.py and confirm 240 frames at 60/1 fps with ffprobe.
  2. Run HandBrakeCLI -i cfr60.avi -o cfr-30.mp4 -e x264 -q 0 -r 30 --cfr --no-comb-detect --no-decomb.
  3. Decode cfr-30.mp4 to YUV420P and read the first luma byte of each 160x90 frame as the source-frame marker.
  4. Run the same HandBrake command at -r 60 and a separate FFmpeg fps=30 control on the same input; decode their markers.

- Expected Behavior:
  For this exact 2:1 conversion, 120 output frames should select source frames at uniform two-frame intervals and retain the four-second duration.

- Basis for Expected Behavior:
  The source has 240 equally spaced 60 fps frames and the requested output is constant 30 fps, exactly half that rate. Its frame index is directly observable in decoded luma. A same-rate HandBrake encode preserves all 240 sequential markers, while FFmpeg fps=30 produces 120 markers 0,2,4,... under the same measurement.

- Actual Behavior:
  HandBrake produced 121 frames and ffprobe reported 4.034 seconds. The first 16 decoded markers were 0,3,5,6,8,10,11,15,17,18,20,21,23,26,28,30; their steps vary from one to four source frames. The HandBrake 60 fps control had 240 sequential markers; the FFmpeg 30 fps control had 120 uniformly spaced markers.

- Affected Workflow and User Impact:
  A 60 fps source can be converted to a nominal 30 fps stream with uneven source-frame sampling, causing visible cadence changes in moving content. This fixture establishes frame-selection irregularity, not perceptual severity for all videos.

- Reproducibility:
  Consistently reproducible

### BUG-006: Keeping MP4 metadata drops the camera model field

- Environment and Preconditions:
  Pinned HandBrakeCLI 20260109112720-fcf9ddf on Ubuntu 22.04.3. A 3-second synthetic MP4 has creation date 2020-04-05T06:07:08Z, ISO6709 location, camera make MED020CameraCo and camera model MED020Model7 in its format metadata.

- Steps to Reproduce:
  1. Use ffprobe to confirm com.apple.quicktime.model=MED020Model7 in the source MP4.
  2. Run HandBrakeCLI -i camera-source.mp4 -o handbrake-keep.mp4 -e x264 -q 30 --keep-metadata.
  3. Probe the resulting format and stream tags; remux the same source with FFmpeg -map 0 -c copy -map_metadata 0 -movflags use_metadata_tags as a control and probe it.

- Expected Behavior:
  The exported MP4 retains the source camera model when metadata preservation is explicitly requested.

- Basis for Expected Behavior:
  HandBrakeCLI describes --keep-metadata as preserving common source metadata. The camera make and model are paired source fields; make, date and location survive in the HandBrake output. The same-source MP4 remux preserves the exact model tag. The later #8249 patch adds an explicit Model mapping, but the direct target/control metadata comparison is the basis for this report.

- Actual Behavior:
  The source and remux control both have com.apple.quicktime.model=MED020Model7. The HandBrake output has neither model nor com.apple.quicktime.model in format or stream tags. Its make, date and location survive in normalized form, so the observed loss is specifically the camera model.

- Affected Workflow and User Impact:
  Archival transcodes lose the device model used to identify the recording camera.

- Reproducibility:
  Consistently reproducible

### BUG-007: Burned subtitles stretch horizontally when an anamorphic source is resized to square pixels

- Environment and Preconditions:
  Pinned HandBrakeCLI 20260109112720-fcf9ddf on Ubuntu 22.04.3. A 4-second black MKV has 1920x1280 storage, SAR 32:27, DAR 16:9, and an embedded SRT cue “MED020 TEST PAR”; a square-pixel 1920x1080 MKV with the same cue is the control.

- Steps to Reproduce:
  1. Confirm the target source probes as 1920x1280 SAR 32:27 and the control as 1920x1080 SAR 1:1; both have DAR 16:9.
  2. Run each through the same HandBrakeCLI settings: -e x264 -q 30 --crop-mode none -w 1920 -l 1080 --non-anamorphic -s 1 --subtitle-burned=1.
  3. Confirm both MP4 outputs probe as 1920x1080 SAR 1:1, extract a frame at 2 seconds, and measure the non-black subtitle bounding box.

- Expected Behavior:
  The same subtitle text should have the same proportions in both 1920x1080 square-pixel outputs, regardless of the input storage PAR.

- Basis for Expected Behavior:
  The two sources share 16:9 display aspect and the same embedded cue; only their storage geometry and SAR differ. Both final canvases have identical 1920x1080 square-pixel geometry. The square-pixel control demonstrates the normal text proportions under the same encode settings.

- Actual Behavior:
  The target subtitle occupies 571x40 pixels, while the square-pixel control occupies 481x40 pixels. The target is 1.187 times wider with unchanged height, almost the same factor as the source SAR 32/27 (1.185). Both output videos have 1920x1080 storage and SAR 1:1.

- Affected Workflow and User Impact:
  Subtitle text burned into resized anamorphic video appears horizontally stretched to viewers.

- Reproducibility:
  Consistently reproducible

### BUG-008: Automatic crop offsets stay unrotated and clip content after a 90-degree rotation

- Environment and Preconditions:
  Pinned HandBrake GTK 20260109112720-fcf9ddf on Ubuntu 22.04.3/Xorg. A synthetic 640x360 MP4 has asymmetric black margins: 30 top, 10 bottom, 80 left and 20 right, leaving 540x320 active picture. Automatic cropping detects those exact values.

- Steps to Reproduce:
  1. Load asymmetric-border.mp4, open Dimensions and verify Automatic crop reads Top 30, Bottom 10, Left 80, Right 20.
  2. Select Rotation 90°, add one job and encode it; inspect the displayed crop values and probe med020-auto-rotate.mkv.
  3. For a control, return Rotation to Off, switch Cropping to Custom without changing the four detected values, then select Rotation 90°, add and encode a second job; inspect values and probe med020-custom-rotate.mkv.

- Expected Behavior:
  After 90° rotation, crop offsets are rotated with the image and the 540x320 active picture becomes a 320x540 output without clipped content.

- Basis for Expected Behavior:
  The same source and detected crop numbers are used in both jobs. The Custom control demonstrates the application’s own mapping under 90° rotation: Top 80, Bottom 20, Left 10, Right 30, yielding the geometrically expected 320x540 active picture.

- Actual Behavior:
  Automatic crop leaves Top 30, Bottom 10, Left 80, Right 20 unchanged after Rotation 90°; the completed output is 260x600 with a black band and clipped picture. The Custom control rotates those offsets and the completed output is 320x540. Both probes report SAR 1:1.

- Affected Workflow and User Impact:
  An automatic-crop rotated encode can lose real pixels and keep border pixels, changing the image shape and content.

- Reproducibility:
  Consistently reproducible

### BUG-009: Editing the first Seconds queue job imports the later job's end time

- Environment and Preconditions:
  Pinned HandBrake GTK 20260109112720-fcf9ddf on Ubuntu 22.04.3/Xorg. A 120-second synthetic MP4 is open; Seconds is selected in Range. Two jobs use distinct output names.

- Steps to Reproduce:
  1. Set the source range to 00:00:30.00–00:00:45.00, name the output med020-range-first.mkv, and click Add to Queue.
  2. Change the range to 00:01:15.00–00:01:55.00, name the output med020-range-second.mkv, and click Add to Queue.
  3. Open Queue and select the first job. Confirm its summary says Time: 00:00:30.00–00:00:45.00; click Edit and inspect the main Range fields.
  4. As a control, select the second queued job and click Edit; compare its summary and restored fields.

- Expected Behavior:
  Editing the first job restores its saved 00:00:30.00–00:00:45.00 range; each queued job keeps its own end time.

- Basis for Expected Behavior:
  The queue summary is HandBrake's saved representation of the first job. A matched second job in the same source and session restores its own start and end values correctly. The issue's full body describes this exact GTK Seconds sequence; both later comments were read and do not mark it intentional.

- Actual Behavior:
  The first job's queue summary shows 00:00:30.00–00:00:45.00, but Edit displays 00:00:30.00–00:01:55.00, taking the second job's end time. The second job's summary and Edit both show 00:01:15.00–00:01:55.00.

- Affected Workflow and User Impact:
  A user who edits and requeues the earlier job without spotting the changed end field may encode 85 seconds instead of the intended 15 seconds.

- Reproducibility:
  Consistently reproducible

### BUG-010: Seconds range silently cuts the final 28 frames from a 238-frame source

- Environment and Preconditions:
  Pinned HandBrake GTK 20260109112720-fcf9ddf on Ubuntu 22.04.3/Xorg. A synthetic 160x90 MP4 has exactly 238 frames at 30 fps (7.934 s) and no audio. The same loaded source and preset are used for both jobs.

- Steps to Reproduce:
  1. Open 238frames.mp4 in GTK, select Range > Seconds, leave the automatically populated 00:00:00.00-00:00:07.00 fields, and encode med020-seconds-tail.mkv.
  2. Without changing source or preset, select Range > Chapters 1-1 and encode med020-chapters-tail.mkv.
  3. Count decoded video frames in the source and each completed output with ffprobe -count_frames -select_streams v:0; compare output durations.

- Expected Behavior:
  A range initially representing the whole loaded source retains its final 28 frames, as the complete Chapters 1-1 range does.

- Basis for Expected Behavior:
  GTK presents 0-7.00 seconds as the default whole-title Seconds range for a source it identifies as 238 frames; Chapters 1-1 encodes all 238 frames with the same source and preset. The issue reports the same 238-frame/30-fps boundary failure; its captured source has zero comments and no intentional-behavior explanation.

- Actual Behavior:
  The Seconds job is exactly 7.000 seconds with 210 decoded frames. The Chapters control is 7.933 seconds with all 238 frames; the source probe has 238 frames and 7.934 seconds. The Seconds path silently omits the last 28 frames.

- Affected Workflow and User Impact:
  Selecting Seconds for a full-title encode can truncate the end of a video without warning.

- Reproducibility:
  Consistently reproducible

### BUG-011: Switching titles resets a saved Vorbis quality setting to Q5.0

- Environment and Preconditions:
  Pinned HandBrake GTK 20260109112720-fcf9ddf on Ubuntu 22.04.3/Xorg. A directory contains two byte-identical 4-second H.264/AAC MP4 files, loaded as title 1 and title 2. A user preset MED020VorbisQ3 is saved with Audio Selection Behavior set to Vorbis Quality 3.0.

- Steps to Reproduce:
  1. With title-b (title 2) selected, choose Vorbis Quality 3.0 under Audio Selection Behavior, click Audio Reload, and save a new preset named MED020VorbisQ3. Confirm the Audio row shows Quality 3.0.
  2. Change Title to title-a (title 1) in the same source directory without modifying the selected preset, then expand its Audio row.
  3. Add title-a to Queue under a unique output name and compare the saved preset AudioTrackQuality and queued Job AudioList Quality values.

- Expected Behavior:
  Changing title retains the selected preset's Vorbis Quality 3.0 in the Audio row and queued job.

- Basis for Expected Behavior:
  The GUI keeps MED020VorbisQ3 selected, and presets.json stores Vorbis AudioTrackQuality 3.0 with quality enabled. Both title files are byte-identical; the same preset gives Q3.0 before the title switch. The issue's full discussion describes this reset and does not mark it intentional.

- Actual Behavior:
  Before switching, title-b shows Vorbis Quality 3.0. After switching to title-a, the selected preset still reads MED020VorbisQ3 but the Audio row shows Quality 5.0. The real queued job records AudioList Quality 5.0 while the saved preset still records 3.0.

- Affected Workflow and User Impact:
  When batch processing titles, later queued jobs can use a different Vorbis quality than the saved preset without warning.

- Reproducibility:
  Consistently reproducible

### BUG-012: Saving and reapplying a preset to the same source re-enables Forced Only for Foreign Audio Search

- Environment and Preconditions:
  Pinned HandBrake GTK4 on the Ubuntu 22.04/Xorg guest, using a local eight-second 320x180 H.264/AAC MKV with one audio and two ASS subtitle tracks and a test preset profile.

- Steps to Reproduce:
  1. Load the source and select Foreign Audio Scan in Subtitles. Uncheck Forced Subtitles Only and Burn into video; confirm the row reads plain Passthru.
  2. Save a new preset, switch to another preset, then reapply the new one to the same source. Reopen the Foreign Audio Scan row editor.

- Expected Behavior:
  Saving and reapplying this preset to the same source preserves the visible unchecked Forced Subtitles Only setting for Foreign Audio Search.

- Basis for Expected Behavior:
  Issue #2703 explicitly expects Forced Only to stay unchecked after Save and later application. The original issue and all four comments are available as post-freeze source copies. woodstockathbf (association NONE) says "I believe" about FAS selection policy; sr55 (CONTRIBUTOR) links overhaul #1860 and closes as duplicate. Neither explicitly rejects Forced Only persistence as intentional, invalid or fixed; absence of rejection is not maintainer confirmation. The before-save unchecked state and same-source reapplication establish the bounded setting comparison; no Burn persistence guarantee is inferred.

- Actual Behavior:
  Before save the row read Passthru. Immediately after save and after switching presets and reapplying it, the row read Burned Into Video (Forced Subtitles Only); reopening the editor showed both boxes checked.

- Affected Workflow and User Impact:
  Reapplying the saved preset changes the visible Foreign Audio Search Forced Only setting and can require the user to clear it again. This establishes a GUI setting change only.

- Reproducibility:
  Consistently reproducible

### BUG-013: Later-start live preview displays early external SRT cues at the wrong source time

- Environment and Preconditions:
  Pinned HandBrake GTK on Ubuntu 22.04.3/Xorg. A video with a source-time overlay and a two-cue external UTF-8 SRT has Alpha at 0.5–1.2 seconds and Beta at 2.0–3.2 seconds.

- Steps to Reproduce:
  1. Import the external SRT and choose Burned Into Video. Select live-preview position 6 of 10, starting at source overlay 00:00:05.320.
  2. Generate and play the preview; inspect frames at about 0.8 and 2.5 seconds relative to preview start, comparing the source overlay and SRT cue times.

- Expected Behavior:
  A preview beginning at source time 5.32 seconds does not display cues that ended by source time 3.2 seconds.

- Basis for Expected Behavior:
  External subtitle cue times are source-relative. The source-time overlay and exact SRT file place Alpha at 0.5–1.2 seconds and Beta at 2.0–3.2 seconds, so neither belongs in the preview beginning at source time 5.32 seconds. The early-position Alpha screenshot has source overlay 1.640 seconds, already beyond its 1.2-second cue end; it proves renderability with an offset, not correct normal timing.

- Actual Behavior:
  The later preview displays Alpha at source overlay 6.080 seconds and Beta at overlay 7.800 seconds. Those appearances match cue times relative to preview start, although the SRT contains no cues at those source times.

- Affected Workflow and User Impact:
  A user checking subtitles in a later segment sees misplaced captions and can make an incorrect encoding decision. This is a live-preview observation.

- Reproducibility:
  Consistently reproducible

### BUG-014: Right-clicking another preset applies it while opening its context menu

- Environment and Preconditions:
  Pinned HandBrake GTK4 on Ubuntu 22.04.3/Xorg with a source loaded, Fast 1080p30 active, and the dedicated Presets window open. The actual dedicated Presets-window GUI session was displayed in German; the preset names remained as quoted.

- Steps to Reproduce:
  1. Right-click the Very Fast 480p30 row in the dedicated Presets tree while Fast 1080p30 is active.
  2. Inspect the context menu and the main-window active preset breadcrumb; dismiss the menu, then left-click Fast 1080p30 to restore it.

- Expected Behavior:
  Opening a preset context menu leaves the current encode preset unchanged until the user explicitly chooses another preset.

- Basis for Expected Behavior:
  A right-click requests contextual actions rather than applying a preset. The active breadcrumb tracked the earlier deliberate selection and the later left-click restoration in the same GUI session. The available #6467 source is title-only; the functional expectation and bounded active-preset/context-menu observation are the basis here, without inference from unseen discussion or another operating system.

- Actual Behavior:
  The context menu opened, and the main-window active preset immediately changed from Fast 1080p30 to Very Fast 480p30. The deliberate left-click restored Fast 1080p30.

- Affected Workflow and User Impact:
  Inspecting a preset context menu can silently alter the settings for the next encode. This is an applied GUI preset change; no encoded output effect is claimed.

- Reproducibility:
  Consistently reproducible

### BUG-015: SSA global alpha is lost when exported as MP4 soft subtitle style

- Environment and Preconditions:
  Exact fixed-pin HandBrakeCLI on Ubuntu 22.04 x86_64, Linux 6.8.0-1057-aws with 128 logical CPUs, using the test LD_LIBRARY_PATH for the fixed runtime libraries. This is distinct from the GTK guest. Two external ASS files use the same three-second video, cue text ALPHA, timing 0.5–2.5 seconds and borderless shadowless style; global versus primary text alpha is the functional difference (the descriptive Title also differs).

- Steps to Reproduce:
  1. Encode the same source video to MP4 soft subtitles with --ssa-file, once using global \alpha&H80& and once using primary \1a&H80&.
  2. Extract the tx3g subtitle packets and compare the styl text-color alpha byte; extract the cue text and timing as a control.

- Expected Behavior:
  Equivalent half-opacity SSA global and primary text alpha tags produce the same text opacity in corresponding tx3g style records.

- Basis for Expected Behavior:
  The two source ASS variants render byte-identically through FFmpeg/libass. They differ only in equivalent alpha tag spelling, while identical source video, cue timing and output options control the conversion.

- Actual Behavior:
  Both encodes completed and each muxed one ALPHA cue at 0.5–2.5 seconds. The tx3g styl record differs at its final text-color alpha byte: global-alpha output 0xff (opaque) versus primary-alpha control 0x7f (half opacity).

- Affected Workflow and User Impact:
  Soft subtitle text from a global-alpha SSA style appears fully opaque where the authored subtitle specifies half opacity. This was observed through the supported CLI import/export path, not the GTK GUI.

- Reproducibility:
  Consistently reproducible

### BUG-016: Raw VOB scans omit a DVD subtitle stream with substream ID 0x30

- Environment and Preconditions:
  Assigned fixed HandBrake build 20260109112720-fcf9ddf on the Ubuntu 22.04 GTK/CLI environment. Two synthetic raw VOB inputs each contain the same video/audio and one DVD subtitle stream. Their 4,190,208-byte files differ only at two private-substream ID bytes: target 0x30 and control 0x20. A separate raw VOB contains 22 DVD subtitle streams.

- Steps to Reproduce:
  1. Scan high-0x30.vob with the fixed HandBrakeCLI and inspect the reported subtitle tracks.
  2. Scan low-0x20.vob with the same CLI as the matched control; compare the saved ffprobe stream identities.
  3. Open the high-ID and low-ID inputs in the fixed GTK GUI and compare the source track-count summaries.
  4. Scan the existing 22-stream raw VOB with the same fixed CLI and count the listed VOBSUB tracks.

- Expected Behavior:
  A raw VOB scan recognizes the DVD subtitle stream when its private-substream ID is 0x30, as it does for the otherwise identical 0x20 control, and does not silently omit streams solely because their IDs exceed 0x2f.

- Basis for Expected Behavior:
  Issue #5364 describes this same raw-VOB enumeration failure: 22 subtitle streams are present but HandBrake lists only IDs 0x20 through 0x2f. Saved ffprobe records identify both matched inputs as dvd_subtitle; the inputs differ only in the two ID bytes. The fixed-pin CLI and GTK source summaries independently expose the same high-ID omission. The original issue body is available.

- Actual Behavior:
  The high-ID CLI scan lists no subtitle track, while the low-ID control lists one VOBSUB track. The GTK source summary likewise omits the high-ID subtitle and recognizes one subtitle for the low-ID control. The 22-stream input produces only 16 listed VOBSUB tracks.

- Affected Workflow and User Impact:
  The omitted subtitle cannot be selected from the scanned raw VOB for subsequent subtitle handling. This report establishes scan and selection availability only.

- Reproducibility:
  Consistently reproducible
