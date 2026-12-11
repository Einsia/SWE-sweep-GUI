# Bug QA Report

## Basic Information

**Software Under Test:** qView

**Software Version:** qView 7, pinned commit 1055d7ddc145fa465c110f9d884740750cef43b1; installed build

**Shared Test Environment:** Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic x86_64, GNOME/Xorg 1920 x 1080, en_US.UTF-8, Qt 5.15.3. Guest system zone Asia/Hong_Kong (+08:00) was directly sampled.

## Bug List

### BUG-001: Folder-boundary navigation lands on a listed but unreadable edge image

**Environment and Preconditions:**

Pinned qView 7 on Ubuntu 22.04.3/Xorg. A read-only FUSE folder consistently lists three distinct PNGs, 01.png, 02.png, and 03.png. The selected edge name remains listed while its open returns ENOENT; 02.png remains readable. Image preloading was disabled for this controlled probe.

**Steps to Reproduce:**

1. With all three files readable, open 03.png and press Right; reset, open 01.png and press Left to verify normal boundary wrapping.
2. Open 03.png, make listed 01.png return ENOENT without changing the directory listing, then press Right once.
3. Reset the viewer and folder; open 01.png, make listed 03.png return ENOENT, then press Left once. Inspect each displayed image and title about 0.3 seconds after the keypress.

**Expected Behavior:**

Next from 03.png and Previous from 01.png each skip the unreadable edge and display surviving 02.png.

**Basis for Expected Behavior:**

The accepted navigation behavior is to continue scanning when wrapping past a missing file; the unchanged three-name listing and ENOENT on open establish that boundary condition.

**Actual Behavior:**

All-readable controls wrapped to 01.png and 03.png, respectively. In the missing-edge cases, the FUSE listing still contained all three names and direct opening of the chosen edge returned ENOENT. Next from 03.png showed a File not found error for 01.png; Previous from 01.png showed the same error for 03.png. Neither displayed 02.png in the recorded frames.

**Affected Workflow and User Impact:**

Sequential browsing at these folder boundaries lands on an unreadable edge entry rather than continuing to the next readable image.

**Reproducibility:**
  Consistently reproducible

### BUG-002: Mouse-wheel zoom shifts the image point placed under the cursor

**Environment and Preconditions:**

Pinned qView 7 on Ubuntu 22.04.3/Xorg; a generated 1200 x 800 JPEG with a red square marker and qView Zoom towards cursor enabled.

**Steps to Reproduce:**

1. Open the marked JPEG and activate its qView window.
2. Place the pointer at screen coordinate (448,348), the measured center of the red marker.
3. Capture the image, apply one wheel-up zoom step without moving the pointer, and capture it again.

**Expected Behavior:**

The selected image point remains under the cursor as the image enlarges.

**Basis for Expected Behavior:**

The enabled Zoom towards cursor option and the normal cursor-anchor behavior requested by the source claim.

**Actual Behavior:**

The red marker center moved from (447,348) to (441,344), six pixels left and four pixels up, while the image enlarged. The pointer remained at (448,348).

**Affected Workflow and User Impact:**

The point selected for close inspection shifts away from the pointer on this zoom step.

**Reproducibility:**
  Consistently reproducible

### BUG-003: Date Modified ascending and descending browse in the opposite order

**Environment and Preconditions:**

Pinned qView 7 on Ubuntu 22.04.3/Xorg; three PNGs a.png, b.png and c.png in one folder, with modification times newest, middle and oldest, each 100 seconds apart.

**Steps to Reproduce:**

1. Choose Name sort, open a.png and press Right once.
2. Choose Date Modified Ascending, reopen a.png and press Right once.
3. Choose Date Modified Descending, reopen a.png and press Right once.

**Expected Behavior:**

Ascending order is c.png, b.png, a.png, so Right from a.png wraps to c.png; descending order is a.png, b.png, c.png, so Right opens b.png.

**Basis for Expected Behavior:**

The Settings labels specify the direction of modification-time ordering; the fixture times establish the chronological sequence.

**Actual Behavior:**

Name sort opened b.png as the navigation control. Date Modified Ascending also opened b.png, while Date Modified Descending opened c.png, reversing both labeled date directions.

**Affected Workflow and User Impact:**

Chronological browsing follows the opposite direction from the selected date-sort label in this Linux workflow.

**Reproducibility:**
  Consistently reproducible

### BUG-004: Permanent Delete still prompts when delete confirmation is disabled

