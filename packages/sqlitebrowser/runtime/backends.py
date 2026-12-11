"""Agent identities and provider validation, independent of Harbor and AWS."""
from __future__ import annotations

from pathlib import Path
try:
    import tomllib
except ModuleNotFoundError:  # Guest/provider system Python 3.10.
    import tomli as tomllib
from urllib.parse import urlsplit

BACKENDS = ("codex", "claude-code")
DEFAULT_BACKEND = "codex"
_SPECS = {
    "codex": {
        "cli_path": "/home/qa/.local/share/swe-sweep-gui-codex/node_modules/@openai/codex-linux-x64/vendor/x86_64-unknown-linux-musl/bin/codex",
        "home": "/home/qa/.codex-swe-sweep-gui", "config_name": "config.toml",
        "auth_name": "auth.json", "version": "0.153.2", "cli_version": "codex-cli 0.153.2",
        "relay_protocol": "responses", "agent_import_path": "runtime.agent:SWESweepGUICodexAgent",
    },
    "claude-code": {
        "cli_path": "/home/qa/.local/share/swe-sweep-gui-claude-code/claude",
        "home": "/home/qa/.claude-swe-sweep-gui", "config_name": "settings.json",
        "auth_name": "settings.json", "version": "2.1.296", "cli_version": "2.1.296 (Claude Code)",
        "relay_protocol": "anthropic", "agent_import_path": "runtime.agent:SWESweepGUICodexAgent",
    },
}


def normalize_backend(value: str = DEFAULT_BACKEND) -> str:
    if value not in BACKENDS:
        raise ValueError(f"Unsupported agent backend: {value!r}; choose codex or claude-code")
    return value


def backend_spec(name: str = DEFAULT_BACKEND) -> dict[str, str]:
    return {"name": normalize_backend(name), **_SPECS[name]}


def validate_effort(backend: str, effort: str | None) -> str:
    backend = normalize_backend(backend)
    if backend == "claude-code" and effort in (None, ""):
        return ""
    supported = (("low", "medium", "high", "xhigh", "max") if backend == "claude-code"
                 else ("low", "medium", "high", "xhigh", "max", "ultra"))
    if effort not in supported:
        raise ValueError(f"{backend} reasoning_effort must be one of {', '.join(supported)}")
    return effort


def load_provider(path: Path, backend: str = DEFAULT_BACKEND) -> dict[str, str | bool]:
    backend = normalize_backend(backend)
    with Path(path).open("rb") as stream:
        data = tomllib.load(stream)
    if backend == "codex":
        name = data.get("model_provider")
        providers = data.get("model_providers")
        provider = providers.get(name) if isinstance(providers, dict) and isinstance(name, str) else None
        if not isinstance(provider, dict) or provider.get("wire_api", "responses") != "responses":
            raise ValueError("Codex provider_config has no selected Responses provider")
        protocol, auth_mode = "responses", "auth_token"
    else:
        provider = data.get("anthropic")
        if not isinstance(provider, dict):
            raise ValueError("Claude Code provider_config requires an [anthropic] table")
        protocol = "anthropic"
        auth_mode = provider.get("auth_mode", "api_key")
        if auth_mode not in ("api_key", "auth_token"):
            raise ValueError("anthropic.auth_mode must be api_key or auth_token")
    disable_thinking = provider.get("disable_thinking", False) if backend == "claude-code" else False
    if type(disable_thinking) is not bool:
        raise ValueError("anthropic.disable_thinking must be a boolean")
    url = provider.get("base_url")
    parsed = urlsplit(url) if isinstance(url, str) else None
    if (parsed is None or parsed.scheme != "https" or not parsed.hostname
            or parsed.username or parsed.password or parsed.query or parsed.fragment
            or any(ch.isspace() for ch in url)):
        raise ValueError("provider base_url must be credential-free HTTPS without query or fragment")
    # Accessing .port rejects malformed/non-numeric values before any cloud work.
    if parsed.port is not None and not 1 <= parsed.port <= 65535:
        raise ValueError("provider port must be 1-65535")
    if parsed.hostname in {"example.com", "api.example.com", "example.org", "example.net"}:
        raise ValueError("provider_config still points to an example endpoint")
    path_part = parsed.path.rstrip("/")
    if backend == "codex" and not path_part.endswith("/v1"):
        raise ValueError("Codex provider base_url must end in /v1")
    if backend == "claude-code" and (path_part.endswith("/v1") or "/v1/messages" in path_part):
        raise ValueError("Anthropic base_url must be the service root or prefix, without /v1/messages or /v1")
    return {"base_url": url.rstrip("/"), "protocol": protocol, "auth_mode": auth_mode,
            "disable_thinking": disable_thinking}
