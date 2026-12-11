# SQLectron fixed runtime

Source commit: `5893714299c1e91aae0185f965223d80377558e9`. Application version: `1.39.0`.

`install.sh` installs it under `/opt/swe-gui/apps/sqlectron`, creates `/opt/swe-gui/bin/sqlectron`, and records the installed identity. `assets/sample-database.bin` is an immutable SQLite input. On first launch, the launcher copies it to `~/.swe-sweep-gui-sqlectron/work/sample.sqlite` so the ordinary desktop user can run CREATE and UPDATE queries without changing the original. Delete the working copy before the next launch to reset it.

The installer also starts local PostgreSQL 14 and MariaDB 10.6 with the neutral
`qa_sys028` database. Both contain `items(name, quantity)` with `paper, 12`.
In Sqlectron, create a PostgreSQL or MariaDB connection to `127.0.0.1` on port
`5432` or `3306` respectively, database `qa_sys028`, user `qa`, password `qa`.
These are local fixture credentials, not an external service. The sealed agent
can reach only these two local database ports and the existing model relay;
external network access stays blocked. The offline manuals are incomplete;
see the archive's provenance file.
