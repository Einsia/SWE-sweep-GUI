# Bug QA Report

## Basic Information

- Software Under Test: Gephi
- Software Version: Gephi 0.11.3-SNAPSHOT, pinned commit f126e99c90a934f43087b47da4e2fb99e402faf2
- Shared Test Environment: Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic, x86_64, Xorg 1920 x 1080, OpenJDK 17.0.21.0.3. The guest system zone was sampled as Asia/Hong_Kong. VM command execution used TZ=UTC.

## Bug List

### BUG-001: Data Laboratory displays an imported GEXF liststring without its closing parenthesis

- Environment and Preconditions:
  Gephi 0.11.3-SNAPSHOT on Ubuntu 22.04.3/Xorg, selected commit f126e99c90a934f43087b47da4e2fb99e402faf2. The runtime archive has SHA256 2fd57655dc043d6dd89ffb3b88413b713cc056b970b1ef380e102bb785f07ea8. paren.gexf and control.gexf are one-node dynamic undirected GEXF files with node 1 (Test) and a Demo liststring column. Their only text difference is the attvalue: target [Foo,Bar(Foo)] versus control [Foo,Bar].

- Steps to Reproduce:
  1. In the original recorded GUI session, open control.gexf through File > Open, accept the import and inspect node 1 / Demo in Data Laboratory.
  2. Open paren.gexf through the same GUI route, accept the import and inspect the same cell. Compare the saved control and paren workspace screenshots with the exact fixture text.

- Expected Behavior:
  The Demo cell should retain the literal closing parenthesis of the second list member Bar(Foo), displaying [Foo, Bar(Foo)] apart from normal comma spacing.

- Basis for Expected Behavior:
  The exact target XML contains value="[Foo,Bar(Foo)]", while the control differs only by removing (Foo) from its second member. Saved issue #2989 explicitly expects the closing parenthesis to be retained. The saved graphstore repair message 71a5d97befd80e3acd78643f986e29a731be882e describes keeping parentheses as literal array-element content. This message supports the intended input/display contract; it does not establish the running dependency revision, fix ancestry, or observed storage behavior.

