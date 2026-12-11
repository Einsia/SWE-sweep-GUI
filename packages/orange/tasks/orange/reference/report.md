# Bug QA Report

## Basic Information

- Software Under Test: Orange
- Software Version: Observed Orange 3.38.0.dev (Orange3 package 3.38.0.dev0+unknown), from pinned source commit 52df1662b15fd869a5a32668740da5729785d33f.
- Shared Test Environment: Ubuntu 22.04.3 LTS x86_64, Linux 5.15.0-100, Xorg/xcb at 1920×1080, UTC and en_US.UTF-8. Python 3.10.12; Qt 5.15.14; PyQt5 5.15.11; NumPy 1.26.4; SciPy 1.14.1; pandas 2.2.3; scikit-learn 1.5.2; pyqtgraph 0.13.7; orange-widget-base 4.25.0; orange-canvas-core 0.2.4.

## Bug List

### BUG-001: A categorical variable with no defined values raises an exception in Box Plot

- Environment and Preconditions:
  Use a nonempty two-row Orange Table with attributes empty (DiscreteVariable with values=()) and x (continuous), containing [NaN, 1] and [NaN, 2]. The input is constructed in Python and passed to a shown Box Plot widget.

- Steps to Reproduce:
  1. Show OWBoxPlot. As a control, pass a table with category values A/B and rows [0, 1], [1, 2] to set_data, then call handleNewSignals and process Qt events.
  2. Replace that input through the same handlers with the two-row table whose empty attribute has no defined categorical values.
  3. Inspect the rendered widget and the exception captured while set_data handles the replacement.

- Expected Behavior:
  Box Plot should handle the nonempty input without an uncaught exception. It may display supported attributes or explain that the empty-valued categorical attribute cannot be plotted.

- Basis for Expected Behavior:
  Orange User Manual, Box Plot, describes viewing distributions of attributes in an input dataset. The basic input-handling expectation is that an unplottable variable produces a controlled empty state or message instead of an uncaught exception.

- Actual Behavior:
  The replacement raises AttributeError: 'NoneType' object has no attribute 'array_with_unknowns' during set_data. The A/B control renders normally; the target does not complete its normal display update.

- Affected Workflow and User Impact:
  The supplied table cannot be inspected normally in this Box Plot component. The observation establishes an input-handling failure, without establishing a whole-application exit.

- Reproducibility:
  Consistently reproducible

### BUG-002: Box Plot clips the comparison result text for education groups

- Environment and Preconditions:
  Use bank-marketing.tab with 4,119 rows. Show Box Plot with age as the plotted attribute and Annotate and Compare means enabled. Use marital as the control grouping and education as the target grouping. The recorded window sizes are 1200×800 and 1600×900.

- Steps to Reproduce:
  1. Load bank-marketing.tab as an Orange Table and pass it to the shown OWBoxPlot through set_data and handleNewSignals.
  2. Use a Qt mouse click on the attribute list view to choose age; activate Annotate and Compare means if not already enabled.
  3. Resize to 1200×800. Select marital in the group list by a Qt mouse click, scroll each plot view to its vertical maximum, and inspect the comparison text. Then select education, scroll to the maximum again, and inspect the target text.
  4. Resize to 1600×900 and repeat the same order: select marital, scroll and inspect the control, then select education, scroll and inspect the target.

- Expected Behavior:
  The comparison result or explanatory message should be visible or reachable by scrolling at both tested sizes.

- Basis for Expected Behavior:
  Orange User Manual, Box Plot, display options states that annotated boxes show summary values and Compare means compares subgroup means. A displayed comparison must leave its result text accessible within the viewport or its scrollable area.

- Actual Behavior:
  With education groups, the comparison message below the boxes remains clipped after scrolling to the maximum at 1200×800. At 1600×900 it is still clipped with no additional vertical scroll space. The marital control at both sizes exposes the full comparison line, including ANOVA 302.469, p=0.000 and N=4119.

- Affected Workflow and User Impact:
  Users inspecting age differences by education cannot read the complete comparison result in the tested layouts, even after using the available scrolling.

- Reproducibility:
  Consistently reproducible

### BUG-003: Mixed-offset timestamps fail conversion in CSV File Import

- Environment and Preconditions:
  Use target.csv with header when,id and two rows: 2024-01-01T12:00:00+01:00,1 and 2024-06-01T12:00:00+02:00,2. Set the first column to Time/Datetime and the second to Numeric in a shown CSV File Import widget. Use the standard comma-separated csv.excel dialect.

