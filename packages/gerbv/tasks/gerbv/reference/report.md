# Bug QA Report

## Basic Information

- Software Under Test: Gerbv
- Software Version: v2.13.0, commit 16af535a6b3c8112d415cfaa2ac926de907581d5
- Shared Test Environment: Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic x86_64, Xorg 1920x1080, en_US.UTF-8. Guest system zone Asia/Hong_Kong; desktop session zone unknown, screenshot clock showed UTC+08:00. Gerbv links GTK 2.24.33 and Cairo 1.16.0. The project-export observation used the same pinned binary on a separate Ubuntu/Xorg VM.

## Bug List

### BUG-001: Fast mode fills declared center holes in the D14 oblong and D16 rectangular flashes

- Environment and Preconditions:
  The exact aperture-shapes.gbr declares D14 as an oblong aperture with a 10 mm center opening and D16 as a 40-by-20 mm rectangular aperture with a 10 mm center opening. The D16 Fast-mode case uses installed build 16af535a6b3c8112d415cfaa2ac926de907581d5. The exact ordinary input is installed at /opt/swe-gui/fixtures/gerbv/aperture-shapes.gbr.

- Steps to Reproduce:
  1. Original D14 scenario: start /opt/swe-gui/bin/gerbv, open /opt/swe-gui/fixtures/gerbv/aperture-shapes.gbr and select Fast rendering.
  2. Inspect the D14 oblong flash in Fast rendering, then select Normal rendering for the same file and compare the center opening.
  3. Additional D16 scenario, separately recorded on November 20: open the same aperture-shapes.gbr and inspect the D16 rectangular flash at positive X/Y while the renderer displays Fast.
  4. Compare the solid displayed D16 center with its explicit %ADD16R,40.00000X20.00000X10.00000*% aperture definition. No Normal-mode control was established for D16; treat this observation as Fast-only.

- Expected Behavior:
  The declared center openings of the D14 oblong and D16 rectangular flashes should remain visible in Fast rendering.

- Basis for Expected Behavior:
  For D14, the aperture definition and retained November 18 Normal rendering establish the expected opening. For D16, the exact aperture definition includes a 10 mm opening; no matched November 20 Normal-mode control is established.

- Actual Behavior:
  The D14 oblong is filled at its center in Fast mode, while its Normal-mode control shows the opening. In a separate observation, D16 also appears solid in two screenshots captured in Fast mode; those screenshots do not establish how D16 appears in Normal mode.

- Affected Workflow and User Impact:
  Fast rendering presents the observed drilled oblong and rectangular flashes as solid, hiding their declared openings from a user inspecting those pads.

- Reproducibility:
  Consistently reproducible

- Additional Observation:
  The D16 rectangular-aperture observation shows a solid center in Fast mode despite its declared opening. The D14 Normal-mode comparison remains valid.

### BUG-002: Fast mode turns the D27 triangular polygon into a circle

- Environment and Preconditions: The archived aperture-shapes.gbr defines a three-sided D27 polygon flash; the GUI observation used Fast rendering. The observation used the pinned Gerbv v2.13.0 binary on Ubuntu 22.04.3.

- Steps to Reproduce:
  1. Open aperture-shapes.gbr in Gerbv and select Fast rendering.
  2. Inspect the D27 polygon flash, then select Normal rendering for the same file.

- Expected Behavior: The three-sided polygon must retain a triangular outer outline.

- Basis for Expected Behavior: The D27 polygon definition and the Normal-mode rendering show the triangular outline.

- Actual Behavior: In Fast mode the archived D27 triangular polygon appeared circular; Normal mode retained its triangular outline. Control: The same D27 fixture in Normal mode showed a triangle.

- Affected Workflow and User Impact: Fast rendering masks the polygon's shape during pad artwork inspection.

- Reproducibility: Consistently reproducible

### BUG-003: SVG export scales 0.1-inch circle spacing to about 1.91 mm

- Environment and Preconditions: The two-circles.gbr fixture places circle centers 0.1 inch (2.54 mm) apart. The pinned Gerbv v2.13.0 binary on Ubuntu 22.04.3 exported two-circles.svg with unitless dimensions.

