#!/bin/sh

# Wrapper script for summarize-document.py

set -e

if [ $# -lt 2 ]; then
	echo "Usage: $0 <document> <prompt> [additional prompt text...]" >&2
	exit 1
fi

DOC="$1"
shift

# Find the script in the same directory as this script
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd -P)"
SCRIPT="${SCRIPT_DIR}/summarize-document.py"

if [ ! -f "${SCRIPT}" ]; then
	echo "Error: summarize-document.py not found at ${SCRIPT}" >&2
	exit 1
fi

if ! command -v python3 >/dev/null 2>&1; then
	echo "Error: python3 not found" >&2
	exit 1
fi

exec python3 "${SCRIPT}" "${DOC}" "$@"
