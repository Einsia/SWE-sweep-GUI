# Bug QA Report

## Basic Information

- Software Under Test: Antares SQL
- Software Version: 0.7.34, fixed build from fcd7e404ba2611c2b4336d49e1635c5f0a826e8c
- Shared Test Environment: Ubuntu 22.04.3 LTS; Linux 5.15.0-100-generic x86_64; GNOME on Xorg; Asia/Hong_Kong system timezone (verification commands used TZ=UTC). SQLite 3.45.3, local MySQL 8.0.46, and local PostgreSQL 14.24 were used as specified per finding.

## Bug List

### BUG-001: Table-grid update fails when the row's old text contains an apostrophe

- Environment and Preconditions:
  Antares was connected to a local MySQL 8.0.46 database named qa_sys029. The one-column LONGTEXT table qa_apostrophe contained the configuration value {"title":"l'apostrophe"}. A same-schema qa_control table contained {"title":"ordinary"} for the normal control.

- Steps to Reproduce:
  1. Open qa_apostrophe in the Antares desktop table grid and double-click its configuration cell.
  2. Select TEXT, replace the cell value with {}, and click Update.
  3. Read both tables from MySQL with SELECT and HEX after the GUI actions; perform the same edit from {"title":"ordinary"} to {} in qa_control.

- Expected Behavior:
  The selected row should save as {}, as the same table-grid edit does when the old value has no apostrophe.

- Basis for Expected Behavior:
  Antares exposes Update for an editable table cell; the matched same-schema control demonstrates that this edit can save. The target's old apostrophe-bearing value is the only relevant input difference.

- Actual Behavior:
  After Update on qa_apostrophe, Antares showed a red MySQL SQL-syntax-error toast and kept the editor open with {}. Database readback retained the original value (hex 7B227469746C65223A226C2761706F7374726F706865227D). The matched qa_control GUI edit saved {}; SELECT returned {} (hex 7B7D).

- Affected Workflow and User Impact:
  A user cannot save this configuration-row edit through the table grid while its prior text contains an apostrophe; the row remains unchanged.

- Reproducibility:
  Consistently reproducible

### BUG-002: A semicolon inside a SQL block comment makes a valid SQLite query fail

- Environment and Preconditions:
  Antares 0.7.34 on the pinned Linux build was connected to the Garden Sample SQLite 3.45.3 database. The query editor was open. The only difference between control and target was a semicolon inside the leading block comment.

- Steps to Reproduce:
  1. In the actual Antares query editor, enter /* SCRATCHPAD */ SELECT 42 AS control_value; and click Run.
  2. Replace that text with /* SCRATCHPAD; */ SELECT 42 AS control_value; and click Run.

- Expected Behavior:
  Both statements return one row with control_value = 42 because the semicolon is inside a block comment.

- Basis for Expected Behavior:
  SQLite block comments extend through */; their interior text is ignored. The fixed build claims SQLite query execution, and the matched no-semicolon comment returned 42.

- Actual Behavior:
  The control returned 42. The target did not show a result and displayed “RangeError: The supplied SQL string contains no statements”. The exact target query succeeds in independent SQLite execution.

- Affected Workflow and User Impact:
  A valid query containing a semicolon inside a block comment cannot be run in this query-editor workflow.

- Reproducibility:
  Consistently reproducible

### BUG-003: A query result loses its first column when two columns have the same name

- Environment and Preconditions:
  Antares 0.7.34 on the pinned Linux build was connected to the Garden Sample SQLite 3.45.3 database. Both queries produce a single row with values 1 and 2; only the output aliases differ.

- Steps to Reproduce:
  1. Run SELECT 1 AS left_value, 2 AS right_value; in the Antares query editor and observe both columns.
  2. Run SELECT 1 AS duplicate_value, 2 AS duplicate_value; in the same editor and inspect the result grid.

- Expected Behavior:
  The second result retains two columns, each named duplicate_value, with values 1 and 2 in order.

- Basis for Expected Behavior:
  SQLite returns two columns for that SELECT, including both duplicate names, as confirmed by a direct SQLite description and row readback. The Antares grid presents query-result columns and the distinct-name control displays both.

- Actual Behavior:
  The distinct-name control showed columns left_value=1 and right_value=2. The duplicate-name target showed only one duplicate_value column, containing 2; the first value 1 was absent.

- Affected Workflow and User Impact:
  Users inspecting query results with duplicate output names cannot see the first value, potentially hiding one of the selected fields.

- Reproducibility:
  Consistently reproducible

### BUG-004: Opening an existing SQLite trigger shows an empty definition form

- Environment and Preconditions:
  Antares 0.7.34 on the pinned Linux build was connected to the Garden Sample SQLite 3.45.3 database. Table qa_trigger_test and trigger qa_trigger_update were created through the actual query editor. sqlite_master held the full CREATE TRIGGER definition.

- Steps to Reproduce:
  1. Run CREATE TABLE IF NOT EXISTS qa_trigger_test (id INTEGER PRIMARY KEY, value TEXT); in the query editor.
  2. Run CREATE TRIGGER qa_trigger_update AFTER UPDATE ON qa_trigger_test FOR EACH ROW BEGIN UPDATE qa_trigger_test SET value='x' WHERE id=OLD.id; END;
  3. Run SELECT sql FROM sqlite_master WHERE name = 'qa_trigger_update'; to confirm the stored definition.
  4. Refresh the schema tree, expand Triggers, and open qa_trigger_update.

- Expected Behavior:
  The trigger editor displays its name, table, event and stored SQL statement so a user can inspect the existing trigger.

- Basis for Expected Behavior:
  The UI labels “Name”, “Table”, “Event”, and “Trigger statement” describe properties of the selected trigger. sqlite_master returned the full stored definition; the query editor had successfully created it.

- Actual Behavior:
  The trigger appeared in the Triggers tree, but its detail form had empty Name, Table, Event and Trigger statement fields. Direct SQL readback still returned the full CREATE TRIGGER text.

- Affected Workflow and User Impact:
  A user cannot inspect the existing trigger definition in the trigger editor even though it exists in the connected database.

- Reproducibility:
  Consistently reproducible

### BUG-005: Insert rows fails for a SQLite table and column whose names contain hyphens

- Environment and Preconditions:
  The pinned Antares 0.7.34 desktop was connected to the Garden Sample SQLite 3.45.3 database. Its actual query editor created table "qa-hyphen" with TEXT column "hyphen-col". A quoted SQL INSERT into that table succeeded and a SELECT read back control.

- Steps to Reproduce:
  1. In the Antares query editor, run CREATE TABLE IF NOT EXISTS "qa-hyphen" ("hyphen-col" TEXT);.
  2. Run INSERT INTO "qa-hyphen" ("hyphen-col") VALUES ('control'); and SELECT "hyphen-col" FROM "qa-hyphen"; to establish a working quoted-SQL control.
  3. Open table qa-hyphen, click Insert rows, enter target-value for hyphen-col, and click Insert.

