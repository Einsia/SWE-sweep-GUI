# Runtime environment

The controller uses the pinned Python dependencies in `requirements.lock`; `bootstrap.sh` prepares a separate Python environment. It needs OpenSSH, OpenSSL, AWS API access and access to the configured agent and Judge services.

Every task uses a separate Linux desktop VM. Use the public Ubuntu 22.04 amd64 GNOME/Xorg desktop AMI in `us-west-2`, or build your own compatible image from an explicitly selected Canonical source. A public Ubuntu server image alone is not a ready desktop environment; see [IMAGES.md](IMAGES.md).

Supply your AWS region, subnet, security group, EC2 key pair and private key path in an external environment file. The controller must reach the guest by SSH. Installation needs access to upstream system, Python and npm package repositories. Network and credentials are supplied by you outside the package.

The guest uses a 1920 by 1080 Xorg desktop with an English locale. Task software is installed under `/opt/swe-gui/apps/`; the task account uses `/home/qa/work` and writes to `/home/qa/output`. These are paths inside the task VM, independent of the controller's filesystem. Reference reports remain on the controller and are not staged into the agent environment.

After installation and functional checks, the runner restricts the task account's network access to the model relay and required management traffic. The upstream API key stays on the controller. Installation checks, artifact acceptance, network checks and resource ownership checks are required runtime functionality.

The agent budget is six hours. Outer process limits allow collection, scoring and cleanup without extending agent testing time. Custom images and newly resolved operating-system packages can change the environment; record their identities in external run output when comparing evaluations.
