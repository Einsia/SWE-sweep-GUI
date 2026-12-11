# Bug QA Report

## Basic Information

- Software Under Test: NAPS2 - Not Another PDF Scanner
- Software Version: NAPS2 8.5.1+8acc63c4f349fa9d3a14e5a360bd27c736ceabdf (CLI --help on the pinned runtime)
- Shared Test Environment: Exact pinned NAPS2 executable on Ubuntu 22.04 x86_64. BUG-001 to BUG-009 used the Ubuntu 22.04.3 GNOME/Xorg guest at 1920x1080, Linux 5.15.0-100-generic, command locale en_US.UTF-8; its system timezone Asia/Hong_Kong (+08:00) was sampled, but the desktop session timezone remains unknown. BUG-010 and BUG-011 used Ubuntu 22.04.5/Xvfb with the same executable hash and a finite virtual SANE backend. GTK 3.24.33 and SANE 1.1.1 were used on both paths.

## Bug List

### BUG-001: Changing JPEG quality leaves the Compress preview unchanged

- Environment and Preconditions:
  An 800x600 detailed patterned image was imported and selected in the NAPS2 desktop. The Compress dialog had Use JPEG compression enabled.

- Steps to Reproduce:
  1. Open Compress for the selected image and set JPEG quality to 5.
  2. Observe and capture the dialog preview, then set JPEG quality to 95 and capture the preview again.
  3. Compare the same 480x360 preview region in the two screenshots pixel by pixel.

- Expected Behavior:
  The Compress preview changes visibly with JPEG quality so it can indicate the selected appearance before applying the setting.

- Basis for Expected Behavior:
  The accepted NAPS2 release note says the Compress preview shows the effects of JPEG quality; the tested field explicitly selects JPEG quality.

- Actual Behavior:
  The quality field displayed 5 and 95, but the 480x360 preview regions were pixel identical (Pillow ImageChops difference bounding box: None). The field accepted both values and the detailed source image remained visible. This observation did not measure saved JPEG quality.

- Affected Workflow and User Impact:
  The preview gave no visible feedback for the large quality change, so the user could not judge its appearance from this dialog before applying it.

- Reproducibility:
  Consistently reproducible

### BUG-002: Saving a JPEG with no typed extension fails in the GTK chooser

- Environment and Preconditions:
  A 1500x500 PNG was imported and selected in NAPS2 on Ubuntu/Xorg. The Save Images GTK chooser was available.

- Steps to Reproduce:
  1. Click Save Images and select JPEG File (*.jpg, *.jpeg) in the chooser filter.
  2. Enter /home/qa/output/verification/extensionless as the filename and click Save.
  3. Inspect the error and destination, then save the same selected page as extension-control.jpg.

- Expected Behavior:
  The selected JPEG format supplies a .jpg or .jpeg extension and saves the image when the typed name has no extension.

- Basis for Expected Behavior:
  The accepted GTK save-dialog change states that file extensions are added automatically; the chosen filter names JPEG extensions.

- Actual Behavior:
  No extensionless or .jpg output was written. NAPS2 showed 'An error occurred when trying to save the file' with System.ArgumentException: 'Could not infer file format from extension: /home/qa/output/verification/extensionless'. With .jpg typed explicitly, the same page saved as a valid 1500x500 JPEG of 24,208 bytes; NAPS2 remained running.

- Affected Workflow and User Impact:
  A user selecting JPEG and omitting the extension cannot complete Save Images through this chooser; the attempt ends in an error.

- Reproducibility:
  Consistently reproducible

### BUG-003: Single-page PDF save notification links to a file that was not created

- Environment and Preconditions:
  The pinned NAPS2 desktop contained two imported PNG pages, combine-small.png (320x320) and combine-large.png (2400x2400). PDF Settings had Single page files enabled and Skip save prompt disabled.

- Steps to Reproduce:
  1. Open Save PDF > PDF Settings, enable Single page files, and set the default path to /home/qa/output/verification/off046-singlepage.pdf.
  2. Click Save PDF with both imported pages present, confirm the suggested off046-singlepage.pdf name in the GTK chooser, and click Save.
  3. Read the PDF saved notification and compare its link target with the files created in the destination directory.

