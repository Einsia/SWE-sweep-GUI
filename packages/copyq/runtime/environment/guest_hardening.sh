#!/usr/bin/env bash
set -euo pipefail
script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
source "${script_dir}/sudo_check.sh"

if [[ ${EUID} -ne 0 ]]; then
    echo 'guest hardening requires root' >&2
    exit 1
fi

qa_uid=$(id -u qa)
if [[ ${qa_uid} != 1001 ]]; then
    echo "qa UID must be 1001; found ${qa_uid}" >&2
    exit 1
fi

listeners=$(ss -H -lntup 'sport = :5000')
if [[ -n ${listeners} ]]; then
    echo 'Port 5000 has a TCP or UDP listener' >&2
    exit 1
fi

for group in $(id -nG qa); do
    case ${group} in
        root|sudo|wheel|docker|lxd|lxd-admin|incus|incus-admin|netdev|adm|systemd-journal|systemd-network|disk|shadow|libvirt|libvirt-qemu|podman)
            echo "qa retains privileged group: ${group}" >&2
            exit 1
            ;;
    esac
done

check_qa_sudo

polkit_version=$(pkaction --version)
if [[ ! ${polkit_version} =~ ([0-9]+)\.([0-9]+) ]]; then
    echo "Unrecognized polkit version: ${polkit_version}" >&2
    exit 1
fi
polkit_major=$((10#${BASH_REMATCH[1]}))
polkit_minor=$((10#${BASH_REMATCH[2]}))
if (( polkit_major == 0 && polkit_minor == 105 )); then
    source_rule=${script_dir}/49-qa-network-deny.pkla
    target_rule=/etc/polkit-1/localauthority/50-local.d/49-swe-sweep-gui-qa-network-deny.pkla
elif (( polkit_major > 0 || polkit_minor > 105 )); then
    source_rule=${script_dir}/49-qa-network-deny.rules
    target_rule=/etc/polkit-1/rules.d/49-swe-sweep-gui-qa-network-deny.rules
else
    echo "Unsupported polkit version: ${polkit_version}" >&2
    exit 1
fi

if [[ -e ${target_rule} ]] && ! cmp -s -- "${source_rule}" "${target_rule}"; then
    echo "Existing ${target_rule} differs; refusing to replace it" >&2
    exit 1
fi
install -d -o root -g root -m 0755 -- "$(dirname -- "${target_rule}")"
install -o root -g root -m 0644 -- "${source_rule}" "${target_rule}"
echo "Guest hardening checks passed; qa network administration policy installed: ${target_rule}"
