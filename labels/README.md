# SWE-sweep-GUI reference defect labels

This table assigns four kinds of labels to each of 2,312 reference defects across 110 tasks. The unit is one defect in a reference report, identified by `reference_id` (`task_id::bug_id`). Public `task_id` is the application slug, matching its package directory. Labels describe the test conditions, steps, and evidence documented in that report. The original English defect titles are preserved.

| File | Contents |
|---|---|
| `reference_labels.jsonl` | One defect per line; `symptoms` and `capabilities` are arrays. |
| `reference_labels.csv` | The same defects; `symptoms` use semicolons and capabilities are seven 0/1 columns. |
| `taxonomy.json` | English code names and cardinality for the four label dimensions and domain codes. |

Each row also has `task_id`, `app`, `software_name`, `domain`, `bug_id`, and `title`. `domain` is one of ENG (engineering and scientific computing), MED (graphics and multimedia), OFF (office and documents), and SYS (system and data management). All four label dimensions use the codes defined below.

## Functional contract (`contract`)

Assign exactly one primary contract: the specific user visible behavior violated. Classify the observed behavior, without inferring its underlying cause. Crashes, data loss, and hangs may be symptoms of a more specific contract.

| Code | Meaning and scope |
|---|---|
| F01 | Input parsing and import: reading external files, text, encodings, and formats, including import validation. |
| F02 | Output generation and export: serialization, conversion, printing, or generated files and media. |
| F03 | Persistence and recovery: durability of saved application data, reopening, backup, and session recovery. |
| F04 | Editing, undo, and cancel: edits, transformations, transaction history, commit, rollback, and cancellation of changes. |
| F05 | State synchronization: views, preferences, context, and lifecycle state that becomes stale or inconsistent. |
| F06 | Command interaction and target: routing of menus, shortcuts, focus, selection, and actions to the intended target. |
| F07 | Presentation, layout, and feedback: displayed or audible output, visibility, geometry, status, and error feedback. |
| F08 | Search, filter, and sort: matching, ordering, filtering, and navigation to results. |
| F09 | Computation semantics: arithmetic, geometry, data processing, and other functional results outside import and export. |
| F10 | Security and protection: observed privacy, permission, locking, exclusion, and explicit protection boundaries. |
| F11 | Stability and resources: abnormal termination, startup, responsiveness, or resource behavior when no more specific contract is demonstrated. |

For overlapping cases, the specific demonstrated contract decides: importing belongs to F01, exporting to F02, saved user data to F03, editing to F04, action routing to F06, presentation alone to F07, and computation to F09.

## Symptoms (`symptoms`)

Assign one to three symptoms. An expected or caught error does not establish S1.

| Code | Symptom |
|---|---|
| S1 | Crash, abnormal exit, or uncaught exception |
| S2 | Hang, slowdown, or resource anomaly |
| S3 | Wrong value, result, or content |
| S4 | Missing, extra, duplicate, or lost data, including inferred downstream data loss |
| S5 | Stale, inconsistent, or unpersisted state |
| S6 | No operation, wrong action, or wrong target |
| S7 | Visual, layout, or audio defect |
| S8 | Missing or misleading status or error feedback |
| S9 | Access, privacy, or protection breach |

## Reproduction path (`reproduction_path`)

Assign exactly one path according to how the reference report materially triggers and confirms the defect. A screenshot alone does not establish GUI interaction; fixture preparation alone does not make a test mixed.

| Code | Demonstrated path |
|---|---|
| M_GUI | Visible GUI input, with no material command line or API path in the test. |
| M_MIXED | Meaningful GUI input combined with meaningful command line, API, bridge, file, or process verification. |
| M_BRIDGE | Scripted GUI component or widget handler invocation is the material trigger. |
| M_CLI_API | Command line, library, or API use is the material path, without a GUI specific bridge. |

## Tester capabilities (`capabilities`)

Assign each capability independently when the reference test requires it to discover or confirm the defect. Multiple capabilities may apply. Ordinary startup, opening a file, clicking a menu, or reading a displayed value does not automatically earn a label. The labels describe test requirements documented in the reference report, not an observed tester strategy.

| Code | Capability and decision boundary |
|---|---|
| B | **Input design:** prepare targeted inputs or environments that trigger or distinguish the defect, such as edge values, encodings, file structure, scale, parameter combinations, or required services and permissions. |
| S | **State tracking:** establish and check logical state changes, persistence, or consistency across actions, views, sessions, or a clearly defined interaction phase. An arbitrary wrong output is not a state transition. |
| G | **GUI control:** precisely control the target, focus, selection, drag operation, or mode needed to trigger the defect. Merely using a GUI does not qualify. |
| V | **Perceptual assessment:** judge the actual visible or audible presentation, including graphics, layout, sound, menu content, text, and feedback. Reading text solely to operate a control does not qualify. |
| A | **Data verification:** independently inspect generated or stored data, file state, clipboard content, or the actual response of a specific external resource the software uses. Merely reading an error message does not qualify. |
| T | **Timing and performance:** control or measure timing, asynchronous completion, latency, throughput, or resource use. Ordinary waiting does not qualify. |
| D | **Domain reasoning:** apply professional rules, constraints, or models to derive valid test conditions or expected results. The application's domain alone does not qualify. |

Classify the property being checked: a misplaced image is V even if stored in a file, while missing data nodes in an exported file are A. Logical history belongs to S; physical timing or resource consumption belongs to T. Targeted input preparation belongs to B; deriving a professional expected result belongs to D. The same independent test can require more than one capability.
