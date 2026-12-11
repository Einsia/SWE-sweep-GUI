# Bug QA Report

## Basic Information

- Software Under Test: pgModeler Community
- Software Version: 2.1.0-alpha; pinned commit a6104f0740cfbecf1c53833a4356959b7cb57c67
- Shared Test Environment: Ubuntu 22.04.3 x86_64, Xorg :0 at 1920x1080, installed pinned Community build. Actual checks used its GUI, pgmodeler-cli and Schema Editor. BUG-002 also used a test PostgreSQL 14.24 server.
- Test Scope: Each entry states its exact fixed-program action, comparison and limits. Disposable local models were used unless stated otherwise; unqualified observations and tested negatives are outside this positive report.
- Reproduction Fixtures: The named DBM models used for BUG-002 through BUG-009 are not included in this package. Their relevant structure is described in each report; exact replay requires reconstructing or obtaining the original model. Use disposable copies for edits.

## Bug List

### BUG-001: Saving a connection retains its password as literal text in connections.conf

- Environment and Preconditions:
  Open Configure > Connections in pgModeler Community. Use a disposable connection alias `SYS012_probe`, database `qa_probe_db`, host `127.0.0.1`, user `qa_probe_user`, and a unique synthetic password. A second alias `SYS012_control` has the same nonsecret fields and no password. The test does not require a running PostgreSQL server.
- Steps to Reproduce:
  1. Add `SYS012_probe` in the Connections form, enter the stated fields and synthetic password, and click Apply.
  2. Add `SYS012_control` without a password and click Apply.
  3. Inspect the generated `~/.config/pgmodeler-2.0/connections.conf` for both aliases and the saved password attribute. Use only a disposable password.
- Expected Behavior:
  The saved connection retains its settings without storing the password as the literal input text. The later repair uses an encoded `pgm-enc1` value and restricts the file to its owner.
- Basis for Expected Behavior:
  The project's earlier connection code explicitly acknowledged that passwords remained plain text in the configuration file (commit `a01ab83c4568a80162a4aaf1a5151ea8b13ebbab`, an ancestor of this pin). Its later storage repair (commit `df01f04658ae0f1d6deef3700794bb02e27e4a22`, after this pin) describes encoded password storage and owner-only file mode. This basis concerns literal storage, not the strength of the later encoding.
- Actual Behavior:
  Both GUI saves succeeded. The `SYS012_probe` entry in `connections.conf` contained the exact synthetic password as a literal `password` attribute; the file mode was 0644. The password-free `SYS012_control` entry was present as a normal save control. The parent `.config` directory was owner-only at inspection, so the file mode alone does not establish another local user's access.
- Affected Workflow and User Impact:
  Saving a password-bearing connection leaves its credential readable to anyone who can access that profile's configuration file. No external access or server authentication was tested.
- Reproducibility:
  Consistently reproducible

### BUG-002: Default-name table duplication drops its trigger and retains a conflicting primary-key name

- Environment and Preconditions:
  Open `pgmodeler-demo-original.dbm` in pinned pgModeler Community. Its `schema_a.table_h` has four columns, `dummy_trigger` and primary key `table_h_pk`. Use a disposable copy and two fresh PostgreSQL 14 databases for the target/control execution.
- Steps to Reproduce:
  1. In Design, select `schema_a.table_h` and Duplicate (`Ctrl+D`). At the name prompt, choose Ignore to accept default `table_h_cp`; for a child-name prompt, choose "Always use the default" and Ignore.
  2. Save As `duplicate-probe.dbm`. Compare source and copied table trigger references and primary-key names in that GUI-saved model.
  3. Export the saved model with pinned `pgmodeler-cli -ef -if duplicate-probe.dbm -of duplicate-name-probe.sql`; export the unmodified demo model with the same command as control.
  4. Remove only the convenience `CREATE DATABASE demodb;` statement from each script, then run the remaining full SQL with `psql -X -v ON_ERROR_STOP=1` in separate fresh PostgreSQL 14 databases.
- Expected Behavior:
  The duplicate retains the source trigger with its table reference updated and receives a nonconflicting primary-key index name; its generated SQL completes as the unmodified model's control script does.
