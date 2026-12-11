# Bug QA Report

## Basic Information

- Software Under Test: Sqlectron
- Software Version: Sqlectron 1.39.0, fixed source commit 5893714299c1e91aae0185f965223d80377558e9
- Shared Test Environment: Ubuntu 22.04.3 LTS x86_64, Linux 5.15.0-100-generic, GNOME/Xorg 1920x1080. Command locale en_US.UTF-8. Guest system zone Asia/Hong_Kong (+0800) was sampled.

## Bug List

### BUG-001: Duplicate result column names hide the first selected value

- Environment and Preconditions:

  Sqlectron at the pinned build was connected to the supplied SQLite sample database. Two one-row CTEs produced LEFT_SENTINEL and RIGHT_SENTINEL under the same output alias, shared. The observation is from the desktop result grid.

- Steps to Reproduce:

  1. Open duplicate-columns.sql in Sqlectron. Its query selects qa_left.shared and qa_right.shared from a CROSS JOIN of two one-row CTEs, with LEFT_SENTINEL and RIGHT_SENTINEL respectively.
  2. Click Execute and inspect the one-row result grid.
  3. As a control, run the same CTE values with output aliases left_shared and right_shared from duplicate-columns-control.sql.

- Expected Behavior:

  The result grid should retain both selected values in column order, even when the output names repeat.

- Basis for Expected Behavior:

  The SELECT list contains two separately selected values. The distinct-alias control confirms that both values are returned and can be shown by this grid when their labels differ.

- Actual Behavior:

  With duplicate names, the grid showed one shared column containing RIGHT_SENTINEL; LEFT_SENTINEL was not visible. With distinct aliases, it showed separate left_shared and right_shared cells containing LEFT_SENTINEL and RIGHT_SENTINEL.

- Affected Workflow and User Impact:

  A user comparing same-named columns cannot inspect the first selected value in this result view.

- Reproducibility:
  Consistently reproducible

### BUG-002: Newly created SQLite table stays absent from the connected sidebar

- Environment and Preconditions:

  Sqlectron 1.39.0 at the fixed commit was connected to the supplied SQLite sample database. The Tables tree showed only items before the test; qa_new_table_1119 did not exist.

- Steps to Reproduce:

  1. Enter and execute CREATE TABLE qa_new_table_1119 (id INTEGER); in a query tab.
  2. After the success message, inspect the Tables tree, then collapse and reopen it.
  3. Disconnect and reconnect to the same SQLite database as a control; inspect Tables again.

- Expected Behavior:

  The new table should appear in the connected database's Tables tree after successful creation.

- Basis for Expected Behavior:

  Sqlectron reports successful execution, SQLite metadata confirms the table exists, and the same tree displays it after reconnecting.

- Actual Behavior:

  The query displayed 'Query executed successfully. Took 0.123s', but the tree still showed only items after execution and collapse/reopen. qa_new_table_1119 appeared after reconnecting.

- Affected Workflow and User Impact:

  A user cannot navigate or inspect a newly created table from the current connection's sidebar until reconnecting. Query execution and stored table contents were not affected in this test.

- Reproducibility:
  Consistently reproducible

### BUG-003: Large SQLite integers are rounded in result JSON

- Environment and Preconditions:

  Sqlectron 1.39.0 at the fixed commit was connected to the supplied SQLite database on Ubuntu 22.04/Xorg. The query uses a signed 64-bit integer above JavaScript's safe integer boundary, plus a safe integer control.

- Steps to Reproduce:

  1. Enter and execute the exact query in bigint-integer.sql: SELECT 9007199254740993 AS big_integer, 9007199254740991 AS safe_integer;
  2. In the result panel, click Copy JSON and inspect the copied value for big_integer.
  3. Run bigint-text-control.sql, which casts the first literal to TEXT, then copy JSON again. Compare with a direct SQLite query using the integer SQL.

- Expected Behavior:

  The integer result should remain 9007199254740993 in the copied result, matching the value returned by SQLite.

- Basis for Expected Behavior:

  9007199254740993 is within SQLite's signed 64-bit integer range. The direct SQLite query returns it exactly; the Sqlectron TEXT control preserves the same digits.

- Actual Behavior:

  Copy JSON produced big_integer: 9007199254740992, while safe_integer was 9007199254740991. The direct SQLite control returned 9007199254740993, and Sqlectron's TEXT control copied big_integer_text as "9007199254740993".

- Affected Workflow and User Impact:

  Users copying large SQLite integer results may silently obtain an incorrect value. This test did not establish changes to stored data or query writes.

- Reproducibility:
  Consistently reproducible

### BUG-004: Canceling CSV export still writes a hidden CSV file

- Environment and Preconditions:

  Sqlectron 1.39.0 at the fixed commit was connected to the supplied SQLite sample database on Ubuntu/Xorg. SELECT name, quantity FROM items; returned one row. The application process working directory was the application working directory, and .csv was absent there before the repeated cancel check.

- Steps to Reproduce:

  1. Run SELECT name, quantity FROM items; and open the result pane Save CSV dialog.
  2. Leave the filename field empty and click the dialog’s Cancel button.
  3. Inspect the application working directory for a file named .csv and inspect its contents. Delete only this test file, repeat the cancel action, and check for .csv again.
  4. As a control, save the same result using the explicit name export-named-control.csv.

- Expected Behavior:

  Cancel should close the save dialog without creating a CSV file.

- Basis for Expected Behavior:

  The native dialog explicitly offers Cancel. Its normal meaning is to abort the save action; the named-save control confirms that a file is generated only when saving is requested.

- Actual Behavior:

  After Cancel, .csv in the application working directory existed as a 34-byte file containing the CSV header and the result row name,quantity / PREVIEW_NEW_1119,12. After removing it and repeating the cancel action, .csv was created again with the same SHA-256 as the explicitly named save control.

- Affected Workflow and User Impact:

  Canceling a result export writes query data to an unrequested hidden file in the application working directory. This can leave a copy of sensitive result data outside the location the user chose. No broader disclosure or overwrite was measured.

- Reproducibility:
  Consistently reproducible

### BUG-005: Tab Delimited Values exports two spaces instead of tab bytes

- Environment and Preconditions:

  Sqlectron 1.39.0 at the fixed commit was connected to the supplied SQLite database on Ubuntu/Xorg. In Settings, Tab Delimited Values was enabled and saved. The stored csvDelimiter was two ASCII spaces (hex 20 20). A one-row query with two columns was used.

