# Bug QA Report

## Basic Information

- Software Under Test: nomacs (Image Lounge)
- Software Version: Image Lounge 3.23.4, pinned source commit 206fd116c47de916d93b4aeadc246643e0982340

- Shared Test Environment: Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic, x86_64, GNOME/Xorg 1920x1080, LANG=en_US.UTF-8; guest system zone Asia/Hong_Kong (+08:00), test-command TZ=UTC; Qt 6.2.4, Exiv2 0.27.5, OpenCV 4.5.4.

## Bug List

### BUG-001: Browsing a TIFF-only folder shows no images

- Environment and Preconditions:
  Nomacs Image Lounge 3.23.4 ran on Ubuntu 22.04.3 Xorg. A folder contained two valid 320x240 TIFF files with identical content; one had already opened and displayed normally through the file-open command. The current pinned build was also checked with a newly generated configuration lacking a browseFilters override.

- Steps to Reproduce:
  1. Use Ctrl+Shift+O and select the folder containing only control.tif and target.TIF.
  2. Observe the folder tab and browsing area.
  3. Use the same folder command to open a folder containing a known-good PNG as a control.

- Expected Behavior:
  The supported TIFF files are available for browsing in their folder.

- Basis for Expected Behavior:
  The target TIFF opened directly in the same installed application, and the same folder route displayed an image in the PNG control folder.

- Actual Behavior:
  The TIFF-only folder tab showed a blank browsing area, and both TIFF files appeared greyed out in the file explorer tree. The PNG control folder displayed its image. The clean-launch log indexed zero TIFF folder items and one PNG control item.

- Affected Workflow and User Impact:
  Browsing a TIFF-only directory provides no selectable image even though its TIFFs can be opened directly.

- Reproducibility:
  Consistently reproducible

### BUG-002: Closing a rotated TIFF tab skips the unsaved-change prompt

- Environment and Preconditions:
  In nomacs Image Lounge 3.23.4 on Xorg, target-2.tif was a supported 320x240 two-color TIFF. A toolbar rotation changed the displayed image to 240x320 and marked its tab with an asterisk; no save or undo was performed. An unmodified control.png tab was also open.

- Steps to Reproduce:
  1. Open target-2.tif through the GUI Open dialog and rotate it with the toolbar control; confirm its tab reads target-2.tif* and the title shows 240 x 320.
  2. Select the modified TIFF tab and click that tab's X.
  3. Observe the immediate and settled viewer states for a save or discard prompt.

- Expected Behavior:
  Closing the modified tab asks whether to save or discard its unsaved rotation.

- Basis for Expected Behavior:
  The tab's asterisk and changed orientation indicate an unsaved image edit. Closing that tab should give the user a decision about the modification.

- Actual Behavior:
  The modified TIFF tab disappeared and the existing Recent Files view became visible. No save or discard dialog appeared immediately or in the later settled screenshot. The window title still displayed the prior TIFF name after the tab was removed, so the observation does not establish a saved-file outcome.

- Affected Workflow and User Impact:
  The user gets no save decision when closing this edited image tab.

- Reproducibility:
  Consistently reproducible

### BUG-003: Fit Image to Window does not refit after the viewer window shrinks

- Environment and Preconditions:
  Nomacs Image Lounge 3.23.4 ran on Ubuntu 22.04.3 Xorg. Open the supplied 320x240 colors.png in a 986x686 viewer window.

- Steps to Reproduce:
  1. Open colors.png in the viewer and size its window to 986x686.
  2. Press Ctrl+0 (Fit Image to Window); confirm the entire image is visible at 263.3%.
  3. Resize the actual viewer window to 700x500 and observe the image and zoom indicator.
  4. Press Ctrl+0 again as a control.

- Expected Behavior:
  After the window shrinks, a fitted image remains fully visible at an updated fit scale.

- Basis for Expected Behavior:
  The UI's Fit Image to Window command fits the image to the available viewport before and after the resize; the issue #1529 discussion describes retaining fit after a fit action until a user breaks that fit.

