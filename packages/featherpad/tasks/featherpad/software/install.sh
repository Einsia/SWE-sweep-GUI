#!/usr/bin/env bash
set -Eeuo pipefail
umask 022
script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
app_root=/opt/swe-gui/apps/featherpad
bin_root=/opt/swe-gui/bin
record_root=/var/lib/swe-gui/build/featherpad
runtime_archive="$script_dir/assets/runtime-e8fd9e5.tar.gz"
runtime_sha=50b9eb1f1c11625272519342c44d8289185e454b7b474ef99337cc9f6e2d5a47
plugin_asset="$script_dir/assets/libfcitx5platforminputcontextplugin.so"
plugin_sha=b45df25acf81d34a1bc2669cc7986c22986a72cc06749316657dc2367502adf9
plugin_dir=/usr/lib/x86_64-linux-gnu/qt6/plugins/platforminputcontexts
[[ "$(id -u)" == 0 ]] || { echo 'FeatherPad install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'FeatherPad requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'FeatherPad requires Ubuntu 22.04' >&2; exit 1; }
printf '%s  %s\n' "$runtime_sha" "$runtime_archive" | sha256sum --status --check -
printf '%s  %s\n' "$plugin_sha" "$plugin_asset" | sha256sum --status --check -
[[ ! -L "$app_root" ]] || { echo 'Application root must not be a symlink' >&2; exit 1; }
python3 - "$runtime_archive" <<'CHECK_ARCHIVE'
import pathlib,sys,tarfile
with tarfile.open(sys.argv[1]) as stream:
    for member in stream:
        path=pathlib.PurePosixPath(member.name)
        empty_parent=member.isdir() and path.parts in [('opt','swe-gui','apps'),('opt','swe-gui','bin')]
        if path.is_absolute() or '..' in path.parts or (path.parts[:3]!=('opt','swe-gui','app') and not empty_parent):
            raise SystemExit('Unexpected archive path: '+member.name)
        known_link=member.issym() and member.name=='opt/swe-gui/app/bin/fpad' and member.linkname=='featherpad'
        if not (member.isdir() or member.isfile() or known_link):
            raise SystemExit('Unexpected archive member: '+member.name)
CHECK_ARCHIVE
[[ -x /opt/swe-gui/bin/apt-build ]] || { echo 'Missing staged Ubuntu package source' >&2; exit 1; }
apt_ubuntu() { /opt/swe-gui/bin/apt-build "$@"; }
export DEBIAN_FRONTEND=noninteractive
apt_ubuntu update -qq
mapfile -t runtime_dependencies < "$script_dir/runtime-dependencies.txt"
apt_ubuntu install -y --no-install-recommends "${runtime_dependencies[@]}"
install -d -o root -g root -m 0755 "$app_root" "$app_root/share" "$bin_root" "$plugin_dir"
install -d -o root -g root -m 0700 "$record_root"
# The archived application contains no embedded installation prefix.
tar -xzf "$runtime_archive" -C "$app_root" --strip-components=3 \
  --no-same-owner --no-same-permissions opt/swe-gui/app
chmod -R a+rX "$app_root"
install -m 0755 "$plugin_asset" "$plugin_dir/libfcitx5platforminputcontextplugin.so"
install -m 0755 "$script_dir/launcher.sh" "$bin_root/featherpad"
install -m 0644 "$script_dir/assets/office-note.txt" "$app_root/share/office-note.txt"
install -m 0644 "$script_dir/assets/fcitx-profile" "$app_root/share/fcitx-profile"
python3 - "$script_dir/provenance/runtime.json" "$app_root/install-receipt.json" <<'RECEIPT'
import datetime,hashlib,json,pathlib,subprocess,sys
record=json.loads(pathlib.Path(sys.argv[1]).read_text())
checks={record['binary_path']:record['binary_sha256'],'/usr/lib/x86_64-linux-gnu/qt6/plugins/platforminputcontexts/libfcitx5platforminputcontextplugin.so':record['precompiled_plugin']['sha256']}
for filename,expected in checks.items():
    if hashlib.sha256(pathlib.Path(filename).read_bytes()).hexdigest()!=expected:
        raise SystemExit('Runtime digest mismatch: '+filename)
versions={}
for package,expected in record['critical_runtime_dependencies'].items():
    versions[package]=subprocess.check_output(['dpkg-query','-W','-f=${Version}',package],text=True).strip()
    if versions[package]!=expected:
        raise SystemExit('Runtime package mismatch: '+package)
record.update({'status':'installed','build_result':'success','install_mode':'runtime-bundle','entrypoint':'/opt/swe-gui/bin/featherpad','qt_version':'6.2.4','fcitx5_qt6_plugin_sha256':record['precompiled_plugin']['sha256'],'installed_runtime_dependencies':versions,'installed_at_utc':datetime.datetime.now(datetime.timezone.utc).isoformat(),'application_smoke':'not_run_by_installer'})
pathlib.Path(sys.argv[2]).write_text(json.dumps(record,indent=2)+'\n')
RECEIPT
chmod 0644 "$app_root/install-receipt.json"
echo 'Installed precompiled FeatherPad and Fcitx5 Qt 6 input plugin'
