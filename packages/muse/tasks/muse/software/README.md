# MusE Sequencer runtime

`install.sh` installs MusE Sequencer 4.3.0 from source commit `8d1030d2fe2c57eae4d6316e79d86d4a147778e6` for Ubuntu 22.04. It verifies the bundled runtime and installs required dependencies. `launcher.sh` starts the application.

The packaged executable has FluidSynth, LV2 and DSSI disabled. Optional components are installed under `/opt/swe-gui/optional`; use `MUSE_COMPONENT_MODE=fluid` or `MUSE_COMPONENT_MODE=lv2` to select them. The default launcher uses Dummy Audio. For JACK, start `jackd -d dummy -r 44100 -p 512`, then run `MUSE_AUDIO_MODE=jack JACK_NO_START_SERVER=1 /opt/swe-gui/bin/muse`. The installer does not start a permanent JACK daemon.

`manuals.tar.gz` contains offline guidance.