- Expected Behavior:
  The GUI inserts the new row, quoting the table and column identifiers in the generated SQLite statement.

- Basis for Expected Behavior:
  SQLite accepts hyphens in double-quoted identifiers. The same installed application successfully inserted and read from the table using those quoted identifiers; Insert rows promises to add a row to the selected table.

- Actual Behavior:
  The actual Insert rows action left its form open and displayed SqliteError: near "-": syntax error. The quoted SQL control had inserted its row successfully.

- Affected Workflow and User Impact:
  Users cannot add rows through the Insert rows form to SQLite tables or columns with hyphens, despite those identifiers being valid and usable through the query editor.

- Reproducibility:
  Consistently reproducible

### BUG-006: A SQLite DATETIME value stored as a Julian day is displayed as a 1970 timestamp

- Environment and Preconditions:
  The pinned Antares 0.7.34 desktop was connected to Garden Sample on SQLite 3.45.3. Its query editor created qa_date_667(stamp DATETIME) and inserted numeric value 2459067.57491964. The row has SQLite storage type real.

- Steps to Reproduce:
  1. Run CREATE TABLE IF NOT EXISTS qa_date_667 (stamp DATETIME); in the Antares query editor.
  2. Run INSERT INTO qa_date_667 (stamp) VALUES (2459067.57491964);.
  3. Run SELECT stamp, typeof(stamp) AS storage_type FROM qa_date_667; and inspect the rendered stamp.
  4. Run SELECT 2459067.57491964 AS raw_value, datetime(2459067.57491964) AS julian_date; as a matched value and date interpretation control.

- Expected Behavior:
  The stored value remains visible as 2459067.57491964, or if formatted as a date, it represents 2020-08-06 01:47:53 in SQLite Julian-day interpretation.

- Basis for Expected Behavior:
  SQLite reports storage type real and its datetime(2459067.57491964) returns 2020-08-06 01:47:53. A data grid must preserve or correctly decode stored values; the same app displays the raw literal and SQLite conversion in the control query.

- Actual Behavior:
  The table column readback displayed stamp as 1970-01-01 00:40:59.06700000 while storage_type remained real. In the control query, the same numeric literal displayed as 2459067.57491964 and SQLite datetime() returned 2020-08-06 01:47:53.

- Affected Workflow and User Impact:
  Users inspecting a SQLite DATETIME column with Julian-day numeric values see a false 1970 date and can misread the record time.

- Reproducibility:
  Consistently reproducible

### BUG-007: CSV export leaves an embedded double quote unescaped inside a quoted field

- Environment and Preconditions:
  Pinned Antares 0.7.34 desktop on Ubuntu 22.04.3 was connected to Garden Sample SQLite 3.45.3. In its query editor, qa_csv_770(id INTEGER PRIMARY KEY, phrase TEXT, note TEXT) contained (plain, control), (One,Not two, with "quote"), and (line + newline + break, newline). The table grid displayed the three rows. CSV settings used comma field delimiter, Double quote string delimiter, newline terminator and Include header.

- Steps to Reproduce:
  1. Run CREATE TABLE IF NOT EXISTS qa_csv_770 (id INTEGER PRIMARY KEY, phrase TEXT, note TEXT); in the Antares query editor.
  2. Run INSERT INTO qa_csv_770 (phrase, note) VALUES ('plain', 'control'), ('One,Not two', 'with "quote"'), ('line' || char(10) || 'break', 'newline');.
  3. Run SELECT id, phrase, note FROM qa_csv_770 ORDER BY id; and confirm the three source rows, then refresh and open table qa_csv_770.
  4. Choose Export > CSV, set field delimiter to comma, leave Double quote and Include header selected, and click Confirm. Inspect the generated CSV bytes with a strict CSV reader.

- Expected Behavior:
  The note value with "quote" is escaped as "with ""quote""" inside the CSV field, so the exported rows can be parsed and match the table data.

- Basis for Expected Behavior:
  The CSV dialog explicitly selects Double quote as the string delimiter. In CSV quoting, a delimiter character within a quoted value must be doubled; a strict CSV reader must recover the same field values. The app query readback and plain control row establish source data.

- Actual Behavior:
  The real exported file contains row 2 as `2,"One,Not two","with "quote""`. Python csv.reader(strict=True) raises `Error: ',' expected after '"'` on that file. The plain row and comma-containing phrase are exported, so the failure is specific to an embedded quote in a value.

- Affected Workflow and User Impact:
  CSV consumers that enforce quoting reject the export; permissive consumers may misread quoted text, preventing reliable transfer of database values.

- Reproducibility:
  Consistently reproducible

### BUG-008: A length on a SQLite INTEGER primary key prevents automatic ID generation

- Environment and Preconditions:
  Pinned Antares 0.7.34 desktop on Ubuntu 22.04.3 was connected to Garden Sample SQLite 3.45.3. Its table editor created qa_len_732 with id marked Primary Key, type INTEGER, length 10, plus a TEXT name column. A control table qa_len_732_control used the valid SQLite declaration id INTEGER PRIMARY KEY. Both tables were inserted through the Antares Insert rows dialog with the id input left empty.

- Steps to Reproduce:
  1. In the Antares table editor, add qa_len_732 with id type INTEGER, mark it Primary Key, set Length to 10, add name type TEXT, and save.
  2. Open qa_len_732, choose Insert rows, leave id empty, enter length10-target as name, and click Insert.
  3. Create qa_len_732_control with id INTEGER PRIMARY KEY and name TEXT, then use the same Insert rows action with id empty and name length0-control.
  4. Compare the table grids and read both CREATE TABLE definitions plus SELECT rowid, id, name from each table.

- Expected Behavior:
  The table editor should preserve the primary-key auto-generated ID behavior when it accepts a length, or reject a length that SQLite cannot use for that behavior. An inserted row must not appear with a NULL primary-key ID.

- Basis for Expected Behavior:
  SQLite gives automatic rowid assignment to an exact INTEGER PRIMARY KEY column. The same Antares Insert rows action on that control table generated id=1. The UI presents the target id as a primary key and accepts Length 10 without warning.

- Actual Behavior:
  The Antares-created target schema is id INTEGER(10) ... NULL, PRIMARY KEY (id). Its Insert rows action inserted length10-target with rowid=1 but id=NULL; the grid displayed NULL under the key-marked id. The exact INTEGER PRIMARY KEY control inserted length0-control with id=1.

- Affected Workflow and User Impact:
  Rows added through the GUI can lack the expected primary-key value, breaking code or joins that use the displayed id and allowing a misleading key column.

- Reproducibility:
  Consistently reproducible

### BUG-009: Updating MySQL LONGTEXT drops a space after a semicolon

