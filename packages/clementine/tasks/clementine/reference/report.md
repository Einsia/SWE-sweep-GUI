# Bug QA Report

## Basic Information

- Software Under Test: Clementine
- Software Version: 1.4.3-54.dev-gd5c24df3b; source commit d5c24df3bc6b00bf26741d8bccf2689fdafa2062.
- Shared Test Environment: Ubuntu 22.04.3 LTS x86_64/Xorg. Each report specifies whether its tested build used Qt 6.2.4 or 6.7.2.

## Bug List

### BUG-001: Saving a new playlist removes spaces from its proposed filename

- Environment and Preconditions:
  Fixed-pin Clementine on Ubuntu 22.04/Xorg with system Qt 6.2.4; a writable /home/qa directory and a new playlist named Evening Mix A. The tested build used Qt 6.2.4.

- Steps to Reproduce:
  1. Name a new playlist Evening Mix A, open Playlist > Save playlist, and inspect the proposed filename before editing it.
  2. Accept the default and confirm which XSPF path was created.
  3. Open Save playlist again, enter Evening Mix A.xspf manually, and confirm the spaced filename is accepted.

- Expected Behavior:
  The Save dialog proposes Evening Mix A.xspf, preserving the playlist name's internal spaces.

- Basis for Expected Behavior:
  The playlist is named Evening Mix A, and the same dialog accepts Evening Mix A.xspf when entered manually. Issue #6779 describes the lost-space default.

- Actual Behavior:
  The dialog proposed EveningMixA.xspf. Accepting it created /home/qa/EveningMixA.xspf; manually entering Evening Mix A.xspf created the spaced path.

- Affected Workflow and User Impact:
  Accepting the proposed name creates a filename different from the visible playlist name. This Qt 6.2.4 build check covers a new playlist, not overwriting a previously loaded spaced XSPF.

- Reproducibility:
  Consistently reproducible

### BUG-002: Appending tracks leaves a Title sort arrow over an unsorted playlist

- Environment and Preconditions:
  Fixed-pin Clementine on Ubuntu 22.04/Xorg with system Qt 6.2.4; Playlist 8 contains QA0335-Track-1 and QA0335-Track-5, explicitly sorted by Title. The named MP3s were supplied through the test QA0335 fixture set before the supported --append call. The tested build used Qt 6.2.4.

- Steps to Reproduce:
  1. Click the Title header and confirm the Title arrow and ordered Track-1, Track-5 rows.
  2. Append QA0335-Track-3, Track-2 and Track-4 using Clementine's supported --append command.
  3. Compare the displayed five-row order with the still-visible Title arrow.

- Expected Behavior:
  After the append, the Title arrow reflects a title-sorted list or disappears when the displayed order is no longer title-sorted.

- Basis for Expected Behavior:
  The header arrow is the application's sort indicator. An explicit Title sort supplied the ordered control; issue #7404 describes a stale indicator after appending a smart playlist, while this Qt 6.2.4 build result concerns command-line append.

- Actual Behavior:
  The Title arrow remained, but rows appeared as Track-1, Track-5, Track-3, Track-2, Track-4. The playlist database contained all five items.

- Affected Workflow and User Impact:
  The visible sort indicator misstates the order after tracks are appended. The older All tracks smart-playlist variant is not asserted for the Qt 6.2.4 build.

- Reproducibility:
  Consistently reproducible

### BUG-003: Track-time hover popup remains after the pointer leaves the progress bar

- Environment and Preconditions:
  Fixed-pin Clementine on Ubuntu 22.04/Xorg with system Qt 6.2.4; the actual 245.707755-second qa0624-control.mp3 is playing, and the progress bar is visible. The tested build used Qt 6.2.4.

- Steps to Reproduce:
  1. Hover the right end of the progress bar until the blue time bubble appears.
  2. Move the pointer across the right edge into blank playlist space and inspect the bubble after 5 and 30 seconds.
  3. For a control, hover the New playlist toolbar button and move away; inspect its ordinary tooltip after 5 seconds.

- Expected Behavior:
  The hover-only time popup disappears after the pointer leaves the progress bar.

- Basis for Expected Behavior:
  Issue #6131 expressly describes a time popup that should disappear when the pointer leaves the seek bar, especially when moving toward the nearby volume control. Its complete issue body has zero comments. The popup is absent before the hover and appears on hover in this desktop.