- Steps to Reproduce:
  1. Prepare the control CSV with the same header and IDs, using timezone-naive UTC-equivalent timestamps 2024-01-01T11:00:00 and 2024-06-01T10:00:00.
  2. Call OWCSVFileImport.set_selected_file(control_path, options) with the Time and Numeric column options, then commit; process Qt events for three seconds and inspect Data output.
  3. Call set_selected_file(target_path, options) and commit on the same widget; process events for three seconds and inspect the exception, summary and output.

- Expected Behavior:
  The importer should produce a fresh two-row table representing the timestamp instants, or show a controlled explanation if the specified timezone form is unsupported. It should not fail with an uncaught conversion exception.

- Basis for Expected Behavior:
  Orange User Manual, CSV File Import, Import Options lists Datetime as a column type and Data as the output. The timestamp offsets explicitly identify instants; the expectation of a fresh successful result or a controlled rejection also follows from ordinary import behavior.

- Actual Behavior:
  The first observed failure occurs in pandas_to_table, reached from the import result handler. A TypeError says: 'Cannot use .astype to convert from timezone-aware dtype to timezone-naive dtype. Use obj.tz_localize(None) or obj.tz_convert('UTC').tz_localize(None) instead.' No fresh target Data output is emitted; the preceding control output remains and the summary is cleared. The UTC-equivalent control imports successfully.

- Affected Workflow and User Impact:
  The tested timezone-bearing CSV cannot be delivered as a new table through this importer. The retained output belongs to the earlier control and does not demonstrate successful import of the target file.

- Reproducibility:
  Consistently reproducible

### BUG-004: Uniform-offset timestamps fail conversion in CSV File Import

- Environment and Preconditions:
  Use target.csv with header when,id and two rows: 2024-01-01T12:00:00+01:00,1 and 2024-01-02T12:00:00+01:00,2. Set the first column to Time/Datetime and the second to Numeric in a shown CSV File Import widget. Use the standard comma-separated csv.excel dialect.

- Steps to Reproduce:
  1. Prepare the control CSV with the same header and IDs, using timezone-naive UTC-equivalent timestamps 2024-01-01T11:00:00 and 2024-01-02T11:00:00.
  2. Call OWCSVFileImport.set_selected_file(control_path, options) with the Time and Numeric column options, then commit; process Qt events for three seconds and inspect Data output.
  3. Call set_selected_file(target_path, options) and commit on the same widget; process events for three seconds and inspect the exception, summary and output.

- Expected Behavior:
  The importer should produce a fresh two-row table representing the timestamp instants, or show a controlled explanation if the specified timezone form is unsupported. It should not fail with an uncaught conversion exception.

- Basis for Expected Behavior:
  Orange User Manual, CSV File Import, Import Options lists Datetime as a column type and Data as the output. The timestamp offsets explicitly identify instants; the expectation of a fresh successful result or a controlled rejection also follows from ordinary import behavior.

- Actual Behavior:
  The first observed failure occurs in pandas_to_table, reached from the import result handler. A TypeError says: 'Cannot use .astype to convert from timezone-aware dtype to timezone-naive dtype. Use obj.tz_localize(None) or obj.tz_convert('UTC').tz_localize(None) instead.' No fresh target Data output is emitted; the preceding control output remains and the summary is cleared. The UTC-equivalent control imports successfully.

- Affected Workflow and User Impact:
  The tested timezone-bearing CSV cannot be delivered as a new table through this importer. The retained output belongs to the earlier control and does not demonstrate successful import of the target file.

- Reproducibility:
  Consistently reproducible

### BUG-005: DBSCAN chooses a zero neighborhood distance and fails on a single categorical feature

- Environment and Preconditions:
  Use the bundled Zoo table transformed to a domain containing only hair, with no class or meta columns. The table retains its 101 rows. Input preparation uses Table.transform in Python.

- Steps to Reproduce:
  1. Show OWDBSCAN, send the full bundled Iris table through set_data and handleNewSignals, and allow the default clustering update to complete as a control.
  2. Create the one-feature Zoo table with Domain([zoo.domain["hair"]]) and send it through the same handlers.
  3. Leave the default neighborhood-distance estimation in effect and inspect the update and captured exception.

- Expected Behavior:
  DBSCAN should use an admissible positive neighborhood distance or report that this input cannot be clustered with the chosen settings. Automatic parameter selection should not escape as an unhandled parameter error.

- Basis for Expected Behavior:
  Orange User Manual, DBSCAN, describes accepting Data and choosing a Neighborhood distance to produce cluster labels. DBSCAN requires a positive epsilon; the widget must either satisfy that constraint or communicate the limitation in a controlled way.

