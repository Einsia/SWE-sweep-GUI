# Bug QA Report

## Basic Information

- Software Under Test: RawTherapee
- Software Version: Source build pinned to commit 5f486d3678b34c74ba0c63571c17babe20935019; GUI title RawTherapee 5f486d3.
- Shared Test Environment: Ubuntu 22.04.3 LTS x86_64, Xorg 1920×1080, en_US.UTF-8; test VM. RawTherapee was launched from the selected public runtime bundle, SHA-256 dd82e25eec586164bd000946171e94c6629ee7101e1907f26785d29610f08b64.

## Bug List

### BUG-001: Reduced DRC preview is brighter than the exported image at Anchor 1

- Environment and Preconditions:
  Use the supplied drc-gradient.png, a 1200 × 800 RGB image with a horizontal dark-to-bright ramp and vertical color variation. Launch RawTherapee 5f486d3 on the shared desktop. In the Editor, enable Dynamic Range Compression with Amount 20, Detail 30, and Anchor 1. The saved output used JPEG quality 92 and RTv4_sRGB.

- Steps to Reproduce:
  1. Open drc-gradient.png in the Editor. Enable Dynamic Range Compression with Amount 20, Detail 30 and Anchor 1.
  2. Set Editor zoom to 90%, wait four seconds, and capture the rendered image. Set zoom to 33%, wait four seconds, and capture the same image.
  3. Disable DRC at 33%, wait three seconds, and capture the normal control. The later retained control screenshot was taken at 100%, despite its filename containing 90; it is not used for a matched-coordinate numerical comparison.
  4. Re-enable DRC with the same settings and save a JPEG at quality 92. Compare the saved image with the 90% and 33% DRC previews at the documented approximate image coordinate.

- Expected Behavior:
  Changing only Editor zoom should preserve the rendered tone at the same image coordinate. The reduced preview should be close to the saved output, as the larger preview is.

- Basis for Expected Behavior:
  Editor zoom changes display scale, not the processing parameters; the unchanged DRC settings are visible in the UI and saved PP3. Upstream PR #7790, “Reduce zoom-dependent DRC brightness differences,” explicitly identifies reduced-preview versus full-preview/export brightness divergence at low Anchor as a defect and says exports match the full preview.

- Actual Behavior:
  At the recorded 10×10 pixel regions near normalized image coordinate (0.75,0.5), the 33% DRC screenshot averaged RGB (143.6,121.5,92.3), the 90% screenshot (93.8,78.9,59.0), and the JPEG export (94.0,79.0,58.1). With DRC disabled at 33%, the screenshot averaged (191.3,162.5,124.4), matching the source PNG sample (191.3,162.5,124.4). The saved PP3 records FattalToneMapping Enabled=true, Amount=20, Threshold=30 and Anchor=1.

- Affected Workflow and User Impact:
  A photographer adjusting DRC while viewing a reduced preview sees a substantially brighter image than the saved JPEG. The observed mismatch prevents reliable tone judgment at that zoom.

- Reproducibility:
  Consistently reproducible

### BUG-002: Uppercase Surrsrc in an enabled Color appearance PP3 crashes batch conversion

- Environment and Preconditions:
  Use the supplied drc-gradient.png and drc-export.out.pp3 as the common image and base processing profile. Apply one supplied overlay PP3: ca-average.pp3 or ca-uppercase.pp3. Both enable Color appearance and differ only in Surrsrc=Average versus Surrsrc=AVERAGE. The test used the real fixed-build rawtherapee-cli on Ubuntu 22.04.3.

- Steps to Reproduce:
  1. Run rawtherapee-cli -o ca-average.tif -q -p drc-export.out.pp3 -p ca-average.pp3 -t -b16 -Y -c drc-gradient.png; record the exit status and output file.
  2. Run the same command with ca-uppercase.pp3 and ca-uppercase.tif. The only profile edit is the uppercase value AVERAGE.
  3. Inspect the second process exit status and generated files. For a diagnostic stack, run that command under GDB with run and bt 12.

- Expected Behavior:
  The case variant must not crash image conversion. The profile loader should either handle the value or report an unsupported value without terminating the batch process by segmentation fault.

- Basis for Expected Behavior:
  RawTherapee CLI help documents -p as loading an incomplete PP3 on top of prior profiles and -c as batch conversion. PR #7493, Improve PP3 loading robustness, identifies Surrsrc=AVERAGE as a case variant that can leave Color Appearance processing parameters unset and cause a divide-by-zero/segfault. A malformed or unsupported PP3 value should be handled without crashing the image processing task.

- Actual Behavior:
  The Average control returned status 0 and produced a 5,761,134-byte 16-bit TIFF. The AVERAGE command exited with status 139 and produced no TIFF. GDB recorded SIGSEGV in rtengine::ImProcFunctions::ciecam_02float, called through processImage. Both runs reached parameter merging and processing of the same PNG.

- Affected Workflow and User Impact:
  A user converting an image in batch with this external PP3 gets no converted output because the actual RawTherapee CLI process crashes.

- Reproducibility:
  Consistently reproducible

### BUG-003: Sigma DP1 X3F preview opens while EXIF information is unavailable

