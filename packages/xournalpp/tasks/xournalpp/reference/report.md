# Bug QA Report

## Basic Information

- Software Under Test: Xournal++
- Software Version: 1.3.6~dev, pinned commit 199ccc6e47d6d4aa162db617d4d7c4210ab8ee57
- Shared Test Environment: Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic x86_64, GNOME/Xorg 1920x1080, en_US.UTF-8, GTK 3.24.33. BUG-001 through BUG-012 used one build of the pinned source; BUG-013 through BUG-022 used a source rebuild at the same commit. The guest system timezone was Asia/Hong_Kong; test commands used UTC.

## Bug List

- Unicode fixture notation: The `\u` escapes below denote literal Unicode characters in the observed chooser title.

### BUG-001: QPDF export displaces annotations on an unequal-boxes PDF background

- Environment and Preconditions:
  A generated PDF-backed XOPP contains three red annotation crosses centered on green PDF landmarks. Its PDF has unequal page boxes. This is a synthetic input on Ubuntu/Xorg.
- Steps to Reproduce:
  1. Run the installed export interface with --export-pdf-backend=qpdf --create-pdf=qpdf-export.pdf on unequal-boxes-annotated.xopp.
  2. Render the first exported page at 72 dpi and compare it with a Cairo-backend export of the same input.
  3. Open unequal-boxes-annotated.xopp in Xournal++ and confirm the original marks overlay the landmarks.
- Expected Behavior:
  The red annotation crosses remain centered on the green PDF landmarks after export.
- Basis for Expected Behavior:
  Exporting annotations over a PDF background should preserve their page positions; the same input's Cairo export provides a working alignment control.
- Actual Behavior:
  QPDF export returned successfully, but all three red crosses appeared about 60-65 pixels left of their landmarks in the 72-dpi render. The Cairo export kept the crosses centered.
- Affected Workflow and User Impact:
  The resulting QPDF file places notes away from their intended locations on this unequal-boxes document.
- Reproducibility:
  Consistently reproducible

### BUG-002: Lua laser-pointer color call errors with an invalid tool name

- Environment and Preconditions:
  Xournal++ is open with a document and the QAColor Lua plugin installed in the task profile. Its menu callback calls changeToolColor for pen, then laserPointerPen.
- Steps to Reproduce:
  1. Open the Plugin menu and click QA Color Check.
  2. In the callback, call app.changeToolColor({color=0x000000, tool='pen'}) as control, followed by app.changeToolColor({color=0xFF0000, tool='laserPointerPen'}).
- Expected Behavior:
  The laserPointerPen call accepts the named tool and sets its color to red.
- Basis for Expected Behavior:
  The plugin API's color-change operation should apply to the selected named tool; the pen call demonstrates that the callback and API are functioning.
- Actual Behavior:
  The log records 'QA_COLOR pen true nil', then 'QA_COLOR laserPointerPen false ... tool "none" is not valid or no tool has been selected'.
- Affected Workflow and User Impact:
  The plugin cannot change the laser-pointer pen color through this call in the observed state.
- Reproducibility:
  Consistently reproducible

### BUG-003: Invalid numeric view states leave the document gray at 700%

- Environment and Preconditions:
  Two independent fixed-pin inputs were tested: a fresh document in a profile with displayDpi=0 and a 160x100 PNG on the image clipboard, and a one-page wide-page.xopp with saved per-document zoom=-nan. Normal displayDpi=-1 and zoom=1 profiles served as controls.
- Steps to Reproduce:
  1. With displayDpi=-1, paste clipboard.png into a fresh document; repeat the same paste in a separate displayDpi=0 profile.
  2. In another profile, open wide-page.xopp with saved zoom=-nan; open the same XOPP with zoom=1 as its control.
  3. Compare page visibility and the zoom indicators after each application has settled.
- Expected Behavior:
  Both documents should remain visible at finite, usable zoom values; invalid numeric settings should be rejected or replaced.
- Basis for Expected Behavior:
  Each identical input renders under its finite-value control. A numeric view setting should not make a document unreadable.
