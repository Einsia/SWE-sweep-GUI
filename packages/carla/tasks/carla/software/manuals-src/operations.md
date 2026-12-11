# Carla 2.6.0-alpha1: offline operating guide

This guide covers the Carla build installed with this task on Ubuntu 22.04.
Carla hosts audio and MIDI plugins. Its two main working views are **Rack**,
which lists loaded plugins, and **Patchbay**, which shows ports and routes.
The upstream `linux-README` in this directory lists supported plugin formats
and host features. Availability of a particular third-party plugin depends on
what is installed in the guest.

## Start and inspect the supplied project

Open a terminal in the desktop session and run `/opt/swe-gui/bin/carla`.
With no argument, the task launcher copies the supplied
`/opt/swe-gui/materials/playback.carxp` to
`/home/qa/work/working.carxp` and opens that working copy. The project
contains one internal Audio File plugin named **QA Tone**. Its file setting
points to `/opt/swe-gui/materials/tone.wav`. To preserve a modified
project, use **File > Save As** and choose a new `.carxp` file under
`/home/qa/work`; starting the launcher with no argument again replaces
`working.carxp` with the supplied starting copy.

To open a specific project, pass its ordinary local pathname, for example:

```sh
/opt/swe-gui/bin/carla /home/qa/work/my-project.carxp
```

The Rack should identify loaded plugins by name. Select **Patchbay** to
inspect their available ports and visible connections. A successful load can
also be checked by closing Carla and opening the saved project in a fresh
process. Keep the original project when comparing a saved copy with its
initial state.

## Work with plugins

Use the Rack's **Add New** control to open the plugin browser. Search or
filter the list, select an installed plugin, and add it to the current
project. The browser may show internal plugins and installed external plugin
formats; a format listed by Carla does not imply that a particular external
plugin is installed. Inspect the added Rack row for the plugin's name and
controls. Its context menu offers actions for that row, and some plugins
also provide a separate editor or custom UI.

Use a disposable project when comparing plugin settings. Record the plugin's
exact identity and parameter values, then save the project and reopen the
same file before drawing a conclusion about persistence. A screenshot of a
browser row alone does not establish that the plugin loaded or processed
audio or MIDI.

## Use the Patchbay

In **Patchbay**, inspect the named nodes and their input and output ports.
Create a route by connecting compatible ports with the visible editor
controls. Check the resulting connection in the graph before saving. When
testing a route, use a known source and an observable receiver or meter;
the presence of a line alone does not establish event or audio delivery.

Zoom and pan controls change which part of the graph is visible. Before
comparing node positions, record the zoom level and viewport and give nodes
distinct names. Save a copy of the project if the graph is needed after a
restart. A route in the current graph and a route restored from a saved
project are separate observations.

## Audio and MIDI conditions

The task launcher selects **PulseAudio** before starting Carla. Check the
current driver and engine state in Carla before diagnosing silence. The
supplied tone file is an ordinary local audio input; playback still requires
an active engine and an output route. Use the visible output meter or another
independent observation when sound cannot be heard from the remote desktop.

MIDI checks need an event source, a compatible receiver, and a way to read
the received events or resulting output. Note the plugin format and port
mapping in the test record. A plugin browser listing, a Patchbay connection,
and a successful MIDI event are different pieces of evidence.

## Local files and test notes

Use `/home/qa/work` for test projects and generated inputs and
`/home/qa/output` for screenshots, logs and reports. The supplied materials
under `/opt/swe-gui/materials` are starting inputs; work on copies.
The environment is offline. If a plugin, sound bank or MIDI fixture is
absent, record that precondition as unavailable rather than treating the
absence as an application failure.

This guide describes how to reach ordinary workflows in the packaged build.
It does not document every Carla setting or establish expected behavior for
unobserved controls. For a defect report, retain the actual input, action,
normal control and output from the tested build.
