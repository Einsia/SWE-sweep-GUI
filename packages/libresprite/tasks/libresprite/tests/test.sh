#!/bin/sh
set -eu
# Validate submission artifacts. Semantic scoring runs on the control host.
exec python3 /opt/swe-gui/task/validate_report.py \
  --report /home/qa/output/qa_report.html \
  --coverage /home/qa/output/coverage.html \
  --template /opt/swe-gui/task/report_template.html
