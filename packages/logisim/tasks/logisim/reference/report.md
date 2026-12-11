# Bug QA Report

## Basic Information

- Software Under Test: Logisim Evolution
- Software Version: v4.2.0dev, HEAD/b2fc1e3c, pinned commit b2fc1e3c35ca0a0d03c285b15a91e937330c3fa2
- Shared Test Environment: Ubuntu 22.04.3 LTS, x86_64, Xorg/GNOME and OpenJDK 21.0.13.0.3; component cases use the same pinned JAR with Java 21 on isolated Xvfb/X11 or the application interfaces specified in each report.

## Bug List

- Unicode fixture notation: The `\u` escapes below denote literal Unicode characters. Generate the exact label with `python3 -c 'print("\u4f60\u597d", end="")'`.

### BUG-001: Merge conflict Rename drops a saved custom subcircuit drawing

- Environment and Preconditions: In the pinned GUI, ENG008CustomAppearance.circ contains a saved Child custom appearance with two rectangles, an anchor and two ports. ENG008Targets.circ already has a Child circuit.

- Steps to Reproduce:
  1. Open ENG008Targets.circ and merge ENG008CustomAppearance.circ through the GUI.
  2. Select Child and choose Rename as Child_1 at the name-conflict prompt; complete the merge and save ENG008CustomMerge.circ.
  3. Inspect the renamed circuit's saved appearance against the source file and the destination's original Child.

- Expected Behavior: Renaming the imported circuit to resolve a merge conflict preserves its saved custom symbol drawing.

- Basis for Expected Behavior: The source file has explicit custom appearance geometry; Rename changes the circuit name, not the symbol definition.

- Actual Behavior: The merge lists Child_1, but the saved Child_1 has appearance=custom without any <appear> geometry. The source Child has two rectangles, anchor and ports. The original destination Child was present before merge; this check does not claim it retained custom geometry.

- Affected Workflow and User Impact: A custom symbol drawing is lost from the imported renamed subcircuit, while the circuit itself remains in the project.

- Reproducibility: Consistently reproducible

### BUG-002: Pin and anchor-only appearance moves reset after save and reopen

- Environment and Preconditions: In the pinned GUI, Child in ENG008Targets.circ uses Custom appearance. The target edit changes only pin and anchor positions, without adding a shape.

- Steps to Reproduce:
  1. Open Child's appearance editor and move the input pin from about (585,180) to (585,240), then move the anchor below its original line.
  2. Save as ENG008PinOnly.circ, reopen it, and inspect Child's appearance editor.
  3. For control, save a separate custom appearance containing a rectangle and reopen it.

- Expected Behavior: Saved pin and anchor positions remain at their edited locations after reopen.

- Basis for Expected Behavior: Save and reopen should preserve edits to a custom symbol; a rectangle added in the same editor is serialized and survives reopen.

- Actual Behavior: The edited pin and anchor are below the original line before save, but both return to the original line after reopen. ENG008PinOnly.circ has appearance=custom with no <appear> block. The shape-control file has an <appear> block and its rectangle reappears after reopen.

- Affected Workflow and User Impact: Pin and anchor layout changes made without a shape are lost on the next project load.

- Reproducibility: Consistently reproducible

### BUG-003: Moving RAM disconnects its memory-edit invalidation listener

- Environment and Preconditions: Pinned JAR; a circuit with a RAM component and initialized CircuitState. The attached RamMoveProbe.java drives real Circuit, RAM, CircuitMutation, and Swing event thread components; check level application component testing.

- Steps to Reproduce:
  1. Compile the attached RamMoveProbe.java against logisim-evolution.jar and run it with that JAR on the classpath in the desktop environment.
  2. Add RAM at (100,100), edit address 0 to 1 on the Swing event thread, and count ACTION_INVALIDATE events.
  3. Move the RAM with CircuitMutation.replace to (140,100), confirm retained memory contents, edit address 0 to 2 on the Swing event thread, and count events.
  4. Add and edit a fresh RAM in the same circuit as a control.

- Expected Behavior: Editing moved RAM emits an invalidation event for the moved component, as before the move and for a fresh RAM.

- Basis for Expected Behavior: The moved component retains state and contents; ACTION_INVALIDATE is the circuit update notification. Both controls emit the event on the same event thread.

- Actual Behavior: Before move: one event targeting original RAM. After move: same memory object, value changed to 2, zero events. Fresh RAM: one event.

- Affected Workflow and User Impact: Circuit consumers relying on RAM invalidation receive no notification after a RAM move and memory edit.

- Reproducibility: Consistently reproducible

### BUG-004: 74173 clear drives four-bit zeros on one-bit output pins

- Environment and Preconditions: On the pinned JAR, a real 74173 gate has four one-bit register entries set to 1, output enables active, and CLR on package pin 15. The attached FloatAndTtlProbe.java supplies pin values through an InstanceState and reads actual gate outputs; this is a component check. The driver uses a Proxy/Map InstanceState harness to pass pin inputs and collect values emitted by the real Ttl74173.propagateTtl method through setPort.

