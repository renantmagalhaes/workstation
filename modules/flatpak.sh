#!/bin/bash
# Flathub apps from packages/flatpak/apps.txt (CopyQ, used by the MangoWM keybinds, is one of them).
set -e
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

flatpak_install_group apps
