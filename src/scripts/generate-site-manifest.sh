#!/usr/bin/env sh
set -eu

# Generate deterministic SHA256 manifest for immutable web content.
# Usage: sh src/scripts/generate-site-manifest.sh [output_dir]

if ! command -v sha256sum >/dev/null 2>&1; then
  echo "sha256sum command not found" >&2
  exit 1
fi

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
SRC_DIR="$(CDPATH= cd -- "${SCRIPT_DIR}/.." && pwd)"
PROJECT_ROOT="$(CDPATH= cd -- "${SRC_DIR}/.." && pwd)"

SITE_DIR="${SRC_DIR}/site"
MANIFEST="${SITE_DIR}/SHA256SUMS"
TMP_BASE="${TMPDIR:-/tmp}/atlas-checks"
OUT_DIR="${1:-${TMP_BASE}/content-integrity}"

mkdir -p "${OUT_DIR}"
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
ARTIFACT="${OUT_DIR}/site-manifest-${STAMP}.sha256"

TMP_FILE="$(mktemp)"
trap 'rm -f "${TMP_FILE}"' EXIT

(
  cd "${SITE_DIR}"
  find . -type f ! -name "SHA256SUMS" -print \
    | LC_ALL=C sort \
    | sed 's#^\./##' \
    | while IFS= read -r rel; do
        [ -n "${rel}" ] || continue
        sha256sum "${rel}"
      done
) > "${TMP_FILE}"

cp "${TMP_FILE}" "${MANIFEST}"
cp "${TMP_FILE}" "${ARTIFACT}"

echo "wrote ${MANIFEST}"
echo "wrote ${ARTIFACT}"
