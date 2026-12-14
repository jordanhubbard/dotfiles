#!/bin/sh

# Mount 3D printer (Mars Pro/Mars2Pro) filesystem via SSHFS

set -e

usage() {
	echo "Usage: $0 hostname [mount-point]" >&2
	echo "  hostname     Hostname without .local suffix" >&2
	echo "  mount-point  Optional mount point (default: \$HOME/\$hostname)" >&2
	exit 1
}

if [ $# -lt 1 ]; then
	usage
fi

HOST="$1"
MOUNT_POINT="${2:-${HOME}/${HOST}}"

if ! command -v sshfs >/dev/null 2>&1; then
	echo "Error: sshfs not found. Please install sshfs (macOS: brew install macfuse sshfs)" >&2
	exit 1
fi

# Check if already mounted
if mountpoint -q "${MOUNT_POINT}" 2>/dev/null || \
   [ -n "$(mount | grep -F "${MOUNT_POINT}")" ]; then
	echo "Warning: ${MOUNT_POINT} appears to be already mounted" >&2
	echo "Unmounting first..."
	umount "${MOUNT_POINT}" 2>/dev/null || true
fi

mkdir -p "${MOUNT_POINT}" || {
	echo "Error: Cannot create mount point: ${MOUNT_POINT}" >&2
	exit 1
}

echo "Mounting ${HOST}.local:/dos/ to ${MOUNT_POINT}..."
sshfs -p 22 \
      "root@${HOST}.local:/dos/" \
      "${MOUNT_POINT}" \
      -oauto_cache,reconnect,defer_permissions,noappledouble,negative_vncache,volname="${HOST}" || {
	echo "Error: Failed to mount ${HOST}.local" >&2
	exit 1
}

echo "Successfully mounted ${HOST}.local to ${MOUNT_POINT}"
