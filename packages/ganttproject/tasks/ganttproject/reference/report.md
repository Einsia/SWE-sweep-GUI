# GanttProject QA Report

Fixed commit: `522cbe9b1519c118ded5d5c18711c7b46cffbb67`. The reference set comprises 27 selected real-runtime reports.

### BUG-001: Importing a .gan project with Replace omits its one-off holiday

**Environment and Preconditions:** On the pinned GanttProject 3.4.3396 desktop, use source-holiday.gan, a .gan file with unique task UIDs and a one-off holiday on July 3, 2024. Opening it directly shows the holiday in Project Properties \> Calendar. Start a fresh project with no one-off holidays.

**Steps to Reproduce:**

1. Open source-holiday.gan and confirm its Calendar \> One-off table contains July 3, 2024 (Holiday).
2. Create a new empty project. Choose Project \> Import, select GanttProject .gan as the source format, and select /home/qa/work/source-holiday.gan.
3. Set Project calendar to 'replace existing' and click Import. Open Project \> Properties \> Calendar \> One-off, then save the imported project as import-replace-clean-0538.gan.

**Expected Behavior:** Replace should copy the source project's July 3, 2024 one-off holiday into the destination calendar.

**Basis for Expected Behavior:** The Import Wizard explicitly offers Project calendar: 'replace existing'. A replacement calendar should contain the source calendar's dates. The source project's Calendar \> One-off table confirms July 3 is present before import.

**Actual Behavior:** The source file opened normally and displayed July 3, 2024 as a Holiday. After import, the destination contained the imported tasks, but its Calendar \> One-off table was empty. The saved destination .gan file has no \<date\> entry under \<calendars\>, whereas source-holiday.gan has \<date year="2024" month="7" date="3" type="HOLIDAY"/\>.

**Affected Workflow and User Impact:** Importing a separate schedule into a combined project loses its one-off nonworking day. The test also showed imported task dates differing from the source.

**Reproducibility:** Consistently reproducible

### BUG-002: Saved Uncompleted Tasks filter is disabled when the project is reopened

**Environment and Preconditions:** On the pinned GanttProject 3.4.3396 desktop, use filter-probe-0623.gan. Its task table contains two 100%-complete tasks (Create draft of architecture and Pre-design) and incomplete tasks. The file was saved from the application with the Uncompleted tasks filter active.

**Steps to Reproduce:**

1. In the Gantt view, open the filter menu above the task table and select Uncompleted tasks. Confirm the two complete rows disappear and the table says 2 tasks hidden.
2. Save the project as filter-probe-0623.gan. Reopen that file through Project \> Open \> My Projects.
3. Inspect the task table and filter status. Open the same filter menu and select Uncompleted tasks again as a control.

**Expected Behavior:** The reopened project should retain the saved active filter: the two completed tasks should remain hidden until the user changes the filter.

**Basis for Expected Behavior:** The filter menu names the view Uncompleted tasks, and the application displays 2 tasks hidden while it is active. Saving and reopening a project is expected to preserve its saved view selection; issue \#2589 explicitly describes this expected state. The saved .gan format has filter settings for this view.

**Actual Behavior:** Before saving, 2 tasks hidden was visible and both complete rows were absent. After reopening filter-probe-0623.gan, both complete rows were visible and the hidden-task message was gone. The saved file contains filter.completedTasks is-enabled=false. Selecting Uncompleted tasks again immediately restored 2 tasks hidden and removed those rows.

**Affected Workflow and User Impact:** A user who saves a focused view of remaining work sees completed tasks again on reopening and must reapply the filter before reviewing the schedule.

**Reproducibility:** Consistently reproducible

### BUG-003: Task Properties shows saved Earliest begin and Milestone values as unchecked

**Environment and Preconditions:** Earliest begin scenario: On the pinned GanttProject 3.4.3396 desktop, open column-begin-hidden-0644.gan. Task\_50 begins May 20, 2024 and has no Earliest begin constraint; task\_51 can serve as a Name persistence control. Milestone scenario: On the pinned GanttProject 3.4.3396 desktop, create a fresh project and task\_0. The task starts May 19, 2024. Set Duration to 3 and confirm it appears as an ordinary three-day bar ending May 21.

**Steps to Reproduce:**

1. Earliest begin scenario: Open task\_50 Properties, check Earliest begin and set May 22, 2024, then click OK.
2. Earliest begin scenario: Reopen task\_50 Properties. Save as earliest-begin-0651.gan, reopen that project, and inspect task\_50 Properties again.
3. Earliest begin scenario: As a control, rename task\_51 ControlPersist and reopen its Properties.
4. Milestone scenario: Open task\_0 Properties, check Milestone and click OK. Confirm the chart changes from a bar to a diamond.
5. Milestone scenario: Reopen task\_0 Properties and inspect the Milestone checkbox. Save the project as milestone-probe-0721.gan, reopen it through Project \> Open \> Recent Documents, and inspect Properties again.
6. Milestone scenario: As a control, try setting Duration to 3 while the checkbox looks off. Then explicitly toggle Milestone on and off and set Duration to 3.

**Expected Behavior:** Earliest begin scenario: Earliest begin should remain checked with May 22 shown after confirming the dialog and reopening the project. Milestone scenario: A task stored and drawn as a milestone should show Milestone checked when its Properties dialog is reopened. Editing the task should reflect that state.

**Basis for Expected Behavior:** Earliest begin scenario: Task Properties presents Earliest begin as an editable scheduling constraint with a date; confirming a selected option should preserve its displayed state. The application saved task\_50 with thirdDate-constraint=1, confirming that a constraint remained in the project data. Milestone scenario: The Properties checkbox is labeled Milestone and sets the chart's milestone diamond. The application-saved task XML records meeting=true and duration=0; the ordinary three-day control task had a three-day chart bar.

**Actual Behavior:** Earliest begin scenario: After the first OK, task\_50 moved to May 22, but reopening Properties showed Earliest begin unchecked. The same unchecked state appeared after reopening earliest-begin-0651.gan, even though its task\_50 XML contains thirdDate=2024-05-22 and thirdDate-constraint=1. The May 22 date remained visible. The separate task\_51 Name change to ControlPersist persisted on reopen. Milestone scenario: After conversion, the chart showed a diamond, but Properties showed Milestone unchecked immediately and after reopening the saved file. milestone-probe-0721.gan records meeting=true and duration=0. Entering Duration 3 without explicitly toggling the visually unchecked box left the diamond and one-day display. Toggling the box on then off and entering 3 restored a regular three-day bar.

