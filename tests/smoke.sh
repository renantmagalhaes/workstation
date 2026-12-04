#!/bin/bash
#
# Smoke-test the installer plumbing in throwaway containers, as a normal user with sudo:
# install.sh dispatch, a real package install through lib/common.sh, and two config modules.
#
#   tests/smoke.sh [opensuse|debian]...
#

set -uo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

declare -A IMAGE=([opensuse]=opensuse/tumbleweed [debian]=debian:trixie)
declare -A SETUP=(
	[opensuse]="zypper --non-interactive install -y sudo git shadow"
	[debian]="apt-get update -qq && apt-get install -y -qq sudo git >/dev/null"
)

if [ "${1:-}" != "--inside" ]; then
	distros=("$@")
	[ ${#distros[@]} -gt 0 ] || distros=(opensuse debian)
	status=0
	for d in "${distros[@]}"; do
		echo "################ $d ################"
		docker run --rm -v "$REPO_DIR":/repo:ro "${IMAGE[$d]}" bash -c "
			${SETUP[$d]} >/dev/null &&
			useradd -m tester &&
			echo 'tester ALL=(ALL) NOPASSWD: ALL' >/etc/sudoers.d/tester &&
			su - tester -c 'bash /repo/tests/smoke.sh --inside'" || status=1
	done
	exit $status
fi

# ---------------------------------------------------------------------------
# Inside the container, as "tester"
# ---------------------------------------------------------------------------
fail=0
check() { # check DESCRIPTION COMMAND...
	if "${@:2}" >/tmp/smoke.log 2>&1; then
		echo "OK    $1"
	else
		echo "FAIL  $1"
		tail -n 20 /tmp/smoke.log | sed 's/^/        /'
		fail=1
	fi
}

check "install.sh --list" bash /repo/install.sh --list
check ".dotfiles links to the repo" test "$(readlink "$HOME/.dotfiles")" = /repo/dotfiles
check "unknown module fails" bash -c '! bash /repo/install.sh no-such-module'
# keyd.service is what modules/keyd.sh and startup.conf use (Debian names the binary keyd.rvaiya)
check "pkg_install_group keyd" bash -c 'source /repo/lib/common.sh && pkg_install_group keyd && test -f /usr/lib/systemd/system/keyd.service'
check "cli-configs module" bash /repo/install.sh cli-configs
check "  fastfetch config linked" test -L "$HOME/.config/fastfetch"
check "  btop config linked" test "$(readlink "$HOME/.config/btop/btop.conf")" = /repo/dotfiles/btop/btop.conf
check "git-config module" bash /repo/install.sh git-config
check "  delta pager set" test "$(git config --global core.pager)" = delta
check "  re-run keeps other settings" bash -c 'git config --global extra.keep yes && bash /repo/install.sh git-config && [ "$(git config --global extra.keep)" = yes ]'

exit $fail
