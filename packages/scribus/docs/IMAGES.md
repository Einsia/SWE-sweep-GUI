# Desktop AMI options

The benchmark needs a compatible Ubuntu 22.04 amd64 GNOME/Xorg desktop AMI. AMI IDs are region specific. Set the image and SSH settings explicitly in your private AWS environment file. TCP and UDP port 5000 must be unused in the guest; staging and image provisioning stop if an existing service listens there.

## Public desktop AMI in us-west-2

The public desktop AMI `ami-08a6e93a8aa7de83c` is available in `us-west-2`. Copy `config/aws.example.env` outside the checkout and use `AWS_REGION=us-west-2`, `AWS_IMAGE_ID=ami-08a6e93a8aa7de83c`, `AWS_SSH_USER=user`, and `AWS_IMAGE_VALIDATION=guest`. Supply your own subnet, security group, SSH key, AWS credentials, agent and Judge settings. The image does not carry the runner's compatibility tag, so guest validation is required.

## Build your own desktop AMI

A public Ubuntu server AMI is a source for the builder, not a ready benchmark desktop.

To build an image, select an exact Canonical Ubuntu 22.04 amd64 server AMI in your chosen region. Copy `config/image.example.json` outside the checkout and fill in the exact source AMI ID, subnet, security group, EC2 key pair, local private key path, and SSH address mode. The builder verifies the image owner, Ubuntu 22.04 server name, architecture, virtualization, and EBS root before launch. It does not select a moving `latest` image.

The control host needs Python 3 with `boto3`, AWS credentials, SSH, and network access to the builder. Its security group must allow SSH from the control host; the guest needs package repository access while provisioning. The build uses EC2 permissions to describe, launch, tag, image, and clean up its own resources. Building an AMI incurs AWS charges.

```sh
install -d -m 700 ../../../swe-sweep-gui-config
cp config/image.example.json ../../../swe-sweep-gui-config/image.json
# Fill in the copied configuration before building the image.
../../../swe-sweep-gui-venv/bin/python runtime/images/build.py \
  --config ../../../swe-sweep-gui-config/image.json \
  --output ../../../swe-sweep-gui-image
```

The output directory records the selected source, provision script hash, observed guest versions, and resulting image ID in `image.json`. The builder terminates its tagged instance after creating the AMI and leaves the completed image registered in your account. If interrupted, use the documented `cleanup` action with the same configuration and output directory. Keep the build output and all credentials outside the checkout.

The builder installs GNOME/GDM on Xorg with a 1920 × 1080 dummy display, PulseAudio, and the English locale. It retains the Canonical `ubuntu` account and EC2 key pair SSH access. Set `AWS_IMAGE_ID` to the resulting AMI ID and `AWS_SSH_USER=ubuntu` in your private AWS environment file. The run then creates its own data volume and installs the pinned task software. Record the source AMI and actual OS, kernel, and package versions when comparing results; environment details can differ between independent builds.

Before a full benchmark run, verify a real task stage, desktop screenshot, software launch, guest isolation, model connection, report collection, and Judge with your image and network settings.

## Other independently prepared desktop images

The runner normally requires the `SWESweepGUIBaseCompatible=ready` AMI tag. For a clean Ubuntu 22.04 desktop image prepared outside the builder, explicitly set `AWS_IMAGE_VALIDATION=guest` in the external AWS environment file. After SSH and cloud-init are ready, the runner verifies the instance identity, administrator UID and sudo access, OS, architecture, ext4 NVMe root, GNOME/GDM/Xorg dependencies and an unused task namespace before installation. A failed check stops staging; the controller follows its configured resource finalization policy. A successful stage and GUI smoke are still required to establish application launch.

If an EC2 key pair is unavailable, omit `AWS_KEY_NAME` and set `AWS_SSH_PUBLIC_KEY_FILE` to a single OpenSSH public key matching `AWS_SSH_PRIVATE_KEY`. The runner verifies the pair locally, binds the public-key digest to the session, and installs only that public key into the configured UID 1000 administrator through the new instance's cloud-init. It never uploads the private key or modifies the source AMI.
