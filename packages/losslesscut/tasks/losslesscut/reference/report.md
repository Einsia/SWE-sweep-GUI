# Bug QA Report

## Basic Information

- Software Under Test: LosslessCut
- Software Version: 3.70.2; pinned commit 61d13a7cce714963fca3de0d96aa396c434cd108; installed binary and app.asar hashes verified against the selected build receipt
- Shared Test Environment: Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic x86_64, Xorg 1920x1080, en_US.UTF-8 command locale, ffmpeg 4.4.2. Guest system zone sampled as Asia/Hong_Kong (+08:00).

## Bug List

### BUG-001: WebP snapshot at 95% quality is saved with ffmpeg quality 3 and loses detail

- Environment and Preconditions:
  LosslessCut 3.70.2 has detail.mp4 (640x360 H.264) open at 00:00:00.000. In Settings, Snapshot capture format is WebP and Snapshot capture quality displays 95%.

- Steps to Reproduce:
    1. Open the 4-second detail.mp4 fixture in the pinned LosslessCut GUI and pause at 00:00:00.000.
    2. In Settings, select WebP for Snapshot capture format and set Snapshot capture quality to 95%; close Settings.
    3. Click the camera snapshot button and inspect detail-00.00.00.000.webp in the source directory.

- Expected Behavior:
  The captured WebP should apply the selected 95% quality on WebP's 0-100 scale and preserve the frame's fine visual detail.

- Basis for Expected Behavior:
  The GUI labels the control Snapshot capture quality and displays 95%; WebP uses a 0-100 quality scale, so the 95% setting should be comparable to a direct q95 WebP encode. A direct WebP q95 encode of this same frame provides an operational comparison.

- Actual Behavior:
  The real GUI capture invokes ffmpeg with -q:v 3 and saves a 2,880-byte WebP. Its bytes exactly match a direct q3 encode. The same-frame q95 control is 14,786 bytes and has SSIM 0.994765 against a PNG reference, versus 0.954868 for the captured file; checker details visibly degrade.

- Affected Workflow and User Impact:
  Users requesting a high-quality still frame obtain a low-quality WebP, which can obscure detail needed for inspection or reuse.

- Reproducibility:
  Consistently reproducible

### BUG-002: Extracting an XML attachment assigns an undefined .bin filename

- Environment and Preconditions:
  In the pinned LosslessCut 3.70.2 desktop GUI, input.mkv contains H.264 video and an attachment stream with filename=file.xml and mimetype=text/xml but no codec_name. The 21-byte XML fixture is retained with the MKV.

- Steps to Reproduce:
    1. Open input.mkv in LosslessCut and open Tracks (2/2).
    2. On the attachment row, select Extract this track as file and confirm extraction.
    3. Inspect the file created beside input.mkv and compare its name and bytes with the attachment metadata and original file.xml.

- Expected Behavior:
  The extracted attachment should retain its XML extension from the embedded filename, producing a usable .xml file rather than an undefined .bin name.

- Basis for Expected Behavior:
  The MKV attachment stream explicitly carries filename=file.xml and mimetype=text/xml. The Tracks command offers to extract that stream as a file, and direct FFmpeg extraction of the same stream saves control-extracted.xml with the correct bytes. The post-pin repair patch also describes deriving the extension from the attachment filename when codec_name is absent.

- Actual Behavior:
  The GUI shows Track has been extracted, but the application invokes FFmpeg with output input-stream-1-attachment-undefined.bin. That 21-byte output is byte-identical to file.xml; the wrong name and .bin extension are the observed failure, not lost content.

- Affected Workflow and User Impact:
  Users extracting XML or other attachments without a codec_name receive generic .bin files with undefined in the name, so downstream tools and file associations cannot identify the original type by extension without manual renaming.

- Reproducibility:
  Consistently reproducible

### BUG-003: Frame-number extraction overwrites images from earlier selected segments

- Environment and Preconditions:
  Pinned LosslessCut 3.70.2 GUI has 8-second, 25-fps H.264 clip.mp4 open with the clip-proj.llc project. Two segments are selected: 00:00:01.000–00:00:02.000 and 00:00:05.000–00:00:06.000. Snapshot capture format is JPEG and frame file naming is Frame number.

- Steps to Reproduce:
    1. Open clip-proj.llc, which references clip.mp4, in the pinned desktop GUI; confirm both one-second segments in the right panel.
    2. With the GUI open, POST an empty JSON object to /api/action/extractSelectedSegmentsFramesAsImages; observe the desktop success dialog.
    3. After the success dialog, inspect clip-*.jpeg beside the source and compare the first output image with direct extracts from the two selected intervals.

- Expected Behavior:
  Both selected intervals should be represented: 25 frames from each interval, 50 JPEGs total, with the first interval still present after processing the second.

- Basis for Expected Behavior:
  The GUI displays two selected 1-second segments at 25 fps and reports Frames have been extracted. The action promises extraction from selected segments; separate direct FFmpeg controls show that each interval yields 25 JPEG frames.

- Actual Behavior:
  The GUI reported success, yet only clip-01.jpeg through clip-25.jpeg remained. The application log shows two FFmpeg commands, one at -ss 1 and one at -ss 5, both writing with -y to clip-%02d.jpeg. The retained first image is much closer to the second-interval control than the first (mean absolute RGB difference about 0.45 versus 17.89), confirming overwrite of the earlier interval.

- Affected Workflow and User Impact:
  A user exporting frames from multiple selected scenes silently loses images from earlier scenes, even though the GUI says extraction succeeded.

- Reproducibility:
  Consistently reproducible

### BUG-004: Splitting a 10-second video into 0.1-second intervals adds an empty 101st segment

- Environment and Preconditions:
  Pinned LosslessCut 3.70.2 desktop GUI on Ubuntu 22.04.3/Xorg; fixed-duration-10s.mp4 is a 10.000000-second, 25-fps H.264 video.

- Steps to Reproduce:
    1. Open fixed-duration-10s.mp4 in the GUI.
    2. Choose Segments > Create fixed duration segments, enter 00:00:00.100, and confirm.
    3. Inspect the final row of Segments to export. Reopen the same video and repeat with 00:00:01.000 as a normal control.

- Expected Behavior:
  A 10-second video divided into exact 0.1-second intervals has 100 nonempty segments, ending at 00:00:10.000.

- Basis for Expected Behavior:
  The command promises segments of the specified length; 10 / 0.1 = 100. The post-pin PR #3211 explicitly identifies the accumulated floating-point extra-segment error, and the same GUI creates exactly ten 1-second segments on this input.

