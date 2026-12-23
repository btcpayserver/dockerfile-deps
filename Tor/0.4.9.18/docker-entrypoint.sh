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
    # This run gets no config file, so tor always uses its built-in default data
    # directory regardless of $TOR_DATA, and when that directory is not mode 0700
    # it prints "[warn] Fixing permissions on directory ..." on stdout, before the
    # hash. Capturing stdout whole puts that line into the torrc below, and tor then
    # rejects its own config: "Unknown option '16:...'". The hash is kept in an
    # assignment of its own so that a failing hash command still stops the script:
    # with a pipeline, only the last command's status is checked.
    TOR_PASSWORD_OUTPUT="$(gosu tor tor --hash-password "$TOR_PASSWORD")"
    TOR_PASSWORD_HASH="$(printf '%s\n' "$TOR_PASSWORD_OUTPUT" | tail -n 1)"
    echo "HashedControlPassword $TOR_PASSWORD_HASH" >> "$TOR_CONFIG"
    echo "'HashedControlPassword $TOR_PASSWORD_HASH' added to tor config"
fi

exec gosu tor "$@"
