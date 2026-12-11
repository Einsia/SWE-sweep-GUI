#!/usr/bin/env bash
set -Eeuo pipefail

app_dir=/opt/swe-gui/apps/openjump
work_dir=/home/qa/work
settings_dir=/home/qa/.openjump-swe-sweep-gui
export MATERIALS_DIR=/opt/swe-gui/materials/openjump
export EVIDENCE_DIR="$settings_dir/evidence"
mkdir -p "$work_dir" "$settings_dir" "$EVIDENCE_DIR"
cd "$work_dir"
export DISPLAY=${DISPLAY:-:0}
exec /usr/lib/jvm/java-17-openjdk-amd64/bin/java -Xmx3g \
  --add-exports=java.desktop/com.sun.java.swing.plaf.motif=ALL-UNNAMED \
  --add-exports=java.desktop/com.sun.java.swing.plaf.gtk=ALL-UNNAMED \
  -Djava.system.class.loader=com.vividsolutions.jump.workbench.plugin.PlugInClassLoader \
  -Dlog.dir="$settings_dir/" \
  -Dlog4j.configuration="file:$app_dir/config/log4j.xml" \
  -cp "$app_dir/classes:$app_dir/lib/*" SmokeLauncher \
  -default-plugins "$app_dir/config/default-plugins.xml" \
  -extensions-directory "$app_dir/extensions" \
  -state "$settings_dir" -i18n en_US
