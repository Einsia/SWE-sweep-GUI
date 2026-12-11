#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

app=sqlectron
pin=5893714299c1e91aae0185f965223d80377558e9
version=1.39.0
archive_sha=987c21b43a79ba0d5239bac53e76eaad791ce3c96e808c84b954d0fc801e4dcd
sample_sha=d5656a54a0405c13590846539fe22189f0255936caf724e979be48ee85e847af
asar_sha=ba09a8435b189b25a0561d67d0621f5dccf9cb06ef9daf7a9d0eb9206587b000
script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
build_root=/var/lib/swe-gui/build/sqlectron
app_root=/opt/swe-gui/apps/sqlectron
bin_root=/opt/swe-gui/bin
materials=/opt/swe-gui/materials
manual_root=/opt/swe-gui/manuals/sqlectron

[[ $(id -u) -eq 0 ]] || { echo 'Install as root' >&2; exit 1; }
[[ $(uname -m) == x86_64 ]] || { echo 'Requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ $ID == ubuntu && $VERSION_ID == 22.04 ]] || { echo 'Requires Ubuntu 22.04' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$script_dir/assets/fixed-runtime.tar.gz" | sha256sum -c -
printf '%s  %s\n' "$sample_sha" "$script_dir/assets/sample-database.bin" | sha256sum -c -

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root" "$materials" "$manual_root"

apt_ubuntu() {
  apt-get -o Dir::Etc::sourcelist=/etc/apt/sources.list -o Dir::Etc::sourceparts=- "$@"
}
apt_ubuntu update -qq
DEBIAN_FRONTEND=noninteractive apt_ubuntu install -y --no-install-recommends \
  ca-certificates libgtk-3-0 libnss3 libnspr4 libasound2 libxss1 libxtst6 \
  libgbm1 libatk-bridge2.0-0 libatspi2.0-0 libx11-xcb1 python3 \
  postgresql-14 postgresql-client-14 mariadb-server mariadb-client

pg_config --version | grep -Eq '^PostgreSQL 14\.'
mariadb --version | grep -Eq 'Distrib 10\.6\.'
systemctl enable --now postgresql mariadb
if ! pg_ctlcluster 14 main status >/dev/null 2>&1; then
  pg_ctlcluster 14 main start
fi
pg_isready -h 127.0.0.1 -p 5432
mariadb-admin ping --silent

runuser -u postgres -- psql -v ON_ERROR_STOP=1 <<'SQL'
CREATE ROLE qa LOGIN PASSWORD 'qa';
CREATE DATABASE qa_sys028 OWNER qa;
SQL
runuser -u postgres -- psql -v ON_ERROR_STOP=1 -d qa_sys028 <<'SQL'
CREATE TABLE public.items (name text, quantity integer);
INSERT INTO public.items VALUES ('paper', 12);
GRANT USAGE, CREATE ON SCHEMA public TO qa;
GRANT ALL ON TABLE public.items TO qa;
SQL
mariadb <<'SQL'
CREATE DATABASE qa_sys028;
CREATE USER 'qa'@'127.0.0.1' IDENTIFIED BY 'qa';
GRANT ALL PRIVILEGES ON qa_sys028.* TO 'qa'@'127.0.0.1';
CREATE TABLE qa_sys028.items (name varchar(100), quantity integer);
INSERT INTO qa_sys028.items VALUES ('paper', 12);
SQL
PGPASSWORD=qa psql -h 127.0.0.1 -U qa -d qa_sys028 -Atqc 'SELECT name, quantity FROM items' | grep -Fx 'paper|12'
MYSQL_PWD=qa mariadb -h 127.0.0.1 -u qa -N qa_sys028 -e 'SELECT name, quantity FROM items' | grep -Eq '^paper[[:space:]]+12$'

tar -xzf "$script_dir/assets/fixed-runtime.tar.gz" -C "$app_root" \
  --strip-components=3 opt/swe-gui/app/
printf '%s  %s\n' "$asar_sha" "$app_root/resources/app.asar" | sha256sum -c -
test -x "$app_root/sqlectron" && test -x "$app_root/sqlectron-bin"
install -m 0755 "$script_dir/launcher.sh" "$bin_root/sqlectron"
install -m 0644 "$script_dir/assets/sample-database.bin" "$materials/sample.sqlite"
tar -xzf "$script_dir/manuals.tar.gz" -C "$manual_root"

python3 - "$app_root/install-receipt.json" "$pin" "$version" "$archive_sha" "$asar_sha" <<'PY'
from datetime import datetime, timezone
import json
from pathlib import Path
import sys

path = Path(sys.argv[1])
receipt = {
    "app": "sqlectron", "build_result": "success", "source_commit": sys.argv[2],
    "version": sys.argv[3], "runtime_archive_sha256": sys.argv[4],
    "app_asar_sha256": sys.argv[5], "installed_at": datetime.now(timezone.utc).isoformat(),
    "database_services": {"postgresql": "14", "mariadb": "10.6"},
    "build_identity": "fixed public runtime from accepted build bundled build",
}
path.write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
path.chmod(0o644)
PY
echo "Installed Sqlectron $version at $pin"
