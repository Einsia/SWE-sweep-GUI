# Bug QA Report

## Basic Information

- Software Under Test: KOReader
- Software Version: Fixed source build at commit 82ac90db7685d6be54949a975f5850e8cdd64962; the application did not display a release-version string.
- Shared Test Environment: Ubuntu 22.04.3 LTS x86_64, Linux 5.15.0-100-generic, Xorg at 1920 x 1080, en_US.UTF-8; the guest and desktop session timezone was Asia/Hong_Kong. The pinned KOReader build used its bundled SDL3; the system SDL2 package does not identify its runtime renderer; LuaJIT bundled with the pinned build, libcurl4 7.81.0-1ubuntu1.30.

## Bug List

- Unicode fixture notation: The `\u` escapes below denote literal Unicode characters. Generate the exact selection text with `python3 -c 'print("\u9069\u5f53\u306b\u3002", end="")'`; the supplied dictionary fixtures use the corresponding shorter and longer entries.

### BUG-001: Renaming books also rewrites an unrelated bookshelf path and aborts Collections update

**Environment and Preconditions:**

Use two existing folders, books and bookshelf, containing child.epub and sibling.epub respectively. Both books must be present in KOReader History and Favorites Collections. This check invoked the real file-browser component from a late user patch; it did not use manual screen taps.

**Steps to Reproduce:**

1. Open the pinned KOReader emulator with those two paths in History and Favorites.
2. Invoke FileManager:renameFile on the books folder with the new basename archive; inspect the resulting files, History paths and Collections update.
3. As a control, repeat with an unrelated other/sibling.epub instead of bookshelf/sibling.epub.

**Expected Behavior:**

Only entries inside books/ should change to archive/; bookshelf/sibling.epub should remain at its existing path in History and Collections.

**Basis for Expected Behavior:**

A folder rename changes paths beneath that folder, not a sibling whose name merely begins with the same characters. The normal control confirms that this KOReader rename route updates the child entry and leaves a non-prefix sibling unchanged.

**Actual Behavior:**

The child moved to archive/child.epub, but History rewrote bookshelf/sibling.epub to nonexistent archivehelf/sibling.epub. Collections update raised 'frontend/readcollection.lua:247: attempt to index local item (a nil value)'. The sibling EPUB remained at bookshelf/sibling.epub. With other/sibling.epub, the same rename completed and both History and Collections retained the sibling path.

**Affected Workflow and User Impact:**

History now points to a nonexistent path for a still-existing unrelated book, and the exercised Collections update aborts during the rename.

**Reproducibility:**
  Consistently reproducible

### BUG-002: An OPDS feed entry without an acquisition link aborts sync-list construction

**Environment and Preconditions:**

Use a local Atom OPDS feed with two entries. The first offers /book.epub; the second has no acquisition link. A matching control feed offers acquisition links for both entries. This check invoked the running OPDS GUI component directly.

**Steps to Reproduce:**

1. Serve the control feed at /normal and the incomplete feed at /missing on localhost:18427.
2. Call OPDSBrowser:getSyncDownloadList with sync_max_dl=10 and sync_force=true for /normal, then for /missing; inspect the returned list or exception and HTTP request log.

**Expected Behavior:**

The sync-list operation should handle or skip the incomplete entry while keeping the catalog operation available.

**Basis for Expected Behavior:**

A malformed or incomplete catalog entry should not terminate a reading application's synchronization path. The matching control demonstrates that this OPDS parser and sync-list component accept the feed when both acquisition links are present.

**Actual Behavior:**

The control feed returned two sync-list entries. The feed whose second entry lacked an acquisition link raised 'plugins/opds.koplugin/opdsbrowser.lua:1660: attempt to index a nil value'. The server logged HEAD and GET requests for both feeds. The failure occurred during list construction, before any full sync download.

**Affected Workflow and User Impact:**

The exercised catalog sync path cannot build a download list from this feed; later synchronization steps were not reached.

**Reproducibility:**
  Consistently reproducible

### BUG-003: FTP listing omits real folders whose names contain a dot

**Environment and Preconditions:**

Run the pinned KOReader build on Ubuntu 22.04.3/Xorg. Serve an actual FTP root with directories plainfolder and series.v1 and a valid readme.epub. This test invoked the installed FTP GUI component directly through a late user patch; it did not use manual Cloud Storage taps.

**Steps to Reproduce:**

1. Start the included pyftpdlib fixture on 127.0.0.1:18428 with both directories and readme.epub present; verify their types in ftp-fixture-list.txt.
2. From the pinned KOReader process, call FtpApi:listFolder('ftp://user:pass@127.0.0.1:18428/', '/') using driver-ftp-real.lua.
3. Inspect the returned list, using plainfolder and readme.epub in the same request as controls.

**Expected Behavior:**

Both directories are listed as folders that can be entered; readme.epub is listed as a file.

**Basis for Expected Behavior:**

The saved guest fixture/type receipt confirms that series.v1 and plainfolder were directories, and the server log confirms an authenticated connection. The ordinary folder and EPUB controls show that the socket and listing route worked; no raw NLST response was retained.

**Actual Behavior:**

The component returned two items: plainfolder/ (folder) and readme.epub (file). It omitted the actual series.v1 directory. The server log shows a successful authenticated connection; the guest filesystem manifest confirms series.v1 existed at the time.

**Affected Workflow and User Impact:**

Users of this FTP listing route cannot navigate into a remote folder with a dotted name, including versioned series folders.

**Reproducibility:**
  Consistently reproducible

### BUG-004: Screen-reader-only chapter prefix is visibly rendered in an EPUB heading

**Environment and Preconditions:**

Pinned KOReader desktop on Ubuntu 22.04.3/Xorg. Use the included minimal reader-openable EPUB pair. Their XHTML heading and paragraph are identical; the target stylesheet defines .sr-only with absolute positioning, one-pixel size, overflow hidden and clip:rect(0,0,0,0), while the control changes that rule to display:none.

**Steps to Reproduce:**

1. Generate both EPUBs with make_sr_only.py and open sr-only-target.epub using the pinned KOReader executable.
2. Dismiss the opening/end dialog and inspect the first page. Capture the screenshot.
3. Open sr-only-control.epub in the same build and inspect the same heading as a control.

