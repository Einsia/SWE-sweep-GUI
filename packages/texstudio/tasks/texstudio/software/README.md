# TeXstudio fixed runtime

Source commit: `29e4e86698219bed7552e3b72fb4d9391e8a4779`.

It is installed at `/opt/swe-gui/apps/texstudio`, with launcher `/opt/swe-gui/bin/texstudio`. The binary reports `TeXstudio 4.9.8 (0.0.0++)`.

`install.sh` verifies the frozen archive and installed binary, installs runtime
dependencies on Ubuntu 22.04, and writes `install-receipt.json`. Build source
and private intermediate files are not provided to the QA user.
