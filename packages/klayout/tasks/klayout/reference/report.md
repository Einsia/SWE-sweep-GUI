# Bug QA Report

## Basic Information

- Software Under Test: KLayout
- Software Version: 0.30.12 (commit ddb72b41085d8cd203d9a21e8c08f4828e309e8e)
- Shared Test Environment: Ubuntu 22.04.3 LTS, x86_64, GNOME/Xorg, Qt 5.15.3.

## Bug List

### BUG-001: DXF export writes zero height for default-size text

- Environment and Preconditions:
  The pinned KLayout 0.30.12 DXF writer ran on Ubuntu/Xorg. A disposable TOP layout contained QA text on layer 1/0 with no explicit text size.

- Steps to Reproduce:
  1. Export the default-size text layout to DXF using KLayout's writer.
  2. Inspect the exported TEXT entity's group 40 height and text string.
  3. Export an explicitly sized text comparison and a box control through the same writer.

- Expected Behavior:
  The exported DXF TEXT entity has a usable positive height.

- Basis for Expected Behavior:
  The accepted source identifies height zero as the abnormal DXF output. The box control confirms the writer produces ordinary geometry; the explicit-size comparison probes whether the zero height is specific to the default setting.

- Actual Behavior:
  The target file contains a TEXT entity with string QA and group 40 height 0. An explicit text_size of 1000 also exported as height 0; the box control exported a closed four-vertex POLYLINE.

- Affected Workflow and User Impact:
  A downstream DXF reader honoring group 40 receives no positive text height. The source's reported display in another viewer was not independently observed.

- Reproducibility:
  Consistently reproducible

### BUG-002: Default Open filter hides valid .oasis layouts

- Environment and Preconditions:
  The pinned KLayout 0.30.12 desktop GUI was open on Ubuntu/Xorg. A fixture directory contained two byte-identical 399-byte OASIS streams named target.oasis and control.oas.

- Steps to Reproduce:
  1. Open File > Open and navigate to the two-file fixture directory with the default All layout files filter.
  2. Inspect the visible files and the filter's listed OASIS filename patterns.
  3. Switch to All files, then open target.oasis.

- Expected Behavior:
  The default layout-file filter lists target.oasis as an OASIS layout, just as it lists the same bytes named control.oas.

- Basis for Expected Behavior:
  The target and control have identical SHA-256 values and both are identified as OASIS streams. KLayout opened target.oasis after switching filters, confirming that the file was valid and readable.

- Actual Behavior:
  The default filter displayed control.oas alone and its OASIS patterns included .oas and .oas.gz but omitted .oasis. All files displayed both names; KLayout then opened target.oasis as TOP.

- Affected Workflow and User Impact:
  A user browsing for a valid .oasis layout under the normal filter cannot see it until switching to All files or entering the path manually.

- Reproducibility:
  Consistently reproducible

### BUG-003: Save As defaults to GDS2 for an .oasis filename

- Environment and Preconditions:
  The pinned KLayout 0.30.12 desktop GUI was open in editable mode with a disposable two-layer GDS layout on Ubuntu/Xorg. The File > Save As dialog was visible.

- Steps to Reproduce:
  1. Enter myfile.oasis in File > Save As and inspect the default format in Save Layout Options.
  2. Accept the default options, then inspect the saved file's name and stream signature.
  3. Repeat Save As as myfile-control.oasis, explicitly select OASIS in the format menu, and inspect the control file.

- Expected Behavior:
  The .oasis filename selects OASIS by default, and the saved file retains the requested name and OASIS stream format.

- Basis for Expected Behavior:
  The accepted source claim identifies .oasis as an OASIS Save As suffix. Explicitly selecting OASIS in the same GUI workflow produced a valid OASIS stream under that suffix.

- Actual Behavior:
  For myfile.oasis, Save Layout Options displayed GDS2. Accepting that default created a 234-byte file named myfile.oasis identified as GDSII Stream file version 2.88. The explicit-format control created a 399-byte OASIS Stream file.