- Actual Behavior:
  The widget estimates eps=0.0 and raises InvalidParameterError: The 'eps' parameter of DBSCAN must be a float in the range (0.0, inf). Got 0.0 instead. The full Iris control works, but the single-feature target does not complete normal clustering.

- Affected Workflow and User Impact:
  Clustering this categorical-only input through the default DBSCAN component is blocked by the parameter failure.

- Reproducibility:
  Consistently reproducible

### BUG-006: Gamma fit legend swaps location and scale values in Distributions

- Environment and Preconditions:
  Use the bundled 150-row Iris table in Distributions, with sepal length as the attribute and the three Iris classes as split groups. Both recorded variants use this same fixture and fit selection.

- Steps to Reproduce:
  1. Show OWDistributions and pass Iris to set_data and handleNewSignals; inspect the initial histogram.
  2. Activate Gamma in the fitted-distribution combo by setting its current index and emitting its activated signal. Inspect the class legend.
  3. Compare the legend with the recorded scipy.stats.gamma.fit results for sepal length within each class.
  4. Activate Normal as a control and compare the setosa legend with the recorded scipy.stats.norm.fit result.

- Expected Behavior:
  The Gamma legend should attach loc to the fitted location and label the scale separately. For setosa, the fitted location is about 0.407402 and the scale about 0.026452.

- Basis for Expected Behavior:
  Orange User Manual, Distributions, lists Gamma under Fitted distribution. scipy.stats.gamma.fit returns shape, location and scale in that order; labels identifying these fitted parameters must agree with their roles. This expectation does not depend on choosing a rate-versus-scale convention for beta.

- Actual Behavior:
  The setosa legend reads α=173.854, β=0.407 (loc=0.026), while the recorded fit tuple is (173.853679, 0.407402, 0.026452). Thus loc displays the scale and beta displays the location. The other class legends show the same assignment pattern, including negative beta values equal to their fitted locations. The Normal control shows μ=5.006 and σ=0.349, matching its reference. Both recorded variants cover this parameter-label symptom.

- Affected Workflow and User Impact:
  The displayed Gamma parameters misidentify the fitted location and scale, preventing accurate interpretation of the legend even though a fitted curve is present.

- Reproducibility:
  Consistently reproducible

### BUG-007: Distributions leaves the histogram blank after changing a hidden fit to None

- Environment and Preconditions:
  Use the bundled Iris table in a shown Distributions widget, initially showing the ordinary sepal-length histogram with Fitted distribution set to None.

- Steps to Reproduce:
  1. Send Iris to OWDistributions through set_data and handleNewSignals and inspect the visible initial bars.
  2. Activate Gamma in the fitted-distribution combo, then call click() on the actual Hide bars checkbox to check it.
  3. Activate None in the fitted-distribution combo and process Qt events.
  4. Inspect the plot and the checked/enabled state of Hide bars.

- Expected Behavior:
  Selecting None should restore the ordinary histogram when Hide bars is unchecked. A disabled and unchecked Hide bars control should not leave the input distribution invisible.

- Basis for Expected Behavior:
  Orange User Manual, Distributions, states that continuous values are displayed as a histogram and that Hide bars hides the histogram to show only the fitted distribution. With no fit selected and Hide bars unchecked, the histogram is the applicable display.

- Actual Behavior:
  After switching from Gamma with hidden bars to None, Hide bars becomes unchecked and disabled, but the plot remains blank. The widget still has the 150-row input. The initial None state displayed the histogram normally.

- Affected Workflow and User Impact:
  After this display transition, the user cannot inspect the input distribution in the plot despite the controls indicating that bars are not hidden.

- Reproducibility:
  Consistently reproducible

### BUG-008: An annotated Excel save reloads its type header as an extra data row

- Environment and Preconditions:
  Use Iris transformed in Python to its four continuous attributes, with no class or meta variables: 150 rows. Enable type annotations in Save Data. The recorded target file is no_class.xlsx; the control is no_class.tab.

- Steps to Reproduce:
  1. Show OWSave, pass the transformed table to its dataset handler and call handleNewSignals.
  2. For the control, set filename to no_class.tab, choose the TabReader save filter, set add_type_annotations=True, and call do_save. Load the saved file with OWFile.add_path and load_data.
  3. Using the same input, set filename to no_class.xlsx, choose the ExcelReader save filter, retain add_type_annotations=True, and call do_save.
  4. Load no_class.xlsx through OWFile.add_path and load_data and compare its row count, attributes and metas with the input.

- Expected Behavior:
  The annotated Excel file should reload as 150 observations with four continuous attributes. Type and role header rows should remain metadata rather than becoming observations.