- Basis for Expected Behavior:
  The later repair commit `f39028a95e9a811f3c964c181da197397c2c61c6` explains that the final `_cp` name must be assigned before child-object XML is generated. Issue #1994 identifies copied constraint/index name collisions. PostgreSQL index relations require unique names within a schema; target and original-model execution provide a matched control on this pin. These sources and observations support two consequences of one duplication action, without proving a shared source-code cause.
- Actual Behavior:
  The GUI created `table_h_cp` with four columns and a primary key, but the GUI-saved duplicate has no trigger referring to `schema_a.table_h_cp`; the source retains `dummy_trigger`. The duplicate is visible without a trigger. Both tables declare `CONSTRAINT table_h_pk PRIMARY KEY (id_h)` in the saved model and exported SQL. The target SQL stopped at the copied table, line 246, with `ERROR: relation "table_h_pk" already exists` (psql exit 3); the unmodified-model control completed in a separate fresh database (exit 0).
- Affected Workflow and User Impact:
  Default-name duplication silently omits a trigger from the copied model and gives the copy a primary-key name that prevents the generated database script from completing. The two observations share the same duplicated model and action; they are one report here without claiming one root cause.
- Reproducibility:
  Consistently reproducible

### BUG-003: FK index name pattern drops the source-column placeholder for a single-key relationship

- Environment and Preconditions:
  Open a disposable copy of `pgmodeler-demo-original.dbm` in pgModeler Community. Its `table_a_has_many_table_d` relationship references `public.table_a` and receives into `schema_a.table_d`; the referenced key has one column. No database connection is needed.
- Steps to Reproduce:
  1. Open `table_a_has_many_table_d` properties and select Settings.
  2. Set Index type to `btree` and FK Index name to `ix_fk_{dt}_{sc}`; click Apply.
  3. Save As `fk-index-pattern-probe.dbm`.
  4. Open `schema_a.table_d` properties, inspect Indexes, and open the generated index's General and Elements tabs.
- Expected Behavior:
  The accepted `{sc}` placeholder resolves to the source key column component, so the generated index name does not end after `ix_fk_table_d_`.
- Basis for Expected Behavior:
  The relationship Settings editor highlights `{sc}` as a recognized name-pattern token. Issue #2044 describes the same single-column FK index workflow and expects that token to resolve to the first column name. The generated index itself identifies `id_a_table_a` as its indexed element.
- Actual Behavior:
  The GUI created a protected btree index named exactly `ix_fk_table_d_`, leaving the `{sc}` component empty. Its Elements tab lists `id_a_table_a`. In the same name, `{dt}` resolved to `table_d`, so pattern application and index creation succeeded while this one token expanded to nothing.
- Affected Workflow and User Impact:
  A model author using the documented pattern cannot include the source-column component in a generated FK index name, producing a less specific name in the model. No PostgreSQL export or database-side index was established by this check.
- Reproducibility:
  Consistently reproducible

### BUG-004: Editing an unrelated relationship removes two composite-FK relationship objects

- Environment and Preconditions:
  Copy issue #2063's attached `relfk-composite-fk-bug-repro.dbm.txt` to a disposable `.dbm` model and open it in pgModeler Community. It has `rel_schedule_teachers` and `rel_schedule_rooms` visual FK relationships backed by composite foreign keys whose `school_uuid` column comes from `schools_has_many_teachers` and `schools_has_many_rooms`. The unrelated `change_my_src_required_to_trigger_bug` relationship initially has Source required disabled. No database server is needed.
- Steps to Reproduce:
  1. Open the model and confirm Relationship (5), including both `rel_schedule_*` lines.
  2. Open `change_my_src_required_to_trigger_bug` properties, enable Source required, and click Apply.
  3. Inspect the relationship count and the two visual FK lines. Save the disposable model as `relfk-composite-repro.dbm`; at the model-validation warning, choose Save anyway, as in the recorded check.
  4. Compare the saved model's relationship elements and foreign-key constraints with the original fixture.