**Affected Workflow and User Impact:** Earliest begin scenario: The Properties dialog misrepresents a stored schedule constraint. A planner may treat the task as unconstrained or unintentionally change its constraint while editing; loss of the stored constraint or downstream scheduling was not observed. Milestone scenario: Task Properties misrepresents a milestone's current state. A planner may change Duration while believing the task is already ordinary, yet leave it as a milestone. This report does not claim the original \#2453 table/chart discrepancy.

**Reproducibility:** Consistently reproducible

### BUG-004: PNG export writes to the previous File path while reporting the newly typed path

**Environment and Preconditions:** Pinned GanttProject 3.4.3396 on Ubuntu 22.04.3/Xorg, with the saved boolean-flag-0741.gan project open. Use Project \> Export \> Raster image file, PNG. In the current GUI session the wizard has a previous PNG destination. Each new absolute path below does not exist before its export.

**Steps to Reproduce:**

1. Open Project \> Export, choose Raster image file \> PNG, then Next. Replace File with /home/qa/work/color-red-0915.png and press Tab. Capture the visible field, click Export, and inspect the success message and files on disk.
2. Use Back then Next to return to the File page. Replace File with /home/qa/work/color-back-0921.png, press Tab, export, and inspect both requested and previous paths.
3. Close the wizard, open Project \> Export again, select PNG, and enter /home/qa/work/export-fresh-0923.png with Tab. Export and inspect the requested and previous paths.

**Expected Behavior:** Each PNG should be written to the current File value, which the success page reports as 'Written to'.

**Basis for Expected Behavior:** The wizard labels this editable destination File and repeats the typed value in its 'Written to' success message. The PNG data is a valid export, so a successful export should exist at that stated destination.

**Actual Behavior:** The first success page reported color-red-0915.png, but that path was absent and nested-repeat-0902.png was updated. The second reported color-back-0921.png, but that path was absent and color-red-0915.png appeared. After closing and reopening the wizard, the third reported export-fresh-0923.png, but that path was absent and color-back-0921.png appeared. All three actual PNGs were 28,442 bytes with the same SHA256. Thus the physical output followed the preceding File value by one export despite Tab and a fresh wizard.

**Affected Workflow and User Impact:** A planner exporting a chart can see a success message for a file that does not exist, while the prior destination receives the new image. Repeated exports can overwrite or unexpectedly create the previous report path.

**Reproducibility:** Consistently reproducible

### BUG-005: Clicking another task discards an in-progress inline task-name edit

**Environment and Preconditions:** Pinned GanttProject 3.4.3396 on Ubuntu 22.04.3/Xorg. Open a disposable saved project with task\_50 and adjacent task\_51 visible in the Gantt task table; task\_50 initially has its original name.

**Steps to Reproduce:**

1. Select task\_50's Name cell, press F2, replace its selected name with LossQA, and leave the inline editor open.
2. Click task\_51 without pressing Enter or Escape. Inspect task\_50's Name cell.
3. As controls, edit task\_50's Name again with F2 and press Enter, then save the project; separately type another replacement and press Escape.

**Expected Behavior:** Clicking another task should commit the valid inline name change; Escape should cancel it.

**Basis for Expected Behavior:** Issue \#222 explicitly describes click-away as a normal way to finish successive task-table edits and Escape as the cancellation action. The same GUI accepts the name and saves it when Enter is used.

**Actual Behavior:** The inline editor visibly held LossQA, but clicking task\_51 restored the previously saved EnterControl name without a warning or dirty-state marker. In contrast, pressing Enter committed EnterControl and the saved .gan records task id=50 name=EnterControl; pressing Escape left that name unchanged.

**Affected Workflow and User Impact:** A planner editing several task names by clicking through rows can silently lose a typed name and believe it was recorded. The demonstrated failure is the F2 inline editor's click-away path; double-click opened Task Properties in this build.

**Reproducibility:** Consistently reproducible

### BUG-006: Collapsing a summary leaves dependency arrows pointing into empty chart space

**Environment and Preconditions:** Pinned GanttProject 3.4.3396 on Ubuntu 22.04.3/Xorg. Open the original issue \#2634 attachment Bad\_Association\_Lines.gan. It contains four tasks with unique IDs and UIDs: milestone Batch 3 TE Kit depends on H/W Purchase and Sys.8 Assembly, which are children of Systems 8-9. The summary starts expanded.

**Steps to Reproduce:**

1. Open Bad\_Association\_Lines.gan and inspect both dependency lines while Systems 8-9 is expanded.
2. Click the disclosure arrow beside Systems 8-9 to collapse the summary. Inspect the endpoints of the lines from Batch 3 TE Kit.
3. Expand the summary and verify the lines reconnect to visible child bars; collapse it a second time.

**Expected Behavior:** When the child tasks are hidden by collapsing their summary, dependency lines to those children should be hidden or terminate at a visible summary/task endpoint, not at an empty row.

**Basis for Expected Behavior:** The expanded view shows both lines attached to the child task bars. Issue \#2634 names the same attached project and explicitly describes orphaned links after collapse. The project XML records Batch 3 TE Kit dependencies to task IDs 76 and 83, the two children of Systems 8-9; public issue metadata reports the complete body and zero comments.

**Actual Behavior:** Collapsing Systems 8-9 hides H/W Purchase and Sys.8 Assembly, yet both vertical dependency lines remain. Their arrowheads end around x=917-923, y=391, below the last visible row in otherwise empty chart space. Expanding restores the lines to the child bars. A second collapse recreates the same empty-space endpoints; the two collapsed screenshots have identical SHA256. The source .gan file stayed unchanged.

**Affected Workflow and User Impact:** A planner reviewing a compact schedule sees relationship arrows with no visible destination and cannot tell which task receives the dependency without expanding the summary. This can mislead dependency and critical-path review.

**Reproducibility:** Consistently reproducible

### BUG-007: Earliest begin on a summary task is saved but does not constrain its start

