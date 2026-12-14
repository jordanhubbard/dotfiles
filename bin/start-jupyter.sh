#!/bin/sh

set -e

usage() {
	echo "Usage: $0 [-d] [-r] [-p port] [-h notebook-dir]" >&2
	echo "  -d    Run containerized (Docker)" >&2
	echo "  -r    Run as root in container (requires -d)" >&2
	echo "  -p    Port number (default: 8888)" >&2
	echo "  -h    Notebook directory (default: \$HOME/Src/Notebooks)" >&2
	exit 1
}

# Increase the JIT cache size for Ampere because otherwise EXPLODE
export CUDA_CACHE_MAXSIZE=2147483648
export CONTAINER="${JUPYTER_CONTAINER:-nvcr.io/nvidia/tensorflow:21.09-tf1-py3}"
export JUPYTER_CMD="jupyter notebook --no-browser --ip=0.0.0.0"
export DEFHOME="${JUPYTER_DIR:-${HOME}/Src/Notebooks}"
export PORT=8888
CONTAINERIZED=0
RUN_AS_ROOT=0

while [ $# -gt 0 ]; do
	case "$1" in
		-h|--help)
			usage
			;;
		-d)
			CONTAINERIZED=1
			shift
			;;
		-r)
			RUN_AS_ROOT=1
			shift
			;;
		-p)
			PORT="$2"
			shift 2
			;;
		*)
			echo "Unknown option: $1" >&2
			usage
			;;
	esac
done

# Validate root flag
if [ ${RUN_AS_ROOT} -eq 1 ] && [ ${CONTAINERIZED} -eq 0 ]; then
	echo "Error: -r option requires -d option" >&2
	exit 1
fi

# Start the notebook server in notebooks directory, if possible.
if [ ! -d "${DEFHOME}" ]; then
	echo "Warning: ${DEFHOME} does not exist, using ${HOME}" >&2
	DEFHOME="${HOME}"
fi

if [ ${CONTAINERIZED} -eq 1 ]; then
	if ! command -v docker >/dev/null 2>&1; then
		echo "Error: docker not found. Please install Docker." >&2
		exit 1
	fi

	if ! docker info >/dev/null 2>&1; then
		echo "Error: Docker daemon is not running." >&2
		exit 1
	fi

	USER_ARG=""
	ROOT_ARG=""
	if [ ${RUN_AS_ROOT} -eq 1 ]; then
		ROOT_ARG="--allow-root"
	else
		USER_ARG="-u $(id -u):$(id -g)"
	fi

	echo "Starting Jupyter notebook in container on port ${PORT}..."
	echo "Notebook directory: ${DEFHOME}"
	
	docker run --gpus all \
		${USER_ARG} \
		-v "${DEFHOME}:/workspace/Notebooks" \
		-it \
		-p "${PORT}:8888" \
		--shm-size=1g \
		--ulimit memlock=-1 \
		--ulimit stack=67108864 \
		"${CONTAINER}" \
		${JUPYTER_CMD} ${ROOT_ARG}
else
	# Simple bare-metal case - just run the jupyter command
	if ! command -v jupyter >/dev/null 2>&1; then
		echo "Error: jupyter not found. Please install Jupyter." >&2
		exit 1
	fi

	echo "Starting Jupyter notebook on port ${PORT}..."
	echo "Notebook directory: ${DEFHOME}"
	cd "${DEFHOME}" || {
		echo "Error: Cannot change to directory: ${DEFHOME}" >&2
		exit 1
	}
	${JUPYTER_CMD} --port="${PORT}"
fi