**Expected Behavior:**

The target’s screen-reader-only “Chapter 11,” prefix remains visually hidden; readers see Late-September Shootings and the paragraph.

**Basis for Expected Behavior:**

The EPUB explicitly supplies CSS that clips the sr-only span to a one-pixel hidden box. The otherwise identical display:none control shows the intended visible heading in this same application.

**Actual Behavior:**

KOReader displays “Chapter 11,” before Late-September Shootings in the target, with the heading wrapping over two lines. The control displays only Late-September Shootings and the same paragraph.

**Affected Workflow and User Impact:**

Accessibility-only labels become visible text and change the page layout for books using this screen-reader-only CSS pattern.

**Reproducibility:**
  Consistently reproducible

### BUG-005: BMP color cover option appears unchecked after an application restart

**Environment and Preconditions:**

Pinned KOReader on Ubuntu 22.04.3/Xorg, Linux emulator, with the Cover image plugin available. Start with a fresh isolated settings directory where cover image format is auto. The check drives the real plugin menu callbacks in two application launches; it does not tap the menu manually.

**Steps to Reproduce:**

1. Launch the pinned application with driver-cover-format.lua and invoke the CoverImage BMP file format (color) menu callback; flush the real settings.
2. Terminate and relaunch with the same KO_HOME; query the same menu entry checked_func and persisted settings.
3. Invoke BMP file format (grayscale) as a control and query its checked_func.

**Expected Behavior:**

BMP file format (color) stays selected after restart when its saved format is bmp and grayscale is off.

**Basis for Expected Behavior:**

The option was selected by KOReader’s own callback, and the real persisted cover_image_format is bmp. A settings menu should mark its active choice; the grayscale choice demonstrates that this menu can mark a persisted BMP variant.

**Actual Behavior:**

Immediately after the color callback, color_checked=true. On the second application launch, persisted_format=bmp and persisted_grayscale=nil, but the loaded grayscale flag is false and color_checked=false. The grayscale control becomes checked when selected.

**Affected Workflow and User Impact:**

The cover image format menu fails to show the active color BMP choice after restarting, so readers cannot reliably tell which choice is in effect.

**Reproducibility:**
  Consistently reproducible

### BUG-006: The sleep-message separator becomes N/A in the file manager

**Environment and Preconditions:**

Pinned KOReader on Ubuntu 22.04.3/Xorg with the sleep message A%rB. The actual file-manager and open-document UI contexts are used. A late user patch invokes the application's own message expansion interface and shows its screensaver display.

**Steps to Reproduce:**

1. Open the pinned application in its file manager, configure the sleep message as A%rB, and show the screensaver message. Record the message and the current UI's bookinfo:expandString('A%rB') result.
2. Open plain-two-page.cbz in the same build and run the same expansion as a reader-context control.

**Expected Behavior:**

The %r token inserts a separator between A and B in both contexts.

**Basis for Expected Behavior:**

The application's message editor identifies %r as a separator token, and the same installed expansion interface returns A | B when a document is open. A context switch should not replace a separator with N/A.

**Actual Behavior:**

In the file manager, the expansion returned AN/AB and the message display visibly showed AN/AB. With the document open, the same input returned A | B. These are one target and one matched control, not independent repeats.

**Affected Workflow and User Impact:**

The sleep message shown from the file manager contains N/A in place of the configured separator, making the formatted status text wrong in that context.

**Reproducibility:**
  Consistently reproducible

### BUG-007: SVG paint-order leaves outlined EPUB lettering unreadable

**Environment and Preconditions:**

Pinned KOReader desktop on Ubuntu 22.04.3/Xorg with svg-paint-order-15228.epub. Its first page embeds black SVG text on gray in two variants: the target has a 30px white stroke and paint-order='stroke fill'; the on-page control has a 2px white stroke without paint-order. The EPUB and generator are supplied.

**Steps to Reproduce:**

1. Open svg-paint-order-15228.epub with the pinned KOReader desktop build and dismiss the startup hint.
2. On the first page, compare the upper thick-outline target with the lower thin-outline control, both spelling TEST.

**Expected Behavior:**

The target's black glyph fill remains visible above its thick white outline, so TEST is readable.

**Basis for Expected Behavior:**

SVG paint-order='stroke fill' orders the stroke behind the fill. The declaration in the target is precisely the requested SVG paint sequence; the same page's thin-outline control confirms that the font, SVG image, black fill and rendering path work.

**Actual Behavior:**

The upper target rendered as a nearly solid white blob, obscuring the black glyph interiors. The lower control rendered a readable black TEST with a thin white outline in the same KOReader window.

**Affected Workflow and User Impact:**

Outlined text in an EPUB SVG loses its readable fill in the exercised desktop reading workflow.

**Reproducibility:**
  Consistently reproducible

### BUG-008: Returning to TOC selects the wrong branch for a duplicated chapter link

**Environment and Preconditions:**

Pinned KOReader desktop on Ubuntu 22.04.3/Xorg with the issue's original TOCBug.epub. Its NCX lists Beautiful Sunday under both Group: Song Title and Group: Other groupings - selected songs > 0ShortList, pointing to the same content file. The original EPUB is supplied.

**Steps to Reproduce:**

1. Open TOCBug.epub in the pinned desktop build and press T to open Table of contents.
2. Expand Groups > Group: Other groupings - selected songs > 0ShortList; select its Beautiful Sunday - Daniel Boone (D) entry.
3. After the song opens, press T again and inspect which Beautiful Sunday entry is selected.
4. As a control, select the unique 0CurrentIdeas entry and press T again.

**Expected Behavior:**

The TOC returns to the selected 0ShortList position, or otherwise identifies that entry so browsing can continue there.

**Basis for Expected Behavior:**

The user's immediately selected navigation entry was in 0ShortList. Reopening the TOC should preserve that browsing context when multiple entries point to the same content. The unique 0CurrentIdeas control demonstrates correct selection restoration for a single target.

**Actual Behavior:**