**Environment and Preconditions:** Pinned GanttProject 3.4.3396 on Ubuntu 22.04.3/Xorg. Open summary-input-1127.gan, the GUI-created two-task project: TabProbe is a summary with child TabAgain. Both initially start August 25, 2025. The source issue \#1771 describes a related parent/child constraint problem, but its reported parent-shifts behavior differs from this fixed build.

**Steps to Reproduce:**

1. Open summary-input-1127.gan. Open TabProbe Properties, check Earliest begin, enter September 1, 2025 and click OK.
2. Inspect both Begin date cells and save the project. Inspect the summary task in the saved .gan file or reopen Properties to confirm the September 1 constraint was stored.
3. As a control, set child TabAgain's Earliest begin to September 1 and click OK; inspect both dates. Then set the summary Earliest begin to September 8, click OK and inspect dates again.

**Expected Behavior:** A summary task constrained to begin no earlier than September 1 should not remain scheduled for August 25. After moving the child to September 1, raising the summary's earliest date to September 8 should move or otherwise reconcile the summary and children with that constraint.

**Basis for Expected Behavior:** The Properties dialog accepts Earliest begin on a summary task, and the saved .gan records thirdDate-constraint=1 with the chosen date. The same control on the child moves both displayed dates.

**Actual Behavior:** After checking September 1 on TabProbe, both displayed Begin dates remained August 25. The saved .gan has TabProbe start=2025-08-25, thirdDate=2025-09-01, thirdDate-constraint=1, and child start=2025-08-25. Setting the child's earliest date to September 1 immediately moved both rows to September 1. Setting the summary's earliest date again, now September 8, left both displayed rows at September 1; the second saved .gan records TabProbe start=2025-09-01 with thirdDate=2025-09-08 and thirdDate-constraint=1.

**Affected Workflow and User Impact:** A planner can save a minimum start date on a summary and still see that summary and its child scheduled before it, creating an internally inconsistent plan.

**Reproducibility:** Consistently reproducible

### BUG-008: Polish language setting leaves operational Settings labels in English after restart

**Environment and Preconditions:** Pinned GanttProject 3.4.3396 on Ubuntu 22.04.3/Xorg. Start with the English application UI. Polish (polski) is available in Edit \> Settings \> Application UI \> Language. The test uses the same VM, installed build and preferences across two normal restarts.

**Steps to Reproduce:**

1. Open Edit \> Settings \> Application UI, choose Polish (polski), and click Apply.
2. Normally close and reopen GanttProject. Confirm the menu labels are Polish, then open Edycja \> Ustawienia \> Ogólne and inspect the labels beside the table padding and storage controls.
3. Open the task-table Manage Columns dialog and inspect its labels. As a control, restore English in Settings, restart, and revisit the same Settings page.

**Expected Behavior:** When Polish is the persisted application language, operational Settings labels should be presented in Polish along with the neighboring menu, table, and setting labels.

**Basis for Expected Behavior:** The Language selector explicitly offers Polish. After restart, the same build translates the main menus, task headers, most Settings controls, and the Apply button into Polish. Issue \#24 reported a broader English-after-Polish problem, but the fixed build does switch much of the UI; this report is limited to surviving untranslated controls.

**Actual Behavior:** The persisted Language value is Polish and the main menus read Projekt, Edycja, Widok, Zadania, Osoby, Pomoc. The Polish Settings page nevertheless reads 'Table row padding', 'Storage options', 'Local documents directory', and 'Automatically open the most recent document'. The Polish Manage Columns dialog also reads 'Show in the table' and 'Built-in property'. Restoring English and restarting returns the menus and Settings page to English.

**Affected Workflow and User Impact:** A Polish-speaking user encounters English instructions in the application settings and column manager despite selecting the supported Polish UI, making those controls harder to identify. This is one localization group; the individual strings are not separate bugs.

**Reproducibility:** Consistently reproducible

### BUG-009: Searching for literal triple asterisks fails to find a task containing them

**Environment and Preconditions:** Pinned GanttProject 3.4.3396 on Ubuntu 22.04.3/Xorg. Open search-stars-probe.gan, whose task id=50 is saved as Follow up \*\*\*. The top-right search box is visible.

**Steps to Reproduce:**

1. Type Follow up in the search box and press Enter. Confirm the results popup lists Task Follow up \*\*\*.
2. Clear the field, type exactly \*\*\* and press Enter. Inspect the result and any error notification.
3. After a normal application restart on the same project, confirm Follow up still finds the task; repeat the exact \*\*\* query and compare the result.

**Expected Behavior:** The literal \*\*\* query should find the task containing those characters, or at least be handled without a parser error while preserving usable search.

**Basis for Expected Behavior:** The saved task name contains the exact three characters and ordinary text search finds the same task. The search field gives no regex-mode indication. Issue \#1880 explicitly describes using \*\*\* as a task marker and searching it.

**Actual Behavior:** The first exact \*\*\* query produced a Something went wrong notification with Dangling meta character near index 0 and no matching result. A subsequent Follow up query showed an empty popup for at least three seconds in that process. After a normal restart, Follow up returned Task Follow up \*\*\*. A second exact \*\*\* query again left no result, although it did not visibly repeat the notification; an ordinary Follow up query immediately returned the task afterward.

**Affected Workflow and User Impact:** A planner who marks tasks with \*\*\* cannot retrieve those marked tasks by that literal marker. The first observed parser error also temporarily disrupted ordinary search; whole-application failure was not observed.

**Reproducibility:** Consistently reproducible

### BUG-010: Search results popup remains on the desktop after minimizing GanttProject

**Environment and Preconditions:** Pinned GanttProject 3.4.3396 on Ubuntu 22.04.3/Xorg. Open search-stars-probe.gan and search for Follow up so the result popup shows Task Follow up \*\*\* beneath the top-right search field.

**Steps to Reproduce:**

1. With the search results popup visibly open, click the GanttProject window's minimize control.
2. Inspect the desktop where the main window used to be, then restore GanttProject and confirm the popup is still attached to the search field.
3. Minimize the main window a second time and inspect the desktop again.

**Expected Behavior:** Minimizing the application should hide its search results popup together with the main window.

**Basis for Expected Behavior:** The popup is a search result for the main window's top-right field and has no independent user workflow. Issue \#1880 explicitly reports that its search dropdown remains on top when the screen is minimized.

