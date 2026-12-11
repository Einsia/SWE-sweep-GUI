# Running a task

## Prepare assets

From the SWE-sweep-GUI checkout root, follow the [asset download instructions](../../../README.md) and fetch this task's materials:

```sh
../swe-sweep-gui-assets-venv/bin/python tools/fetch_assets.py darktable --cache-dir ../swe-sweep-gui-hf-cache
```

If the complete materials are already present locally, no download is needed. Then run the following bootstrap and controller commands from this package directory.

Install the controller dependencies into an environment outside the checkout:

```sh
bash bootstrap.sh ../../../swe-sweep-gui-venv
```

Create a private configuration directory outside the checkout and copy the examples:

```sh
install -d -m 700 ../../../swe-sweep-gui-config
cp config/run.example.json ../../../swe-sweep-gui-config/run.json
cp config/provider.example.toml ../../../swe-sweep-gui-config/provider.toml
cp config/aws.example.env ../../../swe-sweep-gui-config/aws.env
```

For a standalone task package, choose equivalent absolute paths outside its directory. Set the agent and Judge model identifiers and provider endpoints. The copied `run.json` reads `CODEX_API_KEY` from the controller shell for both the agent and Judge. Export it before `check` and `run`, loading it from a private file outside the checkout:

```sh
export CODEX_API_KEY="$(cat /absolute/path/to/private-api-key.txt)"
```

To use key files in `run.json` instead, replace `api_key_env` with `api_key_file` in each section you switch (`agent` and/or `judge`). Each section must select exactly one key source; the two sections may use different credentials. File paths in `run.json` are relative to the configuration file. Use the public desktop AMI settings in `aws.example.env` or [build your own image](IMAGES.md); fill in your AWS network and key pair. Keep configuration, credentials and run outputs outside the checkout.

```sh
../../../swe-sweep-gui-venv/bin/python -B run.py check --config ../../../swe-sweep-gui-config/run.json
../../../swe-sweep-gui-venv/bin/python -B run.py run --config ../../../swe-sweep-gui-config/run.json --output ../../../swe-sweep-gui-output
```

The `check` command checks configuration and available dependencies. The `run` command creates EC2 resources and invokes the configured agent and Judge. Use a new output directory for each run.

## Agent and submission

Codex is the default backend. Select `agent.backend = "claude-code"` or pass `--agent claude-code` to use Claude Code. The pinned CLI versions are documented in `config/package.json`. Codex uses a Responses-compatible provider; Claude Code needs an Anthropic Messages-compatible endpoint supporting streaming, tools and images. Judge settings are independent and use Responses.

The agent has up to 21,600 seconds from its first process start. The task permits offline GUI, command-line and script testing under the restrictions in `tasks/`. The agent saves `qa_report.html` and `coverage.html`, then runs `swe-sweep-gui-submit` with no arguments. A valid submission ends testing. A normal conversational reply does not submit. At the deadline, the runner stops testing and collects the latest saved files; it does not grant extra writing time.

Recognized transient model or network failures may resume the same session within its original budget. Unclassified failed turns stop for operator review. Authentication, invalid configuration and other permanent errors remain terminal. Controller, relay and primary SSH failures are not a general restart mechanism.

## Resource finalization

The default `execution.on_finish = "stop"` stops the task instance and retains its disks. Select `cleanup` to remove resources owned by that run. Inspect the run's final status; a Judge score does not by itself establish successful resource cleanup. Runtime records and any generated trajectories belong in the external output directory.