- Basis for Expected Behavior:
  Orange User Manual, Save Data, lists Excel (.xlsx) among supported formats and describes adding type information to the header. File supports Excel input. The save/load invariant requires a format produced with supported annotations to preserve rows and variable types.

- Actual Behavior:
  The Excel reload contains 151 rows. The continuous-type annotation is interpreted as data; sepal width and petal width become categorical attributes, while sepal length and petal length become string metas. The annotated TAB control reloads with the original 150 rows and four continuous attributes.

- Affected Workflow and User Impact:
  Saving and reopening this table as annotated Excel changes both its number of observations and its schema, so the reloaded table is unsuitable as an equivalent replacement for the original.

- Reproducibility:
  Consistently reproducible

### BUG-009: A zero-row table raises a reshape exception in Feature Statistics

- Environment and Preconditions:
  Use the bundled Iris domain, first with all 150 rows and then with zero rows, obtained as iris[:0]. The empty input retains the original variables.

- Steps to Reproduce:
  1. Show OWFeatureStatistics and pass the full Iris table through set_data and handleNewSignals; inspect the populated statistics.
  2. Replace the input with iris[:0] through the same handlers and process Qt events.
  3. Inspect the captured exception and resulting statistics view.

- Expected Behavior:
  Feature Statistics should handle an empty result by showing no statistics or a controlled message, without an uncaught exception.

- Basis for Expected Behavior:
  Orange User Manual, Feature Statistics, describes computing statistics from an input dataset. An empty table is a normal possible result of filtering; the basic handling expectation is a controlled empty state.

- Actual Behavior:
  The empty input raises ValueError: cannot reshape array of size 0 into shape (0,newaxis). The full 150-row control displays statistics normally.

- Affected Workflow and User Impact:
  Inspecting an empty filtered result interrupts the normal statistics update in this component.

- Reproducibility:
  Consistently reproducible

### BUG-010: FreeViz hides variable names at the default horizontal and vertical anchors

- Environment and Preconditions:
  Use a fresh shown FreeViz widget with the bundled Iris table and its four numeric features. Leave the initial anchor placement Circular.

- Steps to Reproduce:
  1. Send Iris to OWFreeViz through set_data and handleNewSignals and inspect the four cardinal-direction anchors.
  2. Locate the right-hand anchor at projection position (1, 0). Send a viewport left-button press, eight move events with the button held, and a release, ending 8 pixels left and 35 pixels above the starting point.
  3. Process events and compare the anchor labels before and after that drag.

- Expected Behavior:
  Visible feature axes should be identifiable by their variable names, including at the default circular positions. Moving an anchor slightly should not be required to reveal its name.

- Basis for Expected Behavior:
  Orange User Manual, FreeViz, describes attribute anchors, circular initialization and manually moving anchors. The plotted feature axes must provide their variable identities to make those controls interpretable.

- Actual Behavior:
  All four axis lines appear initially, but their feature names are invisible. Dragging the right-hand anchor to approximately (0.9769, 0.1044) reveals sepal length; the other three anchors remain at cardinal positions with hidden names.

- Affected Workflow and User Impact:
  The default projection does not identify the four visible feature axes by name, making the projection and manual anchor editing harder to interpret.

- Reproducibility:
  Consistently reproducible

### BUG-011: Heat Map fails to set its color range when every numeric value is missing

- Environment and Preconditions:
  Two inputs were exercised: (A) a five-row table with continuous columns a, b and c, all NaN; (B) a 101-row Zoo-derived table containing eggs and milk, with categorical codes relabelled no/yes and then converted to Numeric by Edit Domain, leaving both columns all NaN. Heat Map row and column clustering are left at None.

- Steps to Reproduce:
  1. Show OWHeatMap and send full Iris through set_dataset and handleNewSignals as a normal display control.
  2. Variant A: construct the 5×3 all-NaN numeric table and send it to Heat Map through set_dataset and handleNewSignals.
  3. Variant B: show OWEditDomain with the two-column Zoo-derived no/yes input; select each variable in its variable view, activate Numeric in the visible type combo, and call commit.
  4. Forward the actual Edit Domain output, containing 101 rows and two all-NaN numeric columns, to a Heat Map component through set_dataset and handleNewSignals; inspect the range failure.
  5. For the boundary control, use fresh components to convert only eggs to Numeric while retaining finite numeric legs, then forward that output to Heat Map.

- Expected Behavior:
  When no finite numeric values exist, Heat Map should show a controlled empty/missing-data state or an explanatory message. It should not attempt to install an invalid NaN color range.