- Actual Behavior:
  The blue time bubble persisted after a right-edge exit and remained at 5 and 30 seconds. The separate New playlist tooltip disappeared after the pointer left it.

- Affected Workflow and User Impact:
  The lingering time bubble covers nearby playback controls. A central-hover exit dismissed the bubble in a separate Qt 6.2.4 build observation, so this claim is limited to right-end exit.

- Reproducibility:
  Consistently reproducible

### BUG-004: Ogg/Opus tracks with a .ogg extension are omitted from Library and lose tags

- Environment and Preconditions:
  Fixed-pin Clementine on Ubuntu 22.04/Xorg with system Qt 6.2.4; byte-identical tagged Ogg/Opus files with .ogg and .opus extensions in the same registered Library folder. The tested build used Qt 6.2.4.

- Steps to Reproduce:
  1. Run Tools > Do a full library rescan, then search the Library for Extension Artist and for opus-extension-target.
  2. Double-click the visible Opus Extension Probe Library result and inspect its filename and Title/Artist/Album in the playlist.
  3. Use Playlist > Add file to add opus-extension-target.ogg directly, play it, and inspect the same fields.

- Expected Behavior:
  The .ogg Ogg/Opus file appears in Library and reads the same embedded Title, Artist and Album as the byte-identical .opus copy.

- Basis for Expected Behavior:
  Issue #5685 explicitly reports Ogg/Opus .ogg Library and tag-reader failure while .opus works; its complete comment identifies a TagLib repair path. The two files have identical Ogg/Opus bytes and independent tag readback, and the .opus control proves this Library folder and codec work. The claim is limited to this extension pair.

- Actual Behavior:
  Both files decoded and played when added directly, but .ogg displayed its filename instead of embedded Title/Artist/Album. The .opus control displayed those tags. After full scanning, the app log recorded a TagReader failure for .ogg and success for .opus; the Library songs table held only the .opus row.

- Affected Workflow and User Impact:
  A valid Ogg/Opus file named .ogg cannot be browsed from the Library, and directly adding it loses its embedded metadata. This report does not cover Ogg/Vorbis files or EasyTAG ID3v2.3 inputs.

- Reproducibility:
  Consistently reproducible

### BUG-005: A saved keypad shortcut does not invoke Play/Pause

- Environment and Preconditions:
  Fixed-pin Clementine on Ubuntu 22.04/Xorg with system Qt 6.2.4; the actual four-track list including F8-played QA0198-DATED, GNOME shortcut mode disabled, and XKB keypad keycode 87 with Num Lock off or on. The tested build used Qt 6.2.4.

- Steps to Reproduce:
  1. Assign keypad keycode 87 to Play/Pause in Preferences with Num Lock off; save and reopen to confirm Num+End persists.
  2. Close Preferences, press the same keycode from Stopped, and inspect MPRIS playback status.
  3. Repeat with Num Lock on (Num+1), then bind F8 to Play/Pause as the ordinary-key control. Restore the original settings.

- Expected Behavior:
  An accepted, persisted custom keypad shortcut invokes Play/Pause when the same key is pressed outside Preferences.

- Basis for Expected Behavior:
  Issue #6124's full report explicitly requests usable keypad shortcuts with Num Lock off and describes a saved but nonfunctional assignment. The same Preferences control successfully bound and invoked Play/Pause with F8 in this run.

- Actual Behavior:
  The shortcut persisted as Num+End or Num+1, but keycode 87 left MPRIS Stopped in both Num Lock states. Binding F8 to the same action changed Stopped to Playing.

- Affected Workflow and User Impact:
  Playback cannot be controlled with the accepted keypad binding in this Xorg setup.

- Reproducibility:
  Consistently reproducible

### BUG-006: Saving CUE tracks as XSPF makes Part Three play the first audio segment

- Environment and Preconditions:
  Clementine at fixed commit d5c24df3bc6b00bf26741d8bccf2689fdafa2062, accepted archive installed build, Ubuntu 22.04/Xorg with system Qt 6.2.4. qa0521-album.flac contains 8-second 330, 550 and 770 Hz tones. qa0521-album.cue defines Part One at 0 seconds, Part Two at 8 seconds and Part Three at 16 seconds.

