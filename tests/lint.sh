#!/bin/bash
#
# Syntax-check and shellcheck the installer scripts (install.sh, lib/, modules/, profiles/, tests/).
# Uses a local shellcheck if there is one, otherwise the koalaman/shellcheck docker image.
#

set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1

files=(install.sh lib/*.sh modules/*.sh profiles/*.sh tests/*.sh)
status=0

echo "==> bash -n"
for f in "${files[@]}"; do
	bash -n "$f" || status=1
done

echo "==> shellcheck"
if command -v shellcheck >/dev/null 2>&1; then
	shellcheck -x -S warning "${files[@]}" || status=1
elif command -v docker >/dev/null 2>&1; then
	docker run --rm -v "$PWD":/mnt:ro -w /mnt koalaman/shellcheck:stable -x -S warning "${files[@]}" || status=1
else
	echo "shellcheck not found (install it or docker), skipped"
fi

[ $status = 0 ] && echo "OK"
exit $status
