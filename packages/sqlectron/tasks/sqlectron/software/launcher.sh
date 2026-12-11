#!/usr/bin/env bash
set -Eeuo pipefail

app_root=/opt/swe-gui/apps/sqlectron
export SQLECTRON_HOME="${HOME:-/home/qa}/.swe-sweep-gui-sqlectron"
install -d -m 0700 "$SQLECTRON_HOME" "$SQLECTRON_HOME/work"
database="$SQLECTRON_HOME/work/sample.sqlite"
if [[ ! -f "$database" ]]; then
  install -m 0600 /opt/swe-gui/materials/sample.sqlite "$database"
fi
if [[ ! -f "$SQLECTRON_HOME/sqlectron.json" ]]; then
  python3 - "$SQLECTRON_HOME/sqlectron.json" "$database" <<'PY'
import json
from pathlib import Path
import sys

path, database = map(Path, sys.argv[1:])
if not database.is_file():
    raise SystemExit("Missing sample SQLite database")
settings = {
    "servers": [{"id": "4049d963-e198-489f-a0d8-a083f0a57102", "name": "Sample SQLite (working copy)",
                 "client": "sqlite", "ssl": False, "host": None, "socketPath": None,
                 "user": None, "password": None, "database": str(database),
                 "schema": None, "encrypted": True}],
    "zoomFactor": 1, "limitQueryDefaultSelectTop": 100,
    "enabledAutoComplete": True, "enabledLiveAutoComplete": False,
    "queries": {}, "enabledDarkTheme": False, "disabledOpenAnimation": True,
    "csvDelimiter": ",", "connectionsAsList": False,
}
path.write_text(json.dumps(settings, indent=2) + "\n", encoding="utf-8")
PY
fi
exec "$app_root/sqlectron" --disable-gpu "$@"
