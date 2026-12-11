# Timeshift fixed runtime

The bundled runtime was built from commit `b6060bf9b05604231417381477b39c423395bbb2` and records version 26.09.0. The Ubuntu 22.04 x86_64 installer uses `apt-get`, installs runtime dependencies and Russian/Chinese locales, creates a disposable ext4 snapshot target, and records the installed identity. The GUI process had a separate network namespace with no route.
