# DB Browser for SQLite runtime

`install.sh` uses the bundled runtime from source commit `ff830e7` and installs it under `/opt/swe-gui/apps/sqlitebrowser`. `verify-runtime.py` verifies the archive digest, member paths and types, source identity, executable and launcher before extraction. The installer checks executable hashes and linked Qt and SQLite versions, then writes an installation record.


`manuals.tar.gz` contains the offline manual and is installed at `/opt/swe-gui/manuals/sqlitebrowser`. Work in `/home/qa/work` and write the report to `/home/qa/output/qa_report.html`.