- Steps to Reproduce:
  1. Compile FloatAndTtlProbe.java against logisim-evolution.jar and run it with that JAR on the classpath.
  2. Observe the gate with CLR low as a hold control, then with CLR high for the clear action; compare Q1 and Q4 values and bit widths.

- Expected Behavior: Clear sets each Q output to a one-bit zero, preserving the one-bit width of each 74173 output pin.

- Basis for Expected Behavior: The 74173 has four separate one-bit Q outputs; the application's Ttl74173 declares one-bit register entries and Q ports. Clear changes their logic value, not their width.

- Actual Behavior: The hold control emits Q1=1 and Q4=1 at width 1. With CLR high, the real propagateTtl method emits Q1=0000 and Q4=0000 as four-bit Value objects through setPort. The four stored register entries also become four-bit zeros; a single-entry control clears to width 1. Connected wire width was not observed.

- Affected Workflow and User Impact: The 74173 component produces values wider than its declared one-bit outputs after clear.

- Reproducibility: Consistently reproducible

### BUG-005: Identical appearance lines fail the paste matching check

- Environment and Preconditions: On the pinned JAR, two canvas Line objects have identical endpoints (0,1) to (2,3) and default styling. The attached CanvasShapeProbe.java uses the real MatchingSet consulted by the appearance editor's paste-offset logic; identical Rectangles are the control.

- Steps to Reproduce:
  1. Compile CanvasShapeProbe.java against logisim-evolution.jar and run it with that JAR on the classpath.
  2. Compare the identical lines with matches(), then insert the first into MatchingSet and query contains() for the second; repeat with identical rectangles.

- Expected Behavior: Identical line objects compare equal and the appearance paste matching set recognizes the second as already present, as it does for identical rectangles.

- Basis for Expected Behavior: Equal endpoints and styling define the same drawing shape. AppearanceEditHandler.paste uses MatchingSet.contains to decide whether an incoming shape already occupies the canvas and needs a 10-pixel offset.

- Actual Behavior: The identical lines return matches=false and MatchingSet.contains=false; adding the second line grows the set to two, despite equal matching hash codes. Identical rectangles return contains=true and remain one set entry.

- Affected Workflow and User Impact: The appearance editor's paste precheck reports an identical line as absent, so its offset decision receives incorrect input. A full desktop paste and saved drawing were not observed in this component check.

- Reproducibility: Consistently reproducible

### BUG-006: PLA ROM logger crashes during clock discovery width query

- Environment and Preconditions: On the pinned JAR, PlaRomClockProbe.java creates a real PlaRom component with two outputs in a child circuit, adds that child as a subcircuit of main, and adds an ordinary Pin as a logger control. This is a GUI component check of the no-CircuitState width query used by clock discovery.

- Steps to Reproduce:
  1. Compile PlaRomClockProbe.java against logisim-evolution.jar and run it with that JAR on the classpath.
  2. The probe obtains each component's actual LoggableContract and calls getBitWidth(null), first on the Pin control and then on the PlaRom.

- Expected Behavior: The PLA ROM logger returns its configured two-bit output width without needing a CircuitState, as the ordinary Pin logger returns its one-bit width.

- Basis for Expected Behavior: The PlaRom attribute explicitly sets outputs=2, and the clock discovery width query has no CircuitState. Component width is a declared property available before simulation state exists.

- Actual Behavior: The Pin control returns width 1. The PlaRom logger throws NullPointerException: InstanceStateImpl.getData tries to call CircuitState.getData while circuitState is null; the stack passes through PlaRom.getPlaRomData and PlaRom$Logger.getBitWidth.

- Affected Workflow and User Impact: The clock discovery width query aborts for a child circuit containing PLA ROM.

- Reproducibility: Consistently reproducible

### BUG-007: Single-direction PortIO endpoints face opposite their FPGA mapping

- Environment and Preconditions: On the pinned JAR, PortIoDirectionProbe.java creates real four-bit PortIO components in OUTPUT, INPUT and INOUTSE modes and reads their circuit endpoints and FPGA mapping metadata. This is a component check.

- Steps to Reproduce:
  1. Compile PortIoDirectionProbe.java against logisim-evolution.jar and run it with that JAR on the classpath.
  2. For each mode, inspect the factory-created first endpoint's input/output flags and the real netlistComponent mapping counts.

- Expected Behavior: OUTPUT-to-board ports consume data from the circuit and expose an input endpoint; INPUT-from-board ports supply data to the circuit and expose an output endpoint.

- Basis for Expected Behavior: The PortIO mode labels and FPGA mapping counts define direction: OUTPUT has four board outputs and INPUT has four board inputs. A circuit endpoint must face the opposite side of that data transfer.

- Actual Behavior: OUTPUT mode maps four board outputs but its endpoint is output-only. INPUT mode maps four board inputs but its endpoint is input-only. The requested width is four in both cases; INOUTSE was constructed as a separate control.

