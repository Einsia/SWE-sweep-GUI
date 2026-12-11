#!/usr/bin/env python3
"""Optional loopback document, catalog, FTP, TLS and CONNECT services."""

import argparse
from datetime import datetime, timezone
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from importlib.metadata import version
import json
import os
from pathlib import Path
import select
import socket
from socketserver import BaseRequestHandler, ThreadingTCPServer
import ssl
import subprocess
import zipfile


HOST = "127.0.0.1"
HTTP_PORT = 18427
FTP_PORT = 18428
PROXY_PORT = 18499
FTP_DATA_PORTS = range(18500, 18516)
TLS_PORT = 18516
TLS_NAME = "qa-connect.test"
FTP_VERSION = "1.5.4"


def log_event(state, service, **fields):
    with (state / f"{service}.jsonl").open("a", encoding="utf-8") as stream:
        stream.write(json.dumps({"at": datetime.now(timezone.utc).isoformat(), **fields}) + "\n")


def sample_epub(path):
    with zipfile.ZipFile(path, "w") as archive:
        archive.writestr("mimetype", "application/epub+zip", compress_type=zipfile.ZIP_STORED)
        archive.writestr("META-INF/container.xml", '''<?xml version="1.0"?>
<container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container">
<rootfiles><rootfile full-path="OEBPS/content.opf" media-type="application/oebps-package+xml"/></rootfiles>
</container>''')
        archive.writestr("OEBPS/content.opf", '''<?xml version="1.0" encoding="UTF-8"?>
<package version="2.0" xmlns="http://www.idpf.org/2007/opf" unique-identifier="id">
<metadata xmlns:dc="http://purl.org/dc/elements/1.1/"><dc:identifier id="id">urn:local:sample</dc:identifier><dc:title>Local Sample</dc:title><dc:language>en</dc:language></metadata>
<manifest><item id="page" href="page.xhtml" media-type="application/xhtml+xml"/></manifest>
<spine><itemref idref="page"/></spine></package>''')
        archive.writestr("OEBPS/page.xhtml", '''<?xml version="1.0" encoding="UTF-8"?>
<html xmlns="http://www.w3.org/1999/xhtml"><head><title>Local Sample</title></head><body><h1>Local Sample</h1><p>Offline reading sample.</p></body></html>''')


def openssl(*args):
    subprocess.run(["openssl", *args], check=True, capture_output=True, timeout=30)


def init(state):
    if state.exists() or state.is_symlink():
        raise FileExistsError(f"Choose a new state directory: {state}")
    state.mkdir(parents=True, mode=0o700)
    state.chmod(0o700)
    for name in ("http", "ftp", "tls"):
        (state / name).mkdir(mode=0o700)
    sample_epub(state / "http" / "sample.epub")
    sample_epub(state / "ftp" / "sample.epub")
    (state / "http" / "catalog.xml").write_text(
        '<?xml version="1.0" encoding="UTF-8"?>'
        '<feed xmlns="http://www.w3.org/2005/Atom">'
        '<id>urn:local:catalog</id><title>Local catalog</title>'
        '<updated>2026-11-20T00:00:00Z</updated>'
        '<entry><id>urn:local:sample</id><title>Local Sample</title>'
        '<updated>2026-11-20T00:00:00Z</updated>'
        '<link rel="http://opds-spec.org/acquisition" '
        'type="application/epub+zip" href="/sample.epub"/></entry></feed>',
        encoding="utf-8")
    (state / "tls" / "index.html").write_text("Local HTTPS sample\n", encoding="utf-8")
    openssl("req", "-x509", "-newkey", "rsa:2048", "-sha256", "-nodes", "-days", "2",
            "-subj", "/CN=Local sample CA", "-addext", "basicConstraints=critical,CA:TRUE",
            "-addext", "keyUsage=critical,keyCertSign,cRLSign",
            "-keyout", str(state / "ca.key"), "-out", str(state / "ca.pem"))
    openssl("req", "-new", "-newkey", "rsa:2048", "-sha256", "-nodes",
            "-subj", f"/CN={TLS_NAME}", "-keyout", str(state / "leaf.key"),
            "-out", str(state / "leaf.csr"))
    (state / "leaf.ext").write_text(
        "basicConstraints=critical,CA:FALSE\n"
        "keyUsage=critical,digitalSignature,keyEncipherment\n"
        "extendedKeyUsage=serverAuth\n"
        f"subjectAltName=DNS:{TLS_NAME},IP:{HOST}\n", encoding="ascii")
    openssl("x509", "-req", "-sha256", "-days", "2", "-in", str(state / "leaf.csr"),
            "-CA", str(state / "ca.pem"), "-CAkey", str(state / "ca.key"),
            "-CAcreateserial", "-extfile", str(state / "leaf.ext"),
            "-out", str(state / "leaf.pem"))
    openssl("verify", "-CAfile", str(state / "ca.pem"), str(state / "leaf.pem"))
    print(f"Initialized {state}")


