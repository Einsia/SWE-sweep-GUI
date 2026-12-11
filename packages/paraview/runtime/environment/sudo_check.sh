#!/usr/bin/env bash

check_qa_sudo() {
    if ! command -v sudo >/dev/null; then
        return 0
    fi

    local sudo_result sudo_status=0
    sudo_result=$(LC_ALL=C sudo -n -l -U qa 2>&1) || sudo_status=$?
    if [[ ${sudo_result} == 'User qa is not allowed to run sudo on '*'.' &&
          ${sudo_result} != *$'\n'* ]]; then
        return 0
    fi

    echo "Could not confirm qa lacks sudo privileges (sudo exit ${sudo_status}): ${sudo_result}" >&2
    return 1
}