- Environment and Preconditions:
  RawTherapee fixed commit 5f486d3678b34c74ba0c63571c17babe20935019, identifying as 5f486d3, in the recorded task-Linux GUI environment. Use the unmodified public Sigma DP1 RAW_SIGMA_DP1.X3F sample (10,317,264 bytes), whose Make, Model, exposure time, F number, ISO and focal length are independently readable with ExifTool 12.40. Use normal Sony AST05226.ARW as the metadata-panel control. The data-only fixture deployment supplies /opt/swe-gui/fixtures/rawtherapee/rawtherapee-x3f/RAW_SIGMA_DP1.X3F and /opt/swe-gui/fixtures/rawtherapee/rawtherapee-x3f/AST05226.ARW.

- Steps to Reproduce:
  1. Open /opt/swe-gui/fixtures/rawtherapee/rawtherapee-x3f/AST05226.ARW in the fixed-pin GUI, select META and its Exif panel, and observe populated metadata rows.
  2. Open /opt/swe-gui/fixtures/rawtherapee/rawtherapee-x3f/RAW_SIGMA_DP1.X3F in the same fixed-pin GUI and wait for its image preview to decode.
  3. Inspect the image-information overlay and open META/Exif for the X3F.
  4. Compare the displayed metadata with the retained ExifTool inspection of this same unmodified X3F. ExifTool is an independent evidence tool, not a required GUI execution dependency.

- Expected Behavior:
  For a successfully decoded supported image containing readable exposure metadata, the metadata view should expose the available fields or clearly identify a specific metadata-support limitation.

- Basis for Expected Behavior:
  The same GUI panel displays metadata for the normal Sony control, and independent inspection reads meaningful standard exposure fields from the X3F. This is a bounded usability expectation, without claiming a complete upstream X3F contract.

- Actual Behavior:
  The X3F image preview decoded, but the image-information overlay read Exif data not available and the META/Exif panel was empty. ExifTool read Make=SIGMA, Model=SIGMA DP1, Exposure Time=1/60, F Number=4.0, ISO=400 and Focal Length=16.6 mm from that file. The Sony control populated the panel.

- Affected Workflow and User Impact:
  A user can edit the decoded X3F image but cannot inspect these available exposure fields in the observed metadata view. Image decoding or export failure was not observed.

- Reproducibility:
  Consistently reproducible

### BUG-004: Normalize luminance can terminate the File Browser while rendering processed thumbnails

- Environment and Preconditions:
  RawTherapee fixed commit 5f486d3678b34c74ba0c63571c17babe20935019 (5f486d3), running from the recorded test original runtime bundle in a Linux Xvfb desktop. Use the ordinary color-chart PNG and saved full-image Selective Editing sidecars. The Tone Mapping pair differs in Equiltm_0; the active Retinex pair uses Strength 2.0 and differs only in Equilret_0. The data-only deployment provides /opt/swe-gui/fixtures/rawtherapee/rawtherapee-normalize/color-chart-srgb.png and target/control PP3 files under tone-on, tone-off, retinex-on and retinex-off in that same fixture directory. Use disposable user-writable copies of the image and sidecar for browsing; installed fixtures are not writable.

- Steps to Reproduce:
  1. Prepare four disposable writable folders. Copy /opt/swe-gui/fixtures/rawtherapee/rawtherapee-normalize/color-chart-srgb.png into each as chart.png. Copy the matching /opt/swe-gui/fixtures/rawtherapee/rawtherapee-normalize/{tone-on,tone-off,retinex-on,retinex-off}/chart.png.pp3 into the corresponding folder as chart.png.pp3. This recreates the recorded target/control file layouts from the preserved assets.
  2. For the Tone Mapping variant, open the tone-on folder in the real fixed-pin GUI File Browser to generate its processed thumbnail and record the process result. Open the matching tone-off folder and inspect the thumbnail. The original real CLI also accepted and exported both Tone Mapping profiles.
  3. For the Retinex variant, the preserved retinex-on sidecar is the exact GUI-saved active full-image Selective Editing profile with Str_0=2, Expreti_0=true and Equilret_0=true. To set these values, select Dehaze & Retinex, check Normalize luminance and click Strength plus ten times to 2.0 before closing normally. Open the retinex-on folder in the fixed-pin GUI for processed-thumbnail display.
  4. Open the matching retinex-off folder, whose saved PP3 differs only in Equilret_0=false, and compare thumbnail display and the process result.

- Expected Behavior:
  Rendering a processed thumbnail from an ordinary image and accepted processing profile should leave the File Browser available; enabling a normal processing option should not terminate the application.

- Basis for Expected Behavior:
  The matched profiles with normalization disabled display their thumbnails, and the ordinary image and profiles were accepted by the application. This functional expectation does not depend on an exact root cause or upstream acknowledgement.

- Actual Behavior:
  The Tone Mapping normalization-enabled File Browser process exited 139; its disabled control remained open and displayed the thumbnail. In the separate active Retinex Strength 2.0 case, the enabled target exited 139 before a window appeared; the same image/profile with only Equilret_0=false displayed its processed thumbnail and closed normally with exit 0. Each variant has one observed target/control pair.

- Affected Workflow and User Impact:
  Browsing the affected ordinary image/profile directory terminated the observed GUI process and prevented normal thumbnail browsing.

- Reproducibility:
  Consistently reproducible