- Environment and Preconditions:
  Pinned Antares 0.7.34 desktop on Ubuntu 22.04.3 was connected to local MySQL 8.0.46, database qa_sys029. Table qa_text_edit(id INT PRIMARY KEY, note LONGTEXT NULL) had row 2 note=ordinary. Other rows served as same-table controls. The old issue reported a syntax error for { 1; }; this fixed build instead produced a stored-value mismatch.

- Steps to Reproduce:
  1. Open qa_text_edit in the Antares table grid and double-click the note cell in row id=2.
  2. In the actual edit modal, replace ordinary with the exact six-character text { 1; } and click Update.
  3. Refresh the table grid; independently read SELECT HEX(note), note FROM qa_text_edit WHERE id=2 from MySQL.
  4. Compare with an ordinary LONGTEXT edit on row id=1 through the same modal.

- Expected Behavior:
  The updated LONGTEXT value retains the exact input, including the space between the semicolon and closing brace.

- Basis for Expected Behavior:
  A text cell update should preserve user-entered characters. The editor contained { 1; } before Update; the same GUI saved ordinary text in the control row. MySQL can store the exact string without this transformation.

- Actual Behavior:
  The modal closed, but MySQL returned HEX(note)=7B20313B7D, which decodes to { 1;}, lacking the post-semicolon space. After refresh, the Antares grid also displayed { 1;}. The initial unrefreshed grid still showed the input, making the mismatch easy to miss.

- Affected Workflow and User Impact:
  Saving structured text through the table editor silently changes its bytes, so a user may believe the original text was stored when it was not.

- Reproducibility:
  Consistently reproducible

### BUG-010: Copy as SQL INSERT emits an invalid hex literal for a CAST value

- Environment and Preconditions:
  Pinned Antares 0.7.34 desktop on Ubuntu 22.04.3 connected to local MySQL 8.0.46 database qa_sys029. Table qa_composite_916 had JSON images value [] plus product_id and category_id text keys. The CAST(images AS CHAR) result displayed [] in a later column.

- Steps to Reproduce:
  1. Run SELECT product_id, category_id, status FROM qa_composite_916; in the Antares editor. Copy its result row as SQL INSERT and retain the control clipboard.
  2. Run SELECT product_id, category_id, CAST(images AS CHAR) AS images FROM qa_composite_916; and copy the result row through the same menu.
  3. Inspect the copied images literal and compare MySQL evaluation of SELECT X'[]' with SELECT X'5B5D'. Execute the exact copied INSERT against the fixture.

- Expected Behavior:
  The copied SQL INSERT contains a valid value literal for the visible [] value.

- Basis for Expected Behavior:
  The menu promises SQL INSERT for the visible row. MySQL hex literals require hex digits; [] has UTF-8 bytes 5B5D. The ordinary-text copy is a valid SQL value control.

- Actual Behavior:
  The CAST copy contained X'[]' for images. MySQL rejected the exact copied INSERT with syntax error 1064 before any fixture mutation; SELECT X'[]' failed while X'5B5D' returned [].

- Affected Workflow and User Impact:
  Copying a CAST result that retains table metadata can yield an unexecutable INSERT, requiring the user to repair the value literal.

- Reproducibility:
  Consistently reproducible

### BUG-011: Editing a PostgreSQL JSONB cell escapes quotes into invalid JSON

- Environment and Preconditions:
  Pinned Antares 0.7.34 desktop on Ubuntu 22.04.3 was connected to local PostgreSQL 14.24, database qa_sys029. Table public.qa_jsonb_850(id INTEGER PRIMARY KEY, goals JSONB NOT NULL) contained (1, []), visible in the table grid.

- Steps to Reproduce:
  1. Open public.qa_jsonb_850 in the Antares table grid and double-click row 1 goals.
  2. Replace [] with the exact JSON text [{"foo":"bar"}] and click another cell to commit the inline edit.
  3. Inspect the grid and Antares Console UPDATE statement, then read SELECT id, goals::text FROM public.qa_jsonb_850; from PostgreSQL.
  4. Compare PostgreSQL parsing of the exact Console UPDATE with SELECT '[{"foo":"bar"}]'::jsonb as a valid control.

- Expected Behavior:
  The JSONB cell stores the entered array with its object string property, without backslashes inserted before the JSON double quotes.

- Basis for Expected Behavior:
  The edit control accepts JSONB text. PostgreSQL accepts the exact JSON value as jsonb in the matched control; JSON double quotes are required syntax and must not be changed by the client.

- Actual Behavior:
  Antares Console recorded an UPDATE whose JSON value was `[{\"foo\":\"bar\"}]`. PostgreSQL rejected that exact SQL with “invalid input syntax for type json” and “Token \" is invalid”. The grid and direct readback still showed [] in row 1. The unescaped JSON control parsed successfully.

- Affected Workflow and User Impact:
  A user cannot save JSON objects containing quoted keys or string values through this table-grid edit path; the apparent edit leaves the old database value in place.

- Reproducibility:
  Consistently reproducible

### BUG-012: SQL INSERT export omits table rows beyond the first displayed page

- Environment and Preconditions:
  Pinned Antares 0.7.34 desktop on Ubuntu 22.04.3 connected to local MySQL 8.0.46, database qa_sys029. Table qa_export_638(id INT PRIMARY KEY, label VARCHAR(30)) contained 1001 rows with IDs 1 through 1001; a direct server count confirmed the range.

- Steps to Reproduce:
  1. Open qa_export_638 from the MySQL schema tree; note Results: 1,000 and Total: ≈ 1001.
  2. Click Export, choose SQL INSERT, leave the default export options, and confirm.
  3. Inspect the downloaded SQL text and compare its INSERT values with SELECT COUNT(*), MIN(id), MAX(id) FROM qa_export_638 on the server.

- Expected Behavior:
  The full-table export contains all 1001 table rows, including ID 1001.

- Basis for Expected Behavior:
  Export is offered for the table rather than an explicitly selected page. The server confirms 1001 rows, and the UI itself acknowledges a total near 1001.

- Actual Behavior:
  The resulting 16,836-byte SQL file contains exactly 1000 value tuples, IDs 1 through 1000. The tuple for ID 1001 is absent even though direct MySQL readback reports 1001 rows and maximum ID 1001.

- Affected Workflow and User Impact:
  A user can create a superficially valid SQL backup that silently loses every row outside the displayed first page.

- Reproducibility:
  Consistently reproducible

### BUG-013: PostgreSQL query editor corrupts valid dollar syntax in functions and quoted strings

- Environment and Preconditions:
  Pinned Antares 0.7.34 desktop on Ubuntu 22.04.3 connected to local PostgreSQL 14.24, database qa_sys029, public schema. PostgreSQL plpgsql is available. A same-body control function was compiled by direct psql. A separate public.qa_hash_1028 fixture had rows (1,old-target) and (2,old-control); a direct-control table had the same starting target value.