**Environment and Preconditions:**

Pinned qView 7 on Ubuntu 22.04.3/Xorg; two disposable PNGs. In qView native settings, Delete was assigned to Permanent Delete and Ask before deleting files was disabled for the target.

**Steps to Reproduce:**

1. With qView closed, set delete=Ctrl+Backspace, deletepermanent=Del and askdelete=false in its native settings.
2. Open target.png in qView and press Delete.
3. For the control, enable askdelete, open control.png, press Delete and dismiss the prompt.

**Expected Behavior:**

The target PNG is permanently deleted without a confirmation modal when confirmation is disabled.

**Basis for Expected Behavior:**

The native Ask before deleting files setting was false for the target, while Delete was bound to Permanent Delete; the enabled-confirmation control establishes the prompt behavior.

**Actual Behavior:**

The target remained present and qView displayed a Delete dialog: "Are you sure you want to delete target.png permanently? This can't be undone." The enabled-confirmation control also displayed a Delete dialog.

**Affected Workflow and User Impact:**

The extra prompt interrupts the configured one-key permanent-delete workflow for this disposable image.

**Reproducibility:**
  Consistently reproducible

### BUG-005: Animated GIF opened through Open URL becomes a static PNG frame

**Environment and Preconditions:**

Pinned qView 7 on Ubuntu 22.04.3/Xorg. A 754-byte looping GIF has two solid red and blue frames at 250 ms intervals. A loopback HTTP server returns the exact same bytes as the local GIF with Content-Type image/gif.

**Steps to Reproduce:**

1. Open the GIF file locally in qView and observe its red and blue frames for several intervals.
2. In that same qView window press Ctrl+Shift+O, enter http://127.0.0.1:18343/url-test.gif, and submit.
3. Observe the resulting image for at least three seconds and compare it with the local playback.

**Expected Behavior:**

Open URL preserves the GIF animation; the red and blue frames continue to alternate.

**Basis for Expected Behavior:**

Issue #245 specifically reports that a GIF downloaded through Open URL should remain animated. The same bytes animate when opened locally by this pinned qView build.

**Actual Behavior:**

The local control alternated red and blue in timed GUI samples. After Open URL, the window title became qView.mvydbv.png and all twelve URL samples remained red over more than three seconds. The first and last target screenshots show the same still red frame.

**Affected Workflow and User Impact:**

Users opening animated GIFs through Open URL see a still image and lose the animation.

**Reproducibility:**
  Consistently reproducible

### BUG-006: Preloading shows stale content after a same-size image is replaced

**Environment and Preconditions:**

Pinned qView 7 on Ubuntu 22.04.3/Xorg. A folder contains 320×240 BMP files 01.bmp and 02.bmp; 02.bmp is initially solid blue. A solid-green replacement BMP has the same 230,454-byte length. The qView preload setting is enabled.

**Steps to Reproduce:**

1. Open 01.bmp in qView with preloading enabled and wait one second while adjacent 02.bmp remains blue.
2. Atomically replace 02.bmp on disk with the same-length green BMP, then press Right once and inspect the displayed 02.bmp after two seconds.
3. Repeat with no replacement as a blue control. Repeat the green replacement with preloading disabled as a fresh-read control.

**Expected Behavior:**

After replacement, qView displays the current green 02.bmp when navigating to it.

**Basis for Expected Behavior:**

Issue #192 identifies preloading that fails to detect changed images. The same path and size now contain a green image, and the disabled-preload control displays that green content.

**Actual Behavior:**

With preloading enabled, the target window title changed to 02.bmp but the image remained blue. The disk file was green, its SHA-256 changed, and its byte count stayed 230,454. The unchanged-file control was blue; with preloading disabled, the replaced file displayed green.

**Affected Workflow and User Impact:**

Users can browse to an externally edited image and see its old contents while preloading is enabled.

**Reproducibility:**
  Consistently reproducible

### BUG-007: Forced sRGB conversion leaves an XYB ICC JPEG white region green

**Environment and Preconditions:**

Pinned qView 7 at commit 1055d7ddc145fa465c110f9d884740750cef43b1 on Ubuntu 22.04.3/Xorg. Use the exact issue #824 JPEG with embedded XYB_Per ICC profile, its 600x600 ICC-preserving crop, and the same-pixel LittleCMS sRGB PNG reference. qView native colorspaceconversion=2 selects sRGB output.

**Steps to Reproduce:**