- Expected Behavior:
  Changing the unrelated relationship preserves both composite-FK visual relationships and their saved model elements.
- Basis for Expected Behavior:
  The editor's action changes the selected relationship's Source required property. Issue #2063 supplies this exact fixture and describes the other two relationships as independent visual representations of still-present composite FK constraints. No action in these steps deletes those constraints or relationships.
- Actual Behavior:
  Immediately after Apply, the GUI's Relationship count fell from 5 to 3 and both `rel_schedule_*` lines disappeared. The GUI-saved XML contains the requested unrelated `src-required="true"` change and both composite FK constraints, but neither `rel_schedule_teachers` nor `rel_schedule_rooms` relationship element. The two school relationships remain. The deletion was visible before choosing Save anyway.
- Affected Workflow and User Impact:
  A model author editing one relationship silently loses two other FK relationship objects from the diagram and saved model, obscuring their links despite the retained constraints. No database export or server behavior was checked.
- Reproducibility:
  Consistently reproducible

### BUG-005: GIN index expression with an operator class gains invalid extra parentheses in exported SQL

- Environment and Preconditions:
  Use a disposable model in the pinned pgModeler Community GUI with `public.new_table.search_text` declared as `text`. No PostgreSQL server or `pg_trgm` extension was run. Export SQL with the pinned `pgmodeler-cli` for PostgreSQL 16.
- Steps to Reproduce:
  1. Add a GIN index named `ix_search_text` to `public.new_table`.
  2. In Index Elements, add an Expression element with the exact value `search_text gin_trgm_ops`, then apply it. Validate and save the model as `gin-expression-valid.dbm`.
  3. Run the pinned CLI export with `-ef -pv 16.0` and inspect `gin-expression-valid.sql` at `CREATE INDEX ix_search_text`.
- Expected Behavior:
  The index item is `search_text gin_trgm_ops`, without parentheses around the column and operator class together.
- Basis for Expected Behavior:
  Issue #2021 supplies this exact expression, a PostgreSQL syntax error at `gin_trgm_ops` for the parenthesized output, and the unwrapped SQL expected for a column operator class. The operator class follows the indexed column, outside expression parentheses.
- Actual Behavior:
  The GUI saved the exact element text in the model. The pinned CLI exited zero and exported `CREATE INDEX ix_search_text ... USING gin ((search_text gin_trgm_ops))`: one pair delimits the index list and a second pair encloses the entire item. The saved model also retained the `search_text text` column; model validation and export succeeded.
- Affected Workflow and User Impact:
  Exported DDL for this GIN operator-class index contains the malformed item described in the source issue and requires correction before use. This check establishes generated SQL, not database execution.
- Reproducibility:
  Consistently reproducible

### BUG-006: Exporting a PG15 unique constraint for PG14 silently drops NULLS NOT DISTINCT

- Environment and Preconditions:
  Use the pinned pgModeler Community CLI on Ubuntu 22.04.3. The recorded `nulls-not-distinct.dbm` is a copy of the demo model with `nulls-not-distinct="true"` set on the existing `public.table_a.table_a_uq` unique constraint over nullable `name`. Use that same input for both PostgreSQL version exports. No database server is needed.
- Steps to Reproduce:
  1. Run `pgmodeler-cli -ef -if nulls-not-distinct.dbm -of nulls-not-distinct-pg15.sql -pv 15.0` and inspect `table_a_uq`.
  2. Run `pgmodeler-cli -ef -if nulls-not-distinct.dbm -of nulls-not-distinct-pg14.sql -pv 14.0` and inspect the same constraint and the command result.
- Expected Behavior:
  The PG14 export reports an incompatibility and fails instead of silently changing the model's unique constraint semantics; the PG15 export retains `NULLS NOT DISTINCT`.
- Basis for Expected Behavior:
  Issue #2007 identifies `NULLS NOT DISTINCT` as a PostgreSQL 15 feature and explicitly expects an error when an older version is selected. The constraint's setting means null values compare as non-distinct for uniqueness; ordinary `UNIQUE` has different null behavior.
