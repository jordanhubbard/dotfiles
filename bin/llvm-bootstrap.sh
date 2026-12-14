#!/bin/sh

set -e

usage()
{
	[ $# -gt 0 ] && echo "$*" >&2
	echo "Usage: $0 [-r] [-j n] [-b branch] [-p path]" >&2
	echo "  -r    Resume build (don't clean first)" >&2
	echo "  -j n  Number of parallel jobs (default: 4)" >&2
	echo "  -b    Git branch to checkout (default: main)" >&2
	echo "  -p    Path to llvm-project directory (default: \$HOME/Src/llvm-project)" >&2
	exit 1
}

_LLVM_PROJ="${HOME}/Src/llvm-project"
_RESUME=0
_BRANCH=""
_JOBS=4

while getopts hrj:b:p: flag; do
    case "${flag}" in
	h) usage
	   ;;

	r) _RESUME=1
	   ;;

	j) _JOBS=${OPTARG}
	   if ! [ "${_JOBS}" -gt 0 ] 2>/dev/null; then
	       usage "Invalid number of jobs: ${_JOBS}"
	   fi
	   ;;

	b) _BRANCH="${OPTARG}"
	   ;;

	p) _LLVM_PROJ="${OPTARG}"
	   ;;

	*) usage
	   ;;
    esac
done

# Check if we're already in an llvm-project directory
if [ ! -d "${_LLVM_PROJ}" ] && [ -d "llvm-project" ]; then
	_LLVM_PROJ="llvm-project"
fi

_PROJ_DIR=$(dirname "${_LLVM_PROJ}")
_PROJ_NAME=$(basename "${_LLVM_PROJ}")

if [ ! -d "${_LLVM_PROJ}" ]; then
	if [ ! -d "${_PROJ_DIR}" ]; then
		mkdir -p "${_PROJ_DIR}" || usage "Can't create directory: ${_PROJ_DIR}"
	fi
	cd "${_PROJ_DIR}" || usage "Can't change to directory: ${_PROJ_DIR}"
	
	_CLONE_ARGS="--depth=1"
	if [ -n "${_BRANCH}" ]; then
		_CLONE_ARGS="${_CLONE_ARGS} -b ${_BRANCH}"
	fi
	
	echo "Checking out llvm project in $(pwd) ${_BRANCH:+branch: ${_BRANCH}}"
	git clone ${_CLONE_ARGS} https://github.com/llvm/llvm-project.git || \
		usage "Can't clone LLVM project"
	cd "${_PROJ_NAME}" || usage "Failed to change to llvm-project directory"
else
	cd "${_LLVM_PROJ}" || usage "Can't change to llvm-project directory"
	if [ -d ".git" ]; then
		echo "Updating llvm-project repository..."
		git pull || echo "Warning: git pull failed, continuing anyway" >&2
	else
		echo "Warning: ${_LLVM_PROJ} doesn't appear to be a git repository" >&2
	fi
fi

if [ ${_RESUME} -eq 1 ]; then
	echo "Resuming: Not cleaning first."
	if [ ! -d "build" ]; then
		echo "Warning: build directory doesn't exist, creating it" >&2
		mkdir -p build
	fi
else
	echo "Cleaning previous build..."
	rm -rf build
	mkdir build
fi

cd build || usage "Can't change to build directory"

# Use clang if available
if command -v clang >/dev/null 2>&1; then
	export CC=clang
	export CXX=clang++
	echo "Using compiler: $(which clang)"
fi

echo "Configuring LLVM with CMake..."
cmake -DCMAKE_BUILD_TYPE=Release \
      -DLLVM_ENABLE_PROJECTS='clang;clang-tools-extra;lldb;compiler-rt;lld;polly' \
      ../llvm || usage "CMake step failed"

echo "Building LLVM with ${_JOBS} parallel jobs..."
make -j"${_JOBS}" || usage "Build failed"

echo "Installing LLVM..."
sudo make install || usage "Installation failed"

echo "LLVM build and installation complete!"