1. Confirm the original JPEG and cropped input contain the XYB_Per ICC profile; the driver creates an sRGB PNG reference from that crop using Pillow ImageCms/LittleCMS.
2. With no other qView process, set colorspaceconversion=2, launch the pinned qView binary on xyb-white-crop.jpg and capture the desktop.
3. Launch the same binary on srgb-white-reference.png and capture the same desktop coordinates. Compare the marked white area at (560,350); use the logged Disabled, Automatic and Display P3 modes as separate setting observations.

**Expected Behavior:**

In forced sRGB mode, the tagged white region should display neutral, close to the same-pixel converted sRGB reference.

**Basis for Expected Behavior:**

The sRGB setting explicitly selects QColorSpace::SRgb in this pinned source; source issue #824 reports incorrect XYB color, and the embedded XYB_Per profile converts the same source white region to near-neutral RGB (249,247,247) through LittleCMS. The public issue page has zero comments and no maintainer ruling.

**Actual Behavior:**

The forced-sRGB qView screenshot shows (92,251,105) at desktop pixel (560,350), while the same qView binary shows the converted reference as (249,250,248). The green result matches the raw crop value (92,249,106), despite forced sRGB conversion. Disabled and Automatic matched the green screenshot; Display P3 was different but still green.

**Affected Workflow and User Impact:**

Users inspecting an XYB ICC JPEG can see a strongly green white region even after choosing sRGB conversion, so the displayed colors are unreliable.

**Reproducibility:**
  Consistently reproducible

### BUG-008: Automatic color conversion ignores installed X11 monitor ICC profiles

**Environment and Preconditions:**

Pinned qView 7, commit 1055d7ddc145fa465c110f9d884740750cef43b1, on Ubuntu 22.04.3/Xorg. qView native colorspaceconversion=1 (Auto). Use the exact four-color sRGB PNG fixture and either of two EDID monitor-class ICC files extracted from issue #772’s attached archive. The X11 root _ICC_PROFILE property is initially absent.

**Steps to Reproduce:**

1. Open the PNG in the pinned qView binary without _ICC_PROFILE and record the four patch colors as a baseline.
2. Install issue772-edid.icc as the X11 root _ICC_PROFILE CARDINAL/8 property; read it back byte for byte, launch a fresh qView process on the same PNG, and capture the four desktop patch pixels.
3. Repeat with issue772-edid2.icc. Compare the GUI pixels with LittleCMS conversions from sRGB to each exact profile; restore the original root property after the run.

**Expected Behavior:**

Auto mode uses the installed monitor profile, so output values change with the selected profile and approximate the profile-aware sRGB-to-monitor conversion.

**Basis for Expected Behavior:**

Issue #772 reports incorrect qView color after setting an X11 monitor-class ICC profile. The pinned source maps Auto to detectDisplayColorSpace and contains a Linux X11 getter for _ICC_PROFILE. Both attached profiles have ICC class mntr and are accepted by LittleCMS, which yields different target values for the same patches. The full public discussion contains a maintainer thanks and a Wayland corroboration, with no intentional-behavior ruling.

**Actual Behavior:**

Both X11 property readbacks matched the attached ICC bytes and SHA256, but the pinned qView displayed exactly the raw sRGB patch values for no profile and both profiles. For the blue patch qView stayed at (0,0,255), while LittleCMS calculated (108,0,255) for the first profile and (39,20,255) for the second. The same lack of change held for all four sampled patches.

**Affected Workflow and User Impact:**

Automatic color management can ignore a configured X11 monitor ICC profile, making image colors unreliable on calibrated displays. This run measures output pixels, not perception on physical calibrated hardware.

**Reproducibility:**
  Consistently reproducible

### BUG-009: Cursor anchoring starts before a small image reaches the viewport threshold

**Environment and Preconditions:**

Pinned qView 7 at commit 1055d7ddc145fa465c110f9d884740750cef43b1 on Ubuntu 22.04.3/Xorg. Use a 200x200 PNG containing a red marker. Set qView native pastactualsizeenabled=false, cursorzoom=true and 25% zoom increments; set the window to 800x600 and pointer to screen (535,440).

**Steps to Reproduce:**

1. Launch the exact PNG in a fresh qView process, capture its 200x200 appearance and the marker at approximately (524.5,399.5).
2. With the pointer stationary, send one real wheel-up event and capture the 250x250 result while it still fits comfortably within the 800x600 window.
3. Repeat in a new process with Past Actual Size still disabled but cursorzoom=false, using the same fixture, pointer and wheel step. Compare marker movement.