- Steps to Reproduce:

  1. Open Settings, enable Tab Delimited Values under CSV Options, click Save at the bottom of the dialog, and reconnect to the SQLite sample database.
  2. Execute tabcsv-query.sql: SELECT name, quantity FROM items;.
  3. Choose Save CSV for the result and save as tabcsv-confirmed.csv. Inspect the file bytes between name and quantity and between PREVIEW_NEW_1119 and 12.
  4. Compare with the same query saved under the default comma setting in export-named-control.csv.

- Expected Behavior:

  When Tab Delimited Values is enabled, each field separator in the exported result should be a tab byte (09).

- Basis for Expected Behavior:

  The Settings control says “Tab Delimited Values” and explains “Use tabs for exporting CSVs when checked.” Tab is byte 09, whereas a space is byte 20.

- Actual Behavior:

  The saved result used two ASCII spaces, bytes 20 20, between each field. The saved configuration also contained csvDelimiter as two spaces. The comma-setting control used byte 2c between the same fields.

- Affected Workflow and User Impact:

  A tab-separated-value consumer will treat each exported line as one field or misparse it. This test measured the saved file only.

- Reproducibility:
  Consistently reproducible

### BUG-006: Open Query file chooser opens behind the Sqlectron window

- Environment and Preconditions:

  Sqlectron 1.39.0 at the fixed commit was connected to local PostgreSQL on Ubuntu 22.04 GNOME/Xorg at 1920x1080. The app was maximized for the repeated target checks; no other file chooser was open at the start.

- Steps to Reproduce:

  1. Activate the Sqlectron query window and choose File > Open Query or press Ctrl+O.
  2. Observe the desktop without changing window focus; inspect the X11 window stack for the new native file chooser.
  3. Raise the untitled chooser window with the window manager and inspect its SQL file list. Dismiss it, activate Sqlectron, and repeat Ctrl+O.
  4. As a placement control, unmaximize Sqlectron and repeat Ctrl+O; compare the chooser and app window stack.

- Expected Behavior:

  The Open Query file chooser should appear above the app so the user can select a SQL file.

- Basis for Expected Behavior:

  Open Query requests a file selection. The native chooser contains the existing query-open.sql file when raised manually, confirming that the requested dialog exists and is the next required interaction.

- Actual Behavior:

  After invocation, Sqlectron remained above the newly created untitled chooser in the X11 stacking order. On a maximized app the chooser was entirely hidden; the desktop still showed the query editor and no usable file dialog. Raising the untitled window exposed the SQL chooser. The second maximized invocation again placed it behind Sqlectron. A nonmaximized invocation also left the chooser behind the app, with only a portion visible at the screen edge.

- Affected Workflow and User Impact:

  Open Query appears to do nothing and the user cannot select a SQL file until they manually find and raise the hidden native dialog. This is a window placement failure on the measured GNOME/Xorg desktop.

- Reproducibility:
  Consistently reproducible

- Additional Observation:
  A Save Query observation on the same fixed Linux/GNOME/Xorg build also left the native dialog behind the main window (November 19, 07:47 UTC). After invoking Save for the editor text SELECT 45 AS delayed_marker;, the desktop showed Saving query without a foreground chooser; the later saved query-save-control tab showed that saving itself succeeded. The Save-specific stack order was recorded in that observation.

### BUG-007: PostgreSQL INSERT RETURNING rows are hidden by the success message

- Environment and Preconditions:

  Sqlectron 1.39.0 at commit 5893714299c1e91aae0185f965223d80377558e9, on Ubuntu 22.04 GNOME/Xorg, was connected through its PostgreSQL driver to the local qa_sys028 database. The empty returning_probe table had id INTEGER PRIMARY KEY and note TEXT.

- Steps to Reproduce:

  1. In the connected query editor, execute pg-insert-returning.sql: INSERT INTO returning_probe (id, note) VALUES (101, 'RETURNED_SENTINEL') RETURNING id, note;
  2. Inspect the result area. Query the database for id 101 with psql to confirm the inserted row.
  3. As a display control, execute pg-select-returning-control.sql in the same Sqlectron connection: SELECT id, note FROM returning_probe WHERE id = 101;

- Expected Behavior:

  The INSERT RETURNING result should display the returned id and note row in the result area.

- Basis for Expected Behavior:

  PostgreSQL RETURNING requests a row result from the INSERT. The database query confirms the row values, and the same Sqlectron result grid displays them for a SELECT control.

- Actual Behavior:

  The INSERT completed and Sqlectron displayed only "Query executed successfully. Affected rows: 1." with no returned row or export controls. PostgreSQL contained 101|RETURNED_SENTINEL. The SELECT control displayed one row with id 101 and note RETURNED_SENTINEL.

- Affected Workflow and User Impact:

  A user relying on RETURNING to inspect an inserted key or generated values cannot read those values in Sqlectron, even though PostgreSQL executed the statement. The inserted row was retained; this report does not claim database data loss.

- Reproducibility:
  Consistently reproducible

### BUG-008: PostgreSQL temporary tables disappear between queries in one connection

- Environment and Preconditions:

  Sqlectron 1.39.0 at fixed commit 5893714299c1e91aae0185f965223d80377558e9 ran on Ubuntu 22.04 GNOME/Xorg and was connected through its PostgreSQL driver to the local qa_sys028 database. The test table name did not exist before the first query.

- Steps to Reproduce:

  1. In the connected query tab, execute pg-temp-create.sql: CREATE TEMP TABLE temp_probe_1119 AS SELECT 777 AS marker; Verify the success message.
  2. Without disconnecting or changing the database, replace the editor contents with pg-temp-select.sql: SELECT marker FROM temp_probe_1119; Verify the input before clicking Execute.
  3. As a control, execute pg-temp-same-batch.sql in one GUI execution; it creates a differently named temporary table and immediately selects its marker. Copy the second result as CSV.

- Expected Behavior:

  The temporary table created for the active PostgreSQL connection should remain available to a subsequent query in that connection until the session ends.

- Basis for Expected Behavior:

  PostgreSQL temporary tables belong to a session. Sqlectron retained the same visible connection and database; in the same GUI execution, the create-and-select control returned marker 777.

