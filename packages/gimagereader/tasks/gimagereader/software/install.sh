#!/usr/bin/env bash
set -Eeuo pipefail
umask 022
script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
app_root=/opt/swe-gui/app
compat_root=/opt/swe-gui/apps/gimagereader
archive="$script_dir/assets/runtime-43baf895.tar.gz"
archive_sha=49521583dca50f6bb944c76235dbf7266348bd7e941a8947599803a627cc0add
binary_sha=e96d04c0146a448deb08920a56d20e9dc4a46a15a6ce1f716edd84d7ee8e1ee3
[[ "$(id -u)" == 0 ]] || { echo 'root required' >&2; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo 'x86_64 required' >&2; exit 1; }
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || { echo 'Ubuntu 22.04 required' >&2; exit 1; }
printf '%s  %s\n' "$archive_sha" "$archive" | sha256sum --status --check -
# The frozen binary embeds this prefix. Keep it and expose the existing launcher path.
if [[ -e "$compat_root" && ! -L "$compat_root" ]]; then
  echo "Refusing to replace existing non-symlink $compat_root" >&2; exit 1
fi
if [[ -L "$compat_root" && "$(readlink -f "$compat_root")" != "$app_root" ]]; then
  echo "Unexpected compatibility link $compat_root" >&2; exit 1
fi
if [[ -d "$app_root" && -n "$(ls -A "$app_root")" ]]; then
  [[ -f "$app_root/bin/gimagereader-qt5" ]] || { echo 'Shared runtime prefix belongs to another application' >&2; exit 1; }
  printf '%s  %s\n' "$binary_sha" "$app_root/bin/gimagereader-qt5" | sha256sum --status --check -
fi
python3 - "$archive" <<'CHECK_ARCHIVE'
import pathlib,sys,tarfile
with tarfile.open(sys.argv[1]) as stream:
    for member in stream:
        path=pathlib.PurePosixPath(member.name)
        empty_parent = member.isdir() and path.parts in [('opt','swe-gui','apps'), ('opt','swe-gui','bin')]
        if path.is_absolute() or '..' in path.parts or (path.parts[:3] != ('opt','swe-gui','app') and not empty_parent):
            raise SystemExit('Unexpected runtime archive path: '+member.name)
        if not (member.isdir() or member.isfile()):
            raise SystemExit('Unexpected runtime archive member: '+member.name)
CHECK_ARCHIVE
apt_ubuntu() {
  # Use the same signed Ubuntu source set that guest_setup already initialized.
  if [[ -x /opt/swe-gui/bin/apt-build ]]; then
    /opt/swe-gui/bin/apt-build "$@"
  else
    apt-get -o Dir::Etc::sourcelist=/etc/apt/sources.list -o Dir::Etc::sourceparts=- "$@"
  fi
}
apt_ubuntu update -qq
mapfile -t runtime_dependencies < "$script_dir/runtime-dependencies.txt"
# Keep the exact reference Qt versions available even if the guest's APT sources
# omit them. Verify Ubuntu's signature, index and every bundled .deb before use.
pinned_qt_paths="$(python3 "$script_dir/verify-runtime-debs.py")"
mapfile -t pinned_qt_debs <<< "$pinned_qt_paths"
DEBIAN_FRONTEND=noninteractive apt_ubuntu install -y --no-install-recommends --no-remove \
  "${pinned_qt_debs[@]}" "${runtime_dependencies[@]}"
install -d -m 0755 /opt/swe-gui/apps /opt/swe-gui/bin
install -d -m 0700 /var/lib/swe-gui/build/gimagereader
# Hash validation above binds the only accepted archive to the reviewed paths.
tar -xzf "$archive" -C / --no-same-owner --no-same-permissions
chmod -R a+rX "$app_root"
ln -sfn "$app_root" "$compat_root"
printf '%s  %s\n' "$binary_sha" "$app_root/bin/gimagereader-qt5" | sha256sum --status --check -
install -m 0755 "$script_dir/launcher.sh" /opt/swe-gui/bin/gimagereader
ldd "$app_root/bin/gimagereader-qt5" > /var/lib/swe-gui/build/gimagereader/ldd.txt
if grep -q 'not found' /var/lib/swe-gui/build/gimagereader/ldd.txt; then
  echo 'gImageReader runtime dependency unresolved' >&2; exit 1
fi
python3 - "$script_dir/provenance/runtime.json" "$app_root/install-receipt.json" <<'RECEIPT'
import datetime,hashlib,json,pathlib,subprocess,sys
record=json.loads(pathlib.Path(sys.argv[1]).read_text())
observed={}
for package,expected in record['critical_runtime_dependencies'].items():
    actual=subprocess.check_output(['dpkg-query','-W','-f=${Version}',package],text=True).strip()
    if actual != expected:
        raise SystemExit('Runtime package version mismatch: '+package)
    observed[package]=actual
actual=hashlib.sha256(pathlib.Path(record['binary_path']).read_bytes()).hexdigest()
if actual != record['binary_sha256']:
    raise SystemExit('Runtime binary digest mismatch')
record.update({'status':'installed','build_result':'success','install_mode':'runtime-bundle','installed_at_utc':datetime.datetime.now(datetime.timezone.utc).isoformat(),'installed_runtime_dependencies':observed,'entrypoint':'/opt/swe-gui/bin/gimagereader','source_archive_sha256':'d74ba833b03070cd769be7da559deff2ad0e76c5ac1324a3b874f395a5f767ca','interface':'Qt5'})
pathlib.Path(sys.argv[2]).write_text(json.dumps(record,indent=2)+'\n')
RECEIPT
chmod 0644 "$app_root/install-receipt.json"
echo 'Installed frozen gImageReader 3.4.3 runtime matching the reference QA executable'
