#!/usr/bin/env bash
set -euo pipefail

if [[ "$EUID" -eq 0 ]]; then
  helper=/home/qa/.local/share/swe-sweep-gui-agent/submission.py
  [[ -f "$helper" && ! -L "$helper" ]]
  chmod 0755 "$helper"
  ln -sfn "$helper" /usr/local/bin/swe-sweep-gui-submit
  exec runuser -u qa -- /bin/bash -s < "$0"
fi
[[ "$(id -un)" == "qa" ]]

export HOME=/home/qa
root=/home/qa/.local/share/swe-sweep-gui-codex
cli="$root/node_modules/@openai/codex-linux-x64/vendor/x86_64-unknown-linux-musl/bin/codex"
[[ "$(uname -m)" == "x86_64" ]]
mkdir -p "$root" /home/qa/.cache/npm /home/qa/.codex-swe-sweep-gui \
  /home/qa/work /home/qa/output/agent_runs
chmod 0700 /home/qa/.codex-swe-sweep-gui /home/qa/output/agent_runs

if [[ ! -x "$cli" ]] || [[ "$("$cli" --version 2>/dev/null)" != "codex-cli 0.153.2" ]]; then
  command -v npm >/dev/null
  npm install --prefix "$root" --no-audit --no-fund --no-progress \
    --package-lock=false --save=false --engine-strict=false @openai/codex@0.153.2
fi

[[ "$("$cli" --version)" == "codex-cli 0.153.2" ]]
"$cli" --version
