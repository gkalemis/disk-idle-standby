#!/usr/bin/env bash

set -euo pipefail

PROJECT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
readonly PROJECT_DIR
readonly CONFIG_SOURCE=${1:-"${PROJECT_DIR}/sdb-idle-standby.conf"}

if (( EUID != 0 )); then
    printf 'Run as root: sudo %s [config-file]\n' "$0" >&2
    exit 1
fi

if [[ ! -f $CONFIG_SOURCE ]]; then
    printf 'Configuration not found: %s\n' "$CONFIG_SOURCE" >&2
    printf 'Copy sdb-idle-standby.conf.example and customize it first.\n' >&2
    exit 1
fi

install -m 0755 "${PROJECT_DIR}/sdb-idle-standby" \
    /usr/local/sbin/sdb-idle-standby
install -m 0600 "$CONFIG_SOURCE" /etc/default/sdb-idle-standby
install -m 0644 "${PROJECT_DIR}/sdb-idle-standby.service" \
    /etc/systemd/system/sdb-idle-standby.service

systemctl daemon-reload
systemctl enable --now sdb-idle-standby.service
systemctl --no-pager --full status sdb-idle-standby.service