- Steps to Reproduce:
  1. Load qa0521-album.cue into Clementine and confirm three 8-second rows. Double-click Part Three and record the PulseAudio monitor for three seconds as the CUE control.
  2. Save the three-row playlist through Playlist > Save playlist as qa0521-package-saved.xspf, then inspect that saved file.
  3. Clear the playlist, load qa0521-package-saved.xspf and confirm the same three named rows appear. Double-click Part Three and record the same PulseAudio monitor for three seconds.
  4. Count positive zero crossings per second in the two 8 kHz PCM recordings and compare them with the three source tones.

- Expected Behavior:
  Part Three still plays the third 770 Hz segment after a save and reload, as it does when the CUE is loaded directly.

- Basis for Expected Behavior:
  The CUE file explicitly starts Part Three at 00:16:00, and Clementine exposes three separately named 8-second rows on import. Saving and reloading a playlist should preserve which audio segment each displayed row selects. Direct CUE playback of Part Three produces the 770 Hz control. Issue #7325 reports this exact save/restore failure.

- Actual Behavior:
  The saved XSPF has three track entries pointing to the same FLAC but no segment start offsets. After loading it, Part Three remains a separate named 8-second row, yet its recorded audio has 330 positive zero crossings per second in each of the three complete seconds, matching the first segment. The direct CUE Part Three control has 770 crossings in the complete second and third recorded seconds (the first includes the transition).

- Affected Workflow and User Impact:
  A saved XSPF playlist of CUE-indexed tracks displays the intended track names but plays the wrong portion of a shared FLAC image. Users cannot restore segment navigation through this save format.

- Reproducibility:
  Consistently reproducible

### BUG-007: Mixed Qt palette renders the volume percentage nearly unreadable

- Environment and Preconditions:
  Clementine source commit d5c24df3bc6b00bf26741d8bccf2689fdafa2062 on Ubuntu 22.04/Xorg; The tested build used Qt 6.2.4.

- Steps to Reproduce:
  1. Set the mixed Qt Window/WindowText and Base/Text palette; open the fixed-pin GUI; inspect the 50% volume label.
  2. Compare the target with the matched control described below.

- Expected Behavior:
  The volume percentage remains legible under a supported mixed system palette.

- Basis for Expected Behavior:
  The source report and matched control support this bounded expectation. Control: The same 50% label was legible under the prior uniform light palette and uniform Adwaita-dark observation; the mixed target had the named dark Window and light Base roles.

- Actual Behavior:
  The 50% volume percentage is very dark against the dark volume bar in the actual Clementine GUI after the four final palette roles were logged as Window #202020, WindowText #f5f5f5, Base #ffffff and Text #101010.

- Affected Workflow and User Impact:
  A user cannot reliably read the volume level under this palette.

- Reproducibility:
  Consistently reproducible

### BUG-008: Automatic crossfade leaves a silent gap for Subsonic tracks

- Environment and Preconditions:
  Clementine source commit d5c24df3bc6b00bf26741d8bccf2689fdafa2062 on Ubuntu 22.04/Xorg; The tested build used Qt 6.2.4.

- Steps to Reproduce:
  1. Enable automatic crossfade; play the test Navidrome Subsonic 440 Hz and 880 Hz tracks in sequence; record the PulseAudio monitor; repeat with local files.
  2. Compare the target with the matched control described below.

- Expected Behavior:
  The automatic transition overlaps the two tracks as the matched local-file crossfade does.

- Basis for Expected Behavior:
  The source report and matched control support this bounded expectation. Control: The same 30.04-second 440 Hz and 880 Hz MP3 files in a local-file playlist automatically crossfaded on the same binary and null sink. With AutoCrossfadeEnabled=true, FadeoutDuration=4000 and NoCrossfadeSameAlbum=false, both tones had energy from about capture second 23.5 through 27.25, including 38.7/42.7 at second 25.5. Individual Subsonic tracks played through the service.

- Actual Behavior:
  On the Qt 6.2.4 build Qt 6.2.4 binary, Clementine automatically advanced from QA0159-A to QA0159-B through the test local Navidrome Subsonic service. In two 65-second PulseAudio monitor captures, the 440 Hz bin ended around capture second 31.75 and the 880 Hz bin started around 33.5-33.75; both were zero from 32.0 through at least 33.25. There was no audible-frequency overlap. MPRIS identified the first track as a subsonic:// URL and then identified B without a manual Next action.

