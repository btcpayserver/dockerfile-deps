#!/bin/sh
set -e

mkdir -p "$(dirname "$TOR_CONFIG")"

mkdir -p "$TOR_DATA"
chown -R tor "$TOR_DATA"
chmod 700 "$TOR_DATA"

mkdir -p "/var/lib/tor/hidden_services"
chown -R tor /var/lib/tor/hidden_services
chmod 700 /var/lib/tor/hidden_services

cat <<-EOF > "$TOR_CONFIG"
ControlPort 0.0.0.0:9051
SOCKSPort 0.0.0.0:9050
${TOR_EXTRA_ARGS}
EOF

if ! [ -z "${TOR_ADDITIONAL_CONFIG}" ]; then
    echo "%include $TOR_ADDITIONAL_CONFIG" >> "$TOR_CONFIG"
    echo "" >> "$TOR_ADDITIONAL_CONFIG"
    echo "Added '%include $TOR_ADDITIONAL_CONFIG' to tor config"
fi

chown -R tor "$(dirname "$TOR_CONFIG")"

if [ -f "${TOR_PASSWORD_FILE}" ]; then
    TOR_PASSWORD="$(cat "$TOR_PASSWORD_FILE")"
fi

if ! [ -z "${TOR_PASSWORD}" ]; then
    # Tor writes startup warnings to stdout alongside the hash unless run with --quiet.
    TOR_PASSWORD_HASH="$(gosu tor tor --quiet --hash-password "$TOR_PASSWORD")"
    echo "HashedControlPassword $TOR_PASSWORD_HASH" >> "$TOR_CONFIG"
    echo "'HashedControlPassword $TOR_PASSWORD_HASH' added to tor config"
fi

exec gosu tor "$@"
