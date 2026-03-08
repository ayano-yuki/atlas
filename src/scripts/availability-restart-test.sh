#!/usr/bin/env sh
set -eu

# Restart tor service and verify onion hostname persistence + bootstrap.
# Usage: sh src/scripts/availability-restart-test.sh [output_dir]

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
REPORT="${OUT_DIR}/availability-restart-${STAMP}.txt"

read_onion() {
  dc_exec tor cat "${HOSTNAME_PATH}" 2>/dev/null | tr -d '\r\n' || true
}

wait_for_onion() {
  t="$1"
  while [ "${t}" -gt 0 ]; do
    v="$(read_onion)"
    if echo "${v}" | grep -Eq '^[a-z2-7]{56}\.onion$'; then
      echo "${v}"
      return 0
    fi
    sleep 2
    t=$((t - 2))
  done
  echo ""
}

before_onion="$(wait_for_onion 60)"
before_hash="$(printf '%s' "${before_onion}" | sha256sum | awk '{print $1}')"

docker compose -f "${COMPOSE_FILE}" restart tor >/dev/null
sleep "${RESTART_VERIFY_WAIT_SECONDS}"

tor_cid="$(docker compose -f "${COMPOSE_FILE}" ps -q tor)"
started_at="$(docker inspect --format '{{.State.StartedAt}}' "${tor_cid}")"

bootstrap_ok="false"
timeout="${BOOTSTRAP_TIMEOUT_SECONDS}"
while [ "${timeout}" -gt 0 ]; do
  if docker logs --since "${started_at}" "${tor_cid}" 2>/dev/null | grep -q "Bootstrapped 100% (done)"; then
    bootstrap_ok="true"
    break
  fi
  sleep 5
  timeout=$((timeout - 5))
done

after_onion="$(wait_for_onion 60)"
after_hash="$(printf '%s' "${after_onion}" | sha256sum | awk '{print $1}')"

same_onion="false"
if [ "${before_onion}" = "${after_onion}" ] && [ -n "${before_onion}" ]; then
  same_onion="true"
fi

{
  echo "# Hidden Service Restart Availability Test"
  echo "generated_at_utc=${STAMP}"
  echo "restart_wait_seconds=${RESTART_VERIFY_WAIT_SECONDS}"
  echo "bootstrap_timeout_seconds=${BOOTSTRAP_TIMEOUT_SECONDS}"
  echo
  echo "before_onion_sha256=${before_hash}"
  echo "after_onion_sha256=${after_hash}"
  echo "same_onion=${same_onion}"
  echo "bootstrap_100_after_restart=${bootstrap_ok}"
} > "${REPORT}" 2>&1

echo "wrote ${REPORT}"

if [ "${same_onion}" != "true" ] || [ "${bootstrap_ok}" != "true" ]; then
  echo "availability restart test failed" >&2
  exit 1
fi
