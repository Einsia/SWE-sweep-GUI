# Zettlr runtime

`install.sh` installs Zettlr 4.6.0 from source commit `4f0d60727dc061f2888b3961c6b35e5b528cef17` for Ubuntu 22.04. It verifies the bundled runtime and installs required dependencies. `launcher.sh` starts the application.

The package includes an offline LanguageTool 6.6 server with Eclipse Temurin JRE 17.0.21.1. Run `/opt/swe-gui/apps/zettlr/tools/lt_service.sh` as `qa` to serve grammar checks on loopback port 8081. A separate request recorder at `/opt/swe-gui/apps/zettlr/tools/lt_request_recorder.py` uses loopback port 8093 and records request metadata without document text. Both services run in the foreground and stop with Ctrl-C.

The LanguageTool ZIP and Temurin JRE archive retain their upstream licenses and notices. Their SHA-256 values are recorded in the package metadata.

`manuals.tar.gz` contains offline guidance.
