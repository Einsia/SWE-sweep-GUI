# Bug QA Report

## Basic Information

- Software Under Test: Qalculate Qt
- Software Version: 5.3.0; pinned source commit 46a979c19cd4892ca4c060ef5f98a142430966ce; installed build
- Shared Test Environment: Pinned source commit 46a979c19cd4892ca4c060ef5f98a142430966ce; Ubuntu 22.04 LTS x86_64, GNOME/Xorg 1920x1080, en_US.UTF-8, Qt 5.15.3. Reports specify their observation scope. Verification commands used TZ=UTC.

## Bug List

### BUG-001: Selecting Square leaves Cube values in the Plot editor

- Environment and Preconditions:
  Qalculate Qt 5.3.0, fixed source commit 46a979c19cd4892ca4c060ef5f98a142430966ce, on Ubuntu 22.04.3/Xorg. The Plot Data tab contains Square/x^2 and Cube/x^3.
- Steps to Reproduce:
  1. In the original Plot Data tab, add Square with expression x^2; the saved row and edit fields both show Square/x^2.
  2. Add Cube with expression x^3; both rows remain visible, and the Cube row and edit fields show Cube/x^3.
  3. Select the Square row and confirm that its highlight is visible.
  4. Compare the highlighted Square/x^2 row with the Title and Expression fields without applying or saving an edit.
- Expected Behavior:
  The Title and Expression fields show Square and x^2 for the selected row.
- Basis for Expected Behavior:
  The fields edit the selected Plot entry. Issue #210 describes this row-selection mismatch, and fixed-pin src/plotdialog.cpp lines 118 and 650-652 connect selection changes but do not reload the selected row's fields. Source context supports this expectation; the saved GUI images establish the bounded observation.
- Actual Behavior:
  The Square/x^2 row is highlighted while Title remains Cube and Expression remains x^3; the list still shows distinct Square/x^2 and Cube/x^3 rows. At entry creation, row-1.png shows matching Square/x^2 fields, and row-2.png shows matching Cube/x^3 fields. Those controls do not demonstrate a successful refresh after switching back. The screenshots do not establish keyboard focus ownership or an incorrect Apply/save operation.
- Affected Workflow and User Impact:
  The selected Plot row cannot be inspected through matching Title and Expression fields in the observed state, making the row editor misleading. No wrong edit, saved change, plot output error, or data loss was demonstrated.
- Reproducibility:
  Consistently reproducible

### BUG-002: Editing a unit modifier leaves the previous live result visible

- Environment and Preconditions:
  Qalculate Qt 5.3.0 on Ubuntu 22.04.3, Xorg, with live calculation active and the expression field focused.
- Steps to Reproduce:
  1. Enter 500 minute to -hour directly and note the live result, approximately 8.333333333 h.
  2. Replace the expression with 500 minute to hour and note its live result, 8 h + 20 min.
  3. Insert a minus immediately before hour, leaving 500 minute to -hour in the expression field.
- Expected Behavior:
  The live result updates to the result obtained by entering 500 minute to -hour directly, approximately 8.333333333 h.
- Basis for Expected Behavior:
  Live calculation should reflect the expression currently shown; the direct entry of the identical final expression supplies a working comparison.
- Actual Behavior:
  The edited field reads 500 minute to -hour, but the live result remains 8 h + 20 min from the preceding 500 minute to hour expression. Direct entry of the final text displayed approximately 8.333333333 h.
- Affected Workflow and User Impact:
  While editing a unit modifier, a user can read a stale conversion result until recalculation is forced.
- Reproducibility:
  Consistently reproducible

### BUG-003: Typing an integral lower bound closes Qalculate Qt

- Environment and Preconditions:
  Qalculate Qt 5.3.0 on Ubuntu 22.04.3, Xorg, with live calculation active. The complete integral(tanh(5x^2)*x,0,1) is accepted as a control.