- Steps to Reproduce:
  1. Open a PostgreSQL query tab in Antares.
  2. Enter exactly: CREATE OR REPLACE FUNCTION public.qa_dollar_target() RETURNS int AS $$ BEGIN RETURN 42; END; $$ LANGUAGE plpgsql;
  3. Click Run and inspect the error; query to_regprocedure('public.qa_dollar_target()') to check whether the function exists.
  4. Execute the identical CREATE FUNCTION text directly with psql and call SELECT public.qa_dollar_target(); as a validity control.
  5. In a PostgreSQL query tab, run UPDATE public.qa_hash_1028 SET token='ordinary-hash' WHERE id=2; as an ordinary-string control.
  6. Run UPDATE public.qa_hash_1028 SET token='$2b$12$p74VOtx8skceVEFSvRdo7eGcQU5L/c9yHb3jRJ05XesMEw53/wdiC' WHERE id=1; in the same editor.
  7. Read back both rows with psql and compare with a direct psql UPDATE of the same hash string on qa_hash_1028_direct.

- Expected Behavior:
  The function definition is created and returns 42; the separate valid quoted-string UPDATE stores the exact $2b$12$... token, as direct PostgreSQL execution does.

- Basis for Expected Behavior:
  The identical SQL is accepted by PostgreSQL 14.24 and the created function returns 42; dollar-quoted bodies are supported PostgreSQL syntax. The exact quoted-string SQL is accepted by the same PostgreSQL server, and its ordinary-string GUI control updates row 2.

- Actual Behavior:
  Antares displayed “syntax error at or near C$$E$$T$$” and the function remained absent. Direct psql execution of the exact editor text then succeeded, and the function returned 42. In the separate quoted-string variant, Antares transformed the valid UPDATE into a syntax error near `U$2b$T$2b$u...`; direct readback kept row 1 at old-target, while the GUI ordinary-string control stored ordinary-hash in row 2. The direct psql hash UPDATE stored the full token. A valid SELECT with the same literal also failed through Antares while direct psql returned it. The later PR #1028 identifies dollar-tag detection inside quoted strings in querySplitter; its post-pin fix is used only for mechanism context, while these observations establish fixed-pin behavior.

- Affected Workflow and User Impact:
  Users cannot run some valid PostgreSQL dollar-quoted function definitions or SQL with $ characters inside ordinary string values, including password hashes; affected updates remain unapplied.

- Reproducibility:
  Consistently reproducible

### BUG-014: PostgreSQL table SQL export uses invalid backslash escaping for an apostrophe

- Environment and Preconditions:
  Pinned Antares 0.7.34 desktop on Ubuntu 22.04.3 connected to local PostgreSQL 14.24, database qa_sys029. Table public.qa_quote_1008(id INTEGER PRIMARY KEY, configuration TEXT) contains (1, Bug à l'apostrophe), confirmed by direct server readback.

- Steps to Reproduce:
  1. Open public.qa_quote_1008 in the Antares table grid.
  2. Choose Export > SQL INSERT and save the generated SQL file.
  3. Inspect the configuration string literal in that file and run the file verbatim with psql against the same test database.
  4. Compare SELECT 'Bug à l''apostrophe'::text as the correctly escaped PostgreSQL control.

- Expected Behavior:
  The exported SQL is valid PostgreSQL and preserves the apostrophe in the configuration value.

- Basis for Expected Behavior:
  The source table contains the value, and PostgreSQL accepts the same value when the embedded apostrophe is doubled. An SQL export must parse on its target backend.

- Actual Behavior:
  The real export wrote a string literal with backslash-apostrophe (`l\'apostrophe`). PostgreSQL rejected the exported file with a syntax error at “apostrophe”; the doubled-apostrophe control parsed and the source row remained intact.

- Affected Workflow and User Impact:
  A PostgreSQL SQL export containing apostrophes cannot be restored or executed verbatim, compromising backup and migration workflows.

- Reproducibility:
  Consistently reproducible

### BUG-015: MySQL stored procedure call displays only the first of several result sets

- Environment and Preconditions:
  Pinned Antares 0.7.34 desktop on Ubuntu 22.04.3 connected to local MySQL 8.0.46, database qa_sys029. Procedure qa_multi_1040() contains three SELECT statements returning 11, 22 and 33 in distinct result sets. The MySQL CLI CALL confirmed all three.

- Steps to Reproduce:
  1. Create qa_multi_1040() with SELECT 11 AS first_result; SELECT 22 AS second_result; SELECT 33 AS third_result; inside BEGIN/END.
  2. Run CALL qa_multi_1040(); in the Antares MySQL query editor and inspect all available result tabs.
  3. Compare the same CALL in the MySQL CLI and, as a UI control, run the three SELECT statements separately in the Antares editor.

- Expected Behavior:
  The CALL exposes all three result sets, including second_result=22 and third_result=33.

- Basis for Expected Behavior:
  MySQL CLI returns all three result sets from the same procedure. Antares can show three result tabs when the corresponding SELECT statements are run separately.

- Actual Behavior:
  Antares showed one result tab containing only first_result=11. The second and third procedure results were absent; the separate-SELECT UI control showed three result tabs.

- Affected Workflow and User Impact:
  Users miss later data returned by MySQL procedures and may mistake a partial response for the complete result.

- Reproducibility:
  Consistently reproducible

### BUG-016: SQLite large integer is displayed with changed trailing digits

- Environment and Preconditions:
  Pinned Antares 0.7.34 desktop on Ubuntu 22.04.3 with SQLite 3.45.3. In sample.sqlite, qa_big_997(v INTEGER NOT NULL) contains 76561198859657398 and smaller control 7656119885965739.

- Steps to Reproduce:
  1. Insert the two exact integer values into qa_big_997 using SQLite.
  2. Run SELECT v FROM qa_big_997 ORDER BY v; in the Antares query editor and open the table grid.
  3. Compare both displayed values against a direct sqlite3 readback.

- Expected Behavior:
  The large value is displayed exactly as stored: 76561198859657398.

- Basis for Expected Behavior:
  SQLite stores and directly returns the full 64-bit integer; Antares displays the smaller integer accurately.

- Actual Behavior:
  Antares showed 76561198859657390 for the large value in query and grid views, while the smaller control was exact.

- Affected Workflow and User Impact:
  Users can copy or reason from an incorrect identifier or monetary quantity.

- Reproducibility:
  Consistently reproducible

### BUG-017: Deleting a MySQL row with BINARY(16) primary key fails

- Environment and Preconditions:
  Pinned Antares 0.7.34 desktop on Ubuntu 22.04.3 connected to MySQL 8.0.46 database qa_sys029. qa_binary_1017 has BINARY(16) primary key id and target/control rows; qa_delete_int_1017 is the INT-primary-key control.

- Steps to Reproduce:
  1. Create qa_binary_1017 with id BINARY(16) PRIMARY KEY and insert target id 00112233445566778899AABBCCDDEEFF plus a control row.
  2. In its Antares table grid, right-click the target row, choose Delete row and confirm.
  3. Repeat the same UI operation on the target row in qa_delete_int_1017; query both tables directly from MySQL.

- Expected Behavior:
  The target BINARY(16) row is deleted as the INT-primary-key control row is.

- Basis for Expected Behavior:
  Both tables have valid primary keys; the matching INT control was deleted through the same GUI action.

- Actual Behavior:
  Antares showed a MySQL SQL syntax error involving [object Object]) LIMIT 1, and direct server readback retained the binary target. The INT control target was absent after deletion.

