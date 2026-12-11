#!/usr/bin/env bash
set -euo pipefail

[[ "$EUID" == 0 && "$#" == 1 ]] || exit 2
[[ "$1" =~ ^i-[0-9a-f]+$ ]] || exit 2
[[ "$(cat /sys/devices/virtual/dmi/id/board_asset_tag)" == "$1" ]] || exit 2

# A desktop control listener is incompatible with the isolated testing account.
control_listeners="$(ss -H -lntup 'sport = :5000')"
if [[ -n "$control_listeners" ]]; then
    echo 'Desktop image exposes a service on reserved port 5000; use an image without that listener.' >&2
    exit 2
fi

export DEBIAN_FRONTEND=noninteractive

# The Canonical server AMI has no graphical session. The dummy Xorg device
# provides a stable 1920x1080 display on EC2 instance types without a GPU.
apt-get update
apt-get install -y --no-install-recommends \
  gdm3 gnome-session gnome-shell xserver-xorg-core xserver-xorg-video-dummy \
  dbus-x11 dbus-user-session policykit-1 pulseaudio pulseaudio-utils locales \
  x11-xserver-utils x11-utils scrot xdotool wmctrl \
  gdisk parted e2fsprogs python3-pil nftables curl git

install -d -m 0755 /etc/X11/xorg.conf.d
cat > /etc/X11/xorg.conf.d/20-swe-sweep-gui-dummy.conf <<'XORG'
Section "Device"
    Identifier "SWESweepGUI dummy display"
    Driver "dummy"
    VideoRam 256000
EndSection
Section "Monitor"
    Identifier "SWESweepGUI monitor"
    HorizSync 30-80
    VertRefresh 50-75
    Modeline "1920x1080" 148.5 1920 2008 2052 2200 1080 1084 1089 1125 +HSync +VSync
EndSection
Section "Screen"
    Identifier "SWESweepGUI screen"
    Device "SWESweepGUI dummy display"
    Monitor "SWESweepGUI monitor"
    DefaultDepth 24
    SubSection "Display"
        Depth 24
        Modes "1920x1080"
        Virtual 1920 1080
    EndSubSection
EndSection
XORG

install -d -m 0755 /etc/gdm3
cat > /etc/gdm3/custom.conf <<'GDM'
[daemon]
WaylandEnable=false
AutomaticLoginEnable=false
GDM
systemctl set-default graphical.target
systemctl enable gdm3.service
timedatectl set-timezone UTC
locale-gen en_US.UTF-8
update-locale LANG=en_US.UTF-8

for package in gdm3 gnome-session gnome-shell xserver-xorg-core \
  xserver-xorg-video-dummy dbus-user-session policykit-1 pulseaudio \
  pulseaudio-utils locales; do
  test "$(dpkg-query -W -f='${Status}' "$package")" = 'install ok installed'
done
locale -a | grep -qi '^en_US.utf8$'

test "$(id -u ubuntu)" = 1000
test ! -e /home/qa
test ! -e /opt/swe-gui
# A desktop control listener is incompatible with the isolated testing account.
control_listeners="$(ss -H -lntup 'sport = :5000')"
if [[ -n "$control_listeners" ]]; then
    echo 'Desktop image exposes a service on reserved port 5000; use an image without that listener.' >&2
    exit 2
fi
test "$(. /etc/os-release; printf '%s' "$VERSION_ID")" = 22.04
test "$(uname -m)" = x86_64
test "$(findmnt -n -o FSTYPE /)" = ext4
test "$(timedatectl show -p Timezone --value)" = UTC
test -x /usr/bin/Xorg
test -x /usr/sbin/gdm3
test -f /etc/X11/xorg.conf.d/20-swe-sweep-gui-dummy.conf
