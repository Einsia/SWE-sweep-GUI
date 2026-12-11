#!/usr/bin/env bash
set -euo pipefail

[[ "$#" == 3 && "$EUID" == 0 ]] || exit 2
instance_id="$1"
data_volume_id="$2"
admin_user="$3"
[[ "$instance_id" =~ ^i-[0-9a-f]+$ && "$data_volume_id" =~ ^vol-[0-9a-f]+$ ]] || exit 2
[[ "$admin_user" =~ ^[a-z_][a-z0-9_-]{0,31}$ && "$(id -u "$admin_user")" == 1000 ]] || exit 2
[[ "$(cat /sys/devices/virtual/dmi/id/board_asset_tag)" == "$instance_id" ]] || exit 2

# A desktop control listener is incompatible with the isolated testing account.
control_listeners="$(ss -H -lntup 'sport = :5000')"
if [[ -n "$control_listeners" ]]; then
    echo 'Desktop image exposes a service on reserved port 5000; use an image without that listener.' >&2
    exit 2
fi

root_partition="$(readlink -f "$(findmnt -n -o SOURCE /)")"
[[ "$root_partition" =~ ^/dev/nvme[0-9]+n[0-9]+p([1-9][0-9]*)$ ]] || exit 2
root_number="${BASH_REMATCH[1]}"
root_disk="${root_partition%p$root_number}"
[[ "$(blockdev --getsize64 "$root_disk")" == 64424509440 ]] || exit 2
if (( $(blockdev --getsize64 "$root_partition") < 60000000000 )); then
    sgdisk -e "$root_disk"
    printf 'Yes\n' | parted ---pretend-input-tty "$root_disk" resizepart "$root_number" 100%
    partx -u -n "$root_number" "$root_disk"
    (( $(blockdev --getsize64 "$root_partition") > 60000000000 )) || exit 2
fi
resize2fs "$root_partition"
(( $(df -B1 --output=size / | tail -n 1) > 60000000000 )) || exit 2
[[ "$(readlink -f "$(findmnt -n -o SOURCE /)")" == "$root_partition" ]] || exit 2

serial="${data_volume_id//-/}"
device="/dev/disk/by-id/nvme-Amazon_Elastic_Block_Store_${serial}"
[[ -b "$device" ]] || { echo "Data volume device missing" >&2; exit 2; }
[[ "$(lsblk -dn -o SERIAL "$device" | tr -d ' ')" == "$serial" ]] || exit 2
[[ "$(blockdev --getsize64 "$device")" == 85899345920 ]] || exit 2
[[ "$(readlink -f "$device")" != "$(readlink -f "$(findmnt -n -o SOURCE /)")" ]] || exit 2

if mountpoint -q /opt/swe-gui; then
    [[ "$(readlink -f "$(findmnt -n -o SOURCE /opt/swe-gui)")" == "$(readlink -f "$device")" ]] || exit 2
else
    [[ -z "$(lsblk -dn -o FSTYPE "$device" | tr -d '[:space:]')" ]] || exit 2
    mkfs.ext4 -L swe-gui-data "$device"
    install -d -m 0755 /opt/swe-gui
    mount "$device" /opt/swe-gui
fi
uuid="$(blkid -s UUID -o value "$device")"
if ! grep -qE '^[^#]+[[:space:]]+/opt/swe-gui[[:space:]]+' /etc/fstab; then
    printf 'UUID=%s /opt/swe-gui ext4 defaults,nofail 0 2\n' "$uuid" >> /etc/fstab
fi

install -d -m 0755 /opt/swe-gui/apps /opt/swe-gui/bin /opt/swe-gui/manuals \
    /opt/swe-gui/provenance /opt/swe-gui/task /opt/swe-gui/apt \
    /opt/swe-gui/apt/lists /opt/swe-gui/apt/lists/partial \
    /opt/swe-gui/apt/archives /opt/swe-gui/apt/archives/partial
install -d -m 1777 /opt/swe-gui/tmp
install -d -m 0700 /opt/swe-gui/build /var/lib/swe-gui
if ! mountpoint -q /var/lib/swe-gui/build; then
    install -d -m 0700 /var/lib/swe-gui/build
    mount --bind /opt/swe-gui/build /var/lib/swe-gui/build
fi
[[ "$(stat -c '%d:%i' /var/lib/swe-gui/build)" == "$(stat -c '%d:%i' /opt/swe-gui/build)" ]] || exit 2
if ! grep -qE '^/opt/swe-gui/build[[:space:]]+/var/lib/swe-gui/build[[:space:]]+' /etc/fstab; then
    printf '/opt/swe-gui/build /var/lib/swe-gui/build none bind 0 0\n' >> /etc/fstab
fi
chmod 0700 /opt/swe-gui/build /var/lib/swe-gui/build

