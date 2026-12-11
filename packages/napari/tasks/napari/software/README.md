# napari runtime

`install.sh` installs napari from source commit `26e0edadd41d2b4ae6eaebcb041a58ab964ae39c` for Ubuntu 22.04. It verifies the bundled runtime and installs required dependencies. `launcher.sh` starts the application.

The bundled runtime includes Python 3.12.11. `/opt/swe-gui/apps/napari` aliases the required `/opt/swe-gui/app` prefix. Optional Zarr dependencies install under `/opt/swe-gui/deps/napari-zarr-python312` and are enabled per process with `PYTHONPATH`. Ubuntu runtime packages and optional dependencies require the configured package repositories.

The optional Zarr setup uses the bundled wheels and leaves the core napari environment intact. An existing dependency overlay is rejected.

`manuals.tar.gz` contains offline guidance.