The song opened, but reopening the TOC highlighted Beautiful Sunday under Group: Song Title, not the selected 0ShortList entry. The latter remained visible lower in the expanded TOC. Reopening after the unique 0CurrentIdeas control highlighted 0CurrentIdeas correctly.

**Affected Workflow and User Impact:**

Readers navigating a grouped TOC lose the active list position whenever the chosen chapter also has an earlier TOC link, interrupting adjacent-entry browsing.

**Reproducibility:**
  Consistently reproducible

### BUG-009: EPUB root font-size is ignored while equivalent paragraph sizing works

**Environment and Preconditions:**

Pinned KOReader Linux desktop build with the issue's original test.epub. Its first XHTML chapter has html style='font-size:1.136rem' and p style='font-size:0.88rem'; its fourth chapter has the same paragraph style without a root font size. The supplied control EPUB changes only the first chapter to an equivalent p font-size:1rem without root sizing.

**Steps to Reproduce:**

1. Open the original test.epub, dismiss the initial color notice, and inspect the first chapter's Lorem paragraph.
2. Press Right three times to reach the fourth chapter, which omits the html font-size, and inspect the same paragraph.
3. Open issue-15339-control.epub in a fresh KOReader data directory and inspect its first chapter, whose paragraph uses the equivalent 1rem font size directly.

**Expected Behavior:**

The first original chapter's paragraph should appear approximately 13.6% larger than the fourth chapter: 0.88rem relative to a 1.136rem root is approximately 1rem at the default root size.

**Basis for Expected Behavior:**

CSS rem lengths resolve against the computed font size of the document root. The original EPUB varies only that root font size between these chapters; the equivalent direct paragraph-size control demonstrates the build can render the larger scale.

**Actual Behavior:**

The Lorem paragraph in the first and fourth original chapters had identical glyph pixels and line wrapping in the 580x200 captured text region. The corrected control EPUB's first paragraph was visibly larger and wrapped onto different lines. The original root font-size therefore had no visible effect in this fixed Linux build.

**Affected Workflow and User Impact:**

EPUB chapters that set font size on the html element lose the intended publisher text scale, which can make reading text smaller than specified.

**Reproducibility:**
  Consistently reproducible

### BUG-010: Full-text search misses a phrase split by inline EPUB markup

**Environment and Preconditions:**

Pinned KOReader Linux desktop reader with two supplied one-page EPUBs. Both visibly contain 'Alpha bravo charlie'; only the target wraps bravo in an em element. This check invokes the actual reader document search backend from a late user patch, rather than manually operating the search dialog.

**Steps to Reproduce:**

1. Open search-markup-target.epub in the pinned reader with driver-search-markup.lua and search for 'Alpha bravo charlie' using the document's case-insensitive non-regex full-text search method.
2. Search the same document for 'bravo' and 'sentence' as single-word controls.
3. Open search-markup-control.epub, whose visible sentence is identical but has no em tag, and repeat the same three queries.

**Expected Behavior:**

The visible phrase returns one match in both documents; inline emphasis does not change the searchable words or their order.

**Basis for Expected Behavior:**

An em element changes inline presentation while preserving the text content. The plain EPUB control contains the identical visible phrase and the same fixed search backend finds it.

**Actual Behavior:**

The marked-up target returned no result for 'Alpha bravo charlie'; the plain EPUB returned one. Both documents returned one hit for 'bravo' and one for 'sentence', so the observed fault is limited to the cross-element phrase in this check.

**Affected Workflow and User Impact:**

Readers can miss text while searching for a phrase that crosses italic or other inline markup in an EPUB.

**Reproducibility:**
  Consistently reproducible

### BUG-011: Dictionary download reports success while flattening a valid ZIP into one unusable file

**Environment and Preconditions:**

Pinned KOReader Linux reader with an isolated data directory. The supplied reader-dict-en-en.zip is the 2026-11-19 snapshot of the reader.dict English URL configured in this build, SHA-256 6d96b7911e18b03390525541950bd724a9b8166a807a8f1d1ca205400d0e6101. It contains four top-level files: reader.dict-en.dict.dz, .idx, .ifo and .syn. A local HTTP server serves these same bytes. This check calls the real dictionary download component from a late user patch.

**Steps to Reproduce:**

1. Open a book in the pinned build with a fresh KOReader data directory and the supplied driver-dictdownload.lua patch.
2. Call ReaderDictionary:downloadDictionary for reader.dict English using the local server URL and an accepted download confirmation; inspect the returned status and data/dict/reader.dict English path.
3. Unpack a second copy of the same ZIP with Device:unpackArchive(..., false) into a separate directory as the control.

**Expected Behavior:**

A successful download installs the package's four dictionary files beneath a reader.dict English directory, including its .ifo metadata file.

**Basis for Expected Behavior:**

KOReader reports 'Dictionary downloaded' only after download and extraction. The ZIP contains four dictionary members; the identical package extracts all four into a directory when root stripping is disabled. An .ifo is required for the dictionary to be recognized.

**Actual Behavior:**

The local server logged a 200 GET and downloadDictionary returned true, but data/dict/reader.dict English was a 10,132,899-byte regular file rather than a directory. Its hash matches the archive's .syn member. The no-strip control created a directory containing .dict.dz, .idx, .ifo and .syn.

**Affected Workflow and User Impact:**

The user is told the dictionary downloaded successfully, yet this package produces no loadable dictionary. The supplied ZIP fixes the external input version.

**Reproducibility:**
  Consistently reproducible

### BUG-012: Editor start/end arrows are disabled when the caret is mid-page

**Environment and Preconditions:**

Pinned KOReader Linux GUI with a fullscreen editable text dialog and navigation bar. The text is 'First line\nMiddle line\nLast line', which fits on one page; place the caret at character 15 in the middle line. The actual editor component was opened by a late user patch rather than through the file-editor menu.

**Steps to Reproduce:**

1. Open the supplied driver-editor-nav.lua in an isolated KOReader data directory and launch the pinned reader. It opens the actual InputDialog after startup.
2. Place the caret at character 15, then inspect the top-left and bottom-right diagonal navigation arrows and record their enabled state for the one-page viewport.
3. As controls, call the same editor widget's scrollToBottom and scrollToTop methods and record the caret positions.

