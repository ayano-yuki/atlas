#!/usr/bin/env sh
set -eu

# Apply host firewall egress policy for this compose project.
# Linux host only. Supports --dry-run.

DRY_RUN=0
for arg in "$@"; do
  if [ "$arg" = "--dry-run" ]; then
    DRY_RUN=1
  fi
done

COMPOSE_FILE="${COMPOSE_FILE:-src/docker-compose.yml}"
PROJECT_NAME="${PROJECT_NAME:-src}"

TOR_OUTBOUND_NET="${PROJECT_NAME}_tor_outbound"
HIDDEN_NET="${PROJECT_NAME}_hidden_service"
CHAIN="ATLAS_EGRESS_${PROJECT_NAME}"

if ! command -v docker >/dev/null 2>&1; then
  echo "docker command not found" >&2
  exit 1
fi

ipt() {
  if [ "${DRY_RUN}" -eq 1 ]; then
    echo "DRY_RUN iptables $*"
    return 0
  fi
  if [ "$(id -u)" -eq 0 ]; then
    iptables "$@"
    return
  fi
  if command -v sudo >/dev/null 2>&1; then
    sudo iptables "$@"
    return
  fi
  echo "iptables requires root or sudo" >&2
  exit 1
}

get_ip_on_net() {
  cid="$1"
  net="$2"
  docker inspect -f "{{range \$name,\$cfg := .NetworkSettings.Networks}}{{if eq \$name \"$net\"}}{{\$cfg.IPAddress}}{{end}}{{end}}" "$cid"
}

TOR_CID="$(docker compose -f "${COMPOSE_FILE}" ps -q tor)"
WEB_CID="$(docker compose -f "${COMPOSE_FILE}" ps -q web)"

if [ -z "${TOR_CID}" ] || [ -z "${WEB_CID}" ]; then
  echo "tor/web container ids not found. start services first." >&2
  exit 1
fi

TOR_OUTBOUND_IP="$(get_ip_on_net "${TOR_CID}" "${TOR_OUTBOUND_NET}")"
TOR_HIDDEN_IP="$(get_ip_on_net "${TOR_CID}" "${HIDDEN_NET}")"
WEB_HIDDEN_IP="$(get_ip_on_net "${WEB_CID}" "${HIDDEN_NET}")"
OUTBOUND_SUBNET="$(docker network inspect "${TOR_OUTBOUND_NET}" --format '{{(index .IPAM.Config 0).Subnet}}')"

if [ -z "${TOR_OUTBOUND_IP}" ] || [ -z "${TOR_HIDDEN_IP}" ] || [ -z "${WEB_HIDDEN_IP}" ] || [ -z "${OUTBOUND_SUBNET}" ]; then
  echo "failed to resolve required network addresses" >&2
  exit 1
fi

ipt -N "${CHAIN}" 2>/dev/null || true
if ! ipt -C DOCKER-USER -j "${CHAIN}" 2>/dev/null; then
  ipt -I DOCKER-USER 1 -j "${CHAIN}"
fi
ipt -F "${CHAIN}"

# Keep established connections working.
ipt -A "${CHAIN}" -m conntrack --ctstate RELATED,ESTABLISHED -j RETURN
# Permit Tor -> web on hidden service network.
ipt -A "${CHAIN}" -s "${TOR_HIDDEN_IP}" -d "${WEB_HIDDEN_IP}" -p tcp --dport 8080 -j RETURN
# Permit tor service outbound traffic.
ipt -A "${CHAIN}" -s "${TOR_OUTBOUND_IP}" -j RETURN
# Deny outbound traffic from any other container attached to tor_outbound network.
ipt -A "${CHAIN}" -s "${OUTBOUND_SUBNET}" -j DROP
# Defense in depth: deny direct outbound attempts from web container IP.
ipt -A "${CHAIN}" -s "${WEB_HIDDEN_IP}" -j DROP
ipt -A "${CHAIN}" -j RETURN

echo "applied chain=${CHAIN}"
echo "tor_outbound_ip=${TOR_OUTBOUND_IP}"
echo "tor_hidden_ip=${TOR_HIDDEN_IP}"
echo "web_hidden_ip=${WEB_HIDDEN_IP}"
echo "outbound_subnet=${OUTBOUND_SUBNET}"
if [ "${DRY_RUN}" -eq 1 ]; then
  echo "dry-run only; no firewall rules were changed"
fi