**Expected Behavior:**

Under the disabled Past Actual Size policy, pointer anchoring waits until zoomed image geometry reaches the window threshold; a 250x250 image in an 800x600 window should not already anchor to the pointer.

**Basis for Expected Behavior:**

Issue #173 explicitly describes this threshold as the expected behavior. The pinned configuration exposes both Past Actual Size and Zoom towards cursor; the public issue page has no comments that redefine the behavior. The no-cursor-zoom run is a matched control for centered zoom.

**Actual Behavior:**

On the first 25% wheel step, the marker center moved from (524.5,399.5) to (522.0,389.5). Its predicted position under immediate cursor anchoring around (535,440) is (521.88,389.38). With cursor zoom disabled, the marker moved to (516.0,399.5), so the target’s ten-pixel upward movement is specific to pointer anchoring. The image was only 250x250 inside an 800x600 window.

**Affected Workflow and User Impact:**

Initial zoom on a small image repositions details toward the mouse before the viewport is filled, making the user lose the intended centered framing under this setting.

**Reproducibility:**
  Consistently reproducible

### BUG-010: Source-attached CMYK JPEG renders with a green cast despite sRGB output selection

**Environment and Preconditions:**

Pinned qView 7 at commit 1055d7ddc145fa465c110f9d884740750cef43b1 on Ubuntu 22.04.3/Xorg. Use the exact issue #657 attachment, a 2031x1496 CMYK JPEG with embedded Japan Color 2001 Coated ICC profile, and its same-pixel LittleCMS sRGB PNG. Set native colorspaceconversion=2 for forced sRGB output.

**Steps to Reproduce:**

1. Verify the original JPEG hash and embedded CMYK ICC profile; generate or use the frozen same-size PNG converted by Pillow ImageCms/LittleCMS to sRGB.
2. With no other qView process, open the original in the pinned binary, position the 900x700 window at (200,130) and capture its displayed colors.
3. Open the sRGB PNG in a fresh process with the same binary, setting and geometry. Compare the displayed image and desktop pixel (450,250). Repeat the source/reference pair with Auto mode as a setting variant.

**Expected Behavior:**

The valid embedded CMYK profile is applied so the JPEG colors closely match the same-pixel converted sRGB reference.

**Basis for Expected Behavior:**

Issue #657 reports green/blue-shifted CMYK color and its full five-comment discussion identifies CMYK handling as the problem; the final reporter comment says qView 7 still displays incorrect colors. The exact attached JPEG carries a valid ICC profile, and LittleCMS provides an independent color conversion control.

**Actual Behavior:**

The original has a strong green cast while the converted reference appears natural in the same qView binary and aligned window. In forced sRGB mode, source pixel (450,250) is (124, 161, 92) and the reference is (140, 152, 113); the full image crop has mean absolute RGB differences (14.1, 11.3, 16.0). The original rendered identically in Auto mode.

**Affected Workflow and User Impact:**

Color inspection of this CMYK JPEG is unreliable even with sRGB output selected.

**Reproducibility:**
  Consistently reproducible

### BUG-011: Inverted online-update CMake option hides updates by default and breaks disabled builds

**Environment and Preconditions:**

qView 7 source at pinned commit 1055d7ddc145fa465c110f9d884740750cef43b1 on Ubuntu 22.04.3 with Qt 5.15.3 and Ninja. The selected default-option binary has SHA256 ebbb56c36989471672ef0f2d8501ac438b32915154858e2ed1daf467482e02e5. For the second variant, use an isolated build of the same unmodified source with QV_DISABLE_ONLINE_VERSION_CHECK=ON; do not replace the selected binary.

**Steps to Reproduce:**

1. Confirm CMakeLists.txt declares QV_DISABLE_ONLINE_VERSION_CHECK as Disable online version check with default OFF. Run the selected default-OFF binary, open any valid PNG, then open Help > About.
2. Observe whether About qView shows Checking for updates, an update result, or only the project website under version 7.0.
3. Configure the same pinned source in a separate Ninja build directory with -DQV_DISABLE_ONLINE_VERSION_CHECK=ON and build it. Inspect the final linker output and verify the installed selected binary hash remains unchanged.

**Expected Behavior:**

With OFF, qView retains update checking and its About update status. With ON, update checking is disabled and qView still builds successfully.

**Basis for Expected Behavior:**