**Expected Behavior:**

The start/end arrows remain available to move the caret to the text boundaries even when the entire text is visible.

**Basis for Expected Behavior:**

These arrows are the editor's Home/End navigation controls. On the same text, their underlying scroll methods move the caret to positions 1 and 33; a visible page boundary does not mean the caret has reached either endpoint.

**Actual Behavior:**

At character 15 of 32, both arrows were disabled and the caret remained at 15. The same widget's bottom and top methods moved it to positions 33 and 1. The screenshot shows both greyed-out arrows and the caret in 'Middle line'.

**Affected Workflow and User Impact:**

A user on the first or last visible page cannot use these arrows to move the caret to the document start or end while it sits in the middle of that page.

**Reproducibility:**
  Consistently reproducible

### BUG-013: Book Map viewing time is charged to the current page

**Environment and Preconditions:**

Pinned KOReader Linux GUI, valid EPUB, and enabled built-in reading statistics with a five-second minimum. The supplied late user patch opens the actual BookMapWidget after reader startup; this is a GUI component check.

**Steps to Reproduce:**

1. Launch the supplied driver-bookmap-time.lua with the pinned reader and a valid EPUB in an isolated data directory.
2. Record the current page's statistic timestamp, open the Book Map for seven seconds, close it, and record that page's duration after the statistics page-update method runs.
3. For a control on the next page, call the same statistics plugin's ReadingPaused method, wait seven seconds, resume, and record the duration after page update.

**Expected Behavior:**

Time spent viewing the Book Map is excluded from reading time for the page underneath it.

**Basis for Expected Behavior:**

The report's page-reading-time metric is intended to measure time reading a page. The installed statistics plugin already exposes a ReadingPaused/ReadingResumed path that excludes the same interval in the control.

**Actual Behavior:**

The page timestamp was four seconds old when the map opened. After seven seconds in Book Map, the page was credited with 11 seconds. The matched seven-second explicit-pause control was credited with zero seconds.

**Affected Workflow and User Impact:**

Book Map browsing inflates page-reading time and can make the map's per-page time bar misleading.

**Reproducibility:**
  Consistently reproducible

### BUG-014: Language menu opens before the page containing the selected language

**Environment and Preconditions:**

Pinned KOReader Linux GUI with Polish selected in isolated application settings. The installed Language sub-menu has five pages of ten items each. A late user patch opens the actual TouchMenu component.

**Steps to Reproduce:**

1. Use driver-language-page.lua to set the selected language to Polish in the isolated data directory and open the installed Language sub-menu in TouchMenu.
2. Find the checked item, record its index and the page displayed when the sub-menu opens.
3. As a control, use the menu's own page navigation method to open the page containing the checked item.

**Expected Behavior:**

The Language sub-menu opens on page 2, where the selected Polski item is visible.

**Basis for Expected Behavior:**

The selected language is the current setting and appears at index 20, which falls on page 2 with ten items per page. The installed font menu uses the same menu system's current-item page navigation, establishing this as a supported menu behavior.

**Actual Behavior:**

The menu opened on page 1 of 5, although Polski was checked at index 20. Manual navigation to page 2 worked.

**Affected Workflow and User Impact:**

Users whose selected language is later in the list must page through the menu to find it again.

**Reproducibility:**
  Consistently reproducible

### BUG-015: Closed EPUB details elements display their hidden content

**Environment and Preconditions:**

Pinned KOReader Linux desktop reader and supplied valid EPUB3 fixtures. The target contains a details element without an open attribute; the control is byte-equivalent apart from open="open".

**Steps to Reproduce:**

1. Generate details-closed.epub and details-open.epub with make_details_epubs.py; both chapter XHTML files must parse as XML.
2. Open details-closed.epub in the pinned desktop reader and inspect the text after the Section A summary.
3. Open details-open.epub as a control and compare whether the nested secret sentence is visible.

**Expected Behavior:**

The closed target shows Section A but does not show the nested secret sentence; the explicitly open control shows both.

**Basis for Expected Behavior:**

HTML details semantics make the nested contents hidden by default when the open attribute is absent. The open control changes only that attribute.

**Actual Behavior:**

The sentence 'Secret sentence inside the details element.' is visible in both screenshots, including the closed target. Both books show page 1/1.

**Affected Workflow and User Impact:**

Optional or spoiler text inside collapsed EPUB details sections appears immediately in the reading flow.

**Reproducibility:**
  Consistently reproducible

### BUG-016: Rapid random sleep-screen image selections repeat the same file

**Environment and Preconditions:**

Pinned KOReader Linux desktop build with ten valid, visually distinct PNG files named image-01.png through image-10.png in one folder. The test invokes the installed random-file selector from a late GUI patch; it does not cycle a physical Kindle sleep screen.

**Steps to Reproduce:**

1. Place the ten visually distinct PNG files from random-distinct-fixtures.tar.gz in a folder and disable alphabetical cycling for sleep-screen images.
2. Use driver-random-distinct.lua in the pinned GUI to call filemanagerutil.getRandomFile five times inside one os.time() second; record each selected path.
3. For comparison, seed Lua's random generator once with that second and draw five indices from ten.

**Expected Behavior:**

The random selector advances its state between selections, so calls within one second do not inevitably repeat the identical file.

**Basis for Expected Behavior:**

The random sleep-screen branch delegates to getRandomFile. A choice should not be reset to the same seed at each invocation; the one-seed control demonstrates distinct successive draws from the same generator.

**Actual Behavior:**

The five target calls all selected image-04.png within one second. The one-seed control drew 10, 6, 3, 9, 9. The installed getRandomFile reseeds with os.time() before every draw. With visually distinct PNGs, the same pinned build chose image-01.png five times within one second; its one-seed control drew four unique indices.

**Affected Workflow and User Impact:**

Several quick sleep-screen selections made in one second display the same wallpaper even when visually different files are available.

**Reproducibility:**
  Consistently reproducible

### BUG-017: Wikipedia EPUB exporter preserves an unclosed TOC meta that hides later sections

**Environment and Preconditions:**

