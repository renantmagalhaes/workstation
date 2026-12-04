#!/bin/bash
# AWS CLI v2 + EKS/Kubernetes/Terraform tooling from brew (packages/brew/devops.txt).
set -e
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

load_brew
require_cmd brew brew

info "AWS CLI v2"
if [ "$DISTRO" = macos ]; then
	curl "https://awscli.amazonaws.com/AWSCLIV2.pkg" -o /tmp/AWSCLIV2.pkg
	sudo installer -pkg /tmp/AWSCLIV2.pkg -target /
	rm -f /tmp/AWSCLIV2.pkg
else
	tmp=$(mktemp -d)
	curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "$tmp/awscliv2.zip"
	unzip -q "$tmp/awscliv2.zip" -d "$tmp"
	sudo "$tmp/aws/install" --update
	rm -rf "$tmp"
fi

brew_install_group devops
