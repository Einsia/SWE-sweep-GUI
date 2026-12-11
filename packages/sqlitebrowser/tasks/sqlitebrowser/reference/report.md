# Bug QA Report

## Basic Information

- Software Under Test: DB Browser for SQLite
- Software Version: 3.13.99; pinned commit ff830e7f5f0fed2f8c93baa74a4fe6745c2a1e65
- Shared Test Environment: Ubuntu 22.04.3, x86_64, Linux 5.15.0-100-generic, Xorg 1920 × 1080; Qt 5.15.3, SQLite 3.37.2, SQLCipher disabled.

## Bug List

### BUG-001: Executing an invalid JSON path reports success with an empty result

- Environment and Preconditions:
  Use an empty writable SQLite database. Execute select json_extract('[3]', '$[-1]'); as the target. The valid-path control uses $[0].

- Steps to Reproduce:
  1. Use the Qt bridge to set the original Execute SQL editor text and trigger its Execute SQL action.
  2. Execute select json_extract('[3]', '$[0]'); as the valid control, then the invalid-path statement in a fresh target session.
  3. Read status and result cells. Compare the target with native SQLite 3.37.2.

- Expected Behavior:
  The invalid JSON path should produce an execution error, while the valid path returns 3.

- Basis for Expected Behavior:
  SQLite JSON path syntax and the native SQLite error establish failure. Execution status should distinguish failure from an empty successful query.

- Actual Behavior:
  The invalid statement displayed “Execution finished without errors” and “0 rows returned”. Native SQLite reported “JSON path error near '[-1]'”. The valid GUI control returned 3.

- Affected Workflow and User Impact:
  The SQL status conceals the invalid path and presents it as a successful query with no rows.

- Reproducibility:
  Consistently reproducible

### BUG-002: SQL export includes generated columns in INSERT and cannot be restored

- Environment and Preconditions:
  Create orders(id INTEGER PRIMARY KEY,qty INTEGER,price REAL,total REAL GENERATED ALWAYS AS(qty*price) STORED,label TEXT GENERATED ALWAYS AS('order '||id) VIRTUAL,note TEXT). Insert (id,qty,price,note)=(1,2,9.5,'O''Brien'). Generated values are 19 and order 1.

- Steps to Reproduce:
  1. Through the Qt bridge, open Database to SQL export. Use Export everything and Keep old schema (CREATE TABLE IF NOT EXISTS), with Keep original CREATE statements and Multiple rows per INSERT unchecked.
  2. Select orders. Save one dump with Keep column names in INSERT INTO unchecked and another with it checked.
  3. Import each exact file into a separate fresh native SQLite 3.37.2 database. Compare the recorded ordinary table export with a quoted TEXT default.

- Expected Behavior:
  Both dumps should restore the input columns and let SQLite recompute total and label.

- Basis for Expected Behavior:
  SQLite generated columns cannot be assigned by INSERT. SQL export should produce executable restoration SQL.

- Actual Behavior:
  The unnamed INSERT supplied six values including generated columns and failed with “table orders has 4 columns but 6 values were supplied”. The named INSERT failed with “cannot INSERT into generated column "total"”. The ordinary table control restored its row.

- Affected Workflow and User Impact:
  Neither tested option produces a usable SQL restoration of this table. The source data was not damaged.

- Reproducibility:
  Consistently reproducible

### BUG-003: SQL export removes quotes from a date-like TEXT default

- Environment and Preconditions:
  Create content(WishlistedDate TEXT DEFAULT "0000-00-00T00:00:00.000") and insert a row with INSERT INTO content DEFAULT VALUES;. SQLite 3.37.2 accepts this original quoted default.

- Steps to Reproduce:
  1. Through the Qt bridge, open Database to SQL export. Use Export everything and Keep old schema (CREATE TABLE IF NOT EXISTS), with Keep original CREATE statements and Multiple rows per INSERT unchecked.
  2. Select content, leave Keep column names in INSERT INTO unchecked, and save the dump.
  3. Inspect the emitted CREATE statement and import the exact file into fresh native SQLite 3.37.2.

- Expected Behavior:
  The default should retain its string-literal meaning and the exported script should execute.

- Basis for Expected Behavior:
  The accepted original DDL and SQLite literal syntax require a date-like string to remain quoted during serialization.

- Actual Behavior:
  The dump emitted TEXT DEFAULT 0000-00-00T00:00:00.000 without quotes. Import failed with “near "-": syntax error”. An ordinary quoted TEXT default exported and restored successfully.

- Affected Workflow and User Impact:
  The exported CREATE statement prevents restoration of the selected table.

- Reproducibility:
  Consistently reproducible

### BUG-004: Modify Table targets an earlier Structure selection instead of the displayed table

- Environment and Preconditions:
  Create first(id INTEGER PRIMARY KEY,v TEXT) with (1,'FIRST') and second(id INTEGER PRIMARY KEY,v TEXT) with (2,'SECOND').

- Steps to Reproduce:
  1. Through the Qt bridge, select first in Database Structure, then activate Browse Data and select second.
  2. Send Alt+E and choose Modify Table from the visible Edit menu. Read the dialog target and cancel.
  3. Compare the separate control where Structure also selects second before browsing second and invoking the same menu action.