Pinned KOReader Linux desktop build. A controlled MediaWiki parse response contains an introduction, a non-self-closing <meta property="mw:PageProp/toc">, a Naming heading and later body text. Its matched control differs only by self-closing that tag. Both responses are passed to the real installed exporter; the EPUB outputs are opened in separate pinned reader processes.

**Steps to Reproduce:**

1. Run driver-wikipedia-export.lua in the pinned GUI process to invoke Wikipedia:createEpub with each controlled parse response; retain both generated EPUB files and the export log.
2. Open wiki-export-target.epub and wiki-export-control.epub in separate pinned reader processes using driver-wikipedia-export-read.lua. Record page counts and search for Naming.
3. Inspect each generated OEBPS/content.html and confirm that the target retains the unclosed meta while the control retains the later heading and paragraph.

**Expected Behavior:**

The generated EPUB should retain the Naming heading and later article text from the parse response so the reader can reach them.

**Basis for Expected Behavior:**

The supplied article HTML contains those sections, and EPUB XHTML requires its meta element to be closed. The same installed exporter and reader show the sections when that one tag is self-closed.

**Actual Behavior:**

The pinned exporter generated both EPUBs. Its target output retained <meta property="mw:PageProp/toc">; the pinned reader displayed one page and found no Naming match. The self-closing control displayed three pages and found Naming once.

**Affected Workflow and User Impact:**

Saving a Wikipedia article with this parse-response tag form can silently hide its following sections when the exported EPUB is read in KOReader.

**Reproducibility:**
  Consistently reproducible

### BUG-018: Open Page Browser does not resize with the desktop window

**Environment and Preconditions:**

Pinned KOReader Linux SDL desktop build, 600 x 800 reader window and a valid EPUB. The supplied late user patch opens the actual PageBrowserWidget after reader startup; wmctrl resizes its X11 window.

**Steps to Reproduce:**

1. Launch KOReader with TOCBug.epub and driver-page-browser-resize.lua in an isolated KO_HOME; wait for the Page Browser to open at 600 x 800.
2. Resize that KOReader window to 900 x 700 while Page Browser remains open; compare Device.screen dimensions, browser dimensions and grid width.
3. Close and reopen the same Page Browser in the resized process, then compare its dimensions and grid width again.

**Expected Behavior:**

The open Page Browser adapts to the new 900 x 700 window, including its page grid.

**Basis for Expected Behavior:**

The SDL screen reaches 900 x 700 after resize. Reopening the same installed Page Browser immediately creates a 900 x 700 widget and a 900-pixel-wide grid, confirming this is a supported layout at that size.

**Actual Behavior:**

After resize, the screen was 900 x 700 but the already-open browser stayed 600 x 800 with a 600-pixel grid. Closing and reopening it produced a 900 x 700 browser with a 900-pixel grid.

**Affected Workflow and User Impact:**

Users resizing the desktop window while browsing pages must close and reopen Page Browser to make its layout fit the new window.

**Reproducibility:**
  Consistently reproducible

### BUG-019: OPDS Basic credentials are lost after a same-origin trailing-slash redirect

**Environment and Preconditions:**

Pinned KOReader Linux desktop build. The installed OPDS browser has alice/secret configured. A local OPDS server serves the identical Basic-authenticated feed at /direct and /opds/ and redirects /opds to /opds/ with HTTP 301 on the same origin. The supplied late user patch invokes fetchFeed after startup.

**Steps to Reproduce:**

1. Start opds-redirect-server.py on the test VM and launch KOReader with driver-opds-redirect.lua as a late user patch in an isolated KO_HOME.
2. Call the installed OPDS browser's fetchFeed for /direct with the configured credentials and record the returned feed and server request.
3. Call the same method for /opds, follow its redirect to /opds/, and compare the returned feed and server request headers.

**Expected Behavior:**

The authenticated OPDS feed is accessible through its same-origin trailing-slash redirect, as it is through the direct URL.

**Basis for Expected Behavior:**

Both target and control resolve to the same server and feed; the credentials match on the direct request and the redirect's initial request. Issue #14008 records an affected user resolving the same pre-pin failure by removing the redirect.

**Actual Behavior:**

The direct fetch returned the feed. The redirected fetch returned nil: Authorization matched on GET /opds but was absent on the follow-up GET /opds/, which received HTTP 401.

**Affected Workflow and User Impact:**

An authenticated OPDS catalog behind a common /opds to /opds/ redirect cannot be opened with the configured account until the URL or server routing is changed.

**Reproducibility:**
  Consistently reproducible

### BUG-020: A valid CMYK JPEG illustration is blank inside an EPUB

**Environment and Preconditions:**

Pinned KOReader Linux SDL desktop build. Use issue-14789-cmyk-rgb.epub, a one-page valid EPUB with two 450 x 150 JPEGs generated from the same red IMAGE TEST raster: RGB control and CMYK target.

**Steps to Reproduce:**

1. Open issue-14789-cmyk-rgb.epub in the pinned KOReader reader.
2. Dismiss any first-run color notice and inspect page 1/1: compare the RGB control under its label with the CMYK target immediately below.
3. Decode both embedded JPEGs independently; confirm that each is valid, 450 x 150, and contains the same red content.

**Expected Behavior:**

Both valid inline JPEGs display their IMAGE TEST content in the EPUB page.

**Basis for Expected Behavior:**

The CMYK JPEG independently decodes to red pixels and the same-image RGB encoding renders in the same XHTML page. The source issue reports blank 32-bit JPEG illustrations.

**Actual Behavior:**

The RGB control appears as a red IMAGE TEST image; the CMYK target area below its label is entirely blank in the pinned reader screenshot.

**Affected Workflow and User Impact:**

Readers can miss valid CMYK JPEG illustrations in EPUBs without an error indication.

**Reproducibility:**
  Consistently reproducible

### BUG-021: EPUB translator is included in the Book author footer field

**Environment and Preconditions:**

Pinned KOReader Linux desktop build. Use the supplied target/control EPUBs: both have John Boyd as dc:creator opf:role=aut; the target also lists Jane Fillion as dc:creator opf:role=trl. The body is identical. A late user patch calls the installed ReaderFooter Book author generator.