- Actual Behavior:
  After the 0.1-second split, the desktop GUI displays row 101 with start and end both 00:00:10.000, Duration 0:00, 0 ms, 0 frames, and ~0B. The 1-second control displays only ten segments, ending with 00:00:09.000–00:00:10.000 and 25 frames.

- Affected Workflow and User Impact:
  An unusable empty segment appears in the export list.

- Reproducibility:
  Consistently reproducible

### BUG-005: A named MOV audio track loses its name after a successful export

- Environment and Preconditions:
  Pinned LosslessCut 3.70.2 on Ubuntu 22.04.3/Xorg with its bundled FFmpeg 8.1.3. named-bundled.mov is a six-second MPEG-4/AAC MOV; ffprobe shows audio stream 1 has name=Dialogue. Export confirmation is disabled in the test settings.

- Steps to Reproduce:
    1. Open named-bundled.mov in the running desktop GUI through the documented POST /api/action/openFiles endpoint and confirm its title in the window.
    2. With the GUI open, POST /api/action/export and wait for the desktop Success/Export is done dialog.
    3. Probe the produced named-bundled-00.00.00.000-00.00.06.000.mov audio stream and compare its name tag with the input and the bundled-FFmpeg control.

- Expected Behavior:
  A stream-copy MOV export with metadata preservation should keep the source audio track name Dialogue.

- Basis for Expected Behavior:
  The source audio stream has name=Dialogue; the app invokes -map_metadata 0 and reports a successful export. Post-pin PR #3214 explains that MOV reads the track name as name while its muxer writes it from title. The same bundled FFmpeg preserves the name when explicitly given -metadata:s:a:0 title=Dialogue.

- Actual Behavior:
  The GUI reports Export is done and the output MOV is playable, but ffprobe shows only handler_name=SoundHandler on audio stream 1; name=Dialogue is absent. The application log records a stream-copy export with -map_metadata 0 but no conversion from name to title.

- Affected Workflow and User Impact:
  Audio track labels disappear from an otherwise successful cut, making named dialogue or language tracks harder to identify in downstream players and editors.

- Reproducibility:
  Consistently reproducible

### BUG-006: An Escape shortcut saved with the editor ESC button cannot trigger its action

- Environment and Preconditions:
  Pinned LosslessCut 3.70.2 desktop GUI on Ubuntu 22.04.3/Xorg. In the keyboard shortcut editor, the ESC helper button was used to save an Escape binding for Toggle dark mode; the app config records keys=esc for that action. The advanced view and dark theme were active.

- Steps to Reproduce:
    1. In the keyboard shortcut editor, choose Toggle dark mode, click the ESC helper button, and save the binding.
    2. Return focus to the real LosslessCut window, capture its dark theme, press Escape, and capture the window again.
    3. As a normal control, click the advanced-view Toggle dark mode button and capture the same window.

- Expected Behavior:
  Pressing Escape with the saved binding should invoke Toggle dark mode and change the application theme.

- Basis for Expected Behavior:
  The editor offers an ESC helper button and saves the binding for the selected action. PR #3203 identifies that this helper stores the legacy esc token while the keyboard handler matches KeyboardEvent.code Escape. The actual theme button provides a working control for the selected action.

- Actual Behavior:
  The saved config contains {"action":"toggleDarkMode","keys":"esc"}. Pressing Escape left the app dark: stable background pixels at (1700,300) were RGB (42,42,42) both before and after. Clicking the theme button changed that pixel to (232,232,232), and the config theme became light.

- Affected Workflow and User Impact:
  A user who assigns Escape through the provided shortcut editor cannot trigger the selected action with that key; the saved shortcut appears configured but is unusable.

- Reproducibility:
  Consistently reproducible

### BUG-007: Preserving all MP4 metadata silently removes an attached cover image

- Environment and Preconditions:
  Pinned LosslessCut 3.70.2 on Ubuntu 22.04.3/Xorg with bundled FFmpeg 8.1.3. input.mp4 is a four-second H.264 MP4 with an MJPEG attached_pic stream and title=Cover test. Export confirmation is disabled. The app is launched with the documented --settings-json option; preserveMovData=true selects Preserve all MP4/MOV metadata.

- Steps to Reproduce:
    1. Open input.mp4 in the pinned desktop GUI with preserveMovData=true and confirm the input has the attached picture stream using the bundled ffprobe.
    2. Invoke the documented POST /api/action/export while the GUI is open and wait for its Export is done dialog.
    3. Probe the output MP4 for attached_pic. Repeat from the same input with preserveMovData=false as a normal control, and compare the extracted cover JPEG bytes.

- Expected Behavior:
  Preserving all MP4/MOV metadata during a stream-copy export should retain the selected attached cover picture, as the ordinary export does.

- Basis for Expected Behavior:
  The source MP4 contains an attached_pic MJPEG stream, and the app command maps both source streams. The normal app export with preserveMovData=false retains attached_pic and the exact JPEG bytes. PR #3207 describes the conflict between use_metadata_tags and attached pictures and the intended cover-preserving behavior.

- Actual Behavior:
  The GUI reports Export is done. With preserveMovData=true, its FFmpeg command maps both streams but adds -movflags use_metadata_tags; the output contains only H.264 stream 0 and no attached_pic stream. With preserveMovData=false, the app command omits that flag and the output contains MJPEG attached_pic stream 1 whose extracted JPEG SHA256 equals the source cover.

- Affected Workflow and User Impact:
  A user choosing Preserve all MP4/MOV metadata can unknowingly lose cover art from the exported video while the app reports success.

- Reproducibility:
  Consistently reproducible

### BUG-008: Invalid shift amount silently leaves the segment dialog open

- Environment and Preconditions:
  Pinned LosslessCut 3.70.2 desktop GUI on Ubuntu 22.04.3/Xorg. The ten-second fixed-duration-10s.mp4 is open with existing timeline segments. The Segments > Shift all segments on timeline dialog is available.

- Steps to Reproduce:
    1. Open Segments > Shift all segments on timeline.
    2. Enter potato in Shift start by, leave Shift end by empty, and click Confirm.
    3. Observe the dialog; then replace potato with 00:00:00.100 and click Confirm as a normal control.

- Expected Behavior:
  The invalid shift amount should produce a visible validation message explaining that a timestamp is required, so the user can correct the input.

- Basis for Expected Behavior:
  The dialog requests a time shift and displays the example 00:00:00.000. The same dialog accepts a valid timestamp and changes the timeline. Issue #3166 records this exact silent failure and requests a visible timestamp error.

