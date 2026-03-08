#!/usr/bin/env sh
set -eu

# Prunes old logging artifacts based on policy retention days.
# Usage: sh src/scripts/prune-logging-artifacts.sh [days] [artifact_dir]

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
SRC_DIR="$(CDPATH= cd -- "${SCRIPT_DIR}/.." && pwd)"
PROJECT_ROOT="$(CDPATH= cd -- "${SRC_DIR}/.." && pwd)"

# shellcheck source=/dev/null
. "${SRC_DIR}/hardening/logging-policy.env"

DAYS="${1:-${ARTIFACT_RETENTION_DAYS}}"
TMP_BASE="${TMPDIR:-/tmp}/atlas-checks"
ARTIFACT_DIR="${2:-${TMP_BASE}/logging}"

mkdir -p "${ARTIFACT_DIR}"

find "${ARTIFACT_DIR}" -type f -mtime "+${DAYS}" -print -delete
echo "pruned artifacts older than ${DAYS} days in ${ARTIFACT_DIR}"