- Steps to Reproduce:
  1. Export two-circles.gbr as SVG with Gerbv's supported export command.
  2. Inspect the SVG dimensions, transform and two circle centers; interpret the unitless viewport in CSS pixels.

- Expected Behavior: The exported center spacing should remain 2.54 mm.

- Basis for Expected Behavior: The Gerber input's 0.1-inch separation is 2.54 mm; SVG's unitless viewport uses CSS pixels at 96 px/in for physical conversion.

- Actual Behavior: The two SVG centers differ by 0.1 source unit under scale(72), yielding 7.2 CSS pixels; at 96 CSS px/in this is 1.905 mm rather than the input's 2.54 mm. Control: The Gerber fixture separates its centers by 0.1 inch; the same pinned binary produced an SVG containing both circles and a PDF output. Export completion alone does not establish physical scale.

- Affected Workflow and User Impact: A standards-based SVG consumer using 96 CSS px/in will show the center spacing at about 75% of the Gerber dimension, so that exported artwork cannot be used as a dimension-preserving reference.

- Reproducibility: Consistently reproducible

### BUG-004: D10000 aperture is rejected during Gerber PNG export

- Environment and Preconditions: The complete eight-line issue411.gbr declares %ADD10000C,1.000000*% and flashes D10000 at X0Y0. The observation used the pinned Gerbv v2.13.0 binary on Ubuntu 22.04.3.

- Steps to Reproduce:
  1. Run gerbv -x png -o issue411.png -w 400x400 issue411.gbr.
  2. Compare with issue411-control.gbr, which uses a D10 circular flash.

- Expected Behavior: The declared D10000 flash should be accepted and visible at X0Y0.

- Basis for Expected Behavior: Gerber specification revision 2024.05, section 4.3.1, permits aperture identifiers from 10 through 2,147,483,647. Issue #411 quotes this range and supplies the eight-line fixture; D10000 is within it. The otherwise identical D10 file is the working control.

- Actual Behavior: The literal D10000 Gerber emitted 'Aperture number out of bounds 10000' and 'Found out of bounds aperture D10000'; output contained no pad. Control: The comparable D10 file exported a visible flash without the bounds error.

- Affected Workflow and User Impact: The exported preview omits this flash, so artwork using that D code cannot be inspected accurately through this export route.

- Reproducibility: Consistently reproducible

### BUG-005: Fast mode rounds a rectangular opening in a circular pad

- Environment and Preconditions: circle-holes.gbr declares metric units (%MOMM*%) and a 40 mm circular pad with a 10 X 5 mm rectangular center hole (%ADD10C,40X10X5*%), plus a 40 mm circular pad with a 10 mm round-hole control. The saved GUI status bar displays mil; those display units do not change the fixture dimensions. The observation used the pinned Gerbv v2.13.0 binary on Ubuntu 22.04.3.

- Steps to Reproduce:
  1. Open circle-holes.gbr in Gerbv and select Fast rendering.
  2. Inspect the first flash's center and switch to Normal rendering for the same file.

- Expected Behavior: The first circular pad should retain its declared rectangular center opening in Fast mode.

- Basis for Expected Behavior: The aperture declaration and Normal-mode rendering establish the rectangular opening; the second flash is a round-hole control.

- Actual Behavior: Fast mode displayed both center openings as round, including the C aperture declared with a rectangular 10 X 5 mm hole. Normal mode displayed that first opening as rectangular while retaining the second round-hole control. Control: The same first flash showed a rectangular opening in Normal mode; the second circular-hole flash remained round in both views.

- Affected Workflow and User Impact: Fast-mode artwork inspection masks the rectangular opening's shape; no fabrication output change was measured.

- Reproducibility: Consistently reproducible

### BUG-006: Loading a one-layer project for PNG export exits with status 139

- Environment and Preconditions: The pinned Gerbv v2.13.0 binary has project-minimal.gvp containing one visible layer at /home/qa/work/project-check/d10.gbr, which exists. The layer is a valid Gerber containing one D10 circular flash. The observation used Gerbv's supported command-line export interface on Ubuntu 22.04.3/Xorg.

