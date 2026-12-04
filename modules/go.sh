#!/bin/bash
# Go: distro package on openSUSE, latest upstream tarball in /usr/local/go on Debian.
set -e
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

if [ "$DISTRO" = opensuse ]; then
	pkg_install_group go
	exit 0
fi

GO_INSTALL_DIR="/usr/local/go"

info "Fetching the latest Go version"
LATEST_GO_VERSION=$(wget -qO- 'https://go.dev/VERSION?m=text' | head -n 1)

info "Installing $LATEST_GO_VERSION into $GO_INSTALL_DIR"
wget "https://go.dev/dl/$LATEST_GO_VERSION.linux-amd64.tar.gz" -O /tmp/go.tar.gz
sudo rm -rf "$GO_INSTALL_DIR"
sudo tar -C /usr/local/ -xzf /tmp/go.tar.gz
rm -f /tmp/go.tar.gz

sudo ln -sf /usr/local/go/bin/go /usr/local/bin/go
sudo ln -sf /usr/local/go/bin/gofmt /usr/local/bin/gofmt
