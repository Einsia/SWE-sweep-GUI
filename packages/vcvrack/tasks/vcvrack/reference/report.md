# Bug QA Report

## Basic Information

- Software Under Test: VCV Rack Free
- Software Version: 2.6.4-21-g0a805b53; pinned source commit 0a805b5399ffaa825cebcebf8e0d99e70d1c4042
- Shared Test Environment: Ubuntu 22.04.3 LTS x86_64, Linux 5.15.0-100-generic, Xorg 1920 by 1080, en_US.UTF-8; guest timezone Asia/Hong_Kong. Fixed VCV Rack Free 2.6.4-21-g0a805b53 at source commit 0a805b5399ffaa825cebcebf8e0d99e70d1c4042. Bundled Core modules and frozen Fundamental 2.6.4 plugin where named.

## Bug List

### BUG-001: Home and End jump to the entire note boundaries instead of the current line

- Environment and Preconditions:

  Open the supplied garden.vcv in the fixed Rack Free build. The visible Core Notes module is editable. Enter three lines: ALPHA, BETA, and GAMMA. The caret must be on BETA, established by clicking that line; the direct-insertion control shows this click inserts into BETA.

- Steps to Reproduce:

  1. Click in Core Notes, select its text with Ctrl+A, then type ALPHA, Return, BETA, Return, GAMMA.
  2. Click the BETA line at the same point used by the control. Press Home and type X. Click outside, press Ctrl+S, and read the saved Notes text from the native garden.vcv patch.
  3. Reset the same three-line text, click the same BETA point, press End and type X, then save and read the patch.
  4. For the normal control, reset the text, click the same BETA point and type X without Home or End; save and read the patch.

- Expected Behavior:

  Home should insert X at the start of BETA, yielding ALPHA\nXBETA\nGAMMA. End should insert X at the end of BETA, yielding ALPHA\nBETAX\nGAMMA.

- Basis for Expected Behavior:

  The Core manual describes Notes as an editable place for patch notes and instructions. In ordinary multiline text editing, Home and End move to the beginning and end of the current line. The direct-click control confirms that the active insertion point is on BETA before either key is pressed.

- Actual Behavior:

  The direct-click control saved ALPHA\nBEXTA\nGAMMA, confirming the second-line insertion point. After Home, the saved note was XALPHA\nBETA\nGAMMA. After End, it was ALPHA\nBETA\nGAMMAX. These values were extracted from native saved patch.json data, with screenshots of each final state.

- Affected Workflow and User Impact:

  Editing a line of patch notes with Home or End can place new text on the first or last line instead, so instructions or annotations are modified in the wrong location.

- Reproducibility:
  Consistently reproducible

### BUG-002: Up and Down leave the caret on the same Notes line

- Environment and Preconditions:

  Open garden.vcv in the fixed Rack Free build. In Core Notes enter ALPHA, BETA, GAMMA on separate lines and click in BETA at x=532,y=288. A direct insertion control confirms that click targets BETA.

- Steps to Reproduce:

  1. Reset Notes to ALPHA, BETA, GAMMA on three lines.
  2. Click BETA, press Up, type X, click outside, save with Ctrl+S, and read Notes text from the saved .vcv.
  3. Repeat from a reset with Down. Repeat once without an arrow key as the insertion control.

- Expected Behavior:

  Up should move the insertion point to ALPHA; Down should move it to GAMMA. X should therefore appear in the corresponding adjacent line.

- Basis for Expected Behavior:

  Core Notes is an editable multiline text field. In ordinary multiline text editing, Up and Down move the insertion point to the adjacent visible line. The direct-click control confirms an active insertion point on BETA before either arrow is pressed.

- Actual Behavior:

  The direct, Up, and Down saved patches all contain ALPHA\nBEXTA\nGAMMA. The timestamped action log, screenshots, native .vcv files, and extracted patch.json files show that both arrows left insertion on BETA.

- Affected Workflow and User Impact:

  Users cannot navigate between note lines with the keyboard and may edit the wrong line when they expect vertical movement.

- Reproducibility:
  Consistently reproducible

### BUG-003: Left and Right overshoot a selected text boundary

