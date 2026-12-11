"""CLI-specific commands, private configuration, and normalized event evidence."""

from __future__ import annotations

import json
from pathlib import Path


RELAY_CA = "/opt/swe-gui/network/relay-ca.pem"


def _environment(source) -> dict[str, str]:
    # Clear credentials and provider selection inherited from any other backend.
    prefixes = ("CODEX_", "CLAUDE_", "ANTHROPIC_", "OPENAI_")
    env = {name: value for name, value in source.items() if not name.startswith(prefixes)}
    env.pop("MAX_THINKING_TOKENS", None)
    env.update(HOME="/home/qa", DISPLAY=":0", NODE_EXTRA_CA_CERTS=RELAY_CA,
               NO_PROXY="127.0.0.1,localhost,swe-sweep-gui-model-relay.test")
    return env


class CodexBackend:
    key = "codex"
    version = "codex-cli 0.153.2"

    def __init__(self, binary: str, home: str):
        self.binary, self.home = binary, home

    def config_files(self) -> tuple[Path, ...]:
        return tuple(Path(self.home) / name for name in ("config.toml", "auth.json"))

    def validate_effort(self, effort: str) -> None:
        if not effort:
            raise ValueError("Codex requires an explicit reasoning effort")

    def environment(self, source) -> dict[str, str]:
        env = _environment(source)
        env.update(CODEX_HOME=self.home, CODEX_CA_CERTIFICATE=RELAY_CA)
        return env

    def command(self, model: str, effort: str, system: Path) -> list[str]:
        return [self.binary, "exec", "--skip-git-repo-check",
                "--dangerously-bypass-approvals-and-sandbox", "--json",
                "-m", model, "-c", f'model_reasoning_effort="{effort}"']

    def turn_command(self, base: list[str], folder: Path, session: str | None) -> list[str]:
        command = base.copy()
        if session:
            command.insert(2, "resume")
        command += ["-o", str(folder / "final_message.md")]
        return command + ([session, "-"] if session else ["-"])

    def events(self, path: Path) -> dict:
        return codex_events(path)


class ClaudeCodeBackend:
    key = "claude-code"
    version = "2.1.296 (Claude Code)"

    def __init__(self, binary: str, home: str):
        self.binary, self.home = binary, home

    def config_files(self) -> tuple[Path, ...]:
        return (Path(self.home) / "settings.json",)

    def validate_effort(self, effort: str) -> None:
        if effort not in ("", "low", "medium", "high", "xhigh", "max"):
            raise ValueError("unsupported Claude Code effort")

    def environment(self, source) -> dict[str, str]:
        env = _environment(source)
        settings = json.loads(self.config_files()[0].read_text(encoding="utf-8"))
        configured = settings.get("env", {})
        if not isinstance(configured, dict) or not all(
                isinstance(name, str) and isinstance(value, str)
                for name, value in configured.items()):
            raise ValueError("invalid Claude Code environment settings")
        # The relay-created settings contain only a short-lived guest credential.
        env.update(configured)
        env.update(CLAUDE_CONFIG_DIR=self.home, DISABLE_AUTOUPDATER="1",
                   CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC="1",
                   DISABLE_TELEMETRY="1", DISABLE_ERROR_REPORTING="1",
                   CLAUDE_CODE_DISABLE_BACKGROUND_TASKS="1",
                   CLAUDE_CODE_DISABLE_OFFICIAL_MARKETPLACE_AUTOINSTALL="1",
                   NODE_EXTRA_CA_CERTS=RELAY_CA)
        return env

    def command(self, model: str, effort: str, system: Path) -> list[str]:
        command = [self.binary, "--print", "--output-format", "stream-json", "--verbose",
                   "--dangerously-skip-permissions", "--permission-prompts", "none",
                   "--tools", "Bash,Read,Edit,Write,Glob,Grep,NotebookEdit", "--model", model,
                   "--append-system-prompt-file", str(system),
                   "--settings", str(self.config_files()[0]), "--setting-sources", "",
                   "--strict-mcp-config", "--mcp-config", '{"mcpServers":{}}']
        if effort:
            command += ["--effort", effort]
        return command

    def turn_command(self, base: list[str], folder: Path, session: str | None) -> list[str]:
        # Print mode reads the text prompt from stdin; '-' would be a literal prompt.
        return base + (["--resume", session] if session else [])

    def events(self, path: Path) -> dict:
        return claude_events(path)