- Affected Workflow and User Impact: Single-direction PortIO components present reversed circuit endpoint directions, which can make board outputs look like drivers and board inputs like sinks in downstream netlisting.

- Reproducibility: Consistently reproducible

### BUG-008: Verilog Shifter applies an extra one-bit shift when shifting by two

- Environment and Preconditions: Pinned JAR, eight-bit Shifter HDL generator and Icarus Verilog 11.0 on the same Linux guest. This is a component generation plus external HDL simulation check.

- Steps to Reproduce:
  1. Compile HdlProbe.java against logisim-evolution.jar and run it to generate shifter-verilog-body.v from ShifterHdlGeneratorFactory.
  2. Wrap that unedited body with the ports and stage-wire declarations in shifter-generated.v; compile it with shifter-tb.v using Icarus Verilog 11.0.
  3. Run the simulation for logical right (mode 2), dataA=0x7f, shiftAmount=2; compare the printed result with the shift operation and controls.

- Expected Behavior: 0x1f for the target case.

- Basis for Expected Behavior: An eight-bit logical right shift of 0x7f by two places is 0x1f; the HDL stage 0 must be bypassed when shiftAmount[0] is zero.

- Actual Behavior: The actual generated module compiled and returned 0x0f; shifter-verilog-sim.log records compile_exit=0 and sim_exit=0. The same generated module returned 0x7f for shift 0 and 0x3f for shift 1.

- Affected Workflow and User Impact: Verilog generated for a Shifter produces the wrong result for multi-bit shift amounts; a circuit exported to Verilog can disagree with the configured logical shift.

- Reproducibility: Consistently reproducible

### BUG-009: Generated Verilog Shifter uses the wrong stage-zero fill bit

- Environment and Preconditions: Pinned JAR, eight-bit Shifter Verilog generator and Icarus Verilog 11.0 on the same Linux guest. Arithmetic-right mode 3 and rotate-right mode 4 are variants of the same stage-zero fill selector path.

- Steps to Reproduce:
  1. Generate the unedited eight-bit Shifter Verilog body with HdlProbe.java and wrap it as shifter-generated.v.
  2. Compile with Icarus Verilog 11.0 and run arithmetic-right input 0x80, shiftAmount=1.
  3. Run rotate-right input 0x01, shiftAmount=0 and 1 with the same generated body.

- Expected Behavior: Arithmetic-right 0x80 by one yields 0xc0; rotate-right 0x01 by one yields 0x80.

- Basis for Expected Behavior: Arithmetic right shift replicates the sign bit; rotate right wraps the least significant bit into the most significant bit. These are separate variants of the stage-zero fill selector.

- Actual Behavior: Both fixtures compiled and simulated with exit 0. Arithmetic-right 0x80 by one returned 0x40 rather than 0xc0. Rotate-right 0x01 by one returned 0x00 rather than 0x80, while shift-zero control returned 0x01. The generated stage-zero fill selector chooses the wrong source bit/mode in both variants.

- Affected Workflow and User Impact: Verilog-exported arithmetic-right and rotate-right circuits compute wrong values when the first shift stage needs a fill bit. No physical FPGA board was measured.

- Reproducibility: Consistently reproducible

### BUG-010: VHDL arithmetic-right Shifter extends a low bit instead of the sign bit

- Environment and Preconditions: Pinned JAR, eight-bit Shifter HDL generator, VHDL arithmetic-right mode 3 and GHDL 1.0.0 on the same Linux guest. This is a component generation plus external HDL simulation check.

- Steps to Reproduce:
  1. Compile HdlProbe.java against logisim-evolution.jar and run it to generate shifter-vhdl-body.txt from ShifterHdlGeneratorFactory.
  2. Wrap that unedited body with the entity, mode constant and stage declarations in shifter-generated.vhd. Compile and elaborate it with shifter-vhdl-tb.vhd using GHDL 1.0.0.
  3. Simulate dataA=0x80 with shiftAmount 0, 1 and 2; compare the reported outputs.

- Expected Behavior: Arithmetic-right shifting signed eight-bit 0x80 by two produces 0xE0.

- Basis for Expected Behavior: Arithmetic right shift repeats the prior-stage most significant bit into newly vacant high bits; 0x80 has sign bit 1.

- Actual Behavior: GHDL compilation, elaboration and simulation all exited 0. Controls returned 0x80 for shift 0 and 0xC0 for shift 1. The target shift 2 returned 0x20; the generated stage 1 uses s_stage0Result(0) for sign fill.

- Affected Workflow and User Impact: VHDL generated for an arithmetic Shifter can turn a negative circuit value into a positive one at multi-bit shift amounts.

- Reproducibility: Consistently reproducible

### BUG-011: Removed simulation tree nodes keep receiving rename events

- Environment and Preconditions: On the pinned JAR, a real Swing SimulationTreeModel represents main with two mid instances, each holding three leaf instances. SimulationTreeProbe.java builds this project on the Swing event thread.

