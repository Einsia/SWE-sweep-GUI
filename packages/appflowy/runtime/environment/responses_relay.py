#!/usr/bin/env python3
"""Loopback TLS relay for one fixed Responses API upstream."""

import argparse
from datetime import datetime, timezone
import hmac
import http.client
import json
import os
import ssl
import sys
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlsplit

try:
    import tomllib
except ModuleNotFoundError:
    import tomli as tomllib


# OpenAI documents 512 MB total payload per request; provider limits may be lower.
# Use decimal bytes so the ceiling does not exceed that documented limit.
MAX_BODY = 512_000_000
MAX_CONFIGURED_BODY = MAX_BODY
PATHS = frozenset(("/v1/responses", "/v1/responses/compact"))
ALLOWED_TOOL_TYPES = frozenset(("function", "custom"))
RESPONSE_HEADERS = frozenset(("content-type", "content-encoding", "retry-after", "x-request-id"))


class RejectedRequest(Exception):
    pass


def upstream_from_config(config_path: Path, provider_name: str | None):
    with config_path.open("rb") as config_file:
        config = tomllib.load(config_file)
    name = provider_name or config.get("model_provider")
    provider = config.get("model_providers", {}).get(name)
    if not isinstance(provider, dict) or not isinstance(provider.get("base_url"), str):
        raise ValueError("selected model provider has no base_url")
    parsed = urlsplit(provider["base_url"])
    if (parsed.scheme != "https" or not parsed.hostname or parsed.username or parsed.password
            or parsed.query or parsed.fragment or parsed.path.rstrip("/").endswith("/v1") is False):
        raise ValueError("provider base_url must be an HTTPS URL ending in /v1")
    if parsed.port is not None and not (1 <= parsed.port <= 65535):
        raise ValueError("invalid upstream port")
    return parsed


def has_remote_media(value):
    if isinstance(value, str):
        return not value.lower().startswith("data:")
    if isinstance(value, dict):
        return has_remote_media(value.get("url"))
    return True


def validate_payload(body: bytes):
    try:
        payload = json.loads(body)
    except (ValueError, UnicodeDecodeError) as exc:
        raise RejectedRequest("invalid_json") from exc
    if not isinstance(payload, dict):
        raise RejectedRequest("invalid_json")

    def validate_tool(tool):
        if not isinstance(tool, dict):
            raise RejectedRequest("server_tool")
        tool_type = tool.get("type")
        if tool_type in ALLOWED_TOOL_TYPES:
            return
        if tool_type != "namespace" or not isinstance(tool.get("tools"), list):
            raise RejectedRequest("server_tool")
        for child in tool["tools"]:
            validate_tool(child)

    def walk(node):
        if isinstance(node, dict):
            for key, value in node.items():
                if key == "tools":
                    if not isinstance(value, list):
                        raise RejectedRequest("server_tool")
                    for tool in value:
                        validate_tool(tool)
                    continue
                if key in ("image_url", "file_url", "audio_url", "video_url") and has_remote_media(value):
                    raise RejectedRequest("remote_media")
                walk(value)
        elif isinstance(node, list):
            for item in node:
                walk(item)

    walk(payload)
    return payload


