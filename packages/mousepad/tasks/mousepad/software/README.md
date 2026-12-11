# Mousepad runtime

`install.sh` installs Mousepad 0.7.0-dev-a42ae98 from source commit `a42ae98d10a0d26bdaff6481ac143e32784445b7` for Ubuntu 22.04. It verifies the bundled runtime and installs required dependencies. `launcher.sh` starts the application.

The runtime uses Meson options `polkit=disabled` and `shortcuts-plugin=disabled`. A compatibility link from `/opt/swe-gui/app` to `/opt/swe-gui/apps/mousepad` preserves compiled schema, plugin and locale paths.

`manuals.tar.gz` contains offline guidance.