- Affected Workflow and User Impact:
  A user who relies on the .oasis suffix for format selection can hand off a GDSII file mislabeled as OASIS, requiring consumers to detect or correct the format mismatch.

- Reproducibility:
  Consistently reproducible

### BUG-004: Long comments make a valid CIF file fail format recognition

- Environment and Preconditions:
  The installed KLayout Layout.read Python interface was used in batch mode. The target was the accepted source's minimum CIF example with CRLF line endings and the final D in its last comment; the control removed only that D.

- Steps to Reproduce:
  1. Open the one-character-shorter control CIF with Layout.read and enumerate its cells.
  2. Open the otherwise identical source CIF containing the final D with Layout.read.

- Expected Behavior:
  Both valid CIF files open; adding one character inside a comment should not prevent format recognition.

- Basis for Expected Behavior:
  The source's shorter control opened as a valid CIF with cell C100. The only target difference is a final comment character, which has no layout semantics.

- Actual Behavior:
  The shorter file opened and contained C100. The source file raised RuntimeError: 'Stream has unknown format: /home/qa/work/eng013-probes/cif-source-3993.cif in Layout.read'.

- Affected Workflow and User Impact:
  The long-comment CIF cannot be loaded into the layout workflow through KLayout's reader, even though removing one comment character makes it loadable.

- Reproducibility:
  Consistently reproducible

### BUG-005: Marker database omitted when -m precedes the layout filename

- Environment and Preconditions:
  Pinned KLayout 0.30.12 ran in the Ubuntu 22.04.3/Xorg desktop. A disposable GDS layout and an eight-marker KLayout RDB were present at fixed guest paths. No KLayout window was running before the first launch.

- Steps to Reproduce:
  1. Launch klayout -m eng013-cli-0254.drc.results eng013-cli-0254.gds and dismiss the initial Tip.
  2. Inspect the layout window and whether Marker Database Browser opens.
  3. Close the layout, then launch klayout eng013-cli-0254.gds -m eng013-cli-0254.drc.results with the same files; dismiss the Tip and inspect the Browser.

- Expected Behavior:
  The marker database loads into the layout view with either documented command-line argument order.

- Basis for Expected Behavior:
  The accepted source quotes command-line usage that allows options before a layout filename and identifies the reverse order as a working comparison. The reverse-order launch loaded eight markers from these exact files.

- Actual Behavior:
  With -m first, TOP opened but no Marker Database Browser appeared during the 45-second observation after Tip dismissal. With the layout filename first, the Browser opened on the same layout and listed eight markers from the same RDB.

- Affected Workflow and User Impact:
  A user following the option-before-file form sees the layout without its marker results and must change the command order to inspect them.

- Reproducibility:
  Consistently reproducible

### BUG-006: A SOLID triangle makes a separate closed DXF square import as a path

- Environment and Preconditions:
  The pinned KLayout 0.30.12 DXF reader ran on Ubuntu/Xorg. Two generated AC1015 DXF files held the same closed four-vertex LWPOLYLINE square; the target added an adjacent SOLID triangle on a separate layer.

- Steps to Reproduce:
  1. Read the standalone closed-square DXF and inspect the square's imported shape type.
  2. Read the mixed DXF containing the identical square plus a SOLID triangle and inspect both imported types.
  3. Compare the square entity and bounding box across the two files.

- Expected Behavior:
  The closed square remains a polygon in both imports; an unrelated SOLID must not change its interpretation.

- Basis for Expected Behavior:
  The standalone control imports the square as a polygon, and the mixed target keeps the square entity unchanged. The source report describes this same single-entity versus mixed-entity distinction.

- Actual Behavior:
  The standalone square imported as a polygon at (0,0;10000,10000) dbu. In the mixed file it imported as a path at the same bounds, while the triangle imported as a polygon.

- Affected Workflow and User Impact:
  The square loses its polygon type in the mixed layout, changing how its filled area can be displayed or consumed by downstream geometry operations.

