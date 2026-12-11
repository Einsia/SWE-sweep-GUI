# GanttProject runtime

`install.sh` verifies and installs the bundled GanttProject 3.4.3396 runtime from commit `522cbe9b1519c118ded5d5c18711c7b46cffbb67`. It includes a BellSoft JDK 21.0.9, a quick reference manual, and the ordinary input `sample.gan`.

The installer copies ordinary input fixtures from `fixtures/` to `/opt/swe-gui/fixtures/ganttproject/`. It also verifies and unpacks the included Python 3.10 WebDAV dependencies into `/opt/swe-gui/deps/ganttproject-webdav-python310`. Tests can start WsgiDAV on loopback against disposable copies of the included `.gan` inputs.
