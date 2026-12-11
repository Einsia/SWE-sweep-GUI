# Bug QA Report

## Basic Information

- Software Under Test: OpenModelica
- Software Version: Pinned commit 85dbf75b79c578479f423867cfe6836a5848b5f7; observed omc 85dbf75-cmake
- Shared Test Environment: Ubuntu 22.04, Linux 5.15.0-100-generic, x86_64, GNOME/Xorg 1920x1080; OMEdit command locale en_US.UTF-8. Guest system timezone Asia/Hong_Kong (+08:00 observed); GNOME session timezone unknown. Qt 5.15.3, GCC 11.2.0, libxml2 2.9.13. New fixed-pin checks also used Ubuntu 22.04.5 Xvfb/software GL or the pinned omc interface; each report names its actual path.

## Bug List

### BUG-001: Selecting Modelica 4.0.0 in Welcome loads 4.1.0

- Environment and Preconditions:
  OMEdit at the pinned build, with Modelica 4.0.0+maint.om and 4.1.0+maint.om installed locally and 'Load latest Modelica version on startup' disabled.

- Steps to Reproduce:
  1. Install both Modelica library versions and disable automatic latest-version loading in OMEdit Options > Libraries.
  2. Restart OMEdit. In Welcome > System Libraries > Modelica, select the displayed 4.0.0 entry.
  3. Inspect the loaded Modelica item in the Libraries Browser and its path tooltip.

- Expected Behavior:
  The selected Modelica 4.0.0 library should load, and the browser path should identify 4.0.0.

- Basis for Expected Behavior:
  The Welcome menu explicitly offers the installed 4.0.0 and 4.1.0 versions as separate selections; the choice identifies which library the user requested.

- Actual Behavior:
  After selecting 4.0.0, the Libraries Browser tooltip identified /home/qa/.openmodelica/libraries/Modelica 4.1.0+maint.om/package.mo. The 4.0.0 files remained installed and selectable. In the same workflow, explicitly choosing 4.1.0 loaded 4.1.0 as a normal control.

- Affected Workflow and User Impact:
  The Welcome workflow did not let the user inspect or edit against the selected older 4.0.0 library in this check.

- Reproducibility:
  Consistently reproducible

### BUG-002: A conditional icon graphic remains visible when its condition is false

- Environment and Preconditions:
  Pinned OMEdit on Ubuntu/Xorg; Conditional_Icon.mo defines a red Ellipse with visible=internalUsage, a derived ClassWithIcon with internalUsage=false, and an instance of that derived class.

- Steps to Reproduce:
  1. Open Conditional_Icon.mo in OMEdit.
  2. Expand the package and open ClassWithInstance in Diagram View.
  3. Inspect the classWithIcon instance and compare it with BaseClass, whose internalUsage defaults to true.

- Expected Behavior:
  The red Ellipse is hidden on the derived instance when internalUsage=false; it remains visible for the true-condition BaseClass control.

- Basis for Expected Behavior:
  The exact fixture uses visible=internalUsage on the Ellipse and applies internalUsage=false in the derived class. The condition directly controls whether the graphic should be shown.

- Actual Behavior:
  The ClassWithInstance diagram displayed the red Ellipse inside classWithIcon despite the false modification. The default-true BaseClass icon also displayed the ellipse in the same session.

- Affected Workflow and User Impact:
  The diagram gives a misleading visual representation of the instance's conditional icon state.

- Reproducibility:
  Consistently reproducible

### BUG-003: Escape leaves an unfinished rectangle in Diagram View

- Environment and Preconditions:
  Pinned OMEdit on Ubuntu/Xorg with Conditional_Icon.ClassWithInstance open in Diagram View and the Rectangle drawing tool available.

- Steps to Reproduce:
  1. Select Rectangle in the OMEdit drawing toolbar.
  2. Click the first corner at screen (850,370), move to (950,450), then press Escape before the second click.
  3. Inspect the diagram; draw a separate completed rectangle and undo it as a control.

- Expected Behavior:
  Escape aborts the unfinished rectangle without adding it to the diagram.

- Basis for Expected Behavior:
  The retained body of OpenModelica PR #174 states that pressing Escape should abort drawing shapes. Aborting an unfinished rectangle should leave no new shape in the diagram.

- Actual Behavior:
  The first rectangle remained visible after Escape and the class tab became unsaved. A separate completed rectangle appeared at a distinct location and Ctrl+Z removed that control shape while the Escape-created shape remained.

- Affected Workflow and User Impact:
  The user cannot discard this in-progress rectangle with Escape; an unwanted graphic remains and requires another removal action.