Issue #821 states the reversed OFF/ON results, and both public comments were checked without an intentional-behavior exception. The CMake option help says Disable online version check and defaults OFF. Pinned QVAboutDialog and QVWelcomeDialog only hide their update UI when the disable macro is defined.

**Actual Behavior:**

The selected default-OFF About dialog opened normally but showed only interversehq.com/qview below version 7.0, with no update status. The isolated ON configuration succeeded; compilation reached final linking, which failed with undefined UpdateChecker constructor, methods, staticMetaObject and vtable. The selected binary hash was identical before and after the probe.

**Affected Workflow and User Impact:**

Users of the default build lose the in-app update status, while packagers who explicitly disable the checker cannot build qView.

**Reproducibility:**
  Consistently reproducible

### BUG-012: Complex solar-system SVG map collapses labels and planet graphics in qView

**Environment and Preconditions:**

Pinned qView 7 at commit 1055d7ddc145fa465c110f9d884740750cef43b1 on Ubuntu 22.04.3/Xorg with Qt 5.15.3. Use the frozen 186,724-byte Solar_system_delta_v_map.svg retrieved from the exact Wikimedia URL linked by issue #768, SHA256 3df957947799bf832ccfc634e4416120dbe768d1fcf1a4d35ac6549122f70424. Firefox on the same VM provides a reference renderer for those same local bytes.

**Steps to Reproduce:**

1. Open the frozen SVG in a fresh process of the selected qView binary, size its window to about 700x900, and wait two seconds for rendering to settle.
2. Capture the map's Kuiper belt, gas-giant, asteroid and terrestrial sections, including the labels, planet graphics and transfer bars.
3. Render the same local SVG path in Firefox at 700x930 and compare those sections at the nearly matching portrait aspect ratio.

**Expected Behavior:**

The supported SVG map retains separated object rows, readable names and transfer values, as the identical file does in Firefox.

**Basis for Expected Behavior:**

Issue #768 links this exact Wikimedia SVG URL and contrasts qView with Firefox. Its two public comments were checked; a maintainer confirms reproduction and points to the SVG plugin backend. The same-byte Firefox render is a direct control for the map's valid layout.

**Actual Behavior:**

In the pinned qView GUI, planet circles intrude into unrelated transfer bars and labels/numbers collapse into overlapping bands across the map. The same SVG in Firefox has distinct rows and legible annotations. The current pin did not show the large black rectangles visible in the reporter's older qView screenshot; its observed failure is the severe layout overlap.

**Affected Workflow and User Impact:**

A user cannot reliably read the solar-system map's object relationships and transfer values in qView.

**Reproducibility:**
  Consistently reproducible

### BUG-013: AppStream metadata advertises qView 6.1 for the pinned qView 7.0 source

**Environment and Preconditions:**

Exact qView source at commit 1055d7ddc145fa465c110f9d884740750cef43b1 on Ubuntu 22.04.3. Inspect dist/linux/com.interversehq.qView.appdata.xml from the frozen source archive, with CMakeLists.txt and the selected binary About dialog as version controls. The XML SHA256 is 346298f49a41d822df64490910f5362c29e0e9d6b2b1e3a43d87567e7b6023ec.

**Steps to Reproduce:**

1. Parse the fixed-source AppStream XML release entries and validate the file with appstreamcli validate --no-net.
2. Read project(qView VERSION...) in the same fixed source CMakeLists.txt and open About in the selected fixed binary.
3. Compare the newest AppStream release entry with those two same-pin version controls.

**Expected Behavior:**

The newest release entry in metadata intended for this qView 7.0 source identifies version 7.0.

**Basis for Expected Behavior:**

Issue #815 reports that the Flatpak catalog displayed an old release number and names this AppStream file as the metadata to update. The public issue has zero comments. Both the fixed CMake project and selected About dialog identify the tested build as 7.0.

**Actual Behavior:**

The XML is structurally valid and appstreamcli exits 0, but its newest release entry is 6.1 (dated 2023-08-15), followed by 6.0, 5.0 and 4.0. The same fixed source declares project version 7.0, and the selected binary About dialog shows 7.0.

**Affected Workflow and User Impact:**

Packaging or catalogs that consume this fixed-source metadata can show an obsolete release version for qView 7.0.

**Reproducibility:**
  Consistently reproducible

### BUG-014: SVG inline font size loses to a conflicting presentation attribute and clips its label

**Environment and Preconditions:**

