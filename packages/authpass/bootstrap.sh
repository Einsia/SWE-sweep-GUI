#!/usr/bin/env bash
# Install the controller in an external virtual environment; do not modify the package.
set -euo pipefail
package_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
venv_dir="${1:-${XDG_DATA_HOME:-$HOME/.local/share}/swe-sweep-gui/venv}"
if [[ $# -gt 1 ]]; then
  echo 'Usage: bash bootstrap.sh [external-venv-directory]' >&2
  exit 2
fi
for executable in python3 bash ssh scp ssh-keygen openssl; do
  command -v "$executable" >/dev/null || {
    echo "Missing host tool: $executable (install Python 3, OpenSSH client and OpenSSL)." >&2
    exit 2
  }
done
venv_dir="$(python3 -c 'from pathlib import Path; import sys; print(Path(sys.argv[1]).expanduser().resolve())' "$venv_dir")"
python3 - "$package_dir" "$venv_dir" <<'PY'
from pathlib import Path
import sys
package, target = map(Path, sys.argv[1:])
boundary = next((candidate for candidate in (package, *package.parents)
                 if (candidate / '.git').is_file()
                 or (candidate / '.git' / 'HEAD').is_file()
                 or ((candidate / 'asset-files.json').is_file()
                     and (candidate / 'packages').is_dir())), package)
if target == boundary or boundary in target.parents:
    raise SystemExit('The controller environment must be outside the checkout.')
if target.exists() and not (target / 'pyvenv.cfg').is_file():
    raise SystemExit('Refusing to overwrite an existing non-venv directory.')
PY
if command -v uv >/dev/null; then
  uv_command="$(command -v uv)"
else
  # A pinned uv installer runs in its own venv; no shell downloaded from the Internet.
  tooling_dir="${venv_dir}.bootstrap"
  if [[ -e "$tooling_dir" && ! -f "$tooling_dir/pyvenv.cfg" ]]; then
    echo "Refusing existing non-venv bootstrap directory: $tooling_dir" >&2
    exit 2
  fi
  python3 -m venv "$tooling_dir"
  "$tooling_dir/bin/python" -m pip install --disable-pip-version-check 'uv==0.11.28'
  uv_command="$tooling_dir/bin/uv"
fi
if [[ ! -f "$venv_dir/pyvenv.cfg" ]]; then
  "$uv_command" venv --python 3.13 "$venv_dir"
fi
"$venv_dir/bin/python" -c 'import sys; assert sys.version_info >= (3, 12), "Python 3.12+ is required"'
"$uv_command" pip sync --python "$venv_dir/bin/python" "$package_dir/requirements.lock"
PYTHONDONTWRITEBYTECODE=1 "$venv_dir/bin/python" -B "$package_dir/run.py" --help
printf '\nController ready: %s\n' "$venv_dir/bin/python"
printf 'Run: %q -B %q run --config /absolute/path/run.json --output /absolute/path/new-results\n' \
  "$venv_dir/bin/python" "$package_dir/run.py"