- Reproducibility:
  Consistently reproducible

### BUG-007: View menu keeps Toolbar checked after the toolbar is hidden

- Environment and Preconditions:
  Pinned KLayout 0.30.12 editor GUI on Ubuntu 22.04.3/Xorg at 1920x1080, with a layout open and the main toolbar visible. Guest system timezone was observed as Asia/Hong_Kong (+0800).

- Steps to Reproduce:
  1. Open the toolbar context menu and confirm that Toolbar is checked while the toolbar is visible.
  2. Click Toolbar in that context menu to hide it.
  3. Open View and inspect the Toolbar checkmark.

- Expected Behavior:
  View > Toolbar becomes unchecked when the toolbar is hidden.

- Basis for Expected Behavior:
  The toolbar context menu initially showed Toolbar checked while it was visible. The accepted source claim expects the View menu state to reflect the same visibility setting.

- Actual Behavior:
  The toolbar disappeared after the context-menu action, but View > Toolbar remained checked.

- Affected Workflow and User Impact:
  The View menu gives a misleading toolbar visibility state when a user manages the toolbar.

- Reproducibility:
  Consistently reproducible

### BUG-008: OASIS roundtrip changes a nearby integer shape property

- Environment and Preconditions:
  The installed KLayout Python interface was used in batch mode. A TOP cell had four separate boxes on layer 1/0 with integer property v values 10000000000000, 10000000000001, 1, and 2 at x positions 0, 100, 200, and 300.

- Steps to Reproduce:
  1. Assign each box its specified v property through the installed KLayout API.
  2. Write the layout to nearby-properties.oas using the default OASIS writer.
  3. Read that file into a new Layout and inspect v on each box by its x position.

- Expected Behavior:
  Every box retains its assigned integer property, including the distinct values 10000000000000 and 10000000000001.

- Basis for Expected Behavior:
  A file roundtrip should preserve distinct integer properties. The same observation's boxes with v=1 and v=2 retained those values, confirming ordinary property write and read behavior.

- Actual Behavior:
  The boxes at x=0 and x=100 both reopened with v=10000000000001. The first box's original 10000000000000 changed by one; the v=1 and v=2 control boxes reopened correctly.

- Affected Workflow and User Impact:
  The saved OASIS file silently changes a shape property, so a downstream layout reader receives a different numeric value from the one assigned before export.

- Reproducibility:
  Consistently reproducible

### BUG-009: Minimum signed 64-bit property silently reopens as zero

- Environment and Preconditions:
  The installed KLayout Python interface was used in batch mode. A TOP box on layer 1/0 had integer property v=-9223372036854775808, the minimum signed 64-bit value.

- Steps to Reproduce:
  1. Assign v=-9223372036854775808 to the box and write the layout to minimum-int64.oas.
  2. Reopen the OASIS file with Layout.read and inspect the box's v property.
  3. As a control, repeat with v=-9223372036854775807 in a separate OASIS file.

- Expected Behavior:
  The writer rejects the unrepresentable minimum value explicitly instead of returning success with a changed property.

- Basis for Expected Behavior:
  The source states OASIS cannot represent the minimum signed int64 value. The adjacent representable value -9223372036854775807 round-tripped exactly in the control file.

- Actual Behavior:
  Layout.write returned successfully for the minimum value, but the reopened property was 0. The adjacent-value control reopened as -9223372036854775807.

- Affected Workflow and User Impact:
  A caller can treat an OASIS save as successful while this edge-case property is silently changed to zero in the saved file.

- Reproducibility:
  Consistently reproducible

### BUG-010: Text filtering against an empty Region silently discards every text

- Environment and Preconditions:
  KLayout 0.30.12 at the fixed commit was used through its installed batch API. A Texts collection contained one text A at (0,0), and the target Region was empty.

- Steps to Reproduce:
  1. Create Texts with one A text at (0,0) and verify count() is 1.
  2. Call not_interacting(Region()) and subtract Region() from the Texts collection.
  3. As controls, call not_interacting on a distant box Region and interacting on a box covering the text.

