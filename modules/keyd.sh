#!/bin/bash
# keyd: tapping Super sends Alt+Space (the QuickShell launcher).
# The service is started by MangoWM (startup.conf), not at boot, so it only remaps inside the session.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

pkg_install_group keyd

info "Writing /etc/keyd/keyd.conf"
sudo mkdir -p /etc/keyd
sudo tee /etc/keyd/keyd.conf >/dev/null <<'EOF'
[ids]
*

[global]
overload_tap_timeout = 200

[main]
leftmeta = overload(meta, macro(A-space))
rightmeta = overload(meta, macro(A-space))
EOF

info "Allowing $USER to start/stop keyd without a password"
sudo tee /etc/sudoers.d/99-mangowm-keyd >/dev/null <<EOF
# Generated for MangoWM environment control
$USER ALL=(ALL) NOPASSWD: /usr/bin/systemctl start keyd.service, /usr/bin/systemctl stop keyd.service, /usr/bin/systemctl restart keyd.service
EOF
sudo chmod 0440 /etc/sudoers.d/99-mangowm-keyd

sudo systemctl disable keyd.service

ok "keyd ready; dotfiles/mangowm/startup.conf starts it with: exec_once=sudo systemctl start keyd.service"
