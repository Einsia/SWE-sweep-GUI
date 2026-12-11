# FocusWriter fixed runtime

Application version: `1.9.0`.

The bundled executable was built from FocusWriter source at commit `a9c49541f93eaac6d3d6958aeb29b412c7523a32`. The installer checks these hashes, installs the tested Ubuntu 22.04 Qt 6.2.4 runtime libraries, and records the installed binary identity. It does not download another application version.

## Additional ordinary input fixtures

The installer copies `fixtures/` to `/opt/swe-gui/fixtures/focuswriter/`. These are ordinary input assets; they contain no expected answers or execution evidence. Copy an input to a disposable writable working directory before changing it.

- `docx-missing-main.docx`
- `docx-prefix-w.docx`
- `docx-main-control.docx`
- `docx-main-relocated.docx`
