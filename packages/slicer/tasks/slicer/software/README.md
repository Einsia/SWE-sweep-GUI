# 3D Slicer runtime

`install.sh` builds Slicer from commit `feb57a512b51d7eec11a1edb46e00897528e7aa9` with the bundled CMake and Python archives and verifies the external source pins. It installs the application at `/opt/swe-gui/apps/slicer` and provides `/opt/swe-gui/bin/slicer`. Build materials are kept under `/var/lib/swe-gui/build/slicer` with root access.

The installer places an ordinary NRRD sample at `/opt/swe-gui/materials/slicer/sample.nrrd` and copies `fixtures/` to `/opt/swe-gui/fixtures/slicer/`. These inputs contain no expected answers; copy them to a writable working directory before editing. The offline manual is in `manuals.tar.gz`.

The DICOM workflow requires the Ubuntu 22.04 Qt SQLite driver package, which supplies `sqldrivers/libqsqlite.so`. Launch the application with `QT_PLUGIN_PATH=/usr/lib/x86_64-linux-gnu/qt5/plugins` when using that plugin.