- Steps to Reproduce:
  1. Compile SimulationTreeProbe.java against logisim-evolution.jar and run it with that JAR on the classpath.
  2. Rename leaf and count treeNodesChanged events for leaf circuit nodes.
  3. Remove one mid subcircuit instance, confirm the root tree has one child, then rename leaf again and recount events.

- Expected Behavior: After removing one mid branch, its three leaf tree nodes are unreachable from the model root and should no longer receive rename notifications.

- Basis for Expected Behavior: Tree nodes removed from the live model should be detached as listeners. A rename callback for an unreachable node cannot update a current tree path and retains an obsolete observer.

- Actual Behavior: A live-node identity walk and listener capture found 15 distinct leaf-node callbacks on each rename. Before removal, 9 callback nodes were already unreachable from the root. After removing one mid branch, 12 of 15 callback nodes were unreachable; 6 total nodes were reachable. These are distinct stale nodes, not an assumption of one callback per live instance.

- Affected Workflow and User Impact: A rename after branch removal still dispatches callbacks to 12 unreachable leaf nodes, keeping obsolete observer paths active and spending update work on nodes outside the visible tree.

- Reproducibility: Consistently reproducible

### BUG-012: Copying an FPGA map retains the old board IO object

- Environment and Preconditions: Pinned JAR; a real two-bit PortIO component and a four-pin FPGA board IO object. FpgaReopenProbe.java exercises the actual MapComponent.copyMapFrom method with manually cloned board IO objects; it does not open FPGA Commander.

- Steps to Reproduce:
  1. Compile FpgaReopenProbe.java against logisim-evolution.jar and run it with that JAR.
  2. Map PortIO bit 1 to board PIN_1 and confirm old board IO is mapped.
  3. Manually clone the board IO, create a replacement MapComponent and call copyMapFrom; inspect the replacement map and both IO pin states.

- Expected Behavior: A copied mapping must either bind PIN_1 to the replacement board IO and mark that pin mapped, or drop the stale assignment instead of reporting PIN_1 while retaining the old IO reference.

- Basis for Expected Behavior: At the pin, MappableResourcesContainer.updateIoComponents clones board IO and updateMappableComponents copies existing MapComponent mappings. The post-pin bfb5a7bb3 fix passes the new IO list to copyMapFrom and rebinds the map. These source paths establish the component's intended consistency; they do not prove a full GUI refresh was exercised.

- Actual Behavior: The new map reports PIN_1 but still points to the old IO object. The old IO reports mapped and the new IO reports unmapped. Initial mapping returned true with old IO correctly mapped.

- Affected Workflow and User Impact: The copied component reports a PIN_1 assignment that is absent from the replacement board IO model. Any mapper workflow using that state risks losing an effective board assignment.

- Reproducibility: Consistently reproducible

### BUG-013: Changing PLA ROM contents leaves existing subcircuit states stale

- Environment and Preconditions: Pinned JAR; a real PLA ROM in a child circuit with two live instances in main. Its initial saved Contents sets input/AND cell (0,0) true. PlaRomStateProbe.java drives actual CircuitMutation and CircuitState objects.

- Steps to Reproduce:
  1. Compile PlaRomStateProbe.java against logisim-evolution.jar and run it with that JAR on the classpath.
  2. Confirm both existing PLA ROM states read cell (0,0) as true. Change the component Contents attribute to 0*10 with CircuitMutation.
  3. Read cell (0,0) again from both existing states and from a new root state using the same edited circuit.

- Expected Behavior: Both live states and the fresh state read the edited cell as false.

- Basis for Expected Behavior: The Contents attribute is the stored PLA ROM program; a mutation to that attribute should update the simulated program in each existing instance. A fresh state decodes the edited value as false.

- Actual Behavior: The saved attribute becomes 0*10 and the fresh state reads false, but both existing states continue to read true.

- Affected Workflow and User Impact: A running circuit can simulate the old PLA ROM table after its saved program is edited. The component check did not open a visible PLA ROM editor.

- Reproducibility: Consistently reproducible

### BUG-014: Generated Verilog inverted clock output remains stuck low

- Environment and Preconditions: Pinned JAR, real Clock HDL generator, Verilog output with highTicks=2, lowTicks=2 and phase=1, plus Icarus Verilog 11.0 on the same Linux guest. This is component HDL generation plus external simulation.

- Steps to Reproduce:
  1. Compile ClockHdlProbe.java against logisim-evolution.jar and run it to obtain clock-verilog-body.v from ClockHdlGeneratorFactory.
  2. Wrap the unedited body with the declarations in clock-generated.v; compile it with clock-tb.v using Icarus Verilog 11.0.
  3. Simulate 12 global-clock cycles with clockTick=1; compare the inverted buffer, derived output and clockBus[1].

- Expected Behavior: The inverted clock output samples its inverted buffer and changes with the derived clock.

- Basis for Expected Behavior: The generated circuit computes s_bufferRegs[1] as the complement of the derived clock; clockBus bit 1 is the defined inverted-derived output.

- Actual Behavior: The actual generated module compiles, but s_outputRegs[1] assigns itself. The buffer and derived output toggle, while clockBus[1] stays 0 for all 12 cycles, including cycles 4 and 12 with inverted buffer 1.