- Expected Behavior:
  Modify Table should use the visibly selected table, or identify a different target before editing.

- Basis for Expected Behavior:
  The Browse Data selector establishes the visible table context. An edit command should not silently target an earlier hidden selection.

- Actual Behavior:
  Browse Data showed second, but the dialog table name was first. The aligned-selection control opened second. Both databases retained their original schemas and rows after cancellation.

- Affected Workflow and User Impact:
  The command opens the wrong schema for the visible task. No changes to the unintended table were made.

- Reproducibility:
  Consistently reproducible

### BUG-005: FTS5 SQL export emits a malformed CREATE statement

- Environment and Preconditions:
  Create the virtual table with CREATE VIRTUAL TABLE search USING fts5(content); and insert 'term'.

- Steps to Reproduce:
  1. Through the Qt bridge, open Database to SQL export. Use Export everything and Keep old schema (CREATE TABLE IF NOT EXISTS), with Keep original CREATE statements and Multiple rows per INSERT unchecked.
  2. Deselect all entries, select only search, leave Keep column names in INSERT INTO unchecked, and save.
  3. Import the exact exported SQL into fresh native SQLite 3.37.2.

- Expected Behavior:
  The script should use a valid CREATE VIRTUAL TABLE statement and restore the search row.

- Basis for Expected Behavior:
  SQLite FTS5 uses CREATE VIRTUAL TABLE ... USING fts5(...). SQL export should preserve executable schema syntax.

- Actual Behavior:
  The emitted line was CREATE TABLE IF NOT EXISTSAL TABLE search USING fts5(content);. Import failed with “near "EXISTSAL": syntax error”. The ordinary table export control restored successfully.

- Affected Workflow and User Impact:
  The selected FTS5 table cannot be restored from this dump.

- Reproducibility:
  Consistently reproducible

### BUG-006: Using € as a CSV separator also splits a subscript-zero character

- Environment and Preconditions:
  Use UTF-8 bytes for a€b\nvalue₀tail€second\n, including the final LF. The separator is € (U+20AC); the first data value contains ₀ (U+2080). Start with an empty writable database.

- Steps to Reproduce:
  1. Through the Qt bridge, invoke CSV file import and select import-euro.csv.
  2. Set table name imported, enable first-line headers, select Other (printable) separator and enter €. Keep UTF-8, double-quote quoting and Trim fields enabled.
  3. Inspect the preview, accept, activate Write Changes and inspect saved columns and value bytes with native SQLite.

- Expected Behavior:
  The record should contain exactly value₀tail and second; only the complete € character should separate fields.

- Basis for Expected Behavior:
  A configured Unicode delimiter denotes that character, not other characters sharing UTF-8 byte prefixes. A Unicode-aware CSV parser reads this record as two fields.

- Actual Behavior:
  The preview and saved table split the row into value, tail and second. An extra field3 column was created. The ASCII comma control imported two fields correctly.

- Affected Workflow and User Impact:
  The import changes field boundaries and removes the embedded subscript-zero character.

- Reproducibility:
  Consistently reproducible

### BUG-007: After restart, INSERT copy mode remains checked but Ctrl+C copies SELECT

- Environment and Preconditions:
  Create alpha(id INTEGER PRIMARY KEY). Retain the initially fresh configuration across normal exit and relaunch.

- Steps to Reproduce:
  1. Through the Qt bridge, activate Drag &amp; Drop INSERT Statement and show the DB Schema dock. Select and focus the actual alpha tree row and send Ctrl+C.
  2. Close the main window normally and relaunch with the same database and configuration. Select alpha in DB Schema and send Ctrl+C again.
  3. Inspect the checked mode and clipboard. Activate SELECT then INSERT mode and copy again.

- Expected Behavior:
  The copied SQL after restart should match the checked INSERT mode.

- Basis for Expected Behavior:
  The DB Schema action label and check mark state the selected statement type.

- Actual Behavior:
  Before restart the clipboard contained INSERT INTO "alpha" DEFAULT VALUES;. After restart INSERT remained checked, but Ctrl+C produced SELECT * FROM "alpha";. Toggling SELECT then INSERT restored INSERT output.

- Affected Workflow and User Impact:
  The shortcut supplies a different statement type from the persisted visible selection.

- Reproducibility:
  Consistently reproducible

### BUG-008: Renaming an unsaved SQL tab removes its modified-state marker

- Environment and Preconditions:
  Use an empty writable database, a fresh configuration and a new Execute SQL tab. The project has not been saved before the target rename.

- Steps to Reproduce:
  1. Use the Qt bridge to place SELECT 43; in the original editor and verify SQL 1* appears.
  2. Right-click the actual tab, choose Rename Tab, enter RenamedTab and accept. Inspect the label and content before any save.
  3. Compare the separate fresh-project control that saves SELECT 43; without renaming.

- Expected Behavior:
  Renaming should preserve the modified marker until the SQL or project is saved.