**Steps to Reproduce:**

1. Open issue-14482-control.epub in the pinned reader and record its Book author generator output.
2. Open issue-14482-target.epub in a separate pinned reader process with isolated settings and record the same output.
3. Inspect the OPF difference and compare which creator roles appear in each output.

**Expected Behavior:**

Book author names the author John Boyd, while the translator role remains separate.

**Basis for Expected Behavior:**

The EPUB OPF explicitly marks John Boyd aut and Jane Fillion trl. The control and source issue both distinguish these roles; the reader footer labels its output Book author.

**Actual Behavior:**

The target's Book author generator contains John Boyd and Jane Fillion; the control contains John Boyd alone.

**Affected Workflow and User Impact:**

The reading footer misattributes translators as authors and consumes space with an unwanted name.

**Reproducibility:**
  Consistently reproducible

### BUG-022: Manual annotation export keeps a deleted bookmark in the export file

**Environment and Preconditions:**

Pinned KOReader Linux desktop build, valid TOCBug.epub, empty annotation state and a dedicated export folder. The supplied late user patch invokes the actual bookmark toggle and manual export method inside the reader.

**Steps to Reproduce:**

1. Open TOCBug.epub in the pinned reader with the supplied driver and confirm there are no annotations.
2. Add a page bookmark, choose the same manual Export annotations action via ReaderAnnotation:onExportAnnotations(), and inspect the exported file.
3. Remove the bookmark, invoke manual Export annotations again, and compare the in-memory count and export file contents.

**Expected Behavior:**

The second manual export reflects zero annotations or removes the stale one-annotation export.

**Basis for Expected Behavior:**

The manual export is the only file used to transfer annotation state. The source discussion explicitly confirms that an empty export is needed to propagate all deletions.

**Actual Behavior:**

After adding the bookmark, the export contained one annotation. After deleting it, the in-memory count was zero, but the export still contained one and its bytes were unchanged.

**Affected Workflow and User Impact:**

A downstream import can restore annotations the user deleted because the exported state stays stale.

**Reproducibility:**
  Consistently reproducible

### BUG-023: Alt status bar reverses the digits in an Arabic book title

**Environment and Preconditions:**

Pinned KOReader Linux desktop build. Use issue-13104-arabic-title.epub, whose dc:title and body heading are 01. وثيقة اختبار. The supplied late user patch enables CRe Alt status bar and its Title item.

**Steps to Reproduce:**

1. Open the EPUB in the pinned reader with driver-arabic-alt-header.lua.
2. Dismiss the first-run color notice and inspect the top Alt status bar title and the title in the same page body.
3. Compare both with the EPUB dc:title and saved driver result.

**Expected Behavior:**

The Latin digits in the Arabic title display as 01 in the Alt status bar.

**Basis for Expected Behavior:**

The EPUB metadata and same-page heading both encode 01, and the body renders 01. The pre-pin source discussion identifies the Alt status bar as the separate BiDi rendering path.

**Actual Behavior:**

The top Alt status bar displays 10 while the body heading displays 01.

**Affected Workflow and User Impact:**

An Arabic title with a Latin numeral can be misidentified by the alternative top status bar.

**Reproducibility:**
  Consistently reproducible

### BUG-024: OPDS force sync downloads a book but leaves the open file list stale

**Environment and Preconditions:**

Pinned KOReader Linux desktop build, FileManager open in an empty dedicated folder, and a real local OPDS server with one valid EPUB acquisition. The supplied late user patch invokes the installed force-sync method.

**Steps to Reproduce:**

1. Open the dedicated sync folder in FileManager and confirm the book is absent.
2. Force sync the local OPDS catalog through OPDSBrowser:checkSyncDownload(2); confirm the catalog and EPUB were fetched and the book now exists on disk.
3. Inspect the still-open FileManager list, then refresh the same folder with changeToPath and inspect it again.

**Expected Behavior:**

The downloaded book appears in the currently open folder after force sync completes.

**Basis for Expected Behavior:**

The EPUB is present on disk and the same FileManager chooser displays it immediately after a manual refresh. The source reporter and maintainer identify the missing list refresh as a shortcoming.

**Actual Behavior:**

Sync succeeded and the EPUB was written, but FileManager did not list it until changeToPath refreshed the folder.

**Affected Workflow and User Impact:**

Users can conclude that force sync failed to restore a deleted book while its file is already on the device.

**Reproducibility:**
  Consistently reproducible

### BUG-025: Text selected inside a note popup has no visible selection indicator

**Environment and Preconditions:**

Pinned KOReader Linux desktop GUI. The supplied late user patch opens the same installed TextViewer widget and key settings used by ReaderHighlight's note popup, with text One Two Three Four Five Six. A separate one-page EPUB displays the same words as a reader selection control. This component check did not create and tap an actual annotation.

**Steps to Reproduce:**

1. Launch the pinned app with driver-note-selection.lua and wait for the Note TextViewer to open.
2. Press and drag the pointer over One Two Three Four; inspect note-selection-mid2.png while the pointer is still down, then release and inspect the clipboard.
3. Open note-selection-control.epub in a separate pinned reader and drag over the same words; inspect note-control-mid.png while the pointer is down.

**Expected Behavior:**

The selected substring in the note popup receives a visible selection shade during the drag, as it does on the normal reading page.

**Basis for Expected Behavior:**

The control page visibly marks the same selection gesture. The note widget copies the selected substring, so its boundary matters to a user choosing what to copy; the source discussion confirms this is substring selection, not whole-note copying.

**Actual Behavior:**

During the TextViewer drag, the note text remained visually unchanged; the mid-drag screenshot is pixel-identical to the ready screenshot. After release, the clipboard held One Two Three Four, proving a substring was selected. The reader control shaded One Two Three Four grey during the drag.

**Affected Workflow and User Impact:**

A reader copying only part of a note cannot see where the current selection starts or ends before releasing the pointer.

**Reproducibility:**
  Consistently reproducible

### BUG-026: FileManager selection mode cannot select folders for batch actions

**Environment and Preconditions:**

