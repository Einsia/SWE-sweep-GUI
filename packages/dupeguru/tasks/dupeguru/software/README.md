# dupeGuru software payload

The fixed runtime archive is the selected public build of commit `70d956b4f8c26d2002663e871172b3697e52b2ba`, observed as version 4.3.1. `install.sh` extracts that archive, installs the recorded Python and Qt image-format dependencies on Ubuntu 22.04, and records the installed module hashes. `launcher.sh` opens the actual Qt application as the desktop user. The installer also places a local Help index at `runtime/help/en/index.html`, where the fixed application's Help action looks first. It links to the five packaged offline manual chapters.