- Affected Workflow and User Impact: Exported Verilog circuits using the inverted derived-clock line receive no clock transitions.

- Reproducibility: Consistently reproducible

### BUG-015: Undo crashes after moving an open polyline vertex

- Environment and Preconditions: Pinned JAR; a real Drawing with a three-vertex Poly. PolyHandleProbe.java invokes the actual ModelMoveHandleAction; a Rectangle action is the control.

- Steps to Reproduce:
  1. Compile PolyHandleProbe.java against logisim-evolution.jar and run it with that JAR on the classpath.
  2. Move the open polyline vertex at (0,0) by (5,7) using ModelMoveHandleAction and inspect the action and gesture resulting handles.
  3. Invoke undo on that action; compare with the Rectangle move control.

- Expected Behavior: The action retains the moved handle and undo restores the original vertex without error.

- Basis for Expected Behavior: Undo needs the handle returned by the moved shape to find the edited vertex. The same action on a Rectangle returns that handle.

- Actual Behavior: The open polyline vertex moves to (5,7), but both resulting handle references are null. Undo throws NullPointerException in ModelMoveHandleAction.undoSub. The Rectangle control returns a non-null handle at (5,7).

- Affected Workflow and User Impact: A open polyline vertex edit cannot be undone through the drawing action because undo crashes. The visible appearance editor was not operated in this component check.

- Reproducibility: Consistently reproducible

### BUG-016: Mouse zoom jumps a scrolled appearance to the origin

- Environment and Preconditions: Pinned JAR; actual BasicZoomModel and CanvasPane on the Swing event thread with a 3000×3000 content area, 400×300 CanvasPane with measured 382×282 viewport extent, zoom 1.5 and viewport position (350,700). A minimal CanvasPaneContents adapter supplied the content.

- Steps to Reproduce:
  1. Create the stated CanvasPane and zoom model, measure its viewport extent as 382×282, scroll to (350,700), and place the cursor at (190,140) in the viewport.
  2. Call BasicZoomModel.setZoomFactor(1.6, MouseEvent) with the event sourced from the canvas content at the corresponding coordinate.
  3. Compare the viewport position and logical circuit point under the cursor before and after; repeat with cursor (80,60). Run direct setZoomFactor(1.6) as a control.

- Expected Behavior: Mouse zoom should keep the same logical circuit point under the cursor, within rounding error.

- Basis for Expected Behavior: Cursor-anchored zoom preserves the location the user is editing. The direct zoom control shows that the pane can preserve the point.

- Actual Behavior: Mouse zoom moved the viewport from (350,700) to (0,0). At cursor (190,140), the logical point shifted from (360,560) to (118.75,87.5); an off-center cursor also jumped to origin. Direct zoom moved to (386,756) with zero coordinate drift.

- Affected Workflow and User Impact: Zooming a scrolled circuit appearance with the mouse loses the editing location and forces users to navigate back.

- Reproducibility: Consistently reproducible

### BUG-017: Canvas painting repeatedly requests repaints for a mismatched bus

- Environment and Preconditions: Pinned JAR; real Project, Circuit, Frame, Canvas and CanvasPane; a wire connects Pins of widths 1 and 2. A RepaintManager records requests for the actual CanvasPane.

- Steps to Reproduce:
  1. Create two connected Pins with widths 1 and 2 using CircuitMutation, and confirm one width incompatibility.
  2. With the Frame showing, call Canvas.computeViewportContents and paint the viewport three times into a BufferedImage on the Swing event thread. Count CanvasPane dirty region requests.
  3. Repeat with both Pins width 1, and calibrate that a viewport repaint is counted on the CanvasPane.

- Expected Behavior: The mismatched bus should display a width error without queuing another repaint from the unchanged paint path.

- Basis for Expected Behavior: Rendering should not schedule itself again for an unchanged circuit; a stable mismatch must not create repaint churn.

- Actual Behavior: The width mismatch produced one exception. Direct viewport computation queued one repaint; each of three viewport paint passes queued exactly one CanvasPane dirty region. The matched-width control queued zero in both phases, and repaint calibration produced one counted request.

- Affected Workflow and User Impact: A mismatched bus can keep the canvas repainting and make circuit editing slow. This check measured repaint requests, not a sustained desktop frame-rate slowdown.

- Reproducibility: Consistently reproducible

### BUG-018: Test Vector cell values become nearly unreadable on a dark table background

- Environment and Preconditions: Pinned JAR; actual ValueTable.TableBody renderer with one cell containing 1; dark background #202020 and specified foreground #f0f0f0. A light #f0f0f0 background is the control.

- Steps to Reproduce:
  1. Create a ValueTable with one column and one row containing the value 1.
  2. Set the real table body background to #202020 and foreground to #f0f0f0, then paint it into a 100×30 bitmap on the Swing event thread.
  3. Inspect text pixels and compare with a second rendering using the light #f0f0f0 background.

