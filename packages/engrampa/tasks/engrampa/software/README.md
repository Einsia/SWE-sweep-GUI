# Engrampa software asset

Source commit: `bd3658c2d4a24f2841ba1cdb1fa9aeff490df74f`.

The installer verifies the archive and installed executable identities and retains Engrampa Archive Manager 1.28.2.

Ubuntu 22.04 x86_64 and the benchmark desktop are prerequisites. The installer uses the benchmark's `apt-build` helper, installs the ordinary archive backends and Caja 1.26.0-1ubuntu1, and records their installed versions in `install-receipt.json`. It includes `binutils` for AR/DEB support and `file` for the MIME-tool environment.

The package provides an archive-manager launcher and the English offline manual.

## Additional ordinary input fixtures

The installer copies `fixtures/` to `/opt/swe-gui/fixtures/engrampa/`. These are ordinary input assets; they contain no expected answers or execution evidence. Copy an input to a disposable writable working directory before changing it.

- `archives/locale-de.zip`
- `archives/control.tar.Z`
- `archives/suffixless-archive`