- Actual Behavior:
  The zero-DPI paste view was uniformly gray with no visible image and a 700% indicator, while its normal-DPI control showed the image at 79%. The XOPP with zoom=-nan also showed a gray page and 700%, while the same file at zoom=1 showed its text at 100%. Both processes stayed alive.
- Affected Workflow and User Impact:
  In the tested invalid numeric view states, image pasting or opening a saved document leaves its content unreadable until the profile or metadata is corrected.
- Reproducibility:
  Consistently reproducible

### BUG-004: QPDF export hides a checkmark behind an AcroForm checkbox

- Environment and Preconditions:
  The attached one-page TestCheckMark.pdf is an AcroForm PDF. A synthetic TestCheckMark-probe.xopp uses it as a PDF background and contains one red pen checkmark crossing the first CPAP checkbox. The source reporter XOPP was unavailable.
- Steps to Reproduce:
  1. Open TestCheckMark-probe.xopp with the pinned Xournal++ GUI and observe the red mark crossing the first CPAP checkbox.
  2. Export this exact XOPP with the installed --export-pdf-backend=qpdf --create-pdf=qpdf.pdf interface.
  3. Export the same XOPP with --export-pdf-backend=cairo --create-pdf=cairo.pdf and render both first pages at 1200 pixels high using Poppler.
- Expected Behavior:
  The complete red checkmark remains visible above the PDF checkbox in the exported page.
- Basis for Expected Behavior:
  The app displays the complete stroke above the checkbox, and the same installed binary's Cairo export preserves that layer order. An export should preserve the annotation's visible position and stacking above its background.
- Actual Behavior:
  Both exports succeeded. In QPDF output the white form checkbox covers the middle of the red checkmark, leaving only pieces outside the box. The Cairo output shows the red stroke continuously across the box. The same 26x30-pixel inner-box region has 55 red pixels in QPDF versus 245 in Cairo.
- Affected Workflow and User Impact:
  A recipient of the QPDF export can misread the checked CPAP option as empty on this form.
- Reproducibility:
  Consistently reproducible

### BUG-005: Single-page QPDF export retains a bookmarked non-exported page and its image

- Environment and Preconditions:
  A synthetic three-page outline-source.pdf has a bookmark to page 3, whose resources contain a large image. A three-page outline-source.xopp uses it as the PDF background. This is a bounded replacement for the reporter's unavailable 135-page book and annotated journal.
- Steps to Reproduce:
  1. Open outline-source.xopp with the pinned Xournal++ runtime.
  2. Run the installed export interface with --export-pdf-backend=qpdf --export-range=1 --create-pdf=qpdf.pdf on that XOPP.
  3. Inspect qpdf.pdf's page tree and outline destination. Copy only its visible first page into a new PDF as a size control, and render both first pages with Poppler at 96 dpi.
- Expected Behavior:
  An export limited to journal page 1 omits bookmarks and resources that point to non-exported source pages.
- Basis for Expected Behavior:
  The --export-range=1 option specifies only the first page. A bookmark to source page 3 has no valid destination in a one-page output, and its image is unnecessary to display page 1.
- Actual Behavior:
  The QPDF output has one page-tree page (object 6) but keeps an outline destination to page object 10 outside that tree. Object 10 has a 900,198-byte decoded image resource. The exported file is 1,127,347 bytes; a page-only copy is 906 bytes. The two first-page 96-dpi PNG renders have identical SHA-256 hashes.
- Affected Workflow and User Impact:
  A user sharing only page 1 gets a much larger PDF that still contains unrelated non-exported page content. The synthetic fixture establishes the size/content retention.
- Reproducibility:
  Consistently reproducible

### BUG-006: Selected stroke does not resize from a handle outside the page

- Environment and Preconditions:
  A one-page XOPP has one red X-shaped pen stroke near the left edge. At 100% zoom, selecting it places its left-middle resize handle outside the white page and its right-middle handle inside. The observed window is 800x600 on a 1920x1080 Xorg desktop.
