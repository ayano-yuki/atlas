#!/usr/bin/env sh
set -eu

# Availability audit for hidden service stack.
# Usage: sh src/scripts/availability-check.sh [output_dir]

if ! command -v docker >/dev/null 2>&1; then
  echo "docker command not found" >&2
  exit 1
fi

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
SRC_DIR="$(CDPATH= cd -- "${SCRIPT_DIR}/.." && pwd)"
PROJECT_ROOT="$(CDPATH= cd -- "${SRC_DIR}/.." && pwd)"

# shellcheck source=/dev/null
. "${SRC_DIR}/hardening/availability-policy.env"

COMPOSE_FILE="${COMPOSE_FILE:-${SRC_DIR}/docker-compose.yml}"
TMP_BASE="${TMPDIR:-/tmp}/atlas-checks"
OUT_DIR="${1:-${TMP_BASE}/availability}"
mkdir -p "${OUT_DIR}"

dc_exec() {
  MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*' docker compose -f "${COMPOSE_FILE}" exec -T "$@"
}

STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
REPORT="${OUT_DIR}/availability-check-${STAMP}.txt"

tor_cid="$(docker compose -f "${COMPOSE_FILE}" ps -q tor)"
web_cid="$(docker compose -f "${COMPOSE_FILE}" ps -q web)"

if [ -z "${tor_cid}" ] || [ -z "${web_cid}" ]; then
  echo "tor/web containers not running" >&2
  exit 1
fi

tor_status="$(docker inspect --format '{{.State.Status}}' "${tor_cid}")"
web_status="$(docker inspect --format '{{.State.Status}}' "${web_cid}")"
tor_health="$(docker inspect --format '{{if .State.Health}}{{.State.Health.Status}}{{else}}none{{end}}' "${tor_cid}")"
web_health="$(docker inspect --format '{{if .State.Health}}{{.State.Health.Status}}{{else}}none{{end}}' "${web_cid}")"

onion="$(dc_exec tor cat "${HOSTNAME_PATH}" 2>/dev/null || true)"
onion_valid="false"
if echo "${onion}" | grep -Eq '^[a-z2-7]{56}\.onion$'; then
  onion_valid="true"
fi
onion_hash="$(printf '%s' "${onion}" | sha256sum | awk '{print $1}')"
onion_len="$(printf '%s' "${onion}" | wc -c | tr -d ' ')"

bootstrap_ok="false"
if docker compose -f "${COMPOSE_FILE}" logs --no-color --tail=300 tor | grep -q "Bootstrapped 100% (done)"; then
  bootstrap_ok="true"
fi

web_head="$(dc_exec web /bin/sh -c "wget -qO- http://127.0.0.1:8080/ | head -n 1" 2>/dev/null || true)"
web_ok="false"
if [ "${web_head}" = "<!doctype html>" ]; then
  web_ok="true"
fi

{
  echo "# Hidden Service Availability Check"
  echo "generated_at_utc=${STAMP}"
  echo "hs_intro_points_policy=${HS_INTRO_POINTS}"
  echo
  echo "tor_status=${tor_status}"
  echo "tor_health=${tor_health}"
  echo "web_status=${web_status}"
  echo "web_health=${web_health}"
  echo
  echo "onion_valid=${onion_valid}"
  echo "onion_length=${onion_len}"
  echo "onion_sha256=${onion_hash}"
  echo
  echo "tor_bootstrap_100=${bootstrap_ok}"
  echo "web_http_ok=${web_ok}"
} > "${REPORT}" 2>&1

echo "wrote ${REPORT}"