- Affected Workflow and User Impact:
  Subsonic playback has an audible gap despite the active crossfade preference.

- Reproducibility:
  Consistently reproducible

### BUG-009: Subsonic MPRIS creation date is reported as the Unix epoch

- Environment and Preconditions:
  Clementine source commit d5c24df3bc6b00bf26741d8bccf2689fdafa2062 on Ubuntu 22.04/Xorg; The tested build used Qt 6.2.4.

- Steps to Reproduce:
  1. Play QA0198-DATED from the local Subsonic tree; read MPRIS Metadata; open the identical local MP3 and compare.
  2. Compare the target with the matched control described below.

- Expected Behavior:
  MPRIS must not present the Unix epoch as a known creation date for this Subsonic track; if its creation date is unavailable, omit xesam:contentCreated.

- Basis for Expected Behavior:
  Issue #6292 and the fixed-source ctime=0 serialization, together with the actual MPRIS Unix-epoch readback, support the false-epoch symptom. The local-file creation-time readback is a control; it does not establish that the remote creation date must equal the embedded 2020 release date or the 2026 Navidrome created_at value.

- Actual Behavior:
  Navidrome indexed QA0198-DATED with date=2020-06-15, year=2020 and a 2026 created_at. During actual GUI playback from the Subsonic tree, MPRIS Metadata reported xesam:url=subsonic://?id=2RvAnBgbhcgm7TXwO2ozwG, year=2020, and xesam:contentCreated=1970-01-01T00:00:00.

- Affected Workflow and User Impact:
  MPRIS consumers receive a misleading creation timestamp for Subsonic tracks.

- Reproducibility:
  Consistently reproducible

### BUG-010: Open smart playlist does not refresh after matching Library additions

- Environment and Preconditions:
  Clementine source commit d5c24df3bc6b00bf26741d8bccf2689fdafa2062 on Ubuntu 22.04/Xorg with Qt 6.7.2.

- Steps to Reproduce:
  1. Open the saved Title contains Album Two smart playlist; add two matching Library songs; compare the existing tab with a newly opened tab.
  2. Compare the target with the matched control described below.

- Expected Behavior:
  The already open smart playlist updates to include newly matching songs.

- Basis for Expected Behavior:
  The source report and matched control support this bounded expectation. Control: The Library search listed both new tracks, and a fresh tab from the same saved smart playlist displayed 3 matches with its Title contains Album Two criterion unchanged.

- Actual Behavior:
  The original QA Edit Probe tab stayed at 1 track after the Library showed Album Two New Folder and Album Two Root Control. A newly opened tab for the same smart playlist showed all 3 matching songs. Returning to the original tab still showed 1.

- Affected Workflow and User Impact:
  An open smart playlist omits newly indexed matches until reopened.

- Reproducibility:
  Consistently reproducible

### BUG-011: CUE track audio continues beyond its displayed track boundary

- Environment and Preconditions:
  Clementine source commit d5c24df3bc6b00bf26741d8bccf2689fdafa2062 on Ubuntu 22.04/Xorg with Qt 6.7.2.

- Steps to Reproduce:
  1. Queue an unrelated FLAC after CUE Part One; play Part One beyond eight seconds; compare MPRIS title and monitor tone with a contiguous Part Two control.
  2. Compare the target with the matched control described below.

- Expected Behavior:
  When Part One ends, playback changes to the queued item and its displayed title matches the audio.

- Basis for Expected Behavior:
  The source report and matched control support this bounded expectation. Control: With Part Two immediately following Part One, MPRIS changed to Part Two by 9.5 seconds (position 0.013630), and the two-second monitor recorded its 550 Hz tone.

- Actual Behavior:
  Part One remained the MPRIS title at position 8.016577 then 12.171774 seconds, while the monitor recorded Part Two 550 Hz audio before the queued independent FLAC started.

- Affected Workflow and User Impact:
  The displayed CUE title remains stale while audio from the following segment is heard.

- Reproducibility:
  Consistently reproducible

### BUG-012: External rated MP3 loses its playlist Rating column

- Environment and Preconditions:
  Clementine source commit d5c24df3bc6b00bf26741d8bccf2689fdafa2062 on Ubuntu 22.04/Xorg with Qt 6.7.2.