- Steps to Reproduce:
  1. Open the XOPP in the pinned Xournal++ GUI and press Ctrl+A to select its only stroke.
  2. Drag the visible left-middle handle outside the white page left by about 35 screen pixels; save the document.
  3. For control, reopen a copy of the same original XOPP, select its stroke, drag the right-middle handle inside the page right by about 35 pixels, and save. Compare rendered strokes and saved XOPP coordinates.
- Expected Behavior:
  The selected stroke resizes when its visible left handle is dragged, even if the handle falls outside the white page.
- Basis for Expected Behavior:
  A visible selection handle advertises a resize action. The same object's right handle inside the page resizes it successfully under the same GUI and selection state.
- Actual Behavior:
  The outside-page left-handle drag made no visible change; saved stroke points stayed 5 100 40 135 40 100 5 135. The inside-page right-handle control visibly widened the stroke and changed its saved right x coordinate from 40 to 63.151111.
- Affected Workflow and User Impact:
  A user cannot resize a selected drawing by grabbing a handle outside the page edge in this observed layout. The inside-page handle still works.
- Reproducibility:
  Consistently reproducible

### BUG-007: Absolute Lua scroll jumps from a later selected page to page 2

- Environment and Preconditions:
  The pinned Xournal++ GUI opens the 35-page scroll-35.xopp at 100% zoom. A test ScrollProbe Lua plugin registers an absolute action (Alt+9) and a relative control (Alt+0).
- Steps to Reproduce:
  1. Open scroll-35.xopp in the pinned GUI with ScrollProbe enabled.
  2. Press Alt+9. Its callback runs app.setCurrentPage(30), app.scrollToPage(30), then app.scrollToPos(30.38,735.35,false). Observe the page indicator.
  3. Press Alt+0. Its callback resets to page 30, then calls app.scrollToPos(30.38,735.35) in the default relative mode. Observe the page indicator as the control.
- Expected Behavior:
  The absolute call scrolls within the selected page, leaving the view near page 30.
- Basis for Expected Behavior:
  The source report expects absolute scrolling to stay on the selected later page; the paired relative call and visible page control show navigation near page 30/31 is possible.
- Actual Behavior:
  The absolute callback completed, but the page indicator showed 2 of 35 and the sidebar outlined page 2. The paired relative callback showed 31 of 35.
- Affected Workflow and User Impact:
  A plugin seeking content on a later page can send the user near the start of a multi-page document instead.
- Reproducibility:
  Consistently reproducible

### BUG-008: Double-clicking overlapping text edits the back object and raises it visually

- Environment and Preconditions:
  Pinned Xournal++ on Ubuntu/Xorg opens a synthetic XOPP with red BACK TEXT behind blue FRONT TEXT at identical coordinates. The selection tool is active.
- Steps to Reproduce:
  1. Open original.xopp and select the selection tool.
  2. Double-click a glyph region shared by both text objects, type Z, and save.
  3. Open a separate original copy; double-click a blue-only region beyond the red text extent, type Z, and save as a normal control.
- Expected Behavior:
  The visually front blue text receives the overlapping double-click edit and remains above the red text.
- Basis for Expected Behavior:
  The blue object is visually frontmost at the overlap and can be edited by the same action in its blue-only region; editing a text object should not unexpectedly alter its stacking order.
- Actual Behavior:
  At the overlap, the red back object changed from BACK TEXT to BAZCK TEXT while the blue front object stayed unchanged. The after screenshot shows the red text painted over blue. In the blue-only control, blue FRONT TEXT changed to FRONT TEXZT and red stayed unchanged.
- Affected Workflow and User Impact:
  A user with overlapping labels can edit a hidden label instead of the visible one and change which label obscures the other.
- Reproducibility:
  Consistently reproducible

### BUG-009: No-background PDF export still requires a missing source PDF

- Environment and Preconditions:
  The pinned Ubuntu/Xorg build has a one-page XOPP with one red pen stroke and an absolute source-PDF background reference. The source PDF exists for the control and is then removed without changing the XOPP.
