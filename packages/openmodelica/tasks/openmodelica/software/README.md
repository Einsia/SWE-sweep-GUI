# OpenModelica runtime

`install.sh` verifies and installs the bundled OpenModelica runtime for source commit `85dbf75b79c578479f423867cfe6836a5848b5f7` at `/opt/swe-gui/apps/openmodelica/runtime`. A compatibility link preserves the compiled `/opt/swe-gui/app` prefix. The archive includes OMEdit, omc and their installed support files.

`assets/runtime-static-libs.tar.gz` supplies the bundled FMI and C++ target libraries. The FMU export path also needs `external_solvers/minpackP.h`, which the installer copies from the pinned `OMCompiler/3rdParty` revision `05b2332389883ff2a6021ecdf2e13d5a00ebf286` with `CopyrightMINPACK.txt`.

`assets/msl-public-4.0.0-4.1.0.tar.gz` contains Modelica, ModelicaServices and Complex at versions `4.0.0+maint.om` and `4.1.0+maint.om`. The installer places these dependencies in `/home/qa/.openmodelica/libraries` for the `qa` account.