- Expected Behavior:
  The PDF saved notification should link to a PDF actually produced by this save, such as the first numbered page file.

- Basis for Expected Behavior:
  The notification explicitly says PDF saved and presents a clickable filename; a success link should identify an existing output. The following upstream fix for SinglePageFiles changes notification targeting to the first file saved.

- Actual Behavior:
  NAPS2 created off046-singlepage.1.pdf and off046-singlepage.2.pdf, each a readable one-page PDF (240x240 and 1800x1800 points respectively). The success notification linked to off046-singlepage.pdf, which did not exist in the output directory. The two numbered files show the export itself succeeded; only the notification target was wrong.

- Affected Workflow and User Impact:
  A user who follows the success notification cannot open the saved PDF through that link and must find the numbered files manually.

- Reproducibility:
  Consistently reproducible

### BUG-004: CLI reports successful PDF save and exits zero after requested OCR fails

- Environment and Preconditions:
  Use the pinned NAPS2 8.5.1 Linux CLI with sample-page.png (1500x500 pixels, showing “Sample project” and “Planning, review, and delivery.”). The French OCR language is requested with --ocrlang fra. The output directory is writable.

- Steps to Reproduce:
  1. Run naps2 cli -i sample-page.png -n 0 -o cli-fra.pdf -f -v --ocrlang fra and record stdout/stderr and the process exit status.
  2. Inspect cli-fra.pdf with pdfinfo, pdffonts, and pdftotext; repeat the same command to cli-fra-repeat.pdf.
  3. As an import/export control, run the same command to cli-noocr.pdf with --disableocr instead of --ocrlang fra.

- Expected Behavior:
  When requested OCR fails, the CLI should make the incomplete OCR outcome unambiguous and return a failure status; a success message and zero exit status should not describe the requested searchable-PDF task as complete.

- Basis for Expected Behavior:
  The CLI help says --ocrlang implies --enableocr. The CLI itself printed “An error occurred running OCR.” The documented --verbose success line and a zero process status imply a completed requested operation to callers; the following upstream issue #949 explicitly identifies misleading success after OCR failure.

- Actual Behavior:
  The target command printed “An error occurred running OCR.” followed by “Successfully saved PDF file to cli-fra.pdf” and exited 0. The one-page PDF contained no fonts; pdftotext emitted only a form-feed byte. The --disableocr control imported the image and wrote a valid one-page PDF with exit 0.

- Affected Workflow and User Impact:
  A script checking the exit status and success line accepts a PDF lacking the requested searchable text layer. The saved image PDF exists, but the OCR portion of the requested conversion was not completed.

- Reproducibility:
  Consistently reproducible

### BUG-005: CLI TIFF export reports a third image after exporting two images

- Environment and Preconditions:
  Use the pinned NAPS2 8.5.1 Linux CLI. The inputs are combine-small.png (320x320) and combine-large.png (2400x2400), both valid PNGs, in a writable output directory.

- Steps to Reproduce:
  1. Run naps2 cli -i "combine-small.png;combine-large.png" -n 0 -o multi.tiff -f -v and retain the verbose output.
  2. Open multi.tiff with a TIFF reader and count its frames; repeat the same conversion to multi-repeat.tiff.
  3. Compare with a one-image JPEG export from the same CLI, whose verbose progress reaches 1 of 1.

- Expected Behavior:
  The verbose export progress should stop at image 2 of 2 for two input images and two TIFF frames.

- Basis for Expected Behavior:
  The CLI --verbose option promises progress information. A progress numerator for exported images cannot exceed the total number of images, and the produced TIFF contains exactly two frames.

- Actual Behavior:
  Both separate two-image TIFF conversions printed “Exporting image 1 of 2...”, “Exporting image 2 of 2...”, then “Exporting image 3 of 2...” before the finished line. Each saved TIFF parsed as exactly two frames, 320x320 and 2400x2400. The one-image JPEG control printed only “Exporting image 1 of 1...”. TIFF data was saved; the failure is the impossible progress count.