- Basis for Expected Behavior:
  Orange User Manual, Heat Map, describes numeric data represented by cell colors. A finite scale cannot be derived from an all-missing matrix, so basic input handling requires a controlled no-range case rather than a plotting exception.

- Actual Behavior:
  Both the direct all-NaN table and the Edit Domain output raise a plotting exception with the message Not setting range to [nan, nan]. The initial Iris control displays normally. The fresh boundary control with an all-missing eggs column and finite legs displays without that exception.

- Affected Workflow and User Impact:
  The component cannot visualize the two tested inputs containing no finite numeric values. The successful mixed missing/finite control limits the finding to the all-missing range case.

- Reproducibility:
  Consistently reproducible

### BUG-012: File preserves a UTF-8 BOM inside the first CSV column name

- Environment and Preconditions:
  Use target.csv containing the UTF-8 byte-order signature EF BB BF followed by the text alpha,beta, then rows 1,2 and 3,4. The control file contains identical text without the signature.

- Steps to Reproduce:
  1. Show OWFile, call add_path with control.csv and load_data, and forward its actual output to OWTable.set_dataset followed by handleNewSignals.
  2. Load target.csv through the same File route and forward its output to Data Table.
  3. Inspect the resulting variable names and the displayed table.

- Expected Behavior:
  Both inputs should produce first-column name alpha and second-column name beta. A leading UTF-8 encoding signature should not become part of a column identifier.

- Basis for Expected Behavior:
  Orange User Manual, File, supports CSV input. The Unicode UTF-8 BOM is an optional leading encoding signature; when used as that signature, it is not part of the first header field.

- Actual Behavior:
  The target imports two rows, but the first variable name is U+FEFF followed by alpha, represented as \ufeffalpha. The control first-column name is alpha. The second name remains beta in both files.

- Affected Workflow and User Impact:
  The imported target schema contains an invisible extra character in its first field name, so its identifier differs from the intended header. No downstream lookup or join failure was executed in this check.

- Reproducibility:
  Consistently reproducible

### BUG-013: Manifold Learning stays at zero components after valid features are restored

- Environment and Preconditions:
  Use a shown Manifold Learning widget with full Iris, then a 150-row Iris-derived table retaining the class but no attributes, followed by full Iris again. Leave other settings at their initial defaults.

- Steps to Reproduce:
  1. Send full Iris to OWManifoldLearning through set_data and handleNewSignals and inspect the two-component output.
  2. Prepare iris.transform(Domain([], iris.domain.class_vars)) and send it through the same handlers.
  3. Restore the original full Iris input to that same widget.
  4. Inspect n_components, the Transformed Data output and the captured exception after restoration.

- Expected Behavior:
  Restoring a valid input should permit a valid positive component count and a usable transformed table, without requiring recovery from a hidden zero-component state.

- Basis for Expected Behavior:
  Orange User Manual, Manifold Learning, identifies Output as the number of reduced features/components. Ordinary state recovery requires the component constraint to remain valid when the original supported data returns; the initial successful output confirms this input is usable.

- Actual Behavior:
  The initial full Iris input produces 150 rows with two components. The no-feature input changes the component count to zero and shows a controlled SimpleImputer zero-feature message. After full Iris is restored, n_components remains zero, Transformed Data is None, and an IndexError is captured: index 0 is out of bounds for axis 1 with size 0.

- Affected Workflow and User Impact:
  A temporary no-feature input leaves the component unable to resume the previously working dimensionality-reduction operation when its original data returns.

- Reproducibility:
  Consistently reproducible

### BUG-014: Selecting None regularization prevents SGD regression from fitting

- Environment and Preconditions:
  Use four regression rows with continuous x=[0,1,2,3] and target y=[0,2,4,6] in a shown Stochastic Gradient Descent widget. The deployed scikit-learn version is 1.5.2.

- Steps to Reproduce:
  1. Construct the regression table in Python and send it to OWSGD through set_data and handleNewSignals; inspect the initial Ridge model control.
  2. Activate index 0, None, in penalty_combo and call apply; process events and inspect Model and the visible fitting message.
  3. Restore index 2, Ridge, in the same combo, call apply, and inspect the control result.

- Expected Behavior:
  The offered None regularization option should fit an unregularized model on this valid input.

- Basis for Expected Behavior:
  Orange User Manual, Stochastic Gradient Descent, Regularization norms explicitly lists None and describes Apply as committing the settings. Selecting that option should translate to an admissible no-penalty configuration for the installed learner.

- Actual Behavior:
  None produces no Model and shows Fitting failed: The 'penalty' parameter of SGDRegressor must be a str among {'l2', 'elasticnet', 'l1'} or None. Got 'none' instead. Both the initial and restored Ridge settings fit successfully on the same data.

