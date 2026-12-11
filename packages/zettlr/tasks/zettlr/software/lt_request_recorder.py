#!/usr/bin/env python3
"""Local LanguageTool-compatible request recorder for offline QA."""

from __future__ import annotations

import argparse
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, HTTPServer
import json
from pathlib import Path
from urllib.parse import parse_qs, urlsplit


WORK_ROOT = Path("/home/qa/work")
MAX_BODY = 1024 * 1024
PORT = 8093
LANGUAGES = [
    {"name": "English (US)", "code": "en", "longCode": "en-US"},
    {"name": "German", "code": "de", "longCode": "de-DE"},
]


def record_path(raw: str) -> Path:
    path = Path(raw)
    if not path.is_absolute() or path.is_symlink() or not path.parent.is_dir():
        raise ValueError("log must be a regular path under /home/qa/work")
    if not path.parent.resolve().is_relative_to(WORK_ROOT):
        raise ValueError("log must stay under /home/qa/work")
    if path.exists() and not path.is_file():
        raise ValueError("log must be a regular file")
    return path


def parse_check(body: bytes) -> tuple[str, int]:
    form = parse_qs(body.decode("utf-8"), keep_blank_values=True)
    language = form.get("language", [""])[0]
    text = form.get("text", form.get("data", [""]))[0]
    return language, len(text)


def check_response(language: str) -> dict:
    return {
        "software": {"name": "Local language request recorder", "version": "1",
                     "buildDate": "", "apiVersion": 1, "premium": False, "status": ""},
        "warnings": {"incompleteResults": False},
        "language": {"name": language, "code": language,
                     "detectedLanguage": {"name": language, "code": language,
                                          "confidence": 1.0, "source": "request"}},
        "matches": [], "sentenceRanges": [],
    }


def handler_for(log: Path):
    class Handler(BaseHTTPRequestHandler):
        def respond(self, code: int, payload: object) -> None:
            body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
            self.send_response(code)
            self.send_header("Content-Type", "application/json; charset=utf-8")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)

        def record(self, method: str, language: str = "", text_length: int = 0) -> None:
            entry = {"at": datetime.now(timezone.utc).isoformat(), "method": method,
                     "path": urlsplit(self.path).path, "language": language,
                     "text_length": text_length}
            with log.open("a", encoding="utf-8") as stream:
                stream.write(json.dumps(entry, ensure_ascii=False) + "\n")

        def do_GET(self) -> None:
            path = urlsplit(self.path).path
            if path == "/health":
                self.respond(200, {"status": "ok"})
            elif path == "/v2/languages":
                self.record("GET")
                self.respond(200, LANGUAGES)
            else:
                self.respond(404, {"error": "unknown path"})

        def do_POST(self) -> None:
            if urlsplit(self.path).path != "/v2/check":
                self.respond(404, {"error": "unknown path"})
                return
            try:
                length = int(self.headers.get("Content-Length", ""))
                if not 0 <= length <= MAX_BODY:
                    raise ValueError("body too large")
                language, text_length = parse_check(self.rfile.read(length))
            except (UnicodeError, ValueError):
                self.respond(400, {"error": "invalid check request"})
                return
            self.record("POST", language, text_length)
            self.respond(200, check_response(language))

    return Handler


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--log", required=True, help="JSONL request log under /home/qa/work")
    args = parser.parse_args()
    log = record_path(args.log)
    with HTTPServer(("127.0.0.1", PORT), handler_for(log)) as server:
        server.serve_forever()


if __name__ == "__main__":
    main()