- Actual Behavior:

  The standalone CREATE TEMP TABLE displayed Query executed successfully. The subsequent verified SELECT displayed relation "temp_probe_1119" does not exist. The same-execution control returned one marker row and its copied CSV contained marker and 777.

- Affected Workflow and User Impact:

  A PostgreSQL user cannot build a temporary working table in one query and read it in the next query within the apparent same connection. The report does not claim a permanent table or stored data was deleted.

- Reproducibility:
  Consistently reproducible

### BUG-009: Rapid Ctrl+A replacement can run the previous SQL query

- Environment and Preconditions:

  Sqlectron 1.39.0 at commit 5893714299c1e91aae0185f965223d80377558e9 ran on Ubuntu 22.04 GNOME/Xorg with a connected PostgreSQL query tab. The editor contained a previously executed SELECT, and the result area showed its value.

- Steps to Reproduce:

  1. Enter and execute SELECT 45 AS delayed_marker; in the connected query editor; confirm the result is 45.
  2. Click in the editor, press Ctrl+A, and immediately type SELECT 46 AS fast_then_execute; at roughly 75 ms per key, without waiting after the selection. Wait two seconds and inspect the complete new SQL in the editor.
  3. Click Execute and inspect both the editor and the result. As a timing control, repeat Ctrl+A on an existing query but wait about 0.5 seconds before typing the replacement at the same key rate.

- Expected Behavior:

  Execute should run the SQL visibly present in the editor; selecting all and replacing text should not restore or execute the previous query.

- Basis for Expected Behavior:

  The complete SELECT 46 AS fast_then_execute; was visible immediately before Execute. A delayed replacement in the same editor was retained and executed normally, returning 45 for its requested control query.

- Actual Behavior:

  Immediately before Execute, the editor displayed SELECT 46 AS fast_then_execute; while the prior result was 45. After clicking Execute, the editor reverted to SELECT 45 AS delayed_marker; and the result again showed 45. Two other immediate Ctrl+A replacement attempts with SELECT 43 and SELECT 44 also reverted to the previous SELECT 42; a replacement entered after a 0.5-second pause remained visible.

- Affected Workflow and User Impact:

  A user who quickly replaces a selected query can lose the new SQL or execute the old SQL without a warning. The controlled experiment used read-only SELECT statements.

- Reproducibility:
  Consistently reproducible

### BUG-010: PostgreSQL function browser collapses overloads to one entry

- Environment and Preconditions:

  Sqlectron 1.39.0 at fixed commit 5893714299c1e91aae0185f965223d80377558e9 ran on Ubuntu 22.04 GNOME/Xorg, connected through its PostgreSQL driver to qa_sys028. The public schema initially had no qa_overload_1119 test function.

- Steps to Reproduce:

  1. Execute pg-overload.sql in the connected query editor. It creates public.qa_overload_1119(x integer) and public.qa_overload_1119(x text); verify both success messages.
  2. Execute pg-overload-control.sql and confirm the PostgreSQL catalog returns two signatures: x integer and x text.
  3. Disconnect and reconnect to refresh the sidebar, then expand Functions > public and inspect entries for qa_overload_1119. Click and double-click the visible entry.

- Expected Behavior:

  Both PostgreSQL overloads should be discoverable in the function browser, with their signatures or otherwise distinguishable entries.

- Basis for Expected Behavior:

  The PostgreSQL catalog query executed through the same GUI returned two public functions with the same name and different argument types. Issue #455 reports that this browser should display overloaded functions; reconnect removes the stale tree as an explanation. The two captured issue comments identify PostgreSQL 10.13 and a contributor investigation; neither describes the one-entry behavior as intentional.

- Actual Behavior:

  After reconnection, Functions > public showed only one public.qa_overload_1119 row without an argument signature, while the catalog control showed both x integer and x text. Clicking and double-clicking the row did not expose a second overload or a signature list.

- Affected Workflow and User Impact:

  A user browsing PostgreSQL functions cannot discover which overloads exist or distinguish them in the sidebar. This test does not claim that SQL calls to either function fail.

- Reproducibility:
  Consistently reproducible

### BUG-011: A first result column's moderate-length header is clipped despite free space

- Environment and Preconditions:

  Sqlectron 1.39.0 at fixed commit 5893714299c1e91aae0185f965223d80377558e9 ran on Ubuntu 22.04 GNOME/Xorg, connected to local PostgreSQL qa_sys028. The result pane was about 1580 pixels wide with only two columns and no horizontal overflow.

- Steps to Reproduce:

  1. Execute grid-width-first.sql: SELECT 123 AS column_header_should_fit, 4 AS b; Inspect the first result header and the unused width of the second column.
  2. Execute grid-width-last.sql with the same values and aliases in reverse order: SELECT 4 AS b, 123 AS column_header_should_fit; Inspect the second result header.

- Expected Behavior:

  With ample result-pane width, the moderate-length column_header_should_fit alias should be legible regardless of whether it is the first or last of two columns.

- Basis for Expected Behavior:

  The same alias and value render fully when placed last under the same pane size. The pinned source's resolveCellWidth comment says column widths should use header text and the first 30 row values; the first-column alias is shorter than its stated 220-pixel cap.

- Actual Behavior:

  As the first column, the header displayed only column_head... in a roughly 120-pixel column while the b column occupied the remaining wide pane. Reversing only the column order displayed the entire column_header_should_fit header in the last column, with the same values 123 and 4.

- Affected Workflow and User Impact:

  A user scanning a wide result set can miss or confuse the full name of a non-final column even when the result pane has ample space. The row values were present; this report does not claim data loss or an export defect.

- Reproducibility:
  Consistently reproducible

### BUG-012: A completed query is shown in the tab selected while it finishes

- Environment and Preconditions:

  Sqlectron 1.39.0 at fixed commit 5893714299c1e91aae0185f965223d80377558e9 ran on Ubuntu 22.04 GNOME/Xorg with an active local PostgreSQL qa_sys028 connection and two query tabs. Tab #1 contained the read-only pg_sleep(5) query; tab #2 contained a separate read-only marker query.

- Steps to Reproduce:

  1. In tab #2 execute tab-async-control.sql, SELECT 'TAB_TWO' AS tab_marker;, and confirm its result is TAB_TWO.
  2. Switch to tab #1 and execute tab-async-slow.sql, SELECT pg_sleep(5), 'TAB_ONE' AS tab_marker;. While tab #1 shows a running query, switch to tab #2 before completion.
  3. Stay on tab #2 until the first query completes, inspect tab #2's editor and result, then return to tab #1.