- Actual Behavior:
  Both CLI exports exited successfully. PG15 SQL contains `CONSTRAINT table_a_uq UNIQUE NULLS NOT DISTINCT (name)`, while PG14 SQL contains `CONSTRAINT table_a_uq UNIQUE (name)` with no compatibility error. The input model still has `nulls-not-distinct="true"`. The files otherwise differ only in their PostgreSQL version header and that constraint line.
- Affected Workflow and User Impact:
  A model author targeting PG14 can receive a successful script that allows multiple nulls where the model requested nulls to be treated as equal, silently changing a data integrity rule. This check covers generated SQL; no database execution was performed.
- Reproducibility:
  Consistently reproducible

### BUG-007: Renaming a schema leaves nested custom-type references stale and saves an unloadable model

- Environment and Preconditions:
  In the pinned pgModeler Community GUI, open a disposable copy of `issue-1970-nested-model.dbm`. It contains schema `test`, composite types `UserType1` and `UserType2`, and a `UserType2` attribute whose type is `test."UserType1"`. The recorded fixture came from the XML model embedded in issue #1983 and loaded and exported successfully before the change.
- Steps to Reproduce:
  1. In Model objects, expand Schema and open `test` properties.
  2. Rename the schema to `test_new` and click Apply.
  3. Save As `issue-1970-renamed.dbm`; reopen that saved file in the GUI.
  4. Compare its `UserType2` attribute type with the new schema name, and run the pinned CLI SQL export on the saved file. Export the unchanged input model as a control.
- Expected Behavior:
  The nested type reference updates to `test_new."UserType1"`, and the renamed model remains loadable and exportable.
- Basis for Expected Behavior:
  Issue #1970 describes this exact schema-rename case and expects references to remain in sync. The unchanged model's successful GUI load and CLI export establish that the original nested type was valid.
- Actual Behavior:
  The GUI-saved XML moved `UserType1` and `UserType2` under `test_new` but left `UserType2`'s attribute at `test."UserType1"`. Reopening the saved file displayed a model-load error. The pinned CLI aborted with `RefUserTypeInexistsModel` at the saved model's line 47. The unchanged input exported SQL successfully.
- Affected Workflow and User Impact:
  Renaming a schema containing nested custom types can persist a model that cannot be reopened without repairing the stale type reference. No PostgreSQL server operation was needed for this observation.
- Reproducibility:
  Consistently reproducible

### BUG-008: Reopening a model loses the custom color of a composite-FK relationship

- Environment and Preconditions:
  Use the pinned pgModeler Community GUI with a disposable copy of `relfk-composite-fk-bug-repro.dbm.txt` renamed to `.dbm`. The model has five relationships, including `rel_schedule_teachers` (`relfk`) and `change_my_src_required_to_trigger_bug` (`rel1n`). Both relationships are visible when the source model loads. No database server is needed.
- Steps to Reproduce:
  1. Open the model, open `rel_schedule_teachers` properties, enable Custom line color and select `#ff3300`. Click Apply and Save As a new `.dbm` file.
  2. Confirm the saved XML contains `custom-color="#ff3300"` for `rel_schedule_teachers` and the displayed line is red-orange. Close the model with `Ctrl+W` and reopen that saved file.
  3. For a control in the same model, give the ordinary `change_my_src_required_to_trigger_bug` relationship color `#00aaee`, Save As, close and reopen it. Compare that line with the composite-FK relationship.
- Expected Behavior:
  A GUI-saved custom line color remains visible after reopening the model for both relationship types.
- Basis for Expected Behavior:
  The GUI exposes Custom line color for `rel_schedule_teachers` and writes the selected value into the saved model. The ordinary relationship control preserves its saved color through the same close/reopen route. Commit `d8207bc6686f93a90a4543b9d37e9e6e521a0209` describes loss of customization when composite-FK relationships are recreated during loading.
- Actual Behavior:
  Before closing, `rel_schedule_teachers` was red-orange and its GUI-saved XML contained `custom-color="#ff3300"`. After reopening that exact file, the relationship still existed but was gray. The ordinary `rel1n` control's GUI-saved XML contained `custom-color="#00aaee"`, and its line remained cyan after reopening.