- Actual Behavior:
  After the window shrank, zoom remained 263.3% and the right part of the image was cropped. A second Ctrl+0 reduced zoom to 185.8% and made the full image visible. With a larger image, the retained fit scale was 26.9%, and another Ctrl+0 restored the full view at 20.9%.

- Affected Workflow and User Impact:
  A user who resizes a fitted viewer must reapply Fit Image to Window to inspect the complete image.

- Reproducibility:
  Consistently reproducible

### BUG-004: File > Find & Filter and Ctrl+F fail to open the working search dialog

- Environment and Preconditions:
  A folder containing three 320x240 PNG files named 2a.png, 10a.png and 100a.png was open in the real viewer, with focus outside text fields.

- Steps to Reproduce:
  1. Open the folder in nomacs and select File > Find & Filter; observe the viewer.
  2. Press Ctrl+F in the viewer and observe again.
  3. Click the toolbar funnel icon, then enter 2a in the Find & Filter search field as a control.

- Expected Behavior:
  The named File menu action and its displayed Ctrl+F shortcut open Find & Filter, allowing a filename query.

- Basis for Expected Behavior:
  The File menu advertises Find & Filter and Ctrl+F; the toolbar funnel opens the same functional search dialog in the tested viewer state.

- Actual Behavior:
  Neither the File menu action nor Ctrl+F opened a visible search interface. The toolbar funnel did open Find & Filter, listed all three filenames, and narrowed the list to 2a.png after that query.

- Affected Workflow and User Impact:
  A user cannot begin the working filename search from the advertised menu action or shortcut in this viewer state and must use the toolbar icon.

- Reproducibility:
  Consistently reproducible

### BUG-005: Ascending filename navigation places 100a.png before 10a.png

- Environment and Preconditions:
  Nomacs Image Lounge 3.23.4 ran on Ubuntu 22.04.3 Xorg. One folder contained byte-identical 320x240 PNGs named 2a.png, 10a.png and 100a.png. File > Sort showed by Filename and Ascending selected.

- Steps to Reproduce:
  1. Open 2a.png through the GUI file-open dialog.
  2. Press Right three times, recording the displayed filename after each press.
  3. Select File > Sort > Descending, reopen 2a.png, and press Right three times as a mode-change control.

- Expected Behavior:
  Ascending comparison of complete numeric filename prefixes displays 2a.png, 10a.png, then 100a.png.

- Basis for Expected Behavior:
  PR #1711 describes inconsistent numeric-prefix comparisons and a fix that compares complete digit runs; the GUI explicitly labels the selected mode by Filename and Ascending.

- Actual Behavior:
  The title sequence in ascending mode was 2a.png, 100a.png, 10a.png, then 2a.png. After selecting Descending, the sequence from 2a.png was 10a.png, 100a.png, then 2a.png; all three files loaded.

- Affected Workflow and User Impact:
  Users reviewing this tested numeric image sequence encounter 100a.png before 10a.png in ascending filename mode.

- Reproducibility:
  Consistently reproducible

### BUG-006: Zooming one image tab changes the view remembered by another tab

- Environment and Preconditions:
  Nomacs Image Lounge 3.23.4 ran on the pinned Ubuntu/Xorg desktop. Separate tabs held first.png and 2a.png, byte-identical valid 320x240 PNGs. Other preexisting tabs were present but were not used in the target action.

- Steps to Reproduce:
  1. Select first.png and press Ctrl+0 to fit the image at a large scale; capture its appearance.
  2. Select the 2a.png tab and press Ctrl+1 to set that tab's image to 100%.
  3. Return to first.png without using a zoom control there, and compare its image scale with the first capture.
  4. Return to 2a.png as a control.

- Expected Behavior:
  Changing 2a.png to 100% leaves first.png at the fitted scale that was set in its own tab.

- Basis for Expected Behavior:
  Issue #1652 specifies that zoom/pan should belong to the current tab and be recalled on a tab switch; the separate image tabs in the viewer imply distinct view states.

- Actual Behavior:
  first.png initially filled and overflowed much of the viewport after Ctrl+0. Once 2a.png was set to 100%, first.png returned as a much smaller centered image, with no zoom action on first.png. The 2a.png return showed the same small scale.

