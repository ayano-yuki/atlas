#!/usr/bin/env sh
set -eu

# Remove host firewall egress policy chain.
# Linux host only. Supports --dry-run.

DRY_RUN=0
for arg in "$@"; do
  if [ "$arg" = "--dry-run" ]; then
    DRY_RUN=1
  fi
done

PROJECT_NAME="${PROJECT_NAME:-src}"
CHAIN="ATLAS_EGRESS_${PROJECT_NAME}"

ipt() {
  if [ "${DRY_RUN}" -eq 1 ]; then
    echo "DRY_RUN iptables $*"
    return 0
  fi
  if [ "$(id -u)" -eq 0 ]; then
    iptables "$@"
    return
  fi
  if command -v sudo >/dev/null 2>&1; then
    sudo iptables "$@"
    return
  fi
  echo "iptables requires root or sudo" >&2
  exit 1
}

if ipt -C DOCKER-USER -j "${CHAIN}" 2>/dev/null; then
  ipt -D DOCKER-USER -j "${CHAIN}"
fi
ipt -F "${CHAIN}" 2>/dev/null || true
ipt -X "${CHAIN}" 2>/dev/null || true

echo "removed chain=${CHAIN} (if existed)"
if [ "${DRY_RUN}" -eq 1 ]; then
  echo "dry-run only; no firewall rules were changed"
fi