- Environment and Preconditions:

  Open garden.vcv in the fixed Rack Free build. In Core Notes enter abcdef, press Home, Right twice, then Shift+Right twice. The highlighted selection is cd; directly typing X replaces cd with X.

- Steps to Reproduce:

  1. Reset Core Notes to abcdef and select cd using Home, two Right presses, and two Shift+Right presses.
  2. Press Left, type X, save the patch, and read Notes text from its native .vcv.
  3. Repeat from a reset with Right. Repeat from a reset by typing X directly over the selection as a control.

- Expected Behavior:

  Left should collapse to the start of the selection and yield abXcdef. Right should collapse to its end and yield abcdXef.

- Basis for Expected Behavior:

  The highlighted cd selection has visible start and end boundaries, and the direct-replacement control confirms those boundaries by saving abXef. In ordinary text editing, Left and Right collapse a selection to its start and end respectively, without moving another character beyond that boundary.

- Actual Behavior:

  Direct replacement saved abXef, proving cd was selected. Left then X saved abcXdef; Right then X saved abcdeXf. Left placed the caret inside the selection, one character to the right of its start; Right placed it one character after the selection end.

- Affected Workflow and User Impact:

  After selecting note text, arrow navigation positions the caret incorrectly, so subsequent typing edits the wrong character boundary.

- Reproducibility:
  Consistently reproducible

### BUG-004: Copying a MIDI-MAP with its target module leaves the pasted mapping bound to the old module ID

- Environment and Preconditions:

  Open the supplied source-fixture.vcv in the fixed Rack Free build with Fundamental 2.6.4 installed. It contains a VCO and Core MIDI-MAP; the source UI displays CC01: Frequency (VCO). Open the supplied garden-base.vcv as the destination after copying.

- Steps to Reproduce:

  1. Open source-fixture.vcv and confirm that MIDI-MAP displays CC01: Frequency (VCO).
  2. Select both modules with Ctrl+A and copy them with Ctrl+C.
  3. Open garden-base.vcv, paste with Ctrl+V, and save the destination as pasted.vcv.
  4. Reopen the destination or inspect its native patch.json and the MIDI-MAP display. Compare the pasted VCO ID with the MIDI-MAP target moduleId.
  5. Alternative route: select the mapped VCO and MIDI-MAP in the source patch, use Edit > Save selection as, import the .vcvs into another patch, and inspect the imported mapping and new module IDs.

- Expected Behavior:

  The copied MIDI-MAP should still target the copied VCO frequency parameter after the two modules receive new IDs in the destination patch.

- Basis for Expected Behavior:

  The source UI resolves CC01 to the VCO frequency parameter, and the clipboard includes both the mapped VCO and its MIDI-MAP. Copying those selected modules into another patch should preserve their internal control relationship when Rack assigns new module IDs; an unchanged reference to an absent ID cannot control the copied VCO.

- Actual Behavior:

  The source UI shows CC01: Frequency (VCO), and the clipboard contains both modules and target moduleId 10. The saved destination assigns the VCO id 753054201548325, while the MIDI-MAP still stores target moduleId 10. No module 10 exists in that patch; the pasted UI displays CC01 without the Frequency target. The separate Save selection as/Import selection route also assigned the imported VCO id 8689611433686400 while the imported MIDI-MAP kept absent target moduleId 10.

- Affected Workflow and User Impact:

  Users who copy a mapped instrument and its MIDI-MAP into another patch silently lose the target binding and must remap the control.

- Reproducibility:
  Consistently reproducible

### BUG-005: Import Selection silently drops a missing module without a warning

- Environment and Preconditions:

  Open the fixed Rack Free build with Core available. Prepare a .vcvs selection containing a Core Notes module and a reference to an unavailable module. Prepare a .vcv patch with the same unavailable module for the Open control.

- Steps to Reproduce:

  1. Use File > Import Selection to load the mixed .vcvs into an existing patch.
  2. Save the patch and verify that the imported Core Notes module was added.
  3. Use File > Open on the control .vcv containing the same unavailable module; compare the warnings.

- Expected Behavior:

  Import Selection should tell the user which module is unavailable, as ordinary Open does, so the incomplete imported selection is identifiable.

- Basis for Expected Behavior:

  The same fixed build's ordinary Open path displays a named missing-module warning for the unavailable module. Importing a selection can omit that module just as Open can, so the user needs the same warning to identify the omission.