Pinned KOReader Linux desktop build, isolated settings, and a folder containing empty FolderOne and FolderTwo plus a valid BookOne.epub (copy of supplied TOCBug.epub). The test used the actual FileManager GUI with mouse input and no user patch.

**Steps to Reproduce:**

1. Open the prepared select-mode-case test folder, long-click FolderOne, and choose Select from its context menu.
2. Observe FolderOne, then tap FolderTwo and return to the parent folder. With only the folder chosen, open the top-right check menu.
3. As a control, select the EPUB file in the same mode and open the same check menu.

**Expected Behavior:**

Select marks FolderOne, further folder taps select folders, and the batch menu can act on the chosen folders.

**Basis for Expected Behavior:**

The context menu offers Select for a folder, which communicates that it can join the current batch. The same mode visibly marks the EPUB control and enables its batch actions. The issue reporter's pre-pin comment specifically identifies folder selection and batch operations as the remaining problem.

**Actual Behavior:**

FolderOne remained unmarked after Select. Tapping FolderTwo entered it instead of selecting it. With no file selected, the top-right menu said No files selected and disabled Move, Copy and Delete. Selecting BookOne.epub visibly greyed its row and changed the same menu to 1 file selected with those actions enabled.

**Affected Workflow and User Impact:**

A user cannot select several folders for one move, copy or delete operation in FileManager selection mode and must process them individually.

**Reproducibility:**
  Consistently reproducible

### BUG-027: Vocabulary Builder saves the selected book word as a different lookup's context

**Environment and Preconditions:**

Pinned KOReader Linux SDL desktop build with the included Community Garden EPUB, an isolated KO_HOME, and Vocabulary Builder's Save context setting enabled. This component check invokes the installed onWordLookedUp method; it did not manually open a dictionary definition.

**Steps to Reproduce:**

1. Open the EPUB in the pinned reader. Search its actual document text for Garden and set the reader's selected_text to the returned Garden positions; confirm the selected context begins with Community.
2. Call Vocabulary Builder onWordLookedUp for Garden as a normal control, then for the different lookup word Herbs while Garden remains selected. Inspect both actual SQLite entries via the plugin DB API.
3. Clear the selection, call the same method for Basil, and inspect that control entry.

**Expected Behavior:**

A vocabulary entry for Herbs must not record Garden as its highlighted word or attach Garden's book sentence as Herbs' own context.

**Basis for Expected Behavior:**

The plugin setting is Save context for the looked-up word. The actual Garden control has its own context, while the no-selection control has none; attaching Garden to a distinct Herbs lookup misidentifies the saved word's location.

**Actual Behavior:**

The Garden control saved Community as preceding context with no alternate highlight. The Herbs target saved highlight=Garden, prev_context=Community and the following Garden sentence. The Basil control after clearing selection saved no highlight or context. All calls succeeded in the pinned process.

**Affected Workflow and User Impact:**

A user adding a second lookup word while an earlier book selection remains active can see that word paired with the wrong highlighted word and sentence in Vocabulary Builder.

**Reproducibility:**
  Consistently reproducible

### BUG-028: File Manager last-read sorting follows file access time after reading history diverges

**Environment and Preconditions:**

Pinned KOReader Linux SDL desktop build with two copies of the supplied valid EPUB, A.epub and B.epub, in a dedicated folder. The installed ReadHistory and BookList components were called inside a running reader; the File Manager menu was not manually tapped.

**Steps to Reproduce:**

1. Use ReadHistory:addItem to record A at epoch 1795000000, then B at 1795003600. Confirm History lists B first and the File Manager last read date comparator puts B first.
2. Change A's filesystem access time to 1795007200 without opening A; keep B's access time at 1795000000.
3. Call BookList.collates.access.init_sort_func and mandatory_func for both real file attributes. Compare the result with unchanged History.

**Expected Behavior:**

The last read date order and displayed date should follow KOReader's recorded reading sessions, leaving B later than A when no further read occurs.

**Basis for Expected Behavior:**

The sort is labeled last read date. ReadHistory recorded B as the most recent reading session, while touching A's access time alone is not a reading action; before the change, the same comparator agrees with History.

**Actual Behavior:**

After the access-time change, History still lists B first at 1795003600, but the File Manager comparator returns A before B and displays A as 2026-11-18 13:06 versus B as 11:06. Before the change, A was not first.

**Affected Workflow and User Impact:**

File Manager can reorder books and show a last-read date that reflects unrelated filesystem access instead of actual reading history.

**Reproducibility:**
  Consistently reproducible

### BUG-029: Disabled Japanese dictionary still lengthens tapped word selection

**Environment and Preconditions:**

Pinned KOReader Linux SDL process with the installed Japanese Support and ReaderDictionary components. The supplied valid StarDict fixtures define \u9069\u5f53 in shortjp and \u9069\u5f53に in longjp. The driver uses deterministic character-position callbacks for \u9069\u5f53に。; manual tapping was not performed.

**Steps to Reproduce:**

1. Generate and install both included StarDict fixtures, then run driver-japanese-disabled-dict.lua in a pinned reader process with both dictionaries enabled. Record the selected range.
2. Disable longjp through KOReader's dicts_disabled setting and refresh its enabled-name list. Confirm ordinary exact lookup finds \u9069\u5f53 through shortjp but no \u9069\u5f53に entry.
3. Call the same installed Japanese:onWordSelection on \u9069\u5f53に。; then compare with a short-only dictionary directory as an uninstalled control.

**Expected Behavior:**

With longjp disabled, selection for dictionary lookup should stop at \u9069\u5f53, the longest word available in the enabled dictionary.

**Basis for Expected Behavior:**

KOReader's enabled-name list excludes longjp and ordinary lookup returns no long-word result after disabling it, while the enabled shortjp result is available. Physically removing longjp makes the same Japanese selection stop at \u9069\u5f53. A disabled dictionary must not make a word unavailable to normal lookup appear selectable as the longest match.

**Actual Behavior:**

Both enabled selected positions 0..3. After disabling longjp, the normal enabled-name list contained only shortjp and ordinary lookup returned zero long-word results and one short-word result, yet Japanese selection still returned 0..3. Removing longjp changed the selected range to 0..2.

**Affected Workflow and User Impact:**