- Basis for Expected Behavior:
  The interface adds an asterisk after editing; the ordinary save control removes it. A rename does not save the content.

- Actual Behavior:
  The label changed from SQL 1* to RenamedTab without an asterisk, while SELECT 43; remained unsaved. The normal save control changed SQL 1* to SQL 1.

- Affected Workflow and User Impact:
  The tab no longer warns of unsaved content. Loss of editor text was not observed.

- Reproducibility:
  Consistently reproducible

### BUG-009: Ctrl+C empties the clipboard for a focused cell while context-menu Copy works

- Environment and Preconditions:
  Create t(id INTEGER PRIMARY KEY,v TEXT) with (1,'copy-me'). Keep the DB Schema dock visible beside Browse Data.

- Steps to Reproduce:
  1. Through the Qt bridge, browse t and show the DB Schema dock. Click the actual v cell to focus it.
  2. Set the clipboard to sentinel and send Ctrl+C; read the clipboard.
  3. Right-click the same cell and choose Copy from its visible popup; read the clipboard again.

- Expected Behavior:
  Ctrl+C should copy copy-me from the focused cell, as the corresponding Copy command does.

- Basis for Expected Behavior:
  The current cell selection and successful context-menu Copy establish the copy target and expected text.

- Actual Behavior:
  Ctrl+C produced an empty clipboard; context-menu Copy produced copy-me.

- Affected Workflow and User Impact:
  The copy shortcut fails for the selected cell with this dock configuration.

- Reproducibility:
  Consistently reproducible

### BUG-010: Clipboard CSV import silently creates no table from an unwritable working directory

- Environment and Preconditions:
  Run as UID 1000 with separate fresh configurations and writable empty databases for target and control. Use writable temporary/cache locations. Launch the target from /, unwritable to that user. Clipboard bytes are name,value\nalpha,one\nbeta,two\n.

- Steps to Reproduce:
  1. Through the Qt bridge, invoke clipboard CSV import in the session launched from /.
  2. Name the table clipboard_import, enable the first-line header and retain comma separation, double-quote quoting, UTF-8 and field trimming. Inspect the preview and accept.
  3. Invoke Write Changes and inspect native database contents. Compare the same input and settings launched from a writable working directory.

- Expected Behavior:
  The clipboard data should import into the writable database, or a clear failure should be reported.

- Basis for Expected Behavior:
  The command identifies clipboard data as its source and the open database as its destination. The identical input succeeds from the writable working directory.

- Actual Behavior:
  From /, the preview had no columns or rows. Acceptance closed the dialog, no error appeared in the captured post-import state, and native readback found no table. The writable-directory control created both expected rows.

- Affected Workflow and User Impact:
  The accepted import leaves the requested table and data absent. This demonstrates a Linux working-directory condition; no macOS behavior was tested.

- Reproducibility:
  Consistently reproducible

### BUG-011: Renaming a CHECK-referenced column is rejected during data copying

- Environment and Preconditions:
  Create test(id INTEGER NOT NULL,is_alpha BOOLEAN,CHECK(is_alpha IN (0,1)),PRIMARY KEY(id)) and insert (1,1).

- Steps to Reproduce:
  1. Through the Qt bridge, select test in Database Structure and open Modify Table.
  2. Use the dialog field-model setData route to rename is_alpha to is_beta, then activate OK. Capture the error and independently read the saved database.
  3. Compare the existing native ALTER TABLE test RENAME COLUMN is_alpha TO is_beta; control on a separate fixture copy.

- Expected Behavior:
  The legal rename should update the CHECK reference to is_beta and preserve (1,1).

- Basis for Expected Behavior:
  Native SQLite 3.37.2 successfully renames the column and its CHECK reference on the same fixture.

- Actual Behavior:
  The GUI reported “Copying data to new table failed” and “CHECK constraint failed: is_alpha”. The original disk schema and row remained. Native ALTER TABLE updated both references to is_beta.

- Affected Workflow and User Impact:
  The schema editor blocks the legal rename. The observed failure is a data-copy CHECK error, not a CREATE error or persisted loss of original data.

- Reproducibility:
  Consistently reproducible

### BUG-012: One invalid bulk paste produces 30 separate CHECK dialogs

- Environment and Preconditions:
  Create t(id INTEGER PRIMARY KEY,v INTEGER CHECK(v BETWEEN 0 AND 9)) with ids 1 through 30 and v=1 throughout. Hide the DB Schema dock.

- Steps to Reproduce:
  1. Through the Qt bridge, browse t. Click a v cell, right-click the v header and choose Select column. Verify the actual selected range covers all 30 v cells.
  2. Place 99 on the clipboard and send Ctrl+V. Dismiss and count each actual modal constraint dialog.
  3. Inspect the grid and saved values. Compare the independent identical fixture pasted with valid value 2.

- Expected Behavior:
  The invalid bulk edit should be rejected with a manageable notification while preserving the original valid values.

- Basis for Expected Behavior:
  CHECK correctly rejects 99. For one bulk action, an aggregate error presentation avoids requiring an acknowledgement for every selected cell.