Pinned qView 7, commit 1055d7ddc145fa465c110f9d884740750cef43b1, Qt 5.15.3 on Ubuntu 22.04.3/Xorg. Use exact Done.svg attached to issue #554, SHA256 aa592f6c4936f9957e36388868b8f0a2d060aa870063e66ac1456ea2a14d0c81. Its second text element has a 24.549px presentation font-size attribute and a roughly 13px inline style font-size. Use the frozen one-attribute control and 500x500 qView windows; Firefox renders the same bytes as a reference.

**Steps to Reproduce:**

1. Open the frozen original Done.svg in a fresh selected qView process, size its window to 500x500 and capture the settled image.
2. Render the same original bytes in Firefox at 500x500 and compare the yellow ONE label inside the green box.
3. Open the control SVG in both viewers at the same sizes. The control changes only the second text element presentation font-size attribute from 24.549px to 13px; its inline style and all other source bytes remain unchanged.

**Expected Behavior:**

The inline style font-size has priority over the conflicting presentation attribute, and the full yellow ONE label remains inside the green box in the original file.

**Basis for Expected Behavior:**

SVG/CSS cascade gives an inline style declaration priority over a presentation attribute. Issue #554 provides this exact SVG and reports an incorrect rendering; its three comments were checked. Firefox renders the original and control identically and shows the complete label.

**Actual Behavior:**

In the selected qView GUI, the original yellow text is enlarged and the final E is clipped at the green box right edge. Its measured yellow bbox reaches x=539, that edge. Changing only the lower-priority attribute makes the full word visible in qView and leaves 36 pixels of right margin. The two Firefox screenshots have identical SHA256.

**Affected Workflow and User Impact:**

The original supported SVG loses part of its label in qView, so an icon or graphic can display incorrect text despite valid SVG bytes.

**Reproducibility:**
  Consistently reproducible

### BUG-015: A listed Flatpak image application does not launch from Open With

**Environment and Preconditions:**

qView 7 at commit 1055d7ddc145fa465c110f9d884740750cef43b1, installed build, Ubuntu 22.04.3/Xorg. Install Flatpak Eye of GNOME and link its exported org.gnome.eog.desktop into the user applications directory so qView lists Eye of GNOME. Use the frozen 1920x1080 JPEG fixture (SHA-256 b3ea4a78b007103c2bddc5fd3a9863c1783363b4b6fb57c2dd185f4c5f1743ef).

**Steps to Reproduce:**

1. Open flatpak-openwith-photo.jpg in qView and right-click the image.
2. Expand Open With and select the visible Eye of GNOME Flatpak entry; observe application windows and processes after two seconds.
3. Launch the same exported Flatpak desktop entry with gio launch and the same JPEG. Separately choose native Image Viewer from qView Open With for the same JPEG.

**Expected Behavior:**

The selected Flatpak application opens the current JPEG, as the direct desktop-file launch and native Open With route do.

**Basis for Expected Behavior:**

Issue #661 reports that listed Flatpak image apps do nothing when chosen, while native apps and an alternate viewer work. Its single visible maintainer comment describes qView custom desktop-file scanning as a possible cause, not intended behavior. The fixed source retains the desktop Exec string as one executable path and appends the image path, whereas this installed Flatpak entry has a multi-argument Exec command.

**Actual Behavior:**

The qView submenu displayed Eye of GNOME. Clicking it produced no new image window and no org.gnome.eog process in the two-second target observation. The same exported .desktop entry launched the JPEG through gio, direct flatpak run displayed it, and qView Open With > Image Viewer opened the JPEG in a native window.

**Affected Workflow and User Impact:**

The Open With action cannot pass the current image to this listed Flatpak viewer; the user must leave qView and launch the app separately.

**Reproducibility:**
  Consistently reproducible

### BUG-016: Quick normal exit loses the image from Open Recent

**Environment and Preconditions:**

Pinned qView 7 on Ubuntu 22.04.3/Qt 5.15.3/Xorg with Save Recent Files enabled. Use an isolated, initially empty qView profile and a valid 480 x 320 PNG. The qView window must display the image title before exit.

**Steps to Reproduce:**

1. Open fast.png in a fresh qView process with the isolated profile. Once the image title appears, activate the window and press Ctrl+Q immediately; the recorded gap from title observation to quit command is about 6 ms.
2. Restart qView with that same profile, open the context menu, and click Open Recent. Inspect the submenu and saved profile.
3. Repeat with a separate isolated profile and same-size valid settled-control.png, waiting about 1 second after its title appears before Ctrl+Q; reopen and inspect Open Recent as a control.

