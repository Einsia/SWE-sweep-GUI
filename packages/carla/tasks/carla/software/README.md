# Carla runtime

`install.sh` installs Carla Carla 2.6.0-alpha1 from source commit `6157a6e85dd667db60d2eea29b253cbacbf1d3e7` for Ubuntu 22.04. It verifies the bundled runtime and installs required dependencies. `launcher.sh` starts the application.

The compiled `/opt/swe-gui/app` prefix is retained through a link to `/opt/swe-gui/apps/carla`. The Ubuntu `swh-plugins` 0.4.17-2 package supplies the LADSPA SC4 plugin at `/usr/lib/ladspa/sc4_1882.so`.

`manuals.tar.gz` contains offline guidance.
