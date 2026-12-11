# Bug QA Report

## Basic Information

- Software Under Test: Beekeeper Studio Community
- Software Version: 6.2.1, fixed build from commit 345593fb71e419fc9aac9aaa7068f126813a384e
- Shared Test Environment: Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic x86_64, GNOME/Xorg 1920×1080, English UTF-8, SQLite 3.37.2 and local PostgreSQL 14, packaged Community 6.2.1 at commit 345593fb71e419fc9aac9aaa7068f126813a384e. Current guest system timezone Asia/Hong_Kong; command process TZ=UTC.

## Bug List

### BUG-001: Copy to Clipboard omits the first two values when SQL result columns share a name

- Environment and Preconditions:
  A SQLite connection is open in the packaged Community 6.2.1 application. The query editor and result grid are visible. Use the exact query SELECT 1 AS num, 2 AS num, 3 AS num; with three distinct values and the same column alias.

- Steps to Reproduce:
  1. Enter SELECT 1 AS num, 2 AS num, 3 AS num; in the query editor and click Run All. Confirm that the grid has three num columns with row values 1, 2, and 3.
  2. Open Download in the result footer and select Copy to Clipboard (TSV / Excel). Paste or read the clipboard text.
  3. As a normal control, run SELECT 1 AS a, 2 AS b, 3 AS c; and use the same Copy to Clipboard (TSV / Excel) action.

- Expected Behavior:
  The copied TSV contains all three displayed columns and values, preserving the three result positions even when column names repeat.

- Basis for Expected Behavior:
  The result footer explicitly offers Copy to Clipboard (TSV / Excel), which promises a copy of the displayed result grid. The visible grid shows three columns. The different-alias control confirms the action normally copies each displayed column.

- Actual Behavior:
  In the observed run, the duplicate-alias result grid showed 1, 2, and 3, but the clipboard contained only "num" followed by "3". At 03:48:06 UTC, the different-alias control copied headers "a", "b", "c" and values "1", "2", "3".

- Affected Workflow and User Impact:
  A user copying SQL results with duplicate column names loses earlier column values without a warning; the observed TSV contains only the final value. No downstream paste or saved-file behavior was tested.

- Reproducibility:
  Consistently reproducible

### BUG-002: Copy for IN statement output yields no rows in the table IN filter

- Environment and Preconditions:
  A SQLite connection is open. A table qa_in contains exactly (id, val) rows (1, a), (2, b), and (3, c). The table data view has an id filter with operator in. The exact multi-value test input is (1,3), including its parentheses; a single selected id copied by the cell context menu produces a parenthesized, line-separated value.

- Steps to Reproduce:
  1. Open qa_in in the table data view and confirm rows 1, 2, and 3 are visible.
  2. Select id = 1, use the cell context menu Copy for IN statement, and inspect the copied text: an opening parenthesis, 1, and a closing parenthesis on separate lines.
  3. Paste that copied text into the id in filter value and apply the filter. As a second parenthesized target, enter (1,3) and apply.
  4. For a normal control, remove the parentheses and enter 1,3 in the same filter, then apply. Also enter 1 alone as a single-value control.

- Expected Behavior:
  The output advertised as an IN statement value should be usable in the table IN filter to find matching ids, or the filter should clearly reject its unsupported syntax. The parenthesized (1,3) input should include the same two rows as the unparenthesized 1,3 control.

- Basis for Expected Behavior:
  The table cell context menu labels the action Copy for IN statement, and the table filter offers an in operator. Both are in the same application and refer to SQL IN membership. The unparenthesized control establishes the intended rows for the same ids.

- Actual Behavior:
  At 03:56 UTC the id in filter with (1,3) displayed no rows. The same filter with 1,3 displayed ids 1 and 3 at 03:57 UTC. At 03:59 UTC the actual Copy for IN statement clipboard contained "(\n1\n)"; pasting it into the same filter displayed no rows. Entering 1 alone displayed id 1 at 04:00 UTC. No error or unsupported-format message appeared.

- Affected Workflow and User Impact:
  A user pasting this application's Copy for IN statement output into its table IN filter silently loses matching records from view.

- Reproducibility:
  Consistently reproducible

### BUG-003: Table row insertion sends NULL instead of applying a column default

- Environment and Preconditions:
  A live SQLite connection in the packaged Community 6.2.1 application. Create an empty qa_defaults table with id INTEGER PRIMARY KEY, label TEXT NOT NULL DEFAULT 'fallback', and note TEXT. The table's label column must be left untouched in the table view.

- Steps to Reproduce:
  1. Run CREATE TABLE qa_defaults (id INTEGER PRIMARY KEY, label TEXT NOT NULL DEFAULT 'fallback', note TEXT); in the application's query editor.
  2. Open qa_defaults in the table view, click Add row, leave all three cells empty, and click Apply.
  3. For a normal control, reset the pending row, run INSERT INTO qa_defaults(note) VALUES ('control'); in the same application's query editor, then refresh the table view.

- Expected Behavior:
  The untouched label column should receive its declared default, so a new row can be inserted without a NOT NULL failure. The database itself does this when label is omitted from INSERT.

- Basis for Expected Behavior:
  The actual table schema declares label TEXT NOT NULL DEFAULT 'fallback'. SQLite's DEFAULT semantics apply when an INSERT omits that column; the application's own query editor control shows this behavior on the same table.

- Actual Behavior:
  At 05:03 UTC, Add row displayed (NULL) for id, label, and note. Apply left the row pending/red and showed 'NOT NULL constraint failed: qa_defaults.label'. At 05:04 UTC, the query editor accepted INSERT INTO qa_defaults(note) VALUES ('control'); with one affected row. The refreshed table showed id=1, label=fallback, note=control.

- Affected Workflow and User Impact:
  Users inserting rows from the table view cannot leave a NOT NULL column with a valid default blank; the save fails, while the equivalent SQL insert succeeds. This observation is for SQLite and does not claim SQL Server behavior.

- Reproducibility:
  Consistently reproducible

### BUG-004: Ctrl+Tab switches query tabs behind the open Plugins dialog

