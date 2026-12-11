#!/usr/bin/env bash
# Dependency deployment only; does not run a finding or create a Viewer.
set -Eeuo pipefail
umask 022
recipe_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
app_python=/opt/swe-gui/apps/napari/venv/bin/python
dep_root=/opt/swe-gui/deps/napari-zarr-python312
[[ "$(id -u)" == 0 ]] || { echo 'Optional dependency deployment requires root' >&2; exit 1; }
"$app_python" -c 'import platform,sys; assert sys.implementation.name == "cpython" and sys.version_info[:2] == (3,12) and platform.machine() == "x86_64"'
# Never merge a partial or unrelated preexisting dependency overlay.
[[ ! -e "$dep_root" ]] || { echo "Dependency destination already exists: $dep_root" >&2; exit 1; }
install -d -o root -g root -m 0755 /opt/swe-gui/deps
install -d -o root -g root -m 0700 /var/lib/swe-gui/build/napari
pip_bootstrap="$(mktemp -d /var/lib/swe-gui/build/napari/zarr-pip.XXXXXXXX)"
# pip 25.3 was the historical Python 3.12 bootstrap. No package is installed
# into the application venv. This bootstrap and three pins require the index.
/usr/bin/python3 -m pip install --disable-pip-version-check --no-cache-dir --no-deps --target "$pip_bootstrap" pip==25.3
printf '%s  %s\n' 'ac3dc4033e9ae4e9d7b5e27c97ea3eaf1003cc0a07f010bd83d5134bf8c4b223' "$recipe_dir/zarr-2.18.7-py3-none-any.whl" | sha256sum --check --status
printf '%s  %s\n' 'c3a09e22140f2c691f7df26303ff8fa2dadcf26d7d0828398c0bc09b69e5efa3' "$recipe_dir/numcodecs-0.15.1-cp312-cp312-manylinux_2_17_x86_64.manylinux2014_x86_64.whl" | sha256sum --check --status
printf '%s  %s\n' 'c9596866a325ca388946da69a75e92e481ee10d2bf7651010dfd392214d0836b' "$recipe_dir/asciitree-0.3.3-py3-none-any.whl" | sha256sum --check --status
env PYTHONPATH="$pip_bootstrap" "$app_python" -m pip install --disable-pip-version-check --no-cache-dir --no-deps --no-index --target "$dep_root" \
  "$recipe_dir/zarr-2.18.7-py3-none-any.whl" \
  "$recipe_dir/numcodecs-0.15.1-cp312-cp312-manylinux_2_17_x86_64.manylinux2014_x86_64.whl" \
  "$recipe_dir/asciitree-0.3.3-py3-none-any.whl"
env PYTHONPATH="$pip_bootstrap" "$app_python" -m pip install --disable-pip-version-check --no-cache-dir --no-deps --only-binary=:all: --target "$dep_root" \
  fasteners==0.20 deprecated==1.3.1 wrapt==2.0.1
chown -R root:root "$dep_root"
chmod -R u=rwX,go=rX "$dep_root"
# Metadata-only pin check; do not import the application or run a GUI check.
env PYTHONPATH="$dep_root" "$app_python" - <<'PY_METADATA'
from importlib.metadata import distribution
from pathlib import Path
expected = {'zarr':'2.18.7','numcodecs':'0.15.1','asciitree':'0.3.3',
            'fasteners':'0.20','deprecated':'1.3.1','wrapt':'2.0.1'}
base = Path('/opt/swe-gui/deps/napari-zarr-python312')
for name, version in expected.items():
    dist = distribution(name)
    assert dist.version == version, (name, dist.version, version)
    assert Path(dist.locate_file('')).resolve() == base
PY_METADATA
