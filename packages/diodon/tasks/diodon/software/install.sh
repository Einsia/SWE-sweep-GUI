#!/usr/bin/env bash
set -Eeuo pipefail
umask 022
script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
app_root=/opt/swe-gui/apps/diodon
embedded_prefix=/work/tmp/local-container-qa/install
archive="$script_dir/assets/runtime-6d8bac76.tar.gz"
archive_sha=491451a07a1bee5c88f696d7775e261a7a22f828029370f8cf7b04f19c18f6c6
[[ "$(id -u)" == 0 ]] || { echo 'Diodon install requires root' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'Diodon requires x86_64' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'Diodon requires Ubuntu 22.04' >&2; exit 1; }
[[ -x /opt/swe-gui/bin/apt-build ]] || { echo 'Missing configured Ubuntu package source' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -
if [[ -e "$embedded_prefix" || -L "$embedded_prefix" ]]; then
  [[ -L "$embedded_prefix" && "$(readlink "$embedded_prefix")" == "$app_root" ]] || { echo 'Embedded-prefix path is already occupied' >&2; exit 1; }
fi
[[ ! -L "$app_root" ]] || { echo 'Application root must not be a symlink' >&2; exit 1; }
python3 - "$archive" <<'CHECK_ARCHIVE'
import pathlib,sys,tarfile
with tarfile.open(sys.argv[1]) as stream:
    for member in stream:
        path=pathlib.PurePosixPath(member.name)
        allowed=path.parts[:4] in [('opt','swe-gui','apps','diodon'),('opt','swe-gui','helpers','diodon')]
        if path.is_absolute() or '..' in path.parts or not allowed:
            raise SystemExit('Unexpected runtime archive path: '+member.name)
        if member.issym() and not (member.name=='opt/swe-gui/apps/diodon/lib/libdiodon.so' and member.linkname=='libdiodon.so.0'):
            raise SystemExit('Unexpected symlink: '+member.name)
        if not (member.isdir() or member.isfile() or member.issym()):
            raise SystemExit('Unexpected archive member: '+member.name)
CHECK_ARCHIVE
export DEBIAN_FRONTEND=noninteractive
/opt/swe-gui/bin/apt-build update -qq
/opt/swe-gui/bin/apt-build install -y --no-install-recommends \
  libgtk-3-0 libpeas-1.0-0 libayatana-appindicator3-1 libxtst6 libx11-6 \
  libzeitgeist-2.0-0=1.0.3-4ubuntu1 gir1.2-zeitgeist-2.0=1.0.3-4ubuntu1 \
  zeitgeist-core=1.0.3-4ubuntu1 libglib2.0-bin desktop-file-utils xvfb xclip \
  openbox xdotool x11-utils dbus-x11 dconf-cli python3 xauth
install -d -m 0755 "$app_root" /opt/swe-gui/helpers/diodon /opt/swe-gui/bin /work/tmp/local-container-qa
# Only reviewed runtime files and four precompiled GTK helpers are in this archive.
tar -xzf "$archive" -C / --no-same-owner --no-same-permissions
chmod -R a+rX "$app_root" /opt/swe-gui/helpers/diodon
if [[ ! -L "$embedded_prefix" ]]; then ln -s "$app_root" "$embedded_prefix"; fi
glib-compile-schemas "$app_root/share/glib-2.0/schemas"
install -m 0755 "$script_dir/launcher.sh" /opt/swe-gui/bin/diodon
fixture_source="$script_dir/fixtures"
fixture_destination=/opt/swe-gui/fixtures/diodon
test -d "$fixture_source"
test -z "$(find "$fixture_source" -type l -print -quit)"
install -d -o root -g root -m 0755 "$fixture_destination"
cp -R -- "$fixture_source/." "$fixture_destination/"
chown -R root:root "$fixture_destination"
find "$fixture_destination" -type d -exec chmod 0755 {} +
find "$fixture_destination" -type f -exec chmod 0644 {} +
python3 - "$script_dir/provenance/runtime.json" "$app_root/install-receipt.json" <<'RECEIPT'
import datetime,hashlib,json,pathlib,subprocess,sys
record=json.loads(pathlib.Path(sys.argv[1]).read_text())
checks={record['binary_path']:record['binary_sha256'],'/opt/swe-gui/apps/diodon/lib/libdiodon.so.0':record['libdiodon_sha256']}
checks.update({'/opt/swe-gui/helpers/diodon/'+name:digest for name,digest in record['provider_sha256'].items()})
for filename,expected in checks.items():
    if hashlib.sha256(pathlib.Path(filename).read_bytes()).hexdigest()!=expected:
        raise SystemExit('Runtime digest mismatch: '+filename)
versions={}
for package in ['zeitgeist-core','libzeitgeist-2.0-0','gir1.2-zeitgeist-2.0']:
    versions[package]=subprocess.check_output(['dpkg-query','-W','-f=${Version}',package],text=True).strip()
if set(versions.values())!={'1.0.3-4ubuntu1'}:
    raise SystemExit('Zeitgeist dependency mismatch')
record.update({'status':'installed','build_result':'success','install_mode':'runtime-bundle','entrypoint':'/opt/swe-gui/bin/diodon','zeitgeist_versions':versions,'installed_at_utc':datetime.datetime.now(datetime.timezone.utc).isoformat()})
pathlib.Path(sys.argv[2]).write_text(json.dumps(record,indent=2)+'\n')
RECEIPT
chmod 0644 "$app_root/install-receipt.json"