- Environment and Preconditions:
  On the fixed Community 6.2.1 Linux desktop, open the sample SQLite connection and two query tabs. Query #1 contains SELECT 43; and retains a result showing 42 from an earlier SELECT 42; execution. Query #2 is active before opening Tools > Manage Plugins.

- Steps to Reproduce:
  1. With Query #2 active, open Tools > Manage Plugins and confirm the Plugins dialog remains visible over both query tabs.
  2. Press Ctrl+Tab once while the Plugins dialog is open. Keep the dialog open and observe the dimmed query tab strip.
  3. Close the dialog with its X and inspect which query tab is active. Repeat from Query #2 with the same modal and shortcut.

- Expected Behavior:
  The modal should contain keyboard actions; Ctrl+Tab while Plugins is open should not change the active query tab behind it.

- Basis for Expected Behavior:
  The source issue explicitly identifies Ctrl+Tab leaking through modals. The visible modal dims and blocks pointer interaction with the underlying editor, while the two-tab state gives an observable tab-selection control.

- Actual Behavior:
  The fixed-build desktop sequence changed the active query from Query #2 to Query #1 when Ctrl+Tab was pressed with Plugins open. After the dialog was closed, Query #1 was selected and its SELECT 43; editor plus prior 42 result were visible. A second modal sequence again changed the dimmed tab selection; the dialog remained open throughout the shortcut action.

- Affected Workflow and User Impact:
  Keyboard use inside the Plugins dialog can silently change the underlying query context. A subsequent action after closing the dialog may affect a different query tab.

- Reproducibility:
  Consistently reproducible

### BUG-005: Table tab gives no pending-change indicator after an unsaved cell edit

- Environment and Preconditions:
  In the fixed Community 6.2.1 Linux package, connect to sample.sqlite and open qa_in in a Data tab. The fixture has rows (1, a), (2, b), (3, c) in id INTEGER PRIMARY KEY and val TEXT columns. Query #1 is also open with an unsaved SQL edit, displaying its normal dot indicator.

- Steps to Reproduce:
  1. With qa_in clean, observe its table tab header and the first row's val=a.
  2. Double-click the first row's val cell, replace a with pending, and press Tab to leave the cell without applying the edit.
  3. Confirm that the footer now offers 1 Apply, then switch to Query #2 and inspect the inactive qa_in tab header. Compare the unsaved dot visible on Query #1.
  4. Return to qa_in and click Reset; confirm that val returns to a.

- Expected Behavior:
  The table tab should visibly identify that it holds an unsaved edit, including while another tab is active, so the pending change can be found before leaving the workflow.

- Basis for Expected Behavior:
  The table footer explicitly counts one pending Apply operation. The same tab strip marks an unsaved SQL query with a dot, establishing the application's convention for hidden pending work; the source issue separately calls out the missing table-tab indicator.

- Actual Behavior:
  After val changed from a to pending, the footer showed 1 Apply but the qa_in tab still showed only its name and close icon. It remained unmarked while Query #2 was active. Query #1 displayed a dot in the same tab strip. Reset restored a, showing the edit was pending rather than committed.

- Affected Workflow and User Impact:
  When moving among tabs, users cannot identify which table has unapplied edits from the tab strip and may lose track of pending changes. The test did not close a dirty table tab or establish data loss.

- Reproducibility:
  Consistently reproducible

### BUG-006: Plugin view disappears when a V1-shaped manifest omits manifestVersion

- Environment and Preconditions:
  In packaged Community 6.2.1 on Ubuntu, connect to sample.sqlite. Free the two Community plugin slots by temporarily moving the bundled bks-ai-shell and bks-er-diagram folders to a test backup. Set user.config.ini to [pluginSystem] unlistedDisabled=false. Install a local aaa-qa-nomv plugin with a V1-shaped manifest that declares a qa-nomv view but omits manifestVersion, plus an index.html page containing QA plugin loaded.

- Steps to Reproduce:
  1. Restart Beekeeper Studio, open the dropdown next to the query-tab + button, and check for Open qa-nomv. Also open Tools > Manage Plugins and confirm the plugin is listed.
  2. Add only manifestVersion: 1 to the same manifest, restart under the same config and plugin-cap conditions, then reopen the dropdown.
  3. Select Open qa-nomv in the control run and inspect the resulting tab.

- Expected Behavior:
  The documented optional manifestVersion field should not silently prevent the V1-shaped capabilities.views declaration from registering. A manifest shape rejected by the app should produce a clear validation error.

- Basis for Expected Behavior:
  The source issue cites the plugin manifest documentation's optional version field; the one-key control demonstrates that the same view and menu are functional when the version is explicit.

- Actual Behavior:
  With no manifestVersion, the dropdown said No Plugins while Manage Plugins listed QA no manifestVersion. Adding only manifestVersion: 1 exposed Open qa-nomv; selecting it opened a tab showing QA plugin loaded.

- Affected Workflow and User Impact:
  A plugin author can see an installed plugin but cannot open its declared view, without a visible explanation of the manifest mismatch. The observation concerns this V1-shaped local plugin in the fixed Community build.

- Reproducibility:
  Consistently reproducible

### BUG-007: Fetch API cannot read a plugin’s own packaged file while XHR can

- Environment and Preconditions:
  Run the packaged Beekeeper Studio Community 6.2.1 fixed at commit 345593fb71e419fc9aac9aaa7068f126813a384e on Ubuntu, connect to sample.sqlite, enable unlisted plugins and free a Community plugin slot by temporarily moving the two bundled plugin folders to a test backup. Place a qaupper plugin with a declared view, an index.html page that calls fetch("data.txt") and XMLHttpRequest GET "data.txt", and a data.txt resource containing “SYS-011 local plugin data control” in its plugin folder.

- Steps to Reproduce:
  1. Restart the app and choose Open qaupper from the dropdown beside the query-tab + button.
  2. The plugin page runs fetch("data.txt") and XMLHttpRequest GET "data.txt" in the same tab; inspect the JSON results shown on the page.

- Expected Behavior:
  The plugin page should be able to load its own packaged resource with the standard Fetch API, as it can with XHR.