- Steps to Reproduce:
  1. Place d10.gbr at /home/qa/work/project-check/d10.gbr as referenced in project-minimal.gvp; run gerbv -x png -w 400x400 -o direct.png d10.gbr and confirm direct.png is produced.
  2. Run gerbv -x png -w 400x400 -o explicit.png -p project-minimal.gvp using the same Gerbv binary and project file.
  3. As an additional variant, run gerbv -x png -w 400x400 -o bare.png project-minimal.gvp.

- Expected Behavior: The documented -p option loads the one-layer project and exports its visible Gerber layer to a PNG without terminating the process abnormally.

- Basis for Expected Behavior: Gerbv v2.13.0 --help lists '-p, --project=<prjfile> Load project file' and '-x, --export=<png|...> Export a rendered picture'. The same layer successfully exports when passed directly.

- Actual Behavior: In the observed run, the direct Gerber command exited 0 and created a PNG. The -p project command terminated with SIGSEGV (subprocess return code -11, shell status 139) after about 12 ms and produced no PNG; the bare project variant also terminated with SIGSEGV. Both project paths used the same existing layer.

- Affected Workflow and User Impact: A project-based PNG export cannot complete for this saved one-layer project; users must bypass the project and pass its Gerber layer directly for this output.

- Reproducibility: Consistently reproducible

### BUG-007: Bracketed aperture-macro diameter exports as an empty image

- Environment and Preconditions: The complete ring.gbr fixture declares a RING macro with a 1.0-inch dark circle and a clear inner diameter expression ($1+$2)/2, instantiated with $1=1.0 and $2=0.5. The fixed Gerbv v2.13.0 binary at commit 16af535a6b3c8112d415cfaa2ac926de907581d5 ran on Ubuntu 22.04.3/Xorg.

- Steps to Reproduce:
  1. Run gerbv -x png -o ring.png -w 400x400 ring.gbr with the pinned binary.
  2. Run the same command for ring-control.gbr, whose only substantive change is replacing ($1+$2)/2 with the literal 0.75, and inspect both PNG files.

- Expected Behavior: The expression (1.0+0.5)/2 evaluates to 0.75, leaving an annulus between the 1.0-inch outer circle and the 0.75-inch clear center.

- Basis for Expected Behavior: Gerber aperture-macro arithmetic permits brackets and standard precedence; issue #248 quoted section 4.5.4.2 of the then-current Gerber specification in March 2025, before the selected May 2026 commit. The literal-0.75 control verifies the intended geometry on this binary.

- Actual Behavior: In the observed run, the bracketed fixture exited 0 and produced a 400x400 black PNG with no annulus, while the literal-0.75 control exited 0 and produced the expected colored ring. The PNG files were visually inspected and their hashes recorded.

- Affected Workflow and User Impact: PNG export silently omits this valid aperture-macro pad, so an exported artwork preview loses its annular geometry.

- Reproducibility: Consistently reproducible

### BUG-008: Clear macro flash under clear layer polarity erases earlier artwork

- Environment and Preconditions: The original REPRO_1_bug_clear_in_clear.txt Gerber from issue #491 draws a 2x2-inch rectangle, then flashes a macro containing a clear primitive while layer polarity is %LPC%. The fixed Gerbv v2.13.0 binary at commit 16af535a6b3c8112d415cfaa2ac926de907581d5 ran on Ubuntu 22.04.3/Xorg.

- Steps to Reproduce:
  1. Export REPRO_1_bug_clear_in_clear.txt with gerbv -x png -w 500x500 -o target.png.
  2. Export REPRO_2_control_dark_polarity.txt and REPRO_3_control_macro_all_solid.txt with the same options; inspect the 2x2-inch rectangle in all three PNGs.

- Expected Behavior: The earlier 2x2-inch rectangle remains visible; the clear-polarity flash removes only its small declared octagonal region, leaving the rest of the rectangle and its island.

- Basis for Expected Behavior: The Gerber fixture first flashes a 2x2-inch dark rectangle. Its later %LPC% macro flash has a small octagonal outline near X0.25,Y0.25; polarity and primitive geometry limit the clear operation to that region. Both source-provided controls retain the rectangle when either the layer polarity or the macro clear primitive is changed.

- Actual Behavior: In the observed run, the target export exited 0 but its 500x500 PNG was entirely black: the earlier rectangle disappeared. Both control exports exited 0 and visibly retained the large rectangle. The target and control images were inspected and hashed.