- Reproducibility:
  Consistently reproducible

### BUG-004: Variable-bound array reduction fails in findZeroCrossings

- Environment and Preconditions:
  Pinned omc 85dbf75-cmake on Ubuntu 22.04, Modelica 4.0.0+maint.om installed and loaded exactly. RangeReduction.mo declares N=32, Real a[17,N], Integer posi[N]/posf[N], b=zeros(10), and uses sum(1 for e in posi[r]:posf[r]) for each a[c,r].

- Steps to Reproduce:
  1. Load Modelica 4.0.0+maint.om with requireExactVersion=true and load RangeReduction.mo in the pinned omc scripting interface.
  2. Call simulate(RangeReduction, stopTime=0.1) and getErrorString().
  3. As a control, load RangeReductionLiteral.mo, which changes only the reduction range to 1:2, and call simulate(RangeReductionLiteral, stopTime=0.1).

- Expected Behavior:
  The variable-bound reduction model should pass backend processing and produce a simulation result file.

- Basis for Expected Behavior:
  The model uses an integer iterator range calculated from model variables. The literal-range control changes the range values but confirms that a related model completes the same compiler pipeline under this pin and setup. An internal post-optimization failure is not a syntax diagnostic.

- Actual Behavior:
  loadModel and loadFile returned true. simulate(RangeReduction) returned an empty resultFile and getErrorString reported 'Error: post-optimization module findZeroCrossings (simulation) failed.' The literal-range control created RangeReductionLiteral_res.mat and reported successful initialization and simulation.

- Affected Workflow and User Impact:
  The pinned compiler did not generate a simulation result for the model with variable reduction bounds; its array-valued outputs could not be obtained in this check.

- Reproducibility:
  Consistently reproducible

### BUG-005: Strict structural evaluation finalizes a tunable parameter in a Power block

- Environment and Preconditions:
  Pinned omc 85dbf75-cmake, Modelica 4.0.0+maint.om loaded exactly, and TestNotEvaluate.mo with p=0, a Modelica.Blocks.Math.Power block using base=exp(p), and time-varying input u.

- Steps to Reproduce:
  1. Set --evaluateStructuralParameters=strictlyNecessary in omc; confirm setCommandLineOptions returns true.
  2. Load Modelica 4.0.0+maint.om exactly and TestNotEvaluate.mo, then call instantiateModel(TestNotEvaluate).
  3. As a control under the same option, instantiate StrictControl with parameter Real q=2 and equation x=q.

- Expected Behavior:
  The nonstructural p parameter remains a modifiable parameter in the flattened TestNotEvaluate model; strict structural evaluation should not finalize it or replace the dependent Power output with a constant.

- Basis for Expected Behavior:
  The pinned compiler's --help describes --evaluateStructuralParameters as controlling which structural parameters are evaluated and lists strictlyNecessary. Here p controls a numerical Power-block base, not an array dimension or model structure. The same-setting StrictControl keeps an ordinary parameter q and equation x=q. Issue #13769 gives this model and the intended strict-mode behavior.

- Actual Behavior:
  The option was accepted, but instantiateModel emitted 'final parameter Real p = 0.0' and 'pow.y = 1.0'. Under the same option, StrictControl emitted 'parameter Real q = 2.0' and 'x = q'.

- Affected Workflow and User Impact:
  The flattened Power-block model no longer exposes p as a tunable parameter in this workflow; parameter-preserving downstream translation cannot use this flattened output as requested.

- Reproducibility:
  Consistently reproducible

### BUG-006: A block inheriting from a model passes class checking

- Environment and Preconditions:
  Pinned omc 85dbf75-cmake and BaseKind.mo with model M, block B extending M, and a legal block-to-block control.

- Steps to Reproduce:
  1. Load BaseKind.mo with the pinned omc scripting interface.
  2. Run checkModel(BaseKind.B), then getErrorString().
  3. Run checkModel(BaseKind.LegalDerived) and getErrorString() as the valid control.

- Expected Behavior:
  Class checking rejects this incompatible base-class kind with a diagnostic.

- Basis for Expected Behavior:
  Modelica Language Specification 3.6, section 7.1.3, 'Restrictions on the Kind of Base Class', marks the block-derived/model-base cell empty while block-derived/block-base is allowed. The saved issue #13983 provides the same minimal declaration and reports a second compiler warning.

- Actual Behavior:
  checkModel(BaseKind.B) returns 'completed successfully' and reports zero equations and variables; no diagnostic is emitted.

- Affected Workflow and User Impact:
  An invalid inheritance declaration is accepted at class-check time, so a model author receives no actionable type-kind error.

