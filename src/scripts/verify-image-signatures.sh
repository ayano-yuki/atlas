#!/usr/bin/env sh
set -eu

# Optional signature verification helper (requires cosign).
# Usage: sh src/scripts/verify-image-signatures.sh

WEB_IMAGE="nginxinc/nginx-unprivileged@sha256:65e3e85dbaed8ba248841d9d58a899b6197106c23cb0ff1a132b7bfe0547e4c0"
BASE_IMAGE="debian@sha256:74d56e3931e0d5a1dd51f8c8a2466d21de84a271cd3b5a733b803aa91abf4421"

if ! command -v cosign >/dev/null 2>&1; then
  echo "cosign not installed. install cosign to run signature verification." >&2
  exit 2
fi

echo "verifying signatures (keyless attempt): ${WEB_IMAGE}"
cosign verify --keyless "${WEB_IMAGE}"

echo "verifying signatures (keyless attempt): ${BASE_IMAGE}"
cosign verify --keyless "${BASE_IMAGE}"

echo "signature verification completed"
