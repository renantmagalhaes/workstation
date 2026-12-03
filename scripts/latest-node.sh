#!/bin/bash

# Install Node.js (Latest Current Version on Debian) or via zypper on openSUSE
if command -v apt-get >/dev/null 2>&1; then
	curl -fsSL https://deb.nodesource.com/setup_current.x | sudo -E bash -
	sudo apt-get install -y nodejs
elif command -v zypper >/dev/null 2>&1; then
	sudo zypper --non-interactive install -y nodejs npm
else
	echo "Unsupported package manager for Node.js installation." >&2
	exit 1
fi

# Install yarn
sudo npm install --global yarn

echo "Node.js version: $(node --version)"
echo "npm version: $(npm --version)"
