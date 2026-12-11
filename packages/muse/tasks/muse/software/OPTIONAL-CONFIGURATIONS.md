# Optional observed configurations

The primary archive is the selected fixed-pin FluidSynth-OFF/LV2-OFF binary.
The package also provides an isolated `fluid_synth.so` MESS module and a
separate LV2/GTK2-enabled MusE host with DISTRHO Vitalium LV2 and X11UI. The
observed host source commit was `8d1030d2fe2c57eae4d6316e79d86d4a147778e6`; the
Vitalium source clone was `d3b62da2e83c69b0866af5bb2e29ac78dc8014cf`.

The installer extracts the exact task-owned observed module, enabled host
stage and Vitalium LV2 bundle from `assets/observed-enabled-bundle.tar.gz`.
Their source paths, checksums and build identities are in `observed-assets.json`.
The FluidSynth route is `MUSE_COMPONENT_MODE=fluid /opt/swe-gui/bin/muse`;
the LV2 route is `MUSE_COMPONENT_MODE=lv2 /opt/swe-gui/bin/muse`. Combine
either with `MUSE_AUDIO_MODE=jack` and the user-started JACK server described
in README.md when the reference needs JACK input/output. The LV2 launcher
sets `APPDIR` to `/opt/swe-gui/optional/lv2-root`, whose compiled-prefix
`opt/swe-gui/app` link points to the enabled host at
`/opt/swe-gui/optional/lv2-host`. It also sets `LD_LIBRARY_PATH` and
`LV2_PATH` for that host.
The original disabled executable remains the default mode.

The standalone `optional-build.sh` may rebuild from source with network access
under `/opt/swe-gui/rebuilt`. It does not replace the observed files and
is not evidence of byte identity.