- Steps to Reproduce:
  1. Add identical four-star MP3s from Library and via Add file; compare Rating cells and Edit track information for the external row.
  2. Compare the target with the matched control described below.

- Expected Behavior:
  A rated MP3 retains its rating in the playlist regardless of entry path.

- Basis for Expected Behavior:
  The source report and matched control support this bounded expectation. Control: The same playlist showed four stars for the byte-identical Library copy; the outside copy was blank in the Rating column but showed four stars in Edit track information.

- Actual Behavior:
  The two MP3s had identical SHA256 c0b90ad2c9097c80b478df65587302ef81fd0064b3ed259db22172e167e712e3 and the same four-star POPM tag. In the same playlist, the Library row displayed four stars while the external row Rating cell was blank. Edit track information for the external row displayed four stars, proving the rating was available to the application but not shown in that playlist cell.

- Affected Workflow and User Impact:
  The outside-file playlist row hides a rating that the file and edit dialog contain.

- Reproducibility:
  Consistently reproducible

### BUG-013: Migrated smart playlists open empty after a 1.3.1 profile upgrade

- Environment and Preconditions:
  Clementine source commit d5c24df3bc6b00bf26741d8bccf2689fdafa2062 on Ubuntu 22.04/Xorg; The tested build used Qt 6.2.4.

- Steps to Reproduce:
  1. Create two one-match smart lists in genuine 1.3.1/Qt4; copy that profile to the fixed-pin client; rescan and open both; inspect retained options.
  2. Compare the target with the matched control described below.

- Expected Behavior:
  Saved smart playlist rules continue matching the same imported tracks after migration.

- Basis for Expected Behavior:
  The source report and matched control support this bounded expectation. Control: The original 1.3.1 GUI preview showed one corresponding track for each saved rule. The two known files remained importable in the migrated library. The source profile uses Clementine 1.3.1 with Qt4.

- Actual Behavior:
  An isolated genuine 1.3.1/Qt4 client imported QA0198-DATED and QA0159-B, then saved smart lists QA0332 Old A and B with one matching track each. After copying that profile and accepting the fixed-pin 1.4.3-54.dev client rescan, opening either list gave zero tracks. Edit Smart Playlist still showed each original Title contains rule, but the next page showed a blank Sort songs by field, Z-A direction and Only show the first 0 songs. In the migrated working copy, choosing Album sorting and Show all the songs restored one matching preview and one open-list track for each list.

- Affected Workflow and User Impact:
  Migrated lists show zero tracks until their sort and limit options are repaired.

- Reproducibility:
  Consistently reproducible

### BUG-014: WMA Album Artist tag is omitted after Library rescan

- Environment and Preconditions:
  Clementine source commit d5c24df3bc6b00bf26741d8bccf2689fdafa2062 on Ubuntu 22.04/Xorg with Qt 6.7.2.

- Steps to Reproduce:
  1. Index the tagged WMA and matched MP3 in one Library folder; run a full rescan; compare ffprobe, Edit track information and database fields.
  2. Compare the target with the matched control described below.

- Expected Behavior:
  The WMA Album Artist tag is available like the matched MP3 tag.

- Basis for Expected Behavior:
  The source report and matched control support this bounded expectation. Control: ffprobe reads album_artist=QA0348 Album Artist Control from matched qa0348-control.mp3; the same Library and GUI show that value, and songs.albumartist stores it.

- Actual Behavior:
  ffprobe reads album_artist=QA0348 Album Artist Target from qa0348-target.wma, but Edit track information shows Album artist blank and the active profile's songs.albumartist value is empty after full rescan.

- Affected Workflow and User Impact:
  WMA Album Artist is blank in the GUI and database despite a readable file tag.

- Reproducibility:
  Consistently reproducible

### BUG-015: Indexed ZIP_STORED Ogg is offered as a track but cannot play

- Environment and Preconditions:
  Clementine source commit d5c24df3bc6b00bf26741d8bccf2689fdafa2062 on Ubuntu 22.04/Xorg with Qt 6.7.2.

- Steps to Reproduce:
  1. Index the ZIP_STORED Ogg archive and its extracted Ogg; play each Library row and compare playback and decoder messages.
  2. Compare the target with the matched control described below.

- Expected Behavior:
  A media item indexed as a playable 22-second track either plays or is not offered as a playable track.

