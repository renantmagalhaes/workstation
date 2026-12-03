#!/bin/bash
set -e

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

mkdir -p "$HOME/.config"
rm -rf "$HOME/.config/fd"
ln -sfn "$REPO_DIR/dotfiles/fd" "$HOME/.config/fd"