- Actual Behavior:
  The single paste produced 30 successive “CHECK constraint failed: v BETWEEN 0 AND 9” dialogs. All 30 displayed values remained 1, and no modal remained after dismissal. The valid-value control changed the cells to 2 without errors.

- Affected Workflow and User Impact:
  The operation requires 30 modal acknowledgements before navigation resumes. No infinite hang or data corruption is asserted.

- Reproducibility:
  Consistently reproducible

### BUG-013: Adding a column through Modify Table fails when a view depends on the table

- Environment and Preconditions:
  Two fixture variants were exercised. Variant A: t(id INTEGER PRIMARY KEY,v TEXT), row (1,'123'), and tv AS SELECT id,v FROM t. Variant B: test(id INTEGER NOT NULL UNIQUE,name TEXT,PRIMARY KEY(id AUTOINCREMENT)), row (1,'x'), and theview AS SELECT * FROM test. Both databases are writable.

- Steps to Reproduce:
  1. For each fixture variant, use the Qt bridge to select its base table in Database Structure and open Modify Table.
  2. Activate Add field, set the name extra through the dialog model, set the type combo to TEXT, leave the field and accept. Capture the error and independently inspect the saved schema and data.
  3. Compare separate fixture copies modified by native ALTER TABLE t ADD COLUMN extra TEXT; or ALTER TABLE test ADD COLUMN extra TEXT;.

- Expected Behavior:
  The nullable-column addition should complete while preserving the existing table data and valid dependent view.

- Basis for Expected Behavior:
  Native SQLite successfully executes each ADD COLUMN on the same fixture. These nullable additions are compatible with the recorded view definitions.

- Actual Behavior:
  Both variants failed when renaming sqlb_temp_table_1 to the original table. Variant A reported “error in view tv: no such table: main.t”; Variant B reported the corresponding error for theview and main.test. Original schemas, views and rows remained on disk. Native controls added extra with NULL values.

- Affected Workflow and User Impact:
  The GUI cannot complete these legal add-column operations while dependent views are present. The simple-table variant is one shared observation; the second schema is a distinct variant, not a repeat of identical conditions.

- Reproducibility:
  Consistently reproducible

### BUG-014: Inserting a column before score leaves its conditional format at the old index

- Environment and Preconditions:
  Use t(id INTEGER PRIMARY KEY,score INTEGER) with (1,1) and (2,9). Configure a red &gt;=5 background rule on score in the actual Browse Data conditional-format manager.

- Steps to Reproduce:
  1. Through the Qt bridge, enter &gt;=5 in the actual score filter. Use its popup action Use for Conditional Format, clear the text filter, and open Edit Conditional Formats. In the actual manager/color dialogs set background #ff0000, then save the project and verify score=9 is red while score=1 is white.
  2. Open Modify Table, add note TEXT and move it before score with the field controls. Accept and Write Changes.
  3. Return to Browse Data, inspect cell roles, save another project and compare the saved format indices with the saved schema.

- Expected Behavior:
  The conditional format should stay associated with score after the inserted column changes its position.

- Basis for Expected Behavior:
  The rule was configured for score and correctly distinguishes its values before the schema change. An unrelated column insertion should preserve that field association.

- Actual Behavior:
  The schema changed from id,score to id,note,score. Both projects retained the rule at model column index 2, now note, while score moved to index 3. score=9 lost its red background. Both note values were NULL and white; no red NULL note cell was observed.

- Affected Workflow and User Impact:
  The configured score highlighting disappears and the saved rule remains associated with the wrong column position. Stored score values remain 1 and 9.

- Reproducibility:
  Consistently reproducible

### BUG-015: Changing a new row's primary key loses its applied text on save and refresh

- Environment and Preconditions:
  Use a fresh empty t(id INTEGER PRIMARY KEY,v TEXT). A new record receives an initial row identifier before its id is changed.

- Steps to Reproduce:
  1. Through the Qt bridge, browse t and activate New Record. Double-click the actual id cell, enter 10 in the dock cell editor and activate Apply.
  2. Double-click v, enter kept and activate Apply. Verify the pending grid shows id=10 and v=kept.
  3. Activate Write Changes, invoke the original TableBrowser refresh method through the bridge and read SELECT id,quote(v) FROM t with a native connection.

- Expected Behavior:
  The saved and refreshed row should be (10,'kept').

- Basis for Expected Behavior:
  Both edits were applied before Write Changes. Changing a primary key should not discard the subsequently applied non-key value; the native INSERT control preserves both.

- Actual Behavior:
  The pending grid showed kept, but after Write Changes and Refresh it showed NULL. Native readback returned id=10 with SQL NULL. A separate native INSERT produced (10,'kept').

- Affected Workflow and User Impact:
  The entered non-key text is absent from the saved record. The check used actual dock editing and Apply followed by component invocation of Refresh.

- Reproducibility:
  Consistently reproducible

### BUG-016: Saving an out-of-order new key loses that row's text after sorting and refresh

- Environment and Preconditions:
  Use a fresh empty t(id INTEGER PRIMARY KEY,v TEXT). Create and save key 1 before creating key 0.

