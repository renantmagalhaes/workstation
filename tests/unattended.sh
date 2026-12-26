#!/bin/bash
#
# Run real modules in a Debian container the way an unattended remote install runs:
# inside a terminal (like an SSH session) that nobody types into. Installers that
# prompt only when they see a TTY (the nix installer, Homebrew's "Press RETURN") would
# block there; PROMPT_TIMEOUT turns that into a failure instead of a hang.
#
#   tests/unattended.sh                  # default module set below
#   tests/unattended.sh nix brew         # just these
#   REPO=/path/to/other/checkout tests/unattended.sh nix   # test another version
#
# The user has passwordless sudo, like an unattended remote install would.
# Takes a while (brew bottles, nix); needs docker.
#

set -uo pipefail

REPO_DIR="${REPO:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
IMAGE=debian:trixie
TIMEOUT=${TIMEOUT:-3600}

modules=("$@")
[ ${#modules[@]} -gt 0 ] || modules=(repos go node nix brew zsh tmux kitty python-tools cli-configs git-config)

# What each module must leave behind (commands on PATH, or ~/links)
# shellcheck disable=SC2088  # the ~/ entries are expanded inside the container, as the test user
declare -A EXPECT=(
	[go]="go" [node]="node yarn" [nix]="nix"
	[brew]="brew nvim bat delta rg lazygit lazydocker gh codex gemini"
	[vscode]="code" [zsh]="oh-my-posh ~/.zshrc ~/.zshenv ~/.zsh" [tmux]="~/.tmux.conf"
	[kitty]="kitty ~/.config/kitty" [browsers]="vivaldi-snapshot google-chrome zen" [cli-configs]="~/.config/fastfetch" [python-tools]="pylint"
)
expect=""
for m in "${modules[@]}"; do expect+=" ${EXPECT[$m]:-}"; done
# zsh installs fzf through brew, so only when brew is part of the run
[[ " ${modules[*]} " == *" zsh "* && " ${modules[*]} " == *" brew "* ]] && expect+=" fzf"

# What modules/base.sh would normally have installed before these run
prereqs="sudo git curl wget ca-certificates gnupg xz-utils unzip build-essential procps file zsh tmux python3 pipx bsdutils"

docker run --rm -v "$REPO_DIR":/repo:ro "$IMAGE" bash -c "
	set -e
	apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq $prereqs >/dev/null
	useradd -m -s /bin/bash tester
	echo 'tester ALL=(ALL) NOPASSWD: ALL' >/etc/sudoers.d/tester
	cp -r /repo /home/tester/workstation && chown -R tester: /home/tester/workstation

	echo '==> ./install.sh ${modules[*]}  (in a terminal nobody types into)'
	start=\$(date +%s)
	# script(1) gives the run a pseudo-terminal. Its stdin is a FIFO we hold open but never
	# write to: a prompt blocks like an idle keyboard, and nothing outlives the run.
	mkfifo /tmp/keyboard && exec 3<>/tmp/keyboard
	if timeout $TIMEOUT script -qefc \"su - tester -c 'cd ~/workstation && ./install.sh ${modules[*]}'\" /tmp/run.log </tmp/keyboard >/dev/null 2>&1; then
		echo \"OK    finished in \$(( \$(date +%s) - start ))s without input\"
	else
		rc=\$?
		[ \$rc = 124 ] && echo \"FAIL  still running after ${TIMEOUT}s: something is waiting for input\" || echo \"FAIL  exit \$rc\"
		tail -n 25 /tmp/run.log | tr -d '\r' | sed 's/^/        /'
		exit 1
	fi

	echo '==> results'
	su - tester -c '
		. ~/.nix-profile/etc/profile.d/nix.sh 2>/dev/null || . /etc/profile.d/nix.sh 2>/dev/null
		eval \"\$(/home/linuxbrew/.linuxbrew/bin/brew shellenv 2>/dev/null)\"
		export PATH=\"\$HOME/.local/bin:\$PATH\"
		missing=0
		for item in $expect; do
			case \$item in
			/*) [ -L \"\$item\" ] ;;   # ~/x entries arrive tilde-expanded
			*) command -v \$item >/dev/null ;;
			esac && echo \"OK    \$item\" || { echo \"MISS  \$item\"; missing=1; }
		done
		exit \$missing
	'"