- Actual Behavior:
  After Confirm with potato, the dialog stays open with potato still in the input and no visible error or highlighted field. Entering 00:00:00.100 in the same field and confirming closes the dialog and updates the segment list.

- Affected Workflow and User Impact:
  A user mistyping the shift amount receives no explanation for the stalled operation and cannot tell which value to correct.

- Reproducibility:
  Consistently reproducible

### BUG-009: Deleted segments reappear when reopening a video with an auto-saved project

- Environment and Preconditions:
  Pinned LosslessCut 3.70.2 desktop GUI on Ubuntu 22.04.3/Xorg. Auto-save project file is enabled. The six-second stale-source.mp4 is open, and a 1–4 second segment has been saved to stale-source-proj.llc beside the video.

- Steps to Reproduce:
    1. Open stale-source.mp4, set Mark In to 1 second and Mark Out to 4 seconds, and wait for the project file to be saved.
    2. Remove the current segment. Confirm that the segment list says there are no segments to export, then wait beyond the auto-save debounce.
    3. Close the video and reopen the same file. Compare the segment list with the project file saved before deletion.
    4. As a control, close the video, move the stale .llc file aside, and reopen the same video.

- Expected Behavior:
  Deleting the only segment should persist across a close and reopen. The deleted 1–4 second edit must not return from an obsolete project file.

- Basis for Expected Behavior:
  The GUI shows no segments after Remove current segment. The open PR #3110 describes this exact stale-project failure and its intended deletion behavior. With the same video and the obsolete .llc removed, the app opens in its ordinary initial 0–6 second state.

- Actual Behavior:
  After deletion the GUI shows no segments, but stale-source-proj.llc remains byte-identical to the saved project containing the 1–4 second segment. Reopening the video loads that deleted 1–4 second segment again. When the stale file is moved aside, reopening shows the ordinary 0–6 second initial segment instead.

- Affected Workflow and User Impact:
  A user who clears a saved edit can later reopen the source and unknowingly work from the deleted segment, causing stale cuts to be exported or edited.

- Reproducibility:
  Consistently reproducible

### BUG-010: Smart Cut merge fails when video starts after audio in a valid MP4

- Environment and Preconditions:
  Pinned LosslessCut 3.70.2 desktop GUI on Ubuntu 22.04.3/Xorg. A nine-second H.264/AAC MP4 has audio starting at 0 and video at 0.840 seconds. A version-2 .llc project selects 0–2 and 3–5 seconds; Smart Cut and Merge cuts are enabled.

- Steps to Reproduce:
    1. Open the provided target/source.mp4 and source-proj.llc in the pinned GUI with Smart Cut and Merge cuts enabled.
    2. Export the selected intervals to MP4. Inspect the error dialog, application log, output directory, and replayed 0.800-second encode fragment.
    3. As controls, export the byte-identical source with Smart Cut disabled; then export the matching zero-video-PTS source with Smart Cut enabled.

- Expected Behavior:
  Smart Cut should complete and create a merged MP4 containing the source video and audio for the selected intervals.

- Basis for Expected Behavior:
  The source is a valid MP4 opened by the GUI. Ordinary cut exports it, and Smart Cut exports the zero-video-PTS control. The complete issue #2494 discussion identifies a nonzero video start and a pre-keyframe fragment shorter than that offset as the trigger; its three visible comments are archived with no next timeline page.

- Actual Behavior:
  The target GUI reports “Unable to export this file” and creates no merged MP4. Its log encodes a 0.800-second first fragment, then attempts concat with explicit video/audio stream maps. Replaying its encode command yields an audio-only file with no video stream. The ordinary-cut and zero-video-PTS Smart Cut controls both create merged MP4s containing video and audio.

- Affected Workflow and User Impact:
  A user with a legitimate MP4 whose video starts later than its audio cannot finish a Smart Cut merge and must change the input or abandon Smart Cut.

- Reproducibility:
  Consistently reproducible

### BUG-011: Batch merge fails when an input filename contains a line break

- Environment and Preconditions:
  Pinned LosslessCut 3.70.2 desktop GUI on Ubuntu 22.04.3/Xorg. Two valid six-second MP4s have identical bytes. The target second filename is part\nB.mp4 with a literal LF; the control filename is part-B.mp4.

- Steps to Reproduce:
    1. Open part-A.mp4 and add part\nB.mp4 to the batch list through the documented openFiles action.
    2. Open Merge/concatenate files, verify both files have green compatibility checks, and click Merge files.
    3. Repeat with byte-identical files named part-A.mp4 and part-B.mp4; compare the GUI dialogs and output files.

- Expected Behavior:
  The two codec-identical MP4s should concatenate into a playable twelve-second MP4 without renaming a valid source file.

- Basis for Expected Behavior:
  Issue #2891 explicitly reports that concatenating a file with a newline in its path fails. The GUI accepts and marks both inputs compatible. Linux permits LF in a basename, and the same pinned GUI merges the byte-identical control pair when only the second basename is changed.

- Actual Behavior:
  The LF-filename target reports Unable to merge files and creates no merged MP4. The normal-filename control reports Files merged! and creates a 949,745-byte MP4 with 12.000-second duration.

- Affected Workflow and User Impact:
  A user must rename a valid clip whose filename contains a line break before batch joining it with another clip.

- Reproducibility:
  Consistently reproducible

### BUG-012: Setting a new cover frame leaves the old cover as the first attached picture

- Environment and Preconditions:
  Pinned LosslessCut 3.70.2 GUI on Ubuntu 22.04.3/Xorg. The four-second H.264 target MP4 has an existing red JPEG cover. The control MP4 contains the identical H.264 stream without that old cover.

- Steps to Reproduce:
    1. Open the target MP4 in LosslessCut and seek to 00:00:02.000.
    2. Set the current frame as cover art using the documented captureSnapshotAsCoverArt action. Export the full segment with Preserve all MP4/MOV metadata disabled.
    3. Probe the output and extract both attached-picture streams. Repeat with the no-old-cover control and compare.

- Expected Behavior:
  The newly selected frame should become the effective cover; an obsolete cover should not remain the first attached picture.

- Basis for Expected Behavior:
  The action says it sets the current frame as cover art. In issue #2884, the maintainer identified an existing attached picture as causing the newly chosen cover not to take effect and recommended disabling the old track. The same-video control exports only the selected new frame.

- Actual Behavior:
  The target GUI reports success but exports two attached pictures. Stream 1 matches the old red cover byte-for-byte (SHA256 ab0f748c...30a2ed); stream 2 matches the selected 2-second JPEG (SHA256 9c506953...ef49c). The no-old-cover control exports one attached picture matching the selected JPEG. Both input video streams have the same SHA256 streamhash.

