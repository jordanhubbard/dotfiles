#!/bin/sh

# Wake on LAN script for known hosts

set -e

usage() {
	echo "Usage: $0 <hostname>" >&2
	echo "" >&2
	echo "Available hosts:" >&2
	echo "  megamind" >&2
	echo "  fluffy" >&2
	echo "  nvwaffle" >&2
	exit 1
}

if [ $# -lt 1 ]; then
	usage
fi

host="$1"

# Hostname to MAC address mapping
tuples="megamind a8:a1:59:17:7a:54 fluffy f8:ff:c2:46:45:29 nvwaffle 3c:22:fb:e5:21:03"

_found=0
_mac=""
for x in $tuples; do
	if [ "$host" = "$x" ]; then
		_found=1
		continue
	fi
	if [ $_found -eq 1 ]; then
		_mac=$x
		break
	fi
done

if [ -z "$_mac" ]; then
	echo "Error: Host '$host' not found in known hosts" >&2
	usage
fi

if ! command -v wakeonlan >/dev/null 2>&1; then
	echo "Error: wakeonlan command not found" >&2
	echo "Install with: brew install wakeonlan (macOS) or apt-get install wakeonlan (Linux)" >&2
	exit 1
fi

echo "Waking up $host (MAC: $_mac)..."
if wakeonlan "$_mac"; then
	echo "Wake-on-LAN packet sent successfully"
	exit 0
else
	echo "Error: Failed to send wake-on-LAN packet" >&2
	exit 1
fi
