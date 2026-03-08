#!/usr/bin/env sh
set -eu

# Checks if tracked tags have newer digests than pinned references.
# Usage: sh src/scripts/check-pinned-image-updates.sh [output_dir]

if ! command -v docker >/dev/null 2>&1; then
  echo "docker command not found" >&2
  exit 1
fi

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
SRC_DIR="$(CDPATH= cd -- "${SCRIPT_DIR}/.." && pwd)"
PROJECT_ROOT="$(CDPATH= cd -- "${SRC_DIR}/.." && pwd)"

# shellcheck source=/dev/null
. "${SRC_DIR}/hardening/update-policy.env"

TMP_BASE="${TMPDIR:-/tmp}/atlas-checks"
OUT_DIR="${1:-${TMP_BASE}/update-policy}"
mkdir -p "${OUT_DIR}"

STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
REPORT="${OUT_DIR}/image-update-check-${STAMP}.txt"

extract_digest() {
  ref="$1"
  echo "${ref##*@}"
}

resolve_tag_digest() {
  tag="$1"
  docker pull "${tag}" >/dev/null
  repo_digest="$(docker image inspect "${tag}" --format '{{index .RepoDigests 0}}')"
  extract_digest "${repo_digest}"
}

check_item() {
  name="$1"
  track_tag="$2"
  pinned_ref="$3"
  pinned_digest="$(extract_digest "${pinned_ref}")"
  latest_digest="$(resolve_tag_digest "${track_tag}")"

  if [ "${pinned_digest}" = "${latest_digest}" ]; then
    status="UP_TO_DATE"
  else
    status="UPDATE_AVAILABLE"
  fi

  echo "[$name]"
  echo "track_tag=${track_tag}"
  echo "pinned_ref=${pinned_ref}"
  echo "pinned_digest=${pinned_digest}"
  echo "latest_digest=${latest_digest}"
  echo "status=${status}"
  if [ "${status}" = "UPDATE_AVAILABLE" ]; then
    repo="${pinned_ref%%@*}"
    echo "recommended_pin=${repo}@${latest_digest}"
  fi
  echo
}

{
  echo "# Image Update Check"
  echo "generated_at_utc=${STAMP}"
  echo
  check_item "web" "${WEB_TRACK_TAG}" "${WEB_PINNED_REF}"
  check_item "tor-base" "${BASE_TRACK_TAG}" "${BASE_PINNED_REF}"
} > "${REPORT}" 2>&1

echo "wrote ${REPORT}"