- Basis for Expected Behavior:
  Issue #4864 item 5 documents the plugin:// Fetch failure and its complete two-comment discussion includes a concrete WASM loader affected by it. The same-file XHR request returns the exact resource in this fixed build.

- Actual Behavior:
  fetch("data.txt") rejected with TypeError: Failed to fetch. XHR on the same relative URL returned HTTP 200 with “SYS-011 local plugin data control”.

- Affected Workflow and User Impact:
  A plugin using a standard Fetch-based loader for local WASM, JSON or other assets cannot load that asset without a different transport or bundling workaround. This observation covers the local-file request; it does not claim large-file or Range behavior.

- Reproducibility:
  Consistently reproducible

### BUG-008: An in-flight query stays Running after the utility process restarts

- Environment and Preconditions:
  Use the packaged Beekeeper Studio Community 6.2.1 fixed at commit 345593fb71e419fc9aac9aaa7068f126813a384e on Ubuntu with sample.sqlite connected. The query editor has an Electron utility process serving requests. This test deliberately terminates that process during a query.

- Steps to Reproduce:
  1. In Query #2, run WITH RECURSIVE cnt(x) AS (SELECT 1 UNION ALL SELECT x+1 FROM cnt WHERE x<20000000) SELECT sum(x) FROM cnt; without a crash and confirm it finishes; the control took 5.267 seconds.
  2. Run the identical query again. While Running is visible, terminate the current Node utility process (PID 82107 in this observation) with SIGKILL; leave the renderer running.
  3. After the Utility Process Crashed dialog appears and the utility restarts, click Close. Observe the query after more than one minute on its timer.
  4. Click Cancel to check whether the tab can recover.

- Expected Behavior:
  Once the utility serving an in-flight query dies, the request should settle with an error or cancellation and the query tab should stop showing Running.

- Basis for Expected Behavior:
  Issue #4739 identifies unresolved renderer-to-utility requests after transport death. The fixed-build healthy control completes the exact SQL in 5.267 seconds, while a new utility process appeared after the induced crash.

- Actual Behavior:
  The utility restarted with PID 87461, but Query #2 still showed Running after the crash dialog was closed and its timer reached 01:32. Manual Cancel subsequently cleared Running and displayed Query Execution Cancelled. The broader issue claim that cancellation itself fails did not reproduce.

- Affected Workflow and User Impact:
  A user whose utility process crashes during a query must notice and cancel the stale Running state manually before using that tab normally. This report covers the in-flight query; it does not claim connection switching, rollback or all cancellation is broken.

- Reproducibility:
  Consistently reproducible

### BUG-009: Clicking outside Edit in modal silently discards a cell draft

- Environment and Preconditions:
  Packaged Beekeeper Studio Community 6.2.1 at commit 345593fb71e419fc9aac9aaa7068f126813a384e on Ubuntu, connected to sample.sqlite. qa_in has id=1,val=a and no pending edit.

- Steps to Reproduce:
  1. Right-click qa_in.val=a at id=1 and choose Edit in modal.
  2. Replace the modal text with qa-modal-draft-5086, leaving Apply and Cancel untouched.
  3. Click once inside the application but outside the modal, then inspect the grid and pending-change footer.
  4. For controls on the same cell, repeat with qa-modal-cancel-control and click Cancel; repeat with qa-modal-apply-control and click the modal Apply, then Reset the pending table edit.

- Expected Behavior:
  An outside click should be ignored while the modal contains an edit. Discarding should require explicit Cancel; Apply should carry the draft into the pending table state.

- Basis for Expected Behavior:
  The complete two-comment source discussion records a maintainer's agreement that discarding requires intentional Cancel or Close, and the reporter clarifies that outside clicks should be ignored. Same-build controls distinguish Cancel from Apply.

- Actual Behavior:
  The outside click closed the modal without warning, leaving val=a and no pending Apply. Explicit Cancel also left a; explicit modal Apply displayed qa-modal-apply-control in a yellow pending cell with 1 Apply. Reset and direct SQLite read restored/confirmed (1,a),(2,b),(3,c).

- Affected Workflow and User Impact:
  A stray outside click can silently discard cell-editing work. This report covers one text cell on Linux/SQLite in the fixed Community build.

- Reproducibility:
  Consistently reproducible

### BUG-010: Open Data tab retains an obsolete column header after rename and Refresh

- Environment and Preconditions:
  Packaged Beekeeper Studio Community 6.2.1, commit 345593fb71e419fc9aac9aaa7068f126813a384e, on Ubuntu 22.04/Xorg, connected to sample.sqlite. Open qa_combo_ui Data view with id, project_title, owner; keep that tab open.

- Steps to Reproduce:
  1. Connect the packaged fixed Community build to sample.sqlite. Open the Data tab of qa_combo_ui with columns id, project_title and owner; leave that tab open.
  2. Open the same table's Structure tab, rename owner to assignee and click 1 Apply. Verify assignee with PRAGMA table_info(qa_combo_ui).
  3. Switch to the original Data tab and click its bottom Refresh button. Its third header remains owner. Close that tab and reopen qa_combo_ui from the sidebar; the new tab shows assignee.
  4. Restore the test column to owner. Close the stale tab and open a fresh Data tab; verify that both it and PRAGMA table_info show owner before the next action.
  5. In Query #2 run ALTER TABLE qa_combo_ui RENAME COLUMN owner TO assignee;. Return to that existing Data tab and click Refresh. It still shows owner although PRAGMA table_info shows assignee. Restore owner after the test.

- Expected Behavior:
  After a successful column rename, explicit Refresh on an already open Data tab should update its column headers to the actual database schema.

- Basis for Expected Behavior:
  Issue #4567's complete three-comment discussion describes stale columns; its closing PR #4590 explicitly intends manual Refresh to re-query column metadata. The direct SQLite schema, clean starting header and tab-reopen control establish the expected assignee header on this fixed build.

- Actual Behavior:
  The GUI Structure editor changed owner to assignee, confirmed by SQLite PRAGMA table_info, but the already open Data tab still showed owner after Refresh. Closing and reopening that tab displayed assignee. Separately, with both the newly opened Data tab and database starting at owner, executing ALTER TABLE owner TO assignee also left the original tab at owner before and after Refresh while the database schema showed assignee.