**Expected Behavior:**

A valid image opened and then closed normally appears in Open Recent on the next launch, independent of how briefly it was viewed.

**Basis for Expected Behavior:**

The visible Open Recent feature and enabled Save Recent Files option promise a record of recently opened images; Ctrl+Q is normal application exit, not a crash or forced termination.

**Actual Behavior:**

Both image windows reached their filename titles and exited with status 0. The fast profile had no [recents] entry, and after restart its Open Recent submenu contained only Clear Menu. The one-second control saved a Qt recentFiles entry and showed settled-control.png above Clear Menu on restart.

**Affected Workflow and User Impact:**

A user who opens an image for a quick look and closes qView normally cannot reopen that image from Open Recent in the next session.

**Reproducibility:**
  Consistently reproducible

### BUG-017: Open With omits a registered image viewer in an Applications subdirectory

**Environment and Preconditions:**

Pinned qView 7 at commit 1055d7ddc145fa465c110f9d884740750cef43b1, installed build, Ubuntu 22.04.3/Xorg. In isolated XDG_DATA_HOME, register qa/nested-viewer.desktop and top-viewer.desktop for image/jpeg; both use Exec=/usr/bin/eog %f. Open the frozen JPEG SHA-256 b3ea4a78b007103c2bddc5fd3a9863c1783363b4b6fb57c2dd185f4c5f1743ef.

**Steps to Reproduce:**

1. Place the two frozen desktop files at applications/qa/nested-viewer.desktop and applications/top-viewer.desktop under the isolated XDG_DATA_HOME, then run update-desktop-database and confirm GIO lists both for image/jpeg.
2. Launch the nested desktop file directly with gio launch and the same JPEG; verify Image Viewer displays it.
3. Launch the pinned qView with that XDG_DATA_HOME and the JPEG, right-click the image and expand Open With.

**Expected Behavior:**

The Open With submenu offers both registered image/jpeg viewers; a valid nested desktop entry is selectable just like the equivalent top-level entry.

**Basis for Expected Behavior:**

GIO registers both desktop IDs for image/jpeg, direct launch opens the image, and qView lists the same-Exec top-level control. The application discovery should include valid registered apps.

**Actual Behavior:**

The qView submenu screenshot shows Top QA Viewer but no Nested QA Viewer. GIO listed qa-nested-viewer.desktop and top-viewer.desktop; direct nested launch opened the JPEG in Image Viewer. Fixed openwith.cpp scans only direct children of ApplicationsLocation and does not recurse into qa/.

**Affected Workflow and User Impact:**

A valid viewer installed in an Applications subdirectory is unavailable from qView Open With, forcing users to leave qView for that application.

**Reproducibility:**
  Consistently reproducible

### BUG-018: Rotate Right turns a mirrored or flipped image in the opposite visible direction

**Environment and Preconditions:**

Pinned qView 7 at commit 1055d7ddc145fa465c110f9d884740750cef43b1, installed build, Ubuntu 22.04.3/Xorg. Use the frozen 400x300 four-corner PNG; red is upper-left, green upper-right, blue lower-left and yellow lower-right. Use fresh 800x600 windows with Image scaling disabled.

**Steps to Reproduce:**

1. Open the PNG without reflection and press Up (Rotate Right); record the red marker as the direction control.
2. In a fresh process, press F (Mirror) and record the red marker at upper-right; then press Up and record its new quadrant.
3. In another fresh process, press Ctrl+F (Flip) and record the red marker at lower-left; then press Up and record its new quadrant.

**Expected Behavior:**

Rotate Right turns visible content clockwise from the orientation currently shown. After Mirror the upper-right red marker should move toward lower-right; after Flip the lower-left red marker should move toward upper-left.

**Basis for Expected Behavior:**

The UI action is labeled Rotate Right, and unreflected control moves the red marker clockwise from upper-left to upper-right. PR #699 explicitly notes the pre-fix reverse-looking rotation on mirrored/flipped images; that merge is not an ancestor of the pin.

**Actual Behavior:**

The unreflected red marker moved from (289,251) to (765,231), upper-left to upper-right. After Mirror, it moved from (920,251) to (433,231), upper-right to upper-left. After Flip, it moved from (289,650) to (765,671), lower-left to lower-right. The last two moves are counterclockwise on screen, despite the Rotate Right command; all windows remained 800x600.