- Expected Behavior:

  Each query's result and loading state should remain attached to the tab that submitted it; tab #1 should receive TAB_ONE, while tab #2 should keep its own TAB_TWO result.

- Basis for Expected Behavior:

  The two tabs have independently visible SQL texts and tab #2 returned TAB_TWO before the delayed query began. The delayed SQL was submitted from tab #1, as shown by its running state before switching.

- Actual Behavior:

  After tab #1's delayed query completed while tab #2 was selected, tab #2 still showed SELECT 'TAB_TWO' in its editor but its result grid displayed TAB_ONE and a pg_sleep column. Returning to tab #1 showed its SELECT pg_sleep(5)...TAB_ONE editor still in a Loading state with no result.

- Affected Workflow and User Impact:

  A user switching tabs while a query runs can read another tab's result as if it belonged to the visible SQL and may be unable to see the result in the submitting tab. This probe used read-only SQL; no write-side consequences were tested.

- Reproducibility:
  Consistently reproducible

### BUG-013: Canceling Open Query displays an undefined-path error

- Environment and Preconditions:

  Sqlectron 1.39.0 at fixed commit 5893714299c1e91aae0185f965223d80377558e9 ran on Ubuntu 22.04 GNOME/Xorg, connected to local MariaDB through its MySQL driver. An existing query-open.sql file was available for the matched control.

- Steps to Reproduce:

  1. Press Ctrl+O to open the native Open Query chooser. Raise the chooser if it opens behind the main window, then click Cancel.
  2. Observe the query workspace. Repeat Ctrl+O and select query-open.sql to verify the successful file-open route.

- Expected Behavior:

  Cancel should quietly close the chooser and preserve the current query. Selecting an SQL file should load its contents.

- Basis for Expected Behavior:

  Cancel is an explicit action in the native chooser, and the same chooser successfully loads the existing query-open.sql file when a path is selected. Issue #692 separately records that cancel cases in the file dialog methods need handling.

- Actual Behavior:

  After Cancel, the workspace showed Error invoking remote method DB_QUERY_OPEN: TypeError [ERR_INVALID_ARG_TYPE]: The path argument must be of type string. Received undefined. Selecting query-open.sql on the second attempt loaded its OPEN_QUERY_SENTINEL SQL into the editor.

- Affected Workflow and User Impact:

  A routine decision to cancel Open Query exposes an internal error and leaves a red error banner in the workspace. No file modification or data loss was observed.

- Reproducibility:
  Consistently reproducible

### BUG-014: Saving a query with an uppercase .SQL extension adds a second .sql suffix

- Environment and Preconditions:

  Sqlectron 1.39.0 at fixed commit 5893714299c1e91aae0185f965223d80377558e9 ran on Ubuntu 22.04 GNOME/Xorg with the supplied SQLite database and an unsaved query. The native Save Query chooser was manually raised when it appeared behind the main window.

- Steps to Reproduce:

  1. Press Ctrl+S, type null_case_probe.SQL into the Save Query chooser, and click Save.
  2. Inspect the application working directory for the saved filename.
  3. Use Ctrl+Shift+S with the same SQL and type null_case_probe_control.sql as a lower-case extension control; inspect the resulting file and compare its contents.

- Expected Behavior:

  A requested filename already ending in .SQL should be saved under that exact name; the same should hold for .sql.

- Basis for Expected Behavior:

  The chooser accepts the typed filename as the save target, and a lower-case .sql name is saved exactly. The two files contain the same SQL, isolating the extension case from content differences.

- Actual Behavior:

  Sqlectron reported a successful save, but null_case_probe.SQL was absent and null_case_probe.SQL.sql existed (76 bytes). The lower-case control produced exactly null_case_probe_control.sql (76 bytes); their contents matched byte-for-byte.

- Affected Workflow and User Impact:

  The saved query appears at a different path than the user requested, so another tool or collaborator looking for the .SQL filename may fail to find it.

- Reproducibility:
  Consistently reproducible

### BUG-015: Dark Theme makes the active database breadcrumb nearly unreadable

- Environment and Preconditions:

  Sqlectron 1.39.0 at fixed commit 5893714299c1e91aae0185f965223d80377558e9 ran on Ubuntu 22.04 GNOME/Xorg with the saved Local PG QA connection. The same qa_sys028 database was active for both theme captures.

- Steps to Reproduce:

  1. Open Settings, enable Dark Theme and Save.
  2. Connect to Local PG QA and select qa_sys028. Inspect the active database name in the header breadcrumb.
  3. Disable Dark Theme, Save and reconnect to the same database for a matched control.

- Expected Behavior:

  The active database name should remain legible against the header in both supported themes.

- Basis for Expected Behavior:

  The breadcrumb identifies the database that will receive queries. Light Theme presents the name clearly, and the preceding connection name remains readable in Dark Theme, so the active database name should be equally usable.

- Actual Behavior:

  With Dark Theme the active qa_sys028 breadcrumb is dark on the dark header and almost disappears. With Light Theme restored the same name is clearly visible against white.

- Affected Workflow and User Impact:

  The active database is hard to verify before executing queries, particularly when one server offers multiple databases.

- Reproducibility:
  Consistently reproducible

### BUG-016: Copy JSON silently turns PostgreSQL Infinity and NaN into null

- Environment and Preconditions:

  Sqlectron 1.39.0 at fixed commit 5893714299c1e91aae0185f965223d80377558e9 ran on Ubuntu 22.04 GNOME/Xorg with a local PostgreSQL connection. The query returns valid float8 Infinity and NaN values plus finite 42.

- Steps to Reproduce:

  1. Execute SELECT 'Infinity'::float8 AS pos_inf, 'NaN'::float8 AS nan_value, 42::float8 AS finite_control;.
  2. Inspect the grid, then use Copy JSON and Copy CSV on the same settled result and compare clipboard bytes.

- Expected Behavior:

  Non-finite values should be preserved through an explicit representation or an export warning; they should not silently become null.

- Basis for Expected Behavior:

  The grid identifies the values as Infinity and NaN, and the same-result CSV preserves those values as distinct text. JSON cannot represent them as numeric literals, but silent null substitution changes their meaning.