- Affected Workflow and User Impact:
  After a column rename, an open Data tab can keep an obsolete header despite explicit Refresh, misleading schema inspection until the tab is closed and reopened. This covers the fixed Community/Linux/SQLite build.

- Reproducibility:
  Consistently reproducible

### BUG-011: TSV clipboard export replaces a PostgreSQL JSONB result with [object Object]

- Environment and Preconditions:
  Packaged Beekeeper Studio Community 6.2.1 at commit 345593fb71e419fc9aac9aaa7068f126813a384e on Ubuntu 22.04/Xorg, connected through the GUI to a local PostgreSQL 14 database. No table fixture is needed.

- Steps to Reproduce:
  1. In a query tab, run SELECT jsonb_build_object(1, 1) AS meta, 42 AS control; and confirm that the result grid shows JSON {"1":1} beside 42.
  2. Open the result footer Download menu, choose Copy to Clipboard (TSV / Excel), and paste or read the clipboard text.
  3. As a matched control on the same result, choose Copy to Clipboard (JSON) and inspect that clipboard text. The scalar 42 in the TSV is a second control.

- Expected Behavior:
  The TSV clipboard retains the displayed JSON object data as text and the scalar control value, so an Excel or Sheets paste does not silently replace the object.

- Basis for Expected Behavior:
  The UI offers Copy to Clipboard (TSV / Excel) for the visible result grid. The same result's JSON copy preserves the object, and the same TSV copy preserves scalar 42. Issue #5044's complete one-comment discussion identifies the object-coercion path; the later fix is contextual only.

- Actual Behavior:
  The grid displayed {"1":1} and 42. TSV clipboard text contained headers meta/control and row values [object Object]/42. Copy to Clipboard (JSON) on that same result returned [{"meta":{"1":1},"control":42}].

- Affected Workflow and User Impact:
  Copying a PostgreSQL JSONB query result to TSV / Excel silently destroys the JSON value in the pasted data. This fixed-build observation is for PostgreSQL 14.

- Reproducibility:
  Consistently reproducible

### BUG-012: PostgreSQL dependency details vanish from query error and copied text

- Environment and Preconditions:
  Packaged Beekeeper Studio Community 6.2.1 at commit 345593fb71e419fc9aac9aaa7068f126813a384e on Ubuntu 22.04/Xorg, connected to the local PostgreSQL 14 qa011 database. Create qa_drop_parent_4616(id int PRIMARY KEY) and qa_drop_child_4616(id int PRIMARY KEY, parent_id int REFERENCES qa_drop_parent_4616(id)).

- Steps to Reproduce:
  1. In a GUI query tab, run DROP TABLE qa_drop_parent_4616; and read the error.
  2. Click the red error text, confirm Text copied to clipboard, and paste the clipboard text.
  3. Run the same DROP TABLE statement with psql against the same server and database, and compare its ERROR, DETAIL and HINT fields.

- Expected Behavior:
  The query error or its Copy action retains the database's dependency detail, including the object preventing the DROP.

- Basis for Expected Behavior:
  The exact same failed statement on the same PostgreSQL database returns DETAIL naming constraint qa_drop_child_4616_parent_id_fkey on table qa_drop_child_4616 and a HINT. Source issue #4616 also asks for the details on this error class.

- Actual Behavior:
  The GUI shows and copies only cannot drop table qa_drop_parent_4616 because other objects depend on it. psql also returns DETAIL naming the child table and foreign-key constraint, plus HINT. Both clients leave the parent table intact.

- Affected Workflow and User Impact:
  A user cannot tell which dependent object blocks a table drop from the application's error or clipboard, despite PostgreSQL providing that information. This finding is limited to the fixed-build PostgreSQL 14 dependency-error path.

- Reproducibility:
  Consistently reproducible

### BUG-013: Structure editor omits quotes around a VARCHAR column's string default

- Environment and Preconditions:
  Packaged Beekeeper Studio Community 6.2.1 at commit 345593fb71e419fc9aac9aaa7068f126813a384e on Ubuntu 22.04/Xorg. Use the app's MySQL connection type to connect to a local MariaDB 10.6.23 qa011 database with a table qa_default_5059(id INT PRIMARY KEY).

- Steps to Reproduce:
  1. Right-click qa_default_5059, open View Structure, add a nullable VARCHAR(255) column named qa_text, and enter alpha as its Default Value without quote characters.
  2. Click the Apply dropdown and choose Copy to SQL; inspect the generated ALTER statement, then run it in the app's query tab. Return to Structure and click Apply.
  3. For a same-connection control, run ALTER TABLE `qa_default_5059` ADD COLUMN `qa_text` VARCHAR(255) DEFAULT 'alpha' NULL; in the app query tab, then inspect the schema and insert a row specifying only id.

- Expected Behavior:
  The structure editor emits a quoted string literal for alpha, and the new column can be applied with that default.

- Basis for Expected Behavior:
  The same server accepted the identical ALTER when alpha was surrounded with single quotes. SHOW CREATE TABLE then reported DEFAULT 'alpha', and an id-only insert received alpha. The issue author's complete comment specifically identifies the VARCHAR variant.

- Actual Behavior:
  Copy to SQL emitted DEFAULT alpha NULL. Running it and using Structure Apply each produced Unknown column 'alpha' in 'DEFAULT'; the change remained pending. The quoted control succeeded and the default worked for a new row.

- Affected Workflow and User Impact:
  The structure editor cannot apply a VARCHAR string default in this fixed-build MySQL-driver/MariaDB 10.6 path; users must repair the SQL manually.

- Reproducibility:
  Consistently reproducible

### BUG-014: Cloning a row with an empty JSON array generates an empty INSERT value

- Environment and Preconditions:
  Packaged Beekeeper Studio Community 6.2.1 at commit 345593fb71e419fc9aac9aaa7068f126813a384e on Ubuntu 22.04/Xorg. Connect with the GUI MySQL connection type to MariaDB 10.6.23. Create qa_json_clone_4932(id INT PRIMARY KEY AUTO_INCREMENT, payload JSON NOT NULL, label VARCHAR(40)) and insert (payload='[]', label='original'). MariaDB exposes JSON as LONGTEXT with a json_valid constraint.

