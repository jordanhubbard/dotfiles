#!/bin/sh

# Change existing symlinks to point to a new location

set -e

DRY_RUN=n
usage() {
	echo "Usage: $0 [-d] from-str to-str file [ ... file]"
	echo
	echo "Options:"
	echo "  -d    Dry run - show what would be changed without making changes"
	echo
	echo "Example: $0 /usr/local /opt/local /mnt/app-links/*"
	exit 1
}

if [ $# -lt 3 ]; then
	usage
fi

if [ "$1" = "-h" ] || [ "$1" = "--help" ]; then
	usage
fi

if [ "$1" = "-d" ]; then
	DRY_RUN=y
	shift
fi

if [ $# -lt 3 ]; then
	echo "Error: Need at least 3 arguments after options" >&2
	usage
fi

from="$1"
to="$2"
shift 2

changed=0
for file in "$@"; do
	if [ ! -e "${file}" ]; then
		echo "Warning: ${file} does not exist, skipping" >&2
		continue
	fi
	
	if [ -L "${file}" ]; then
		if lval=$(readlink "${file}"); then
			target=$(echo "${lval}" | sed "s@${from}@${to}@")
			if [ "${lval}" != "${target}" ]; then
				if [ "${DRY_RUN}" = "y" ]; then
					echo "${file} -> ${target}"
				else
					rm -f "${file}"
					ln -s "${target}" "${file}"
					changed=$((changed + 1))
				fi
			fi
		else
			echo "Warning: Could not read symlink ${file}, skipping" >&2
		fi
	else
		echo "Warning: ${file} is not a symlink, skipping" >&2
	fi
done

if [ "${DRY_RUN}" = "n" ] && [ $changed -gt 0 ]; then
	echo "Updated ${changed} symlink(s)"
fi
