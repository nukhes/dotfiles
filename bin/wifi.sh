#!/bin/sh
set -eu

SSID="${1:?uso: $0 <ssid> <senha> [ip/cidr gateway dns]}"
PSK="${2:?uso: $0 <ssid> <senha> [ip/cidr gateway dns]}"
IP="${3:-}"
GW="${4:-}"
DNS="${5:-}"

case "$SSID" in
	*[!a-zA-Z0-9_-\ ]*)
		FILE="=$(printf '%s' "$SSID" | od -An -tx1 | tr -d ' \n').psk"
		;;
	*)
		FILE="$SSID.psk"
		;;
esac

mkdir -p /etc/iwd
cat << 'EOF' > /etc/iwd/main.conf
[General]
EnableNetworkConfiguration=true
EOF

mkdir -p /var/lib/iwd
chmod 700 /var/lib/iwd

umask 077
{
	printf '[Security]\nPassphrase=%s\n\n[Settings]\nAutoConnect=true\n' "$PSK"
	if [ -n "$IP" ]; then
		printf '\n[IPv4]\nAddress=%s\n' "$IP"
		[ -n "$GW" ] && printf 'Gateway=%s\n' "$GW"
		[ -n "$DNS" ] && printf 'DNS=%s\n' "$DNS"
	fi
} > "/var/lib/iwd/$FILE"

for svc in dbus iwd; do
	rc-update show default | grep -qw "$svc" || rc-update add "$svc" default
	rc-service "$svc" status >/dev/null 2>&1 || rc-service "$svc" start
done