- Steps to Reproduce:
  1. Through the Qt bridge, activate New Record. Use the actual dock editor and Apply for id=1 and v=one, then Write Changes.
  2. Add another record. Use the same edit-and-Apply route for id=0 and v=zero, then Write Changes. Verify both texts appear in the pending grid.
  3. Click the actual id header, invoke TableBrowser refresh through the bridge and read the saved rows ordered by id with native SQLite.

- Expected Behavior:
  The rows should remain (0,'zero') and (1,'one') after saving, sorting and refreshing.

- Basis for Expected Behavior:
  Sorting and refreshing must preserve saved field values and their key associations. The native two-row INSERT control retains both texts.

- Actual Behavior:
  The refreshed grid and disk readback contained (0,NULL) and (1,'one'). The second row had displayed zero before refresh, while the first retained one. The native control retained zero and one.

- Affected Workflow and User Impact:
  The text entered for the changed key 0 is lost.

- Reproducibility:
  Consistently reproducible

### BUG-017: Use as Exact Filter hides a COUNT view's matching row

- Environment and Preconditions:
  Create t(v INTEGER) with values 1 and 2, then CREATE VIEW counts AS SELECT COUNT(*) AS n FROM t;. Browse counts and verify its single n value is 2.

- Steps to Reproduce:
  1. Through the Qt bridge, select counts in Browse Data. Right-click the actual n=2 cell.
  2. Choose Use as Exact Filter from that cell popup. Verify the filter field contains =2 and inspect the grid.
  3. Compare the recorded native SELECT * FROM counts WHERE n=2; result, a text-valued view exact-filter control and an ordinary text-column exact-filter control.

- Expected Behavior:
  The exact filter built from value 2 should retain the matching aggregate row.

- Basis for Expected Behavior:
  Exact numeric equality must match the selected value; native SQLite returns the row for n=2.

- Actual Behavior:
  The filter field contained =2, but the grid became empty. Native equality returned 2. The text-valued view control retained its row, and the ordinary text-column control filtered correctly.

- Affected Workflow and User Impact:
  An exact filter built from the visible COUNT result hides the valid result it was meant to find.

- Reproducibility:
  Consistently reproducible

### BUG-018: SQL export omits the selected AUTOINCREMENT high-water mark

- Environment and Preconditions:
  Create seq(id INTEGER PRIMARY KEY AUTOINCREMENT,value TEXT), insert a,b,c to obtain ids 1,2,3, then delete id=3. sqlite_sequence holds seq=3 while the largest remaining id is 2.

- Steps to Reproduce:
  1. Through the Qt bridge, open Database to SQL export. Use Export everything and Keep old schema (CREATE TABLE IF NOT EXISTS). Leave Keep original CREATE statements, Keep column names in INSERT INTO and Multiple rows per INSERT unchecked.
  2. Select all listed tables, including seq and sqlite_sequence, and save the dump.
  3. Restore the exact SQL in a fresh native SQLite database and insert value=next without an id. Compare the recorded native dump/restore control with the same insertion.

- Expected Behavior:
  The restored AUTOINCREMENT counter should remain 3 so that the next id is 4.

- Basis for Expected Behavior:
  SQLite AUTOINCREMENT uses sqlite_sequence to avoid reusing committed historical ids. Exporting the selected sequence state should preserve it on restoration.

- Actual Behavior:
  The dump contained the two remaining seq rows but no sqlite_sequence data. It imported, then assigned id=3 to the next row. The original counter was 3; the native dump preserved it and assigned id=4 after restoration.

- Affected Workflow and User Impact:
  The restored database reuses an id already consumed in the original AUTOINCREMENT history.

- Reproducibility:
  Consistently reproducible

### BUG-019: Switching away from Browse Data overwrites distinct dock filter texts

- Environment and Preconditions:
  Create t(id INTEGER PRIMARY KEY,v TEXT) with alpha, beta and gamma rows. Use three actual Browse Data docks for that table.

- Steps to Reproduce:
  1. Through the Qt bridge, browse t and enter alpha in the active v filter with actual keyboard input. Add a Browse Data dock and enter beta, then add another and enter gamma.
  2. Capture the complete Qt object tree and associate each filter with its distinct TableBrowserDock ancestor. Verify the three retained texts are alpha, beta and gamma.
  3. Switch to Execute SQL and back to Browse Data through the bridge. Compare each dock-specific filter text in the new complete object tree.

- Expected Behavior:
  Each dock should retain its own filter input across the main-tab switch.

- Basis for Expected Behavior:
  Separate docks expose independent filter controls; changing the main tab should preserve their distinct values.

- Actual Behavior:
  The three distinct dock ancestors held gamma, alpha and beta before the switch and gamma, gamma and gamma afterward. Each model still reported one row. Per-dock row values were not extracted.

- Affected Workflow and User Impact:
  Two docks lose their distinct filter inputs. The demonstrated symptom is overwritten filter text; unseen background-dock row contents are not inferred.

- Reproducibility:
  Consistently reproducible

### BUG-020: Move to top crashes after every field is removed from a new table dialog