- Affected Workflow and User Impact:
  The widget cannot produce the requested unregularized regression model using its exposed None option on this deployment.

- Reproducibility:
  Consistently reproducible

### BUG-015: Concatenate fails when ignoring column names and placing Source ID in the class

- Environment and Preconditions:
  Use two named, two-row tables with two continuous attributes each. first has columns x,y and rows [1,2],[3,4]; second has columns otherx,othery and rows [5,6],[7,8].

- Steps to Reproduce:
  1. Show OWConcatenate. Pass first to set_primary_data, insert second with insert_more_data(0, second), and call handleNewSignals.
  2. Inspect the initial four-row output before enabling the target options.
  3. Call click() on the actual Ignore names and Source IDs controls. Activate the Source ID placement combo option containing class.
  4. Invoke commit.now and inspect the exception and whether a newly configured output is emitted.

- Expected Behavior:
  Matching continuous columns should concatenate by position when names are ignored, with a source identifier in the class role and four output rows.

- Basis for Expected Behavior:
  Orange User Manual, Concatenate, states that tables are concatenated vertically, that Ignore names can combine matching column types, and that source identification can be added with class as the default role. The combination should produce the configured output.

- Actual Behavior:
  The target configuration raises AttributeError: 'Table' object has no attribute 'Table'. It does not emit the requested newly configured table; the previously emitted output remains. The initial concatenation before those options produced four rows.

- Affected Workflow and User Impact:
  The tested combination cannot deliver a concatenated table with the requested class-role source identifiers and positional column matching.

- Reproducibility:
  Consistently reproducible

### BUG-016: Predictions exports a signed error of +2 as a missing value

- Environment and Preconditions:
  Train Orange MeanLearner in Python on three rows with x=[0,1,2] and y=[0,0,0]. Use a test table with the same x values and actual targets [-2,2,3]. The model predicts zero for every test row.

- Steps to Reproduce:
  1. Show OWPredictions and provide the trained mean model through insert_predictor(0, model).
  2. Pass the three-row test table through set_data and handleNewSignals, then call commit.
  3. Inspect the error display and the numeric mean (error) meta in the actual Selected Predictions output.
  4. Compare that meta with prediction minus actual for each row: [2,-2,-3].

- Expected Behavior:
  The output error values should be the finite signed differences [2,-2,-3]; the first value +2 should remain numeric.

- Basis for Expected Behavior:
  The widget presents prediction errors for supplied actual targets. Under the signed-error convention used in this check, prediction minus actual is 0−(−2)=2, 0−2=−2 and 0−3=−3. Exported error values should preserve those computed numbers rather than replacing an ordinary finite result with missing data.

- Actual Behavior:
  The first error is displayed as 2, but Selected Predictions contains prediction/error pairs [0,NaN], [0,-2] and [0,-3]. Predictions themselves are all zero, and the negative error values remain intact.

- Affected Workflow and User Impact:
  The emitted prediction table loses the valid +2 error value, so downstream consumers receive a missing error for that row rather than the displayed result.

- Reproducibility:
  Consistently reproducible

### BUG-017: Converting historical year strings to Time silently loses 1600 and 1650

- Environment and Preconditions:
  Use target.tab with a single string meta column year and values 1600, 1650 and 1700. Its three Orange TAB header lines are year, string and meta. The control uses the same schema with 2000, 2001 and 2002.

- Steps to Reproduce:
  1. Load control.tab through OWFile.add_path and load_data, and send the actual output to a shown OWEditDomain through set_data and handleNewSignals.
  2. Select year in the variable view, activate Time in the visible type combo, and call commit; inspect the output.
  3. Repeat the same component route with target.tab, then inspect its Time meta values and active errors or warnings.

- Expected Behavior:
  Valid nonmissing year strings should convert to the corresponding dates, or produce an explicit range/unsupported-value message if they cannot be represented. Unsupported conversion must not silently turn them into missing values.

- Basis for Expected Behavior:
  Orange User Manual, Edit Domain, describes changing variable types and applying the changes. For a conversion from explicit year strings to Time, the basic preservation expectation is that each source value is represented or a conversion limitation is made clear.

- Actual Behavior:
  The target Time meta contains NaN, NaN and -8520336000 seconds for 1600, 1650 and 1700 respectively, with no active Error or Warning. The control converts 2000, 2001 and 2002 to finite epochs 946684800, 978307200 and 1009843200.

- Affected Workflow and User Impact:
  The conversion silently removes the first two supplied historical dates from the emitted table, leaving missing values where nonmissing source strings existed.