**Affected Workflow and User Impact:**

Users orienting mirrored or flipped images must press the opposite rotation command to get the requested visible turn.

**Reproducibility:**
  Consistently reproducible

### BUG-019: Desktop multi-file launch silently drops every image after the first

**Environment and Preconditions:**

Pinned qView 7 at commit 1055d7ddc145fa465c110f9d884740750cef43b1, installed build, Ubuntu 22.04.3/Xorg. Use the original installed com.interversehq.qView.desktop, SHA-256 14958cbaadb646bb41a41f1ac057df89ba7a811235597ed2a9acaa6c14f51e5e, whose Exec line is qview %U. Use frozen red first.png and blue second.png in separate directories.

**Steps to Reproduce:**

1. Launch first.png alone through gio launch with the installed qView desktop file and record its window; close it.
2. Launch second.png alone the same way and record its window; close it.
3. Launch first.png and second.png together through the same desktop file; inspect the qView process command line and all qView windows after launch.

**Expected Behavior:**

A desktop entry using %U handles both selected paths, or provides an explicit failure for an unsupported extra argument; the second valid image must not disappear silently.

**Basis for Expected Behavior:**

The fixed installed desktop entry declares the multi-file %U field code. Both PNGs open individually through that exact entry, and GIO delivers both paths in the combined process invocation.

**Actual Behavior:**

Both single-file controls displayed the matching first.png and second.png. The combined invocation created one qView PID with both paths in /proc/<pid>/cmdline but only one window titled first.png. Fixed main.cpp calls positionalArguments().constFirst() and never processes later arguments.

**Affected Workflow and User Impact:**

Opening a multi-selection through the desktop launcher drops all selected images after the first without warning.

**Reproducibility:**
  Consistently reproducible

### BUG-020: Cancelling Rename on a read-only image falsely reports a write-permission error

**Environment and Preconditions:**

Pinned qView 7 installed build on Ubuntu 22.04.3, Qt 5.15.3, GNOME/Xorg. Use a readable PNG with mode 0444 and a matching PNG with mode 0644, owned by the same unprivileged user.

**Steps to Reproduce:**

1. Open the writable PNG, press F2, then press Escape without changing the name; note the control result.
2. Open the read-only PNG in a fresh qView process, press F2, then press Escape without changing the name.
3. Compare the dialog state immediately after Escape.

**Expected Behavior:**

Escape cancels Rename and returns to the image without a write-permission warning on either file.

**Basis for Expected Behavior:**

Cancel makes no rename request. The fixed source handles QInputDialog::finished but checks file writability before inspecting its result code.

**Actual Behavior:**

The writable control returned to the image. The read-only case opened an Error modal stating "Could not rename readonly.png: No write permission or file is read-only." No name was submitted and the file was unchanged.

**Affected Workflow and User Impact:**

Cancelling a harmless dialog on a read-only image creates a false failure and an extra modal to dismiss.

**Reproducibility:**
  Consistently reproducible

### BUG-021: Qt5 Scrolling behavior set to Scroll zooms the image instead

**Environment and Preconditions:**

Pinned qView 7 installed build on Ubuntu 22.04.3, Qt 5.15.3, GNOME/Xorg. Open the generated 1000 x 700 marked PNG in an 800 x 600 qView window and use isolated settings.

**Steps to Reproduce:**

1. Open Settings > Image, choose Scrolling behavior: Scroll, and press OK.
2. With the pointer over the image, send three upward wheel steps and compare the red center marker before and after.
3. Repeat with identical image, window and wheel steps using native options/scrollzoom=2 as a control.

**Expected Behavior:**

The visible Scroll option scrolls the image while the red marker keeps the same displayed dimensions.

**Basis for Expected Behavior:**

The settings UI explicitly labels the option Scroll. The fixed wheel handler treats setting value 2 as scroll and setting value 1 as zoom on Qt5.

**Actual Behavior:**

Selecting Scroll wrote options/scrollzoom=1. The red marker grew from bounding box (610,440)-(690,519) to (610,430)-(767,586). With native value 2, its 81 x 80 dimensions were unchanged and its vertical position moved from y=440-519 to y=620-699.

**Affected Workflow and User Impact:**

A Qt5 user who requests wheel scrolling gets wheel zooming; the actual scrolling mode cannot be saved from this two-item combo.

**Reproducibility:**
  Consistently reproducible
