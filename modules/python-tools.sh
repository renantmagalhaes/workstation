#!/bin/bash
# Python CLI tools via pipx.
set -e
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

require_cmd pipx base

for tool in virtualenv virtualenvwrapper pylint; do
	pipx install "$tool" || true
done
pipx ensurepath || true