- Environment and Preconditions:
  Use a fresh empty database and Create Table. Add id, title and temporary fields, then remove all pending fields. No saved table data is deleted.

- Steps to Reproduce:
  1. Through the Qt bridge and actual field controls, remove every pending field. Verify the field model has zero rows.
  2. Inspect the enabled Move to top and Move to bottom controls, then physically click Move to top.
  3. Read the process exit status. Compare the recorded nonempty control that moves b to the top of an ordinary three-column table and saves.

- Expected Behavior:
  With no field to move, the button should be disabled or safely ignore the action.

- Basis for Expected Behavior:
  A move operation requires an item. An enabled control must not terminate the application when the list is empty.

- Actual Behavior:
  The application exited with status -11 (SIGSEGV) after Move to top was clicked. The nonempty control remained alive and saved its reordered schema.

- Affected Workflow and User Impact:
  The application terminates during new-table creation. Only Move to top was activated.

- Reproducibility:
  Consistently reproducible

### BUG-021: WITH INSERT RETURNING reports success without inserting its row

- Environment and Preconditions:
  Use an empty demo(id INTEGER PRIMARY KEY,value TEXT NOT NULL). Target SQL is WITH cte(value) AS (VALUES('foo')) INSERT INTO demo(id,value) VALUES(1,(SELECT value FROM cte)) RETURNING id;.

- Steps to Reproduce:
  1. Use the Qt bridge to set the original Execute SQL editor text and trigger its Execute SQL action.
  2. On a separate control fixture run INSERT INTO demo(id,value) VALUES(2,'control') RETURNING id;.
  3. In the fresh target fixture execute the exact WITH statement, inspect status and returned rows, invoke Write Changes and read demo natively. Compare native execution of the target SQL.

- Expected Behavior:
  The statement should return 1 and persist (1,'foo').

- Basis for Expected Behavior:
  Native SQLite 3.37.2 executes the valid statement and returns 1. Successful INSERT RETURNING must perform the insertion as well as expose its result.

- Actual Behavior:
  The GUI reported “Execution finished without errors” and zero returned rows. The saved demo table was empty. Native target execution returned 1; the ordinary GUI INSERT RETURNING control returned 2.

- Affected Workflow and User Impact:
  The requested insertion is silently absent despite the successful status.

- Reproducibility:
  Consistently reproducible

### BUG-022: INSERT RETURNING hides a UNIQUE constraint failure

- Environment and Preconditions:
  Create foo(id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT UNIQUE,value TEXT NOT NULL UNIQUE), insert bar, then attempt another bar with RETURNING TRUE.

- Steps to Reproduce:
  1. Use the Qt bridge to set the original Execute SQL editor text and trigger its Execute SQL action.
  2. Run INSERT INTO foo(value) VALUES('normal') RETURNING TRUE; on a separate control fixture.
  3. In the fresh target fixture run INSERT INTO foo(value) VALUES('bar') RETURNING TRUE;. Capture status, invoke Write Changes and inspect saved rows. Compare native execution of the duplicate insertion.

- Expected Behavior:
  The duplicate insert should report the UNIQUE failure without adding a row.

- Basis for Expected Behavior:
  The declared UNIQUE constraint and native SQLite error establish statement failure, which must not be labeled “without errors”.

- Actual Behavior:
  The GUI displayed “Execution finished without errors” with zero returned rows. Native SQLite reported “UNIQUE constraint failed: foo.value”. Only the original (1,'bar') remained. The valid GUI control returned TRUE as 1.

- Affected Workflow and User Impact:
  The SQL status conceals a rejected insert and omits the constraint error needed to correct it.

- Reproducibility:
  Consistently reproducible

### BUG-023: Copy as SQL turns an integer into text in a column without affinity

- Environment and Preconditions:
  Create t(v) without a declared type and insert integer literal 42. Use a fresh equivalent t(v) as the replay destination.

- Steps to Reproduce:
  1. Through the Qt bridge, browse t and right-click the actual value cell. Choose Copy as SQL from the visible popup.
  2. Execute the exact clipboard SQL in the fresh native SQLite table and query typeof(v),v.
  3. Compare the recorded copy-and-replay control with source value inserted as text literal '42'.

- Expected Behavior:
  The copied SQL should preserve integer storage class and value 42 in the equivalent table.

- Basis for Expected Behavior:
  SQLite preserves storage classes in a column without affinity. Copy as SQL should serialize the source type as well as the visible value.

- Actual Behavior:
  The clipboard was INSERT INTO "main"."t" ("v") VALUES ('42');. Replaying it produced typeof(v)=text and value '42'. The text-source control correctly replayed as text.

- Affected Workflow and User Impact:
  The copied INSERT converts an integer to text when recreating the row in a table without affinity.

- Reproducibility:
  Consistently reproducible

### BUG-024: Reordering columns leaves display formats at their old positions

- Environment and Preconditions:
  Create t(id INTEGER PRIMARY KEY,a INTEGER,b TEXT) containing (1,123,'text'). Assign Hex number to a and Upper case to b using the actual display-format dialogs.