- Affected Workflow and User Impact:
  Switching among images after zooming one forces users to restore the prior zoom of other tabs.

- Reproducibility:
  Consistently reproducible

### BUG-007: Recursive scanning omits child-folder images from browsing and search

- Environment and Preconditions:
  Nomacs Image Lounge 3.23.4 ran on the pinned Ubuntu/Xorg desktop with File > Scan Folder Recursive checked. The first test used root_red.png and child/deep/target_041_green.png. The second used a parent folder with root.png, sub1/a.png and sub2/b.png, all valid PNGs.

- Steps to Reproduce:
  1. Open root_red.png and ensure File > Scan Folder Recursive is checked.
  2. Use the toolbar funnel to open Find & Filter; enter target_041 and observe its result list.
  3. Open child/deep/target_041_green.png directly and inspect its unfiltered Find & Filter list as a readability and indexing control.
  4. For the second fixture, choose the parent directory through File > Open Directory and inspect its image count. Press Right twice, then open sub2 directly as a control.

- Expected Behavior:
  Recursive folder scanning includes valid child-folder images in parent browsing and filename search.

- Basis for Expected Behavior:
  Issues #785 and #797 both specify nested images when recursive scanning is enabled. The same installed GUI opens each child image directly; the child image appears in its unfiltered Find & Filter list.

- Actual Behavior:
  The parent image search displayed No Matching Items and disabled Filter for target_041. The child image opened directly and its unfiltered Find & Filter list showed target_041_green.png; no same-query child result was captured. In the second fixture, opening the parent displayed only root.png with '1 images'; Right did not reach sub1/a.png or sub2/b.png. Opening sub2 directly displayed b.png.

- Affected Workflow and User Impact:
  Browsing and searching a scanned parent folder omit readable images in nested folders.

- Reproducibility:
  Consistently reproducible

### BUG-008: Thumbnail keeps old pixels after the image file changes

- Environment and Preconditions:
  Pinned nomacs Image Lounge 3.23.4 on Ubuntu 22.04/Xorg. The thumbnail strip was visible. A 320x240 target.png displayed green in both the main viewer and its selected thumbnail; a separate blue PNG was visible as a control.

- Steps to Reproduce:
  1. Open target.png and display its thumbnail strip; confirm the target is green in both places.
  2. Replace target.png at the same path with a yellow 320x240 PNG24 file, keeping the viewer open.
  3. Wait for the main image to refresh and compare it with the selected thumbnail.
  4. Press F5 (Reload File) and compare them again.

- Expected Behavior:
  The target thumbnail updates to the new yellow file content when the displayed image refreshes.

- Basis for Expected Behavior:
  The main viewer updates from the same changed file, while issue #1635 describes the thumbnail memory cache retaining stale content. The thumbnail should represent the file it labels.

- Actual Behavior:
  The main image turned yellow, but its selected thumbnail remained green after the automatic update and after F5. Matched screen pixel samples changed from green to yellow in the main image while staying green in the thumbnail; the file SHA256 changed and the yellow fixture was preserved.

- Affected Workflow and User Impact:
  The thumbnail strip can misrepresent a modified image and lead users to select or inspect the wrong visual version.

- Reproducibility:
  Consistently reproducible

### BUG-009: F11 fullscreen round trip shifts a small image partly outside the window

- Environment and Preconditions:
  Pinned nomacs Image Lounge 3.23.4 on Ubuntu 22.04/Xorg. A one-file folder contained a valid 320x240 PNG. The image was centered at 100% inside a 986x686 viewer window.

- Steps to Reproduce:
  1. Open only.png in that window and note the centered image.
  2. Press F11 to enter fullscreen, then press F11 again to return; do not pan or change zoom.
  3. Observe the same image in the returned window.
  4. Press Ctrl+1 to reset to 100% as a recovery control.

- Expected Behavior:
  The unchanged image remains fully visible when the same window geometry is restored.

- Basis for Expected Behavior:
  The image fits inside the original window at 100%; a fullscreen mode round trip is a view-state transition, not an image edit or navigation. Upstream issue #1693 describes image placement outside a smaller window after fullscreen return, although its original condition includes prior panning.

