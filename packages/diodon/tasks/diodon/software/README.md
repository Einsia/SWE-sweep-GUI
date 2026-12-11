# Diodon runtime

`install.sh` installs the bundled Diodon 1.13.0 runtime from commit `6d8bac769e158c051ade8de867764b90fcfea916`. Ubuntu 22.04 runtime dependencies include Zeitgeist `1.0.3-4ubuntu1`. The compatibility link at `/work/tmp/local-container-qa/install` is required by the bundled executable.

The installer copies ordinary input images and GTK helper sources from `fixtures/` to `/opt/swe-gui/fixtures/diodon/`. The fixtures contain no expected answers. `provenance/runtime.json` records runtime identity and dependency pins.