- Expected Behavior:
  Both operations with an empty Region retain the sole text, since it cannot interact with any geometry in an empty set.

- Basis for Expected Behavior:
  Set subtraction by the empty set preserves its input, and no text can intersect an empty Region. The distant-box control confirms the text is retained for a nonintersecting nonempty Region.

- Actual Behavior:
  Both empty-Region operations returned count 0 despite source count 1. The distant-box not_interacting and origin-box interacting controls returned count 1.

- Affected Workflow and User Impact:
  A script filtering labels against an empty geometry set can silently lose all text labels.

- Reproducibility:
  Consistently reproducible

### BUG-011: ICplxTrans byte roundtrip corrupts a displaced transform

- Environment and Preconditions:
  KLayout 0.30.12 at the fixed commit was used through its installed batch API. The target ICplxTrans had displacement (10000,-2000); a zero-displacement transform served as the control. The source issue cited 0.30.13, while the result here is on fixed 0.30.12.

- Steps to Reproduce:
  1. Create ICplxTrans from Trans(10000,-2000).
  2. Serialize with to_bytes(), restore with ICplxTrans.from_bytes(), and compare string value and equality.
  3. Repeat with Trans(0,0) as a control.

- Expected Behavior:
  Serialization and deserialization preserve the original integer transform displacement.

- Basis for Expected Behavior:
  A to_bytes/from_bytes roundtrip is intended to restore the same object value; the zero-displacement control roundtripped exactly. The byte log also records a nonzero target displacement before readback.

- Actual Behavior:
  The target r0 *1 10000,-2000 restored as r0 *1 0,nan and compared unequal. The zero-displacement control restored as r0 *1 0,0 and compared equal.

- Affected Workflow and User Impact:
  Scripts that persist displaced integer complex transforms through these APIs can restore corrupt coordinates.

- Reproducibility:
  Consistently reproducible

### BUG-012: SPICE scale syntax inflates device dimensions by one million times

- Environment and Preconditions:
  KLayout 0.30.12 at the fixed commit was used through its installed NetlistSpiceReader. Three otherwise identical SPICE decks contained one M device with L=0.45 and W=1.5, changing only the scale directive. The singular .option variant produced a warning; the suffix variant did not.

- Steps to Reproduce:
  1. Read a deck with .options scale=1e-6 and inspect the M device L and W parameters.
  2. Read the same deck with .options scale=1u.
  3. Read the same deck with .option scale=1e-6, and compare the parameters and parser warning.

- Expected Behavior:
  The equivalent scale declarations produce L=0.45 µm and W=1.5 µm. In particular, the suffixed value 1u should match the exponent-form 1e-6.

- Basis for Expected Behavior:
  The directives express the same numeric scale, and the exponent-form control returns the intended micrometre dimensions. The source issue cites ngspice scale syntax and the same expected values.

- Actual Behavior:
  The exponent-form control returned L=0.45, W=1.5. The suffix-form target returned L≈450000, W=1500000 without a warning; the singular .option variant returned the same inflated values and emitted a control-statement warning.

- Affected Workflow and User Impact:
  Schematic transistor dimensions read from SPICE can be inflated one million times, causing false dimension comparisons against layout geometry.

- Reproducibility:
  Consistently reproducible

### BUG-013: Region sizing stops expanding the tip of an acute wedge

- Environment and Preconditions:
  KLayout 0.30.12 at the fixed commit ran through its Region API. A 10,000-unit-long triangular wedge was grown outward by 10 database units; only its angle varied.

- Steps to Reproduce:
  1. Create a wedge with tip (0,0), back edge x=-10000 and half-angle 0.58 degrees; call Region.sized(10) and record bbox.right.
  2. Repeat with half-angle values 0.56 and 0.2 degrees, preserving the tip and size amount.
  3. Compare with wider-angle controls of 0.6, 2, and 20 degrees.

