#!/bin/sh

# Start Jupyter notebook on remote host and open URL locally

set -e

HOST="${JUPYTER_HOST:-megamind.local}"
USER="${JUPYTER_USER:-jkh}"
NOTEBOOK_DIR="${JUPYTER_DIR:-Src/Notebooks}"
FILE=$(mktemp /tmp/jupyter-notebook.XXXXXX)

cleanup() {
	rm -f "${FILE}"
}
trap cleanup EXIT INT TERM

if ! command -v ssh >/dev/null 2>&1; then
	echo "Error: ssh not found" >&2
	exit 1
fi

if ! command -v open >/dev/null 2>&1; then
	echo "Error: open command not found (macOS only)" >&2
	exit 1
fi

echo "Starting Jupyter notebook on ${USER}@${HOST}..."
echo "Output will be saved to ${FILE}"

# Start background process to open URL after a delay
(
	sleep 5
	if [ -f "${FILE}" ]; then
		url=$(grep -E '^[[:space:]]+http://' "${FILE}" | head -1 | sed 's/^[[:space:]]*//')
		if [ -n "${url}" ]; then
			echo "Opening ${url}..."
			open "${url}"
		else
			echo "Warning: Could not find Jupyter URL in output" >&2
		fi
	fi
) &

# Start Jupyter notebook and capture output
ssh "${USER}@${HOST}" "cd ${NOTEBOOK_DIR} && jupyter notebook --no-browser --ip=0.0.0.0" 2>&1 | tee "${FILE}"