class RelayServer(ThreadingHTTPServer):
    daemon_threads = True

    def __init__(self, address, handler, upstream, api_key, trial_token, audit_file, upstream_context,
                 max_body_bytes=MAX_BODY):
        if not 1 <= max_body_bytes <= MAX_CONFIGURED_BODY:
            raise ValueError("request body limit out of range")
        super().__init__(address, handler)
        self.max_body_bytes = max_body_bytes
        self.upstream = upstream
        self.api_key = api_key
        self.trial_token = trial_token
        self.audit_file = audit_file
        self.audit_lock = threading.Lock()
        self.upstream_context = upstream_context

    def audit(self, method, path, status, category, request_bytes=None):
        safe_method = method if method in ("POST", "GET", "HEAD", "PUT", "PATCH", "DELETE", "OPTIONS", "CONNECT") else "<rejected>"
        record = json.dumps({"method": safe_method, "path": path if path in PATHS else "<rejected>",
                             "status": status, "category": category,
                             "at": datetime.now(timezone.utc).isoformat(),
                             "request_bytes": request_bytes,
                             "max_body_bytes": self.max_body_bytes}, separators=(",", ":"))
        with self.audit_lock:
            self.audit_file.write(record + "\n")
            self.audit_file.flush()


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    server_version = "ResponsesRelay"
    sys_version = ""

    def log_message(self, _format, *args):
        pass

    def handle_expect_100(self):
        self.reply(417, "expectation_rejected")
        return False

    def reply(self, status, category):
        self.close_connection = True
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Connection", "close")
        body = b'{"error":"request denied"}' if status < 500 else b'{"error":"upstream unavailable"}'
        if category == "body_too_large":
            body = json.dumps({"error": {
                "type": "invalid_request_error", "code": "body_too_large",
                "message": f"Request body exceeds relay limit of {self.server.max_body_bytes} bytes; "
                           "retrying the unchanged request will not succeed.",
                "request_bytes": self.request_bytes,
                "max_body_bytes": self.server.max_body_bytes,
            }}, separators=(",", ":")).encode("utf-8")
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
        if self.path not in PATHS:
            self.reply(404, "path_denied")
            return
        auth = self.headers.get_all("Authorization", [])
        expected = "Bearer " + self.server.trial_token
        if len(auth) != 1 or not hmac.compare_digest(auth[0], expected):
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

        upstream = self.server.upstream
        request_path = upstream.path.rstrip("/") + self.path[len("/v1"):]
        connection = http.client.HTTPSConnection(upstream.hostname, upstream.port or 443,
                                                 timeout=300, context=self.server.upstream_context)
        response_started = False
        try:
            connection.request("POST", request_path, body=body, headers={
                "Authorization": "Bearer " + self.server.api_key,
                "Content-Type": "application/json",
                "Accept": "text/event-stream, application/json",
                "Accept-Encoding": "identity",
            })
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
        except (OSError, ssl.SSLError, http.client.HTTPException):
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


def read_secret(path: Path):
    secret = path.read_text(encoding="utf-8").strip()
    if not secret or "\r" in secret or "\n" in secret:
        raise ValueError("invalid secret file")
    return secret


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--config", type=Path, required=True)
    parser.add_argument("--provider", help="model_providers entry; defaults to config model_provider")
    key_source = parser.add_mutually_exclusive_group(required=True)
    key_source.add_argument("--key-file", type=Path)
    key_source.add_argument("--key-env")
    parser.add_argument("--token-file", type=Path, required=True)
    parser.add_argument("--listen-port", type=int, required=True)
    parser.add_argument("--server-cert", type=Path, required=True)
    parser.add_argument("--server-key", type=Path, required=True)
    parser.add_argument("--audit-file", type=Path, required=True)
    parser.add_argument("--upstream-ca-file", type=Path, help="optional CA bundle for a private upstream")
    parser.add_argument("--max-body-bytes", type=int, default=MAX_BODY,
                        help=f"request body limit in bytes (default: {MAX_BODY}; maximum: {MAX_CONFIGURED_BODY})")
    args = parser.parse_args()
    if not 1 <= args.max_body_bytes <= MAX_CONFIGURED_BODY:
        parser.error(f"max-body-bytes must be between 1 and {MAX_CONFIGURED_BODY}")
    if not 1 <= args.listen_port <= 65535:
        parser.error("listen port out of range")
    try:
        upstream = upstream_from_config(args.config, args.provider)
        api_key = read_secret(args.key_file) if args.key_file else os.environ.get(args.key_env, "")
        if not api_key or "\r" in api_key or "\n" in api_key:
            raise ValueError("invalid API key environment value")
        trial_token = read_secret(args.token_file)
        inbound_context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
        inbound_context.minimum_version = ssl.TLSVersion.TLSv1_2
        inbound_context.load_cert_chain(args.server_cert, args.server_key)
        upstream_context = ssl.create_default_context(cafile=str(args.upstream_ca_file) if args.upstream_ca_file else None)
        audit_fd = os.open(args.audit_file, os.O_WRONLY | os.O_CREAT | os.O_APPEND, 0o600)
        with os.fdopen(audit_fd, "a", encoding="utf-8", buffering=1) as audit_file:
            server = RelayServer(("127.0.0.1", args.listen_port), Handler, upstream, api_key,
                                 trial_token, audit_file, upstream_context, args.max_body_bytes)
            server.socket = inbound_context.wrap_socket(server.socket, server_side=True)
            print(f"Responses relay listening on 127.0.0.1:{args.listen_port}", file=sys.stderr)
            server.serve_forever()
    except (OSError, ValueError, ssl.SSLError) as exc:
        parser.exit(1, f"relay startup failed: {type(exc).__name__}\n")


if __name__ == "__main__":
    main()