def codex_events(path: Path) -> dict:
    ids: set[str] = set()
    terminal: list[str] = []
    errors: list[str] = []
    output_tokens = 0
    tools = 0
    with path.open(encoding="utf-8", errors="replace") as stream:
        for line in stream:
            try:
                event = json.loads(line)
            except json.JSONDecodeError:
                continue
            if not isinstance(event, dict):
                continue
            kind = event.get("type")
            if kind == "thread.started":
                ids.add(str(event.get("thread_id")))
            elif kind == "turn.completed":
                output_tokens += (event.get("usage") or {}).get("output_tokens") or 0
            elif kind in ("item.started", "item.updated", "item.completed") and (
                    event.get("item") or {}).get("type") not in ("agent_message", "reasoning", "error"):
                # Treat unknown and completed-only activity conservatively: a new
                # item type must not silently permit an unsafe fresh-session retry.
                tools += 1
            elif kind == "item.completed" and (event.get("item") or {}).get("type") == "error":
                errors.append(str((event.get("item") or {}).get("message") or ""))
            if kind in ("turn.completed", "turn.failed", "error"):
                terminal.append(kind)
                if kind != "turn.completed":
                    errors.append(str(event.get("message") or event.get("error") or ""))
    return {"thread_ids": sorted(ids), "terminal_events": terminal,
            "error_messages": errors, "output_tokens": output_tokens,
            "tool_actions": tools}



def claude_events(path: Path) -> dict:
    """Normalize stream-json without trusting an exit code as completion evidence."""
    ids: set[str] = set()
    terminal: list[str] = []
    errors: list[str] = []
    tools = 0
    result_tokens = None
    message_tokens: dict[str, int] = {}
    final_message = ""
    with path.open(encoding="utf-8", errors="replace") as stream:
        for index, line in enumerate(stream):
            try:
                event = json.loads(line)
            except json.JSONDecodeError:
                continue
            if not isinstance(event, dict):
                continue
            if "session_id" in event:
                ids.add(str(event["session_id"]))
            kind = event.get("type")
            if kind == "assistant":
                message = event.get("message") or {}
                if not isinstance(message, dict):
                    tools += 1
                    continue
                usage = message.get("usage") or {}
                tokens = usage.get("output_tokens", 0) if isinstance(usage, dict) else 0
                if type(tokens) is int and tokens >= 0:
                    key = str(message.get("id") or index)
                    message_tokens[key] = max(message_tokens.get(key, 0), tokens)
                for content in message.get("content") or []:
                    if not isinstance(content, dict) or content.get("type") not in (
                            "text", "thinking", "redacted_thinking"):
                        # Include unknown blocks: they must not permit a fresh-session retry.
                        tools += 1
                if event.get("error"):
                    errors.append(str(event["error"]))
            elif kind == "user":
                message = event.get("message") or {}
                if isinstance(message, dict) and isinstance(message.get("content"), list):
                    tools += sum(isinstance(item, dict) and item.get("type") == "tool_result"
                                 for item in message["content"])
            elif kind == "stream_event":
                event_body = event.get("event") or {}
                block = event_body.get("content_block") or {}
                if event_body.get("type") == "content_block_start" and block.get("type") in (
                        "tool_use", "server_tool_use"):
                    tools += 1
            elif kind == "result":
                success = event.get("subtype") == "success" and event.get("is_error") is False
                terminal.append("turn.completed" if success else "turn.failed")
                usage = event.get("usage") or {}
                tokens = usage.get("output_tokens", 0) if isinstance(usage, dict) else 0
                if type(tokens) is int and tokens >= 0:
                    result_tokens = tokens
                if isinstance(event.get("result"), str):
                    final_message = event["result"]
                if not success:
                    details = event.get("errors") or [event.get("error") or event.get("result")
                                                     or event.get("subtype") or "failed result"]
                    if isinstance(details, list):
                        errors.extend(str(item) for item in details)
                    else:
                        errors.append(str(details))
            elif kind == "error":
                terminal.append("error")
                errors.append(str(event.get("message") or event.get("error") or ""))
    return {"thread_ids": sorted(ids), "terminal_events": terminal,
            "error_messages": errors, "output_tokens": (result_tokens if result_tokens is not None
                                                           else sum(message_tokens.values())),
            "tool_actions": tools, "final_message": final_message}