- Steps to Reproduce:
  1. Open qa_json_clone_4932 in Data view; right-click its id=1 row and choose Clone row. Confirm the pending clone visibly contains [] in payload.
  2. Right-click the cloned payload cell, choose Copy as SQL and inspect the copied INSERT; click Apply and observe the error.
  3. Without resetting the clone, double-click its payload cell, re-type the same [] text and leave the cell. Repeat Copy as SQL and Apply; inspect the resulting database rows.

- Expected Behavior:
  Clone Row preserves the visible JSON array as a valid INSERT value, allowing an unchanged JSON cell to be saved.

- Basis for Expected Behavior:
  The original row contains valid JSON [], and the same pending clone succeeds after the identical [] text is retyped; its SQL then quotes the value. The database accepts the resulting row.

- Actual Behavior:
  Before retyping, Copy as SQL returned insert into `qa_json_clone_4932` (`payload`) values (); Apply failed with a syntax error. After retyping [], it returned values ('[]'), Apply showed one successful change, and MariaDB contained both original id=1 and cloned id=2 with payload [].

- Affected Workflow and User Impact:
  Cloning a row with an empty JSON array cannot be saved directly in this fixed-build MySQL-driver/MariaDB path.

- Reproducibility:
  Consistently reproducible

### BUG-015: Entity context menu loses its first commands below the top sidebar rows

- Environment and Preconditions:
  Packaged Beekeeper Studio Community 6.2.1 at commit 345593fb71e419fc9aac9aaa7068f126813a384e on Ubuntu 22.04/Xorg at 1920x1080. Connect to the bundled demo SQLite database and keep the app window at x=411..1579, y=162..921, with the seven entity rows visible.

- Steps to Reproduce:
  1. Right-click the top cheeses row at screen y=313. Observe the context menu from View Data through Manage Plugins, then dismiss it.
  2. Right-click the lower cheese_summary row at screen y=463 without moving or resizing the window.

- Expected Behavior:
  The lower row's context menu stays inside the application window and offers the same View Data, View Structure, and other entity commands as the top-row menu.

- Basis for Expected Behavior:
  Both are entities in the same sidebar and the top-row control exposes those commands. The menu should remain usable when its anchor moves lower within the same window.

- Actual Behavior:
  For cheese_summary, the context menu begins above the window's y=162 top edge. Hide is the first visible command; View Data, View Structure, Export To File, Import from File and Copy Name are hidden. The cheeses menu showed all of them.

- Affected Workflow and User Impact:
  Users cannot reach primary context actions for some lower sidebar entities at this window position. The observation concerns context-menu positioning.

- Reproducibility:
  Consistently reproducible

### BUG-016: Importing a URL while editing a saved connection creates another saved connection

- Environment and Preconditions:
  Packaged Beekeeper Studio Community 6.2.1 at commit 345593fb71e419fc9aac9aaa7068f126813a384e on Ubuntu 22.04/Xorg. Save or duplicate a task-only SQLite connection named Copy of Demo Database; the Saved list then has two rows. No password is needed for the test URL.

- Steps to Reproduce:
  1. Select the existing Copy of Demo Database row on the disconnected home screen and click Import from URL.
  2. Enter postgresql://qa011@127.0.0.1:5432/qa011 and click Import. Observe that the form heading becomes New Connection, then click Save.
  3. Check the Saved count and the two rows. As a control, rename the new row to QA URL Updated, choose a color, and click Save again.

- Expected Behavior:
  Importing the URL while editing the selected saved connection changes that connection in place; the Saved list remains at two rows. A normal name edit likewise updates its current row.

- Basis for Expected Behavior:
  Import from URL appears inside the selected saved connection's edit form. Plain edits and Save update the selected saved row without creating a second row, as the control demonstrates.

- Actual Behavior:
  Before import Saved was 2. After importing the URL, the heading became New Connection; Save changed Saved to 3 with two Copy of Demo Database rows. Read-only app.db inspection showed id=2 still SQLite and new id=3 PostgreSQL 127.0.0.1:5432/qa011. Renaming and saving id=3 kept Saved at 3.

- Affected Workflow and User Impact:
  A changed connection URL cannot update the existing saved record through this flow; the old entry persists and a duplicate is created. This test used a SQLite-to-PostgreSQL URL transition and did not test same-driver PostgreSQL editing.

- Reproducibility:
  Consistently reproducible

### BUG-017: Structure Apply hides a database error above a long column list

- Environment and Preconditions:
  Packaged Beekeeper Studio Community 6.2.1 at commit 345593fb71e419fc9aac9aaa7068f126813a384e on Ubuntu 22.04/Xorg 1920x1080. In sample.sqlite, create a populated table qa_long_error_5061 with id INTEGER PRIMARY KEY and c1..c21 TEXT, then INSERT one row with id=1.

- Steps to Reproduce:
  1. Open qa_long_error_5061 > Structure > Columns and click + Column.
  2. At the bottom new column_23 VARCHAR(255) row, uncheck Nullable, leave Default Value as (NULL), and click Apply while the column list is scrolled to the bottom.
  3. Inspect the current viewport, then scroll up to the top. As a control, perform the same invalid add on a populated three-column table and Reset both pending forms.

- Expected Behavior:
  SQLite correctly rejects adding a NOT NULL column without a default to a populated table, and the app makes the rejection text visible near Apply or scrolls to it.

- Basis for Expected Behavior:
  The identical error is shown in the current viewport for a short populated table. The long-table action bar remains visible at the bottom, so its failure explanation must also be discoverable there without searching above the list.

- Actual Behavior:
  For the 22-column table, the bottom viewport showed only a small error icon in Apply. The message 'Cannot add a NOT NULL column with default value NULL' was above the scroll viewport and became visible only after scrolling to the top. The three-column control showed the same message immediately. The failed operation changed neither table schema.

- Affected Workflow and User Impact:
  A failed change on a long table looks nearly silent; the user must search away from the Apply button to learn the database error. This is an error-visibility defect, not a claim that SQLite should accept the invalid column.

- Reproducibility:
  Consistently reproducible