- Reproducibility:
  Consistently reproducible

### BUG-007: A conditional print call inside a when equation fails backend lowering

- Environment and Preconditions:
  Pinned omc 85dbf75-cmake, exact Modelica 4.0.0+maint.om, and WhenFunction.mo based on issue #13988 (class renamed from mweWhen).

- Steps to Reproduce:
  1. Load Modelica 4.0.0+maint.om and WhenFunction.mo.
  2. Run simulate(WhenFunction, stopTime=2) and getErrorString().
  3. Load WhenControl.mo and run simulate(WhenControl, stopTime=2) as a nearby control.

- Expected Behavior:
  The model compiles and simulates, updating x at the time event and executing the conditional print call.

- Basis for Expected Behavior:
  The source issue #13988 supplies the exact when/if/function-call model and reports successful execution in Dymola with x changing at the event. The same pinned omc simulates the nearby when/event/print control; an internal backend error is not a valid result of compiling a supported equation.

- Actual Behavior:
  simulate returns an empty resultFile and 'Failed to build model'; getErrorString reports 'Internal error BackendDAECreate.lowerWhenEqn: equation not handled' for the when/if equation.

- Affected Workflow and User Impact:
  The conditional event-action model cannot be simulated, blocking event-driven diagnostics that use a guarded function call.

- Reproducibility:
  Consistently reproducible

### BUG-008: Vector length in an array of multibody models stops simulation at time zero

- Environment and Preconditions:
  Pinned omc 85dbf75-cmake, exact Modelica 4.0.0+maint.om, and issue #13853 ModelArrayFunctionBug.zip. The target changes only Forces.l from sqrt(r_rel*r_rel) to length(r_rel).

- Steps to Reproduce:
  1. Load Modelica 4.0.0+maint.om and the original attached ModelArrayFunctionBug.mo; simulate ModelArrayFunctionBug.Example to stopTime=0.1.
  2. In a separate compiler process, load the supplied length-only variant, replacing Forces.l with length(r_rel) while leaving e in its original inline form.
  3. Simulate ModelArrayFunctionBug.Example to stopTime=0.1 and compare the result file and messages.

- Expected Behavior:
  Replacing the equivalent inline vector norm with Modelica.Math.Vectors.length should preserve a successful simulation.

- Basis for Expected Behavior:
  Modelica.Math.Vectors.length computes the Euclidean norm, mathematically sqrt(r_rel*r_rel) for this Real[3] input. The issue's attachment explicitly marks the inline form as working and the length call as failing; the fixed-pin control verifies that distinction.

- Actual Behavior:
  The length-call variant returns no result file: the integrator reports a singular iteration matrix and terminates at time 0.000000. Both variants also emit structural-singularity diagnostics, but the inline control still produces a result file and LOG_SUCCESS.

- Affected Workflow and User Impact:
  Using the standard vector-length function in the model array prevents this multibody chain from producing simulation results.

- Reproducibility:
  Consistently reproducible

### BUG-009: Limiter-fed threshold stays true after its input reaches zero

- Environment and Preconditions:
  Pinned omc 85dbf75-cmake on Ubuntu 22.04 with Modelica 4.0.0 and the test ZeroThresholdLimiter model.

- Steps to Reproduce:
  1. Load and simulate ZeroThresholdLimiter.mo from 0 to 1 s through the omc scripting interface.
  2. Read the direct and Limiter-fed GreaterThreshold inputs and outputs at 0.25 and 0.75 s.

- Expected Behavior:
  Both GreaterThreshold outputs are true while their inputs are positive and false once both inputs equal zero.

- Basis for Expected Behavior:
  The two GreaterThreshold blocks use the same threshold. At 0.75 s the observed direct and Limiter-fed inputs both equal zero; a common comparison must return the same Boolean result for equal inputs.

- Actual Behavior:
  Both outputs were true at 0.25 s. At 0.75 s both inputs were zero, but the direct output was false and the Limiter-fed output remained true.

- Affected Workflow and User Impact:
  A downstream Boolean controller can remain enabled after the limited signal reaches its zero threshold.

- Reproducibility:
  Consistently reproducible

### BUG-010: Completion remains inside Dialog and choices after annotations close

- Environment and Preconditions:
  Fixed-pin OMEdit Text View on Ubuntu 22.04.5 under test Xvfb, with the saved CompletionAnnotation model.

- Steps to Reproduce:
  1. Open the model in Text View and request Ctrl+Space completion before a Dialog annotation.
  2. After the closed annotation(Dialog(...)); request completion in the following Hola declaration.
  3. Repeat after a closed choices annotation and after an unrelated Evaluate annotation as controls.

