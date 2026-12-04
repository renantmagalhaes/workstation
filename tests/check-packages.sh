#!/bin/bash
#
# Verify every packages/<distro>/*.txt list resolves, using throwaway containers.
# Nothing is installed: zypper/apt run in dry-run mode.
#
#   tests/check-packages.sh               # all distros
#   tests/check-packages.sh opensuse      # just one
#
# Needs docker. The repo is mounted read-only into the container.
#

set -uo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

declare -A IMAGE=(
	[opensuse]=opensuse/tumbleweed
	[debian]=debian:trixie
)

# ---------------------------------------------------------------------------
# Host side: start one container per distro
# ---------------------------------------------------------------------------
if [ "${1:-}" != "--inside" ]; then
	command -v docker >/dev/null 2>&1 || {
		echo "docker is required" >&2
		exit 1
	}
	distros=("$@")
	[ ${#distros[@]} -gt 0 ] || distros=(opensuse debian)
	status=0
	for d in "${distros[@]}"; do
		[ -n "${IMAGE[$d]:-}" ] || {
			echo "Unknown distro: $d (known: ${!IMAGE[*]})" >&2
			exit 1
		}
		echo "################ $d (${IMAGE[$d]}) ################"
		docker run --rm -v "$REPO_DIR":/repo:ro -e DISTRO="$d" "${IMAGE[$d]}" \
			bash /repo/tests/check-packages.sh --inside || status=1
	done
	exit $status
fi

# ---------------------------------------------------------------------------
# Container side (runs as root, no sudo)
# ---------------------------------------------------------------------------
sudo() { "$@"; }
source /repo/lib/common.sh

failed=0
report() { # report LIST OUTPUT_FILE PATTERN...
	local list="$1" out="$2"
	shift 2
	local errors
	errors=$(grep -E "$@" "$out" | sort -u)
	if [ -n "$errors" ]; then
		echo "FAIL  $list"
		echo "$errors" | sed 's/^/        /'
		failed=1
	else
		echo "FAIL  $list (no package named; last lines of output:)"
		tail -n 15 "$out" | sed 's/^/        /'
		failed=1
	fi
}

case "$DISTRO" in
opensuse)
	Z="zypper --non-interactive --gpg-auto-import-keys"
	$Z refresh >/dev/null
	for list in "$PACKAGES_DIR"/opensuse/*.txt; do
		name="opensuse/$(basename "$list")"
		pkg_add_list_repos "$list" >/dev/null
		[ -n "$(pkg_list_repos "$list")" ] && $Z refresh >/dev/null
		mapfile -t entries < <(pkg_list "$list")
		pkgs=() patterns=()
		for e in "${entries[@]}"; do
			case "$e" in pattern:*) patterns+=("${e#pattern:}") ;; *) pkgs+=("$e") ;; esac
		done
		ok_list=1
		: >/tmp/out
		if [ ${#pkgs[@]} -gt 0 ]; then
			$Z --no-refresh install --dry-run --no-recommends "${pkgs[@]}" >>/tmp/out 2>&1 || ok_list=0
		fi
		if [ ${#patterns[@]} -gt 0 ]; then
			$Z --no-refresh install --dry-run --no-recommends -t pattern "${patterns[@]}" >>/tmp/out 2>&1 || ok_list=0
		fi
		if [ $ok_list = 1 ]; then
			echo "OK    $name (${#entries[@]})"
		else
			report "$name" /tmp/out "No provider of|not found|^Problem|conflicts with|nothing provides"
		fi
	done
	;;
debian)
	export DEBIAN_FRONTEND=noninteractive
	# Same components modules/repos.sh enables
	sed -i 's/^Components: main$/Components: main contrib non-free non-free-firmware/' /etc/apt/sources.list.d/debian.sources
	apt-get update >/dev/null
	for list in "$PACKAGES_DIR"/debian/*.txt; do
		name="debian/$(basename "$list")"
		mapfile -t entries < <(pkg_list "$list")
		if apt-get install -s "${entries[@]}" >/tmp/out 2>&1; then
			echo "OK    $name (${#entries[@]})"
		else
			report "$name" /tmp/out "^E:|Depends:|Conflicts:|Breaks:"
		fi
	done
	;;
*)
	echo "No container check for $DISTRO" >&2
	exit 1
	;;
esac

exit $failed
