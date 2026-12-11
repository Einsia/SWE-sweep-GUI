#!/usr/bin/env bash
set -Eeuo pipefail

app=gnumeric
pin=7ddb03a369c15a4bfc6f074a1c1595cefac30e9e
asset_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
test "$(id -u)" -eq 0
test "$(uname -m)" = x86_64
test -f /etc/os-release
grep -q 'VERSION_ID="22.04"' /etc/os-release

ubuntu_sources=/opt/swe-gui/apt/gnumeric-ubuntu.list
test -r /usr/share/keyrings/ubuntu-archive-keyring.gpg
mkdir -p /opt/swe-gui/apt
cat > "$ubuntu_sources" <<'APT'
deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://archive.ubuntu.com/ubuntu/ jammy main restricted universe multiverse
deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://archive.ubuntu.com/ubuntu/ jammy-updates main restricted universe multiverse
deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://security.ubuntu.com/ubuntu/ jammy-security main restricted universe multiverse
APT
apt_ubuntu() { apt-get -o "Dir::Etc::sourcelist=$ubuntu_sources" -o Dir::Etc::sourceparts=- "$@"; }
apt_ubuntu update -qq
DEBIAN_FRONTEND=noninteractive apt_ubuntu install -y --no-install-recommends \
  libgtk-3-0 libgsf-1-114 libxml2 libpcre2-8-0 libglib2.0-0 libxslt1.1 \
  librsvg2-2 libpango-1.0-0 libcairo2 libgdk-pixbuf-2.0-0 \
  libgomp1 libgsl27 libxml2-utils python3

printf '%s  %s\n' 3efd17942a602feb574cad413cf6b292cd6bfaa77a5d7b9ab2565583fd913184 \
  "$asset_dir/assets/runtime-bundle.tar.gz" | sha256sum --check
mkdir -p /var/lib/swe-gui/build/gnumeric /opt/swe-gui/apps /opt/swe-gui/bin
chmod 0700 /var/lib/swe-gui/build/gnumeric
test ! -e /opt/swe-gui/app && test ! -L /opt/swe-gui/app
test ! -e /opt/swe-gui/apps/gnumeric && test ! -L /opt/swe-gui/apps/gnumeric
tar -xzf "$asset_dir/assets/runtime-bundle.tar.gz" -C /
test -x /opt/swe-gui/app/bin/gnumeric-1.12.58
mv /opt/swe-gui/app /opt/swe-gui/apps/gnumeric
ln -s /opt/swe-gui/apps/gnumeric /opt/swe-gui/app
install -m 0755 "$asset_dir/launcher.sh" /opt/swe-gui/bin/gnumeric
cat > /opt/swe-gui/bin/ssconvert <<'EOF'
#!/usr/bin/env bash
set -Eeuo pipefail
export LD_LIBRARY_PATH="/opt/swe-gui/apps/gnumeric/lib:/opt/swe-gui/apps/gnumeric/lib/x86_64-linux-gnu:${LD_LIBRARY_PATH:-}"
exec /opt/swe-gui/apps/gnumeric/bin/ssconvert "$@"
EOF
chmod 0755 /opt/swe-gui/bin/ssconvert
cat > /opt/swe-gui/apps/gnumeric/install-receipt.json <<EOF
{"app":"$app","build_result":"success","source_commit":"$pin","version":"1.12.58","build_identity":"public runtime bundle from fixed pin; sha256 3efd17942a602feb574cad413cf6b292cd6bfaa77a5d7b9ab2565583fd913184","runtime_path":"/opt/swe-gui/apps/gnumeric","installed_binary":"/opt/swe-gui/apps/gnumeric/bin/gnumeric-1.12.58"}
EOF
