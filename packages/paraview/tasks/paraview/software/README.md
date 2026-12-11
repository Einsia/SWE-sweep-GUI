# ParaView fixed runtime

The bundled runtime was built from commit `dab9405d4862f6d35958fc906e76ab47cc4db214`. Its recorded SHA-256 is in `app.json`. The build runs ParaView 6.2.20260928 on Ubuntu 22.04 x86_64.

The installer verifies the archived SHA-256 and restores its runtime on every install before writing a success receipt. This prevents an unrelated executable with the same version string from being labeled as the fixed build.

The offline Documentation snapshot comes from the same checkout. It contains release, developer and selected user-facing material, but it has not been established as a complete user manual.

The normal `/opt/swe-gui/bin/paraview` and `/opt/swe-gui/bin/pvpython` entrypoints use supported serial `--no-mpi` mode. The unchanged fixed binaries remain at `/opt/swe-gui/app/bin/` for workflows that require MPI.