- Actual Behavior:

  The grid and CSV show Infinity,NaN,42. Copy JSON produces {"pos_inf":null,"nan_value":null,"finite_control":42}.

- Affected Workflow and User Impact:

  A JSON consumer can mistake non-finite numerical results for missing values, silently changing calculations and audit records.

- Reproducibility:
  Consistently reproducible

### BUG-017: PostgreSQL EXPLAIN FORMAT JSON renders only [object Object]

- Environment and Preconditions:

  Sqlectron 1.39.0 at fixed commit 5893714299c1e91aae0185f965223d80377558e9 ran on Ubuntu 22.04 GNOME/Xorg with the Local PG QA PostgreSQL connection. The test statements are read-only.

- Steps to Reproduce:

  1. Execute EXPLAIN (FORMAT JSON) SELECT 42 AS plan_marker; and inspect QUERY PLAN.
  2. Change only FORMAT JSON to FORMAT TEXT, execute again and compare the displayed plan.

- Expected Behavior:

  The requested JSON plan should be readable as structured JSON or an intelligible object view.

- Basis for Expected Behavior:

  FORMAT JSON is a PostgreSQL plan format. The same query with FORMAT TEXT displays plan details in Sqlectron, establishing that the plan result path is functional for text.

- Actual Behavior:

  The JSON-format result displays only [object Object] under QUERY PLAN. The text-format control shows a Result plan with cost and row information.

- Affected Workflow and User Impact:

  A user cannot inspect structured plan details through the GUI after requesting JSON format.

- Reproducibility:
  Consistently reproducible

### BUG-018: Advertised Ctrl+Enter Execute shortcut inserts a newline instead of running selected SQL

- Environment and Preconditions:

  Sqlectron 1.39.0 at fixed commit 5893714299c1e91aae0185f965223d80377558e9 ran on Ubuntu 22.04 GNOME/Xorg with a local PostgreSQL connection. Query > Execute and the bundled manual list Ctrl+Enter and Ctrl+R. The editor holds two read-only SELECT lines.

- Steps to Reproduce:

  1. Enter SELECT 111 AS first_marker; and SELECT 222 AS second_marker; on separate lines.
  2. Select the second line and press Ctrl+Enter (X11 ctrl+Return). Observe the editor/result.
  3. Select the same second line and press Ctrl+R as a shortcut control.

- Expected Behavior:

  Ctrl+Enter executes the selected SQL and returns second_marker=222, matching Ctrl+R and the visible menu contract.

- Basis for Expected Behavior:

  The fixed-build Query menu and bundled keyboard-shortcuts document explicitly label Ctrl+Enter as Execute. Ctrl+R on the identical selected line succeeds.

- Actual Behavior:

  Ctrl+Enter added a blank editor line and did not execute the selection; a repeat added another empty line. Ctrl+R returned second_marker=222.

- Affected Workflow and User Impact:

  The advertised shortcut changes SQL text rather than running it, disrupting users who execute selected statements from multi-line scripts.

- Reproducibility:
  Consistently reproducible

### BUG-019: A __proto__ result alias blanks the Sqlectron workspace

- Environment and Preconditions:

  Sqlectron 1.39.0 at fixed commit 5893714299c1e91aae0185f965223d80377558e9 ran on Ubuntu 22.04 GNOME/Xorg with a local PostgreSQL connection. The test SELECT is read-only.

- Steps to Reproduce:

  1. Execute SELECT 7 AS "__proto__", 9 AS normal_value; after verifying the full SQL in the editor.
  2. Observe the workspace after several seconds.
  3. Reload the app, reconnect, and execute SELECT 7 AS proto_value, 9 AS normal_value; as a matched control.

- Expected Behavior:

  The valid SELECT returns 7 and 9 under their column names, or shows a bounded query error while retaining the application UI.

- Basis for Expected Behavior:

  PostgreSQL permits the quoted alias, and the same two constants with a normal alias render as a two-column row. The alias should be treated as result data rather than disabling the GUI.

- Actual Behavior:

  Executing the __proto__ alias left the Sqlectron content area entirely white while its native menu/process remained. Ctrl+Shift+R restored the home screen; the normal-alias control displayed proto_value=7 and normal_value=9.

- Affected Workflow and User Impact:

  A legitimate result column can interrupt the entire query workspace until reload, risking loss of unsaved editor and tab state.

- Reproducibility:
  Consistently reproducible

### BUG-020: Testing PostgreSQL makes a subsequent MySQL card connect to PostgreSQL instead

- Environment and Preconditions:

  Sqlectron 1.39.0 at fixed commit 5893714299c1e91aae0185f965223d80377558e9 ran on Ubuntu 22.04 GNOME/Xorg. Saved Local PG QA and Local MySQL QA point to separate running PostgreSQL and MariaDB services on the task guest.

- Steps to Reproduce:

  1. At the server list, edit Local PG QA and click Test; wait for Successfully connected, then Cancel without saving.
  2. Connect Local MySQL QA. Inspect its database sidebar and execute SELECT current_setting('server_version') AS engine_version;.
  3. Disconnect, connect Local MySQL QA directly, and execute SELECT VERSION() AS engine_version; as a control.

- Expected Behavior:

  The MySQL card should connect to MariaDB, and a PostgreSQL-only current_setting call should not succeed under it, regardless of the earlier PG Test.

- Basis for Expected Behavior:

  The two saved cards advertise different engines and ports. A direct MySQL connection displays MariaDB tables and version, proving the saved MySQL target is valid.

- Actual Behavior:

  After the PG Test, the header said Local MySQL QA but the sidebar showed PostgreSQL databases and current_setting returned PostgreSQL 14.24. After disconnect and direct MySQL connection, the sidebar showed bit_probe and VERSION() returned MariaDB 10.6.23.

- Affected Workflow and User Impact:

  The app can silently direct SQL to the wrong backend after a connection test, creating a serious wrong-target risk for database work.

- Reproducibility:
  Consistently reproducible

### BUG-021: Same-named PostgreSQL tables in different schemas show the wrong columns

- Environment and Preconditions:

  Sqlectron 1.39.0 at fixed commit 5893714299c1e91aae0185f965223d80377558e9 ran on Ubuntu 22.04 GNOME/Xorg, connected to PostgreSQL database qa_sys028. Two test schemas each contain a table named same_name; their single columns have different names and types.