- Affected Workflow and User Impact:
  Model authors lose a saved visual distinction on composite-FK relationships whenever they reopen the model. This check establishes color loss while the relationship remains.
- Reproducibility:
  Consistently reproducible

### BUG-009: A single-column child primary key is ignored when inferring FK cardinality

- Environment and Preconditions:
  Use the pinned pgModeler Community 2.1.0-alpha GUI with two small disposable models `issue-1942-pk-only.dbm` and `issue-1942-pk-plus-uq.dbm`. Both models contain `public.parent(parent_id PK)` and `public.child(parent_id PK/FK, local_id)` with the same manual `rel_child_parent` relationship. The target has no redundant UNIQUE constraint; the control adds a single-column UNIQUE over `parent_id`. No database connection or SQL export is needed.
- Steps to Reproduce:
  1. Open the target `issue-1942-pk-only.dbm` in a fresh GUI window and inspect the `rel_child_parent` endpoints and child constraints.
  2. Open the control `issue-1942-pk-plus-uq.dbm` in another fresh GUI window and inspect the same relationship and constraints.
  3. Compare the child-side endpoint markers in the target and control GUI windows.
- Expected Behavior:
  A primary key is unique by definition. When the child FK is the child primary key, the relationship should be inferred as to-one (0..1 on the child side) without requiring a duplicate UNIQUE constraint. A UNIQUE constraint that is a subset of the FK should produce the same to-one cardinality.
- Basis for Expected Behavior:
  Issue #1942's complete body states both rules: a primary key should count as a UNIQUE key, and a relationship is to-one when a UNIQUE key (including the primary key) is a subset of the FK columns. The issue's reported 1:N versus 1:1 endpoint distinction is the direct oracle for this bounded comparison.
- Actual Behavior:
  In the target, the GUI displayed the same manual FK relationship but inferred parent 1 to child 0..N (parent-side double bars; child-side circle plus crowfoot), even though `child.parent_id` is marked PK/FK and no redundant UNIQUE is present. In the control, adding the redundant `child_parent_id_uq` changed the child-side marker to circle plus bar (0..1), yielding 1:1.
- Affected Workflow and User Impact:
  Users modeling an identifying one-to-zero-or-one relationship must add redundant UNIQUE metadata to obtain the correct diagram cardinality; the model's existing primary-key uniqueness is ignored by this inference path. This finding is bounded to the fixed Community build and the supplied small single-column-PK fixtures.
- Reproducibility:
  Consistently reproducible

### BUG-010: SQL export creates a UUID-default table before its required uuid-ossp extension

- Environment and Preconditions:
  Use the pinned Community pgmodeler-cli on the two disposable issue-1818 model fixtures. Both declare uuid-ossp and a UUID column; the target default calls uuid_generate_v4(), while the control calls PostgreSQL's built-in gen_random_uuid(). No server connection is needed.
- Steps to Reproduce:
  1. Export issue-1818-extension-order-control.dbm and issue-1818-extension-order-target.dbm to separate SQL files with pgmodeler-cli -ef -pv 16.0.
  2. In each output, locate CREATE TABLE public.uuid_default_probe and CREATE EXTENSION "uuid-ossp".
  3. Compare the order and the target table's UUID default expression.
- Expected Behavior:
  The extension must be created before the table whose default calls uuid_generate_v4(), so running the exported SQL against a clean database can resolve that function.
- Basis for Expected Behavior:
  Issue #1818 reports this dependency order. uuid_generate_v4() is supplied by uuid-ossp, and PostgreSQL resolves a DEFAULT expression when CREATE TABLE runs; the built-in-function control does not depend on that extension.
- Actual Behavior:
  Both fixed CLI exports exited 0. The target SQL placed CREATE TABLE with DEFAULT uuid_generate_v4() before CREATE EXTENSION "uuid-ossp". The control exported without an extension-dependent default. This test inspected generated SQL; it did not execute the target against PostgreSQL.
- Affected Workflow and User Impact:
  A clean database executing the generated target script can fail at table creation because its default function is not yet installed. The observation is limited to fixed-pin CLI SQL order, without server execution.
