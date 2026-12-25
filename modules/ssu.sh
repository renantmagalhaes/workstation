#!/bin/bash
# SSU screenshot utility: downloads the AppImage to ~/.local/bin/ssu.
set -e
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

[ "$DISTRO" != macos ] || die "ssu is Linux only"
[ "$(uname -m)" = x86_64 ] || die "ssu AppImage is x86_64 only"

SSU_URL="https://github.com/renantmagalhaes/ssu/releases/latest/download/SSU-x86_64.AppImage"
SSU_DEST="$HOME/.local/bin/ssu"
TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT

info "Downloading SSU AppImage"
retry 3 curl -fsSL "$SSU_URL" -o "$TMP"
install -Dm755 "$TMP" "$SSU_DEST"
ok "ssu installed at $SSU_DEST"
