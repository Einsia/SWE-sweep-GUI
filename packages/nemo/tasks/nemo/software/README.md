# Nemo fixed runtime

Source commit: `390db04056b9add0638378af7af9498ce805996f`. Application version: `6.8.3`.

The binary SHA-256 is `71a7b63d8ff37dea9ade8c7ebcede23720901195f6d25f7b586381b67506bb5c`.

The installed app resides in `/opt/swe-gui/apps/nemo`. A compatibility
symlink at `/opt/swe-gui/app` preserves the original build prefix; the public
entrypoint is `/opt/swe-gui/bin/nemo`. The installer retains only the package
version list under root-owned `/var/lib/swe-gui/build/nemo`.
