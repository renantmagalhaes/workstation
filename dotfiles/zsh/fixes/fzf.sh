#!/bin/bash
# Manual fallback for systems without packaged fzf. Oh My Zsh loads bindings.
set -e
if ! command -v fzf >/dev/null 2>&1; then
	if [ ! -d "$HOME/.fzf" ]; then
		git clone --depth 1 https://github.com/junegunn/fzf.git "$HOME/.fzf"
	fi
	"$HOME/.fzf/install" --bin
fi