- Affected Workflow and User Impact:
  A user monitoring the verbose TIFF export receives a progress count that overstates completed images and cannot use that count to track the actual two-frame output accurately.

- Reproducibility:
  Consistently reproducible

### BUG-006: CLI --split overwrites the first TIFF page when the output name lacks a number placeholder

- Environment and Preconditions:
  Use the pinned NAPS2 8.5.1 Linux CLI in a writable, initially empty output directory. The two valid input PNGs are combine-small.png (320x320) and combine-large.png (2400x2400). The output name split-probe.tiff has no numeric placeholder.

- Steps to Reproduce:
  1. Run naps2 cli -i "combine-small.png;combine-large.png" -n 0 -o split-probe.tiff -f -v --split and inspect all files produced.
  2. Repeat the same command to split-probe-repeat.tiff; count TIFF frames and compare pixel dimensions and file hashes.
  3. Run the same split without -f to split-no-force.tiff, then with -o "split-numbered$(n).tiff". Also split the two inputs to a PDF name without a placeholder.

- Expected Behavior:
  The documented --split option should save each input page as a separate TIFF file, with a distinct name for each output even when the user does not type $(n).

- Basis for Expected Behavior:
  The pinned CLI help says --split splits pages into individual PDF/TIFF files. Two input pages require two distinct output files. The same CLI automatically numbers the two PDF outputs, and explicit $(n) numbering produces two separate TIFF outputs.

- Actual Behavior:
  Each of two separate --split -f TIFF invocations exited 0 but left only one unnumbered, one-frame TIFF: the 2400x2400 second page. Its SHA-256 matched the explicit-numbering second output; the first 320x320 page was absent. Without -f, the first page remained and the log said 'File already exists' for the second, yet the command still exited 0. With $(n), two one-frame TIFFs were created; the PDF control also produced two numbered files.

- Affected Workflow and User Impact:
  A user splitting an imported multi-page document to TIFF with a plain output name silently loses all but the last page when --force is used. Without --force, later pages are omitted despite a zero exit status.

- Reproducibility:
  Consistently reproducible

### BUG-007: Black-and-white edit removes searchable text from the edited imported PDF page

- Environment and Preconditions:
  In the pinned NAPS2 desktop on Ubuntu/Xorg, import the four-page OCR PDF test.pdf attached to issue #501 (SHA-256 80d06ab42bfbf31f4f3ffa73d8427d605710af72b7af60686db634705179e6d6). Its first page has extractable text. PDF output uses a single four-page file; page 1 is selected for the edit.

- Steps to Reproduce:
  1. Import test.pdf, save the unedited four-page document as issue501-baseline.pdf, and check each page's text with pdftotext -f 1 -l 1 and the corresponding page numbers.
  2. Select page 1, apply Image > Black and White, then click Save PDF and save all four pages as issue501-bw.pdf.
  3. Compare the edited output's page count and per-page extractable text with the unedited output and source PDF.

- Expected Behavior:
  The black-and-white image adjustment should leave the existing searchable text layer on the edited imported page available in the saved PDF.

- Basis for Expected Behavior:
  The source PDF already contains OCR text, and the same NAPS2 desktop preserves that text in an unedited save. Issue #501 specifically reports that image adjustments can remove the imported text layer; editing page appearance should not silently discard unrelated searchable content.

- Actual Behavior:
  The unedited save retained extractable text on all four pages, matching source per-page byte counts of 1408, 2211, 2145, and 476. The black-and-white save was still a readable four-page PDF, but pdftotext for page 1 emitted only one form-feed byte; pages 2-4 retained their original 2211, 2145, and 476 bytes. The edited first-page thumbnail changed visibly. The failure is isolated to the processed page's text layer, not its image or the other pages.

- Affected Workflow and User Impact:
  Cleaning up the image of an already OCRed document makes the edited page unsearchable and prevents selecting or copying its existing text from the resulting PDF.

- Reproducibility:
  Consistently reproducible