- Affected Workflow and User Impact: The exported board artwork loses an entire large copper region instead of showing a local clearance, so this PNG cannot be trusted for inspection of that layer.

- Reproducibility: Consistently reproducible

### BUG-009: SVG export paints a clear-polarity cutout as an opaque black rectangle

- Environment and Preconditions:
  Gerbv v2.13.0 at commit 16af535a6b3c8112d415cfaa2ac926de907581d5, original installed build, on the Ubuntu/Xorg desktop. The input cutout-current.gbr draws a 10-by-10 mm dark rectangle followed by a concentric 4-by-4 mm clear rectangle. The package installer supplies ordinary inputs under /opt/swe-gui/fixtures/gerbv/. Copy an input to a writable scratch directory before editing it.

- Steps to Reproduce:
  1. Start /opt/swe-gui/bin/gerbv and open /opt/swe-gui/fixtures/gerbv/cutout-current.gbr, the exact retained 10-by-10 mm dark rectangle with a concentric 4-by-4 mm clear rectangle. Choose a writable output directory.
  2. Use the GUI SVG export command and save to qa-0028.svg; the archived run completed the save and downloaded the output.
  3. Inspect the saved SVG style and center rectangle alongside the exact input polarity commands.

- Expected Behavior:
  The clear center should be represented as removed artwork or an equivalent transparent cutout, rather than additional opaque colored artwork.

- Basis for Expected Behavior:
  The input explicitly changes to clear polarity before flashing the inner rectangle. The SVG can express removal/transparency; an opaque overlay changes the meaning of that cutout.

- Actual Behavior:
  The 622-byte SVG defines .c1{fill:rgb(0,0,0)} and uses it for the center rectangle x=-0.079,y=-0.079,width=0.157,height=0.157. There is no alpha, mask or clipping operation that makes this center transparent. The surrounding rectangle uses a separate colored fill.

- Affected Workflow and User Impact:
  The output encodes an opaque black center rather than a cutout. Compositing on a nonblack background would cover it; that compositing consequence follows from the SVG bytes, and no external SVG-viewer screenshot was captured.

- Reproducibility:
  Consistently reproducible

### BUG-010: Opening a file with an undefined aperture macro ends the Gerbv session after a fatal dialog

- Environment and Preconditions:
  Gerbv v2.13.0 at commit 16af535a6b3c8112d415cfaa2ac926de907581d5 on the recorded Ubuntu 22.04.3/Xorg desktop. The retained seven-line undefined-aperture.gbr references %ADD10MACRO75,*% without defining that macro. This is invalid-input recovery, not a claim that the target artwork is valid. The package installer supplies ordinary inputs under /opt/swe-gui/fixtures/gerbv/. Copy an input to a writable scratch directory before editing it.

- Steps to Reproduce:
  1. Start /opt/swe-gui/bin/gerbv and use Open to load /opt/swe-gui/fixtures/gerbv/undefined-aperture.gbr, the exact seven-line undefined-macro input.
  2. Observe the Fatal Error dialog for aperture->amacro NULL in simplify aperture macro.
  3. Dismiss the dialog and observe the Gerbv process/window closing.
  4. In a separate fresh session open /opt/swe-gui/fixtures/gerbv/ordinary-circle-control.gbr as the basic file-loading control; it loaded/exported normally in the archived observation. This is the same former valid-macro-control.gbr, renamed because it defines an ordinary circular aperture, not a macro.

- Expected Behavior:
  Reject the undefined macro with a diagnostic while keeping the viewer session available, rather than closing the application merely because one file cannot be read.

- Basis for Expected Behavior:
  A recoverable file-open validation error should not end the entire viewing session. The ordinary-file control establishes that the environment can load artwork; it is not a valid-macro-specific control.

- Actual Behavior:
  Opening the seven-line undefined-macro file produced a Fatal Error dialog: 'aperture->amacro NULL in simplify aperture macro'; the Gerbv process closed after dismissal.

- Affected Workflow and User Impact:
  The user loses the running viewer session after attempting to open this malformed file.

- Reproducibility:
  Consistently reproducible