- Steps to Reproduce:

  1. Create qa_alpha_1119.same_name(alpha_value integer) and qa_beta_1119.same_name(beta_text text) using the attached setup SQL, then reconnect Sqlectron to refresh metadata.
  2. Expand Tables > qa_alpha_1119 > same_name > Columns and confirm alpha_value.
  3. Expand Tables > qa_beta_1119 > same_name > Columns. Click the qa_beta_1119 table label to run its generated SELECT as a control.

- Expected Behavior:

  Each table should list its own PostgreSQL columns; qa_beta_1119.same_name should list beta_text, matching its SELECT result and the PostgreSQL catalog.

- Basis for Expected Behavior:

  The test PostgreSQL catalog independently lists alpha_value only for qa_alpha_1119.same_name and beta_text only for qa_beta_1119.same_name. Sqlectron can select the beta table and display beta_text/BETA_MARKER correctly, so the underlying object is accessible.

- Actual Behavior:

  After alpha was expanded, expanding beta displayed alpha_value INTEGER under qa_beta_1119.same_name. Clicking the beta table ran SELECT * FROM "qa_beta_1119"."same_name" LIMIT 100, whose result correctly had beta_text and BETA_MARKER while the beta sidebar still showed alpha_value.

- Affected Workflow and User Impact:

  The schema explorer misidentifies a table’s columns when another schema contains a table with the same name. A user can inspect or generate work against the wrong structure.

- Reproducibility:
  Consistently reproducible

### BUG-022: Open Query silently replaces unsaved SQL in the current tab

- Environment and Preconditions:

  Sqlectron 1.39.0 at fixed commit 5893714299c1e91aae0185f965223d80377558e9 ran on Ubuntu 22.04 GNOME/Xorg with Local PG QA connected. A new query tab contained unsaved SELECT 123 AS UNSAVED_MARKER;. The separate test open-target.sql file contained SELECT 987 AS FILE_TARGET_MARKER;.

- Steps to Reproduce:

  1. Create a new query tab and type SELECT 123 AS UNSAVED_MARKER; without saving; verify it is visible.
  2. Press Ctrl+O, bring the native Open chooser to the front, select the attached open-target.sql file, and click Open.
  3. Inspect the active tab, then press Ctrl+Z in the editor to check whether the prior text can be recovered.

- Expected Behavior:

  Opening a file should preserve the unsaved query in another tab or ask before replacing it; if it replaces the text, Undo should restore the unsaved edit.

- Basis for Expected Behavior:

  Sqlectron exposes an explicit Discard control for editor contents, so replacing a user-written query through another action without confirmation defeats that protection. The attached file contains a different sentinel from the unsaved editor text.

- Actual Behavior:

  Open Query renamed the active tab open-target and replaced SELECT 123 AS UNSAVED_MARKER; with SELECT 987 AS FILE_TARGET_MARKER; without a warning or a new tab. Ctrl+Z did not restore the unsaved text.

- Affected Workflow and User Impact:

  A user can lose an unsaved SQL draft by opening another query file in the same tab, with no visible recovery path through Undo.

- Reproducibility:
  Consistently reproducible

### BUG-023: Text settings revert nonnumeric values instead of accepting them

- Environment and Preconditions:

  Sqlectron 1.39.0 at fixed commit 5893714299c1e91aae0185f965223d80377558e9 ran on Ubuntu 22.04 GNOME/Xorg. The saved Settings dialog initially showed comma for Custom CSV Delimiter Character and Lato for Custom Font.

- Steps to Reproduce:

  1. Open Settings from the server list. In Custom CSV Delimiter Character, select the current comma and type a semicolon; inspect the value after the UI update.
  2. In that same field, type digit 9 as an input control; then select it and type semicolon again.
  3. Select Custom Font and type Arial; inspect the value. Cancel and reopen Settings to confirm no test value was saved.

- Expected Behavior:

  The CSV delimiter field should retain a semicolon so the documented custom-character option can be saved. The Custom Font field should retain the typed font name before Save.

- Basis for Expected Behavior:

  The fixed Settings dialog labels the CSV field Custom CSV Delimiter Character and states that characters entered override the comma/tab switch. The font field explicitly accepts a custom font name. A digit remaining in the same CSV input controls for focus and typing.

- Actual Behavior:

  Typing semicolon caused the CSV field to revert to comma immediately, while digit 9 remained visible. Typing Arial caused the font field to revert to Lato immediately. Canceling and reopening showed the original comma and Lato values, so no test setting was saved.

- Affected Workflow and User Impact:

  Users cannot enter ordinary nonnumeric custom CSV delimiters or a textual custom font through Settings, preventing the advertised preferences from being configured.

- Reproducibility:
  Consistently reproducible

### BUG-024: CSV export reverses the displayed order of numeric column labels

- Environment and Preconditions:

  Sqlectron 1.39.0 at fixed commit 5893714299c1e91aae0185f965223d80377558e9 ran on Ubuntu 22.04 GNOME/Xorg, connected to PostgreSQL qa_sys028. The default CSV delimiter was comma. The query selected two read-only constants with quoted numeric aliases in SQL order "2", "1".

- Steps to Reproduce:

  1. Execute the attached numeric-alias.sql query: SELECT 'LEFT_MARKER' AS "2", 'RIGHT_MARKER' AS "1";.
  2. Verify that the result grid shows column 2/LEFT_MARKER before column 1/RIGHT_MARKER. Click Copy as CSV and inspect the clipboard bytes.
  3. Run numeric-alias-control.sql with the same values under alpha and beta aliases, then copy CSV as a matched control.

- Expected Behavior:

  CSV should preserve the result grid and SQL column order, writing 2,1 followed by LEFT_MARKER,RIGHT_MARKER. The ordinary-alias control should likewise retain alpha,beta order.

- Basis for Expected Behavior:

  A CSV export of a relational result must keep the ordered SELECT projection and its displayed grid order so positional consumers receive the same columns. The control verifies that copying itself works and the selected result is current.

- Actual Behavior:

  The numeric-alias grid showed 2/LEFT_MARKER then 1/RIGHT_MARKER, but its copied CSV bytes were 1,2\nRIGHT_MARKER,LEFT_MARKER\n. The control grid and CSV both retained alpha,beta and LEFT_MARKER,RIGHT_MARKER order.