### BUG-018: Plugin resource requests ignore a Range header and return the entire file

- Environment and Preconditions:
  Beekeeper Studio Community 6.2.1 at pin 345593fb71e419fc9aac9aaa7068f126813a384e on the Ubuntu desktop. A test enabled plugin page and its 17-byte data.txt file are installed under the plugin:// scheme; the two bundled plugin folders were temporarily backed up to free Community slots and restored after the test.

- Steps to Reproduce:
  1. Open the QA probe plugin tab from the query-tab dropdown.
  2. In that tab, click Request four bytes. Its XMLHttpRequest GET data.txt sends Range: bytes=0-3 and prints status, response body and Content-Range.
  3. Click Request whole file, which fetches the same resource with no Range header, as the normal control.

- Expected Behavior:
  The ranged request returns only bytes 0-3 (0123), with a partial-content response and a Content-Range header; the ordinary request returns the complete file.

- Basis for Expected Behavior:
  HTTP Range semantics distinguish a four-byte partial resource from the whole-file control. The plugin resource handler accepts the same XMLHttpRequest path and serves the complete ordinary request, so this is a supported local resource workflow rather than a missing-file error.

- Actual Behavior:
  The Range request returned status 200, body 0123456789ABCDEF followed by a newline, and no Content-Range. The no-Range control returned the same status and full body. The four-byte request was ignored.

- Affected Workflow and User Impact:
  A plugin that seeks within media or a larger local asset cannot retrieve a requested slice; this test establishes full-file transfer for a 17-byte fixture, not a measured large-file performance impact.

- Reproducibility:
  Consistently reproducible

### BUG-019: Redis new-key Apply discards the value entered in the row

- Environment and Preconditions:
  Beekeeper Studio Community 6.2.1 at the fixed pin on the Ubuntu desktop. Redis server 6.0.16 runs on localhost:6379, database 0. The keys table starts without qa011:value.

- Steps to Reproduce:
  1. Connect to localhost Redis, select database 0, open keys, and click Add Row.
  2. Enter key qa011:value and value hello world in the new row; commit the cell edit and click Apply.
  3. Read the key with redis-cli GET and inspect the refreshed app row. As a control, edit the existing empty key's value to hello world and Apply, then read it again.

- Expected Behavior:
  Apply either saves the typed value with the new key or clearly rejects a value that cannot be inserted.

- Basis for Expected Behavior:
  The editable new-row value cell and successful Apply feedback promise that entered values are saved. The same value edited on the existing key was successfully stored by the app, establishing a working value write path and Redis service.

- Actual Behavior:
  Apply reported '1 change successfully applied', but the refreshed row showed (EMPTY) and redis-cli GET returned an empty string. Editing that existing key and applying saved hello world, confirmed by redis-cli GET.

- Affected Workflow and User Impact:
  A newly inserted Redis key silently loses its entered value. The observed result is limited to a string key and one local Redis server.

- Reproducibility:
  Consistently reproducible

### BUG-020: Redis Run Current executes every newline-separated command

- Environment and Preconditions:
  Beekeeper Studio Community 6.2.1 at the fixed pin on the Ubuntu desktop, connected to local Redis 6.0.16 database 0. The Redis query editor has three separate lines: PING, DBSIZE, and GET qa011:value. The caret is placed on line 1 before invoking Run Current.

- Steps to Reproduce:
  1. Enter PING, DBSIZE and GET qa011:value on separate editor lines and place the caret on PING.
  2. Invoke Run Current with Ctrl+Shift+Enter while redis-cli MONITOR records server commands.
  3. As a control, open a new query tab with only PING, invoke the same shortcut and compare its MONITOR output.

- Expected Behavior:
  Run Current sends only the command at the caret, PING. Run All is the separate command for the entire script.

- Basis for Expected Behavior:
  The Run menu exposes distinct Run All and Run Current commands. The one-line control executes only PING using the same shortcut, while Redis MONITOR provides a server-side observation independent of result-grid presentation.

- Actual Behavior:
  The three-line target sent PING, DBSIZE and GET qa011:value to Redis in immediate sequence, and the result footer showed Result 3 with hello world. The one-line control sent only PING.

- Affected Workflow and User Impact:
  A user asking to execute the command under the caret can also execute later commands, including writes; only read commands were used in this test.

- Reproducibility:
  Consistently reproducible

### BUG-021: Read Only Mode rejects a valid parenthesized PostgreSQL SELECT union

- Environment and Preconditions:
  Fixed Community 6.2.1 on Ubuntu, local PostgreSQL 14.24, qa011 database, qa role, and Read Only Mode checked on the connection form.

- Steps to Reproduce:
  1. Connect with Read Only Mode checked.
  2. Run (SELECT 1) UNION ALL SELECT 2 in a query tab.
  3. Replace it with SELECT 1 UNION ALL SELECT 2 and run again; execute the parenthesized query directly in PostgreSQL.

- Expected Behavior:
  Both SELECT-only unions return rows 1 and 2 while the write guard remains active.

- Basis for Expected Behavior:
  Both forms are valid read-only PostgreSQL SELECT unions. PostgreSQL 14.24 returns the two rows for the parenthesized form, and the same application connection returns them for the unparenthesized control.

- Actual Behavior:
  The GUI rejects the parenthesized SELECT with 'Write action(s) not allowed in Read-Only Mode.' The plain SELECT union returns 1 and 2. PostgreSQL directly accepts the parenthesized query.

- Affected Workflow and User Impact:
  Read-only users cannot execute some valid PostgreSQL read queries.

- Reproducibility:
  Consistently reproducible

### BUG-022: A background plugin can open a query tab through a synthetic shortcut

- Environment and Preconditions:
  Fixed Community 6.2.1 on Ubuntu with SQLite sample connection and a test enabled qa-probe plugin. Bundled plugin folders were temporarily moved to free Community slots; original user config and folders were restored after the test.

- Steps to Reproduce:
  1. Open the QA probe plugin tab from the new-tab menu.
  2. Click its button to schedule a windowEvent KeyboardEvent Ctrl+T after five seconds, then switch to Query #1 before the timer fires.
  3. Observe the tab bar before and after the probe records sent.