- Steps to Reproduce:
  1. Through the Qt bridge and actual header popup dialogs, assign both formats. Verify 0x7b under a and TEXT under b, then save a project.
  2. Open Modify Table, select b and activate Move up so the order becomes id,b,a. Accept and Write Changes.
  3. Browse the table, inspect headers and displayed values, save another project and compare native SELECT id,a,b FROM t;.

- Expected Behavior:
  Each display format should follow its named column: b displays TEXT and a displays 0x7b after reorder.

- Basis for Expected Behavior:
  The formats were assigned to distinct named fields. A schema reorder should preserve those associations.

- Actual Behavior:
  After headers reordered to id,b,a, the old positions still displayed 0x7b followed by TEXT. Both projects retained printf('0x%x', "a") at index 2 and upper("b") at index 3. Native named-column readback remained (1,123,'text').

- Affected Workflow and User Impact:
  The grid presents formatted values beneath the wrong headers while the underlying named values remain intact.

- Reproducibility:
  Consistently reproducible

### BUG-025: Selection statistics round a fractional total to 1.23457e+06

- Environment and Preconditions:
  Create t(v REAL) with 1234567.0 and 0.25. The exact sum is 1234567.25 and average is 617283.625.

- Steps to Reproduce:
  1. Through the Qt bridge, browse t. Click the first actual v cell and send Shift+Down to select both.
  2. Read the selection statistics from the captured desktop status bar. Compare native SELECT SUM(v),AVG(v),MIN(v),MAX(v) FROM t;.
  3. Select only the 0.25 cell as the recorded small-selection control.

- Expected Behavior:
  The displayed sum should preserve the meaningful fractional precision or identify itself as approximate.

- Basis for Expected Behavior:
  The arithmetic is exact for these represented inputs, and native SQLite returns 1234567.25 and 617283.625. A displayed summary should not silently discard this precision.

- Actual Behavior:
  The status bar read “Sum: 1.23457e+06; Average: 617284; Min: 0.25; Max: 1.23457e+06”. The exact SQL values remained available.

- Affected Workflow and User Impact:
  The status summary cannot show the exact total of this selection. This is display rounding, not evidence of a wrong stored value or native SQL aggregation.

- Reproducibility:
  Consistently reproducible

### BUG-026: Refresh shows a new rank value beneath the stale member header

- Environment and Preconditions:
  Create people(id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT UNIQUE,name TEXT NOT NULL,member INTEGER DEFAULT 0) with (1,'John Appleseed',0), and keep it open in Browse Data.

- Steps to Reproduce:
  1. Through the Qt bridge, browse the original people table. In a separate native SQLite connection, DROP and recreate people with the order id,name,rank INTEGER,member INTEGER DEFAULT 0; insert (1,'John Appleseed',100,0) and commit.
  2. Without closing the application database, invoke TableBrowser refresh through the bridge and inspect its headers and values.
  3. As the recorded control, close and reopen the same database through its file actions and browse people again.

- Expected Behavior:
  Refresh should show the current four data columns with 100 under rank and 0 under member.

- Basis for Expected Behavior:
  The committed schema and native row establish the field order. A refreshed table grid must keep its headers aligned with its displayed values.

- Actual Behavior:
  The refreshed grid retained the old three data-column headers and displayed 100 in the old member position, without a separate current member value. Native SQLite showed id,name,rank,member with (1,'John Appleseed',100,0). Reopening showed all four data columns correctly.

- Affected Workflow and User Impact:
  The stale grid associates rank with member until reopening. The saved member value remains 0.

- Reproducibility:
  Consistently reproducible

### BUG-027: Duplicate Record fails on a composite-key WITHOUT ROWID table

- Environment and Preconditions:
  Create t(a INTEGER,b INTEGER,v TEXT,PRIMARY KEY(a,b)) WITHOUT ROWID and insert (1,1,'x').

- Steps to Reproduce:
  1. Through the Qt bridge, browse t and click the existing row. Invoke the original TableBrowser duplicateRecord method for row 0.
  2. Capture and dismiss the error, invoke Write Changes and inspect the grid and native database contents.
  3. Compare the recorded ordinary rowid-table control t(id INTEGER PRIMARY KEY,a INTEGER,b INTEGER,v TEXT) containing (1,1,1,'x') through the same method.

- Expected Behavior:
  Duplicate Record should provide an editable duplicate with a complete new composite key and copied non-key data.

- Basis for Expected Behavior:
  Duplicate Record is intended to create a record from the selection. WITHOUT ROWID primary-key fields cannot be NULL, so valid key values must be obtained instead of attempting an all-NULL insert.

- Actual Behavior:
  The method attempted INSERT INTO "main"."t"("a","b","v") VALUES (NULL,NULL,NULL); and reported “NOT NULL constraint failed: t.a”. Only (1,1,'x') remained. The ordinary rowid control created a second row with a new id and copied values.

- Affected Workflow and User Impact:
  This duplication route cannot create the requested composite-key record. The error is visible and the original data remains; no silent deletion is asserted.

- Reproducibility:
  Consistently reproducible

### BUG-028: Duplicate Record leaves a partial row after a UNIQUE conflict

