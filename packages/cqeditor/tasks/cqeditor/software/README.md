# CQ-editor fixed runtime

This package installs the public, frozen runtime from the passed build of commit
`06648c3f17a1ea74af3f757a5d4a62bbfd0ebb6b` on Ubuntu 22.04 x86_64.
The installer checks the archive, build receipt, observed version and installed
CQ-editor module identity. The `/opt/swe-gui/app` compatibility link preserves
the archived virtual environment's absolute shebangs; the managed installation
and receipt live under `/opt/swe-gui/apps/cqeditor`.

The installer preserves archive permissions and makes the public runtime and manual trees readable by the `qa` user.
