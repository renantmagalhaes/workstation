#!/bin/bash
# Global git config: identity, delta as pager, diff/merge preferences.
# Uses `git config --global` so re-running keeps any other settings in ~/.gitconfig.
set -e
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

g() { git config --global "$@"; }

g user.email "renan@rtm.cc"
g user.name "RTM"
g pull.rebase false

g core.pager delta
g interactive.diffFilter "delta --color-only --features=interactive"
g delta.navigate true
g delta.light false
g delta.side-by-side true
g delta.line-numbers true
g merge.conflictstyle diff3
g diff.colorMoved default

git --no-pager config --global --list
