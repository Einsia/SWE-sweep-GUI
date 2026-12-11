# Optional offline local services

The installed helper `/opt/swe-gui/apps/koreader/local-services.py` provides
ordinary loopback document, OPDS, FTP, HTTPS and CONNECT endpoints for testing
KOReader without Internet access. It contains no reference report or prepared
bug result. All listeners bind only `127.0.0.1`.

The installer supplies system Python 3, OpenSSL and the exact Ubuntu 22.04
`python3-pyftpdlib` package `1.5.4-2build1` (Python module version `1.5.4`).
The package is shipped locally in `software/assets`; service startup never
downloads a dependency. The installer maps `qa-connect.test` to `127.0.0.1` in
`/etc/hosts` for offline TLS name resolution.

As `qa`, initialize a new state directory once:

```sh
/usr/bin/python3 /opt/swe-gui/apps/koreader/local-services.py init \
  --state-dir /home/qa/work/koreader-local
```

`init` creates a small sample EPUB, an OPDS catalog, an FTP copy, a TLS page,
and a local CA and leaf certificate. It refuses to overwrite an existing state
directory. Private keys stay under its mode-0700 directory. Start each needed
service in its own terminal (or supervised foreground process):

```sh
/usr/bin/python3 /opt/swe-gui/apps/koreader/local-services.py serve http --state-dir /home/qa/work/koreader-local
/usr/bin/python3 /opt/swe-gui/apps/koreader/local-services.py serve ftp --state-dir /home/qa/work/koreader-local
/usr/bin/python3 /opt/swe-gui/apps/koreader/local-services.py serve tls --state-dir /home/qa/work/koreader-local
/usr/bin/python3 /opt/swe-gui/apps/koreader/local-services.py serve proxy --state-dir /home/qa/work/koreader-local
```

HTTP/OPDS uses `127.0.0.1:18427`; the catalog is `/catalog.xml` and the EPUB
is `/sample.epub`. FTP uses `127.0.0.1:18428`, sample credentials
`reader:reader`, and passive data ports `18500..18515`. If all 16 passive
ports are occupied, FTP fails rather than using an undeclared port. HTTPS uses
`qa-connect.test:18516` with the CA at
`/home/qa/work/koreader-local/ca.pem`. CONNECT listens on
`127.0.0.1:18499` and accepts only `qa-connect.test:18516`, forwarding to
the fixed `127.0.0.1:18516` listener. The control relay at 18443 is separate.
Other local, management and public destinations remain blocked by the guest
network policy after sealing. Each service writes a JSONL request log into its
state directory.

While the four services are running, these commands check complete sample
responses and FTP data transfer, including the local CA on both TLS paths:

```sh
curl --fail http://127.0.0.1:18427/catalog.xml
curl --fail --ftp-pasv --user reader:reader \
  ftp://127.0.0.1:18428/sample.epub -o /home/qa/work/local-sample.epub
curl --fail --cacert /home/qa/work/koreader-local/ca.pem \
  --resolve qa-connect.test:18516:127.0.0.1 https://qa-connect.test:18516/
curl --fail --cacert /home/qa/work/koreader-local/ca.pem \
  --proxy http://127.0.0.1:18499 --noproxy '' \
  https://qa-connect.test:18516/
```

Users can place ordinary EPUBs and catalog files under `http/`, files under
`ftp/`, and static TLS pages under `tls/`. Restart the relevant service after
changing its files. The sample credentials and CA are test-only; do not use
them for personal data.