- Reproducibility:
  Consistently reproducible

### BUG-018: Reloading categorical values leaves old Scatter Plot axis labels

- Environment and Preconditions:
  Use a four-row typed TAB file reload.tab with columns category (discrete) and y (continuous), category codes alternating 0,1 and y values 1,2,3,4. Two variants were checked: category names 1/2 replaced by a/b, and oldA/oldB replaced by newA/newB. Keep the column names and category codes unchanged.

- Steps to Reproduce:
  1. Write the three TAB header lines category&lt;TAB&gt;y, d&lt;TAB&gt;c and an empty flags line, followed by the four rows for the old category names.
  2. Load the file through OWFile.add_path and load_data. Forward its actual output to OWScatterPlot.set_data and handleNewSignals, and choose category/y axes using set_shown_attributes.
  3. Overwrite the same file with the corresponding replacement category names. Call the existing File widget load_data and forward the new output to the same Scatter Plot, again setting category/y axes.
  4. Inspect the bottom-axis ticks and current input domain. Apply this sequence separately to both named variants.
  5. For each variant, send the replacement table to a fresh Scatter Plot and select the same axes as a control.

- Expected Behavior:
  After reload, axis ticks should show a/b in the first variant and newA/newB in the second, matching the current category values.

- Basis for Expected Behavior:
  Orange User Manual, Scatter Plot, describes the selected X and Y attributes as the plotted axes. A categorical axis must label the values of its current input variable, including after File reload replaces those values.

- Actual Behavior:
  The reused plot retains ticks 1/2 after its input domain changes to a/b. In the other variant, it retains oldA/oldB after the domain changes to newA/newB. The new input tables have the expected replacement values and unchanged numeric codes. Fresh plots show a/b and newA/newB correctly.

- Affected Workflow and User Impact:
  The existing plot identifies current points with obsolete category names after a file reload, producing a misleading axis even though the data update reaches the widget.

- Reproducibility:
  Consistently reproducible

### BUG-019: Selecting Logistic loss prevents SGD classification from fitting

- Environment and Preconditions:
  Use the bundled 150-row Iris classification table in a shown Stochastic Gradient Descent widget with scikit-learn 1.5.2.

- Steps to Reproduce:
  1. Send Iris to OWSGD through set_data and handleNewSignals and inspect the initial Hinge model control.
  2. Activate index 1, Logistic Regression, in cls_loss_function_combo and call apply; process events and inspect the Model output and fitting message.
  3. Restore index 0, Hinge, call apply and inspect the control result.

- Expected Behavior:
  The offered Logistic Regression loss should produce a fitted classification model on Iris.

- Basis for Expected Behavior:
  Orange User Manual, Stochastic Gradient Descent, Algorithm parameters explicitly lists Logistic Regression among classification loss functions. The selected option must map to a loss accepted by the installed learner.

- Actual Behavior:
  The Logistic selection produces no Model and shows Fitting failed: the SGDClassifier loss parameter received 'log' instead of an accepted value such as 'log_loss'. The initial and restored Hinge settings both fit successfully on the same input.

- Affected Workflow and User Impact:
  The widget cannot train the requested logistic-loss classifier through that exposed option on the tested deployment.

- Reproducibility:
  Consistently reproducible

### BUG-020: Tree Viewer omits a class name containing angle brackets

- Environment and Preconditions:
  Use Iris numeric attributes with the three class labels replaced by the literal strings &lt;script&gt;, A&amp;B and normal, retaining 50 rows in each class. Train Orange TreeLearner on this table in Python.

- Steps to Reproduce:
  1. Construct the relabelled table and fit TreeLearner()(data).
  2. Show OWTreeGraph and pass the actual trained model to its ctree input handler.
  3. Process Qt events and inspect the pure 50-of-50 leaf corresponding to the first class, alongside the other class labels.

- Expected Behavior:
  The first class should appear as the literal text &lt;script&gt;, just as other class names identify their nodes.

- Basis for Expected Behavior:
  Orange User Manual, Tree Viewer, describes displaying the trained tree and class information. A class label is input data; angle brackets within it must not erase its visible identity when rendered in a node.

- Actual Behavior:
  The pure leaf for the &lt;script&gt; class shows 100% and 50/50 but omits the literal class name. Other labels, including A&amp;B and normal, appear in the tree.

- Affected Workflow and User Impact:
  The displayed tree leaves one class unnamed, preventing that node from communicating the class identity represented by its prediction.

- Reproducibility:
  Consistently reproducible

### BUG-021: Violin Plot renders a Time variable as unlabeled epoch-scale numbers

