# FeatherPad runtime

`install.sh` installs the bundled FeatherPad 1.6.3 runtime from commit `e8fd9e5672869e318972f89ba0813006fee77383` and the included Fcitx5 Qt 6 input plugin. Ubuntu runtime package versions are pinned in `runtime-dependencies.txt`; plugin and application hashes are recorded in `provenance/runtime.json`.

The launcher starts Fcitx5 for the desktop user. Select Hangul through the desktop input method menu or use `fcitx5-remote -s hangul` and `fcitx5-remote -o`.