### BUG-008: CLI scan returns zero after a long TMPDIR prevents worker startup

- Environment and Preconditions:
  Use the pinned NAPS2 8.5.1 Linux CLI on Ubuntu 22.04 with the SANE test backend enabled through SANE_CONFIG_DIR=/home/qa/work/sane-config (dll.conf contains test). The virtual device test:0 is detected by both scanimage -L and naps2 cli --listdevices. Create writable short and 163-character TMPDIR paths; output directory is writable.

- Steps to Reproduce:
  1. Run SANE_CONFIG_DIR=/home/qa/work/sane-config TMPDIR=/home/qa/work/tmp/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa /opt/swe-gui/app/naps2 cli --noprofile --driver sane --device test:0 --dpi 50 -n 1 -o sane-long-tmp-repeat.pdf -f -v; capture combined output, exit status, and whether the PDF exists.
  2. Repeat the same scan with the same long TMPDIR and a different output name, sane-long-tmp-third.pdf.
  3. Run the same command with TMPDIR=/home/qa/work/tmp/short and output sane-short-tmp-control.pdf; inspect its page count.

- Expected Behavior:
  The valid virtual scan should complete under either writable temporary directory; if worker startup fails, the CLI must return a nonzero status so scripts do not treat the missing output as success.

- Basis for Expected Behavior:
  Both temporary directories are writable and the same SANE device works with the short path. The pinned CLI help describes -n as the number of scans and -o as the output file; a zero exit status after a worker-start failure cannot represent a completed scan. Issue #891 records the long Unix pipe path failure, its sole maintainer comment says the fix is in 8.6.0, and descendant commit 2bb97096 moves overlong pipe names to /tmp.

- Actual Behavior:
  With the 163-character TMPDIR, both real CLI invocations printed an invalid-length Unix domain socket path for CoreFxPipe_NAPS2.Worker, returned exit status 0, and created no PDF. With the 23-character TMPDIR and otherwise identical options, the virtual scan reported one scanned page, saved a readable one-page PDF, and exited 0.

- Affected Workflow and User Impact:
  An automated scan can report process success while producing no document. A caller that relies on exit status alone may silently miss an entire scan.

- Reproducibility:
  Consistently reproducible

### BUG-009: CLI claims a TIFF scan was saved after the disk filled and the TIFF became unreadable

- Environment and Preconditions:
  Use the pinned NAPS2 8.5.1 Linux CLI and SANE test:0 virtual scanner at 300 DPI. Mount a writable test 1 MiB tmpfs at /home/qa/work/fullfs and place a 550 KiB padding file there, leaving about 472 KiB free. A same-command control output folder has sufficient free space. The full tmpfs was unmounted after both failure artifacts were copied.

- Steps to Reproduce:
  1. With the 1 MiB tmpfs padded to about 472 KiB free, run SANE_CONFIG_DIR=/home/qa/work/sane-config /opt/swe-gui/app/naps2 cli --noprofile --driver sane --device test:0 --dpi 300 -n 1 -o /home/qa/work/fullfs/full.tiff --tiffcomp none -f -v; record combined output, exit status, filesystem usage, and copy the result off the full filesystem.
  2. Remove the partial TIFF but retain the 550 KiB padding file; repeat the scan to repeat.tiff and copy that result for a second parse check.
  3. Run the same scan/options to /home/qa/output/verification/sane-fullfs-control.tiff on a filesystem with available space. Open all outputs with a TIFF reader.

- Expected Behavior:
  A failed TIFF write should be reported as a failed save with a nonzero exit status; the CLI should not announce a completed image save when its output is unreadable.

- Basis for Expected Behavior:
  The underlying TIFF writer printed a write error when the 1 MiB filesystem reached 100% usage. The same device/options wrote a parseable one-frame TIFF on a filesystem with space. A saved-image success line and zero exit status must correspond to a usable output for CLI automation.