- Environment and Preconditions:
  Use 50 values 1700000000 + i×86400 for i=0…49. In the target, the sole attribute date is TimeVariable(have_date=True, have_time=True); in the control, the same numbers are a ContinuousVariable named value.

- Steps to Reproduce:
  1. Construct the numeric control table and pass it to a fresh shown OWViolinPlot through set_data and handleNewSignals; inspect the value axis.
  2. Construct the target table with the same values and the TimeVariable date, and send it through the same handlers to a fresh Violin Plot.
  3. Inspect the target axis title and tick labels.

- Expected Behavior:
  The axis should communicate the dates/times represented by the Time variable, or explicitly identify an interpretable time unit and reference if a numeric representation is used.

- Basis for Expected Behavior:
  Orange User Manual, Violin Plot, describes visualizing the distribution of a quantitative variable. The concrete expectation here follows from the declared TimeVariable semantics and the need for axis labels to identify the represented values; the manual does not explicitly promise a particular date-format string.

- Actual Behavior:
  The target axis is labelled date (x1e+09), with ticks around 1.699–1.705, exposing the raw epoch-scale numbers without date labels or a stated time unit/reference. The numeric control appropriately uses the same scale for its ordinary continuous value attribute.

- Affected Workflow and User Impact:
  The plotted temporal distribution cannot be read directly as calendar dates from its displayed axis, despite the input being explicitly typed as Time.

- Reproducibility:
  Consistently reproducible

### BUG-022: Nomogram Report embeds a blank strip instead of its visible chart

- Environment and Preconditions:
  Train Orange NaiveBayesLearner on the bundled Iris table in Python, and display it in Nomogram with Iris also supplied as Data. Confirm that all four feature rows are visible before reporting. Use an Iris Scatter Plot as the export control.

- Steps to Reproduce:
  1. Show OWNomogram, call set_classifier with the fitted Naive Bayes model, pass Iris to set_data and handleNewSignals, and inspect the visible feature rows.
  2. Invoke the actual Nomogram show_report handler and inspect the collected report HTML and its embedded PNG. Invoke the Scatter Plot show_report handler as the control.
  3. Open the collected target HTML in Orange Report; wait for loadFinished and for embedded images to complete, then inspect the rendered report.
  4. Invoke Orange Report.save_report, select an HTML filename through the actual QFileDialog, and inspect the saved HTML image content. The dialog selection is performed programmatically by the harness.

- Expected Behavior:
  The report visualization should contain the feature rows shown in Nomogram, and saving that report as HTML should preserve the chart.

- Basis for Expected Behavior:
  Orange User Manual, Report, states that widgets report parameters and visualizations and that reports can be saved as HTML. The visible Nomogram chart is the visualization expected in its report section.

- Actual Behavior:
  The report embeds an all-white PNG of 805×51 pixels (337 bytes), although the source Nomogram shows four feature rows. The loaded report preview and the HTML saved through Save Report retain that blank image. The Scatter Plot control embeds a nonblank 779×706 image.

- Affected Workflow and User Impact:
  The report and its saved HTML omit the displayed model explanation, preventing this Nomogram chart from being included in the report through the exercised route.

- Reproducibility:
  Consistently reproducible

### BUG-023: Copy to Clipboard from Nomogram produces a blank image

- Environment and Preconditions:
  Train Orange NaiveBayesLearner on bundled Iris in Python and display the model and Iris data in a shown Nomogram. Confirm its four feature rows are visible. Use an Iris Scatter Plot as a clipboard control.

- Steps to Reproduce:
  1. Show OWNomogram, call set_classifier with the fitted model, send Iris through set_data and handleNewSignals, and inspect the visible chart.
  2. Call the actual Scatter Plot copy_to_clipboard handler and inspect QApplication.clipboard().image() as the control.
  3. Call the actual Nomogram copy_to_clipboard handler, process Qt events and save the resulting QApplication clipboard image for inspection.

- Expected Behavior:
  The clipboard bitmap should contain the visible Nomogram feature rows and scales.

- Basis for Expected Behavior:
  Orange User Manual, Exporting Visualizations, Saving a plot, describes copying the plot as a PNG image to the clipboard. The expectation concerns the copy handler result.

- Actual Behavior:
  The Nomogram clipboard image is non-null but entirely white, measuring only 805×51 pixels. The source widget visibly contains the four feature rows. The Scatter Plot control produces a nonblank 779×706 image.

- Affected Workflow and User Impact:
  Copying this Nomogram cannot transfer its displayed model explanation as a bitmap to another document or image consumer.

- Reproducibility:
  Consistently reproducible