- Environment and Preconditions:
  Create t(id INTEGER PRIMARY KEY,u TEXT UNIQUE,v TEXT) with (1,'unique','x'). u permits NULL but non-NULL values must be unique.

- Steps to Reproduce:
  1. Through the Qt bridge, browse t, click the existing row and invoke the original TableBrowser duplicateRecord method for row 0.
  2. Dismiss the UNIQUE error, activate Write Changes and inspect the grid and native database contents.
  3. Compare the independent control with the same fields and row but no UNIQUE constraint on u.

- Expected Behavior:
  The conflicting duplicate should be rejected atomically or allow a valid new u value before committing a partial record.

- Basis for Expected Behavior:
  A failed duplicate should not leave a partially copied saved row. The UNIQUE constraint correctly prevents reuse of the original u value.

- Actual Behavior:
  The application reported “UNIQUE constraint failed: t.u” but saved an additional row (2,NULL,'x'). The original row remained. Without UNIQUE, the same operation copied both u and v.

- Affected Workflow and User Impact:
  After the reported failure and Write Changes, the database contains an incomplete additional record requiring correction or removal.

- Reproducibility:
  Consistently reproducible

### BUG-029: CSV import drops a final quoted empty record without a trailing newline

- Environment and Preconditions:
  Use exact bytes 76 0A 22 22: header v, LF and "" without a final newline. Start with an empty writable database.

- Steps to Reproduce:
  1. Through the Qt bridge, import import-eof-empty.csv as table imported. Enable first-line headers and retain comma separation, double-quote quoting, UTF-8 and field trimming.
  2. Inspect the preview, accept, activate Write Changes and count saved rows with native SQLite.
  3. Compare the existing fixture containing the same bytes plus a terminal LF.

- Expected Behavior:
  The final quoted empty CSV record should be retained as one row without requiring a terminal newline.

- Basis for Expected Behavior:
  CSV allows a last record without a terminating line break. A quoted empty field still constitutes a record.

- Actual Behavior:
  The target preview and saved table contained zero data rows. The newline control preview contained one empty field and persisted one row as SQL NULL under the recorded settings.

- Affected Workflow and User Impact:
  The import silently drops the final record. The control proves record retention, not preservation of an empty string rather than NULL.

- Reproducibility:
  Consistently reproducible

### BUG-030: Renaming prefix leaves a stale generated expression and changes ab to prefixb

- Environment and Preconditions:
  Create paths(prefix TEXT,name TEXT NOT NULL,paths TEXT GENERATED ALWAYS AS(prefix||name) VIRTUAL,CHECK(length(prefix||name)&gt;0)). Insert prefix=a and name=b; paths initially evaluates to ab.

- Steps to Reproduce:
  1. Through the Qt bridge, open Modify Table for paths. Double-click the actual prefix field-name cell, replace it with prefix1 through keyboard input and leave the field.
  2. Activate OK and Write Changes. Read the saved CREATE statement and row values through native SQLite.
  3. Compare the recorded native rename control whose expressions use prefix1 and whose generated value remains ab.

- Expected Behavior:
  The generated expression should follow prefix1 and continue evaluating the row to ab.

- Basis for Expected Behavior:
  Renaming a referenced column should preserve the expression relationship. The native SQLite rename control updates references and retains ab.

- Actual Behavior:
  The saved schema declared prefix1 but kept GENERATED ALWAYS AS ("prefix" || "name"). This build accepted the stale quoted prefix as a string literal, producing prefixb. Stored a and b remained, and no error appeared.

- Affected Workflow and User Impact:
  The committed generated result changes incorrectly after rename. The CHECK also retains the old reference, but no constraint removal or specific bypass was demonstrated.

- Reproducibility:
  Consistently reproducible

### BUG-031: Renaming name leaves stale CHECK and generated-column references

- Environment and Preconditions:
  Create paths(prefix TEXT,name TEXT NOT NULL,paths TEXT GENERATED ALWAYS AS(prefix||name) VIRTUAL,CHECK(length(prefix||name)&gt;0)) with prefix=a and name=b. Both expressions initially depend on name.

- Steps to Reproduce:
  1. Through the Qt bridge, open Modify Table. Double-click the actual name field-name cell, replace it with name1 through keyboard input and leave the field.
  2. Accept and Write Changes. Inspect the saved CHECK, generated expression and native row values.
  3. Compare the recorded native rename control using name1 in both expressions, with generated value ab.

- Expected Behavior:
  Both expressions should reference name1 after rename and preserve their meaning.

- Basis for Expected Behavior:
  A column rename should preserve dependent expression references; the native control demonstrates the correctly updated references.

- Actual Behavior:
  The saved schema declared name1 but retained CHECK(length("prefix" || "name") &gt; 0) and generated expression ("prefix" || "name"). The stale quoted name was accepted as a literal, producing aname instead of ab. Stored a and b remained; no error appeared.

- Affected Workflow and User Impact:
  The saved CHECK no longer references the renamed input and the companion generated result is wrong. Constraint removal or acceptance of a specifically invalid new row was not independently demonstrated.

- Reproducibility:
  Consistently reproducible