- Expected Behavior:
  A background plugin cannot invoke the host's New Query Tab command without a user shortcut in the active tab.

- Basis for Expected Behavior:
  New Query Tab is a user command bound to Ctrl+T. Query #1 was active before the background plugin sent its event, and the tab did not exist before that event.

- Actual Behavior:
  While Query #1 was active, the plugin recorded sent and the host created Query #2. The tab bar changed from Query #1 plus QA probe to those two tabs plus Query #2.

- Affected Workflow and User Impact:
  Background plugin content can trigger app-level shortcuts, potentially changing or closing the user's active work without direct input. Only Ctrl+T was executed in this check.

- Reproducibility:
  Consistently reproducible

### BUG-023: MySQL connection stays pending beyond the documented one-minute default timeout

- Environment and Preconditions:
  Fixed Community 6.2.1 with unmodified db.mysql.connectTimeout=3600000 (annotated '1 minute'), no user timeout override, and a test TCP listener on 127.0.0.1:3308 that accepts but does not send a MySQL handshake. The listener does not implement a database protocol.

- Steps to Reproduce:
  1. Start the test stalled-handshake listener and use the MySQL New Connection form to connect to localhost:3308 as qa.
  2. Record the listener's accepted-connection time and inspect the app after more than 110 seconds without a server handshake.
  3. Close the listener and observe the app error; then retry the same form against the closed port as a prompt-failure control.

- Expected Behavior:
  The default initial connection attempt stops near the documented one-minute timeout and presents a failure without requiring the remote peer to close.

- Basis for Expected Behavior:
  The pinned default.config.ini annotates connectTimeout as '1 minute', and the maintainer clarified in PR #5048 that 60000 ms was intended. A TCP peer that accepts and remains silent isolates the initial-handshake timeout from immediate refusal.

- Actual Behavior:
  The listener accepted at 06:09:27.611881 UTC. The app remained in its connecting state at 06:11:35 UTC, about 128 seconds later. Only after the listener closed at 06:11:57.664410 did the app display 'Database connection lost'. The closed-port control displayed ECONNREFUSED within three seconds.

- Affected Workflow and User Impact:
  A stalled MySQL handshake can block the connection workflow for longer than the stated one-minute default. The observed bound is 128 seconds, not a measured one-hour wait.

- Reproducibility:
  Consistently reproducible

### BUG-024: Plugin tab without an icon shows the unrelated release glyph

- Environment and Preconditions:
  Fixed Community 6.2.1 on Ubuntu, connected to bundled sample.sqlite. A test V1 plugin with a valid base-tab view and menu command was installed after temporarily moving the two bundled plugins to free Community slots; user config temporarily allowed unlisted plugins.

- Steps to Reproduce:
  1. Install the QA no icon fixture without a top-level icon and restart the fixed app.
  2. Open its view from the new-tab dropdown and inspect the tab icon and loaded page.
  3. Add only top-level icon: extension to the same manifest, restart, and open the same view again.

- Expected Behavior:
  A plugin tab lacking a manifest icon uses the generic extension icon, consistent with the plugin menu fallback, while its page still loads.

- Basis for Expected Behavior:
  The app's plugin menu uses the extension fallback, and PR #5024 identifies that same glyph as the intended plugin-tab fallback. The explicit-icon control verifies the tab can render it in this build.

- Actual Behavior:
  The no-icon tab loaded its page but its tab icon was new_releases. With only the top-level icon added, the same tab showed extension. The original bundled plugin folders and config were restored and the config hash matched its backup.

- Affected Workflow and User Impact:
  Plugin tabs without an icon are labeled with an unrelated release/news glyph, making them harder to recognize in the tab strip. This is a presentation defect; view loading was normal.

- Reproducibility:
  Consistently reproducible

### BUG-025: SQLite New Table builder adds a redundant unique index to an integer primary key

- Environment and Preconditions:
  Fixed Community 6.2.1 on Ubuntu with the test sample SQLite database. The New Table builder starts with an autoincrement id marked Primary and a created_at datetime column with CURRENT_TIMESTAMP default; table name qa_unique_4936 was task-specific.

- Steps to Reproduce:
  1. Use the entity sidebar's New Table command and keep the default id and created_at columns; name the table qa_unique_4936.
  2. Use Copy to SQL and inspect the new query tab, then return to the builder and click Create Table.
  3. Read sqlite_master and PRAGMA index_list for the created table; create an equivalent qa_pk_control_4936 table with only INTEGER PRIMARY KEY AUTOINCREMENT and compare index_list.

- Expected Behavior:
  An INTEGER PRIMARY KEY already enforces uniqueness; the default table builder should not add a second UNIQUE(id) constraint or its index.

- Basis for Expected Behavior:
  SQLite INTEGER PRIMARY KEY is the table rowid and already unique. The same column definitions without UNIQUE(id) create a valid table and PRAGMA index_list shows no secondary index.

- Actual Behavior:
  The generated and executed SQL included both `id` integer not null primary key autoincrement and unique (`id`). The created qa_unique_4936 has sqlite_autoindex_qa_unique_4936_1 as a unique index. The equivalent primary-key-only control table has no secondary index.

- Affected Workflow and User Impact:
  Every table created from this default SQLite builder form carries an unnecessary unique index on the rowid primary key, adding index storage and write maintenance without an additional uniqueness guarantee. This check covers the default SQLite schema only.

- Reproducibility:
  Consistently reproducible

### BUG-026: A background plugin reads clipboard contents without a permission prompt

- Environment and Preconditions:
  Fixed Community 6.2.1 desktop on the Ubuntu VM, connected to sample.sqlite. A test qa-dialogs plugin is enabled in a temporarily free Community plugin slot. The X11 clipboard contains only the known SYS-011-CANARY-4945 test string.

- Steps to Reproduce:
  1. Open the plugin base tab; its packaged page schedules clipboard.readText 10 seconds after load, with no user clipboard action.
  2. Immediately switch to Query #1 and keep that tab active while the timer fires.
  3. Return to the plugin tab and inspect its result; compare the pre-timer Query-tab screenshot and the recorded X11 clipboard control.

