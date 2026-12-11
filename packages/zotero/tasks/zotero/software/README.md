# Zotero runtime

`install.sh` verifies the archive and executable digests for source commit `620d1b96b91d2bba69feeefb6f1bdfcf4b67adf3`, version `8.0.SOURCE.620d1b9`, BuildID `20261117111644`, and installs the application at `/opt/swe-gui/apps/zotero`.

The installer copies the PDF input from `fixtures/` to `/opt/swe-gui/fixtures/zotero/`. Copy it to a writable working directory before changing it. JavaScript input drivers for evaluation are under `../reference/materials/`.

The bundled Zotero OXT has SHA-256 `ee89c2b5132d08d8868de038807e9797396ccf8f25650167be293f83efdaee56`. Its Writer integration requires Java 11 and LibreOffice 7.3.7.2 with matching UNO and Java components. Register the extension in the `qa` profile with Writer closed, then use that profile for Writer. The installer resolves these Ubuntu dependencies through its configured package sources.
