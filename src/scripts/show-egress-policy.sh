#!/usr/bin/env sh
set -eu

# Show host firewall egress policy chain rules.

PROJECT_NAME="${PROJECT_NAME:-src}"
CHAIN="ATLAS_EGRESS_${PROJECT_NAME}"

if [ "$(id -u)" -eq 0 ]; then
  iptables -S "${CHAIN}" 2>/dev/null || {
    echo "chain ${CHAIN} not found"
    exit 0
  }
  exit 0
fi

if command -v sudo >/dev/null 2>&1; then
  sudo iptables -S "${CHAIN}" 2>/dev/null || {
    echo "chain ${CHAIN} not found"
    exit 0
  }
  exit 0
fi

echo "iptables requires root or sudo" >&2
exit 1