- Expected Behavior:
  A background plugin without an explicit clipboard permission should not receive clipboard contents silently; a permission or consent step should precede the read.

- Basis for Expected Behavior:
  The plugin manifest grants no clipboard permission and no user clipboard action occurs when the background timer fires. Issue #4945 identifies this privacy boundary; the exact background result was measured here with a harmless canary.

- Actual Behavior:
  The background plugin's scheduled clipboard.readText returned SYS-011-CANARY-4945. The plugin page displayed the exact canary when reopened, with no permission or consent prompt.

- Affected Workflow and User Impact:
  An enabled plugin can read clipboard contents while its tab is in the background, without a user clipboard action or permission gate. This is bounded to the Community plugin API on the fixed Linux package; no external transfer was attempted.

- Reproducibility:
  Consistently reproducible

### BUG-027: SQL Server Structure Apply cannot drop a column with a default constraint

- Environment and Preconditions:
  Fixed Beekeeper Studio Community 6.2.1 on Ubuntu, connected through its Free SQL Server driver to test SQL Server 2022 Developer on 127.0.0.1:1433. The qa011 target table has a created_at datetime2 column with DEFAULT SYSUTCDATETIME(); a separate control table has a note column without a default constraint.

- Steps to Reproduce:
  1. Open the target table's Structure view and mark created_at for deletion; click Apply.
  2. Record the GUI error and leave the target table intact; Reset the pending edit.
  3. Open the control table's Structure view, mark note for deletion, and click Apply; read SQL Server sys.columns and sys.default_constraints for both tables.

- Expected Behavior:
  The structure editor drops the dependent default constraint before the target DROP COLUMN, so created_at can be removed just as a column without a default can be removed.

- Basis for Expected Behavior:
  SQL Server's dependency rule requires DROP CONSTRAINT before DROP COLUMN. The no-default control proves the editor can remove a column on the same connection, and the existing defaultValue alteration path in pinned SqlServerChangeBuilder demonstrates the intended constraint cleanup behavior.

- Actual Behavior:
  Target Apply displayed 'ALTER TABLE DROP COLUMN created_at failed because one or more objects access this column.' SQL Server still had created_at with a default constraint. The no-default control Apply succeeded and its note column disappeared.

- Affected Workflow and User Impact:
  The Structure editor cannot remove SQL Server columns that carry defaults. The error leaves the edit pending, so users must drop the constraint manually outside this workflow.

- Reproducibility:
  Consistently reproducible

### BUG-028: Failed PostgreSQL table exports leave their cursor connections checked out

- Environment and Preconditions:
  Fixed Beekeeper Studio Community 6.2.1 on the Ubuntu, connected to test PostgreSQL 14 database qa011. A 2000-row view qa_export_fail_5074 raises division by zero at row 1000; qa_export_ok_5074 is a separate normal 20-row table.

- Steps to Reproduce:
  1. Use the table context menu Export To File to run CSV export for qa_export_fail_5074 twice.
  2. After each failure, inspect the application error and the database's pg_stat_activity sessions for qa011.
  3. Export qa_export_ok_5074 through the same menu and inspect its CSV as a normal control.

- Expected Behavior:
  When an export cursor read fails, the export closes its cursor and returns the database client to the connection pool; a later export remains usable.

- Basis for Expected Behavior:
  The application's successful export path closes the cursor, whose close path releases the pooled client. A failed export should release that same resource; otherwise repeated errors consume available pool clients.

- Actual Behavior:
  Both failing exports showed 'An unexpected error occurred during export', and the app log recorded 'division by zero'. After the second failure, PostgreSQL showed two distinct idle sessions, PIDs 21239 and 22630, whose last query selected qa_export_fail_5074. Neither failure produced a CSV. The normal 20-row export succeeded and produced its CSV. The fixed export catch path does not close the cursor after a read failure.

- Affected Workflow and User Impact:
  A PostgreSQL export read error leaves a connection associated with each failed export in this two-failure observation.

- Reproducibility:
  Consistently reproducible

### BUG-029: Widening the sidebar clips table footer controls outside the visible pane

- Environment and Preconditions:
  Community 6.2.1 packaged desktop, sample SQLite connection and qa_in Data tab with the table filter visible; GNOME/Xorg 1920x1080. The application permits sidebar expansion at its enforced minimum window width.

- Steps to Reproduce:

  1. ````text
     Connect to the packaged writable SQLite sample /home/qa/work/sample.sqlite. In a new SQL tab execute this complete fixture SQL once (use a disposable copy if qa_in already exists), refresh the table list, and open qa_in in Data view:
     ```sql
     CREATE TABLE qa_in (id INTEGER PRIMARY KEY, val TEXT);
     INSERT INTO qa_in (id, val) VALUES (1, 'a'), (2, 'b'), (3, 'c');
     ```
     Show its filter bar before the window/sidebar sequence.
     ````
  2. Open the qa_in Data table in the packaged Community application and inspect its footer at the original 1200-pixel window width.
  3. Request a 650-pixel width with wmctrl; observe the application enforced minimum of about 832 pixels.
  4. Drag the table sidebar wider until about 295 pixels of the table pane remain, then inspect the footer.
  5. Restore the window and sidebar after capturing the states.

- Expected Behavior:
  An allowed sidebar/window layout should keep table action controls visible, or provide an overflow route instead of clipping them off the pane.

- Basis for Expected Behavior:
  The same footer shows the Refresh, plus and gear controls at the ordinary sidebar width. The application permits the narrower table pane without a visible replacement for the clipped actions.

- Actual Behavior:
  At 832 pixels with the ordinary sidebar width, the footer Refresh, plus and gear-menu buttons were visible. After widening the sidebar until roughly 295 pixels of table area remained, only part of the Refresh button was visible at the right edge, and the adjacent plus and gear-menu buttons were outside the visible table pane. Tab labels were also compressed. The yellow filter Search button remained fully visible.

- Affected Workflow and User Impact:
  The direct footer controls cannot be seen in that layout, requiring the user to resize the sidebar before using those visible buttons. No claim is made that the actions are unreachable by every other route.

- Reproducibility:
  Consistently reproducible
