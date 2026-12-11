#!/usr/bin/env python3
"""Loopback TLS relay to one fixed Anthropic Messages API gateway.

The guest holds only an expiring relay token. Upstream credentials stay on the
host; redirects, remote media, MCP servers and provider-executed tools are denied.
"""
from __future__ import annotations

import argparse
from datetime import datetime, timezone
import hmac
import http.client
import json
import os
from pathlib import Path
import re
import ssl
import sys
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlsplit

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from runtime.backends import load_provider

MAX_BODY = 512_000_000
PATHS = frozenset(("/v1/messages", "/v1/messages/count_tokens"))
RESPONSE_HEADERS = frozenset(("content-type", "content-encoding", "retry-after", "retry-after-ms", "x-should-retry", "request-id", "x-request-id"))


class RejectedRequest(Exception):
    pass


def request_path(value: str) -> str:
    """Accept the SDK beta flag without allowing arbitrary forwarded queries."""
    parsed = urlsplit(value)
    if (parsed.scheme or parsed.netloc or parsed.fragment or parsed.path not in PATHS
            or parsed.query not in ("", "beta=true") or value.startswith("//")):
        raise RejectedRequest("path_denied")
    return parsed.path + ("?beta=true" if parsed.query else "")


def validate_payload(body: bytes) -> dict:
    try:
        payload = json.loads(body)
    except (ValueError, UnicodeDecodeError) as exc:
        raise RejectedRequest("invalid_json") from exc
    if not isinstance(payload, dict):
        raise RejectedRequest("invalid_json")
    if payload.get("mcp_servers") or payload.get("container"):
        raise RejectedRequest("server_tool")
    tools = payload.get("tools", [])
    if not isinstance(tools, list):
        raise RejectedRequest("server_tool")
    for tool in tools:
        # Claude Code executes ordinary named JSON-schema tools in the guest.
        # All provider-native tool types (web search/fetch, code execution,
        # remote MCP, tool search, etc.) require a separate explicit review.
        if (not isinstance(tool, dict) or tool.get("type", "custom") != "custom"
                or not isinstance(tool.get("name"), str)
                or not isinstance(tool.get("input_schema"), dict)):
            raise RejectedRequest("server_tool")

    def walk(node):
        if isinstance(node, dict):
            source = node.get("source")
            if isinstance(source, dict) and (source.get("type") == "url" or "url" in source):
                raise RejectedRequest("remote_media")
            for key, value in node.items():
                if key in ("image_url", "file_url", "audio_url", "video_url"):
                    url = value.get("url") if isinstance(value, dict) else value
                    if not isinstance(url, str) or not url.lower().startswith("data:"):
                        raise RejectedRequest("remote_media")
                walk(value)
        elif isinstance(node, list):
            for item in node:
                walk(item)

    walk(payload)
    return payload