- Actual Behavior:
  With the filesystem full, the CLI printed “TIFFAppendToStrip: Write error at scanline 2362.”, then “Finished saving images to ...”, and exited 0. The resulting 483,328-byte TIFF failed to open in Pillow (UnidentifiedImageError). The matched control printed no write error, exited 0, and produced a readable 699,338-byte, 2362x2362, one-frame TIFF. The full tmpfs showed 0 free bytes.

- Affected Workflow and User Impact:
  A user or script can accept the reported successful scan while the saved TIFF is corrupt and the scanned page is lost.

- Reproducibility:
  Consistently reproducible

### BUG-010: Feeder simplex acquisition includes both sides when the SANE duplex option defaults to both

- Environment and Preconditions:
  Run the exact pinned NAPS2 executable on Ubuntu 22.04.5 with GTK 3.24.33, test SANE 1.1.1 and Xvfb. Select the finite virtual SANE device advertising Flatbed and Automatic Document Feeder plus a duplex STRING option with front, back and both values, default both. Its 100x100 front and back pages have visibly different grayscale fills. This is a protocol fixture, not Kodak hardware.

- Steps to Reproduce:
  1. In NAPS2, create a profile for the virtual duplex device and set Paper source to Feeder, not Duplex.
  2. Click Scan once and inspect the acquired page thumbnails.
  3. As controls, run scanimage with explicit feeder --duplex=front, --duplex=back and --duplex=both on the same fixture; compare the number and appearance of pages.

- Expected Behavior:
  A Feeder simplex scan acquires only the front side; the backend's front setting yields one page. Duplex mode, not Feeder simplex, may acquire both sides.

- Basis for Expected Behavior:
  The NAPS2 Paper source menu presents Feeder and Duplex as different choices. The SANE backend exposes front and both as distinct duplex-option values, and the explicit front utility control returns only one page.

- Actual Behavior:
  One NAPS2 GUI Feeder scan acquired two distinct thumbnails, a light front and dark back. The explicit scanimage front control produced one page; back produced its distinct second-side page; both produced the same two pages in order and terminated at NO_DOCS. The pinned CLI --source feeder and --source duplex also each saved a readable two-page PDF on this fixture. The observed GUI Feeder route therefore left the backend in its both-side state.

- Affected Workflow and User Impact:
  A user selecting Feeder for a one-sided document receives an extra reverse-side page in the captured document on this virtual SANE path.

- Reproducibility:
  Consistently reproducible

### BUG-011: GUI omits Feeder when a SANE device names its feed source Simplex

- Environment and Preconditions:
  Run the exact pinned NAPS2 executable on Ubuntu 22.04.5 with GTK 3.24.33, test SANE 1.1.1 and Xvfb. A finite virtual SANE device advertises source values Flatbed and Simplex. A second virtual control device advertises Flatbed and Automatic Document Feeder. This is a source-name protocol test, not Canon hardware.

- Steps to Reproduce:
  1. In NAPS2, create a scan profile for the Flatbed/Simplex virtual SANE device and open Paper source.
  2. Observe the available choices, then run scanimage with explicit --source=Simplex on that device.
  3. In the same pinned GUI, select the Flatbed/Automatic Document Feeder control device and inspect its Paper source choices.

- Expected Behavior:
  The GUI offers a Feeder choice mapped to the usable Simplex feed source, alongside Glass for Flatbed.

- Basis for Expected Behavior:
  NAPS2 offers a Feeder paper-source mode for SANE devices. The backend explicitly advertises Simplex as a source, and scanimage --source=Simplex successfully acquires a page. The ADF-name control confirms the GUI can present Feeder for a feed source.

- Actual Behavior:
  For Flatbed/Simplex, the pinned GUI Paper source list showed only Glass, so the feed source could not be chosen there. Explicit scanimage --source=Simplex saved a valid 100x100 image, and the pinned NAPS2 CLI acquired from the same device with --source feeder. The ADF-name GUI control displayed both Glass and Feeder.

- Affected Workflow and User Impact:
  A GUI user of a SANE backend that labels its feed source Simplex cannot select the available feeder through the scan profile, although the source works through the utility and CLI.

- Reproducibility:
  Consistently reproducible
