#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
app_root=/opt/swe-gui/apps/qdirstat
bin_root=/opt/swe-gui/bin
build_root=/var/lib/swe-gui/build/qdirstat
asset="$script_dir/assets/fixed-runtime.tar.gz"
pin=15ddc7c8aab1dd25a1db377fac50f84b7dbaf7fc
binary_sha=b63ba11d70267882af60aa41d9abae65f4780875b2f585d28b03f0912c4914e4
writer_sha=3347c0907cc09d263ceb24b96a2448aa935b405e950cc46e981c1eed823806a9
asset_sha=ba7c0ee3da97061a83fdad132bd31f9034144d9894ad0066a071eb03f804cf1a

[[ "$(id -u)" -eq 0 ]] || { echo 'QDirStat install requires root' >&2; exit 41; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'QDirStat asset requires x86_64' >&2; exit 42; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'QDirStat asset requires Ubuntu 22.04' >&2; exit 43; }
[[ -f "$asset" ]] || { echo 'Missing fixed runtime asset' >&2; exit 44; }
printf '%s  %s\n' "$asset_sha" "$asset" | sha256sum --status --check -

export DEBIAN_FRONTEND=noninteractive
/opt/swe-gui/bin/apt-build update
/opt/swe-gui/bin/apt-build install -y --no-install-recommends \
  libqt5core5a libqt5gui5 libqt5widgets5 libqt5svg5 libqt5x11extras5 \
  xdg-utils python3 perl liburi-perl gzip

install -d -o root -g root -m 0700 "$build_root"
install -d -o root -g root -m 0755 "$app_root" "$bin_root"
stage="$(mktemp -d "$build_root/stage.XXXXXXXX")"
trap 'rm -rf -- "$stage"' EXIT
tar -xzf "$asset" -C "$stage" --no-same-owner
printf '%s  %s\n' "$binary_sha" "$stage/bin/qdirstat" | sha256sum --status --check -
printf '%s  %s\n' "$writer_sha" "$stage/bin/qdirstat-cache-writer" | sha256sum --status --check -

install -d -m 0755 "$app_root/bin" "$app_root/share" "$app_root/manuals"
install -m 0755 "$stage/bin/qdirstat" "$app_root/bin/qdirstat"
install -m 0755 "$stage/bin/qdirstat-cache-writer" "$app_root/bin/qdirstat-cache-writer"
cp -a "$stage/share/." "$app_root/share/"
tar -xzf "$script_dir/manuals.tar.gz" -C "$app_root/manuals" --no-same-owner
chmod -R a+rX "$app_root/share" "$app_root/manuals"
install -m 0755 "$script_dir/launcher.sh" "$bin_root/qdirstat"
install -m 0755 "$stage/bin/qdirstat-cache-writer" "$bin_root/qdirstat-cache-writer"

ldd "$app_root/bin/qdirstat" > "$build_root/ldd.txt"
if grep -q 'not found' "$build_root/ldd.txt"; then
  echo "QDirStat has unresolved dependencies; see $build_root/ldd.txt" >&2
  exit 45
fi

python3 - "$app_root/install-receipt.json" "$pin" "$binary_sha" "$writer_sha" "$asset_sha" <<'PY'
import datetime
import hashlib
import json
from pathlib import Path
import sys

receipt_path = Path(sys.argv[1])
binary_path = Path('/opt/swe-gui/apps/qdirstat/bin/qdirstat')
actual_sha = hashlib.sha256(binary_path.read_bytes()).hexdigest()
if actual_sha != sys.argv[3]:
    raise SystemExit('Installed QDirStat binary differs from fixed build')
receipt = {
    'app': 'qdirstat', 'build_result': 'success', 'status': 'installed',
    'installed_at_utc': datetime.datetime.now(datetime.timezone.utc).isoformat(),
    'source_commit': sys.argv[2], 'version': 'V1.9+',
    'binary_path': str(binary_path), 'binary_sha256': actual_sha,
    'cache_writer_sha256': sys.argv[4], 'runtime_asset_sha256': sys.argv[5],
    'build_identity': 'frozen binary exported from fixed-pin passed build bundled build',
}
receipt_path.write_text(json.dumps(receipt, indent=2) + '\n', encoding='utf-8')
receipt_path.chmod(0o644)
PY
echo "QDirStat fixed build installed at $pin"