- Actual Behavior:
  The saved paren workspace screenshot shows node 1 / Test and the Demo cell [Foo, Bar(Foo], without the closing parenthesis before the final bracket. The control workspace screenshot shows [Foo, Bar]. Both screenshots show Data Laboratory and a successful import status. The Demo text fits in its visible column; the ellipsis in the adjacent Interval column is a different field.

- Affected Workflow and User Impact:
  The user cannot read the original second list member accurately from this Data Laboratory cell. This is the observed display discrepancy only; the stored attribute, export bytes and downstream analysis were not inspected, and neither data loss nor a specific internal parser cause is established by the screenshots.

- Reproducibility:
  Consistently reproducible

### BUG-002: Modularity reports a lower unweighted score on a unit-weight graph with a self-loop

- Environment and Preconditions:
  same six-node graph with triangles 0-1-2 and 3-4-5, bridge 2-3, and self-loop 0-0. Use the fixed Gephi 0.11.3-SNAPSHOT runtime on Ubuntu 22.04/Xorg; the test uses Gephi's supported graph/statistics/export interfaces.

- Steps to Reproduce:
  1. Compile GephiRecentProbe.java against the installed Gephi module jars and run it with the desired output directory.
  2. For Modularity, inspect the four weighted/unweighted, loop/no-loop scores and community assignments in the captured log.

- Expected Behavior:
  Weighted and unweighted modularity should match when every edge has weight 1 and the partition is unchanged.

- Basis for Expected Behavior:
  The unit-weight equivalence under a fixed partition is a mathematical invariant of weighted/unweighted modularity.

- Actual Behavior:
  The weighted score was 0.357142857 and unweighted score 0.193877551 with identical communities. Without the self-loop both modes returned 0.357142857.

- Affected Workflow and User Impact:
  The reported community quality changes with the weight toggle although all weights are one; graph comparison is misleading.

- Reproducibility:
  Consistently reproducible

### BUG-003: GEXF export silently writes an empty file for an ordinary IntervalSet node column

- Environment and Preconditions:
  six-node graph with regular node column event_dates of IntervalSet type and value [3.0,6.0] on node 0. Use the fixed Gephi 0.11.3-SNAPSHOT runtime on Ubuntu 22.04/Xorg; the test uses Gephi's supported graph/statistics/export interfaces.

- Steps to Reproduce:
  1. Compile GephiRecentProbe.java against the installed Gephi module jars and run it with the desired output directory.
  2. For GEXF, inspect the target and control file sizes and the captured exporter exception in the log.

- Expected Behavior:
  GEXF export should preserve the graph or report an unsupported column; it must not silently produce an empty graph file.

- Basis for Expected Behavior:
  The export action should yield a graph document or an explicit failure; the successful no-column control establishes this graph is exportable.

- Actual Behavior:
  The export controller returned normally but wrote 0 bytes; the runtime logged `Unsupported type org.gephi.graph.api.types.IntervalSet`. Without that column, the same graph exported a 961-byte GEXF.

- Affected Workflow and User Impact:
  An exported graph file contains no graph data despite a normal return, so the user cannot reopen or share the result.

- Reproducibility:
  Consistently reproducible

### BUG-004: Clustering Coefficient fails when an imported column has its output name and a different type

- Environment and Preconditions:
  Three-node triangle; an existing String column named clustering (directed run) or Triangles (undirected run). The check uses the fixed Gephi runtime's supported Java interfaces on Ubuntu 22.04/Xorg.

- Steps to Reproduce:
  1. Create the triangle through Gephi's graph API, add the conflicting String column, then run the real ClusteringCoefficient statistic.
  2. Repeat on the same triangle without that extra column; compare directed and undirected runs in gephi-postpin-probe.log.

- Expected Behavior:
  The statistic should compute its coefficients while preserving or safely replacing the unrelated imported column; a name collision must not abort analysis.

- Basis for Expected Behavior:
  The statistic owns numeric clustering/Triangles outputs, while imported node columns may legally use those names with another type; PR #3399 documents both modes.

- Actual Behavior:
  Without a conflict, directed and undirected triangle runs returned 0.5 and 1.0. With clustering:String, the directed run threw `Double does not match ... String`; with Triangles:String, the undirected run threw `Integer does not match ... String`.

- Affected Workflow and User Impact:
  Clustering analysis fails on graphs containing legitimate imported columns with these names; no coefficient result is available.

- Reproducibility:
  Consistently reproducible

### BUG-005: Equal string filter throws NullPointerException when Regex is enabled with an empty pattern

- Environment and Preconditions:
  Three-node graph with node A category=alpha; a fresh EqualStringFilter.Node on the category column, default empty pattern and Regex enabled. The check uses the fixed Gephi runtime's supported Java interfaces on Ubuntu 22.04/Xorg.

- Steps to Reproduce:
  1. Create the graph and real Gephi EqualStringFilter.Node through GephiPostPinProbe.java.
  2. Enable Regex before entering a pattern and evaluate node A; compare with the same filter after setting pattern alpha.

- Expected Behavior:
  The default empty pattern should be handled without an exception, producing a defined filter result.

- Basis for Expected Behavior:
  The Equal filter UI can enable Regex before a user types a pattern; the filter must handle its own initial state. PR #3324 describes the same path.

- Actual Behavior:
  The explicit alpha pattern returned true; the empty-pattern target threw `NullPointerException` because regex was null at `EqualStringFilter.evaluate`.

- Affected Workflow and User Impact:
  The filter cannot evaluate an ordinary node in the fresh Regex state; a query using this state fails instead of producing a result.

- Reproducibility:
  Consistently reproducible

### BUG-006: GML import aborts with ClassCastException for a numeric property key

- Environment and Preconditions:
  invalid-key.gml contains node [ id 1 42 "bad" ]; control-key.gml uses kind "good" in place of 42 "bad"; the remaining graph structure is the same. The check uses the fixed Gephi runtime's supported Java interfaces on Ubuntu 22.04/Xorg.

- Steps to Reproduce:
  1. Import control-key.gml with Gephi's ImportController and process it.
  2. Import invalid-key.gml through the same controller and inspect the result and exception in gephi-invalid-import-probe.log.

- Expected Behavior:
  The malformed key should be rejected through the GML import report without an uncaught Java cast failure.

- Basis for Expected Behavior:
  GML property keys are identifiers, not numeric values; Gephi's import report is the user-facing error channel for malformed files. PR #3319 documents this invalid-key path.

- Actual Behavior:
  The control imported 2 nodes and 1 edge. The target import threw `ClassCastException: Long cannot be cast to String`, wrapped by runtime exceptions, before yielding a usable import report.

- Affected Workflow and User Impact:
  A malformed GML file stops the import task with an internal exception rather than a useful invalid-input diagnostic.

- Reproducibility:
  Consistently reproducible

### BUG-007: yEd GraphML graphics keys produce a junk node column and severe import warnings

- Environment and Preconditions:
  yed-keys.graphml contains a yfiles.type=nodegraphics key d0, a for=port key, and a normal category key; yed-control.graphml keeps only category. The check uses the fixed Gephi runtime's supported Java interfaces on Ubuntu 22.04/Xorg.

- Steps to Reproduce:
  1. Import both files through Gephi's GraphML importer using GephiImportProbe.java.
  2. Compare import report text including issues and the imported node/edge counts.

- Expected Behavior:
  The yEd graphics and port-scoped keys should be ignored as unsupported metadata while the normal category is imported, without extra data columns or severe errors.

- Basis for Expected Behavior:
  GraphML key scopes and yFiles graphics metadata are not ordinary node data columns; PR #3331 specifies these keys as unsupported metadata to skip.

- Actual Behavior:
  Both files imported 2 nodes and 1 edge. The yEd target additionally reported `Node column 'd0' (String)`, `Attribute type not found ... d0`, and `Attribute class not found ... port-meta`; the control had only the normal d2 column.

- Affected Workflow and User Impact:
  A yEd-exported graph imports with a misleading severe issue and a spurious graphics column that can pollute Data Laboratory analysis.

- Reproducibility:
  Consistently reproducible

### BUG-008: Copying a dynamic node attribute aliases its value so edits to the copy change the original

- Environment and Preconditions:
  Nodes A and B, IntervalDoubleMap column measure; A initially has [1,2] -> 5.0. The check uses the fixed Gephi runtime's supported Java interfaces on Ubuntu 22.04/Xorg.

- Steps to Reproduce:
  1. Use Gephi's AttributeColumnsController.copyNodeDataToOtherNodes to copy measure from A to B.
  2. Set B's measure at [3,4] to 9.0 and inspect the original A; compare with a control where B starts with an independent value.

- Expected Behavior:
  Changing the copied value on B should leave A unchanged; A should have no value at [3,4].

- Basis for Expected Behavior:
  Copy node data implies independent editable values. An imported dynamic map should not be shared by reference between different nodes; PR #3344 describes this invariant.

- Actual Behavior:
  The independent control left A_at_3_4=null. After the actual copy, A and B held the same object; changing B made A_at_3_4=9.0 as well.

- Affected Workflow and User Impact:
  Editing a copied dynamic value silently changes the source node's time series, corrupting graph data beyond the selected target.

- Reproducibility:
  Consistently reproducible

### BUG-009: Import report parsing throws on an issue message containing a newline followed by a semicolon

- Environment and Preconditions:
  A Gephi import Report receives a SEVERE Issue whose message is `bad node\nattribute;value`; the control has `bad node attribute;value`. This check uses the fixed Gephi 0.11.3-SNAPSHOT runtime on Ubuntu 22.04/Xorg.

- Steps to Reproduce:
  1. Create the real Gephi Report and log the control issue; call getIssuesList(10).
  2. Log the same issue with an embedded newline before attribute;value, then call getIssuesList(10).

- Expected Behavior:
  Both reports should retain one issue without throwing while their issue list is read.

- Basis for Expected Behavior:
  An issue message can contain user data; Gephi's own Report API must preserve a logged issue when it is read for display. PR #3317 describes the parser defect.

- Actual Behavior:
  The control returned one issue. The newline target threw `IllegalArgumentException: No enum constant ... Issue.Level.attribute` while parsing its own saved entry.

- Affected Workflow and User Impact:
  Import issue display can fail for a message containing such user data; the component check does not claim a full desktop file import was run.

- Reproducibility:
  Consistently reproducible

### BUG-010: Dynamic Clustering Coefficient report fails for a triangle-free time window

- Environment and Preconditions:
  Three nodes live over interval [1,4], with edges A-B and B-C but no triangle; control adds C-A. This check uses the fixed Gephi 0.11.3-SNAPSHOT runtime on Ubuntu 22.04/Xorg.

- Steps to Reproduce:
  1. Create the interval graph through Gephi's graph API; run DynamicClusteringCoefficient over [1,2] with window and tick 1.
  2. Call its getReport() on the triangle-free graph and compare with the triangle control.

- Expected Behavior:
  The statistic should produce a report with a zero-valued clustering series for a valid triangle-free graph.

- Basis for Expected Behavior:
  Zero clustering is a valid mathematical result for a path graph; PR #3399 identifies chart scaling for zero-only series.

- Actual Behavior:
  The triangle control produced a 369-character report. The triangle-free target threw `IllegalArgumentException: A positive range length is required: Range[-0.0,0.0]` during report generation.

- Affected Workflow and User Impact:
  The statistic's report cannot be opened for a valid dynamic graph whose selected time window has no triangles.

- Reproducibility:
  Consistently reproducible

### BUG-011: PNG export of a noncurrent workspace renders the current workspace's graph

- Environment and Preconditions:
  One project has a red two-node graph in workspace R and a blue two-node graph in workspace B; B is current while R is exported. This check uses the fixed Gephi 0.11.3-SNAPSHOT runtime on Ubuntu 22.04/Xorg.

- Steps to Reproduce:
  1. Use Gephi's PNG exporter on current blue workspace B at 500x500.
  2. Keep B current but set the exporter's workspace to red R; compare image pixels.
  3. Make R current and export R again as a control.

- Expected Behavior:
  The exporter should render the workspace supplied to setWorkspace; R's PNG should contain the red graph regardless of which workspace is current.

- Basis for Expected Behavior:
  The PNG exporter accepts a Workspace argument; Gephi's Export All Workspaces workflow relies on that contract. PR #3321 documents this workspace mismatch.

- Actual Behavior:
  Blue-current PNG had 28,825 blue pixels and no red pixels. Red-noncurrent PNG was byte-identical to blue-current and again had 28,825 blue pixels. Red-current PNG had 28,825 red pixels and no blue pixels.

- Affected Workflow and User Impact:
  Export All Workspaces can save the wrong graph image for a noncurrent workspace, mislabeling visual evidence.

- Reproducibility:
  Consistently reproducible

### BUG-012: Opening a legacy project with zero label scale fails when graph rendering activates

- Environment and Preconditions:
  A one-node .gephi project; the target adds legacy `<textmodel><nodesizefactor>0</nodesizefactor><edgesizefactor>0</edgesizefactor></textmodel>` to its vizmodel XML. The control is the same saved project without that block. This check uses the fixed Gephi 0.11.3-SNAPSHOT runtime on Ubuntu 22.04/Xorg.

- Steps to Reproduce:
  1. Open each project in a fresh Gephi process with ProjectController.
  2. Read the loaded visualization label scales and activate the real graph rendering options.

- Expected Behavior:
  A legacy zero size factor should be normalized to a valid default so the project graph view opens.

- Basis for Expected Behavior:
  Gephi 0.10 project archives could store zero legacy text factors; a compatible project loader should accept the saved graph. PR #3300 describes this migration case.

- Actual Behavior:
  The control opened one node with node/edge label scale 0.5 and created render options. The target opened one node with scales 0.0/0.0, then threw `IllegalArgumentException: nodeLabelScale should be > 0` when rendering options were activated.

- Affected Workflow and User Impact:
  A valid older project cannot complete graph-view activation, blocking inspection of its saved graph.

- Reproducibility:
  Consistently reproducible

### BUG-013: Overview edge weight estimator stays disabled after a checkbox is toggled

- Environment and Preconditions:
  A project with one weighted edge is open in Overview; Edge Settings starts with the estimator set to Average and enabled. This check used Gephi 0.11.3-SNAPSHOT on Ubuntu 22.04/Xorg.

- Steps to Reproduce:
  1. Open the real EdgeSettingsPanel for that visualization model and inspect the enabled estimator combo.
  2. Toggle Show edges off and back on; inspect the estimator combo. Toggle Use edge weight off and back on as a further control.

- Expected Behavior:
  The estimator remains usable when Show edges and Use edge weight are restored to their initial checked state.

- Basis for Expected Behavior:
  The panel exposes an Edge weight estimator choice while edge weights are enabled; restoring the original settings should restore its control state. PR #3307 identifies the checkbox state failure.

- Actual Behavior:
  The estimator was enabled initially, then disabled after Show edges was toggled twice; it stayed disabled after Use edge weight was also toggled twice, although both checkboxes were checked again.

- Affected Workflow and User Impact:
  A user cannot choose another edge-weight estimator after an ordinary settings toggle until the panel is reopened.

- Reproducibility:
  Consistently reproducible

### BUG-014: Strongly connected components overflows the worker stack on a deep directed path

- Environment and Preconditions:
  Directed path graph of 15,000 nodes; the paired control is a 20-node path. The statistic is Gephi ConnectedComponents in strongly-connected mode. This check used Gephi 0.11.3-SNAPSHOT on Ubuntu 22.04/Xorg.

- Steps to Reproduce:
  1. Build each directed path through Gephi's graph API, then execute ConnectedComponents through StatisticsController with a LongTaskListener and inspect completion or failure.
  2. Inspect the control report and the target exception from the real statistic.

- Expected Behavior:
  The statistic completes and reports each path node as its own strongly connected component without a JVM stack failure.

- Basis for Expected Behavior:
  A directed acyclic path has one strongly connected component per node; a finite graph should be processed without crashing the statistics run. PR #3327 records the recursive-depth defect.

- Actual Behavior:
  The 20-node control completed and produced a strongly-connected report. The 15,000-node target threw StackOverflowError within ConnectedComponents.tarjans before producing a report.

- Affected Workflow and User Impact:
  Strongly connected component analysis cannot finish on a deep path, so the user receives no component result for that graph.

- Reproducibility:
  Consistently reproducible

### BUG-015: Dynamic node-count series is lost from the main graph while a filtered view is active

- Environment and Preconditions:
  A two-node graph has a copied visible view, as after a filter. Run DynamicNbNodes for [1,4] with window and tick 1; compare a project with no copied view. This check used Gephi 0.11.3-SNAPSHOT on Ubuntu 22.04/Xorg.

- Steps to Reproduce:
  1. Run the real DynamicNbNodes statistic and its [1,2] window on an unfiltered graph; read the series on main and visible graphs.
  2. Repeat after setting a copied visible view; read both graphs' dynamic nodecount key and value.

- Expected Behavior:
  The dynamic node-count series is available on the project's main graph for Timeline selection even when a filtered view is active.

- Basis for Expected Behavior:
  Timeline enumerates graph-level dynamic columns from the main graph; PR #3379 documents that filtered views are replaced as filters or time ranges change.

- Actual Behavior:
  Without a copied view both main and visible graphs held dynamic nodecount=2. With the copied view, visible held 2 but main had no key or value.

- Affected Workflow and User Impact:
  The Timeline cannot list the new dynamic statistic series after a filtered run; replacing the view can discard the only stored series.

- Reproducibility:
  Consistently reproducible

### BUG-016: Filters toolbar retains Stop after switching from Filter to Select on one query

- Environment and Preconditions:
  A one-node project has one selected filter query in the real FiltersPanel. This check used Gephi 0.11.3-SNAPSHOT on Ubuntu 22.04/Xorg.

- Steps to Reproduce:
  1. Start filtering that query and observe the panel toolbar and model state.
  2. Switch the same query to Select mode and inspect the model and toolbar after the Swing event queue drains.

- Expected Behavior:
  The toolbar reflects Select mode and no longer presents Stop as though filtering were still active.

- Basis for Expected Behavior:
  The Filter/Select toolbar must track the current mode; PR #3303 describes a missing change notification when the same query stays selected.

- Actual Behavior:
  The model changed from filtering=true/selecting=false to filtering=false/selecting=true, but Stop remained visible and Filter remained hidden; the Select button also remained unselected.

- Affected Workflow and User Impact:
  The controls misstate the active mode after an ordinary Filter-to-Select switch, so a user can stop or restart the wrong action.

- Reproducibility:
  Consistently reproducible

### BUG-017: Cancel request does not stop Dynamic Graph generation

- Environment and Preconditions:
  Gephi's Dynamic Graph Example and Random Graph generators each request 3,000 nodes with wiring probability zero. Cancel is requested while each generator's worker is alive after at least 50 nodes. This check used Gephi 0.11.3-SNAPSHOT on Ubuntu 22.04/Xorg.

- Steps to Reproduce:
  1. Run RandomGraph.generate on a worker thread and call its real cancel method after generation starts.
  2. Run the same check on Gephi's DynamicGraph generator and count nodes after each worker exits.

- Expected Behavior:
  A cancellation request stops Dynamic Graph generation before all 3,000 nodes have been created, as it does for Random Graph.

- Basis for Expected Behavior:
  The generator implements the cancellable Generator interface and the desktop generation task exposes Cancel; PR #3281 documents the missing cancellation checks.

- Actual Behavior:
  RandomGraph stopped at 153 nodes after cancellation from 148. DynamicGraph was at 59 nodes when cancellation returned true, yet continued to all 3,000 nodes before its worker exited.

- Affected Workflow and User Impact:
  Cancelling a Dynamic Graph generation still performs the full requested work and delays recovery of the workflow.

- Reproducibility:
  Consistently reproducible

### BUG-018: ForceAtlas2 throws a NaN-coordinate exception after fixed nodes are released

- Environment and Preconditions:
  Two nodes A=(0,0) and B=(10,0), one edge, ForceAtlas2 with one thread and Barnes-Hut optimization disabled. Use the pinned Gephi module classes on Ubuntu 22.04/Xorg.

- Steps to Reproduce:
  1. Compile the preserved GephiForceAtlasNoMoveProbe.java against the installed fixed-build Gephi jars; this is a supported layout API check, not a recorded desktop click sequence.
  2. In the control project, initialize ForceAtlas2 and call goAlgo once with both nodes movable; record positions.
  3. In a fresh target project, mark both nodes fixed, call goAlgo once, release both nodes, then call goAlgo again; inspect the outcome and stack frame.

- Expected Behavior:
  Releasing fixed nodes leaves finite coordinates and allows the next ForceAtlas2 iteration to complete.

- Basis for Expected Behavior:
  The paired movable control advances the same graph, and changing a node's fixed state is an ordinary layout operation; neither action should create a NaN coordinate.

- Actual Behavior:
  The movable control completed and moved A to x=0.3525 and B to x=9.5674. The all-fixed first pass kept x=0 and x=10; after release the next goAlgo threw IllegalArgumentException: x cannot be NaN at ForceAtlas2.goAlgo:371.

- Affected Workflow and User Impact:
  A layout that begins while all nodes are fixed cannot continue through this release sequence; the observed failure is the interface exception, with no desktop canvas or process-crash claim.

- Reproducibility:
  Consistently reproducible

### BUG-019: Loading statistics reports with embedded images retains open file descriptors

- Environment and Preconditions:
  Pinned Gephi StatisticsModelImpl on Ubuntu 22.04/OpenJDK 17. Use XML statistics reports containing one valid 1x1 PNG data-URI image; a plain-text report is the paired control.

- Steps to Reproduce:
  1. Compile the preserved GephiStatisticsImageFDProbe.java against the installed fixed-build jars.
  2. Read 80 plain-text reports through StatisticsModelImpl.readXML and count /proc/self/fd before and after.
  3. Read 80 reports with one embedded PNG each through the same interface and count open descriptors again.

- Expected Behavior:
  Reading and extracting report images releases its output streams; open descriptors should not accumulate with repeated reports.

- Basis for Expected Behavior:
  The pure-text control leaves descriptor count unchanged. Saved post-pin PR #3310 identifies StatisticsModelImpl.unembedImages opening an image FileOutputStream without closing it.

- Actual Behavior:
  Open descriptors were 255 initially and after 80 plain reports, then 300 after 80 image reports: a net increase of 45.

- Affected Workflow and User Impact:
  Repeatedly loading projects with statistics charts can consume the Gephi process's file-descriptor limit; the preserved check measures descriptor growth through the real report reader, not a full GUI project reopen.

- Reproducibility:
  Consistently reproducible

### BUG-020: Import issues report panel throws when constructed on the Swing event thread

- Environment and Preconditions:
  Pinned Gephi DesktopImport on Ubuntu 22.04/OpenJDK 17. Create the real ProcessorIssuesReportPanel first on a worker thread, then on the Swing event dispatch thread.

- Steps to Reproduce:
  1. Compile the preserved GephiImportPanelThreadProbe.java against the installed fixed-build jars.
  2. Construct ProcessorIssuesReportPanel on a worker thread and record the result.
  3. Construct the same panel inside SwingUtilities.invokeAndWait and record the exception and stack frame.

- Expected Behavior:
  The import issues panel can be constructed on the Swing event thread without throwing.

- Basis for Expected Behavior:
  Swing components are normally constructed on the event thread. Saved post-pin PR #3289 identifies unconditional invokeAndWait in this constructor and changes it to an event-thread-aware helper.

- Actual Behavior:
  Worker-thread construction completed. Event-thread construction threw java.lang.Error: Cannot call invokeAndWait from the event dispatcher thread at ProcessorIssuesReportPanel.<init>:104.

- Affected Workflow and User Impact:
  An import issues panel requested from the event thread cannot open; the observed check is the real component constructor, with no full import-dialog click sequence claimed.

- Reproducibility:
  Consistently reproducible

### BUG-021: PDF export replaces the selected Preview label font with Helvetica-Bold

- Environment and Preconditions:
  Gephi 0.11.3-SNAPSHOT at pinned commit f126e99c90a934f43087b47da4e2fb99e402faf2 on the Ubuntu 22.04/Xorg desktop. Import the one-node graphml-label.graphml with node label ABC; Bitstream Charter is installed and available in the Preview font chooser.

- Steps to Reproduce:
  1. Open graphml-label.graphml, switch to Preview, enable node labels and Customize Font, and choose Bitstream Charter 12 Plain.
  2. Refresh Preview and confirm that the font field reads Bitstream Charter and ABC renders in a serif face.
  3. Export the same preview as PDF, then inspect the saved PDF with pdffonts and render it for visual comparison.

- Expected Behavior:
  The PDF should render the node label with the selected Preview font, or explicitly report that the font cannot be preserved.

- Basis for Expected Behavior:
  The Preview panel offers a Customize Font setting for node labels, and the refreshed on-screen preview displays that selection. The PDF export of the same preview should preserve the chosen label appearance rather than silently substitute another face.

- Actual Behavior:
  The Preview field read Bitstream Charter 12 Plain and showed serif ABC. Export completed, and the PDF contained ABC, but pdffonts listed only Helvetica-Bold; the rendered PDF label was sans serif. The chosen Preview font was not retained in the PDF.

- Affected Workflow and User Impact:
  A user exporting a styled graph to PDF receives a different label typeface from the preview, so the saved figure does not preserve the chosen typography.

- Reproducibility:
  Consistently reproducible
