#!/usr/bin/env sh
set -eu

# Generates image digest report and SBOM artifacts.
# Usage: sh src/scripts/supply-chain-audit.sh [output_dir]

if ! command -v docker >/dev/null 2>&1; then
  echo "docker command not found" >&2
  exit 1
fi

TMP_BASE="${TMPDIR:-/tmp}/atlas-checks"
OUT_DIR="${1:-${TMP_BASE}/supply-chain}"
mkdir -p "${OUT_DIR}"

WEB_IMAGE="nginxinc/nginx-unprivileged@sha256:65e3e85dbaed8ba248841d9d58a899b6197106c23cb0ff1a132b7bfe0547e4c0"
BASE_IMAGE="debian@sha256:74d56e3931e0d5a1dd51f8c8a2466d21de84a271cd3b5a733b803aa91abf4421"
TOR_IMAGE="src-tor:latest"

STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
REPORT="${OUT_DIR}/supply-chain-audit-${STAMP}.txt"

{
  echo "# Supply Chain Audit"
  echo "generated_at_utc=${STAMP}"
  echo "web_image=${WEB_IMAGE}"
  echo "base_image=${BASE_IMAGE}"
  echo
  echo "## Pull/check pinned images"
  docker pull "${WEB_IMAGE}"
  docker pull "${BASE_IMAGE}"
  echo
  echo "## Repo digests"
  docker image inspect "${WEB_IMAGE}" --format '{{json .RepoDigests}}'
  docker image inspect "${BASE_IMAGE}" --format '{{json .RepoDigests}}'
} > "${REPORT}" 2>&1

if command -v docker >/dev/null 2>&1; then
  docker sbom "${WEB_IMAGE}" --format spdx-json --output "${OUT_DIR}/sbom-web-${STAMP}.spdx.json" >/dev/null 2>&1 || true
  if docker image inspect "${TOR_IMAGE}" >/dev/null 2>&1; then
    docker sbom "${TOR_IMAGE}" --format spdx-json --output "${OUT_DIR}/sbom-tor-${STAMP}.spdx.json" >/dev/null 2>&1 || true
  fi
fi

echo "wrote ${REPORT}"
echo "sbom artifacts (if generated): ${OUT_DIR}"
