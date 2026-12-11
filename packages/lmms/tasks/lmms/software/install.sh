#!/usr/bin/env bash
set -Eeuo pipefail
umask 022
package_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
install_root=/opt/swe-gui/app
seed_root=/opt/swe-gui/apps/lmms
private_root=/var/lib/swe-gui/build/lmms
stage=
die() { printf 'LMMS install: %s\n' "$*" >&2; exit 1; }
trap 'if [[ -n "$stage" && -d "$stage" ]]; then rm -rf -- "$stage"; fi' EXIT
[[ $(id -u) == 0 ]] || die 'run as root'
[[ $(uname -m) == x86_64 ]] || die 'requires x86_64'
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_ID" == 22.04 ]] || die 'requires Ubuntu 22.04'
id qa >/dev/null || die 'qa account must be prepared by shared runtime'
python3 "$package_dir/verify-runtime.py"
chmod 0700 "$package_dir"
export DEBIAN_FRONTEND=noninteractive
apt-get -o Dir::Etc::sourceparts=- update
apt-get -o Dir::Etc::sourceparts=- install -y --no-install-recommends \
  python3 libqt5core5a libqt5gui5 libqt5widgets5 libqt5x11extras5 libqt5xml5 libqt5svg5 \
  libfftw3-single3 libsndfile1 libsamplerate0 libasound2 libjack-jackd2-0 libpulse0 \
  libportaudio2 libfluidsynth3 libstk-4.6.1 liblo7 libogg0 libvorbis0a libvorbisenc2 \
  libvorbisfile3 libmp3lame0 liblilv-0-0 libsuil-0-0 libx11-xcb1 libxcb-keysyms1 \
  libxcb-util1 libsdl2-2.0-0 libfltk1.3 libxml2 libmxml1 libreadline8 libgig10 \
  libsndio7.0 libsoundio2 libgl1-mesa-dri libglx-mesa0 libstdc++6 libgcc-s1 libc6 \
  zlib1g xdotool scrot ffmpeg python3-pil pulseaudio-utils x11-utils x11-xserver-utils \
  fluid-soundfont-gm
qt_package=$(dpkg-query -W -f='${Version}' libqt5core5a)
[[ "$qt_package" == 5.15.3* ]] || die "expected Qt 5.15.3, got $qt_package"
for directory in /opt/swe-gui /opt/swe-gui/apps /opt/swe-gui/bin; do
  [[ ! -L "$directory" ]] || die "managed directory is a symlink: $directory"
  install -d -o root -g root -m 0755 "$directory"
done
install -d -o root -g root -m 0700 "$private_root"
if [[ -e "$seed_root" || -L "$seed_root" ]]; then
  [[ -L "$seed_root" && $(readlink "$seed_root") == "$install_root" ]] || die 'existing seed app path differs; use a fresh VM'
fi
if [[ ! -e "$install_root" && ! -L "$install_root" ]]; then
  stage=$(mktemp -d /opt/swe-gui/.lmms-runtime.XXXXXXXX)
  chmod 0755 "$stage"
  python3 "$package_dir/verify-runtime.py" --extract "$stage" > "$private_root/archive-verification.json"
  install -m 0644 "$package_dir/runtime-provenance.json" "$stage/runtime-provenance.json"
  mv -- "$stage" "$install_root"
  stage=
else
  [[ ! -L "$install_root" && -f "$install_root/runtime-provenance.json" ]] || die 'existing app prefix lacks expected runtime identity; use a fresh VM'
  cmp -s "$package_dir/runtime-provenance.json" "$install_root/runtime-provenance.json" || die 'runtime identity differs; use a fresh VM'
fi
[[ -L "$seed_root" ]] || ln -s "$install_root" "$seed_root"
python3 - "$package_dir/runtime-provenance.json" "$install_root" <<'VERIFY'
import json,hashlib,sys
from pathlib import Path
m=json.loads(Path(sys.argv[1]).read_text());root=Path(sys.argv[2])
for rel,h in m['key_files_sha256'].items():
 p=root/rel
 if p.is_symlink() or hashlib.sha256(p.read_bytes()).hexdigest()!=h:raise SystemExit('installed hash mismatch: '+rel)
VERIFY
install -o root -g root -m 0755 "$package_dir/launcher.sh" /opt/swe-gui/bin/lmms
qa_group=$(id -gn qa)
install -d -o qa -g "$qa_group" -m 0755 /home/qa/work /home/qa/output \
 /home/qa/work/plugins/vst /home/qa/work/plugins/ladspa /home/qa/work/samples/soundfonts /home/qa/work/samples/gig
if [[ ! -e /home/qa/.lmmsrc.xml ]]; then
 install -o qa -g "$qa_group" -m 0644 "$package_dir/qa-profile.xml" /home/qa/.lmmsrc.xml
fi
export LD_LIBRARY_PATH="$install_root/lib/lmms:$install_root/lib/lmms/optional${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
python3 - "$install_root" "$private_root" <<'LINKAGE'
import os,subprocess,sys
from pathlib import Path
root,private=map(Path,sys.argv[1:]);lines=[];failed=[]
for p in sorted(root.rglob('*')):
 if not p.is_file():continue
 with p.open('rb') as f:is_elf=f.read(4)==b'\x7fELF'
 if not is_elf:continue
 result=subprocess.run(['ldd',str(p)],capture_output=True,text=True)
 lines.append(str(p)+'\n'+result.stdout+result.stderr)
 if 'not found' in result.stdout or 'not found' in result.stderr:failed.append(str(p))
(private/'linkage.txt').write_text('\n'.join(lines))
if failed:raise SystemExit('Unresolved runtime dependencies: '+', '.join(failed))
LINKAGE
dpkg-query -W > "$private_root/installed-system-packages.tsv"
install -m 0600 "$package_dir/runtime-build-packages.tsv" "$private_root/runtime-build-packages.tsv"
python3 - "$package_dir/runtime-provenance.json" "$install_root" <<'RECEIPT'
import json,hashlib,datetime,sys
from pathlib import Path
m=json.loads(Path(sys.argv[1]).read_text());root=Path(sys.argv[2]);key=m['key_files_sha256']
receipt={'app':'lmms','software_commit':m['source_commit'],'source_archive_sha256':m['source_archive_sha256'],
 'qt_version':m['qt_version'],'build_result':'success','build_result_scope':'historical_prebuilt_artifact',
 'install_mode':'bundled_prebuilt_runtime','runtime_archive_sha256':m['runtime_archive_sha256'],
 'installed_at_utc':datetime.datetime.now(datetime.timezone.utc).isoformat(),
 'binary':{'path':str(root/'bin/lmms'),'sha256':key['bin/lmms']},
 'plugins':[{'path':str(root/k),'sha256':v} for k,v in key.items() if k!='bin/lmms'],
 'launcher':{'path':'/opt/swe-gui/bin/lmms','sha256':m['launcher_sha256']},
 'same_source_different_build':True,'qa_revalidated':False,'gui_smoke':'pending_shared_runtime'}
(root/'install-receipt.json').write_text(json.dumps(receipt,indent=2)+'\n')
RECEIPT
printf 'LMMS installed from bundled same-pin runtime; GUI acceptance is pending.\n'