cat > /etc/apt/apt.conf.d/99swe-sweep-gui-data <<'APT'
Dir::State::Lists "/opt/swe-gui/apt/lists";
Dir::Cache::archives "/opt/swe-gui/apt/archives";
APT
cat > /opt/swe-gui/apt/ubuntu-build.list <<'APT'
deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://hk.archive.ubuntu.com/ubuntu/ jammy main restricted universe multiverse
deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://hk.archive.ubuntu.com/ubuntu/ jammy-updates main restricted universe multiverse
deb [signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://security.ubuntu.com/ubuntu jammy-security main restricted universe multiverse
APT
cat > /opt/swe-gui/bin/apt-build <<'APT'
#!/usr/bin/env bash
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
exec apt-get -o Dir::Etc::sourcelist=/opt/swe-gui/apt/ubuntu-build.list -o Dir::Etc::sourceparts=- "$@"
APT
chmod 0755 /opt/swe-gui/bin/apt-build
/opt/swe-gui/bin/apt-build update
/opt/swe-gui/bin/apt-build install -y --no-install-recommends scrot xdotool wmctrl python3-pil nftables curl git
node_packages=()
command -v node >/dev/null 2>&1 || node_packages+=(nodejs)
command -v npm >/dev/null 2>&1 || node_packages+=(npm)
if (( ${#node_packages[@]} )); then
    /opt/swe-gui/bin/apt-build install -y --no-install-recommends "${node_packages[@]}"
fi
node --version
env HOME=/root NPM_CONFIG_USERCONFIG=/dev/null npm --version

if [[ "$(timedatectl show -p Timezone --value)" != UTC ]]; then
    timedatectl set-timezone UTC
fi
[[ "$(timedatectl show -p Timezone --value)" == UTC ]] || exit 2

if id qa >/dev/null 2>&1; then
    [[ "$(id -u qa)" == 1001 && "$(getent passwd qa | cut -d: -f6)" == /home/qa ]] || exit 2
else
    [[ -z "$(getent passwd 1001 || true)" ]] || exit 2
    useradd --uid 1001 --create-home --shell /bin/bash qa
fi
passwd -l qa >/dev/null
install -d -o qa -g qa -m 0700 /opt/swe-gui/qa-home
if ! mountpoint -q /home/qa; then
    mount --bind /opt/swe-gui/qa-home /home/qa
fi
[[ "$(stat -c '%d:%i' /home/qa)" == "$(stat -c '%d:%i' /opt/swe-gui/qa-home)" ]] || exit 2
if ! grep -qE '^/opt/swe-gui/qa-home[[:space:]]+/home/qa[[:space:]]+' /etc/fstab; then
    printf '/opt/swe-gui/qa-home /home/qa none bind,x-systemd.requires-mounts-for=/opt/swe-gui 0 0\n' >> /etc/fstab
fi
chmod 0700 "/home/$admin_user" /home/qa
install -d -o qa -g qa -m 0700 /home/qa/work /home/qa/output /home/qa/.config \
    /home/qa/.local /home/qa/.local/share
install -o qa -g qa -m 0600 /dev/null /home/qa/.config/gnome-initial-setup-done

if grep -q '^AutomaticLogin=' /etc/gdm3/custom.conf; then
    sed -i 's/^AutomaticLogin=.*/AutomaticLogin=qa/' /etc/gdm3/custom.conf
else
    sed -i '/^\[daemon\]/a AutomaticLogin=qa' /etc/gdm3/custom.conf
fi
if grep -q '^AutomaticLoginEnable=' /etc/gdm3/custom.conf; then
    sed -i 's/^AutomaticLoginEnable=.*/AutomaticLoginEnable=true/' /etc/gdm3/custom.conf
else
    sed -i '/^\[daemon\]/a AutomaticLoginEnable=true' /etc/gdm3/custom.conf
fi

systemctl restart gdm3.service
for _ in $(seq 1 60); do
    if pgrep -u qa -f 'gnome-session|gnome-shell' >/dev/null; then break; fi
    sleep 2
done
pgrep -u qa -f 'gnome-session|gnome-shell' >/dev/null || { echo "qa desktop did not start" >&2; exit 2; }
[[ -r /run/user/1001/gdm/Xauthority ]] || { echo "qa Xauthority missing" >&2; exit 2; }
ln -sfn /run/user/1001/gdm/Xauthority /home/qa/.Xauthority
chown -h qa:qa /home/qa/.Xauthority
runuser -u qa -- env DISPLAY=:0 XAUTHORITY=/run/user/1001/gdm/Xauthority xrandr --current >/dev/null

runuser -u qa -- env -i HOME=/home/qa USER=qa LOGNAME=qa PATH=/usr/bin:/bin \
    DISPLAY=:0 XAUTHORITY=/run/user/1001/gdm/Xauthority \
    DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1001/bus XDG_RUNTIME_DIR=/run/user/1001 \
    gsettings set org.gnome.desktop.session idle-delay 0 || true
runuser -u qa -- env -i HOME=/home/qa USER=qa LOGNAME=qa PATH=/usr/bin:/bin \
    DISPLAY=:0 XAUTHORITY=/run/user/1001/gdm/Xauthority \
    DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1001/bus XDG_RUNTIME_DIR=/run/user/1001 \
    gsettings set org.gnome.desktop.screensaver lock-enabled false || true
runuser -u qa -- env DISPLAY=:0 XAUTHORITY=/run/user/1001/gdm/Xauthority xset s off
runuser -u qa -- env DISPLAY=:0 XAUTHORITY=/run/user/1001/gdm/Xauthority xset s noblank
runuser -u qa -- env DISPLAY=:0 XAUTHORITY=/run/user/1001/gdm/Xauthority xset -dpms || true

printf '{"instance_id":"%s","data_volume_id":"%s","data_uuid":"%s","qa_uid":%s,"display":":0"}\n' \
    "$instance_id" "$data_volume_id" "$uuid" "$(id -u qa)"
