#!/bin/sh
set -eu

mkdir -p /var/lib/tor/hidden_service
chown -R debian-tor:debian-tor /var/lib/tor
chmod 700 /var/lib/tor/hidden_service

exec su -s /bin/sh -c "tor -f /etc/tor/torrc" debian-tor