- Reproducibility:
  Consistently reproducible

### BUG-011: Edit table data omits a newly added column after an initial row was saved

- Environment and Preconditions:
  Open a disposable local model in the pinned Community GUI. Its table starts with tablename_guid and second_value columns. Use Edit table data to save one initial-data row; no PostgreSQL server is needed.
- Steps to Reproduce:
  1. Enter and save one row in Edit table data while the table has two columns.
  2. Open Table properties, add third_value of type smallint, and click Apply.
  3. Reopen Edit table data and compare its headers with Table properties; save the model separately and inspect its initial-data header.
- Expected Behavior:
  The initial-data editor should expose the table's current third_value column while retaining the existing row, allowing the user to populate the new field.
- Basis for Expected Behavior:
  Issue #1731 describes the stale Edit data columns after a table attribute is added. The GUI table properties and saved model establish that third_value is a real current table column.
- Actual Behavior:
  After Apply, Table properties showed three columns, but reopened Edit table data still showed only the two original columns and the saved row. The GUI-saved DBM contained third_value in the table while its initial-data header still named only tablename_guid and second_value.
- Affected Workflow and User Impact:
  A model author cannot populate the added field through the local initial-data editor after rows already exist. This check did not test database data or SQL execution.
- Reproducibility:
  Consistently reproducible

### BUG-012: Activating a distant model layer leaves its table outside the scrollable scene

- Environment and Preconditions:
  Use matched two-table, two-layer local models in the pinned Community GUI. near_table is on Default layer near the origin; far_table is on Far layer at x=5000,y=3000. The target opens with only Default active, while the control opens with both layers active. Both allow the GUI to compute scene bounds.
- Steps to Reproduce:
  1. Open the control and drag both canvas scrollbars to their far ends; verify far_table is reachable.
  2. Open the target with only Default active, then activate Far in the Layers panel.
  3. Drag both target scrollbars to their far ends and look for far_table.
- Expected Behavior:
  Changing active layers should recompute scene bounds so a newly visible distant object is reachable. The later scene-size repair commit b299ab6d describes that behavior; commit 16612bf reverts it before the tested pin.
- Basis for Expected Behavior:
  The source commit explicitly requires ModelWidget scene-size adjustment whenever active layers change via LayoutConfigWidget. The matched startup-active control demonstrates that the same distant table is reachable when scene bounds include its layer at load.
- Actual Behavior:
  The control showed far_table near the bottom right after scrolling. In the target, the scrollbars stayed sized for the near-only scene after Far was activated; at their maximum positions, only near_table appeared and far_table remained unreachable.
- Affected Workflow and User Impact:
  A user activating a layer can be unable to navigate to its distant objects until the model is reopened with that layer already active. This is a bounded two-table GUI observation.
- Reproducibility:
  Consistently reproducible

### BUG-013: Connect FK to PK columns mode misses both columns of a self-referencing FK

- Environment and Preconditions:
  Open the disposable event_log model in the pinned Community GUI. It has uid as PK and id_op as a self-referencing FK to uid; pinned CLI also loads and exports the same model.
- Steps to Reproduce:
  1. Open Configure > Relationships and choose Connect FK to PK columns.
  2. Return to Design and inspect the self-relationship endpoints relative to the visible id_op and uid rows.
  3. Compare the line placement with the mode's stated column-to-column purpose.
- Expected Behavior:
  In Connect FK to PK columns mode, the self-reference line should connect the visible id_op FK and uid PK rows of event_log.
- Basis for Expected Behavior:
  The setting names FK and PK columns as its endpoints, and issue #1950 reports this specific self-FK exception. The model's FK and PK row memberships are visible in the fixed GUI.
- Actual Behavior:
  The self-relationship line ran from a point above the table to its right border, away from both id_op and uid rows. The table fields and 0:1/0:n relationship labels remained visible.
- Affected Workflow and User Impact:
  The diagram does not visually identify the two participating columns for a self-reference in this mode. The result is limited to one simple self-FK model.
- Reproducibility:
  Consistently reproducible

