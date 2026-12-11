#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
app_root=/opt/swe-gui/apps/antares
build_root=/var/lib/swe-gui/build/antares
bin_root=/opt/swe-gui/bin
archive="$script_dir/assets/fixed-runtime.tar.gz"
archive_sha=3b45c50edfa9057fb0837738ed11b5889c0dbc13173b4c3b9f37f5cbffda0698
asar_sha=a3b24705402417fa0fa2caa384d6fe303d835d98b6f7a270f4c2c446d816a2b1
pin=fcd7e404ba2611c2b4336d49e1635c5f0a826e8c
stage=""
cleanup_stage() {
  if [[ -n "$stage" ]]; then
    rm -rf -- "$stage"
  fi
}
trap cleanup_stage EXIT

[[ "$(id -u)" == 0 ]] || { echo 'Install as root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'Requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'Requires Ubuntu 22.04' >&2; exit 1; }
[[ -r "$archive" ]] || { echo 'Missing fixed runtime archive' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -

[[ -x /opt/swe-gui/bin/apt-build ]] || { echo 'Missing staged Ubuntu package source' >&2; exit 1; }
/opt/swe-gui/bin/apt-build update -qq
DEBIAN_FRONTEND=noninteractive /opt/swe-gui/bin/apt-build install -y --no-install-recommends \
  ca-certificates python3 libgtk-3-0 libnss3 libnspr4 libasound2 libxss1 \
  libxtst6 libgbm1 libatk-bridge2.0-0 libatspi2.0-0 libx11-xcb1 \
  mysql-server postgresql openssl

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root"
if [[ ! -x "$app_root/antares" ]] || \
   ! printf '%s  %s\n' "$asar_sha" "$app_root/resources/app.asar" | sha256sum --status --check -; then
  stage="$(mktemp -d "$build_root/stage.XXXXXXXX")"
  tar -xzf "$archive" -C "$stage" --strip-components=3 opt/swe-gui/app/
  printf '%s  %s\n' "$asar_sha" "$stage/resources/app.asar" | sha256sum --status --check -
  [[ -x "$stage/antares" ]] || { echo 'Frozen Antares executable missing' >&2; exit 1; }
  cp -a "$stage/." "$app_root/"
  chmod -R a+rX "$app_root"
  cleanup_stage
  stage=""
fi

install -m 0755 "$script_dir/launcher.sh" "$bin_root/antares"
install -d -o qa -g qa -m 0755 /home/qa/work
tar -xzf "$script_dir/assets/sample-data.tar.gz" -C /home/qa/work
chown qa:qa /home/qa/work/sample.sqlite /home/qa/work/sample.sql

# The reference workflows use local MySQL and PostgreSQL; keep both available
# after the blind guest's external network access is sealed.
systemctl enable --now mysql postgresql
systemctl is-active --quiet mysql
systemctl is-active --quiet postgresql
mysqladmin --protocol=socket -u root ping --silent
pg_isready -q -h 127.0.0.1 -p 5432
mysql_password="$(openssl rand -hex 16)"
postgres_password="$(openssl rand -hex 16)"
mysql --protocol=socket -u root <<SQL
CREATE DATABASE IF NOT EXISTS qa_sys029;
CREATE USER IF NOT EXISTS 'qa'@'localhost' IDENTIFIED BY '$mysql_password';
ALTER USER 'qa'@'localhost' IDENTIFIED BY '$mysql_password';
CREATE USER IF NOT EXISTS 'qa'@'127.0.0.1' IDENTIFIED BY '$mysql_password';
ALTER USER 'qa'@'127.0.0.1' IDENTIFIED BY '$mysql_password';
GRANT ALL PRIVILEGES ON qa_sys029.* TO 'qa'@'localhost';
GRANT ALL PRIVILEGES ON qa_sys029.* TO 'qa'@'127.0.0.1';
SQL
if [[ "$(runuser -u postgres -- psql -Atqc "SELECT 1 FROM pg_roles WHERE rolname='qa'" postgres)" == 1 ]]; then
  printf "ALTER ROLE qa WITH LOGIN CREATEDB PASSWORD '%s';\n" "$postgres_password" |
    runuser -u postgres -- psql -v ON_ERROR_STOP=1 postgres
else
  printf "CREATE ROLE qa WITH LOGIN CREATEDB PASSWORD '%s';\n" "$postgres_password" |
    runuser -u postgres -- psql -v ON_ERROR_STOP=1 postgres
fi
if [[ "$(runuser -u postgres -- psql -Atqc "SELECT 1 FROM pg_database WHERE datname='qa_sys029'" postgres)" != 1 ]]; then
  runuser -u postgres -- createdb --owner=qa qa_sys029
fi
install -o qa -g qa -m 0600 /dev/null /home/qa/work/backend-connections.json
printf '{"mysql":{"host":"127.0.0.1","port":3306,"database":"qa_sys029","user":"qa","password":"%s"},"postgresql":{"host":"127.0.0.1","port":5432,"database":"qa_sys029","user":"qa","password":"%s"}}\n' \
  "$mysql_password" "$postgres_password" > /home/qa/work/backend-connections.json
chown qa:qa /home/qa/work/backend-connections.json
chmod 0600 /home/qa/work/backend-connections.json

python3 - "$app_root/install-receipt.json" "$archive_sha" "$asar_sha" "$pin" <<'PY'
import datetime
import json
from pathlib import Path
import subprocess
import sys

path, archive_sha, asar_sha, pin = sys.argv[1:]
receipt = {
    "app": "antares",
    "build_result": "success",
    "source_commit": pin,
    "version": "0.7.34",
    "installed_at_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
    "runtime_archive_sha256": archive_sha,
    "app_asar_sha256": asar_sha,
    "executable": "/opt/swe-gui/apps/antares/antares",
    "entrypoint": "/opt/swe-gui/bin/antares",
    "mysql_server_version": subprocess.check_output(
        ["mysql", "--protocol=socket", "-u", "root", "-Nse", "SELECT VERSION()"], text=True
    ).strip(),
    "postgres_server_version": subprocess.check_output(
        ["runuser", "-u", "postgres", "--", "psql", "-Atqc", "SHOW server_version", "postgres"],
        text=True,
    ).strip(),
}
Path(path).write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
PY
chmod 0644 "$app_root/install-receipt.json"
