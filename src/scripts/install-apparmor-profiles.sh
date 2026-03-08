#!/usr/bin/env sh
set -eu

# Linux host only. Requires apparmor_parser and root privileges.

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
ROOT_DIR="$(CDPATH= cd -- "${SCRIPT_DIR}/.." && pwd)"

sudo apparmor_parser -r "${ROOT_DIR}/security/apparmor/atlas-web"
sudo apparmor_parser -r "${ROOT_DIR}/security/apparmor/atlas-tor"

echo "AppArmor profiles loaded: atlas-web, atlas-tor"