- Steps to Reproduce:
  1. Enter integral(tanh(5x^2)*x,0,1) and observe the live result, approximately 0.4306898218.
  2. Replace it and type the same expression incrementally through the lower-bound prefix integral(tanh(5x^2)*x,0.
- Expected Behavior:
  The partial lower bound remains editable and the calculator stays open until the expression is complete.
- Basis for Expected Behavior:
  An incomplete expression is a normal intermediate state during typing; the complete expression succeeds in the same GUI.
- Actual Behavior:
  At the recorded lower-bound prefix, the Qalculate process disappeared. The following desktop capture contains no calculator window; the complete control had displayed approximately 0.4306898218.
- Affected Workflow and User Impact:
  The calculator closes while the user is still entering an integral bound, interrupting that calculation.
- Reproducibility:
  Consistently reproducible

### BUG-004: Incomplete conversion suffix shows an unrelated numeric-unit result

- Environment and Preconditions:
  Qalculate Qt 5.3.0 on Ubuntu 22.04.3, Xorg, with live calculation active in the GUI expression field.
- Steps to Reproduce:
  1. Enter the complete conversion 1 m to cm and observe 100 cm.
  2. Replace the destination with an incomplete to suffix, leaving 1 m to in the field.
- Expected Behavior:
  The incomplete conversion suffix does not present a valid converted result until a destination is supplied.
- Basis for Expected Behavior:
  The complete conversion to cm produces 100 cm; the incomplete to suffix has no destination unit from which a conversion result could be determined.
- Actual Behavior:
  The unfinished 1 m to expression displays a green numeric-unit result, 1 t*B*m, instead of withholding a result. The complete control displays 100 cm.
- Affected Workflow and User Impact:
  A partially typed conversion can look valid while showing an unrelated unit result. The separately examined where suffix is outside this positive finding.
- Reproducibility:
  Consistently reproducible

### BUG-005: Unit completion list covers the live result in a 600-pixel window

- Environment and Preconditions:
  Qalculate Qt 5.3.0 on the pinned Ubuntu 22.04.3/Xorg desktop, in a 600 x 650 pixel application window with live calculation and unit completion enabled.
- Steps to Reproduce:
  1. Enter 1 m to cm, press Escape to dismiss completion, and observe the unobscured live result 100 cm.
  2. Replace the expression with 1 m to c and wait for the unit-completion list.
  3. Observe the result area while the list is open, then press Escape and compare the same area.
- Expected Behavior:
  The live result remains readable while the completion list is open.
- Basis for Expected Behavior:
  The application shows a live conversion result beside the expression. The saved issue #211 describes users reading this instant result without adding a history entry and identifies the popup covering it.
- Actual Behavior:
  The completion list covers most of the live result for 1 m to c. Pressing Escape dismisses the list and reveals the calculated value, approximately 0.000000003335640952 s*c. The complete 1 m to cm control showed 100 cm without a popup.
- Affected Workflow and User Impact:
  At the observed narrow width, a user editing a conversion cannot read its live result until dismissing completion. No history entry was needed in this check.
- Reproducibility:
  Consistently reproducible

### BUG-006: Fresh profile displays power-of-ten notation while E-notation is enabled

- Environment and Preconditions:
  Qalculate Qt 5.3.0 on the pinned Ubuntu 22.04.3/Xorg desktop, launched as a new instance with empty, isolated XDG_CONFIG_HOME and XDG_DATA_HOME directories. The Numbers & Operators preference initially shows Use E-notation instead of 10^n checked.
- Steps to Reproduce:
  1. Launch the pinned application with the empty configuration directories and enter q_e to C.
  2. Observe the live result, then open Preferences > Numbers & Operators and inspect Use E-notation instead of 10^n.
  3. Uncheck and then recheck that option, close Preferences, and enter q_e to C again in the same instance.
  4. Compare the two visible result formats.
- Expected Behavior:
  When Use E-notation instead of 10^n is checked, the first result uses e-notation, just as the result does after the option is toggled off and back on.
- Basis for Expected Behavior:
  The visible Numbers & Operators checkbox explicitly names the intended format. Issue #209 describes a clean-install mismatch between the initially checked option and power-of-ten output.
- Actual Behavior:
  On first launch the checkbox was checked, but q_e to C displayed 1.602 176 634 × 10^-19 C. After unchecking and rechecking the option, the same expression displayed 1.602 176 634e-19 C.
- Affected Workflow and User Impact:
  A new profile initially renders scientific values in a format that contradicts the selected preference until the user manually cycles it.
- Reproducibility:
  Consistently reproducible

### BUG-007: English-first LANGUAGE selects a Dutch keypad title

- Environment and Preconditions:
  Qalculate Qt 5.3.0 on the pinned Ubuntu 22.04.3/Xorg desktop, with the shipped Dutch translation catalog present. Three separate new GUI instances have empty isolated XDG_CONFIG_HOME directories, LANG=en_US.UTF-8, and respectively LANGUAGE=en:nl, nl, and en.
- Steps to Reproduce:
  1. Launch a new pinned GUI instance with LANGUAGE=en:nl and inspect its keypad title.
  2. Launch another isolated instance with LANGUAGE=nl and inspect the same title.
  3. Launch a third isolated instance with LANGUAGE=en and compare the same title.
- Expected Behavior:
  The English-first en:nl instance displays the English keypad title, as the English-only instance does.
- Basis for Expected Behavior:
  The saved repair commit for this claim states that LANGUAGE=en:nl requests English first and should use the supported English interface before Dutch fallback. The English-only control demonstrates the application has that interface.
- Actual Behavior:
  The en:nl window displayed the Dutch title Numerieke toetsen (Algemeen), matching the nl control. The en control displayed Keypad (General).
- Affected Workflow and User Impact:
  Users who prefer English but list Dutch as a fallback see a Dutch keypad title even though the English title is available. Other visible interface text remained English in the captured windows.
- Reproducibility:
  Consistently reproducible

### BUG-008: Closing a minimized window loses the General keypad on restart

- Environment and Preconditions:
  Qalculate Qt 5.3.0 on the pinned Ubuntu 22.04.3 GNOME/Xorg desktop. A writable isolated configuration profile starts with the General keypad visible. A second clean profile supplies a visible-window close control.
- Steps to Reproduce:
  1. Confirm that the General keypad is visible in the first profile.
  2. Minimize that application window with the window manager and close the minimized window through the window-manager close action.
  3. Relaunch the pinned application with the same configuration profile and inspect the keypad area.
  4. In the second profile, close the window while it is visible, relaunch with that profile, and compare the keypad area.
- Expected Behavior:
  The selected General keypad remains visible after a normal window-manager close and relaunch, whether the window was minimized or visible.
- Basis for Expected Behavior:
  The application presents General as a user-selected keypad state. Issue #261 reports that closing while visible preserves it and closing while minimized does not.
- Actual Behavior:
  The first profile showed the General keypad before minimize and close. On relaunch, the entire keypad area was absent. The separate visible-close control retained the General keypad across its relaunch.
- Affected Workflow and User Impact:
  Users who close the calculator while minimized lose their keypad layout on the next launch and must restore it manually.
- Reproducibility:
  Consistently reproducible

### BUG-009: A doubled space is lost when counting a 50-character string

- Environment and Preconditions:
  Qalculate Qt 5.3.0 from fixed commit 46a979c19cd4892ca4c060ef5f98a142430966ce, installed on the Ubuntu 22.04 GNOME/Xorg desktop; the application binary SHA-256 is 29a509905c59bbfdd9ab63fecbfed4003af8d4318f0bc7fa4b850793ada1c49d. The target string contains two consecutive spaces between Humming and Mario and 50 Unicode codepoints including its two flower characters.
- Steps to Reproduce:
  1. Paste len("✿ Daisy and Baby Daisy Humming  Mario Kart World ✿") into the expression editor and read the live result; preserve both spaces.
  2. Remove one of the adjacent spaces, leaving a 49-codepoint control, and evaluate len() again.
  3. Evaluate len() on a distinct 50-character ASCII string as a length-50 control.
  4. Compare the three exact expressions with the fixed-build qalc supported interface.
- Expected Behavior:
  len() returns 50 for the unchanged 50-codepoint string; removing one space returns 49.
- Basis for Expected Behavior:
  The literal contains 50 Unicode codepoints when both adjacent spaces are retained. The application's len() function measures string length; the independent ASCII length-50 control returns 50.
- Actual Behavior:
  The fixed Qt GUI and qalc both returned 49 for the exact 50-codepoint target. The one-space 49-codepoint control also returned 49, while the distinct 50-character ASCII control returned 50. The GUI Number Bases pane displayed decimal 49 for the target's numeric result.
- Affected Workflow and User Impact:
  String-length calculations can undercount input containing consecutive spaces, so downstream calculations using that length receive an incorrect number.
- Reproducibility:
  Consistently reproducible

### BUG-010: Invoking an accepted self-recursive function exits the calculator process

- Environment and Preconditions:
  Qalculate Qt fixed commit 46a979c19cd4892ca4c060ef5f98a142430966ce on the Ubuntu desktop. On the fixed-pin GUI in an isolated session, defined accepted self-calling f1(x)=f1(x) and terminating g1(x)=x+1. Invoked g1(1), observed 2 with PID 80346 alive, then invoked f1(1), waited five seconds, and checked the screenshot and exact PID again.

- Steps to Reproduce:

  1. In the fixed application fresh profile, define f1(x)=f1(x) and g1(x)=x+1 through the function editor.
  2. Evaluate g1(1) and confirm result 2 with the application PID still alive.
  3. Evaluate f1(1), wait five seconds, and inspect the window and the same PID.

- Expected Behavior:
  Recursive evaluation should report an error or remain recoverable rather than terminate the application.

- Basis for Expected Behavior:
  The application accepts the function definition; a terminating function in the same fresh profile evaluates successfully.

- Actual Behavior:
  The control g1(1) returned 2. After f1(1), the Fresh0102 window was absent in the captured desktop and PID 80346 no longer existed. The evidence supports process exit during this bounded invocation.

- Affected Workflow and User Impact:
  The calculator window and process disappear during evaluation, interrupting the active session.

- Reproducibility:
  Consistently reproducible

### BUG-011: Copy unformatted ASCII without units retains a leading currency symbol

- Environment and Preconditions:
  Qalculate Qt fixed commit 46a979c19cd4892ca4c060ef5f98a142430966ce on the Ubuntu desktop. In the fixed-pin GUI, enable Units & Currencies > Copy unformatted ASCII without units. Evaluated 5 USD, whose result rendered with a leading euro symbol, and 5 m, whose result had a trailing unit. Used each history result's Copy unformatted ASCII action and read the clipboard; also used formatted Copy on the currency result.

- Steps to Reproduce:

  1. Use separately unused configuration and data directories to avoid saved settings and cached exchange rates: env LC_ALL=C.UTF-8 LANG=en_US.UTF-8 LANGUAGE=en_US XDG_CONFIG_HOME=/home/qa/work/qalculate-0105-config XDG_DATA_HOME=/home/qa/work/qalculate-0105-data /opt/swe-gui/bin/qalculateqt -n --title CopyCurrency .
  2. Decline exchange-rate update prompts and disable Exchange rates updates, leaving the bundled rate table. Keep Optimal units and Abbreviate names enabled, and enable Units & Currencies > Copy unformatted ASCII without units.
  3. Evaluate 5 m and invoke the history result Copy unformatted ASCII command; inspect the clipboard.
  4. Evaluate 5 USD. Confirm that the visible result begins with the euro symbol before using the same copy action; the failure oracle is retained leading currency under Without units. If this display precondition is absent, this exact branch has not been reached.
  5. Read the clipboard and compare formatted Copy for the same currency result. Compare symbol retention, not a fixed converted numerical amount.

- Expected Behavior:
  Copy unformatted ASCII should omit units when the Without units preference is enabled.

- Basis for Expected Behavior:
  The preference explicitly names unit removal; the same command copies the suffix-unit control 5 m as 5.

- Actual Behavior:
  The 5 m control copied exactly '5'. With the session's exchange rate, the currency-first result copied exactly '€4.548762737' with Copy unformatted ASCII, retaining the leading currency symbol; formatted Copy produced '€4.548 762 737'. The failure is the retained leading currency symbol. The bundled offline USD rate is 1.0730; the resulting converted amount can differ from this observed value.

- Affected Workflow and User Impact:
  The resulting clipboard text still contains a unit symbol despite the selected unit-free export option.

- Reproducibility:
  Consistently reproducible

### BUG-012: Launching with an expression file leaves a black high-CPU window at five seconds

- Environment and Preconditions:
  Qalculate Qt fixed commit 46a979c19cd4892ca4c060ef5f98a142430966ce on the Ubuntu desktop. Launch fixed GUI --file with exact two-line UTF-8 1+1\n2+2\n target in a disposable profile; compare one-line 1+1\n via the same route and fresh direct GUI entry of 1+1. Bound each file observation to five seconds.

- Steps to Reproduce:

  1. Create UTF-8 expression files containing 1+1 followed by a newline, and 1+1 followed by a newline then 2+2 and a newline.
  2. Launch the fixed Qt GUI with --file for each file in disposable profiles.
  3. After five seconds capture the window and process CPU; compare a fresh GUI with direct 1+1 entry.

- Expected Behavior:
  The documented --file route should load the simple expression and display a usable calculator window.

- Basis for Expected Behavior:
  Both inputs contain valid expressions, and direct GUI entry of 1+1 returns 2 promptly.

- Actual Behavior:
  Both file launches showed a black content area and consumed about 99% CPU after five seconds; the corresponding PIDs remained running until stopped. Fresh direct GUI entry produced 2 with low CPU and a responsive window. The failure affects the documented file route, but the one-line control also fails, so it is not specific to the second expression.

- Affected Workflow and User Impact:
  The tested file-input route does not display the requested calculations during the observation interval.

- Reproducibility:
  Consistently reproducible

### BUG-013: Microchip 24-bit conversion displays incompatible values for input one

- Environment and Preconditions:
  Qalculate Qt fixed commit 46a979c19cd4892ca4c060ef5f98a142430966ce on the Ubuntu desktop. Opened the pinned GUI's Floating Point Conversion dialog with value 1 and switched among Standard, Extended and Microchip 24-bit formats.

- Steps to Reproduce:

  1. Open Floating Point Conversion with input value 1.
  2. Inspect Standard 32-bit, then switch through Extended and Microchip formats.
  3. Select Microchip 24-bit and compare the decimal and reconstructed floating-point fields.

- Expected Behavior:
  The decimal and reconstructed floating-point representations of one conversion should agree.

- Basis for Expected Behavior:
  The Standard 32-bit control shows 1 and 1 × 2^0, while 1 × 2^127 cannot equal 1.

- Actual Behavior:
  For input 1, Standard 32-bit showed the internally consistent 1 x 2^0 and decimal 1. Microchip 24-bit displayed decimal 1 but its separate reconstructed floating-point field said 1 x 2^127. These fields are mathematically inconsistent for the same conversion. The source review binds this to the fixed-pin Microchip sign/exponent layout; no separate claim is made about decoding the hexadecimal value or every extended-format input.

- Affected Workflow and User Impact:
  Two visible fields in the same conversion dialog give mathematically different values, making the reconstructed value misleading.

- Reproducibility:
  Consistently reproducible

### BUG-014: Double-clicking a grouped numeric result reinserts text that evaluates as a vector

- Environment and Preconditions:
  Qalculate Qt fixed commit 46a979c19cd4892ca4c060ef5f98a142430966ce on the Ubuntu desktop. In fixed-pin Fresh0135US, used the earlier 1234 history row whose numeric result visibly displayed 1,234 with Ignore comma in numbers disabled. Double-clicked that result to insert its displayed text, then evaluated it. Compared direct 1234 entry and the same row's Insert Value context action; inspected Standard versus Local digit grouping.

- Steps to Reproduce:

  1. Launch a separately unused profile with env LC_ALL=en_US.UTF-8 LANG=en_US.UTF-8 LANGUAGE=en_US XDG_CONFIG_HOME=/home/qa/work/qalculate-0135-us /opt/swe-gui/bin/qalculateqt -n --title Fresh0135US . The delivered provisioning generates en_US.UTF-8. Disable Ignore comma in numbers and select Local digit grouping so numeric1234 appears as1,234 in history.
  2. Double-click that numeric result and evaluate the inserted 1,234.
  3. Compare direct 1234 entry and the same history row Insert Value action, which inserts answer(1).

- Expected Behavior:
  Reinserting a displayed numeric result should preserve its value.

- Basis for Expected Behavior:
  Direct 1234 entry and the same history row Insert Value command both retain scalar 1234.

- Actual Behavior:
  The original 1234 row showed numeric 1,234. Double-click inserted literal 1,234; evaluating that text produced the two-element vector [1 234] rather than 1234. Direct 1234 returned numeric 1234, and Insert Value inserted answer(1), which also returned numeric 1234.

- Affected Workflow and User Impact:
  Reusing a numeric history result changes its mathematical value and type from scalar 1234 to a two-element vector.

- Reproducibility:
  Consistently reproducible

### BUG-015: Toggling the top bit yields minus 128 with binary two’s complement disabled

- Environment and Preconditions:
  Qalculate Qt fixed commit 46a979c19cd4892ca4c060ef5f98a142430966ce on the Ubuntu desktop. On the pinned desktop GUI in Number Bases, set Binary bits to 8, uncheck binary two's-complement input and output, enter 0, then click bit 7. Directly enter 128 as a numeric control. Enable binary two's-complement input, reset to 0 and click bit 7 again.

- Steps to Reproduce:

  1. Open Number Bases, choose 8 binary bits, and disable binary two’s-complement input and output.
  2. Enter 0 and click bit 7; inspect the input and decimal result.
  3. Compare direct entry of 128, then enable two’s-complement input, reset to 0, and click bit 7 again.

- Expected Behavior:
  With binary two’s-complement input/output disabled, the 8-bit top bit should represent positive 128.

- Basis for Expected Behavior:
  Direct entry of 128 produces binary 1000 0000, and enabling the signed input option provides the expected negative control.

- Actual Behavior:
  With both two's-complement options off, clicking bit 7 changed the input and decimal result from 0 to -128; direct numeric entry of 128 displayed 128 and binary 1000 0000. Enabling two's-complement input and repeating the bit toggle also yielded -128. The disabled-mode target meets the frozen signed-result oracle, while the enabled-mode control confirms the signed interpretation.

- Affected Workflow and User Impact:
  The bit editor changes an unsigned high-bit selection into a negative numeric value despite both binary signed interpretation options being off.

- Reproducibility:
  Consistently reproducible
