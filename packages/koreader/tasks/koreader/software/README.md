# KOReader runtime

`install.sh` verifies and installs the runtime for source commit `82ac90db7685d6be54949a975f5850e8cdd64962`; its archive SHA-256 is `98c85894ef9ca9dc341c81057274294e7af934c5306f6fa3e7c665b9faafba8b`. The launcher is `/opt/swe-gui/bin/koreader`. The application does not report a stable release string, so the source commit and installed file hashes identify this build.

The optional offline service helper is installed at `/opt/swe-gui/apps/koreader/local-services.py`, with instructions in `local-services.md`. It uses bundled pyftpdlib `1.5.4-2build1`.

## Additional ordinary input fixtures

The installer copies `fixtures/` to `/opt/swe-gui/fixtures/koreader/`. These are ordinary inputs without expected answers. Copy an input to a writable working directory before changing it.

- `case-dict/case.ifo`
- `case-dict/case.idx`
- `case-dict/case.dict`
- `reader-dict-en-en.zip`
- `markdown-br-target.md`
- `markdown-br-control.md`
- `markdown-inline-html-control.md`
- `html-br-control.html`
