#!/usr/bin/env python3
"""Call a configured Responses provider for one prepared SWESweepGUI Judge prompt."""

from __future__ import annotations

import argparse
import http.client
import ipaddress
import json
import math
import os
from pathlib import Path
import re
import ssl
import sys
import tempfile
import time
from urllib.parse import urlsplit

try:
    import tomllib
except ModuleNotFoundError:
    import tomli as tomllib


MAX_REPLY_BYTES = 64 * 1024 * 1024
RETRYABLE_STATUS = frozenset((408, 409, 429, 500, 502, 503, 504))
QUOTA_CODES = frozenset(("insufficient_quota", "quota_exceeded", "billing_hard_limit_reached"))


class ClientError(Exception):
    def __init__(self, message: str, *, retryable: bool = False) -> None:
        super().__init__(message)
        self.retryable = retryable


def provider_endpoint(config_path: Path) -> tuple[str, str, int, str]:
    with config_path.open("rb") as stream:
        config = tomllib.load(stream)
    name = config.get("model_provider")
    providers = config.get("model_providers")
    if not isinstance(name, str) or not isinstance(providers, dict):
        raise ClientError("provider config has no selected model provider")
    provider = providers.get(name)
    if not isinstance(provider, dict) or provider.get("wire_api", "responses") != "responses":
        raise ClientError("selected provider must use the Responses API")
    base_url = provider.get("base_url")
    if not isinstance(base_url, str):
        raise ClientError("selected provider has no base_url")
    parsed = urlsplit(base_url)
    if (not parsed.hostname or parsed.username or parsed.password or parsed.query or parsed.fragment
            or not parsed.path.rstrip("/").endswith("/v1")):
        raise ClientError("provider base_url must end in /v1 without credentials or query")
    try:
        loopback = parsed.hostname == "localhost" or ipaddress.ip_address(parsed.hostname).is_loopback
    except ValueError:
        loopback = parsed.hostname == "localhost"
    if parsed.scheme != "https" and not (parsed.scheme == "http" and loopback):
        raise ClientError("provider base_url must use HTTPS except for loopback")
    try:
        port = parsed.port or (443 if parsed.scheme == "https" else 80)
    except ValueError as exc:
        raise ClientError("provider base_url has an invalid port") from exc
    return parsed.scheme, parsed.hostname, port, parsed.path.rstrip("/") + "/responses"


def _socket_timeout(connection: http.client.HTTPConnection, deadline: float,
                    response: http.client.HTTPResponse | None = None) -> None:
    remaining = deadline - time.monotonic()
    if remaining <= 0:
        raise ClientError("Judge provider deadline exceeded")
    if connection.sock is not None:
        connection.sock.settimeout(remaining)
    # HTTP/1.0 and Connection: close detach the socket from the connection.
    if response is not None and response.fp is not None:
        response.fp.raw._sock.settimeout(remaining)


def request_response(endpoint: tuple[str, str, int, str], key: str, model: str,
                     effort: str, prompt: str, deadline: float) -> tuple[int, str, bytes]:
    scheme, host, port, path = endpoint
    remaining = deadline - time.monotonic()
    if remaining <= 0:
        raise ClientError("Judge provider deadline exceeded")
    connection_class = http.client.HTTPSConnection if scheme == "https" else http.client.HTTPConnection
    kwargs = {"context": ssl.create_default_context()} if scheme == "https" else {}
    connection = connection_class(host, port, timeout=min(30, remaining), **kwargs)
    payload = json.dumps({
        "model": model, "reasoning": {"effort": effort}, "input": prompt,
        "tools": [], "tool_choice": "none", "stream": True,
    }, ensure_ascii=False).encode("utf-8")
    raw = bytearray()
    try:
        connection.request("POST", path, body=payload, headers={
            "Authorization": "Bearer " + key,
            "Content-Type": "application/json",
            "Accept": "text/event-stream, application/json",
            "Accept-Encoding": "identity",
        })
        _socket_timeout(connection, deadline)
        reply = connection.getresponse()
        content_type = reply.getheader("Content-Type", "").split(";", 1)[0].strip().lower()
        while True:
            _socket_timeout(connection, deadline, reply)
            chunk = reply.read1(64 * 1024)
            if not chunk:
                break
            raw.extend(chunk)
            if len(raw) > MAX_REPLY_BYTES:
                raise ClientError("provider reply exceeds size limit")
        return reply.status, content_type, bytes(raw)
    except (OSError, http.client.HTTPException) as exc:
        raise ClientError("provider transport failed", retryable=True) from exc
    finally:
        connection.close()


def _error_code(raw: bytes) -> str | None:
    try:
        payload = json.loads(raw)
    except (ValueError, UnicodeDecodeError):
        return None
    if not isinstance(payload, dict) or not isinstance(payload.get("error"), dict):
        return None
    code = payload["error"].get("code")
    return code if isinstance(code, str) else None


def check_http_status(status: int, raw: bytes) -> None:
    if status == 200:
        return
    code = _error_code(raw)
    if status in (401, 403):
        raise ClientError("provider authentication or access rejected")
    if code in QUOTA_CODES:
        raise ClientError("provider quota exhausted")
    if status in (400, 404, 422):
        raise ClientError("provider rejected Judge model or request")
    raise ClientError(f"provider HTTP {status}", retryable=status in RETRYABLE_STATUS)