- Expected Behavior: The cell value should use a foreground color with enough contrast against the dark panel background.

- Basis for Expected Behavior: The table foreground is set to #f0f0f0 and the value is required to be legible for Test Vector inspection.

- Actual Behavior: The value used 16 black pixels and zero #f0f0f0 text pixels on the dark background, making the 1 barely visible. The same black value was clear on the light control image.

- Affected Workflow and User Impact: Users inspecting Test Vector values under a dark theme can miss the displayed cell values.

- Reproducibility: Consistently reproducible

### BUG-019: VHDL importer rejects the valid `end entity;` closing form

- Environment and Preconditions: Pinned JAR; actual VhdlParser and a VHDL-2008 entity demo with two std_logic ports and a valid architecture. GHDL 1.0.0 supplies an external syntax check.

- Steps to Reproduce:
  1. Run VhdlParser.parse on demo with `end entity;` after its port list.
  2. Run the same parser on otherwise identical entity text ending `end demo;`, `end;`, or `end entity demo;`.
  3. Analyze demo-end-entity.vhd using `ghdl -a --std=08`.

- Expected Behavior: The parser should accept `end entity;` and expose entity demo with one input and one output.

- Basis for Expected Behavior: `end entity;` is a standard VHDL closing form; GHDL accepts the exact file, and the parser accepts equivalent endings.

- Actual Behavior: The pinned parser throws IllegalVhdlContentException saying the entity declaration cannot be found only for `end entity;`. All three control endings parse with one input and one output; GHDL analysis exits 0.

- Affected Workflow and User Impact: Valid VHDL using this closing form cannot be imported until the user rewrites the entity ending.

- Reproducibility: Consistently reproducible

### BUG-020: VHDL importer treats entity closing names as case-sensitive

- Environment and Preconditions: Pinned JAR; real VhdlParser, entity demo with one input and one output, and a closing `end DEMO;` with different capitalization. GHDL 1.0.0 is the syntax oracle.

- Steps to Reproduce:
  1. Parse the entity with a same-case `end demo;` closing clause as a control.
  2. Parse the otherwise identical entity with `end DEMO;`, then `end entity DeMo;`.
  3. Analyze demo-case-end.vhd with `ghdl -a --std=08`.

- Expected Behavior: Both closing names should match demo regardless of capitalization, and the parser should expose the entity ports.

- Basis for Expected Behavior: VHDL identifiers are case-insensitive; GHDL accepts the exact uppercase-ending file.

- Actual Behavior: The parser accepted `end demo;` but rejected both differently capitalized endings with “The entity declaration cannot be found”. GHDL analysis of `end DEMO;` exited 0.

- Affected Workflow and User Impact: Valid VHDL with case variations between opening and closing entity names cannot be imported without changing the source. The full import dialog was not run.

- Reproducibility: Consistently reproducible

### BUG-021: Failed command-line Test Vector run returns success exit status

- Environment and Preconditions: Pinned JAR; width64.circ identity circuit; an all-pass two-row Test Vector file and a valid file with one deliberately failed row.

- Steps to Reproduce:
  1. Run `java -jar logisim-evolution.jar --test-vector main valid64.txt width64.circ` and record its process exit status.
  2. Run the same command with vector-location.txt, whose second expected output is deliberately wrong.
  3. Compare the printed Passed/Failed totals with each shell exit status.

- Expected Behavior: The all-pass run should exit 0, while the run with one failed vector should exit nonzero.

- Basis for Expected Behavior: A command-line test runner needs a failing process status for scripts and CI to detect a failed test; the application itself reports a failure count.

- Actual Behavior: The control printed 2 passed, 0 failed and exited 0. The target printed 1 passed, 1 failed and “Error on test vector 2”, but also exited 0.

- Affected Workflow and User Impact: Shell scripts and CI jobs that check only process status treat a failing circuit test as successful.

- Reproducibility: Consistently reproducible

### BUG-022: Counter throws on the first clock edge from an unknown initial value

- Environment and Preconditions: Pinned JAR; real eight-bit Counter with unknown stored value, rising-edge trigger, enabled count up, clear and load inactive. A Proxy/Map InstanceState harness passes the port values to the actual component method.

- Steps to Reproduce:
  1. Create an eight-bit Counter and set its RegisterData value to eight unknown bits.
  2. Call Counter.propagate with clock high after its initial low clock state, enable high, clear low and load low.
  3. Compare with the same rising-edge call from a known-zero state and a no-edge unknown-state control.

- Expected Behavior: The component should represent the unknown count as an unknown or error Value and continue simulation without a Java exception.

- Basis for Expected Behavior: Unknown startup memory is a supported setting; Counter.propagate already has a branch that creates an error Value when the old count is not fully defined.

- Actual Behavior: Counter.propagate threw NullPointerException at Counter.java:657 because the null newVal was dereferenced for carry. The known-zero rising-edge control emitted 0000 0001 and carry 0.

- Affected Workflow and User Impact: A Counter beginning with an unknown value can abort its component propagation at the first enabled rising edge.