- Affected Workflow and User Impact:
  A user replacing an existing cover receives an MP4 whose first attached picture is still obsolete. Cover selection is ambiguous, and consumers that choose the first attached picture show the old image.

- Reproducibility:
  Consistently reproducible

### BUG-013: Merging two H.264 cuts reverses decoded-frame presentation time at the join

- Environment and Preconditions:
  Pinned LosslessCut 3.70.2 GUI on Ubuntu 22.04.3/Xorg. The eight-second, 25-fps H.264 source.mp4 has one video stream. source-proj.llc selects 0-2 and 4-6 seconds; Merge and Separate cuts is enabled and Preserve chapters is disabled.

- Steps to Reproduce:
    1. Open source.mp4 with source-proj.llc in the pinned GUI and export the two selected cuts with Merge and Separate cuts.
    2. Confirm the GUI success message and retain the two individual outputs and final merged MP4.
    3. Use FFprobe -show_frames -show_entries frame=best_effort_timestamp_time -of json on the source, individual files and merged file. Compare adjacent decoded-frame times at the join.

- Expected Behavior:
  Decoded-frame presentation time in the merged MP4 should remain ordered across the join.

- Basis for Expected Behavior:
  The source and both individual outputs have no backward decoded-frame timestamps. Issue #2921 describes merge-only timestamp discontinuities; ordered presentation time is required for normal playback sequencing.

- Actual Behavior:
  The GUI reports success, but adjacent merged frames move from 2.160 seconds back to 2.080 seconds at the join, an 80 ms reversal. FFprobe finds no backward step in the source or either individual output. The first cut contains a 2.160 s terminal picture and the next starts at 2.080 s; that overlap is a possible contributor, not proof of a shared fix.

- Affected Workflow and User Impact:
  The merged MP4 has a timestamp reversal that can disturb playback and time-based editing at the join; no particular player's pause was measured.

- Reproducibility:
  Consistently reproducible

### BUG-014: CUE import turns the final audio track into a zero-length marker

- Environment and Preconditions:
  Pinned LosslessCut 3.70.2 GUI on Ubuntu 22.04.3/Xorg. A ten-second MP3 is open. The CUE sheet defines three audio tracks starting at 0, 3 and 7 seconds, with no later end marker. Separate-files export is selected. The GUI operations use the documented HTTP actions.


- Steps to Reproduce:
    1. Open the supplied source.mp3 in LosslessCut and import target/tracks.cue as a CUE project using the documented openFiles action or Import project > CUE sheet file.
    2. Inspect the final segment in the GUI and export the selected segments as separate MP3 files.
    3. Repeat with the byte-identical MP3 and control/tracks.cue, whose only change is a dummy track marker at 10 seconds. Compare the saved projects, segment list and exported files.

- Expected Behavior:
  The third track should span 7 seconds to the end of the 10-second audio file and be available for export without a dummy fourth track.

- Basis for Expected Behavior:
  CUE indexes identify track starts; issue #3229 explicitly reports the missing final-track duration. The control CUE, differing only by an end marker, makes the same pinned GUI retain and export the third track.

- Actual Behavior:
  The target GUI shows the third track as a marker at 7 seconds, reports only 7 seconds of total segments, and exports only the first two MP3s. Its saved project has no end for track Three. The control GUI shows track Three as 7-10 seconds, reports 10 seconds total and exports a third MP3 (48,945 bytes; FFprobe duration 2.931361 seconds due MP3 packet boundaries).

- Affected Workflow and User Impact:
  Importing a normal CUE sheet without a synthetic end marker drops the last track from separate-files export, leaving the end of the album unexported.

- Reproducibility:
  Consistently reproducible

### BUG-015: Importing a CSV with an invalid Start silently cuts from zero

- Environment and Preconditions:
  Pinned LosslessCut 3.70.2 GUI on Ubuntu 22.04.3/Xorg. A six-second H.264 MP4 is open; a CSV project has the header Start,End,Name and one segment row. The GUI operations use the documented HTTP actions.


- Steps to Reproduce:
    1. Open target/source.mp4 in the GUI and import target/segments.csv, whose row is garbage,3,Scene, using the documented openFiles action or File > Import project > Times in seconds (CSV).
    2. Inspect the segment list and export the imported segment. Probe the resulting MP4 and inspect the saved project.
    3. Repeat in the control directory with the byte-identical source MP4 and control/segments.csv, whose only change is a valid Start value of 2.

- Expected Behavior:
  The invalid garbage start time should be rejected with an actionable import error. It must not be converted to a valid zero-second start that changes the exported media range.

- Basis for Expected Behavior:
  The CSV format labels the field Start; a non-time string cannot express a cut boundary. The valid control produces the intended 2–3-second segment. The pinned parser's own invalid-time branch promises an error for invalid start or end values, but an undefined parse result is replaced by zero before that check.

- Actual Behavior:
  The target GUI silently accepts the CSV as a 0–3-second segment. Its auto-saved .llc project records start: 0, and the actual export is a 3.000000-second MP4. The control GUI/project records 2–3 seconds and exports a 1.000000-second MP4. Both exports report success; the input MP4 SHA256 is identical across the two runs.

- Affected Workflow and User Impact:
  A typo in an imported edit list can silently include footage from the beginning of the source, exposing or retaining content that the user intended to cut away.

- Reproducibility:
  Consistently reproducible

### BUG-016: Inverting named segments assigns their names to excluded footage

- Environment and Preconditions:
  Pinned LosslessCut 3.70.2 GUI on Ubuntu 22.04.3/Xorg. The six-second H.264 MP4 has two selected segments: 1–2 seconds named Secret and 4–5 seconds named Public.

- Steps to Reproduce:
    1. Open target/source.mp4 with the supplied source-proj.llc project and confirm the two named intervals in the segment list.
    2. Invoke Segments > Invert all segments, or the documented invertAllSegments action. Inspect the new segment list and export separate files.
    3. On the byte-identical control media and project, invoke Segments > Fill gaps, or the documented fillSegmentsGaps action, and inspect the names of the newly created complementary intervals.

- Expected Behavior:
  The new 0–1, 2–4 and 5–6-second inverse intervals should have neutral labels. Their content is outside the original Secret and Public selections, so those names should remain attached only to their original intervals.

- Basis for Expected Behavior:
  Invert all segments selects the complement of the original ranges. The same fixed GUI's Fill gaps action creates those complementary ranges with empty names, and the fixed source explicitly strips inherited names in that path.