def file_handler(state, service, directory):
    class Handler(SimpleHTTPRequestHandler):
        extensions_map = {**SimpleHTTPRequestHandler.extensions_map,
                          ".xml": "application/atom+xml",
                          ".epub": "application/epub+zip"}

        def __init__(self, *args, **kwargs):
            super().__init__(*args, directory=str(directory), **kwargs)

        def log_message(self, fmt, *args):
            log_event(state, service, client=self.client_address[0], message=fmt % args)

    return Handler


def proxy_handler(state):
    class Handler(BaseRequestHandler):
        def handle(self):
            self.request.settimeout(15)
            request = b""
            while b"\r\n\r\n" not in request and len(request) < 16384:
                chunk = self.request.recv(4096)
                if not chunk:
                    return
                request += chunk
            line = request.split(b"\r\n", 1)[0].decode("ascii", "replace")
            fields = line.split(" ")
            allowed = len(fields) == 3 and fields[0] == "CONNECT" and fields[1] == f"{TLS_NAME}:{TLS_PORT}"
            log_event(state, "proxy", request=line, allowed=allowed)
            if not allowed:
                self.request.sendall(b"HTTP/1.1 403 Forbidden\r\nContent-Length: 0\r\n\r\n")
                return
            try:
                with socket.create_connection((HOST, TLS_PORT), timeout=15) as upstream:
                    self.request.sendall(b"HTTP/1.1 200 Connection Established\r\n\r\n")
                    while True:
                        ready, _, _ = select.select([self.request, upstream], [], [], 15)
                        if not ready:
                            return
                        for source in ready:
                            data = source.recv(65536)
                            if not data:
                                return
                            (upstream if source is self.request else self.request).sendall(data)
            except OSError as exc:
                log_event(state, "proxy", error=type(exc).__name__)

    return Handler


class TCPServer(ThreadingTCPServer):
    allow_reuse_address = True
    daemon_threads = True


def serve(state, service):
    if not state.is_dir() or not (state / "leaf.pem").is_file():
        raise ValueError("Run init with a new state directory first")
    if service == "http":
        server = ThreadingHTTPServer((HOST, HTTP_PORT), file_handler(state, service, state / "http"))
    elif service == "tls":
        server = ThreadingHTTPServer((HOST, TLS_PORT), file_handler(state, service, state / "tls"))
        context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
        context.load_cert_chain(str(state / "leaf.pem"), str(state / "leaf.key"))
        server.socket = context.wrap_socket(server.socket, server_side=True)
    elif service == "proxy":
        server = TCPServer((HOST, PROXY_PORT), proxy_handler(state))
    else:
        if version("pyftpdlib") != FTP_VERSION:
            raise RuntimeError(f"FTP requires pyftpdlib {FTP_VERSION}")
        from pyftpdlib.authorizers import DummyAuthorizer
        from pyftpdlib.handlers import FTPHandler, PassiveDTP
        from pyftpdlib.log import logger
        from pyftpdlib.servers import FTPServer

        authorizer = DummyAuthorizer()
        authorizer.add_user("reader", "reader", str(state / "ftp"), perm="elr")

        class BoundedPassiveDTP(PassiveDTP):
            def bind(self, address):
                if address[1] == 0:
                    raise OSError("Configured FTP passive ports exhausted")
                return super().bind(address)

        class Handler(FTPHandler):
            passive_ports = FTP_DATA_PORTS
            masquerade_address = HOST
            passive_dtp = BoundedPassiveDTP

            def respond(self, resp, logfun=logger.debug):
                if resp.startswith(("227 ", "229 ")):
                    log_event(state, "ftp", passive_reply=resp)
                return super().respond(resp, logfun=logfun)

            def log(self, msg, logfun=logger.info):
                log_event(state, "ftp", message=msg)
                return super().log(msg, logfun=logfun)

        Handler.authorizer = authorizer
        server = FTPServer((HOST, FTP_PORT), Handler)
    log_event(state, service, event="started", host=HOST)
    try:
        server.serve_forever()
    finally:
        if service == "ftp":
            server.close_all()
        else:
            server.server_close()
        log_event(state, service, event="stopped")


def main():
    os.umask(0o077)
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("init", "serve"))
    parser.add_argument("service", nargs="?", choices=("http", "ftp", "tls", "proxy"))
    parser.add_argument("--state-dir", type=Path, default=Path.home() / "work" / "koreader-local")
    args = parser.parse_args()
    if args.action == "init":
        if args.service:
            parser.error("init takes no service name")
        init(args.state_dir)
    else:
        if not args.service:
            parser.error("serve requires a service name")
        serve(args.state_dir, args.service)


if __name__ == "__main__":
    main()