- Basis for Expected Behavior:
  The source report and matched control support this bounded expectation. Control: The Ogg extracted from the ZIP has the same SHA256 as supplied qa0674-target.ogg (96d4561493b2327a0caad6e8c2584f6f1adffaa4581c18bf7d589560e7a79b20). From the same Library folder it played; the log recorded positions 10 and 20 seconds without a decoder error.

- Actual Behavior:
  The indexed ZIP appeared as qa0393-uncompressed-ogg, length 0:22, in Library and playlist. Double-clicking its playlist row left MPRIS Stopped at 0:00, displayed 'Your GStreamer installation is missing a plug-in', and logged 'Missing decoder: application/zip'.

- Affected Workflow and User Impact:
  The archive is listed as a track but playback stops with a missing application/zip decoder; the extracted Ogg plays. The result depends on this GStreamer installation.

- Reproducibility:
  Consistently reproducible

### BUG-016: Files sidebar omits extensionless audio indexed by Library

- Environment and Preconditions:
  Clementine source commit d5c24df3bc6b00bf26741d8bccf2689fdafa2062 on Ubuntu 22.04/Xorg with Qt 6.7.2.

- Steps to Reproduce:
  1. Place byte-identical MP3s with and without .mp3 in the same folder; inspect the Files sidebar and Library after rescan.
  2. Compare the target with the matched control described below.

- Expected Behavior:
  Files browsing exposes the supported extensionless audio file that Library can index.

- Basis for Expected Behavior:
  The source report and matched control support this bounded expectation. Control: control.mp3 was visible in Files beside the omitted extensionless copy; both had identical SHA256 and the Library indexed both.

- Actual Behavior:
  Files sidebar at /home/qa/work/fixtures/qa0464-extensionless listed only control.mp3. The same process's Library database contained both control.mp3 and no_extension with Album One / Fixture Artist.

- Affected Workflow and User Impact:
  The Files sidebar hides the extensionless copy while Library indexes it.

- Reproducibility:
  Consistently reproducible

### BUG-017: Shuffle albums restarts an album at track one after starting from its second track

- Environment and Preconditions:
  Clementine source commit d5c24df3bc6b00bf26741d8bccf2689fdafa2062 on Ubuntu 22.04/Xorg with Qt 6.7.2. Album One and Album Two are track titles in the same Sequence Album; playback is Stopped before selecting Album Two. QA0044 FLAC belongs to the other album.

- Steps to Reproduce:
  1. From Stopped, select Shuffle albums and double-click Album Two, the second track of Sequence Album.
  2. Observe the subsequent MPRIS titles, including whether Album One from the same album is replayed.
  3. Return to Stopped, select Don't shuffle and double-click the same Album Two row; compare the resulting title order.

- Expected Behavior:
  Starting the second track from Stopped should continue from that point and then advance to another album, without replaying the earlier first track.

- Basis for Expected Behavior:
  The source report and matched control support this bounded expectation. Control: With Don't shuffle selected in the same GUI and the same second row double-clicked from Stopped, MPRIS title order was Album Two > QA0044 FLAC > Stopped.

- Actual Behavior:
  MPRIS title order in Shuffle albums: Album Two > Album One > QA0044 FLAC. The menu screenshot shows Shuffle albums selected.

- Affected Workflow and User Impact:
  After Album Two, Shuffle albums plays Album One from the same Sequence Album before QA0044 FLAC; the earlier track is replayed.

- Reproducibility:
  Consistently reproducible

### BUG-018: Pause and resume fade can leave playback stuck at zero

- Environment and Preconditions:
  Clementine source commit d5c24df3bc6b00bf26741d8bccf2689fdafa2062 on Ubuntu 22.04/Xorg with Qt 6.7.2.

- Steps to Reproduce:
  1. Enable pause/resume fade; toggle the same playing file repeatedly; compare progress with the fade option disabled.
  2. Compare the target with the matched control described below.

- Expected Behavior:
  Playback position advances after resuming in either fade mode.

- Basis for Expected Behavior:
  The source report and matched control support this bounded expectation. Control: With the same file and output device, disabling only pause/resume fade and restarting the track allowed 12 toggles and continued position advance from 5.92 to 7.45 seconds.