- Actual Behavior:
  The target saved project and GUI name the inverse 2–4-second interval Secret and the 5–6-second interval Public. The target export writes real MP4 files whose names contain these incorrect labels. The same-project Fill gaps control leaves all three generated gap names empty while keeping the original labels on 1–2 and 4–5 seconds.

- Affected Workflow and User Impact:
  Users who invert labeled selections can receive segment lists and exported files that describe the excluded scenes rather than the retained scenes, making subsequent review and file handling unreliable.

- Reproducibility:
  Consistently reproducible

### BUG-017: Splitting a tagged segment drops its custom tags from both parts

- Environment and Preconditions:
  Pinned LosslessCut 3.70.2 GUI on Ubuntu 22.04.3/Xorg. A six-second H.264 MP4 has a selected 1–5-second segment named Scene with custom tag location=Hall in its LLC project. The GUI operations use the documented HTTP actions.


- Steps to Reproduce:
    1. Open target/source.mp4 with source-proj.llc; confirm the 1–5-second segment and its tag in the supplied project.
    2. Seek to 3 seconds and use Segments > Split current segment, or the documented splitCurrentSegment action. Inspect the saved LLC project and export the two resulting segments.
    3. On byte-identical control media and project, seek to 3 seconds and use setCutStart to change the original segment to 3–5 seconds; compare the tag on that matching interval.

- Expected Behavior:
  Both new parts of the original tagged segment should retain location=Hall. A boundary edit should not silently discard segment metadata.

- Basis for Expected Behavior:
  LosslessCut documents custom segment tags and their use in filename templates. The same fixed GUI preserves location=Hall when the existing segment's start is changed to 3 seconds; splitting should preserve the original segment metadata for both derived parts.

- Actual Behavior:
  The target saved project contains 1–3-second Scene 1 and 3–5-second Scene 2 with no tags field, and both real GUI exports complete. The matching 3–5-second control segment retains tags: { location: 'Hall' } and also exports successfully. The pinned split path constructs the two new segments without passing tags.

- Affected Workflow and User Impact:
  Splitting a tagged editing segment silently removes metadata from the project. Subsequent filtering or tag-based output naming can no longer use those values without manual reentry.

- Reproducibility:
  Consistently reproducible

### BUG-018: Timestamp-named extracted frames are labeled one frame too late

- Environment and Preconditions:
  Pinned LosslessCut 3.70.2 GUI on Ubuntu 22.04.3/Xorg. The 25-fps H.264 source.mp4 has a selected 1.000-2.000-second segment. JPEG extraction uses Frame timestamp file naming. The documented HTTP action opens the real GUI dialog; xdotool supplies the dialog input.


- Steps to Reproduce:
    1. Open target/source.mp4 and its supplied 1-2-second project. In Settings, choose Frame timestamp for extracted video frame file names.
    2. Invoke Extract frames from current segment as image files (the documented extractCurrentSegmentFramesAsImages action) and choose Capture every single frame as an image in the real GUI dialog.
    3. Repeat on byte-identical control/source.mp4 and project with Frame number naming and the same extraction choice; compare all output files with the source frame times.

- Expected Behavior:
  The 25 images should be named for their source frame timestamps, 1.000 through 1.960 seconds.

- Basis for Expected Behavior:
  The advanced setting explicitly promises frame timestamp names. FFprobe lists this source's frame PTS as 1.000, 1.040,.. 1.960 seconds across the selected interval. The frame-number control provides the same 25 extracted images.

- Actual Behavior:
  The target filenames run from source-00.00.01.040.jpeg through source-00.00.02.000.jpeg, one 0.040-second frame late. The first and last images are byte-identical to the control's source-01.jpeg and source-25.jpeg; both GUI sessions show extraction success. The pinned code adds frameNum / fps to the segment start even though the first sequence number is 1.

- Affected Workflow and User Impact:
  Timestamp filenames misstate every image's source time, so frame-based review, alignment or reassembly can use the wrong temporal position.

- Reproducibility:
  Consistently reproducible

### BUG-019: Importing an MPlayer EDL silently omits the retained tail after the last cut

- Environment and Preconditions:
  Pinned LosslessCut 3.70.2 GUI on Ubuntu 22.04.3/Xorg. Six-second H.264 source.mp4 and MPlayer cuts.edl containing 2 3 0, a type-0 cut-away from 2 to 3 seconds.

- Steps to Reproduce:
    1. Open target/source.mp4 and import target/cuts.edl using File > Import project or the documented openFiles action.
    2. Inspect the saved LLC project, export separate segments, and list the output MP4 files.
    3. On byte-identical control/source.mp4, import control/keep.csv specifying the expected complementary 0-2 and 3-6-second intervals; export and compare.

- Expected Behavior:
  The cut-away EDL should retain and export both 0-2 seconds and the 3-6-second tail.

- Basis for Expected Behavior:
  MPlayer EDL type 0 marks footage to cut away. The equivalent CSV control explicitly gives its complement on the same six-second source. The pinned parser calls invertSegments without media duration.

- Actual Behavior:
  The target saved project has a 0-2-second segment and a start=3 segment without an end; only the first MP4 is exported. The control project has explicit 0-2 and 3-6-second segments and both MP4 exports complete. The last inverse EDL interval is treated as a non-exported marker.

- Affected Workflow and User Impact:
  Users importing cut-away EDL files can silently omit all retained footage after the last cut from their exports.

- Reproducibility:
  Consistently reproducible

### BUG-020: Byte-size timeline division appends an overlapping existing cut and exports it again

- Environment and Preconditions:
  Pinned LosslessCut 3.70.2 GUI on Ubuntu 22.04.3/Xorg. Six-second, 497009-byte H.264 source.mp4; the target LLC project has a selected 1-2-second Existing segment. The documented HTTP action opens the real GUI dialog; xdotool supplies the dialog input.


- Steps to Reproduce:
    1. Open target/source.mp4 with the supplied project. Invoke Segments > Create byte sized segments, or the documented createFixedByteSizedSegments action.
    2. Enter 200 KB in the dialog labeled Divide timeline into a number of segments with an approximate byte size, then inspect the saved project and export separate files.
    3. Repeat on byte-identical control/source.mp4 with no preexisting cut and the same 200 KB value; compare saved projects and actual outputs.

- Expected Behavior:
  Dividing the timeline should yield the three approximate byte-sized segments as a partition, without also retaining an overlapping old cut in the export list.

- Basis for Expected Behavior:
  The dialog promises timeline division. The empty-project control produces three contiguous segments spanning the source, and the fixed-duration division path replaces its current segment. The pinned byte-size path instead requests append: true when an existing noninitial cut is present.