- Affected Workflow and User Impact:
  Users cannot remove rows identified by binary primary keys from the grid.

- Reproducibility:
  Consistently reproducible

### BUG-018: Connection search filter remains active after reconnect although the input is empty

- Environment and Preconditions:
  Pinned Antares 0.7.34 desktop on Ubuntu 22.04.3 connected to local MySQL 8.0.46 qa_sys029 with 20 tables including qa_keyword_854 and qa_bit_613.

- Steps to Reproduce:
  1. Enter qa_keyword in the connection tree Search for elements field and confirm only qa_keyword_854 remains.
  2. Disconnect Local MySQL QA using the connection control, then reconnect the same saved connection.
  3. Observe the empty search field and tree; enter qa_bit and clear it to reset the filter.

- Expected Behavior:
  After reconnect the empty search field corresponds to an unfiltered list of tables.

- Basis for Expected Behavior:
  The empty search field communicates no active filter; entering then clearing a new term restores the full table list in the same connection.

- Actual Behavior:
  After reconnect the input was empty but only qa_keyword_854 remained visible. A new search followed by clearing exposed all 20 tables.

- Affected Workflow and User Impact:
  Users may believe tables vanished after reconnect and may waste time diagnosing the database.

- Reproducibility:
  Consistently reproducible

### BUG-019: Saving a SQLite table setting fails when the table has a trigger

- Environment and Preconditions:
  Pinned Antares 0.7.34 desktop on Ubuntu 22.04.3 with SQLite 3.45.3 sample.sqlite. qa_trigger_523 has columns id, value, other DEFAULT 'a' and a working AFTER INSERT trigger; qa_trigger_523_control has matching columns and no trigger.

- Steps to Reproduce:
  1. Open Settings for qa_trigger_523 and change other column default from 'a' to 'b'. Click Save.
  2. Observe the error, then directly read sqlite_master and PRAGMA table_info for the table and trigger.
  3. Make the same default change in qa_trigger_523_control, click Save and directly read its default.

- Expected Behavior:
  The default change saves and the existing trigger remains attached and usable.

- Basis for Expected Behavior:
  SQLite permits changing this table definition; the same Antares Settings workflow saved the change on the matching no-trigger control.

- Actual Behavior:
  Antares showed TypeError: Cannot read properties of null (reading '0'). The target default remained 'a' and its trigger remained present. The control default changed to 'b'.

- Affected Workflow and User Impact:
  Users cannot save table-setting changes on a table with an existing trigger.

- Reproducibility:
  Consistently reproducible

### BUG-020: MySQL routine editor cannot set DECIMAL scale, losing fractional input

- Environment and Preconditions:
  Pinned Antares 0.7.34 desktop on Ubuntu 22.04.3 connected to local MySQL 8.0.46 qa_sys029. The GUI created qa_decimal_955 with one IN DECIMAL parameter; a direct MySQL procedure qa_decimal_955_control used DECIMAL(12,2) with the same SELECT body.

- Steps to Reproduce:
  1. Right-click Stored routines and choose Create new stored routine, then open Parameters and add an IN parameter of type DECIMAL.
  2. Enter 12,2 in the only Length input and observe that the field becomes 122. Replace it with 12, confirm, name the procedure qa_decimal_955, set body to BEGIN SELECT param1 AS amount; END, and save.
  3. Run SHOW CREATE PROCEDURE qa_decimal_955 and CALL qa_decimal_955(1.23) directly against the same MySQL server.
  4. Create a direct MySQL control procedure with IN param1 DECIMAL(12,2), the same SELECT body, and call it with 1.23.

- Expected Behavior:
  The routine editor permits precision and scale DECIMAL(12,2), and a call with 1.23 returns 1.23.

- Basis for Expected Behavior:
  MySQL accepts DECIMAL(12,2); the direct control procedure on the same server returns 1.23.

- Actual Behavior:
  The Length input discarded the comma from 12,2, leaving 122. With the only usable entry 12, the saved GUI procedure had DECIMAL(12), and CALL(1.23) returned 1. The direct DECIMAL(12,2) control returned 1.23.

- Affected Workflow and User Impact:
  Users creating routines in the GUI cannot preserve fractional decimal parameter values, risking incorrect calculations.

- Reproducibility:
  Consistently reproducible

### BUG-021: PostgreSQL timestamp Insert rows form generates invalid values

- Environment and Preconditions:
  Pinned Antares 0.7.34 desktop on Ubuntu 22.04.3 connected to PostgreSQL 14.24. public.qa_timestamp_924 has id INTEGER PRIMARY KEY and event_at TIMESTAMP WITHOUT TIME ZONE; id=1 exists with a NULL timestamp.

- Steps to Reproduce:
  1. Open qa_timestamp_924, click Insert rows, set id=2, choose Date > Now for event_at, and click Insert.
  2. Inspect the error and Antares Console statement, then query the table directly from PostgreSQL.
  3. As a second variant, enter id=4 and manual timestamp 2026-11-19 09:42:00 through the same Insert rows form; inspect the Console statement and readback.
  4. Run INSERT INTO public.qa_timestamp_924(id,event_at) VALUES (5,'2026-11-19 09:42:00'); in the Antares query editor and read back id=5.

- Expected Behavior:
  The Insert rows form creates a valid timestamp for Now and preserves a valid manually entered timestamp.

- Basis for Expected Behavior:
  PostgreSQL rejects the two exact form-generated literals, accepts the valid literal, and the same Antares query editor successfully inserts id=5 with it.

- Actual Behavior:
  Now generated '2026-1', causing an invalid timestamp error and no id=2 row. Manual entry generated '2026-11-19 09:42:00.', also rejected with no id=4 row. The query-editor control inserted id=5 with the exact valid timestamp.

- Affected Workflow and User Impact:
  Users cannot reliably insert PostgreSQL timestamp values through the row form and may lose intended new rows.

- Reproducibility:
  Consistently reproducible

### BUG-022: Sorting the second MySQL query result tab leaves rows unsorted

- Environment and Preconditions:
  Pinned Antares 0.7.34 desktop on Ubuntu 22.04.3 connected to MySQL 8.0.46 qa_sys029. The query editor has two SELECT statements, each with three rows in its own result tab.

- Steps to Reproduce:
  1. Run SELECT 3 AS a UNION ALL SELECT 1 UNION ALL SELECT 2; SELECT 30 AS b UNION ALL SELECT 10 UNION ALL SELECT 20; in the real MySQL query editor.
  2. Open the second (3) result tab and note b values 30, 10, 20.
  3. Click the b column header and compare its sort arrow and row order.
  4. Run the equivalent SELECT 30 AS b UNION ALL SELECT 10 UNION ALL SELECT 20 ORDER BY b ASC directly in MySQL.

