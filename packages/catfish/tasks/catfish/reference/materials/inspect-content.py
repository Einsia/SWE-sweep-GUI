#!/usr/bin/env python3
"""Check an ASCII query in Latin-1 text with real pinned Catfish fulltext."""
import gettext
import hashlib
import json
import sys
from datetime import datetime, timezone
from pathlib import Path

gettext.install('catfish', '/opt/swe-gui/app/share/locale', names=['ngettext'])
sys.path.insert(0, '/opt/swe-gui/app/lib/python3/dist-packages')
import gi
gi.require_version('Gtk', '3.0')
from gi.repository import Gtk
from catfish.CatfishWindow import CatfishWindow

root = Path('/home/qa/output/verification/latin1-fulltext')
root.mkdir(parents=True, exist_ok=True)
term = 'latin1-needle'
latin = root / 'latin1-document.txt'
utf8 = root / 'utf8-control.txt'
unmatched = root / 'unmatched-control.txt'
latin.write_bytes(('Café ' + term + '\n').encode('latin-1'))
utf8.write_bytes(('Café ' + term + '\n').encode('utf-8'))
unmatched.write_bytes('Café no matching word\n'.encode('utf-8'))

window = CatfishWindow()
window.sort = (None, None)
window.time_format = None
window.show_thumbnail = False
window.setup_small_view()
window.show()
window.disable_search = True
window.folderchooser.set_filename(str(root))
window.filter_formats.update({k: False for k in window.filter_formats})
window.filter_formats['fulltext'] = True
window.settings.set_setting('search-compressed-files', False)
window.search_keyword = term

def rows(model):
    out = []
    it = model.get_iter_first()
    while it:
        out.append({'name': model.get_value(it, 1), 'path': model.get_value(it, 3)})
        it = model.iter_next(it)
    return out

started = datetime.now(timezone.utc).isoformat()
for _ in window.perform_query(term):
    while Gtk.events_pending():
        Gtk.main_iteration_do(False)
result = {'route': 'gui_component', 'pin': 'aeddd23ba23923a99525039275c905fd2c246611',
          'query': term, 'started_at': started,
          'finished_at': datetime.now(timezone.utc).isoformat(),
          'fixtures': [{'name': p.name, 'sha256': hashlib.sha256(p.read_bytes()).hexdigest(),
                        'bytes_hex': p.read_bytes().hex()} for p in (latin, utf8, unmatched)],
          'rows': rows(window.treeview.get_model())}
window.destroy()
(root / 'result.json').write_text(json.dumps(result, indent=2) + '\n')
print(json.dumps(result, indent=2))