- Expected Behavior:
  A positive outward size expands the original x=0 tip to a positive right edge for each nondegenerate wedge.

- Basis for Expected Behavior:
  The original tip is x=0 in every case, and the otherwise identical 0.58-degree wedge expands to x=10. Region.sized(10) denotes an outward size operation.

- Actual Behavior:
  The 0.58-degree wedge grew to right edge x=10, but the 0.56- and 0.2-degree wedges remained at x=0. Wider controls reached x=10 or x=12.

- Affected Workflow and User Impact:
  Offset or clearance geometry derived from an acute tip may omit the expected outward extension.

- Reproducibility:
  Consistently reproducible

### BUG-014: Opening an untouched CRLF macro prompts to save modifications

- Environment and Preconditions:
  Pinned KLayout 0.30.12 Macro Development GUI on Ubuntu 22.04/Xorg. The target was a local Python .lym macro with CRLF line endings; the control held the same macro text with LF line endings. Neither was edited in the editor. This checks the observed Ubuntu behavior, not the source's Windows environment.

- Steps to Reproduce:
  1. Import the CRLF .lym macro in Macro Development and open its tab without changing its text.
  2. Close the editor and inspect the Save Macros prompt.
  3. Repeat with the otherwise identical LF .lym macro in a fresh comparison and close without editing.

- Expected Behavior:
  Simply opening an unchanged macro does not mark it modified or ask to save it; line-ending style alone should not create an unsaved edit.

- Basis for Expected Behavior:
  The CRLF file remained byte-identical before saving, and the matched LF macro closed without a save prompt. Opening either file was a read action.

- Actual Behavior:
  Closing after the untouched CRLF import displayed 'Some macros are modified. Do you want to save them?'. The LF comparison closed without that prompt.

- Affected Workflow and User Impact:
  A user opening CRLF macros is prompted to save a change they did not make, obscuring whether actual edits exist and risking an unintended rewrite when accepting the prompt.

- Reproducibility:
  Consistently reproducible

### BUG-015: DEF/LEF Import dialog crashes on valid DEF inputs

- Environment and Preconditions:
  Pinned KLayout 0.30.12 desktop GUI on Ubuntu 22.04/Xorg. The input was the checkout's issue-517 in.def or issue-1724 top.def with blocks.lef. Fresh GUI processes were used. The files also parsed through the installed reader; direct File > Open of issue-517 in.def displayed SMALL. The bytes of the fixed-checkout inputs were not compared with those used in earlier guest observations. The crash is configuration and fixture dependent, not universal to all DEF imports.

- Steps to Reproduce:
  1. In a fresh GUI, choose File > Import > DEF/LEF, select the valid issue-517 in.def, and click Import OK.
  2. Observe the process and saved crash dialog/log.
  3. For a matched configuration comparison, import issue-1724 top.def with blocks.lef explicitly selected and same-directory auto-read disabled; then repeat in a fresh GUI with auto-read enabled.

- Expected Behavior:
  Valid DEF/LEF import completes or reports a recoverable input/configuration error while the application remains running.

- Basis for Expected Behavior:
  The installed reader parsed these DEF fixtures, direct File > Open of issue-517 in.def succeeded, and the explicit-only issue-1724 GUI configuration imported macro labels and obstruction shapes. A GUI import command should not terminate the process for these valid files.

- Actual Behavior:
  The issue-517 DEF Import submission terminated KLayout with signal 11. The saved crash log records address 0x670 and liblefdef_ui.so +0x318e8 on KLayout 0.30.12. The issue-1724 implicit-plus-explicit LEF import raised the same crash, whereas its explicit-only comparison succeeded. The original issue's LEF-ignore and duplicate-definition outcomes were masked by this crash.

- Affected Workflow and User Impact:
  Using the combined import dialog can terminate the layout editor before a DEF is loaded, interrupting the import workflow and potentially losing unsaved GUI state.

- Reproducibility:
  Consistently reproducible