- Actual Behavior:
  The target keeps Existing at 1-2 seconds and adds 0-2.472, 2.472-4.945 and 4.945-6-second chunks, then actually exports four MP4 files. The old 1-2-second output overlaps the first new chunk. The control generates the same three chunk boundaries but exports only those three files.

- Affected Workflow and User Impact:
  Splitting an edited project by approximate file size duplicates footage and creates an extra output file, which can disrupt downstream review or batch processing.

- Reproducibility:
  Consistently reproducible

### BUG-021: A zero-byte segment size freezes the byte-size division GUI

- Environment and Preconditions:
  Pinned LosslessCut 3.70.2 GUI on Ubuntu 22.04.3/Xorg with the supplied six-second H.264 source.mp4 opened. The documented HTTP action opens the real GUI dialog; xdotool supplies the dialog input.


- Steps to Reproduce:
    1. Invoke Segments > Create byte sized segments, or the documented createFixedByteSizedSegments action, to open the real GUI dialog.
    2. Replace the default size with 0 B and submit. Observe the desktop and renderer for about two seconds, then terminate the hung session at the bounded limit.
    3. As a normal control on byte-identical media, enter 200 KB instead; inspect the completed three-segment project and three exported MP4s.

- Expected Behavior:
  The size validator should reject zero and keep the editor responsive.

- Basis for Expected Behavior:
  A zero-byte target cannot divide a positive-duration timeline. The valid 200 KB control completes, while the pinned validator treats any parsed non-null value, including zero, as valid. The segment creation loop increments its start position by the computed segment duration.

- Actual Behavior:
  Both bounded 0 B GUI sessions remained on the dialog and saved no new project. After about two seconds the recheck renderer used approximately 62% CPU and 1,215,152 KiB RSS; each hung session was then terminated by the probe script. In the pinned source, 0 B yields a zero duration and start += segmentDuration never advances. The 200 KB control completed and exported three MP4s.

- Affected Workflow and User Impact:
  A zero-size input can freeze the editor and consume memory until users force a restart, potentially losing unsaved edits.

- Reproducibility:
  Consistently reproducible

### BUG-022: Creating segments from keyframes on audio-only media deletes a saved cut

- Environment and Preconditions:
  Pinned LosslessCut 3.70.2 GUI on Ubuntu 22.04.3/Xorg. A ten-second MP3 with no video stream has a saved LLC project containing named 1-3-second First and 5-7-second Second cuts. The GUI operations use the documented HTTP actions.


- Steps to Reproduce:
    1. Open target/source.mp3 with its supplied project and confirm both named cuts.
    2. Invoke Segments > Create segments from keyframes, or the documented createSegmentsFromKeyframes action. Inspect the saved project and export separate audio files.
    3. On byte-identical control/source.mp3 and initial project, leave the cuts untouched and export; compare both projects and outputs.

- Expected Behavior:
  Because an audio-only MP3 has no video keyframes, the command should refuse or no-op without changing existing cuts.

- Basis for Expected Behavior:
  The Segments menu exposes the command on this file, but the pinned handler deletes the current cut before checking whether videoStream exists. An unavailable operation should preserve the editing project.

- Actual Behavior:
  The target GUI and saved LLC project lose First, retaining only 5-7-second Second; the real export writes one MP3. The same-media/project control retains both cuts and writes both MP3s. The command silently changes persistent project data even though it has no video stream to process.

- Affected Workflow and User Impact:
  Selecting an inapplicable keyframe command on an audio project can remove an edit and omit it from future exports.

- Reproducibility:
  Consistently reproducible

### BUG-023: Canceling black-scene detection deletes the current segment

- Environment and Preconditions:
  Pinned LosslessCut 3.70.2 GUI on Ubuntu 22.04.3/Xorg. A six-second H.264 source.mp4 has a saved project with 1-2-second First and 4-5-second Second segments. The documented HTTP action opens the real GUI dialog; xdotool supplies the dialog input.


- Steps to Reproduce:
    1. Open target/source.mp4 and the supplied project; confirm both named cuts.
    2. Invoke Tools > Detect black scenes, or the documented detectBlackScenes action. Observe the Enter parameters dialog and cancel with Escape. Inspect the saved project and export separate files.
    3. On byte-identical control/source.mp4 and initial project, leave the cuts untouched and export; compare.

- Expected Behavior:
  Canceling the dialog should preserve both cuts and their future exports.

- Basis for Expected Behavior:
  Escape cancels the analysis request before any scene detection runs. The pinned handler deletes the current segment before opening the cancelable parameter dialog and returns immediately when the dialog supplies no parameters.

- Actual Behavior:
  After Escape, the target GUI and saved LLC project contain only Second at 4-5 seconds, and the real export writes only its MP4. The same-media/project control retains both First and Second and writes both MP4s.

- Affected Workflow and User Impact:
  Dismissing a non-destructive analysis dialog can remove an edit from the persistent project and omit it from later exports.

- Reproducibility:
  Consistently reproducible

### BUG-024: Seconds-format CSV export writes undefined for a marker's empty End field

- Environment and Preconditions:
  Pinned LosslessCut 3.70.2 GUI on Ubuntu 22.04.3/Xorg. A six-second H.264 source has a selected 1-2-second Scene and a selected open-ended Marker at 3 seconds in the same LLC project. The export uses the second-instance keyboard action and native Save dialog.


- Steps to Reproduce:
    1. Open the supplied source.mp4 and source-proj.llc; verify both rows are selected.
    2. Choose File > Export project > Times in seconds (CSV), save the CSV, and inspect its Marker row.
    3. Without editing the project, choose File > Export project > Timestamps (CSV) and compare its Marker End field and the bounded Scene rows.

- Expected Behavior:
  The open-ended marker's End field should be empty, as it is in the supported timestamp CSV export, while bounded segments retain numeric endpoints.

- Basis for Expected Behavior:
  The project omits the Marker End property. Both export modes serialize the same selected segments. The pinned timestamp formatter explicitly writes an empty field for an absent time.

- Actual Behavior:
  The real seconds CSV contains 1,2,Scene and 3,undefined,Marker. The same GUI and project produce 00:00:03.000,,Marker in the timestamp CSV. Pinned formatCsvSeconds sends the optional End value to String, which converts an absent value to the observed literal.

- Affected Workflow and User Impact:
  A seconds CSV project contains a nonnumeric literal in its End column for markers, making that field inconsistent for project interchange and numeric readers. No external reader was tested.

- Reproducibility:
  Consistently reproducible

### BUG-025: A nonfinite expression silently resets a selected segment's start to zero