A reader can select and search a longer word known only to a disabled dictionary and receive no definition instead of the shorter valid entry from an enabled dictionary.

**Reproducibility:**
  Consistently reproducible

### BUG-030: Fuzzy dictionary lookup omits the lowercase definition that exact lookup returns

- Environment and Preconditions:
  Pinned KOReader 82ac90db7685d6be54949a975f5850e8cdd64962 on Ubuntu/SDL. The installed ReaderDictionary uses both the minimal Grave/grave StarDict fixture and the original issue reader-dict EN-EN archive in isolated profiles. The three minimal StarDict inputs are installed at /opt/swe-gui/fixtures/koreader/case-dict/case.{ifo,idx,dict}; the unchanged full archive is /opt/swe-gui/fixtures/koreader/reader-dict-en-en.zip. Use a disposable absolute profile directory and the fixed launcher. The recipe invokes the existing ReaderDictionary method through KOReader's supported late user-patch hook; it does not replace application methods.

- Steps to Reproduce:

  1. Create a disposable absolute directory, for example /tmp/off027-dictionary-check, with subdirectories profile/patches and reader-dict. The minimal case-dict inputs are ready to read; unpack the supplied reader-dict-en-en.zip into reader-dict for the full-dictionary control (the ZIP has four files directly at its root).
  2. ```text
     Write the following invocation driver as /tmp/off027-dictionary-check/profile/patches/2-dictionary-check.lua. This is the retained component-call method with only input/output paths made environment parameters:
     local RD = require('apps/reader/modules/readerdictionary')
     local out = assert(io.open(assert(os.getenv('QA_DICT_RESULT')), 'w'))
     local obj = setmetatable({data_dir = assert(os.getenv('QA_DICT_DIR')), ui = {}}, {__index = RD})
     for _, fuzzy in ipairs({true, false}) do
       local ok, result = pcall(function() return obj:startSdcv('Grave', nil, fuzzy) end)
       out:write('fuzzy=', tostring(fuzzy), ' ok=', tostring(ok), '\n')
       if ok then
         out:write('result_count=', tostring(#result), '\n')
         for i, item in ipairs(result) do out:write(i, ' word=', tostring(item.word), ' definition=', tostring(item.definition), '\n') end
       else out:write('error=', tostring(result), '\n') end
       out:flush()
     end
     out:close()

     ```
  3. Launch the real fixed reader with KO_HOME=/tmp/off027-dictionary-check/profile QA_DICT_DIR=/opt/swe-gui/fixtures/koreader/case-dict QA_DICT_RESULT=/tmp/off027-dictionary-check/minimal-result.txt /opt/swe-gui/bin/koreader /opt/swe-gui/fixtures/koreader/markdown-br-target.md . Read minimal-result.txt after startup, and close the reader normally.
  4. For the full control use a separate fresh profile with the same 2-dictionary-check.lua. Set QA_DICT_DIR to /tmp/off027-dictionary-check/reader-dict and QA_DICT_RESULT to a distinct full-result.txt, then launch the same fixed reader and compare fuzzy=true versus fuzzy=false entries within that run.
  5. Inspect returned words and definitions for both modes and dictionaries. The recorded finding comes from installed ReaderDictionary:startSdcv; no manual dictionary-popup traversal or new package-path execution is claimed.

- Expected Behavior:
  Enabling fuzzy lookup retains the exact lowercase word sense available for a sentence-initial capitalized word.

- Basis for Expected Behavior:
  Both case-distinct entries exist and exact lookup returns them. Approximate matching should not remove an exact useful sense; the complete original dictionary confirms the effect is not an artifact of a two-entry fixture.

- Actual Behavior:
  Both dictionaries returned only Grave with fuzzy enabled and Grave plus grave with fuzzy disabled. In the minimal fixture the omitted grave entry means serious or solemn, whereas Grave means a burial place.

- Affected Workflow and User Impact:
  Looking up a capitalized word with fuzzy enabled hides an available lowercase sense.

- Reproducibility:
  Consistently reproducible

### BUG-031: Markdown br tags join text even though br-slash and inline HTML render normally

- Environment and Preconditions:
  Pinned KOReader 82ac90db7685d6be54949a975f5850e8cdd64962, real Linux desktop reader. The fixtures include Markdown with literal <br>, Markdown hard breaks and <br/>, inline <em>, and a separate HTML <br> control. All four exact inputs are installed under /opt/swe-gui/fixtures/koreader/: markdown-br-target.md, markdown-br-control.md, markdown-inline-html-control.md and html-br-control.html.

- Steps to Reproduce:

  1. ```text
     Open /opt/swe-gui/fixtures/koreader/markdown-br-target.md with /opt/swe-gui/bin/koreader and inspect the rendered paragraph and heading. The target is:
     # Hello
     Hello,<br>there!

     # Good<br>Bye
     Good bye!

     ```
  2. Open /opt/swe-gui/fixtures/koreader/markdown-br-control.md in the same fixed reader. Its two spaces before the paragraph newline are intentional Markdown hard-break syntax. Compare the line separation.
  3. ```text
     Open /opt/swe-gui/fixtures/koreader/markdown-inline-html-control.md and compare the italic em fragment and the self-closing br form. Its exact content is:
     # Inline HTML control
     Hello,<em>there!</em>

     Good<br/>Bye

     ```
  4. Open /opt/swe-gui/fixtures/koreader/html-br-control.html and compare its ordinary HTML br with the Markdown target. Use a fresh disposable profile or close each input normally before the next; the retained result is limited to these actual documents and reader route.

- Expected Behavior:
  A standard inline HTML <br> creates a line break rather than joining the words on either side.

- Basis for Expected Behavior:
  The same Markdown route already renders <br/> and inline <em>; the plain HTML route handles <br>. The void-element spelling should not lose its line-break meaning in the supported inline HTML path.

- Actual Behavior:
  The Markdown <br> target joined Hello,there! and GoodBye. The same-route hard break and <br/> worked, inline <em> rendered, and standalone HTML <br> worked.

- Affected Workflow and User Impact:
  Markdown notes lose intended line separation and combine words or heading parts.

- Reproducibility:
  Consistently reproducible