- Actual Behavior:
  The returned window still showed only.png but shifted its image into the lower-right corner, clipping the right side. Matched screenshot pixels put purple at the center before F11, gray there after F11, and purple near the returned window's lower-right edge. Ctrl+1 recentered the same image.

- Affected Workflow and User Impact:
  The user must reset the view to see the complete image after an ordinary fullscreen round trip.

- Reproducibility:
  Consistently reproducible

### BUG-010: Quick Launch Enter runs the first command instead of the highlighted result

- Environment and Preconditions:
  Pinned nomacs Image Lounge 3.23.4 on Ubuntu 22.04/Xorg, with an image open and File > Quick Launch (Ctrl+L) available.

- Steps to Reproduce:
  1. Press Ctrl+L and type open. Confirm the results are Open, Open Directory, and Open Tabs.
  2. Press Down until Open Directory is highlighted, then press Enter.
  3. Compare the opened dialog with File > Open Directory invoked directly.
  4. Repeat by highlighting Open Tabs with Down before pressing Enter.

- Expected Behavior:
  Enter activates the highlighted result. Open Directory should open a directory chooser, not the Open Image chooser of the first result.

- Basis for Expected Behavior:
  Quick Launch is a command chooser, and the complete upstream #1661 body explicitly describes selecting the last result with Down before Enter. The direct File > Open Directory control establishes that the second command is distinct and available on this build.

- Actual Behavior:
  The highlight moved to Open Directory or Open Tabs, but Enter opened the first result's Open Image chooser in both trials. Direct File > Open Directory opened the different 'Open an Image Directory' chooser.

- Affected Workflow and User Impact:
  A keyboard user can trigger the wrong command while navigating Quick Launch results, blocking efficient access to non-first commands.

- Reproducibility:
  Consistently reproducible

### BUG-011: Empty directory keeps a scrollable thumbnail scene from the previous folder

- Environment and Preconditions:
  Pinned nomacs Image Lounge 3.23.4 on Ubuntu 22.04/Xorg. Use an 800x500 viewer window, a directory of 100 numbered PNGs, and a separate empty directory.

- Steps to Reproduce:
  1. Open an image from the 100-image directory and press Shift+T to show Thumbnail Preview.
  2. Confirm that the populated thumbnail grid has a vertical scrollbar.
  3. Press Ctrl+Shift+O and choose the empty directory through Open an Image Directory.
  4. After the blank grid settles, scroll upward and downward over it and watch the vertical scrollbar.

- Expected Behavior:
  The empty directory has no thumbnails or content range to scroll, so the thumbnail scene should not retain an active vertical scroll range.

- Basis for Expected Behavior:
  The complete upstream #1657 body describes the same transition from an image-filled directory to an empty one and explicitly identifies the empty but scrollable scene. A zero-entry target folder provides an independent content control.

- Actual Behavior:
  The new empty-1657 view was blank, but its vertical scrollbar remained. The scrollbar thumb moved up and down in response to wheel input despite the directory having no files.

- Affected Workflow and User Impact:
  A user opening an empty directory sees a navigable scroll area that implies hidden thumbnails and reflects stale geometry from the previous folder.

- Reproducibility:
  Consistently reproducible

### BUG-012: First Hue/Saturation invocation opens only the generic edit palette

- Environment and Preconditions:
  Nomacs Image Lounge 3.23.4 on Ubuntu 22.04.3 Xorg, freshly launched with a valid 320x240 RGB PNG; the Edit Image/adjustments dock is hidden at startup.

- Steps to Reproduce:
  1. Open colors.png in a fresh nomacs process and confirm only Meta Data Info is visible on the right, with no Edit Image dock.
  2. Choose Adjustments > Hue/Saturation once and inspect the Edit Image dock.
  3. Choose the same menu item again in the same process as a control.

- Expected Behavior:
  The first invocation opens the Hue/Saturation controls, including its sliders.

- Basis for Expected Behavior:
  The selected Adjustments menu item names the tool. Source issue #1660 describes the first invocation after startup with the dock hidden failing to select the tool from its palette.