- Expected Behavior:
  The second result tab reorders its b values when its visible sort control is clicked.

- Basis for Expected Behavior:
  The second tab exposes an interactive sort control, and direct MySQL ORDER BY b ASC returns 10,20,30 for the same values. Server-backed table-grid sorting was separately observed to work on this pinned build.

- Actual Behavior:
  The b header acquired a sort arrow, but the second result tab remained 30,10,20. Direct MySQL returned 10,20,30. The issue specifically concerns sorting a second query-result tab; the tested variant used distinct column aliases a and b.

- Affected Workflow and User Impact:
  Users cannot sort the displayed rows in the second result tab, so they must alter and rerun the SQL to inspect sorted results.

- Reproducibility:
  Consistently reproducible

### BUG-023: Editing a MySQL result cell through a table alias leaves the displayed value stale

- Environment and Preconditions:
  Pinned Antares 0.7.34 desktop on Ubuntu 22.04.3 connected to MySQL 8.0.46 qa_sys029. qa_alias_637 has id INT PRIMARY KEY and note VARCHAR(40), initially (1,old) and (2,control).

- Steps to Reproduce:
  1. Run SELECT t.id, t.note FROM qa_alias_637 t ORDER BY t.id; in the Antares query editor.
  2. Double-click the note cell for id=1, replace old with changed_alias, and press Enter.
  3. Compare the current result grid with direct MySQL SELECT id,note FROM qa_alias_637 ORDER BY id.
  4. As a matched control, run SELECT id,note FROM qa_alias_637 ORDER BY id; without a table alias, edit id=2 from control to changed_plain, and compare immediate display and server readback.

- Expected Behavior:
  After the successful inline update, the active result grid displays the saved new value, as the same-table no-alias control does.

- Basis for Expected Behavior:
  The server accepted and stored changed_alias; the same query-result editing workflow without the table alias immediately displayed changed_plain after a successful save.

- Actual Behavior:
  For the aliased query, MySQL readback returned changed_alias for id=1 but the current Antares grid still showed old. Re-running the query displayed changed_alias. The no-alias control displayed changed_plain immediately and MySQL stored it.

- Affected Workflow and User Impact:
  After editing through an aliased query, users see stale row data and may repeat an already successful update or make decisions from the old value.

- Reproducibility:
  Consistently reproducible

### BUG-024: PostgreSQL schema export includes an enum from another schema

- Environment and Preconditions:
  Pinned Antares 0.7.34 desktop on Ubuntu 22.04.3 connected to PostgreSQL 14.24 database qa_sys029. Schema qa_export_scope contains only qa_scope_table(id INTEGER PRIMARY KEY, note TEXT); a separate schema qa_other_scope owns enum qa_unrelated_enum with label unrelated_value. The target schema has no enum type.

- Steps to Reproduce:
  1. Create qa_export_scope with qa_scope_table and one row; create qa_other_scope.qa_unrelated_enum separately. Query pg_type joined to pg_namespace to confirm the enum belongs only to qa_other_scope.
  2. In Antares, right-click qa_export_scope in the PostgreSQL schema tree, choose Export, keep the default single SQL file and selected table options, name the file sys029-enum-scope, and click Export.
  3. After Antares shows 100% - Completed, inspect the exact exported SQL and compare it with pg_dump --schema=qa_export_scope from the same server.

- Expected Behavior:
  Exporting qa_export_scope includes only objects belonging to that schema; it does not create qa_other_scope's enum inside qa_export_scope.

- Basis for Expected Behavior:
  The PostgreSQL catalog assigns qa_unrelated_enum to qa_other_scope, and pg_dump restricted to qa_export_scope includes its table but does not include that enum.

- Actual Behavior:
  The completed Antares SQL file includes CREATE TYPE "qa_export_scope"."qa_unrelated_enum" AS ENUM ('unrelated_value') before the table definition. That type does not exist in qa_export_scope and is absent from the same-schema pg_dump control. Pinned getCreateTypes() reads all enum types without a schema predicate and emits them under the selected name.

- Affected Workflow and User Impact:
  Restoring a schema export can create unrelated types in the target schema, change its object set, and conflict with existing type names; the export is not a faithful backup of the selected schema.

- Reproducibility:
  Consistently reproducible

### BUG-025: PostgreSQL schema export omits a foreign key to another schema

- Environment and Preconditions:
  Pinned Antares 0.7.34 desktop on Ubuntu 22.04.3 connected to PostgreSQL 14.24 database qa_sys029. qa_fk_export_parent.parent(id) has one row. qa_fk_export_child.child(id, parent_id) has one row and catalog constraint child_parent_fk referencing that parent table. A separate same-schema control has parent and child tables with unique constraint same_schema_fk_control.

- Steps to Reproduce:
  1. Create the two target schemas and child_parent_fk as in setup.json; query pg_constraint to confirm the cross-schema reference.
  2. In the real Antares schema tree, right-click qa_fk_export_child, choose Export, retain default structure/content/drop and single SQL file, then click Export.
  3. After the GUI shows 100% - Completed, inspect the generated SQL and compare with pg_dump --schema=qa_fk_export_child on the same database.
  4. Export the qa_fk_export_control schema with the same GUI defaults and inspect the same-schema foreign-key statement.

- Expected Behavior:
  The child schema export preserves child_parent_fk, including its reference to qa_fk_export_parent.parent(id).

- Basis for Expected Behavior:
  pg_constraint confirms the original key and pg_dump for the selected child schema emits it. The same Antares export path emits a same-schema foreign key in the matched control.

- Actual Behavior:
  Antares completed the child schema export, but its SQL contains only child(id, parent_id) and an INSERT; it has no child_parent_fk or REFERENCES clause. The pg_dump control includes the exact FK. The same-schema Antares control contains its FK once. Pinned source joins constraint_column_usage on the selected schema, excluding cross-schema references.

- Affected Workflow and User Impact:
  A restored export can silently lose referential integrity for child tables that reference tables in another schema.

- Reproducibility:
  Consistently reproducible

### BUG-026: Copy as SQL INSERT loses the table name when the first result column is CAST

- Environment and Preconditions:
  Pinned Antares 0.7.34 desktop on Ubuntu 22.04.3 connected to local MySQL 8.0.46 database qa_sys029. Table qa_datetime_51 had event_at DATETIME and note VARCHAR(40), with one row (2020-07-28 08:43:49, ol).

- Steps to Reproduce:
  1. Run SELECT event_at,note FROM qa_datetime_51; in Antares, then Copy > Row (SQL INSERT). Retain the control clipboard.
  2. Run SELECT CAST(event_at AS CHAR) AS event_at, note FROM qa_datetime_51; and copy its result row using the same menu.
  3. Use MySQL PREPARE on both exact clipboard statements without executing an INSERT. Prepare the target again after replacing only its empty table name with qa_datetime_51.

