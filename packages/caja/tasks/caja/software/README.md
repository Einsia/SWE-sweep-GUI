# Caja fixed runtime

Application version: `MATE caja 1.29.1`.

`install.sh` installs the bundled application for source commit `5382d8fcdf08ac2c833858370ac0176158e37ffe` and its required dependencies. `launcher.sh` starts the installed application.


This package carries a filtered copy of the public runtime archive built from commit `5382d8fcdf08ac2c833858370ac0176158e37ffe`. The filter removes the build's bundled `manuals/` tree, including developer-facing source-revision documents. The separate `manuals.tar.gz` supplies the public upstream man pages. The original archive SHA256 is recorded in `app.json` for provenance. The original build used `/opt/swe-gui/app` as its prefix; installation places the files under `/opt/swe-gui/apps/caja` and supplies that original prefix as a symlink.

The bundled manuals contain only upstream command man pages.
