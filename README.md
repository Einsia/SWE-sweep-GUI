# SWE-sweep-GUI: Long-Horizon GUI Software Testing for Coding Agents

<p align="center">
  <a href="https://github.com/Einsia/SWE-sweep-GUI"><img src="https://img.shields.io/badge/GitHub-Code-181717?style=flat-square&logo=github" alt="GitHub Code" /></a>
  <a href="https://huggingface.co/datasets/Einsia/SWE-sweep-GUI"><img src="https://img.shields.io/badge/Hugging%20Face-Assets-FFD21E?style=flat-square&logo=huggingface" alt="Hugging Face Assets" /></a>
</p>

SWE-sweep-GUI evaluates agents on testing real Linux desktop applications.
Agents explore a fixed application, design inputs and checks, and submit
reproducible defect findings within **six hours**. The benchmark spans
**110 applications** and **2,312 reference defect reports** across engineering,
media, office and system software.

![SWE-sweep-GUI overview from Figure 1 of the paper](docs/img/paper-overview.png)

## Benchmark overview

| Domain | Scope | Applications | Reference reports |
| --- | --- | ---: | ---: |
| ENG | Engineering & scientific computing | 26 | 555 |
| MED | Graphics & multimedia | 28 | 505 |
| OFF | Office & documents | 28 | 736 |
| SYS | System & data management | 28 | 516 |
| **Total** | | **110** | **2,312** |

Each task permits offline GUI, command-line and script testing under its stated
restrictions. The agent delivers a self-contained HTML defect report and a
coverage log. Evaluation measures reference coverage `K / G`, where `K` is the
number of matched reference defects and `G` is the reference count. Evaluator
references remain outside the agent environment.

The release includes application task packages, runners, configuration examples,
instructions, evaluation references and structured labels. Each application has
its own setup and execution guide in `packages/<task_id>/README.md`.

## Getting started

Clone the code and documentation:

```sh
git clone https://github.com/Einsia/SWE-sweep-GUI.git
cd SWE-sweep-GUI
```

The code checkout is about **130 MiB**. The **245 software assets**—runtimes,
dependencies, offline manuals and input materials—total **10.89 GiB** and are
hosted on [Hugging Face](https://huggingface.co/datasets/Einsia/SWE-sweep-GUI).
Git LFS is not required for the code checkout.

Asset downloads require **Python 3.10 or newer within Python 3**. Task controllers
require **Python 3.12 or newer within Python 3**; each package's bootstrap creates
a Python 3.13 environment. These requirements apply to the control host, not the
bundled desktop applications.

Create a Python environment outside the checkout:

```sh
python3 -m venv ../swe-sweep-gui-assets-venv
../swe-sweep-gui-assets-venv/bin/python -m pip install huggingface_hub
```

List applications, download assets for selected tasks, or fetch all assets:

```sh
../swe-sweep-gui-assets-venv/bin/python tools/fetch_assets.py --list
../swe-sweep-gui-assets-venv/bin/python tools/fetch_assets.py fsearch --cache-dir ../swe-sweep-gui-hf-cache
../swe-sweep-gui-assets-venv/bin/python tools/fetch_assets.py fsearch openscad --cache-dir ../swe-sweep-gui-hf-cache
../swe-sweep-gui-assets-venv/bin/python tools/fetch_assets.py --all --cache-dir ../swe-sweep-gui-hf-cache
```

Public downloads do not require an account or token. The downloader uses the
dataset's current files, restores each asset to its package path and skips files
already present locally. To replace an existing asset, remove that local file
and download its task again. Keep the download cache outside the checkout.

After downloading, enter `packages/<task_id>/` and follow that package's
`README.md` for bootstrap and execution. Configure your own AWS network, SSH key
and model access in the external configuration files. Downloading assets does
not run a task.

## Desktop environment

A public Ubuntu 22.04 x86_64 GNOME/Xorg desktop image is available in
**US West (Oregon), `us-west-2`**. Set these values in your external `aws.env`:

```dotenv
AWS_REGION=us-west-2
AWS_IMAGE_ID=ami-08a6e93a8aa7de83c
AWS_SSH_USER=user
AWS_IMAGE_VALIDATION=guest
```

The runner checks desktop compatibility over SSH before installing the selected
application. Supply your own subnet, security group and SSH key configuration.
For another region or a custom desktop image, follow the package's
`docs/IMAGES.md`; its image builder uses the `ubuntu` SSH user. A standard Ubuntu
server image requires desktop setup before running these tasks.

## Documentation

- **[Task index](tasks.csv)** · **[JSON inventory](manifest.json)** — applications, fixed software revisions and reference counts.
- **[Task packages](packages/)** — per-application setup, agent instructions, runners and evaluation materials.
- **[Labels](labels/README.md)** — functional contracts, symptoms, reproduction paths and tester capabilities.
- **[Software sources](SOURCES.md)** — official upstream repositories and fixed revisions.
- **[Supplemental reproduction materials](REPRODUCTION_MATERIALS.md)** — upstream inputs for selected evaluator reference cases.
- **[Asset dataset](https://huggingface.co/datasets/Einsia/SWE-sweep-GUI)** — software assets, manifests and checksums.

## License

Original SWE-sweep-GUI code, scripts, configuration and HTML templates use the
[MIT License](LICENSE). Original benchmark text and data use
[CC BY 4.0](LICENSE-DATA). See [licensing information](LICENSING.md) for scope and
attribution. Third-party software, dependencies, documentation and assets retain
their upstream terms and per-application notices.
