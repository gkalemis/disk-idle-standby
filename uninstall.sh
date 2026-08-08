#!/usr/bin/env bash

set -euo pipefail

readonly SERVICE='disk-idle-standby.service'
readonly SCRIPT_PATH='/usr/local/sbin/disk-idle-standby'
readonly UNIT_PATH="/etc/systemd/system/${SERVICE}"
readonly CONFIG_PATH='/etc/default/disk-idle-standby'

purge_config=0

usage() {
    printf 'Usage: %s [--purge]\n' "$0"
    printf '  --purge  Also remove %s\n' "$CONFIG_PATH"
}

case ${1:-} in
    '') ;;
    --purge) purge_config=1 ;;
    -h|--help)
        usage
        exit 0
        ;;
    *)
        usage >&2
        exit 2
        ;;
esac

if (( $# > 1 )); then
    usage >&2
    exit 2
fi

if (( EUID != 0 )); then
    printf 'Run as root: sudo %s [--purge]\n' "$0" >&2
    exit 1
fi

if systemctl cat "$SERVICE" >/dev/null 2>&1; then
    systemctl disable --now "$SERVICE"
fi

rm -f -- "$UNIT_PATH" "$SCRIPT_PATH"

if (( purge_config == 1 )); then
    rm -f -- "$CONFIG_PATH"
    printf 'Removed configuration: %s\n' "$CONFIG_PATH"
elif [[ -e $CONFIG_PATH ]]; then
    printf 'Preserved configuration: %s\n' "$CONFIG_PATH"
fi

systemctl daemon-reload
systemctl reset-failed "$SERVICE" >/dev/null 2>&1 || true

printf 'Uninstalled %s\n' "$SERVICE"
