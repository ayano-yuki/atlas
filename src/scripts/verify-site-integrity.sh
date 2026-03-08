#!/usr/bin/env sh
set -eu

# Verify immutable content delivery controls.
# Usage: sh src/scripts/verify-site-integrity.sh [output_dir]

if ! command -v docker >/dev/null 2>&1; then
  echo "docker command not found" >&2
  exit 1
fi

if ! command -v sha256sum >/dev/null 2>&1; then
  echo "sha256sum command not found" >&2
  exit 1
fi

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
SRC_DIR="$(CDPATH= cd -- "${SCRIPT_DIR}/.." && pwd)"
PROJECT_ROOT="$(CDPATH= cd -- "${SRC_DIR}/.." && pwd)"

SITE_DIR="${SRC_DIR}/site"
TMP_BASE="${TMPDIR:-/tmp}/atlas-checks"
OUT_DIR="${1:-${TMP_BASE}/content-integrity}"

mkdir -p "${OUT_DIR}"
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
REPORT="${OUT_DIR}/site-integrity-${STAMP}.txt"

dc() {
  (
    cd "${PROJECT_ROOT}"
    docker compose -f src/docker-compose.yml -f src/docker-compose.immutable-content.yml "$@"
  )
}

dc_exec() {
  (
    cd "${PROJECT_ROOT}"
    MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*' docker compose -f src/docker-compose.yml -f src/docker-compose.immutable-content.yml exec -T "$@"
  )
}

sh "${SCRIPT_DIR}/generate-site-manifest.sh" "${OUT_DIR}" >/dev/null

local_manifest_ok="false"
if (cd "${SITE_DIR}" && sha256sum -c SHA256SUMS >/dev/null 2>&1); then
  local_manifest_ok="true"
fi

dc up -d --build web >/dev/null

web_cid="$(dc ps -q web)"
if [ -z "${web_cid}" ]; then
  echo "web container not found" >&2
  exit 1
fi

container_manifest_ok="false"
if dc_exec web /bin/sh -c "cd /usr/share/nginx/html && sha256sum -c SHA256SUMS >/dev/null 2>&1"; then
  container_manifest_ok="true"
fi

immutable_mount_ok="true"
if docker inspect --format '{{range .Mounts}}{{println .Destination}}{{end}}' "${web_cid}" | grep -q '^/usr/share/nginx/html$'; then
  immutable_mount_ok="false"
fi

cache_policy_ok="false"
if dc_exec web /bin/sh -c "grep -q 'Cache-Control \"no-store, no-cache, must-revalidate, max-age=0\"' /etc/nginx/conf.d/default.conf"; then
  cache_policy_ok="true"
fi

{
  echo "# Site Integrity Verification"
  echo "generated_at_utc=${STAMP}"
  echo
  echo "local_manifest_ok=${local_manifest_ok}"
  echo "container_manifest_ok=${container_manifest_ok}"
  echo "immutable_mount_ok=${immutable_mount_ok}"
  echo "cache_policy_ok=${cache_policy_ok}"
} > "${REPORT}" 2>&1

echo "wrote ${REPORT}"

if [ "${local_manifest_ok}" != "true" ] || [ "${container_manifest_ok}" != "true" ] || [ "${immutable_mount_ok}" != "true" ] || [ "${cache_policy_ok}" != "true" ]; then
  echo "site integrity verification failed" >&2
  exit 1
fi
