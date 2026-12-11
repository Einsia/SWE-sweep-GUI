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
[[ "$(uname -m)" == "x86_64" ]]

export HOME=/home/qa
export CLAUDE_CONFIG_DIR=/home/qa/.claude-swe-sweep-gui
export DISABLE_AUTOUPDATER=1
export CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1
root=/home/qa/.local/share/swe-sweep-gui-claude-code
cli="$root/claude"
version='2.1.296 (Claude Code)'
digest=24972e3bc859fab2b46ed4c1e51f7d6130f06d3bd550811a114640de3370d0de
mkdir -p "$root" "$CLAUDE_CONFIG_DIR" /home/qa/work /home/qa/output/agent_runs
chmod 0700 "$CLAUDE_CONFIG_DIR" /home/qa/output/agent_runs

# Install the pinned native distribution; no machine-wide Node upgrade is needed.
if [[ ! -x "$cli" ]] || [[ "$(sha256sum "$cli" | cut -d ' ' -f 1)" != "$digest" ]]; then
  temporary=$(mktemp -d "$root/.install.XXXXXXXX")
  trap 'rm -rf -- "$temporary"' EXIT
  curl --fail --location --retry 3 --connect-timeout 30 --max-time 600 \
    'https://registry.npmjs.org/@anthropic-ai/claude-code-linux-x64/-/claude-code-linux-x64-2.1.296.tgz' \
    --output "$temporary/claude-code.tgz"
  tar -xzf "$temporary/claude-code.tgz" -C "$temporary" --no-same-owner package/claude
  printf '%s  %s\n' "$digest" "$temporary/package/claude" | sha256sum --check --status
  install -m 0755 "$temporary/package/claude" "$root/claude.new"
  mv -f "$root/claude.new" "$cli"
fi

[[ "$("$cli" --version)" == "$version" ]]
"$cli" --version
