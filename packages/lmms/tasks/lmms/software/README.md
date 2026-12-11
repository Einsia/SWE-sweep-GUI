# LMMS runtime

`install.sh` verifies and installs the bundled runtime from source commit `e36463ce77ca39cd61f2582d729b50e7316c7978`. It checks the archive, allowed paths, required plugins and hashes, Qt 5.15.3 and linked dependencies. The compiled `/opt/swe-gui/app` prefix is preserved, with `/opt/swe-gui/apps/lmms` as an alias. The launcher sets `LMMS_DATA_DIR` for the bundled data.

The runtime uses GCC 11.4.0 and includes VST, LV2, SUIL, Carla and PulseAudio support. `runtime-build-packages.tsv` lists system build dependencies. Additional Ubuntu runtime libraries are installed through APT.