**Actual Behavior:** The GanttProject main window disappeared, but the Task Follow up \*\*\* results popup remained visible as an approximately 867-by-400-pixel floating rectangle on the bare Ubuntu desktop. Restoring the application put it back below the search field. A second minimization again left the popup over the desktop for at least two seconds.

**Affected Workflow and User Impact:** The stale results popup covers unrelated desktop content after a user minimizes the planner and can obscure other work or confuse which application owns the floating panel.

**Reproducibility:** Consistently reproducible

### BUG-011: A milestone remains labeled in both chart timelines after Show in timeline is cleared

**Environment and Preconditions:** Pinned GanttProject 3.4.3396 on Ubuntu 22.04.3/Xorg. Open the isolated sample-based project with milestone task id=17, Agreement on architectural plan, on July 1, 2024. It is saved with \`meeting=true\`; the top timeline initially displays its label in both charts.

**Steps to Reproduce:**

1. Open task id=17 Properties \> General and explicitly enable Show in timeline; confirm and save. The project XML timeline list contains 17,49.
2. Open its Properties again, toggle Show in timeline on and then off in that dialog, confirm, and save. Confirm the saved XML timeline list changes to 49 and no longer includes task id=17.
3. Inspect the top milestone labels in Gantt and Resources Chart, then normally close and reopen the saved off-state project in the same fixed application and inspect both charts again.

**Expected Behavior:** With Show in timeline cleared and the task removed from the saved timeline list, the Agreement on architectural plan milestone label should disappear from both chart timelines.

**Basis for Expected Behavior:** The task property is explicitly named Show in timeline, and saving the off-state removes id=17 from the project's \`\<timeline\>\` list while retaining the milestone task itself. Issue \#1895 reports a related Resource chart failure, although its Gantt comparison differs from this pin.

**Actual Behavior:** The on-state file records \`\<timeline\>\<!\[CDATA\[17,49\]\]\>\</timeline\>\`. The off-state file records \`\<timeline\>\<!\[CDATA\[49\]\]\>\</timeline\>\` while task id=17 remains \`meeting=true\`. Despite the saved removal, the Agreement on architectural plan label remains above the time grid in Gantt and Resources Chart immediately and after a normal application restart. The independent GanttProject 3.3 marker remains separately visible as a control.

**Affected Workflow and User Impact:** A planner cannot declutter either timeline by removing this milestone from Show in timeline, even though the saved file reflects the change. The lingering label can obstruct reading other timeline markers.

**Reproducibility:** Consistently reproducible

### BUG-012: An extensionless HTML export path creates report pages whose navigation links point to nonexistent .html files

**Environment and Preconditions:** Pinned GanttProject 3.4.3396 desktop on the Ubuntu 22.04/Xorg VM. Export an HTML report with the Samara theme into a writable directory using an extensionless destination. The extensionless target and .html control were both exercised in the fixed GUI.

**Steps to Reproduce:**

1. Open Project \> Export \> HTML report and type an absolute extensionless output path such as /home/qa/work/foobar into the destination field; wait for its file-field update, then complete the export.
2. Inspect the output directory for foobar, foobar-tasks, foobar-chart and foobar-resources. Open foobar and follow its Home, Tasks, Chart and Resources links.
3. As a control, enter /home/qa/work/foobar.html in the destination field and compare generated filenames with the links in the Samara HTML pages.

**Expected Behavior:** Every generated HTML navigation link should resolve to a generated report page, regardless of whether the entered destination has an extension; adding .html automatically would also satisfy this expectation.

**Basis for Expected Behavior:** The exporter offers an HTML report and the Samara template provides Home, Chart, Tasks and Resources navigation. Archived issue \#114 reports the same extensionless input and broken interpage links. The expected target is a working generated report, not a later-version behavior assumption.

**Actual Behavior:** The fixed desktop wrote an extensionless homepage and sibling pages, but their navigation hrefs add .html to those names. The linked .html files do not exist.

**Affected Workflow and User Impact:** A user who supplies an extensionless HTML report path receives a multi-page report whose built-in navigation targets the wrong filenames, preventing normal traversal of the exported project report.

**Reproducibility:** Consistently reproducible

### BUG-013: Refreshing Recent Documents reverses the saved most-recent-first order

**Environment and Preconditions:** Fixed GanttProject source commit 522cbe9b1519c118ded5d5c18711c7b46cffbb67. The recent-documents list contains at least two available local .gan files in most-recent-first order, for example C.gan, B.gan, A.gan. The fixed GUI was run on the Ubuntu 22.04/Xorg VM with the selected build.

**Steps to Reproduce:**

1. Prepare three distinct available projects. Open A.gan, then B.gan, then C.gan so the MRU order is C, B, A.
2. Open the Recent Documents view, which calls DocumentManager.loadRecentDocs, and allow its metadata refresh to finish.
3. Inspect the saved recent-document order and the next-launch 'open most recent document' choice; compare the original C, B, A order. Repeat the refresh to observe the flip back as a control.

**Expected Behavior:** Refreshing an available recent-document list should preserve its C, B, A order, leaving C as the most recent document on the next launch.

**Basis for Expected Behavior:** The feature is a most-recently-used list. The later PR \#2869 explicitly describes preserving its original order; the fixed version's API contract calls add(document,true) an insertion at the list head. An inspection refresh should not change which document was opened most recently.

**Actual Behavior:** Recent Documents initially listed task-id-999-1000.gan before sample.gan. Closing and reopening the view without opening a document reversed those entries; reopening again restored the original order.

**Affected Workflow and User Impact:** The next startup can offer an older document as the last project, and routine visits to Recent Documents alternates the displayed recent order without the user opening another file.

**Reproducibility:** Consistently reproducible

### BUG-014: Canceling Task Properties leaves a committed resource allocation change in place

**Environment and Preconditions:** Pinned GanttProject 3.4.3396 desktop on the Ubuntu 22.04/Xorg VM. A task has an existing resource assignment at 50%. Task Properties \> Resources permits editing its Units value before closing the dialog.

**Steps to Reproduce:**

1. Create a task, assign one resource at 50%, and confirm Task Properties with OK.
2. Reopen Task Properties \> Resources. Change the existing assignment's Units cell to 25% and press Enter or leave the cell so its edit-commit event fires.
3. Click Cancel, then reopen Task Properties \> Resources and compare the assignment's units with the original 50% value. As a control, use OK to restore 50%.

**Expected Behavior:** Cancel should discard the 25% edit; the existing assignment should remain at its observed 50%. OK should commit the edit.

**Basis for Expected Behavior:** The Cancel action's ordinary dialog contract is to discard edits. Archived issue \#308 describes the same cancellation failure with a separate 100%-to-25% example; the fixed Task Properties GUI control here began at 50%.

**Actual Behavior:** In the fixed Task Properties GUI, an existing assignment changed from 50% to 25% after its Units edit was committed. Cancel closed the dialog, but reopening still showed 25%; an OK action restored 50%.

**Affected Workflow and User Impact:** A planner can cancel a resource allocation edit yet keep the reduced allocation, changing workload and schedule assumptions without the intended confirmation.

**Reproducibility:** Consistently reproducible

### BUG-015: Clearing an Integer custom task cell stores zero instead of an empty value

**Environment and Preconditions:** Pinned GanttProject 3.4.3396 commit 522cbe9b1519c118ded5d5c18711c7b46cffbb67 on the Ubuntu 22.04/Xorg VM. In the real task table, add a custom Integer column named IntegerProbe with no default value. The source sample.gan is opened in an isolated user profile.

**Steps to Reproduce:**

1. Open Custom Columns, add IntegerProbe with Integer type and no default, then apply; observe that the task cell is blank.
2. Select the Create draft of architecture task's IntegerProbe cell, press F2, enter 7 and commit with Enter.
3. Press F2 on the same cell, select all, delete the text and commit with Enter. Save As integer-clear.gan and inspect that task's customproperty for IntegerProbe.

**Expected Behavior:** Clearing the custom value should restore the empty/null state, which is distinct from the numeric value 0.

**Basis for Expected Behavior:** A nullable custom Integer field starts blank and the archived issue \#451 specifically asks to remove an entered value. A user must be able to distinguish 'no value' from zero in custom data.

**Actual Behavior:** The IntegerProbe cell started blank. After entering 7, clearing the edit with Ctrl+A, Backspace and Enter made the cell show 0. Save As wrote a customproperty for that task with value="0" in integer-clear.gan; neighboring tasks without a value have no IntegerProbe customproperty.

**Affected Workflow and User Impact:** A planner cannot remove an incorrect integer custom value through the task table; replacing it with 0 changes the meaning of reports and filters that distinguish missing data from a real zero.

**Reproducibility:** Consistently reproducible

### BUG-016: Canceling Settings retains a changed Gantt chart checkbox value

**Environment and Preconditions:** Pinned GanttProject 3.4.3396 desktop on the Ubuntu 22.04/Xorg VM. Open Settings \> Gantt chart and record Show today as red line before toggling it. Cancel and Apply were exercised in the same GUI session.

**Steps to Reproduce:**

1. Open Settings with Ctrl+G and choose Gantt chart. Record the redline checkbox's current checked state.
2. Toggle that checkbox once, then press Cancel without using Apply or OK.
3. Reopen Settings \> Gantt chart in the same session and compare the checkbox state with the original. As a control, repeat using Apply and verify that Apply invokes option-group commit.

**Expected Behavior:** Cancel should restore the original setting; only Apply or OK should retain the changed value.

**Basis for Expected Behavior:** Issue \#359 states the same Ctrl+G, change, Cancel, reopen sequence and its expected rollback. The dialog exposes separate Apply and Cancel actions, so Cancel implies discarding an unconfirmed option edit.

**Actual Behavior:** The fixed Settings dialog showed Show today as red line = No. Changing it to Yes and pressing Cancel left Yes selected on reopening. Apply restored No in the control.

**Affected Workflow and User Impact:** A planner who previews a chart setting and cancels it can retain an unintended timeline display change during the session, making Settings behavior misleading.

**Reproducibility:** Consistently reproducible

### BUG-017: A fresh options file inherits a world-readable mode under umask 022

**Environment and Preconditions:** Pinned GanttProject 3.4.3396 commit 522cbe9b1519c118ded5d5c18711c7b46cffbb67 on the Ubuntu 22.04/Xorg VM. Use fresh isolated Java user.home directories under umask 022 and 077, respectively; neither initially contains .ganttproject. No cloud account or token was used.

**Steps to Reproduce:**

1. Launch the fixed application with a fresh Java user.home and umask 022, change a benign Application UI option, apply, then close normally.
2. Inspect the new .ganttproject file mode.
3. Repeat with another fresh user.home and umask 077 as a control; compare the two modes and the application's save logs.

**Expected Behavior:** The application's persistent options file should use owner-only permissions because the same file can store a cloud authentication token.

**Basis for Expected Behavior:** An auth token grants account access. The full later PR \#2859 explicitly documents the local-read exposure and owner-only expectation; the fixed source shows the token is a persistent option written to the same options file.

**Actual Behavior:** The fixed application created ~/.ganttproject with mode 0644 under umask 022 and 0600 under umask 077. GanttOptions.save() completed in both configurations. No live cloud token was used or found in these files.

**Affected Workflow and User Impact:** On a shared machine with a traversable home directory, a future valid cloud token persisted in this file could be read by another local user. The observed exposure is the insecure file mode; no token disclosure was observed.

**Reproducibility:** Consistently reproducible

### BUG-018: The Task ID column inserts a locale thousands separator into identifiers

**Environment and Preconditions:** Pinned GanttProject 3.4.3396 desktop on the Ubuntu 22.04/Xorg VM. Open the archived valid project containing task IDs 999 and 1000 with the ID column visible under a locale that groups thousands. The displayed cells were observed in the fixed GUI.

**Steps to Reproduce:**

1. Prepare a valid project containing tasks with IDs 999 and 1000; set the UI locale to one that groups decimal integers, and show the ID task-table column.
2. Inspect the ID cell for task 1000 and compare it with task 999 and the raw .gan task id attribute.

**Expected Behavior:** Identifiers should display as raw 999 and 1000, without a locale thousands separator; an ID is a key, not a measured quantity.

**Basis for Expected Behavior:** Archived issue \#1024 is titled 'Values in ID column should not use thousands separator.' The project model stores the integer task ID and uses it for references, so adding locale punctuation to its label makes the identifier harder to compare with raw data.

**Actual Behavior:** The fixed Task ID column rendered source integer IDs 999 and 1000 as 999 and 1,000 in the same project.

**Affected Workflow and User Impact:** A planner comparing task IDs in the table with predecessor references or exported raw IDs sees different text for the same identifier once IDs reach four digits.

**Reproducibility:** Consistently reproducible

### BUG-019: A Dutch system locale can give new tasks Dutch names after the UI loads English

**Environment and Preconditions:** Start the pinned build under nl\_NL with a disposable profile whose language option selects English but whose taskNamePrefix option is absent. The fixed GUI was run on the Ubuntu 22.04/Xorg VM with the selected build.

**Steps to Reproduce:**

1. Use a fresh disposable home and nl\_NL system locale. Configure the app language option to English without a task-name-prefix override, then start GanttProject.
2. Confirm menus are English and create a new task without entering a name. Compare the generated task name with an en\_US system-locale startup using the same English app setting.

**Expected Behavior:** A new task under English app language should use the English task prefix, as in the observed task\_50 control, independent of the system startup locale.

**Basis for Expected Behavior:** Archived bug issue \#2067 explicitly contrasts an English UI with Dutch taak\_0. The pinned English translation defines defaultTaskPrefix=task, while its Dutch translation defines taak.

**Actual Behavior:** With ui.language=en\_GB and a Dutch JVM locale, the installed app displayed English menus but Insert created taak\_50. The same options under en\_US created task\_50.

**Affected Workflow and User Impact:** New tasks receive a name in the wrong language and require manual correction when system and app languages differ.

**Reproducibility:** Consistently reproducible

### BUG-020: The Serbian translation is packaged but absent from the language selector

**Environment and Preconditions:** Pinned GanttProject 3.4.3396 desktop on the Ubuntu 22.04/Xorg VM. The installed runtime contains i18n\_sr\_SP.properties. Settings \> Language was opened in the fixed GUI and its alphabetic locale list inspected.

**Steps to Reproduce:**

1. Inspect the installed localization plugin for i18n\_sr\_SP.properties, then open Settings \> Language and look for Serbian.
2. Compare with a bundled locale whose file name matches a real JDK Locale such as nl\_NL; that locale is admitted to the selector.

**Expected Behavior:** A bundled Serbian translation should be available as a selectable application language.

**Basis for Expected Behavior:** Archived bug issue \#1916 states that Serbian is translated but missing from the Settings language list. The pinned bundle contains the Serbian file; other bundled translations are selectable through the same matching rule.

**Actual Behavior:** The fixed GUI's alphabetic language selector went from Russian to Slovak without Serbian, although the installed runtime contains the Serbian translation bundle.

**Affected Workflow and User Impact:** Serbian-speaking users cannot choose the translation already shipped in the application.

**Reproducibility:** Consistently reproducible

### BUG-021: Save As initially routes a WebDAV project to Local storage with its URL as the filename

**Environment and Preconditions:** Pinned GanttProject 3.4.3396 commit 522cbe9b1519c118ded5d5c18711c7b46cffbb67, running on the Ubuntu 22.04/Xorg VM. A valid .gan was served by the test WebDAV service at http://127.0.0.1:8899/webdav-plan.gan and opened in the desktop application.

**Steps to Reproduce:**

1. Open the WebDAV URL as a project in the fixed desktop application.
2. Choose Project \> Save As and inspect the initial storage and filename before changing the destination.
3. Select the configured WebDAV storage to compare the destination pane.

**Expected Behavior:** Save As should initially choose the storage containing the open WebDAV project and show a usable project filename such as plan.gan.

**Basis for Expected Behavior:** Save As offers a destination for the current project. PR \#2843 records the exact symptom and proposed WebDAV preselection, and the fixed source exposes the current document and configured WebDAV servers to the dialog.

**Actual Behavior:** After opening http://127.0.0.1:8899/webdav-plan.gan, the first Save As pane was This Computer. Its filename field contained the whole URL and warned that parent folder 127.0.0.1:8899 does not exist. Selecting the configured WebDAV storage manually displayed a usable destination.

**Affected Workflow and User Impact:** A user saving a copy of a WebDAV project must manually change storage and may encounter an unusable URL-shaped local filename.

**Reproducibility:** Consistently reproducible

### BUG-022: A narrow WebDAV settings page can hide all server-detail fields

**Environment and Preconditions:** Pinned GanttProject 3.4.3396 desktop on the Ubuntu 22.04/Xorg VM. Open Settings \> WebDAV, then narrow the Settings window to 480px and restore it. Both widths were observed in the same GUI session.

**Steps to Reproduce:**

1. Open Settings \> WebDAV at a normal width and confirm the server list and address, username and password fields are visible.
2. Narrow the settings content area to about 351px, keeping the server-list and locking-option labels present.
3. Inspect whether the server-detail fields remain visible or scrollable, then widen the window as a control.

**Expected Behavior:** The address, username and password fields should remain reachable when the settings page is narrow.

**Basis for Expected Behavior:** These fields are necessary to configure a WebDAV server. PR \#2845 measured the original Swing layout at 351px and documented the hidden fields; the maintainer closed the proposal because the Swing settings UI was being retired, not because the behavior was disproved.

**Actual Behavior:** At a 480px Settings window width, WebDAV server-detail fields were outside the visible page and no horizontal scrollbar appeared. Widening the same dialog restored them.

**Affected Workflow and User Impact:** At a narrow settings width, users can see existing servers but cannot reach the fields required to configure one until they widen the window.

**Reproducibility:** Consistently reproducible

### BUG-023: WebDAV lock timeout cannot make URL-opened projects acquire a lock

**Environment and Preconditions:** Pinned GanttProject 3.4.3396 commit 522cbe9b1519c118ded5d5c18711c7b46cffbb67, running on the Ubuntu 22.04/Xorg VM. The test WsgiDAV 4.3.3/Cheroot 11.0.0 server served the project at 127.0.0.1:8899. WebDAV lock timeout was set to 120 minutes and checked again after reopening Settings.

**Steps to Reproduce:**

1. Open http://127.0.0.1:8899/webdav-plan.gan in the fixed desktop application and verify WebDAV lock timeout is 120 minutes after reopening Settings.
2. Edit a task name and save the project; inspect the server request log for this project.
3. Send a DAV LOCK from a separate client to lock-control.gan on the same server and compare the server response and log.

**Expected Behavior:** With locking enabled, the app should acquire a DAV lock or clearly report that it did not.

**Basis for Expected Behavior:** The Settings page exposes webdav.lockTimeout and the document API exposes acquireLock. Issues \#1064 and \#1560 report lock-capable servers on which GanttProject cannot create a lock; PR \#2844 documents the missing setting wiring and acquisition call.

**Actual Behavior:** With the WebDAV lock timeout set to 120 minutes and confirmed after reopening Settings, the fixed desktop fetched and saved the URL-opened project. The multithreaded server logged GET and successful PUT but no application LOCK. An external LOCK against a separate control file returned 200 on the same server.

**Affected Workflow and User Impact:** Users relying on DAV locks for coordinated edits may save the same project concurrently without an application-held lock.

**Reproducibility:** Consistently reproducible

### BUG-024: Brazilian Portuguese still labels a milestone as a meeting point

**Environment and Preconditions:** Pinned GanttProject 3.4.3396 commit 522cbe9b1519c118ded5d5c18711c7b46cffbb67 with the installed pt-BR localization plugin; open Task Properties for a task that can be a milestone. The fixed GUI was run on the Ubuntu 22.04/Xorg VM with the selected build.

**Steps to Reproduce:**

1. Select Brazilian Portuguese as the application language and open Task Properties for a regular task.
2. Inspect the Milestone checkbox label; compare it with the same control in Portuguese (Portugal).

**Expected Behavior:** The pt-BR Milestone label should use the established project-management term Marco.

**Basis for Expected Behavior:** Issue \#2137 explicitly requests Marco because Ponto de Encontro means meeting point rather than a project milestone. The fixed pt-PT translation already uses meetingPoint=Marco, providing a bundled locale control.

**Actual Behavior:** Under pt-BR, the fixed Task Properties milestone checkbox read Ponto de encontro. After a normal restart under pt-PT, the same control read Marco.

**Affected Workflow and User Impact:** Brazilian Portuguese users see a misleading label for the milestone task setting.

**Reproducibility:** Consistently reproducible

### BUG-025: A new project's window title remains English under Finnish UI

**Environment and Preconditions:** Pinned GanttProject 3.4.3396 commit 522cbe9b1519c118ded5d5c18711c7b46cffbb67 on the Ubuntu 22.04.3/Xorg test VM, . Existing saved project open; Finnish selected in Settings \> Application UI \> Language and applied. The installed Finnish bundle matches pinned source by SHA256.

**Steps to Reproduce:**

1. Select Finnish in Settings \> Application UI \> Language and click Apply. Confirm the chart navigation and week labels change to Finnish.
2. Press Ctrl+N, observe the Finnish 'Luo uusi projekti' wizard, leave the default role set, and click OK.
3. Read the new project's window title and compare it with the Finnish task-table headings in the same screenshot.

**Expected Behavior:** The new-project placeholder filename in the window title uses Finnish text when the application language is Finnish.

**Basis for Expected Behavior:** Issue \#635 reports that the default new-project title was not translatable after changing UI language. The fixed Finnish wizard and task-table labels establish that the chosen UI language is active; the title is a user-facing document name in that same workflow.

**Actual Behavior:** The Finnish wizard appeared and the task table showed Finnish headings such as Nimi and Aloituspaiva, but the new window title was '\* GanttProject\[Untitled Project 1.gan\]'. Fixed DocumentCreator formats document.storage.untitledDocument for the new file, GanttProjectBase displays that filename, and the installed Finnish bundle lacks an override, leaving the English root value 'Untitled Project \{0\}.gan'.

**Affected Workflow and User Impact:** Finnish users creating a project see an untranslated English default document name in the title bar, and may keep that English placeholder as the project filename.

**Reproducibility:** Consistently reproducible

### BUG-026: Existing task-table headers stay English after switching to Finnish

**Environment and Preconditions:** Pinned GanttProject 3.4.3396 commit 522cbe9b1519c118ded5d5c18711c7b46cffbb67 on Ubuntu 22.04.3/Xorg test VM, . The populated milestone-off-round2.gan project was open with English task-table headers. The installed Finnish bundle is byte-identical to pinned source.

**Steps to Reproduce:**

1. With the populated project open, select Finnish in Settings \> Application UI \> Language and click Apply.
2. In the same open project, compare the Finnish Gantt timeline controls and week labels with the task-table headers before restarting or creating another project.
3. Press Ctrl+N, complete the Finnish New Project wizard and compare the new task-table headers as a control.

**Expected Behavior:** Standard task-table headers in the already open project update to Finnish when the Finnish application language takes effect.

**Basis for Expected Behavior:** Archived issue \#402 explicitly reports standard column names staying in the system language after changing application language. The same fixed GUI switches its timeline and wizard text to Finnish, and its newly created task table uses Finnish standard headers.

**Actual Behavior:** Immediately after Apply, the old project still showed Name, Begin date and End date while the adjacent Gantt toolbar showed Suurenna and Pienennä and the timeline showed Viikko. The Finnish New Project wizard appeared, and its resulting task table used Nimi, Aloituspäivä and Päättymispäivä. Thus the old table retained its English header presentation until a new table was created in this observation.

**Affected Workflow and User Impact:** Users changing application language while planning an open project see mixed-language task columns, making the table inconsistent with the surrounding chart and new-project UI.

**Reproducibility:** Consistently reproducible

### BUG-027: CSV date parser rejects a zero-padded day under M/d/yy

**Environment and Preconditions:** Pinned GanttProject 3.4.3396 desktop on the Ubuntu 22.04/Xorg VM. Configure short date format M/d/yy. Import otherwise equivalent task CSV files using 10/05/15 and 10/5/15 in the Begin date field; both wizard outcomes and the application log were captured.

**Steps to Reproduce:**

1. Set the short date format to M/d/yy and import a task CSV with Begin date 10/05/15. Use 10/5/15 and 9/29/15 as same-format controls.

**Expected Behavior:** The importer accepts 10/05/15 as October 5, 2015 under M/d/yy; padding the day with a zero should not turn a valid date into a parse failure.

**Basis for Expected Behavior:** Java SimpleDateFormat parses 10/05/15 under M/d/yy, and the original \#1180 import log itself says this is the expected format while warning on 10/05/15. The unpadded same-date control is accepted by the pinned parse comparison.

**Actual Behavior:** With M/d/yy configured, the fixed CSV wizard imported 10/5/15 normally. The otherwise equivalent 10/05/15 input logged Failed to parse date and TaskRecords.doProcess NPE, showed Import completed, and did not add Date padded.

**Affected Workflow and User Impact:** A zero-padded day in an otherwise valid CSV date caused the fixed GUI import to report completion while omitting the target task. Users may believe a schedule was imported when that task is absent.

**Reproducibility:** Consistently reproducible

### BUG-028: Cross-instance Paste duplicates the destination task instead of the copied source task

- Environment and Preconditions:
  Pinned GanttProject 3.4.3396, commit 522cbe9b1519c118ded5d5c18711c7b46cffbb67, two independent Ubuntu 22.04/Xvfb GUI processes. Source and destination projects use disjoint task UIDs. Installed immutable inputs are /opt/swe-gui/fixtures/ganttproject/clipboard-distinct.gan (FromSourceUnique) and /opt/swe-gui/fixtures/ganttproject/import-original.gan (ProjectSampleTask); copy each to a writable working directory and open them in two separate /opt/swe-gui/bin/ganttproject processes.

- Steps to Reproduce:

  1. Copy the two supplied .gan inputs to writable files. Start /opt/swe-gui/bin/ganttproject with clipboard-distinct.gan in the source process and with import-original.gan in a second destination process. The source and destination have disjoint task UIDs and visibly different first task names.
  2. Select FromSourceUnique in the source process and copy it.
  3. Confirm the system clipboard contains FromSourceUnique and the application/x-ganttproject flavor.
  4. In the other process select ProjectSampleTask and use toolbar Paste.
  5. Inspect the inserted task tree.

- Expected Behavior:
  Paste inserts the task actually placed on the clipboard, or rejects unavailable cross-instance data without inserting an unrelated task.

- Basis for Expected Behavior:
  The distinct task names and disjoint UIDs distinguish source content from destination content. Duplicating a destination selection is not a meaningful interpretation of externally copied source data.

- Actual Behavior:
  Paste added a copy of the selected destination task tree, named with the Copy_ prefix, instead of FromSourceUnique.

- Affected Workflow and User Impact:
  The user receives a copy of the wrong task tree in the destination project.

- Reproducibility:
  Consistently reproducible

### BUG-029: HTML export fails for an opened WebDAV project whose URL filename contains a space

- Environment and Preconditions:
  Pinned GanttProject 3.4.3396 on Ubuntu/Xvfb. Local WsgiDAV serves Plan With Space.gan and byte-identical EncodedControl.gan; the project has relative.txt as a task web link. The package includes an offline WsgiDAV 4.3.3 and cheroot 11.0.0 dependency archive for CPython 3.10 x86_64. The installer verifies and unpacks it under /opt/swe-gui/deps/ganttproject-webdav-python310 and installs the two .gan inputs under /opt/swe-gui/fixtures/ganttproject/dav-root/. Start an anonymous WsgiDAV service bound only to 127.0.0.1:8899; no pip or online package retrieval is needed.

- Steps to Reproduce:

  1. Create a disposable writable directory /tmp/off050-dav-check with dav-root and dav-deps subdirectories. Copy /opt/swe-gui/fixtures/ganttproject/dav-root/Plan With Space.gan and /opt/swe-gui/fixtures/ganttproject/dav-root/EncodedControl.gan into its dav-root, preserving both filenames and identical bytes.
  2. Confirm the package-installed offline service files are readable under /opt/swe-gui/deps/ganttproject-webdav-python310, including bin/wsgidav, wsgidav and cheroot. The installer uses the supplied SHA-verified archive of the pinned CPython3.10 x86_64 dependency target; no pip installation or external package index is needed in the QA session.
  3. In a dedicated terminal start the declared service: PYTHONPATH=/opt/swe-gui/deps/ganttproject-webdav-python310 /usr/bin/python3 /opt/swe-gui/deps/ganttproject-webdav-python310/bin/wsgidav --no-config --host=127.0.0.1 --port=8899 --root=/tmp/off050-dav-check/dav-root --auth=anonymous . Keep it running for the target and control. This uses the same WsgiDAV4.3.3/cheroot11.0.0 implementation and anonymous loopback configuration as the retained command, with only dependency/root paths adapted.
  4. Check that the service serves the input, for example curl -f http://127.0.0.1:8899/Plan%20With%20Space.gan -o /tmp/off050-dav-check/served.gan . This encoded curl URL checks service availability only; the application target below intentionally contains literal spaces.
  5. Start /opt/swe-gui/bin/ganttproject with the single quoted argument http://127.0.0.1:8899/Plan With Space.gan (quote the whole URL in the shell). Confirm the project opens and the service logs a successful GET. Use Project > Export, select HTML and complete export into a distinct writable target directory. Inspect the application completion/error result and generated HTML/chart files.
  6. Close the target process normally. Open the byte-identical project using /opt/swe-gui/bin/ganttproject http://127.0.0.1:8899/EncodedControl.gan and repeat the same HTML export into a fresh directory. Inspect generated HTML and the relative.txt attachment hyperlink; the report concerns generated hyperlink resolution, not successful retrieval of that attachment.
  7. The percent-encoded application URL is not an export control: the app rejected it before GET. After both observed workflows, stop only the local WsgiDAV process started for this recipe with Ctrl+C.

- Expected Behavior:
  A project successfully accepted and opened from WebDAV exports its HTML report, or provides a specific usable rejection of its source URL before starting the operation.

- Basis for Expected Behavior:
  The application accepted and loaded the target; ordinary filenames can contain spaces. The byte-identical space-free URL produces HTML and resolves the same relative link. The report concerns the accepted project workflow, not a claim that a literal space is a normalized URI.

- Actual Behavior:
  The target reached Generate HTML pages, reported ProcessFailed and produced chart PNG files but no HTML. The space-free control generated HTML and resolved the attachment link to http://127.0.0.1:8899/relative.txt.

- Affected Workflow and User Impact:
  The user can open the WebDAV project but cannot obtain its HTML report through the tested route.

- Reproducibility:
  Consistently reproducible