- Steps to Reproduce:
  1. Run the installed binary with --export-no-background --create-pdf=present.pdf on fixture.xopp while its referenced source PDF exists.
  2. Remove only the referenced source PDF and rerun the same command on the same XOPP with --create-pdf=missing.pdf.
  3. Compare exit codes, output files and the rendered successful export.
- Expected Behavior:
  The no-background export produces a PDF containing the annotation even after the source background PDF is unavailable.
- Basis for Expected Behavior:
  The explicit --export-no-background option asks to omit the PDF background. The same document and option successfully export the red annotation when the source exists; a later upstream repair message addresses this exact missing-source condition.
- Actual Behavior:
  With the source PDF present, the exporter exited 0 and produced a 1,069-byte PDF showing the red stroke on white. When the source PDF was missing, it exited 254, said the background file could not be found, and produced no output PDF.
- Affected Workflow and User Impact:
  A user whose original PDF moved or disappeared cannot export annotations from the XOPP even after choosing an export without the background.
- Reproducibility:
  Consistently reproducible

### BUG-010: A plugin toolbar action disappears from the overflow menu when the window narrows

- Environment and Preconditions:
  Pinned Xournal++ 1.3.6~dev on Ubuntu/Xorg with an isolated profile. The ExampleToolbarIcon plugin from issue #7143 registers a pencil-icon action. The QA Overflow toolbar places Plugin::EXAMPLETOOLBARICON between Delete and Zoom in.
- Steps to Reproduce:
  1. Launch Xournal++ with the supplied profile and a 1050x650 window; locate the plugin pencil icon between Delete and Zoom in.
  2. Resize that same window to 450x650 so the plugin button is no longer visible on the toolbar.
  3. Click the toolbar overflow arrow and inspect its actions.
- Expected Behavior:
  The hidden Example plugin action appears in the overflow menu, as do other hidden actions.
- Basis for Expected Behavior:
  The plugin action is registered and visible in the wide-toolbar control. The same toolbar moves its hidden built-in Zoom in and Zoom out actions into the overflow menu.
- Actual Behavior:
  The wide toolbar shows the plugin pencil icon. In the narrow window that icon disappears; the open overflow menu contains Zoom in and Zoom out, but no Example plugin action.
- Affected Workflow and User Impact:
  Users with a narrow window cannot invoke this registered plugin action from the toolbar.
- Reproducibility:
  Consistently reproducible

### BUG-011: Draw Double Arrow uses a Color icon under the Lucide theme

- Environment and Preconditions:
  Pinned Xournal++ 1.3.6~dev on Ubuntu/Xorg. The supplied isolated profiles select iconsColor or iconsLucide and the identical QA Double Arrow toolbar with DRAW_ARROW and DRAW_DOUBLE_ARROW.
- Steps to Reproduce:
  1. Launch the supplied control profile and observe the Draw Arrow and Draw Double Arrow toolbar icons.
  2. Launch the target profile, which selects iconsLucide, and observe the same toolbar icons.
  3. Compare the supplied screenshots and inspect the installed Lucide and Color theme assets for xopp-draw-double-arrow.svg.
- Expected Behavior:
  With iconsLucide selected, Draw Double Arrow displays a Lucide-specific icon like the neighboring Draw Arrow action.
- Basis for Expected Behavior:
  The source issue identifies the missing Lucide asset. The same installed toolbar switches its Pen and Draw Arrow icons between the Color and Lucide controls.
- Actual Behavior:
  The Draw Double Arrow icon is pixel-identical across the 28x30-pixel target/control region, while Pen and Draw Arrow change. Both installed Lucide variants lack xopp-draw-double-arrow.svg, so the button shows the Color fallback.
- Affected Workflow and User Impact:
  The Draw Double Arrow button is visually inconsistent with the selected Lucide theme. It remains visible.
- Reproducibility:
  Consistently reproducible

### BUG-012: Entering fullscreen restores a hidden toolbar and sidebar

- Environment and Preconditions:
  Pinned Xournal++ 1.3.6~dev on Ubuntu GNOME/Xorg, with a six-page PDF open and both panels initially visible. The issue reporter used Debian/Wayland 1.3.8.