def parse_sse(raw: bytes) -> dict:
    try:
        source = raw.decode("utf-8").replace("\r\n", "\n").replace("\r", "\n")
    except UnicodeDecodeError as exc:
        raise ClientError("provider stream is not UTF-8") from exc
    completed = None
    failed = False
    for block in source.split("\n\n"):
        event = ""
        data = []
        for line in block.split("\n"):
            if line.startswith("event:"):
                event = line[6:].strip()
            elif line.startswith("data:"):
                data.append(line[5:].lstrip(" "))
        if not data or data == ["[DONE]"]:
            continue
        try:
            payload = json.loads("\n".join(data))
        except ValueError as exc:
            raise ClientError("provider stream contains invalid JSON") from exc
        if not isinstance(payload, dict):
            raise ClientError("provider stream contains invalid event")
        kind = event or payload.get("type")
        if kind == "response.completed":
            completed = payload.get("response")
        elif kind in ("response.failed", "response.incomplete", "error"):
            failed = True
    if failed:
        raise ClientError("provider reported failed or incomplete response")
    if not isinstance(completed, dict):
        raise ClientError("provider stream has no completed response")
    return completed


def final_text(raw: bytes, content_type: str) -> str:
    if content_type == "text/event-stream" or raw.lstrip().startswith((b"event:", b"data:")):
        response = parse_sse(raw)
    else:
        try:
            response = json.loads(raw)
        except (ValueError, UnicodeDecodeError) as exc:
            raise ClientError("provider returned invalid JSON") from exc
    if (not isinstance(response, dict) or response.get("status") != "completed"
            or response.get("error") or response.get("incomplete_details")):
        raise ClientError("provider response did not complete")
    output = response.get("output")
    if not isinstance(output, list):
        raise ClientError("completed response has no output list")
    parts = []
    for item in output:
        if not isinstance(item, dict):
            raise ClientError("provider output item is invalid")
        if item.get("type") == "reasoning":
            continue
        if item.get("type") != "message" or item.get("role") != "assistant":
            raise ClientError("provider returned non-text output")
        if item.get("status", "completed") != "completed":
            raise ClientError("assistant message did not complete")
        content = item.get("content")
        if not isinstance(content, list):
            raise ClientError("assistant message has no content list")
        for part in content:
            if not isinstance(part, dict) or part.get("type") != "output_text" or not isinstance(part.get("text"), str):
                raise ClientError("assistant message contains non-text or refused content")
            parts.append(part["text"])
    result = "".join(parts)
    if not result.strip():
        raise ClientError("completed response has no final assistant text")
    return result


def atomic_answer(path: Path, value: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    fd, name = tempfile.mkstemp(prefix=".judge-answer-", dir=path.parent)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as stream:
            stream.write(value)
        os.replace(name, path)
    finally:
        if os.path.exists(name):
            os.unlink(name)


def run(provider_config: Path, api_key_file: Path | None, model: str, reasoning_effort: str,
        timeout_seconds: float, max_attempts: int, prompt_file: Path, answer: Path,
        api_key_env: str | None = None) -> None:
    protected = {provider_config.resolve(), prompt_file.resolve()}
    if api_key_file:
        protected.add(api_key_file.resolve())
    if answer.resolve() in protected:
        raise ClientError("Judge answer path overlaps an input or credential")
    answer.unlink(missing_ok=True)
    if not model.strip() or not reasoning_effort.strip():
        raise ClientError("Judge model and reasoning effort are required")
    if not math.isfinite(timeout_seconds) or timeout_seconds <= 0 or max_attempts < 1:
        raise ClientError("timeout and max attempts must be positive")
    if bool(api_key_file) == bool(api_key_env):
        raise ClientError("select exactly one API key source")
    if api_key_file and (api_key_file.is_symlink() or not api_key_file.is_file()):
        raise ClientError("API key file must be a regular file")
    if api_key_env and not re.fullmatch(r"[A-Z][A-Z0-9_]*", api_key_env):
        raise ClientError("invalid API key environment variable name")
    key = (api_key_file.read_text(encoding="utf-8").strip() if api_key_file
           else os.environ.get(api_key_env, ""))
    if not key or "\r" in key or "\n" in key:
        raise ClientError("API key file has invalid format")
    endpoint = provider_endpoint(provider_config)
    prompt = prompt_file.read_text(encoding="utf-8")
    if not prompt.strip():
        raise ClientError("Judge prompt is empty")
    deadline = time.monotonic() + timeout_seconds
    for attempt in range(max_attempts):
        try:
            status, content_type, raw = request_response(
                endpoint, key, model, reasoning_effort, prompt, deadline)
            check_http_status(status, raw)
            atomic_answer(answer, final_text(raw, content_type))
            return
        except ClientError as exc:
            if not exc.retryable or attempt == max_attempts - 1:
                raise
            remaining = deadline - time.monotonic()
            if remaining <= 0:
                raise ClientError("Judge provider deadline exceeded") from exc
            time.sleep(min(2 ** attempt, remaining))
    raise ClientError("Judge provider retries exhausted")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--provider-config", type=Path, required=True)
    key_source = parser.add_mutually_exclusive_group(required=True)
    key_source.add_argument("--api-key-file", type=Path)
    key_source.add_argument("--api-key-env")
    parser.add_argument("--model", required=True)
    parser.add_argument("--reasoning-effort", required=True)
    parser.add_argument("--timeout-seconds", type=float, default=600)
    parser.add_argument("--max-attempts", type=int, default=3)
    parser.add_argument("--prompt", type=Path, required=True)
    parser.add_argument("--answer", type=Path, required=True)
    args = parser.parse_args()
    try:
        run(args.provider_config, args.api_key_file, args.model, args.reasoning_effort,
            args.timeout_seconds, args.max_attempts, args.prompt, args.answer,
            args.api_key_env)
    except (ClientError, OSError, ValueError, UnicodeError, tomllib.TOMLDecodeError) as error:
        # Do not print exception details: paths and provider errors can include credentials.
        message = str(error) if isinstance(error, ClientError) else "local configuration or I/O failed"
        print("judge client: " + message, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