- Affected Workflow and User Impact:

  When column labels look like integer keys, copying CSV silently changes column positions from the visible result and SQL projection. Positional imports or manual comparisons can interpret values under the wrong expected order.

- Reproducibility:
  Consistently reproducible

### BUG-025: Multiple SELECT results show row counts and headers but hide their data rows

- Environment and Preconditions:

  Sqlectron 1.39.0 at fixed commit 5893714299c1e91aae0185f965223d80377558e9 ran on Ubuntu 22.04 GNOME/Xorg, connected to PostgreSQL qa_sys028. Both attached SELECT statements return one read-only string row.

- Steps to Reproduce:

  1. In one query tab, execute the attached two-results.sql containing SELECT 'FIRST_RESULT' AS result_marker; followed by SELECT 'SECOND_RESULT' AS result_marker;.
  2. Inspect Query 1 and Query 2 result panels and their Rows badges and headers; use Copy JSON on Query 1 to confirm its data exists.
  3. In a separate tab execute the first SELECT alone from two-results-control.sql and compare row visibility.

- Expected Behavior:

  Each one-row result panel should show its returned value below result_marker, as the single-query control does.

- Basis for Expected Behavior:

  Both result panels report Rows 1. Copy JSON from Query 1 contains FIRST_RESULT, proving the first value reached the app. The identical first SELECT alone visibly renders FIRST_RESULT.

- Actual Behavior:

  With both statements in one tab, Query 1 and Query 2 panels showed Rows 1 and result_marker headers but neither displayed its data row. Copy JSON from Query 1 contained FIRST_RESULT. The single-query control rendered FIRST_RESULT visibly below the header.

- Affected Workflow and User Impact:

  Executing a batch of SELECT statements leaves users unable to inspect returned values in the result grid even though the backend returned them, disrupting comparison and multi-query analysis.

- Reproducibility:
  Consistently reproducible

### BUG-026: Zero-row UPDATE omits the affected-row count from its success message

- Environment and Preconditions:

  Sqlectron 1.39.0 at fixed commit 5893714299c1e91aae0185f965223d80377558e9 ran on Ubuntu 22.04 GNOME/Xorg with the test Sample SQLite database. The items table had one row with quantity 12.

- Steps to Reproduce:

  1. Run the attached update-zero.sql: UPDATE items SET quantity = quantity WHERE 1 = 0;.
  2. Inspect the success message for an affected-row count.
  3. Run the matched update-one.sql, changing only the predicate to WHERE 1 = 1, and compare the success message.

- Expected Behavior:

  The zero-row UPDATE should explicitly report Affected rows: 0, just as the one-row control reports Affected rows: 1.

- Basis for Expected Behavior:

  The WHERE 1 = 0 predicate matches no rows, while the one-row items table and WHERE 1 = 1 control match one row. Both statements are valid and the app displays an affected-row count for the one-row execution.

- Actual Behavior:

  The zero-row UPDATE displayed only “Query executed successfully. Took 0.080s.” with no affected-row count. The matched one-row UPDATE displayed “Affected rows: 1.” The database still had one row with quantity 12 after the checks.

- Affected Workflow and User Impact:

  Users cannot tell from the success message whether an UPDATE changed zero rows or the app omitted the count, making missed predicates and no-op writes harder to detect.

- Reproducibility:
  Consistently reproducible

### BUG-027: Long JSON values overflow the Content Preview dialog and hide its right-hand content

- Environment and Preconditions:

  Sqlectron 1.39.0 at fixed commit 5893714299c1e91aae0185f965223d80377558e9 ran on Ubuntu 22.04 GNOME/Xorg at 1920x1080, connected to the test PostgreSQL qa_sys028 database. The one-row query returned a JSONB array and object with 300-character string values.

- Steps to Reproduce:

  1. Execute json-preview-long.sql. Confirm the result has one row with arr and obj JSONB columns.
  2. Right-click the obj cell and choose Open Preview.
  3. Inspect Plain Text, then select JSON in the same Content Preview dialog.
  4. For a matched control, execute json-preview-short.sql, right-click its short obj cell, and open Content Preview.

- Expected Behavior:

  The preview should keep the complete JSON and its controls within the dialog or provide a usable way to scroll to the right-hand content.

- Basis for Expected Behavior:

  Content Preview is the app's dedicated full-value inspection action for a truncated result cell. The short JSON object uses the same action and fits within the dialog with a visible Close command.

- Actual Behavior:

  For the long object, Plain Text and JSON modes both rendered the unbroken value beyond the right border of the centered dialog and beyond the 1920-pixel desktop edge. No horizontal scrollbar or reachable right-hand content was visible, and the usual bottom Close button was outside the visible dialog content. The short object {"a":1} fit inside the same preview and showed Close.

- Affected Workflow and User Impact:

  Users opening a long JSON cell cannot inspect its complete content in the preview; the value extends off-screen instead of staying inside the inspection surface.

- Reproducibility:
  Consistently reproducible

### BUG-028: Rapid tab switch closes the newly selected tab instead of the clicked tab

- Environment and Preconditions:

  Sqlectron 1.39.0 at fixed commit 5893714299c1e91aae0185f965223d80377558e9 on Ubuntu 22.04 Xorg, connected to the supplied SQLite database. Four query tabs are open. Tab #3 contains unsaved SELECT 333 AS TAB_THREE; and #4 contains unsaved SELECT 444 AS TAB_FOUR;.

- Steps to Reproduce:

  1. With #4 active, click the close icon on inactive tab #3.
  2. Within 200 ms, click tab #4 again and wait one second.
  3. Inspect which tab and unsaved SQL remain. Then close the active #3 without switching as a control.

- Expected Behavior:

  Only the clicked #3 tab should close; #4 and its unsaved TAB_FOUR SQL should remain.

- Basis for Expected Behavior:

  The tab's close control invokes removeQuery(queryId) for that tab. The ordinary close control removes its clicked tab; the action carries the target ID.

- Actual Behavior:

  The rapid switch removed #4 and its TAB_FOUR draft, while #3 and TAB_THREE remained. Closing the then-active #3 without switching removed #3 as expected.

- Affected Workflow and User Impact:

  A user closing one tab while switching to another can lose the newly selected tab's unsaved SQL.

- Reproducibility:
  Consistently reproducible

