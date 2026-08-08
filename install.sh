#!/usr/bin/env bash

set -euo pipefail

PROJECT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
readonly PROJECT_DIR
readonly CONFIG_SOURCE=${1:-"${PROJECT_DIR}/disk-idle-standby.conf"}

if (( EUID != 0 )); then
    printf 'Run as root: sudo %s [config-file]\n' "$0" >&2
    exit 1
fi

if [[ ! -f $CONFIG_SOURCE ]]; then
    printf 'Configuration not found: %s\n' "$CONFIG_SOURCE" >&2
    printf 'Copy disk-idle-standby.conf.example and customize it first.\n' >&2
    exit 1
fi

install -m 0755 "${PROJECT_DIR}/disk-idle-standby" \
    /usr/local/sbin/disk-idle-standby
install -m 0600 "$CONFIG_SOURCE" /etc/default/disk-idle-standby
install -m 0644 "${PROJECT_DIR}/disk-idle-standby.service" \
    /etc/systemd/system/disk-idle-standby.service

systemctl daemon-reload
systemctl enable --now disk-idle-standby.service
systemctl --no-pager --full status disk-idle-standby.service