- Actual Behavior:
  The first invocation opened a generic Edit Image palette showing Rotate and Resize, without Hue/Saturation sliders. The title gained an unsaved-change asterisk. The second invocation displayed the Hue/Saturation section and Hue, Saturation and Brightness sliders.

- Affected Workflow and User Impact:
  A user must trigger the adjustment twice to reach its controls after startup with the dock hidden; the first action also changes the modified state.

- Reproducibility:
  Consistently reproducible

### BUG-013: Cleared star rating returns after accepting Save Image

- Environment and Preconditions:
  Nomacs Image Lounge 3.23.4 on Ubuntu 22.04.3 Xorg. Use a writable PNG with a saved one-star XMP rating, verified in nomacs and with ExifTool, plus a second image in its folder.

- Steps to Reproduce:
  1. Open the saved one-star image and show the info overlay (I). Click its lit first star; confirm all stars are unlit and the tab becomes modified.
  2. Press Right to navigate to the second image. In the Save Image prompt for the first image, choose Yes.
  3. Navigate back to the first image and inspect the star display and XMP Rating with ExifTool.

- Expected Behavior:
  The accepted save persists the cleared rating; the first image remains unstarred after returning.

- Basis for Expected Behavior:
  The UI marks the cleared rating as a change and presents a Save Image confirmation. Issue #1399 identifies the user goal of removing a saved star; the first rating-1 save on the same PNG demonstrates writable metadata.

- Actual Behavior:
  The click displayed zero lit stars. Save Image did appear, but after choosing Yes and returning, one star was lit again. ExifTool still reported XMP Rating=1 and the file modification time had not advanced from the initial rating-1 save.

- Affected Workflow and User Impact:
  Clearing a saved rating is lost despite accepting the save prompt, leaving a misleading one-star classification.

- Reproducibility:
  Consistently reproducible

### BUG-014: A single pasted image URL downloads but opens an empty view

- Environment and Preconditions:
  Nomacs Image Lounge 3.23.4 on Ubuntu 22.04.3 Xorg. Use a fresh -i process, a localhost HTTP server, and a valid 240x160 RGB PNG whose local path opens visibly.

- Steps to Reproduce:
  1. Open a fresh nomacs process with isolated configuration.
  2. Put the HTTP URL of red.png on the clipboard as text/uri-list and press Ctrl+V.
  3. Wait for the HTTP 200 response and nomacs download-complete log, then inspect the selected image view.

- Expected Behavior:
  The downloaded PNG appears in the selected image view.

- Basis for Expected Behavior:
  The identical 240x160 RGB PNG opens visibly from a local path, while the single-URL route downloads and decodes it and creates an image tab. Issue #1336 describes URL paste as an image-opening workflow; its separate multi-URL tab symptom is not claimed here.

- Actual Behavior:
  Nomacs saved the downloaded PNG and opened a tab named for it, but the view stayed empty and displayed 'does not contain any image' after two seconds.

- Affected Workflow and User Impact:
  A user who pastes one image URL sees an empty view despite a successful download.

- Reproducibility:
  Consistently reproducible

### BUG-015: Keyboard zoom ignores the configured fixed zoom levels

- Environment and Preconditions:
  Nomacs Image Lounge 3.23.4 at the pinned commit on Ubuntu 22.04.3 Xorg. Open a valid 2000x1500 PNG. In Settings > Display, enable Use Fixed Zoom Levels and replace the list with 0.5,1,2,4.

- Steps to Reproduce:
  1. Close Settings and press Ctrl+1 to set 100%.
  2. With the image focused, press Up once and read the zoom overlay/status bar.

- Expected Behavior:
  The next configured level above 100% is 200%; zoom should not land at a level missing from the configured list.

- Basis for Expected Behavior:
  The enabled setting explicitly names fixed zoom levels, and its visible custom list contains 50%, 100%, 200% and 400%, with no 150% level.

- Actual Behavior:
  After Up, the real viewer displayed 150.0%, although 150% was absent from the enabled custom level list.