- Environment and Preconditions:
  Pinned LosslessCut 3.70.2 GUI on Ubuntu 22.04.3/Xorg. A six-second H.264 source has a selected 1-3-second Scene and an unselected 4-5-second Other segment in its LLC project. The documented HTTP action opens the real GUI dialog; xdotool supplies the dialog input.


- Steps to Reproduce:
    1. Open the supplied target media and project; confirm Scene starts at 1 second and is selected.
    2. Choose Segments > Edit segments by expression, enter { start: 0/0 }, submit, then inspect the saved project and export the selected cut.
    3. On byte-identical control media and project, enter { start: segment.start + 1 } in the same dialog; inspect its saved project and export.

- Expected Behavior:
  A nonfinite computed start should be rejected with a validation error and leave the cut unchanged. A finite computed start should be applied normally.

- Basis for Expected Behavior:
  Segment positions require finite media times. The dialog validates expression results as numeric times, and the finite control demonstrates the same edit and export path.

- Actual Behavior:
  The target dialog closed without a visible error, changed Scene from 1-3 to 0-3 seconds in the saved LLC project, and exported a 0-3-second MP4. The control changed it to 2-3 seconds and exported a 2-3-second MP4. The unselected Other remained 4-5 seconds in both. Pinned code accepts NaN as a JavaScript number, then defaults an invalid start to zero.

- Affected Workflow and User Impact:
  A nonfinite expression result silently widens a cut to the beginning of the media, persisting and exporting footage the user had excluded.

- Reproducibility:
  Consistently reproducible

### BUG-026: CUE import starts a track at INDEX 00 pregap instead of INDEX 01

- Environment and Preconditions:
  Pinned LosslessCut 3.70.2 GUI on Ubuntu 22.04.3/Xorg. A ten-second MP3 has a single-file CUE with track 02 INDEX 00 00:02:30 (2.4 s) and INDEX 01 00:03:00 (3 s). A final 10-second marker is explicit.

- Steps to Reproduce:
    1. Open target/source.mp3, import target/tracks.cue, inspect the saved project, and export separate tracks.
    2. Open the byte-identical control/source.mp3 and import control/tracks.cue, which differs only by omitting track 02's INDEX 00; inspect its project and export.
    3. Compare the One/Two boundaries and real output filenames.

- Expected Behavior:
  The named second track should start at its declared INDEX 01 at 3 seconds. INDEX 00 marks a pregap and should not replace the main track start.

- Basis for Expected Behavior:
  Both CUE files declare the same INDEX 01 00:03:00 for track 02. The fixed parser selects the first index instead of selecting INDEX 01; the control isolates the effect of only the optional pregap line.

- Actual Behavior:
  The target project and exports show One 0-2.4 seconds and Two 2.4-7 seconds, including source-00.00.02.400-00.00.07.000-Two.mp3. The control shows One 0-3 and Two 3-7 seconds, including source-00.00.03.000-00.00.07.000-Two.mp3. Both keep and export Three at 7-10 seconds.

- Affected Workflow and User Impact:
  An optional pregap shifts named track boundaries and exported audio by 0.6 seconds. No external player behavior is claimed.

- Reproducibility:
  Consistently reproducible

### BUG-027: A standalone H.264 cut includes pictures beyond its selected end

- Environment and Preconditions:
  Pinned LosslessCut 3.70.2 GUI on Ubuntu 22.04.3/Xorg. An eight-second, 25-fps H.264 MP4 has one video stream. A project selects a single 0-2.000 s segment and separate-file stream-copy export; merging is disabled.

- Steps to Reproduce:
    1. Open target/source.mp4 and its 0-2.000 s project in the pinned GUI; export the single cut.
    2. Inspect the output's decoded frames and match the final frame hashes to source frames.
    3. Compare the same-source 0-1.920 s workaround export and the same-endpoint, differently encoded no-B-frame GUI control.

- Expected Behavior:
  The standalone output should contain only pictures within the selected 0-2.000 s source slice.

- Basis for Expected Behavior:
  The pinned segment documentation defines a source time slice by start and end; it discusses lossless start shifting but makes no exception for pictures after the selected end. Issue #2495 describes the following-frame symptom.

- Actual Behavior:
  The real GUI exports a 52-frame cut including source pictures at 2.000 and 2.160 s after the selected 2.000 s end. The same-source 0-1.920 s workaround yields 50 frames, ending at 1.960 s. A same-endpoint no-B-frame GUI control also ends at 1.960 s, but its source bytes differ, so it does not isolate the exact cause. This failure exists before any merge.

- Affected Workflow and User Impact:
  A user exporting one selected segment receives picture content beyond the chosen end. No external player's rendering or frame-accurate start guarantee was tested.

- Reproducibility:
  Consistently reproducible

### BUG-028: An OTIO timeline with a Gap before a valid Clip is rejected in full

- Environment and Preconditions:
  Pinned LosslessCut 3.70.2 GUI on Ubuntu 22.04.3/Xorg. A six-second H.264 source has an OTIO Timeline.1 with one Track.1 containing a one-second Gap.1 followed by Clip.2 named Scene with source range 1-3 seconds.

- Steps to Reproduce:
    1. Open target/source.mp4, then open target/timeline.otio in the pinned GUI; inspect the error and project state.
    2. Open byte-identical control/source.mp4, then control/timeline.otio, which contains the same Clip but omits the Gap. Inspect the imported project and export Scene.

- Expected Behavior:
  The standard OTIO Gap should not reject the entire timeline; Scene should remain importable even if the gap itself is skipped.

- Basis for Expected Behavior:
  The Clip and containing Timeline/Stack/Track are identical. Gap.1 is a standard OTIO element. The pinned validator requires every Track child to be Clip and aborts before collecting the later Scene.

- Actual Behavior:
  The Gap target shows Failed to open file / Invalid OTIO schema for clip and creates no imported project. The no-Gap control imports Scene at 1-3 seconds and actually exports source-00.00.01.000-00.00.03.000-Scene.mp4 (2.000000 seconds).

- Affected Workflow and User Impact:
  A timeline containing a gap cannot be imported, making its otherwise valid clips unavailable for cutting.

- Reproducibility:
  Consistently reproducible

### BUG-029: A second FCPXML library event makes the first event's valid clip unimportable

- Environment and Preconditions:
  Pinned LosslessCut 3.70.2 GUI on Ubuntu 22.04.3/Xorg. A six-second H.264 source has an FCPXML 1.9 library. Its first event/project contains an asset-clip selecting source 1-3 seconds; the target also has a second event/project with a 3-4-second clip.

