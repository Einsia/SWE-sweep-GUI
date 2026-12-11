#!/usr/bin/env python3
"""Inspection helper for the GTK index dialog and locate results.
Not executed in the documented checks; no execution result is claimed.
The locate queries accept the normal no-match exit status 1.
"""
import gettext
import hashlib
import json
import os
import subprocess
import sys
from datetime import datetime, timezone
from pathlib import Path

gettext.install('catfish', '/opt/swe-gui/app/share/locale', names=['ngettext'])
root = Path('/home/qa/output/verification/locate-scope')
custom = root / 'fixture.db'
assert custom.is_file()
os.environ['LOCATE_PATH'] = str(custom)
sys.path.insert(0, '/opt/swe-gui/app/lib/python3/dist-packages')
import gi
gi.require_version('Gtk', '3.0')
from gi.repository import Gtk
from catfish.CatfishWindow import CatfishWindow

window = CatfishWindow()
window.show()
while Gtk.events_pending():
    Gtk.main_iteration_do(False)
window.update_index_dialog.show_all()
window.update_index_dialog.present()
while Gtk.events_pending():
    Gtk.main_iteration_do(False)
default = Path('/var/lib/plocate/plocate.db')
def query(argv):
    result = subprocess.run(argv, text=True, capture_output=True)
    if result.returncode not in (0, 1):
        raise RuntimeError(f'locate error {result.returncode}: {result.stderr}')
    return {'returncode': result.returncode, 'paths': result.stdout.splitlines(), 'stderr': result.stderr}

output = {
    'route': 'gui_component',
    'pin': 'aeddd23ba23923a99525039275c905fd2c246611',
    'at': datetime.now(timezone.utc).isoformat(),
    'locate_path_env': str(custom),
    'custom_database_sha256': hashlib.sha256(custom.read_bytes()).hexdigest(),
    'custom_database_mtime_ns': custom.stat().st_mtime_ns,
    'default_database_path': str(default),
    'default_database_mtime_ns': default.stat().st_mtime_ns,
    'custom_query_output': query(['locate', '--regex', '--basename', '-i', 'scope-needle']),
    'default_query_output': query(['env', '-u', 'LOCATE_PATH', 'locate', '--regex', '--basename', '-i', 'scope-needle']),
    'check_locate': [str(x) for x in window.check_locate()],
    'dialog_visible': window.update_index_dialog.get_visible(),
    'dialog_mapped': window.update_index_dialog.get_mapped(),
    'dialog_database_label': window.update_index_database.get_label(),
    'dialog_modified_label': window.update_index_modified.get_label(),
}
subprocess.run(['scrot', str(root / 'locate-dialog.png')], check=True)
output['screenshot_sha256'] = hashlib.sha256((root / 'locate-dialog.png').read_bytes()).hexdigest()
window.update_index_dialog.hide()
window.destroy()
(root / 'dialog-result.json').write_text(json.dumps(output, indent=2) + '\n')
print(json.dumps(output, indent=2))
