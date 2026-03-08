#!/usr/bin/env sh
set -eu

# Audits Docker daemon/host hardening state and writes a timestamped report.
# Usage: sh src/scripts/audit-docker-host.sh [output_dir]

if ! command -v docker >/dev/null 2>&1; then
  echo "docker command not found" >&2
  exit 1
fi

TMP_BASE="${TMPDIR:-/tmp}/atlas-checks"
OUT_DIR="${1:-${TMP_BASE}}"
mkdir -p "${OUT_DIR}"

STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
REPORT="${OUT_DIR}/docker-host-audit-${STAMP}.txt"

{
  echo "# Docker Host Hardening Audit"
  echo "generated_at_utc=${STAMP}"
  echo
  echo "## docker version"
  docker version || true
  echo
  echo "## docker info"
  docker info || true
  echo
  echo "## focused checks"
  echo "- rootless:"
  docker info 2>/dev/null | grep -i rootless || echo "  not detected in docker info output"
  echo "- security options:"
  docker info --format '{{json .SecurityOptions}}' 2>/dev/null || true
  echo "- logging driver:"
  docker info --format '{{.LoggingDriver}}' 2>/dev/null || true
} > "${REPORT}" 2>&1

echo "wrote ${REPORT}"