- Steps to Reproduce:
  1. In the same open window, press F9 to hide the toolbar and F12 to hide the sidebar.
  2. Confirm both panels disappear, then press F11 to enter fullscreen.
  3. Observe the toolbar and sidebar, then press F11 again to exit fullscreen.
- Expected Behavior:
  The toolbar and sidebar stay hidden when the window enters fullscreen.
- Basis for Expected Behavior:
  The issue gives F9/F12/F11 as the exact reproducer and asks that the prior visibility setting persist. F9/F12 hide both panels in the fixed build before the mode transition.
- Actual Behavior:
  The F9/F12 screenshot has neither panel. On entering F11 fullscreen, both panels reappear and occupy document space. On exiting fullscreen, both are hidden again in the same window.
- Affected Workflow and User Impact:
  Readers who hide controls to maximize page space must hide them again after entering fullscreen; the fullscreen view unexpectedly shows the page list and toolbar.
- Reproducibility:
  Consistently reproducible

### BUG-013: A continuous double-loop region selection misses the enclosed stroke

- Environment and Preconditions:
  The real Xournal++ GUI used a same-pin source rebuild on the Ubuntu/Xorg desktop. A one-stroke XOPP was opened in separate processes at 100% zoom.
- Steps to Reproduce:
  1. Choose Select Region and draw one closed clockwise loop around the stroke; Delete and Save As the control.
  2. In an independent copy, trace the same loop twice continuously without releasing, then Delete and Save As.
- Expected Behavior:
  The enclosed stroke should be selected by either closed path and removed by Delete.
- Basis for Expected Behavior:
  The single-loop control selects the same stroke; repeating a closed selection path does not remove the enclosed geometry.
- Actual Behavior:
  The one-loop control saved zero strokes; the continuous double-loop target did not select the stroke and saved one stroke after Delete.
- Affected Workflow and User Impact:
  An intended multi-loop Select Region gesture fails to select and delete the enclosed content in this geometry.
- Reproducibility:
  Consistently reproducible

### BUG-014: Traditional Chinese Export Logs chooser uses Simplified Chinese text

- Environment and Preconditions:
  The real Xournal++ GUI used a same-pin source rebuild on the Ubuntu/Xorg desktop. An independent zh_TW.UTF-8 profile used a private generated locale; an en_US.UTF-8 profile was the control.
- Steps to Reproduce:
  1. Launch the Traditional Chinese GUI with LOCPATH, LC_ALL=zh_TW.UTF-8 and LANGUAGE=zh_TW.
  2. Open Edit > Preferences > Input System > Export debug info and inspect the chooser title.
  3. Repeat in the independent English profile.
- Expected Behavior:
  A Traditional Chinese interface should not show a Simplified Chinese chooser title.
- Basis for Expected Behavior:
  The zh_TW locale was active in the surrounding application UI; the corresponding English control identifies the same chooser as Export Logs.
- Actual Behavior:
  The Traditional Chinese chooser title was '\u5bfc\u51fa\u65e5\u5fd7', while the English control displayed 'Export Logs'.
- Affected Workflow and User Impact:
  The debug-log export dialog presents inconsistent script to Traditional Chinese readers.
- Reproducibility:
  Consistently reproducible

### BUG-015: Undoing a TeX edit removes the object before restoring its prior content

- Environment and Preconditions:
  The real Xournal++ GUI used a same-pin source rebuild on the Ubuntu/Xorg desktop. A selected existing TeX object contained x^2; the guest had the TeX packages needed by the application template.
- Steps to Reproduce:
  1. Open the prepared XOPP, edit the selected TeX source from x^2 to x^3, confirm the valid preview, and save.
  2. Invoke Undo once and save, then invoke Undo again and save the second checkpoint.
- Expected Behavior:
  One Undo of the edit should restore the previous x^2 object without making it disappear.
- Basis for Expected Behavior:
  Undo is expected to reverse the most recent edit; the original x^2 object existed before the edit.