### BUG-014: Schema Editor validation hangs on a stray closing bracket in a percent-set value

- Environment and Preconditions:
  Use the pinned pgmodeler-se Schema Editor and two otherwise matched local template files. The valid control contains %set {x} a b; the target contains %set {x} a ] b. Open each in a separate editor process.
- Steps to Reproduce:
  1. Validate the control template and observe the normal result dialog.
  2. Validate the target template and watch for a syntax result while checking the editor process state for a bounded 26 seconds.
  3. If the target remains busy, terminate only its isolated process after recording the observation.
- Expected Behavior:
  An invalid closing bracket in a %set value should produce a syntax error and return control, rather than keep parsing indefinitely.
- Basis for Expected Behavior:
  The later repair commit 68d8ba09 describes the exact '%set {x} a ] b' input: getWord() returned an empty token without advancing, and the corrected parser raises InvalidSyntax.
- Actual Behavior:
  The control displayed 'No lexical or syntactical errors found.' The target showed no result dialog after 26 seconds; its process remained in R state and accumulated 12 CPU seconds. The isolated target process was then terminated.
- Affected Workflow and User Impact:
  A malformed schema template can make Schema Editor validation unresponsive and require process termination.
- Reproducibility:
  Consistently reproducible

### BUG-015: A long model path clips the load-error message inside its dialog

- Environment and Preconditions:
  At 1920x1080, start the pinned Community GUI with a deliberately missing .dbm at a nested path made of three 108-112-character components. Use another missing .dbm at a short path as a control; cancel startup restoration while retaining temporary models.
- Steps to Reproduce:
  1. Launch with the short missing path and read the full Error dialog without choosing Fix model.
  2. Launch with the long missing path and compare the Error dialog width and visible message text.
  3. Dismiss both dialogs with Cancel.
- Expected Behavior:
  The missing-file error is expected, but its dialog should size or wrap to keep the complete path and explanatory text readable.
- Basis for Expected Behavior:
  The later Messagebox repair commit acb64b95 describes a dialog that could be smaller than its wrapped message; the short-path control shows the complete text in the same fixed GUI.
- Actual Behavior:
  The short-path message was complete. The long-path dialog retained approximately the same 530-pixel width and clipped the path at its right edge and explanatory text below the message area. Stack trace, Fix model and Cancel buttons remained visible.
- Affected Workflow and User Impact:
  When a model fails to load from a long path, the user cannot read the full diagnostic path and recovery explanation. This check does not claim the missing-file error itself is a defect.
- Reproducibility:
  Consistently reproducible

### BUG-016: Fix Model doubles a legacy materialized-view definition terminator in the saved DBM

- Environment and Preconditions:
  Use pinned pgmodeler-cli --fix-model with a disposable pgmodeler-ver=1.0.5 DBM containing one materialized view and one legacy expression reference whose definition is SELECT 1 AS id;. Compare a 2.1.0-alpha control with a modern single-semicolon definition.
- Steps to Reproduce:
  1. Run --fix-model on the legacy target and modern control, writing separate output DBM files.
  2. Inspect the materialized-view definition element in each output and compare it with its input.
  3. Open the fixed legacy model in the pinned GUI Source view and export SQL to check whether the extra terminator propagates.
- Expected Behavior:
  Model repair should preserve a single SQL terminator in the stored view definition rather than add another during legacy conversion.
- Basis for Expected Behavior:
  Issue #1864 reports added semicolons during Fix Model migration. The matched modern-definition control retains one terminator under the same command, so the extra terminator is specific to the legacy conversion path.
- Actual Behavior:
  The fixed CLI changed the legacy saved DBM definition from SELECT 1 AS id; to SELECT 1 AS id;; while the modern control retained one semicolon. The GUI Source view and exported SQL normalized this to a single semicolon; the observed defect is the persistent DBM definition mutation only.
- Affected Workflow and User Impact:
  Legacy-model repair leaves a changed materialized-view definition in the saved model, potentially confusing later inspection or editing. This run did not show malformed generated SQL or a database execution failure.
- Reproducibility:
  Consistently reproducible