- Expected Behavior:
  The copied INSERT names qa_datetime_51 and can be prepared by MySQL, as the same-table plain-column control can.

- Basis for Expected Behavior:
  The result comes from qa_datetime_51 and the menu offers an INSERT for that row. The plain-column copy names that table; repairing only the target table name makes PREPARE accept the statement.

- Actual Behavior:
  The CAST-first copy was INSERT INTO `` (`event_at`, `note`) VALUES ("2020-07-28 08:43:49","ol");. MySQL PREPARE rejected the exact copy with error 1103, Incorrect table name ''. The plain-column and repaired-name controls both prepared.

- Affected Workflow and User Impact:
  A user copying a CAST-first query result receives an INSERT with no target table and must supply the table name manually.

- Reproducibility:
  Consistently reproducible

### BUG-027: MySQL import silently drops a final statement without a semicolon

- Environment and Preconditions:
  Pinned Antares SQL 0.7.34 desktop on Ubuntu 22.04.3, connected to local MySQL 8.0.46 database qa_sys029. The target table did not exist. The target file contains one valid CREATE TABLE statement without a final semicolon; the control file differs only by that semicolon.

- Steps to Reproduce:
  1. In Antares, right-click qa_sys029 and use Import to open import-no-final.sql.
  2. Read the completion counter and check whether qa_no_final_semicolon exists in MySQL.
  3. Repeat the Antares Import action with import-final-control.sql; import the unterminated file with MySQL CLI into a separate disposable database.

- Expected Behavior:
  The valid final CREATE TABLE statement is executed even when the file ends without a semicolon.

- Basis for Expected Behavior:
  MySQL CLI accepts the exact unterminated file, and Antares accepts the otherwise identical semicolon-terminated file.

- Actual Behavior:
  Antares reported 0% - Completed - 0 queries executed for the unterminated file and created no table. The semicolon control reported 100% - Completed - 1 query executed and created the table; CLI also created it from the unterminated file.

- Affected Workflow and User Impact:
  A user can receive a completed import notification while the final SQL statement is silently omitted.

- Reproducibility:
  Consistently reproducible

### BUG-028: MySQL schema export enables a disabled event

- Environment and Preconditions:
  Pinned Antares SQL 0.7.34 desktop on Ubuntu 22.04.3, connected to local MySQL 8.0.46 database qa_sys029. qa_disabled_event was DISABLED and qa_enabled_control was ENABLED in information_schema.EVENTS; both were scheduled from 2030 and did not run during this test.

- Steps to Reproduce:
  1. Confirm both event statuses in MySQL and retain a mysqldump --events --no-data control.
  2. Right-click qa_sys029 in Antares, choose Export, deselect table structure, content and drop, leave Schedulers selected, and export one SQL file.
  3. Inspect the CREATE EVENT clauses for both event names in the completed file.

- Expected Behavior:
  The disabled event remains DISABLE in exported SQL, while the enabled control remains ENABLE.

- Basis for Expected Behavior:
  The source catalog and mysqldump both preserve the distinct status of each event; a schema export should retain that operational state.

- Actual Behavior:
  The completed Antares file emitted ENABLE for qa_disabled_event and ENABLE for qa_enabled_control. The catalog and mysqldump showed DISABLE for the target and ENABLE for the control.

- Affected Workflow and User Impact:
  Restoring this export can activate an event that the database owner had disabled.

- Reproducibility:
  Consistently reproducible

### BUG-029: PostgreSQL export turns a generated column into an ordinary column

- Environment and Preconditions:
  Pinned Antares SQL 0.7.34 desktop on Ubuntu 22.04.3, connected to local PostgreSQL 14.24 database qa_sys029. The generated_target table has doubled_value GENERATED ALWAYS AS (base_value * 2) STORED; plain_control has an ordinary doubled_value column.

- Steps to Reproduce:
  1. Confirm is_generated and generation_expression in the source catalog and compare pg_dump schema output.
  2. Export only qa_sys029_generated_export through the Antares schema menu with structure and content included.
  3. Inspect the SQL, replay it into a separate disposable database, and change the replayed target base_value from 7 to 9.

- Expected Behavior:
  The exported target retains its generated expression so that doubled_value recalculates after a base_value update.

- Basis for Expected Behavior:
  The source catalog reports ALWAYS with expression base_value * 2, pg_dump retains it, and the ordinary-column control shows how a genuinely plain value should be exported.

- Actual Behavior:
  Antares emitted doubled_value as ordinary integer and inserted explicit values. Replay reported is_generated=NEVER; after base_value became 9, doubled_value stayed 14. The plain control exported normally.

- Affected Workflow and User Impact:
  A restored backup silently loses generated-column behavior and can retain stale derived values after later edits.

- Reproducibility:
  Consistently reproducible

### BUG-030: PostgreSQL export invents a primary key for a keyless table

- Environment and Preconditions:
  Pinned Antares SQL 0.7.34 desktop on Ubuntu 22.04.3, connected to local PostgreSQL 14.24 database qa_sys029. Schema qa_sys029_no_pk_export contains no_pk_target without a primary key and pk_control with a real primary key.

- Steps to Reproduce:
  1. Confirm pg_constraint has no primary key for no_pk_target and one for pk_control; compare pg_dump schema output.
  2. Export only qa_sys029_no_pk_export through the Antares schema menu with both table structures selected.
  3. Inspect the SQL and replay the file in a separate disposable database.

- Expected Behavior:
  The keyless target is exported without a primary-key constraint and the keyed control retains its real key.

- Basis for Expected Behavior:
  Source catalog and pg_dump agree on the two distinct key states. A valid schema export should replay both definitions.

- Actual Behavior:
  Antares emitted CONSTRAINT "undefined" PRIMARY KEY (undefined) for no_pk_target, while pk_control_pkey was correct. Separate replay failed because column undefined does not exist.

- Affected Workflow and User Impact:
  A schema backup containing an ordinary keyless table cannot be restored from this generated SQL.

- Reproducibility:
  Consistently reproducible

### BUG-031: MySQL SQL export fails when a column name contains a backtick

- Environment and Preconditions:
  Pinned Antares SQL 0.7.34 desktop on Ubuntu 22.04.3, connected to local MySQL 8.0.46 database qa_sys029. quoted_target has one row and column tick`mark; plain_control has one row and an ordinary column name.

- Steps to Reproduce:
  1. Confirm the source identifier and row with SHOW CREATE TABLE and SELECT, and retain a mysqldump control.
  2. Use Antares Export table on quoted_target with structure and content selected; inspect GUI status and output file.
  3. Repeat Export table with the same options for plain_control.

- Expected Behavior:
  Antares escapes the embedded backtick in the column identifier and exports the target row as it exports the plain control.

- Basis for Expected Behavior:
  MySQL accepts the source table and mysqldump represents tick`mark by doubling the backtick; the matched plain table verifies the export path.