- Actual Behavior:
  With pause/resume fade enabled, the target advanced through 13.29, 14.12 and 14.67 seconds, then the fourth toggle reported Playing at 0.000015 seconds. Subsequent Paused/Playing toggles remained at approximately zero; after 1.5 seconds in Playing it still reported 0.000012. The GUI showed 0:00. With only that fade option disabled, the same file restarted and 12 toggles alternated normally, ending Playing at 5.92 seconds and advancing to 7.45 seconds after another 1.5 seconds. An earlier 70-second local track also stuck after fade-enabled toggling; another fade-enabled standard-MP3 sequence completed normally, so the failure is intermittent.

- Affected Workflow and User Impact:
  After a finite toggle sequence MPRIS reports Playing near zero but position no longer advances.

- Reproducibility:
  Intermittent

### BUG-019: Saving Japanese MP4 Composer corrupts its text

- Environment and Preconditions:
  Clementine source commit d5c24df3bc6b00bf26741d8bccf2689fdafa2062 on Ubuntu 22.04/Xorg with Qt 6.7.2.

- Steps to Reproduce:
  1. Edit the M4A Composer field to カンザキイオリ; save, reopen and read MP4 tags; repeat with ASCII control.
  2. Compare the target with the matched control described below.

- Expected Behavior:
  The saved Composer remains the entered Japanese text.

- Basis for Expected Behavior:
  The source report and matched control support this bounded expectation. Control: The byte-identical M4A control saved ASCII-Composer-Control through the same GUI and reopened unchanged; independent MP4 parsing confirmed it, while Title and Artist remained unchanged in both files.

- Actual Behavior:
  Before save the GUI displayed カンザキイオリ. After save/reopen it displayed mojibake. Independent mutagen 1.48.1 parsed MP4 ©wrt as 'ã\x82«ã\x83³ã\x82¶ã\x82\xadã\x82¤ã\x82ªã\x83ª', whose Latin-1 bytes decode as the original Japanese UTF-8; the control ©wrt was exactly ASCII-Composer-Control and both files retained Title Composer Probe and Artist Fixture Artist.

- Affected Workflow and User Impact:
  The field reopens as UTF-8 bytes interpreted as Latin-1; the ASCII control remains intact.

- Reproducibility:
  Consistently reproducible

### BUG-020: Automatic crossfade stops a track early with Stop after current

- Environment and Preconditions:
  Clementine source commit d5c24df3bc6b00bf26741d8bccf2689fdafa2062 on Ubuntu 22.04/Xorg with Qt 6.7.2.

- Steps to Reproduce:
  1. Enable Stop after current and automatic crossfade on a 22-second MP3; sample MPRIS near the end; repeat with fade off.
  2. Compare the target with the matched control described below.

- Expected Behavior:
  Stop after current plays the selected track to its natural end.

- Basis for Expected Behavior:
  The source report and matched control support this bounded expectation. Control: Automatic cross-fade off: same MP3 file and Stop after current reached 21.733s before normal Stopped status.

- Actual Behavior:
  Automatic cross-fade on: last Playing at 14.821s of 22.047s. The next sample was Stopped, with more than six seconds of measured file remaining.

- Affected Workflow and User Impact:
  With automatic crossfade, playback stops more than six seconds before the track end.

- Reproducibility:
  Consistently reproducible

### BUG-021: M3U EXTINF title loses text after a second separator

- Environment and Preconditions:
  Clementine source commit d5c24df3bc6b00bf26741d8bccf2689fdafa2062 on Ubuntu 22.04/Xorg; Qt 6.7.2 build e0416143df91cbe001df64dcea641e1c4efbc80e003c6f1abd6d986d0286fdbf.

- Steps to Reproduce:
  1. Import the Philip Glass EXTINF M3U with its FLAC; compare the displayed title with direct FLAC import.
  2. Compare the target with the matched control described below.

- Expected Behavior:
  The imported playlist keeps the complete EXTINF title Metamorphosis One - Moderate.

- Basis for Expected Behavior:
  Issue #7135 specifies the complete EXTINF title. Direct import of the same FLAC displayed Metamorphosis One - Moderate; only the M3U import dropped the final suffix.

- Actual Behavior:
  M3U import displayed Metamorphosis One, omitting the suffix after the second ' - '. Direct FLAC import displayed Metamorphosis One - Moderate.

- Affected Workflow and User Impact:
  The M3U row omits the trailing Moderate suffix, although direct import preserves it.

- Reproducibility:
  Consistently reproducible