- Expected Behavior:
  After an annotation closes, completion returns to ordinary Modelica declaration symbols; Dialog or choices property names appear only while editing those annotations.

- Basis for Expected Behavior:
  The semicolon closes the annotation. The pre-Dialog and post-Evaluate controls in the same editor list ordinary Modelica symbols at comparable declaration positions.

- Actual Behavior:
  After the closed Dialog, completion in Hola offered Dialog properties such as colorSelector and connectorSizing. After the closed choices annotation, completion offered checkBox and choice. Before Dialog and after unrelated Evaluate, ordinary symbols such as algorithm and annotation were offered.

- Affected Workflow and User Impact:
  Editor completion suggests annotation-only properties while users write subsequent declarations, slowing or misdirecting model editing.

- Reproducibility:
  Consistently reproducible

### BUG-011: Model Exchange FMU ignores an accepted discrete Integer input event

- Environment and Preconditions:
  Pinned omc 85dbf75-cmake on Ubuntu 22.04.5; exact saved DiscreteInputDisregarded model exported as FMI 2.0 Model Exchange FMU; FMPy 0.3.32 drives the actual archive.

- Steps to Reproduce:
  1. Simulate the saved native TestDiscreteInputDisregarded control through t=1.
  2. Export DiscreteInputDisregarded as an FMI 2.0 ME FMU with an underscore-only prefix and instantiate it in FMPy.
  3. Initialize count=0, advance to t=0.5, enter event mode, set count=1, call newDiscreteStates, return to continuous time and read statevar immediately and at t=1.

- Expected Behavior:
  The accepted count event causes the when action to update statevar from 1 to 2, matching the native model.

- Basis for Expected Behavior:
  The model's when equation reacts to the discrete count change; the native same-model control reaches statevar=2. All recorded FMI event calls returned OK.

- Actual Behavior:
  The FMU accepted count=1 but statevar remained 1 immediately after the event update and at t=1. The native control returned statevar=2 at t=1.

- Affected Workflow and User Impact:
  A conforming FMI host can miss discrete state changes that the native model executes, yielding a different simulation result.

- Reproducibility:
  Consistently reproducible

### BUG-012: Imported FMU wrapper ignores an outer parameter change

- Environment and Preconditions:
  Fixed-pin OMEdit on Ubuntu 22.04.5 with test FMI runtime libraries and MSL 4.0.0; the saved nested conditional logic is split into single-class files required by OMEdit.

- Steps to Reproduce:
  1. Export NestedModelIfGUI as an FMU in OMEdit and import it through File > Import > FMU.
  2. In ImportedTestIfGUI, set native and imported k=trigger=5 and simulate both from 0 to 6 s.
  3. Compare their outputs around 3 and 5 s and inspect imported.k versus imported.model_if1_k.

- Expected Behavior:
  Both native and imported outputs switch when time crosses the configured input value 5.

- Basis for Expected Behavior:
  Both instances receive k=5 and the same trigger input. The GUI native curve switches at t=5, while the GUI imported curve switches at t=2. A separate direct FMI host sampled output 0 at t=1 and t=3, and 5.5 at t=5.5 after setting k=5; those samples support the parameter control without claiming an exact transition time from the sparse host samples.

- Actual Behavior:
  The GUI native output stayed zero until t=5, while the GUI imported output switched at t=2. The GUI variable panel showed imported.k=5 but imported.model_if1_k=2. The separate direct FMI host returned output 0 at t=1 and t=3, then 5.5 at t=5.5 after setting k=5.

- Affected Workflow and User Impact:
  Users comparing or integrating the imported model receive output based on the wrapper's stale default parameter instead of their configured value.

- Reproducibility:
  Consistently reproducible

### BUG-013: Animated icon text moves while its polygon stays fixed

- Environment and Preconditions:
  Fixed-pin OMEdit on Ubuntu 22.04.5 under test Xvfb, using the saved CylinderAnimation package and a completed 0-1 s Test result.

- Steps to Reproduce:
  1. Simulate CylinderAnimation.Test from 0 to 1 s.
  2. In Plotting, open a Diagram Window for Test and zoom in on the Cylinder icon.
  3. Move the result-time slider between 0 and 1 and compare the green Polygon with the m Text.

- Expected Behavior:
  Both the green Polygon and m Text shift horizontally as animationGraphicPos changes from 0 to 176.

- Basis for Expected Behavior:
  The saved Cylinder icon computes both Polygon.points and Text.extent using DynamicSelect expressions based on the same animationGraphicPos. The m Text movement in the same view confirms the time slider and dynamic icon evaluation are active.