- Actual Behavior:
  The target Antares operation stopped at 50% with SQL syntax error near the embedded backtick and left an incomplete SQL file without its data. The plain control completed with its row.

- Affected Workflow and User Impact:
  A valid MySQL table with an escaped identifier cannot be fully exported through this Antares action.

- Reproducibility:
  Consistently reproducible

### BUG-032: PostgreSQL export changes square brackets inside array elements

- Environment and Preconditions:
  Pinned Antares SQL 0.7.34 desktop on Ubuntu 22.04.3, connected to local PostgreSQL 14.24 database qa_sys029. bracket_target.tags contains the literal element [alpha]; plain_control.tags contains alpha without brackets.

- Steps to Reproduce:
  1. Read both source arrays directly and compare pg_dump for qa_sys029_array_export.
  2. Export that schema from the Antares menu with table content included and inspect the complete SQL file.
  3. Replay the file in a separate disposable PostgreSQL database and read both arrays.

- Expected Behavior:
  The literal square brackets inside the target array element remain unchanged through export and restore.

- Basis for Expected Behavior:
  The source array and pg_dump both retain [alpha], while the plain array control checks the same serialization and replay path.

- Actual Behavior:
  Antares wrote {alpha} inside the target array value. The replayed target read back {alpha}; the plain array control remained unchanged.

- Affected Workflow and User Impact:
  A restored export silently changes user data containing bracket characters in array elements.

- Reproducibility:
  Consistently reproducible

### BUG-033: Saving MySQL table settings removes an unchanged generated expression

- Environment and Preconditions:
  Pinned Antares SQL 0.7.34 desktop on Ubuntu 22.04.3, connected to local MySQL 8.0.46 database qa_sys029. qa_alter_generated_target has a stored doubled_value generated as base_value * 2; qa_alter_plain_control has ordinary doubled_value. Both initially held (id 1, base_value 7, doubled_value 14).

- Steps to Reproduce:
  1. Record SHOW CREATE TABLE, information_schema generation expression and row values for both source tables.
  2. In Antares Table Settings for qa_alter_generated_target, add only added_note VARCHAR(16) NULL and save once; do the same for qa_alter_plain_control.
  3. Read both definitions and rows again, then change target base_value from 7 to 9 and read doubled_value.

- Expected Behavior:
  Adding an unrelated nullable column preserves the existing generated expression and its recomputation behavior.

- Basis for Expected Behavior:
  The original target catalog marks doubled_value STORED GENERATED with expression base_value * 2. The same Antares save successfully adds the new column to the plain control.

- Actual Behavior:
  Both saves added added_note, but the target definition became ordinary doubled_value int DEFAULT NULL and its generation expression disappeared. After changing base_value to 9, doubled_value stayed 14. The plain control retained its ordinary definition.

- Affected Workflow and User Impact:
  A routine Table Settings save silently converts a generated column to stored ordinary data, allowing future derived values to become stale.

- Reproducibility:
  Consistently reproducible

### BUG-034: PostgreSQL schema export expands one composite foreign key into invalid single-column constraints

- Environment and Preconditions:
  Antares SQL 0.7.34 at pin fcd7e404ba2611c2b4336d49e1635c5f0a826e8c on Ubuntu 22.04/Xorg, with the package-provided local PostgreSQL 14.24 service. Read the PostgreSQL connection values from /home/qa/work/backend-connections.json inside the guest; the installer supplies the qa account with CREATEDB. Use a fresh disposable database for the following SQL. The input creates four small tables, one two-column child_parent_pair_fk and one ordinary single_parent_fk.

- Steps to Reproduce:
  1. Connect Antares to the package local PostgreSQL backend using the guest-only /home/qa/work/backend-connections.json values. Create a fresh empty disposable database using the provided qa account, then connect to that database. Do not modify any existing user schema.
  2. Create the source objects by running this complete input SQL in that empty database (also preserved as postgres-relations.sql):

-- PostgreSQL sample relations. Run once in a fresh, disposable database.
CREATE SCHEMA qa_sys029_composite_fk;

CREATE TABLE qa_sys029_composite_fk.parent (
  key_a integer NOT NULL,
  key_b integer NOT NULL,
  PRIMARY KEY (key_a, key_b)
);

CREATE TABLE qa_sys029_composite_fk.child (
  id integer PRIMARY KEY,
  key_a integer NOT NULL,
  key_b integer NOT NULL,
  CONSTRAINT child_parent_pair_fk FOREIGN KEY (key_a, key_b)
    REFERENCES qa_sys029_composite_fk.parent (key_a, key_b)
);

CREATE TABLE qa_sys029_composite_fk.single_parent (
  id integer PRIMARY KEY
);

CREATE TABLE qa_sys029_composite_fk.single_child (
  id integer PRIMARY KEY,
  parent_id integer NOT NULL,
  CONSTRAINT single_parent_fk FOREIGN KEY (parent_id)
    REFERENCES qa_sys029_composite_fk.single_parent (id)
);

INSERT INTO qa_sys029_composite_fk.parent VALUES (1, 2);
INSERT INTO qa_sys029_composite_fk.child VALUES (10, 1, 2);
INSERT INTO qa_sys029_composite_fk.single_parent VALUES (1);
INSERT INTO qa_sys029_composite_fk.single_child VALUES (10, 1);

  3. Confirm source constraints with SELECT conname, pg_get_constraintdef(oid) FROM pg_constraint WHERE connamespace = 'qa_sys029_composite_fk'::regnamespace AND contype = 'f' ORDER BY conname; the source has child_parent_pair_fk on (key_a, key_b) and single_parent_fk on (parent_id).
  4. In the fixed Antares GUI, export only the qa_sys029_composite_fk schema as SQL with table structure enabled. Save the output to a new file and inspect its complete foreign-key statements.
  5. Compare the output with pg_dump --schema-only --schema=qa_sys029_composite_fk for the same database and with the single_parent_fk statement in the same Antares export. To check replay, use a second fresh disposable database and run psql -v ON_ERROR_STOP=1 -f <saved-export.sql> against it.

- Expected Behavior:
  An SQL schema export should preserve the source foreign-key column pairs and produce replayable constraints.

- Basis for Expected Behavior:
  The live PostgreSQL catalog, pg_dump output and correctly exported simple foreign key establish the structure and normal export behavior; schema export conventionally preserves those constraints.

- Actual Behavior:
  One two-column child_parent_pair_fk became four same-name single-column constraints pairing key_a/key_b with each parent column. The ordinary single_parent_fk remained correct. Separate replay failed at the malformed composite-key output.

- Affected Workflow and User Impact:
  The exported schema cannot recreate this tested table relationship. The failure is in the schema export output; no change to the source database or source-data loss was observed.

- Reproducibility:
  Consistently reproducible
