# Godot Engine Fixed Build

Source commit: `b7666f8f69de15e8af8a56e55d0ff2853a67ff86`. Application version: `4.8.beta.custom_build.b7666f8f6`.

The installer places the binary under `/opt/swe-gui/apps/godot` and a desktop launcher at `/opt/swe-gui/bin/godot`.

The ordinary starter project from the same frozen recipe is installed at `/home/qa/work/godot-sample`; a no-argument launch opens its `Main.tscn` in the editor. Arguments are passed to the pinned binary for normal Godot CLI use.

## Additional ordinary input fixtures

The installer copies `fixtures/` to `/opt/swe-gui/fixtures/godot/`. These are ordinary input projects. Copy a project to a disposable writable working directory before changing it.

- `audio-playback/`
- `csg-sphere/`
- `light-import/`
- `mesh-import/`
- `physics-thread/`
- `random-range/`
- `rtl-gradient/`
- `scene-rename/`
- `shadow-atlas/`

Evaluation drivers are under `../reference/materials/`. The standalone shadow-atlas measurement project is `../reference/materials/shadow-atlas/`; copy it to a writable directory before running it.
