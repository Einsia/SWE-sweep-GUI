# ilastik fixed runtime

Application version: `1.4.2rc1`.

The default installer extracts the bundled, SHA-256 checked runtime used by the QA environment. It preserves ilastik `2edff03909280350d1f8810599a2c2049428c668`, volumina `15e9d32571a47a0f7438944d1f7f912db36a9658`, Python 3.11.18 and the recorded conda environment. It does not download or build ilastik, volumina, Python, or conda packages.

The original `/opt/swe-gui/app` prefix preserves conda paths and executable bytes. `/opt/swe-gui/apps/ilastik` aliases that prefix for the public launcher. Use a fresh Ubuntu 22.04 x86_64 guest.

The existing isolated compatibility setup remains: Yapsy 1.12.2 is installed from the configured Python package index, and official Hytra commit `c55b08415b4bdbb526f58c747cdc5d7b9bedfeb7` is supplied as a local pure Python wheel. Its modules and declared plugin data preserve the source bytes already bundled by this task. The core runtime is not upgraded. Ordinary Pixel Classification example inputs are local archive members copied from the same selected source.

`runtime-provenance.json` records the QA runtime binding, installed artifact hashes, dependency lock and compatibility packaging. Ubuntu runtime packages and Yapsy still need their configured package repositories.