- Affected Workflow and User Impact:
  A keyboard user cannot rely on the configured scale sequence for image comparison or pixel inspection.

- Reproducibility:
  Consistently reproducible

### BUG-016: Single-color indexed PNG opens with gray pixels instead of its palette color

- Environment and Preconditions:
  Pinned nomacs Image Lounge 3.23.4 on Ubuntu 22.04.3 Xorg with Qt 6.2.4. Use the provided 400x300 palette-red.png and its pixel-equivalent RGB control rgb-red.png.

- Steps to Reproduce:
  1. Open palette-red.png through Ctrl+O and inspect the image area.
  2. Open rgb-red.png through the same dialog and compare its color.

- Expected Behavior:
  The indexed image should show red (sRGB 220,53,69), matching the same pixels stored as RGB.

- Basis for Expected Behavior:
  The supplied indexed PNG decodes to sRGB R=220, G=53, B=69 for every pixel in ImageMagick; changing its storage to RGB leaves the intended color unchanged.

- Actual Behavior:
  The indexed image displayed as a gray rectangle in the real viewer. The RGB conversion displayed red in the same viewer. The nomacs status bar described the indexed file as Binary, despite the red palette entry.

- Affected Workflow and User Impact:
  Color inspection of this valid indexed PNG is incorrect; exported or reviewed images can be judged against the wrong appearance.

- Reproducibility:
  Consistently reproducible

### BUG-017: Frameless transparent margin intercepts clicks intended for the window below

- Environment and Preconditions:
  Pinned nomacs Image Lounge 3.23.4 on Ubuntu 22.04.3 Xorg with Qt 6.2.4. Place an xev Event Tester window below a frameless nomacs window opened with the provided 300x200 PNG. The image is centered; desktop coordinate (650,400) is in the visually transparent margin and over Event Tester.

- Steps to Reproduce:
  1. With Event Tester in front, click (650,400) and confirm xev records ButtonPress and ButtonRelease.
  2. Launch the pinned nomacs binary with -i -m frameless and fixture/input.png; confirm the image is centered away from (650,400).
  3. Click (650,400) again and inspect xev.log and the pointer hit window.

- Expected Behavior:
  Clicking the transparent area should deliver the click to the visible underlying application.

- Basis for Expected Behavior:
  The area has no visible nomacs content. Issue #524 requests that other applications remain selectable around the image, and a later upstream commit explicitly fixes missing Xorg/Wayland click-through by adding an input mask.

- Actual Behavior:
  The control click generated xev ButtonPress and ButtonRelease at root:(650,400). After frameless nomacs appeared, the same coordinate resolved to nomacs window 0x02800006 and xev logged no second button event. Screenshots show the Event Tester still visible through the margin.

- Affected Workflow and User Impact:
  The frameless display blocks direct mouse access to another visible window behind its transparent area.

- Reproducibility:
  Consistently reproducible

### BUG-018: ESC closes frameless nomacs despite Close on ESC being disabled

- Environment and Preconditions:
  Pinned nomacs Image Lounge 3.23.4 on Ubuntu 22.04.3 Xorg with Qt 6.2.4. Use the supplied 400x300 PNG and isolated ordinary/frameless profiles, each with AppSettings/closeOnEsc=false in Image Lounge.conf.

- Steps to Reproduce:
  1. Start a normal window with the PNG, activate its X window and press ESC once; check the PID after one second.
  2. Start a separate frameless window with the same PNG and setting, activate its X window and press ESC once; check its PID after one second.

- Expected Behavior:
  The viewer remains open when Close on ESC is false in both modes.

- Basis for Expected Behavior:
  The setting is explicitly false in both retained configuration files. Issue #1299 describes the preference and states that ESC should close only when it is checked. The ordinary window respects the same value in the matched control.

- Actual Behavior:
  The ordinary process remained running after ESC. In frameless mode the active window matched the launched process before ESC, but that process exited within one second; the underlying window became active.

- Affected Workflow and User Impact:
  A user can lose the frameless viewing session by pressing ESC despite opting out of ESC closure.

- Reproducibility:
  Consistently reproducible
