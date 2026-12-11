# Bug QA Report

## Basic Information

- Software Under Test: Carla
- Software Version: Carla 2.6.0-alpha1, pinned commit 6157a6e85dd667db60d2eea29b253cbacbf1d3e7
- Shared Test Environment: Ubuntu 22.04.3 LTS, Linux 5.15.0-100-generic x86_64, GNOME/Xorg 1920 x 1080, en_US.UTF-8 command locale, Qt 5.15.3 and PyQt 5.15.6. Guest system timezone Asia/Hong_Kong with observed local offset +08:00; desktop session timezone unknown. The VM command wrapper sets TZ=UTC for its own process tree.

## Bug List

### BUG-001: A file URL argument opens an error instead of loading a readable Carla project

- Environment and Preconditions:
  A readable working.carxp with one internal QA Tone audio-file plugin is present at /opt/swe-gui/evidence/working.carxp. Carla 2.6.0-alpha1 is installed on Ubuntu 22.04.3/Xorg; its desktop entry declares the Carla project MIME type and uses Exec=carla %u.

- Steps to Reproduce:
  1. Run /opt/swe-gui/app/bin/carla /opt/swe-gui/evidence/working.carxp and confirm that the Rack shows QA Tone.
  2. Start a separate Carla process with /opt/swe-gui/app/bin/carla file:///opt/swe-gui/evidence/working.carxp. Inspect the opened window and any error dialog.

- Expected Behavior:
  The file URL resolves to the same readable project, so Carla should load QA Tone as it does with the absolute path.

- Basis for Expected Behavior:
  The installed carla.desktop entry declares application/x-carla-project and uses Exec=carla %u, whose URL argument form permits file:// input. Both arguments identify the same existing file; the ordinary path control demonstrates that the project is readable and valid.

- Actual Behavior:
  The absolute-path control loaded QA Tone. The file:// invocation opened a Carla window with an empty Rack and an Error dialog stating “Failed to load project” and “Requested file does not exist or is not a readable file.”

- Affected Workflow and User Impact:
  A saved Carla session passed as a file URL cannot be loaded through this invocation. The observed result requires the user to choose a different open route; no further session data loss was tested.

- Reproducibility:
  Consistently reproducible

### BUG-002: A LADSPA plugin's selected Rack color disappears after saving and reopening a project

- Environment and Preconditions:
  Carla 2.6.0-alpha1 at the pinned commit runs on Ubuntu 22.04.3/Xorg. The installed LADSPA SC4 plugin (sc4_1882.so) is available in Add New, and a valid working.carxp project containing QA Tone is open.

- Steps to Reproduce:
  1. Add LADSPA SC4 to the Rack. Right-click its row, choose Change Color, select the red basic swatch, and confirm that the SC4 row turns red.
  2. Use Save As to write issue1712-red.carxp. Launch a separate Carla process with that saved project path and inspect SC4 in the newly opened Rack.

- Expected Behavior:
  SC4's selected red Rack color remains after the saved project is reopened.

- Basis for Expected Behavior:
  The Rack exposes Change Color for SC4 and applies the choice immediately. Save As writes the project for later reopening; the issue's documented expectation is that a user-visible plugin color selected in the session persists with that project.

- Actual Behavior:
  SC4 was red in the original session. The saved project contains the SC4 LADSPA plugin but no CarlaColor data. On reopening that exact file in a new Carla process, QA Tone and SC4 loaded, while SC4's row returned to the default dark appearance.

- Affected Workflow and User Impact:
  Color cues assigned to LADSPA plugins are lost on project reopen, so a user must reapply visual organization of the Rack.

- Reproducibility:
  Consistently reproducible

### BUG-003: Reordering Rack plugins transfers a selected color to the wrong plugin

- Environment and Preconditions:
  Carla 2.6.0-alpha1 at the pinned commit runs on Ubuntu 22.04.3/Xorg. A valid project has QA Tone above LADSPA SC4 in the Rack, both initially using the default dark color.

- Steps to Reproduce:
  1. Right-click SC4, choose Change Color, select the red basic swatch, and confirm that SC4 alone becomes red.
  2. Right-click SC4 again and choose Move Up. Compare the two plugin names and their row colors.

- Expected Behavior:
  SC4 moves above QA Tone and remains red; QA Tone stays at its original default color.

- Basis for Expected Behavior:
  Change Color applies to the named SC4 row. Move Up changes its order. A plugin-specific visual property should remain attached to that plugin when the order changes.

- Actual Behavior:
  Before the move, the lower SC4 row was red and the upper QA Tone row was dark. After the move, the upper SC4 row was dark and the lower QA Tone row was red.

- Affected Workflow and User Impact:
  Rack colors used to identify plugins become assigned to the wrong plugin after reordering.

- Reproducibility:
  Consistently reproducible

### BUG-004: Canvas preview edge pan raises a QPoint TypeError in the installed widget

- Environment and Preconditions:
  Pinned Carla 2.6.0-alpha1 on Ubuntu 22.04.3/Xorg with Qt 5.15.3 and PyQt5 5.15.6. Use the installed CanvasPreviewFrame widget with a real QApplication, QGraphicsScene and QGraphicsView; set a 280x160 preview and a 20% view rectangle.

- Steps to Reproduce:
  1. Run the supplied reproduce_preview_pin.py against /opt/swe-gui/app/share/carla/widgets/canvaspreviewframe.py using the VM's Python 3.10.12.
  2. In the harness, move the preview view rectangle to (100.0, 80.0), then request a pan to (-20.0, -20.0), outside the preview edge. Compare the two calls and inspect preview-pin-component.json.

- Expected Behavior:
  The edge pan clamps to the preview boundary and both moves return without a Qt constructor error.

- Basis for Expected Behavior:
  CanvasPreviewFrame._moveViewRect has explicit boundary clamping and cursor recentering for out-of-range coordinates. The immediate post-pin fix commit 57dc14e identifies this float-to-QPoint edge case and its intended integer conversion.

- Actual Behavior:
  The in-bounds control returned. The edge-pan call raised TypeError at canvaspreviewframe.py:371 because QPoint(int, int) received a float for argument 1.

- Affected Workflow and User Impact:
  The widget cannot complete an edge pan after reaching this branch; the handler aborts before updating the view center.

- Reproducibility:
  Consistently reproducible

### BUG-005: The first LADSPA addition fails with an undefined haveLRDF variable

- Environment and Preconditions:
  Carla 2.6.0-alpha1 at commit 6157a6e on Ubuntu 22.04.3/Xorg. Start a fresh Carla process with the SC4 LADSPA plugin from swh-plugins 0.4.17-2 installed and visible in Add New.

- Steps to Reproduce:
  1. In a fresh Carla process, refresh the plugin browser, find SC4 LADSPA ID 1882, and add it once. Inspect the Rack and Logs.
  2. Without restarting Carla, add the same SC4 plugin again and inspect the Rack.

- Expected Behavior:
  A listed, installed LADSPA plugin should load on the first Add New action and appear in the Rack without a Python exception.

- Basis for Expected Behavior:
  The browser discovers SC4 and the same-process second Add New successfully loads the same binary. The first path in the pinned host calls maybeLoadRDFs with an undefined haveLRDF variable before the plugin is shown.

- Actual Behavior:
  The first Add New left the Rack empty and Logs showed NameError: name 'haveLRDF' is not defined in carla_host.py maybeLoadRDFs. The second Add New in the same process loaded SC4 into the Rack.

- Affected Workflow and User Impact:
  A user selecting a discovered LADSPA plugin for the first time in this process sees no plugin added and must repeat the action.

- Reproducibility:
  Consistently reproducible
