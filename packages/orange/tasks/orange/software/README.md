# Orange software and environment

`install.sh` installs the bundled Orange runtime for Ubuntu 22.04 x86_64 and Python 3.10. It verifies the archive, member paths, symlink targets, Python ABI, Qt libraries and installed files. The application is installed at `/opt/swe-gui/apps/orange`; the launcher is `/opt/swe-gui/bin/orange`. Ubuntu system libraries and Python 3.10 come from APT.

The source commit is `52df1662b15fd869a5a32668740da5729785d33f`; the application version is `3.38.0.dev0+unknown`. The bundle includes CPython ABI `cp310`, PyQt5 `5.15.11` and Qt `5.15.14`. `runtime-provenance.json` records source and archive identities and the dependency lock.


`manuals.tar.gz` contains the offline manual. Work in `/home/qa/work` and write the report to `/home/qa/output/qa_report.html`.
