#!/usr/bin/env sh
set -eu

# Audits log/metrics minimization settings and exports redacted runtime logs.
# Usage: sh src/scripts/logging-audit.sh [output_dir]

if ! command -v docker >/dev/null 2>&1; then
  echo "docker command not found" >&2
  exit 1
fi

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
SRC_DIR="$(CDPATH= cd -- "${SCRIPT_DIR}/.." && pwd)"
PROJECT_ROOT="$(CDPATH= cd -- "${SRC_DIR}/.." && pwd)"

# shellcheck source=/dev/null
. "${SRC_DIR}/hardening/logging-policy.env"

COMPOSE_FILE="${COMPOSE_FILE:-${SRC_DIR}/docker-compose.yml}"
TMP_BASE="${TMPDIR:-/tmp}/atlas-checks"
OUT_DIR="${1:-${TMP_BASE}/logging}"
mkdir -p "${OUT_DIR}"

STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
REPORT="${OUT_DIR}/logging-audit-${STAMP}.txt"
REDACTED_LOGS="${OUT_DIR}/runtime-redacted-${STAMP}.log"

redact_stream() {
  sed -E \
    -e 's/[0-9]{1,3}(\.[0-9]{1,3}){3}/[REDACTED_IP]/g' \
    -e 's/[a-z2-7]{56}\.onion/[REDACTED_ONION]/g'
}

inspect_log_cfg() {
  service="$1"
  cid="$(docker compose -f "${COMPOSE_FILE}" ps -q "${service}" 2>/dev/null || true)"
  if [ -z "${cid}" ]; then
    echo "service=${service} status=NOT_RUNNING"
    return
  fi
  docker inspect --format \
    "service=${service} status=RUNNING log_type={{.HostConfig.LogConfig.Type}} max-size={{index .HostConfig.LogConfig.Config \"max-size\"}} max-file={{index .HostConfig.LogConfig.Config \"max-file\"}}" \
    "${cid}" 2>/dev/null || echo "service=${service} status=INSPECT_FAILED"
}

{
  echo "# Logging/Metrics Minimization Audit"
  echo "generated_at_utc=${STAMP}"
  echo
  echo "## policy"
  echo "LOG_MAX_SIZE_WEB=${LOG_MAX_SIZE_WEB}"
  echo "LOG_MAX_FILE_WEB=${LOG_MAX_FILE_WEB}"
  echo "LOG_MAX_SIZE_TOR=${LOG_MAX_SIZE_TOR}"
  echo "LOG_MAX_FILE_TOR=${LOG_MAX_FILE_TOR}"
  echo "ARTIFACT_RETENTION_DAYS=${ARTIFACT_RETENTION_DAYS}"
  echo "LOG_EXPORT_TAIL_LINES=${LOG_EXPORT_TAIL_LINES}"
  echo
  echo "## static checks"
  if grep -q "access_log off;" "${SRC_DIR}/nginx/default.conf"; then
    echo "nginx_access_log=OFF"
  else
    echo "nginx_access_log=NOT_OFF"
  fi
  if grep -q "SafeLogging 1" "${SRC_DIR}/tor/torrc"; then
    echo "tor_safe_logging=ENABLED"
  else
    echo "tor_safe_logging=NOT_ENABLED"
  fi
  echo
  echo "## runtime logging config"
  inspect_log_cfg web
  inspect_log_cfg tor
  echo
  echo "## compose logging lines"
  docker compose -f "${COMPOSE_FILE}" config | grep -E "^[[:space:]]+logging:|^[[:space:]]+max-size:|^[[:space:]]+max-file:|^[[:space:]]+driver:" || true
} > "${REPORT}" 2>&1

docker compose -f "${COMPOSE_FILE}" logs --no-color --tail="${LOG_EXPORT_TAIL_LINES}" web tor 2>/dev/null \
  | redact_stream \
  > "${REDACTED_LOGS}" || true

echo "wrote ${REPORT}"
echo "wrote ${REDACTED_LOGS}"