- Actual Behavior:
  The edited save had one x^3 TeX image. After one Undo the saved XOPP had no TeX image; after a second Undo it again had one x^2 TeX image.
- Affected Workflow and User Impact:
  A single Undo after editing a TeX formula unexpectedly removes it from the document.
- Reproducibility:
  Consistently reproducible

### BUG-016: An invalid existing page-template file silently opens as a default page

- Environment and Preconditions:
  The real Xournal++ GUI used a same-pin source rebuild on the Ubuntu/Xorg desktop. Separate profiles opened existing valid-header and invalid-header .xopt files differing only in their header.
- Steps to Reproduce:
  1. Open the valid-header .xopt in a fresh process and inspect the page background.
  2. Open the invalid-header .xopt in a separate fresh process and inspect the page and any error dialog.
- Expected Behavior:
  An invalid existing template file should signal that it could not be loaded.
- Basis for Expected Behavior:
  The valid control loads the requested plain page; presenting a default page for an invalid file can conceal a failed import.
- Actual Behavior:
  The invalid-header file opened without a visible error and showed a default lined page; the valid control showed the requested plain white page.
- Affected Workflow and User Impact:
  Users can mistake a silently substituted default page for the contents of their template.
- Reproducibility:
  Consistently reproducible

### BUG-017: System XDG settings are ignored while identical user settings hide the toolbar

- Environment and Preconditions:
  The real Xournal++ GUI used a same-pin source rebuild on the Ubuntu/Xorg desktop. Two independent processes used identical settings.xml bytes with showToolbar=false.
- Steps to Reproduce:
  1. Launch one process with the file under XDG_CONFIG_DIRS and an empty XDG_CONFIG_HOME.
  2. After it exits, launch a second process with the same file under XDG_CONFIG_HOME.
  3. Compare settings-load logs and main toolbar visibility.
- Expected Behavior:
  The application should honor the supplied configuration file in the standard system XDG configuration directory.
- Basis for Expected Behavior:
  XDG_CONFIG_DIRS is the standard fallback configuration location; the identical user-home control proves the file's setting is effective.
- Actual Behavior:
  The system-directory target logged that user settings were missing and regenerated defaults, showing both toolbar rows; the user-home control hid them.
- Affected Workflow and User Impact:
  A system-managed toolbar preference does not take effect in the tested XDG_CONFIG_DIRS deployment.
- Reproducibility:
  Consistently reproducible

### BUG-018: Undo restores a filled stroke with the wrong alpha value

- Environment and Preconditions:
  The real Xournal++ GUI used a same-pin source rebuild on the Ubuntu/Xorg desktop. A closed pen stroke originally saved with fill=255 was selected; an independent opened-and-saved copy retained fill=255.
- Steps to Reproduce:
  1. With Select Object, use the general toolbar Fill button once to change the selected stroke from fill=255 to fill=128.
  2. Use that Fill button again to remove fill, then invoke Undo once and Save As.
  3. Compare the saved fill attribute with the immediately preceding fill=128 state and the independent control.
- Expected Behavior:
  Undoing the fill removal should restore the selected stroke's preceding fill=128 value.
- Basis for Expected Behavior:
  Undo should reverse the last fill change, preserving the prior alpha value; the independent save confirms the input's original fill attribute.
- Actual Behavior:
  The post-removal save had no fill attribute, but one Undo saved fill=1 instead of the preceding fill=128.
- Affected Workflow and User Impact:
  Undo changes a filled stroke's opacity rather than restoring its prior fill level in this sequence.
- Reproducibility:
  Consistently reproducible

### BUG-019: Undoing a middle-layer merge restores the wrong layer order

- Environment and Preconditions:
  The real Xournal++ GUI used a same-pin source rebuild on the Ubuntu/Xorg desktop. A three-layer document had visible bottom-to-top order A/B/C.
- Steps to Reproduce:
  1. In one copy, select middle layer B, Merge Down, Undo once, and Save As.
  2. In an independent copy, merge top layer C down, Undo once, and Save As.
  3. Compare the saved layer order in both files with the original A/B/C order.