- Reproducibility: Consistently reproducible

### BUG-023: One-bit signed Comparator exports unsigned Verilog comparisons

- Environment and Preconditions: Pinned JAR; actual Comparator HDL generator configured with width 1 and signed mode. Icarus Verilog 11.0 compiles and simulates the generated body.

- Steps to Reproduce:
  1. Generate one-bit signed Comparator Verilog with ComparatorHdlGeneratorFactory and preserve the unedited body.
  2. Wrap it in a module with twosComplement=1 and compile with Icarus. Instantiate an unsigned twosComplement=0 control.
  3. Simulate A=1, B=0, then A=0, B=1; compare less and greater outputs.

- Expected Behavior: For one-bit two’s-complement values, 1 means −1. Thus signed 1 < 0 should assert less, while unsigned 1 > 0 should assert greater.

- Basis for Expected Behavior: The Comparator component exposes signed/unsigned mode; its real propagate method reverses the most significant bit comparison in signed mode, including width 1.

- Actual Behavior: The generated one-bit Verilog omitted twosComplement from both relational expressions. Signed A=1, B=0 returned less=0 greater=1 instead of less=1 greater=0. The unsigned control returned its expected less=0 greater=1. Reversed inputs showed the reciprocal signed error.

- Affected Workflow and User Impact: One-bit signed Comparator circuits exported to Verilog compare opposite to their simulated circuit semantics.

- Reproducibility: Consistently reproducible

### BUG-024: Canvas IME candidate popup appears far from the text caret

- Environment and Preconditions: Pinned Logisim GUI on Xvfb/X11 with twm, IBus Pinyin XIM and Java 21. The Text tool has an active canvas caret near (550,205); an XTerm in the same IME session is the control.

- Steps to Reproduce:
  1. Start IBus Pinyin in the X11 session and type nihao at an XTerm caret to check candidate popup placement.
  2. In the pinned Logisim GUI, select the Text tool, click the canvas near (550,205), activate Pinyin and type nihao.
  3. Observe the candidate popup, then press Space and inspect the committed canvas text.

- Expected Behavior: The Pinyin candidate popup follows the active canvas text caret so its choices can be inspected where text is entered.

- Basis for Expected Behavior: The same input method positions the XTerm popup beside its caret, and the GUI accepts committed Chinese text at the Logisim canvas caret. The popup position should correspond to that active text insertion point.

- Actual Behavior: The XTerm control popup appeared near its caret around (789,60). With the Logisim canvas caret around (550,205), its candidate popup appeared near the window's bottom-left at (0,811), more than 500 pixels from the caret. Space committed \u4f60\u597d into the canvas label.

- Affected Workflow and User Impact: Users composing CJK canvas labels must inspect and select candidates far from the text they are editing. Composition itself succeeded.

- Reproducibility: Consistently reproducible

### BUG-025: Moving subcircuit input Pins drops the same-project VHDL port map

- Environment and Preconditions: Pinned JAR and Java 21. A real Child circuit has Up and Down input Pins and Y output; Parent instantiates Child. The real Loader, CircuitMutation, Netlist and CircuitHdlGeneratorFactory are driven at component level.

- Steps to Reproduce:
  1. Generate Parent VHDL before editing Child and record its Child component declaration and port map.
  2. Move both Child input Pins with CircuitMutation in the same project; run DRC and generate Parent VHDL without restarting.
  3. Save and reopen the edited project, then regenerate Parent VHDL as a control.

- Expected Behavior: A valid same-project Pin move retains a complete Child declaration and maps its current Up, Down and Y ports in generated Parent VHDL.

- Basis for Expected Behavior: The unedited and saved/reopened forms of the same circuit pass DRC and produce complete three-port VHDL. Moving two Pins does not delete the ports or the Parent instance.

- Actual Behavior: Before the move, DRC returned zero and Parent VHDL mapped Down, Up and Y. After the move, DRC still returned zero, but generated Parent VHDL emitted an empty Child component declaration and no port map. After save/reopen, all three ports and their updated mapping returned.

- Affected Workflow and User Impact: Generating VHDL immediately after moving subcircuit Pins can produce an incomplete Parent description until the project is reopened.

- Reproducibility: Consistently reproducible

### BUG-026: FPGA annotation of a loaded circuit library loses its Pin labels on host reopen

- Environment and Preconditions: Pinned desktop GUI; an external .circ library contains Child with unlabeled input and output Pins, and a separate host project places that Child. An editable single-project Child is the annotation control.

- Steps to Reproduce:
  1. Load the external .circ library into a new host and place its Child circuit.
  2. Run FPGA Commander Annotate, save the host, close the application and reopen that saved host.
  3. Inspect the loaded Child's input Pin Label and compare it with the host instance label and an editable Child control.

- Expected Behavior: If FPGA Commander reports annotation of loaded-library Pins, the required labels should survive saving and reopening the host, or the command should clearly require editing the library source.

- Basis for Expected Behavior: The command logs annotation for the library Pins while the editable control receives persistent labels. A host save cannot silently make a reported annotation disappear from the loaded circuit used for HDL checks.