- Actual Behavior:

  Import Selection accepted the mixed .vcvs and the saved native patch gained a new Core Notes module, but no missing-module warning appeared. Opening the control .vcv displayed the named warning for the same unavailable module.

- Affected Workflow and User Impact:

  Users can import incomplete presets without learning that modules were omitted.

- Reproducibility:
  Consistently reproducible

### BUG-006: Initialize leaves MIDI-CV release velocity enabled

- Environment and Preconditions:

  Load the supplied Core MIDI-CV fixture with release velocity and retrigger on resume explicitly disabled in its native patch. No MIDI hardware is required.

- Steps to Reproduce:

  1. In the MIDI-CV context menu, enable Use release velocity and Retrigger on resume.
  2. Save the native patch and verify both flags are true.
  3. Invoke the module's visible Initialize command, save again, and compare both flags.

- Expected Behavior:

  Initialize should reset the release velocity option along with the other MIDI-CV configuration options.

- Basis for Expected Behavior:

  The same Initialize action resets Retrigger on resume. The fixed source's MidiParser reset path writes the other configuration flags but omits releaseVelocityEnabled; the later upstream change explicitly initializes it.

- Actual Behavior:

  The saved patch changed retriggerOnResume from true to false, confirming Initialize ran, but releaseVelocityEnabled remained true.

- Affected Workflow and User Impact:

  A MIDI-CV module can retain release-velocity behavior after a user initializes it.

- Reproducibility:
  Consistently reproducible

### BUG-007: German tag dropdown keeps the English label order

- Environment and Preconditions:

  Use the fixed Rack Free build with the same installed Core/Fundamental modules and module browser. Compare English and German language settings.

- Steps to Reproduce:

  1. Open the browser tag dropdown in English and locate Blank and External.
  2. Switch Rack to German, restart the same build, and verify translated browser labels.
  3. Open the tag dropdown again and locate Extern and Platzhalter.

- Expected Behavior:

  The translated tag list should be sorted by its visible German labels, placing Extern before Platzhalter.

- Basis for Expected Behavior:

  The English dropdown presents Blank before External in alphabetical label order. German translation changes those displayed labels to Platzhalter and Extern; a later upstream change specifically sorts tags by translated label.

- Actual Behavior:

  English displayed Blank before External. German displayed Platzhalter before Extern, preserving English-key order instead of German label order.

- Affected Workflow and User Impact:

  German-speaking users encounter a nonalphabetic tag menu when browsing modules.

- Reproducibility:
  Consistently reproducible

### BUG-008: Fractional pixel ratio resets the cursor during locked parameter drag

- Environment and Preconditions:

  Use the fixed Rack Free build with Fundamental VCF in a one-module patch, a 1920 by 1080 Xorg desktop, and native cutoff 0.5. Set pixelRatio to 1.25 and enable cursor lock; use ratio 1.0 with lock and ratio 1.25 without lock as controls.

- Steps to Reproduce:

  1. At ratio 1.25 with lock, place the pointer on VCF cutoff at (584,347), press the mouse button, and measure its position.
  2. Drag upward 20 screen pixels, release, save, and read native cutoff.
  3. Repeat the corresponding 20-pixel drag at ratio 1.0 with lock and ratio 1.25 without lock; compare pointer and saved values.

- Expected Behavior:

  Enabling cursor lock at a fractional pixel ratio should not relocate the pointer by an unrelated screen offset or produce a large cutoff jump from a short drag.

- Basis for Expected Behavior:

  At ratio 1.0 the locked pointer stays at its starting coordinate and the short drag changes cutoff only slightly. At ratio 1.25 without lock the pointer follows the requested drag and the cutoff also changes slightly.

- Actual Behavior:

  At ratio 1.25 with lock, pressing at (584,347) reset the pointer to (564,310); the saved cutoff rose from 0.5 to 0.9934424. The ratio-1.0 locked control kept the pointer at (564,310) and saved 0.5237803. The ratio-1.25 unlocked control followed the drag to (584,327) and saved 0.5190243.

- Affected Workflow and User Impact:

  Short parameter drags at fractional UI scale can jump to a nearly maximal setting, disrupting precise sound design.

- Reproducibility:
  Consistently reproducible
