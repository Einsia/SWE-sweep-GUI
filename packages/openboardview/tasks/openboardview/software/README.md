# OpenBoardView software payload

Source commit: `3bb464e879da454d12385f6bcb09f13787e9e39f`.

The installed app is version 9.95.2.

`install.sh` verifies the archive and binary, installs Ubuntu 22.04 runtime libraries and Evince for the application's PDF bridge, places the program at `/opt/swe-gui/apps/openboardview`, and creates `/opt/swe-gui/bin/openboardview`. On a no-argument launch, the launcher copies the ordinary board to the user's writable `~/.local/share/openboardview/` directory so OpenBoardView can create its annotation sidecar. The manual is the 18-page PDF from the same fixed source revision; completeness against every application feature is unverified.