- Actual Behavior: Commander logged Child/Input_1 and Child/Output_1, plus two SEVERE warnings about annotating a library circuit. The host's Child_1 instance label survived save/reopen, but the external library file retained blank Pin labels; on reopening the host, the Child input Pin again showed Label as Required for HDL.

- Affected Workflow and User Impact: The loaded-library circuit remains unlabeled after a reported annotation, so the required Pin labels must be fixed in the library source rather than by saving the host.

- Reproducibility: Consistently reproducible

### BUG-027: Undo clears annotated Pin labels but Commander skips reannotation

- Environment and Preconditions: Pinned desktop GUI with an editable circuit containing an unlabeled input and output Pin; FPGA Commander remains open during annotation and Undo.

- Steps to Reproduce:
  1. Open FPGA Commander and press Annotate; verify it assigns Input_1 and Output_1.
  2. Focus the main canvas and send Ctrl+Z twice, clearing both Pin labels.
  3. Press Annotate again in the same Commander session and inspect its log and Pin labels.

- Expected Behavior: After Undo removes both labels, Annotate should assign the required labels again.

- Basis for Expected Behavior: The first Annotate successfully labels the same Pins; Undo visibly returns them to the unlabeled state that required annotation initially.

- Actual Behavior: The first Annotate logged both label assignments. Two Undo actions visibly cleared both labels. The second Annotate logged Nothing to do and Annotation done while both Pin labels stayed blank.

- Affected Workflow and User Impact: After undoing annotation, the user cannot restore required HDL labels through the same Commander Annotate command in that session.

- Reproducibility: Consistently reproducible

### BUG-028: Deleted Buzzer components continue emitting their previous tones

- Environment and Preconditions: Pinned JAR and Java 21; real Buzzer components in CircuitState with 440 Hz and 660 Hz inputs, enable=1 and 25%-range volume. A test PulseAudio null-sink monitor records the actual Java audio output.

- Steps to Reproduce:
  1. Start one 440 Hz Buzzer and record its audible monitor tone; separately check a 660 Hz Buzzer, then run both together.
  2. Remove the 440 Hz component through real CircuitMutation while the 660 Hz component remains, and record the monitor.
  3. Remove the remaining component, confirm both CircuitState data entries are null, record the monitor again, then exit Java.

- Expected Behavior: A removed Buzzer stops contributing its frequency to the audio output; after all Buzzers are removed, output becomes silent without exiting the application.

- Basis for Expected Behavior: A Buzzer has no active circuit component or state after removal. The working single-tone controls identify each frequency, and audio should reflect the components still present.

- Actual Behavior: The single 440 Hz control recorded RMS 5838 and Fourier amplitude 8256. After removing the 440 Hz component, its amplitude remained 8256 alongside 660 Hz at t=15 s. After removing both components and observing null CircuitState data, both tones still had amplitude 8256 at t=18 s. Audio ceased when Java exited.

- Affected Workflow and User Impact: A removed Buzzer can continue making sound throughout the remaining application session, including when no Buzzer remains in the circuit.

- Reproducibility: Consistently reproducible

### BUG-029: Pin Assignment zoom moves its slider and actions off the 1280-pixel display

- Environment and Preconditions:
  Fixed Java 21 GUI under a 1280 x 900 Xvfb display without a window manager. The ordinary circuit contains an INPUT pin wired to an OUTPUT pin and selects the built-in ALCHITRY_AU_IO board. No external board definition or physical FPGA was used. For a packaged replay, copy /opt/swe-gui/fixtures/logisim/boardmap-sample.circ to a writable working directory and open it with /opt/swe-gui/bin/logisim.

- Steps to Reproduce:

  1. Opened the archived boardmap-sample.circ in the fixed Java 21 GUI on the 1280x900 Xvfb screen. The main circuit has a labeled INPUT wired to a labeled OUTPUT; the saved boardmap selects ALCHITRY_AU_IO.
  2. Opened FPGA > FPGA Commander, selected target board ALCHITRY_AU_IO and action Generate HDL only, then clicked Execute. Circuit main passed DRC and the Pin Assignment dialog displayed /INPUT#0 and /OUTPUT#0 as unmapped components.
  3. At initial 1.0x mapping zoom, the slider and part of the right-hand action area were visible. Increased the mapping zoom by clicking the visible slider near screen coordinate (1240,645), keeping the same circuit, board and display, then compared the before/after screenshots.

- Expected Behavior:
  Increasing view zoom should leave zoom and action controls within the usable display area.

- Basis for Expected Behavior:
  The slider is visible before the zoom action and moves offscreen afterward on the same display.

- Actual Behavior:
  The mapping dialog already extended beyond the right display edge at 1.0x; increasing zoom enlarged its content and moved the zoom slider and right-hand controls beyond the 1280-pixel screen edge.

- Affected Workflow and User Impact:
  The mapping workflow loses visible access to the zoom slider and right-hand actions.

- Reproducibility:
  Consistently reproducible