- Steps to Reproduce:
    1. Open target/source.mp4, then open target/timeline.fcpxml in the pinned GUI; inspect the error and project state.
    2. Open byte-identical control/source.mp4, then control/timeline.fcpxml, which omits only the second event. Inspect the imported project and export its cut.

- Expected Behavior:
  Adding a second library event should not make the first event's importable 1-3-second clip disappear; at least that clip should remain available.

- Basis for Expected Behavior:
  The first event is byte-identical and imports in the control. The pinned parser reads library.event.project as a singleton, but repeated XML event nodes become an array.

- Actual Behavior:
  The two-event target shows Failed to open file / No valid segments found and creates no imported project. The one-event control saves a 1-3-second segment and actually exports source-00.00.01.000-00.00.03.000.mp4 (2.000000 seconds).

- Affected Workflow and User Impact:
  A library with multiple events yields no cuts, including those from a project that imports alone.

- Reproducibility:
  Consistently reproducible

### BUG-030: An empty first XMEML video track hides valid cuts on the second track

- Environment and Preconditions:
  Pinned LosslessCut 3.70.2 GUI on Ubuntu 22.04.3/Xorg. A six-second H.264 source has an XMEML video section with an empty enabled V1 and a V2 clipitem using in=25/out=75 at 25 fps (source 1-3 seconds).

- Steps to Reproduce:
    1. Open target/source.mp4, then open target/timeline.xml in the pinned GUI; inspect the error and project state.
    2. Open byte-identical control/source.mp4, then control/timeline.xml, which omits only the empty V1. Inspect the imported project and export its cut.

- Expected Behavior:
  An empty V1 should not hide the valid 1-3-second cut on V2; that clip should remain importable.

- Basis for Expected Behavior:
  The populated clipitem is byte-identical to the control's imported clip. XMEML supports multiple video tracks, while the pinned parser chooses only video.track[0].

- Actual Behavior:
  The empty-first-track target shows Failed to open file / No valid segments found and creates no imported project. The one-track control saves a 1-3-second segment and actually exports source-00.00.01.000-00.00.03.000.mp4 (2.000000 seconds).

- Affected Workflow and User Impact:
  A timeline with an empty lower video track cannot import cuts from a populated upper track.

- Reproducibility:
  Consistently reproducible

### BUG-031: Replacing the space after a CMX TITLE header with a tab rejects the event list

- Environment and Preconditions:
  Pinned LosslessCut 3.70.2 Linux GUI; byte-identical six-second H.264 sources and one-event CMX3600 EDLs differing only by title separator (tab versus space).

- Steps to Reproduce:

  1. Create two empty writable work folders. Into each copy /opt/swe-gui/fixtures/losslesscut/cmx/source.mp4. Copy tab-title.edl from that same installed cmx folder into the first work folder as cuts.edl, and space-title.edl into the second as cuts.edl. The paired media bytes are identical to the archived inputs; the EDLs differ only at the TITLE separator. Use separate clean project states for each import.
  2. ```text
     For each prepared case, close the previous LosslessCut instance and launch the packaged desktop executable with that case source.mp4 and a distinct writable configuration directory. Run the packaged executable with the following arguments:

     /opt/swe-gui/apps/losslesscut/runtime/losslesscut --disable-gpu --disable-networking --http-api 8080 --config-dir /home/qa/.config/swe-sweep-gui-cmx-title-target --settings-json '{"keyframeCut":true,"enableOverwriteOutput":true,"exportConfirmEnabled":false,"autoSaveProjectFile":true,"askBeforeClose":false,"enableAskForFileOpenAction":false,"language":"en","autoMerge":false}' /home/qa/output/verification/cmx-title-whitespace/target/source.mp4

     Replace the two case-specific paths with the prepared working/config paths; use the control directory for the second run. Allow six seconds for startup.
     ```
  3. ```text
     Invoke the supported HTTP openFiles action, with the absolute path of that case EDL as a JSON array:

     curl --fail --max-time 45 -X POST http://localhost:8080/api/action/openFiles -H 'Content-Type: application/json' --data '["/home/qa/output/verification/cmx-title-whitespace/target/cuts.edl"]'

     Substitute only the absolute prepared EDL path for each case. Wait three seconds before inspecting the import UI and auto-saved project.
     ```
  4. ```text
     For the space-title control, invoke the export action:

     curl --fail --max-time 120 -X POST http://localhost:8080/api/action/export -H 'Content-Type: application/json' --data '{}'

     Inspect the GUI, saved project and resulting MP4 after completion. The import and export use the local HTTP API.
     ```

- Expected Behavior:
  An otherwise unchanged CMX event list should either import consistently for equivalent header whitespace or explain the unsupported header syntax.

- Basis for Expected Behavior:
  The target and successful export control differ by one title-separator byte; the preserved fixed parser can parse the unchanged event lines.

- Actual Behavior:
  Tab-title target displayed Failed to open file / Invalid EDL data found and created no project. Space-title control imported 1-3 s and actually exported its MP4.

- Affected Workflow and User Impact:
  The tab-header file is rejected before its valid 1-3 second cut can be imported.

- Reproducibility:
  Consistently reproducible

### BUG-032: FFmpeg-assisted preview jumps from 1.050 seconds to the end after Play

- Environment and Preconditions:
  LosslessCut 3.70.2 fixed pin on Ubuntu/Xorg; generated eight-second MPEG-2/MP2 MKV with two audio streams; GUI shows FFmpeg-assisted playback.

- Steps to Reproduce:

  1. Copy /opt/swe-gui/fixtures/losslesscut/preview/two-audio.mkv into a writable work directory. Open this exact eight-second fixture in the fixed GUI and use FFmpeg-assisted playback.
  2. Disable the selected audio stream, seek with the timeline, then click the Play button.
  3. Inspect the immediate and later screenshots.

- Expected Behavior:
  Playback from approximately one second should advance through the remaining video instead of immediately reporting the end.

- Basis for Expected Behavior:
  The before screenshot shows 00:00:01.050; the archived executed driver clicks Play and takes the next screenshot after a 0.4-second sleep, where the GUI reads 00:00:08.000.

- Actual Behavior:
  The pre-Play GUI reads 00:00:01.050 (the video overlay reads 1.080). The post-Play screenshot reads 00:00:08.000 and still shows the earlier image; a later capture remains at 8.000. The audio-enabled condition also reached the end. The result does not isolate audio selection as the cause.

- Affected Workflow and User Impact:
  The recorded preview cannot play the remaining segment normally on this fixture; the image remains the earlier frame while the playhead reports the end.

- Reproducibility:
  Consistently reproducible