- Expected Behavior:
  Undo should restore the original A/B/C layer order in either case.
- Basis for Expected Behavior:
  Undoing a merge should reconstruct the original layer stack; the top-layer control provides a working comparison.
- Actual Behavior:
  The middle-layer target saved order A/C/B after Undo; the top-layer control restored A/B/C.
- Affected Workflow and User Impact:
  A middle-layer merge followed by Undo changes document stacking and can alter which content appears above other layers.
- Reproducibility:
  Consistently reproducible

### BUG-020: Theme names containing a digit fail dark title-bar recognition

- Environment and Preconditions:
  The real Xournal++ GUI used a same-pin source rebuild on the Ubuntu/Xorg desktop. Separate processes used byte-identical dark GTK CSS under QATheme-dark and QATheme1-dark.
- Steps to Reproduce:
  1. Launch a process with GTK_THEME=QATheme-dark and capture the title bar and log.
  2. Launch a separate process with GTK_THEME=QATheme1-dark using the same CSS and capture the title bar and log.
- Expected Behavior:
  Equivalent dark themes should produce the same dark title-bar selection regardless of a digit in the theme name.
- Basis for Expected Behavior:
  Both theme directories contained identical CSS and the guest GTK probe reported the same dark background for each.
- Actual Behavior:
  QATheme-dark had a dark title bar; QATheme1-dark had a light title bar and logged 'Fails to extract theme root name from: QATheme1-dark'. Both application toolbars remained dark.
- Affected Workflow and User Impact:
  A user-selected dark theme with a digit in its name leaves the title bar visibly inconsistent in this setup.
- Reproducibility:
  Consistently reproducible

### BUG-021: A failed emergency restore deletes the original recovery file

- Environment and Preconditions:
  The real Xournal++ GUI used a same-pin source rebuild on the Ubuntu/Xorg desktop. A synthetic zero-page XOPP and a valid one-page XOPP were staged as emergency save files in separate profiles.
- Steps to Reproduce:
  1. Start the valid control profile and choose Restore; confirm its page opens.
  2. Start the zero-page target profile and choose Restore; dismiss the no-pages error and inspect the original recovery file before terminating the app.
- Expected Behavior:
  A failed restore should retain the original recovery file for inspection or retry.
- Basis for Expected Behavior:
  The application reports the document cannot be opened; retaining an unrecovered user file is the expected recovery behavior. The valid control demonstrates normal consumption after success.
- Actual Behavior:
  The zero-page target showed a corrupted/no-pages error; after dismissal, its original emergency file was absent. The one-page control restored successfully.
- Affected Workflow and User Impact:
  A failed recovery attempt removes the user's original recovery artifact in this invalid-file case.
- Reproducibility:
  Consistently reproducible

### BUG-022: Stylus Hand pan logs a false impossible-event warning on window re-entry

- Environment and Preconditions:
  The real Xournal++ GUI used a same-pin source rebuild on the Ubuntu/Xorg desktop. A Linux uinput tablet was recognized by XInput as a Wacom STYLUS and explicitly mapped to Pen in a disposable Xournal++ profile; Hand was selected.
- Steps to Reproduce:
  1. Press the virtual pen tip and pan within the application window as the control.
  2. Keep the tip pressed, move the stylus pointer outside the right edge of the Xournal++ window, then move back inside and release.
  3. Compare the application log before and after the cross-window path.
- Expected Behavior:
  An ordinary tip-down leave and re-entry should not be flagged as impossible hardware or driver input.
- Basis for Expected Behavior:
  The same tablet's in-window Hand pan worked without the warning; the event coordinates crossed the actual 800-pixel window boundary.
- Actual Behavior:
  Only the cross-window target logged 'Discard impossible event - this is a sign of bugged hardware or drivers' at 16:12:34.222 UTC. The process stayed alive.
- Affected Workflow and User Impact:
  The application produces a misleading hardware/driver warning for this Hand-tool motion sequence.
- Reproducibility:
  Consistently reproducible