class RelayServer(ThreadingHTTPServer):
    daemon_threads = True

    def __init__(self, address, upstream, api_key, auth_mode, trial_token, audit_file,
                 upstream_context, max_body_bytes=MAX_BODY):
        if not 1 <= max_body_bytes <= MAX_BODY:
            raise ValueError("request body limit out of range")
        if auth_mode not in ("api_key", "auth_token"):
            raise ValueError("invalid upstream authentication mode")
        super().__init__(address, Handler)
        self.upstream = upstream
        self.api_key = api_key
        self.auth_mode = auth_mode
        self.trial_token = trial_token
        self.audit_file = audit_file
        self.audit_lock = threading.Lock()
        self.upstream_context = upstream_context
        self.max_body_bytes = max_body_bytes

    def audit(self, method, path, status, category, request_bytes=None):
        try:
            safe_path = request_path(path)
        except (RejectedRequest, ValueError):
            safe_path = "<rejected>"
        safe_method = method if method in ("POST", "GET", "HEAD", "PUT", "PATCH", "DELETE", "OPTIONS", "CONNECT") else "<rejected>"
        record = {"method": safe_method, "path": safe_path, "status": status,
                  "category": category, "at": datetime.now(timezone.utc).isoformat(),
                  "request_bytes": request_bytes, "max_body_bytes": self.max_body_bytes}
        with self.audit_lock:
            self.audit_file.write(json.dumps(record, separators=(",", ":")) + "\n")
            self.audit_file.flush()


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    server_version = "AnthropicRelay"
    sys_version = ""

    def log_message(self, _format, *args):
        pass

    def handle_expect_100(self):
        self.reply(417, "expectation_rejected")
        return False

    def reply(self, status, category):
        self.close_connection = True
        message = "request denied" if status < 500 else "upstream unavailable"
        if category == "body_too_large":
            message = f"Request body exceeds relay limit of {self.server.max_body_bytes} bytes"
        body = json.dumps({"type": "error", "error": {
            "type": "invalid_request_error" if status < 500 else "api_error",
            "message": message}}, separators=(",", ":")).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Connection", "close")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        try:
            self.wfile.write(body)
        except (BrokenPipeError, ConnectionResetError):
            pass
        self.server.audit(self.command, self.path, status, category,
                          getattr(self, "request_bytes", None))

    def do_POST(self):
        self.request_bytes = None
        try:
            path = request_path(self.path)
        except (RejectedRequest, ValueError):
            self.reply(404, "path_denied")
            return
        auth = self.headers.get_all("Authorization", [])
        expected = "Bearer " + self.server.trial_token
        if (len(auth) != 1 or not hmac.compare_digest(auth[0], expected)
                or self.headers.get("x-api-key") is not None):
            self.reply(401, "auth_denied")
            return
        if self.headers.get("Transfer-Encoding") is not None or len(self.headers.get_all("Content-Length", [])) != 1:
            self.reply(411, "length_required")
            return
        try:
            length = int(self.headers["Content-Length"])
        except ValueError:
            self.reply(400, "invalid_length")
            return
        if length < 0:
            self.reply(400, "invalid_length")
            return
        self.request_bytes = length
        if length > self.server.max_body_bytes:
            self.reply(413, "body_too_large")
            return
        if self.headers.get_content_type() != "application/json":
            self.reply(415, "content_type_denied")
            return
        body = self.rfile.read(length)
        if len(body) != length:
            self.reply(400, "incomplete_body")
            return
        try:
            validate_payload(body)
        except RejectedRequest as exc:
            self.reply(400, str(exc))
            return
        except RecursionError:
            self.reply(400, "invalid_json")
            return
        headers = {"Content-Type": "application/json", "Accept": "text/event-stream, application/json",
                   "Accept-Encoding": "identity"}
        for name in ("anthropic-version", "anthropic-beta"):
            values = self.headers.get_all(name, [])
            if len(values) > 1:
                self.reply(400, "duplicate_protocol_header")
                return
            if values:
                headers[name] = values[0]
        headers.setdefault("anthropic-version", "2023-06-01")
        if self.server.auth_mode == "api_key":
            headers["x-api-key"] = self.server.api_key
        else:
            headers["Authorization"] = "Bearer " + self.server.api_key
        upstream = self.server.upstream
        target = upstream.path.rstrip("/") + path
        connection = http.client.HTTPSConnection(upstream.hostname, upstream.port or 443,
                                                 timeout=300, context=self.server.upstream_context)
        response_started = False
        try:
            connection.request("POST", target, body=body, headers=headers)
            response = connection.getresponse()
            if 300 <= response.status < 400:
                self.reply(502, "upstream_redirect")
                return
            self.close_connection = True
            response_started = True
            self.send_response(response.status)
            for header, value in response.getheaders():
                if header.lower() in RESPONSE_HEADERS:
                    self.send_header(header, value)
            self.send_header("Connection", "close")
            self.end_headers()
            while chunk := response.read1(64 * 1024):
                self.wfile.write(chunk)
                self.wfile.flush()
            self.server.audit(self.command, self.path, response.status, "forwarded", self.request_bytes)
        except (OSError, ssl.SSLError, http.client.HTTPException, ValueError):
            if not response_started:
                self.reply(502, "upstream_error")
            else:
                self.server.audit(self.command, self.path, 502, "upstream_or_client_error", self.request_bytes)
        finally:
            connection.close()

    def do_CONNECT(self):
        self.reply(405, "method_denied")

    def __getattr__(self, name):
        if name.startswith("do_"):
            return lambda: self.reply(405, "method_denied")
        raise AttributeError(name)


def read_secret(path: Path | None = None, variable: str | None = None) -> str:
    if bool(path) == bool(variable):
        raise ValueError("exactly one secret source is required")
    if variable and not re.fullmatch(r"[A-Z][A-Z0-9_]*", variable):
        raise ValueError("invalid secret environment variable")
    secret = (path.read_text(encoding="utf-8") if path else os.environ.get(variable, "")).strip()
    if not secret or "\r" in secret or "\n" in secret:
        raise ValueError("invalid secret")
    return secret


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--config", type=Path, required=True)
    keys = parser.add_mutually_exclusive_group(required=True)
    keys.add_argument("--key-file", type=Path)
    keys.add_argument("--key-env")
    parser.add_argument("--token-file", type=Path, required=True)
    parser.add_argument("--listen-port", type=int, required=True)
    parser.add_argument("--server-cert", type=Path, required=True)
    parser.add_argument("--server-key", type=Path, required=True)
    parser.add_argument("--audit-file", type=Path, required=True)
    parser.add_argument("--upstream-ca-file", type=Path)
    parser.add_argument("--max-body-bytes", type=int, default=MAX_BODY)
    args = parser.parse_args()
    if not 1 <= args.max_body_bytes <= MAX_BODY:
        parser.error(f"max-body-bytes must be between 1 and {MAX_BODY}")
    if not 1 <= args.listen_port <= 65535:
        parser.error("listen port out of range")
    try:
        provider = load_provider(args.config, "claude-code")
        upstream = urlsplit(provider["base_url"])
        api_key = read_secret(args.key_file, args.key_env)
        trial_token = read_secret(args.token_file)
        inbound_context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
        inbound_context.minimum_version = ssl.TLSVersion.TLSv1_2
        inbound_context.load_cert_chain(args.server_cert, args.server_key)
        upstream_context = ssl.create_default_context(cafile=str(args.upstream_ca_file) if args.upstream_ca_file else None)
        audit_fd = os.open(args.audit_file, os.O_WRONLY | os.O_CREAT | os.O_APPEND, 0o600)
        with os.fdopen(audit_fd, "a", encoding="utf-8", buffering=1) as audit_file:
            server = RelayServer(("127.0.0.1", args.listen_port), upstream, api_key, provider["auth_mode"],
                                 trial_token, audit_file, upstream_context, args.max_body_bytes)
            server.socket = inbound_context.wrap_socket(server.socket, server_side=True)
            print(f"Anthropic relay listening on 127.0.0.1:{args.listen_port}", file=sys.stderr)
            server.serve_forever()
    except (OSError, ValueError, ssl.SSLError) as exc:
        parser.exit(1, f"relay startup failed: {type(exc).__name__}\n")


if __name__ == "__main__":
    main()