- Actual Behavior:
  At time 1 the m Text moved right and became visible near the polygon tip. The green Polygon's silhouette and left edge stayed at their time-0 location. Earlier result-variable inspection showed animationGraphicPos=176 near t=1.

- Affected Workflow and User Impact:
  The icon animation misrepresents the modeled motion: its label moves but the intended green body does not.

- Reproducibility:
  Consistently reproducible

### BUG-014: Editing one symbolic array element rescales unrelated unit values

- Environment and Preconditions:
  Fixed-pin OMEdit on Ubuntu 22.04 with the saved GUIvectorUnits.view model. Its flt1 vec editor displays values in l/min while the declaration's base unit is m3/s.

- Steps to Reproduce:
  1. Open flt1's parameter dialog and note the four displayed vec values.
  2. Replace only the first displayed value with symbolic A, accept and save the model, then reopen the dialog and inspect source.
  3. Undo and save without the symbolic edit as a same-model literal control.

- Expected Behavior:
  The symbolic first entry becomes A while the other three entries retain their physical values: 1.6e-5, 6.6e-5 and 4.17e-5 m3/s.

- Basis for Expected Behavior:
  Changing one array member must not change independent members. The unchanged-literal control preserves the expected values and shows their l/min conversions as 0.96, 3.96 and 2.502.

- Actual Behavior:
  After the symbolic edit, saved source contained vec={A, 0.96, 3.96, 2.502} in m3/s. The three untouched literal values were therefore 60000 times their original magnitudes. The unchanged-literal control saved the original m3/s values.

- Affected Workflow and User Impact:
  A single symbolic edit silently changes other flow-rate settings, producing a physically different model.

- Reproducibility:
  Consistently reproducible

### BUG-015: C++ target emits an undeclared protected-array identifier

- Environment and Preconditions:
  Pinned omc 85dbf75-cmake on Ubuntu 22.04.5 with --simCodeTarget=Cpp; test ParArray and ParArrayPublic control fixtures.

- Steps to Reproduce:
  1. Generate C++ simulation code for ParArray, whose protected a_start initializes a(start=a_start).
  2. Run make on its generated makefile and inspect OMCppParArrayInitialize.cpp compiler diagnostics.
  3. Generate and compile objects for ParArrayPublic with the corresponding array public.

- Expected Behavior:
  Generated C++ code references the declared protected-array symbol and compiles through the object stage.

- Basis for Expected Behavior:
  The source declaration is valid Modelica and the generated C++ declares `_a_start_`. The public-control objects compile under the same target, separating this identifier error from later local link-library availability.

- Actual Behavior:
  ParArray C++ object compilation failed in OMCppParArrayInitialize.cpp because it referenced undeclared `a_start_` instead of declared `_a_start_`. The public-control objects compiled; their later link failed on missing OMCppOMCFactory/Boost libraries in the archived guest run. That later library-link failure is separate from the target's earlier compiler error.

- Affected Workflow and User Impact:
  Models using protected array start values cannot produce a C++ simulation executable with this generated code.

- Reproducibility:
  Consistently reproducible

### BUG-016: A clocked partition initializes a function-derived value to zero

- Environment and Preconditions:
  Pinned omc 85dbf75-cmake on the Ubuntu 22.04.5 host, default old backend; PureInit defines y=f(a,b) with a=1, b=2 and a when Clock() equation for c. PureInitNoClock is the same expression without Clock().

- Steps to Reproduce:
  1. Build and simulate PureInit with the fixed-pin omc default backend from t=0 to t=0.1.
  2. Read y and c from the result at t=0, 0.05 and 0.1.
  3. Build and simulate PureInitNoClock with the same backend, then read y and c at t=0 and 0.1.

- Expected Behavior:
  Because f(1,2)=1/2, y should initialize to 0.5; the no-clock control establishes that the expression is evaluable in the same compiler.

- Basis for Expected Behavior:
  The fixture's function returns a/b with parameters fixed at 1 and 2. The retained issue #15405 explicitly identifies 0.5 as the intended value, and the no-clock control evaluates it to 0.5.

- Actual Behavior:
  The old-backend clocked model initialized and simulated successfully but its result y and c were 0 at t=0, 0.05 and 0.1. The no-clock control returned y=c=0.5 at t=0 and 0.1.

- Affected Workflow and User Impact:
  Models that combine parameter-derived values with clocked partitions can begin simulation from the wrong numeric state without a simulation failure.

- Reproducibility:
  Consistently reproducible
