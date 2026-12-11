# Synfig Studio fixed runtime

This package directly installs the included Ubuntu 22.04 x86_64 runtime for
commit `751779eedc3ec18c47e4d2d9f0265b86d3e45afd`. Installation verifies the
archive and executable SHA-256 values and installs runtime dependencies from
Ubuntu apt repositories. It does not fetch application source or compile it.
The GUI binary is pinned to
`880635907a8f94d043c9ee531454b74514d393b5648690778e2156a73e6cda1d`.

The original `/opt/swe-gui/app` prefix is retained for the binary's compiled
resource and module paths. `/opt/swe-gui/bin/synfig` opens the GUI. The
classic icon theme inherits Humanity and Adwaita. Installation records the
fixed payload identity and checks shared libraries and CLI help before writing
`/opt/swe-gui/app/install-receipt.json`.

Offline manuals are installed at `/opt/swe-gui/manuals/synfig`, and the
ordinary sample document is installed at
`/opt/swe-gui/materials/synfig/garden.sif`. Ordinary recovery inputs
`keyframes-zero.sif` and `keyframes-shifted.sif` are copied to
`/opt/swe-gui/fixtures/synfig`. Copy an input to a disposable writable
working directory before changing it.

`runtime-provenance.json` records the retained payload identity and verification limits. Apt package access is still required for runtime dependencies.