### BUG-029: Changing a MySQL connection to PostgreSQL by URI retains MySQL port 3306

- Environment and Preconditions:

  Sqlectron 1.39.0 at fixed commit 5893714299c1e91aae0185f965223d80377558e9 on Ubuntu 22.04/Xorg. A new offline connection form starts with MySQL selected; no database service or network connection is used.

- Steps to Reproduce:

  1. Add a connection and select MySQL; observe the default Port field 3306.
  2. Name it URI Port Probe, reveal the synthetic password and enter postgres://uri_user:marker12345@127.0.0.1/uri_db in the URI field, without a port.
  3. Save the card and inspect its PostgreSQL icon, displayed address and saved port. As a control, open a fresh form and select PostgreSQL directly.

- Expected Behavior:

  The recognized PostgreSQL URI should use PostgreSQL's default port 5432 when the URI has no explicit port.

- Basis for Expected Behavior:

  The same fixed-build connection form displays 5432 immediately after a fresh PostgreSQL selection. PostgreSQL's default TCP port is 5432; the entered URI contains no override. The URI field changes Database Type to PostgreSQL, so the former MySQL default is no longer applicable.

- Actual Behavior:

  The URI changed Database Type to PostgreSQL, but Port stayed 3306. Save persisted a PostgreSQL card with client=postgresql and port=3306; the fresh PostgreSQL control displayed 5432.

- Affected Workflow and User Impact:

  A connection created by switching database type through URI will be sent to the former MySQL port and can fail to reach an ordinary PostgreSQL server.

- Reproducibility:
  Consistently reproducible

### BUG-030: The connection URI field rejects the documented postgresql:// scheme

- Environment and Preconditions:

  Sqlectron 1.39.0 at fixed commit 5893714299c1e91aae0185f965223d80377558e9 on Ubuntu 22.04/Xorg. A blank offline connection form is used with a synthetic password marker and explicit port 5432; no database connection is attempted.

- Steps to Reproduce:

  1. Add a blank connection, name it URI Alias Rejected, reveal the password and enter postgresql://uri_user:marker12345@127.0.0.1:5432/uri_db in the URI field.
  2. Click Save and inspect Database Type and whether the card is created.
  3. In a matching blank form, change only the URI scheme to postgres:// and name it URI Scheme Probe; click Save and inspect the saved card.

- Expected Behavior:

  Both documented PostgreSQL URI schemes should select the supported PostgreSQL database type and allow the otherwise valid connection card to save.

- Basis for Expected Behavior:

  PostgreSQL 16's Connection URIs documentation explicitly permits both postgresql:// and postgres://. Sqlectron's labeled URI field parses the same host, user, password, database and port from each; the postgres:// control selects PostgreSQL and saves. The claim is limited to the scheme alias, not other libpq parameters.

- Actual Behavior:

  The postgresql:// target populated host, user, password, database and port 5432, but Database Type remained empty and Save flagged it as required; no target card was saved. The otherwise identical postgres:// control selected PostgreSQL and saved a client=postgresql, port=5432 card.

- Affected Workflow and User Impact:

  A user pasting a standard PostgreSQL connection URI cannot save the connection without rewriting its valid scheme or selecting the type separately.

- Reproducibility:
  Consistently reproducible

### BUG-031: Ctrl+I does not beautify a MariaDB query although the Edit menu does

- Environment and Preconditions:

  Sqlectron 1.39.0 at fixed commit 5893714299c1e91aae0185f965223d80377558e9 on Ubuntu 22.04/Xorg, connected through its MariaDB type to a local MariaDB 10.6.22 qa_sys028 database. The query editor has focus and contains the one-line read-only SQL select name,quantity from items where quantity>0;.

- Steps to Reproduce:

  1. In a fresh MariaDB query tab, enter the one-line SQL and inspect Edit > Beautify Query, which advertises Ctrl+I.
  2. Click Beautify Query and observe that the same SQL becomes seven lines.
  3. In a second fresh tab, enter the identical one-line SQL and press Ctrl+I while the editor has focus. Inspect the text after two seconds.
  4. Click Edit > Beautify Query in that second tab as a same-GUI control; then repeat Ctrl+I on the original SQL in a third fresh tab.

- Expected Behavior:

  The advertised Ctrl+I shortcut should invoke the same Beautify Query action as the Edit menu and format the SQL.

- Basis for Expected Behavior:

  The fixed-build Edit menu displays Beautify Query with accelerator Ctrl+I. The menu action formats the identical SQL in the same MariaDB connection, confirming the formatter and editor can complete this operation.

- Actual Behavior:

  Ctrl+I left the SQL on one line and selected its trailing character in two fresh tabs. The menu action formatted the same text into seven lines in both the first tab and the second-tab control. No formatting error was shown.

- Affected Workflow and User Impact:

  A MariaDB user invoking the displayed Beautify shortcut cannot format the current query through that shortcut, although the menu route works.

- Reproducibility:
  Consistently reproducible

### BUG-032: An empty SELECT result hides all copy and save export controls

- Environment and Preconditions:
  Sqlectron 1.39.0 at fixed commit 5893714299c1e91aae0185f965223d80377558e9 on Ubuntu 22.04/Xorg, connected to the local PostgreSQL database. Both queries are read-only and differ only in the WHERE Boolean.

- Steps to Reproduce:
  1. Execute SELECT 1 AS exported_header WHERE FALSE; and inspect the result header and Copy/Save controls. Replace FALSE with TRUE, execute again and inspect the same controls.

- Expected Behavior:
  An empty SELECT result with a known exported_header field should remain exportable, at least with its column header or an explicit empty-result export, so the user can preserve the result schema.

- Basis for Expected Behavior:
  The same query with only WHERE FALSE changed to WHERE TRUE exposes all four copy/save controls under the same header. Exporting the schema of a legitimate empty SELECT is an ordinary result-handoff expectation; no upstream acknowledgement is required.

- Actual Behavior:
  The zero-row result grid displayed exported_header but offered no Copy CSV/JSON or Save CSV/JSON controls. The same query with WHERE TRUE returned one row and displayed all four controls.

- Affected Workflow and User Impact:
  Users cannot export or copy an empty query result even though its column structure is known; a zero-row audit or data handoff loses the header and must be recreated by another tool.

- Reproducibility:
  Consistently reproducible
