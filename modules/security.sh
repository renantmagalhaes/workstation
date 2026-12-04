#!/bin/bash
# Pentest / recon tooling: distro packages, Go-based tools into /usr/local/bin, a few Python tools, Burp.
set -e
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

load_brew
require_cmd brew brew

pkg_install_group security
case "$DISTRO" in
debian) run_module go ;;
opensuse) brew install aircrack-ng ;;
esac
require_cmd go go

brew install rustscan

# go_tool BIN PATH: go install into ~/go/bin, move BIN to /usr/local/bin.
# A failing tool only warns so the rest still get installed.
go_tool() {
	if retry 3 go install -v "$2" && sudo mv "$HOME/go/bin/$1" /usr/local/bin/; then
		ok "$1"
	else
		warn "Failed to install $1 ($2)"
	fi
}

go_tool amass github.com/OWASP/Amass/v3/...@master
go_tool cvemap github.com/projectdiscovery/cvemap/cmd/cvemap@latest
go_tool hakrawler github.com/hakluke/hakrawler@latest
go_tool waybackurls github.com/tomnomnom/waybackurls@latest
go_tool gau github.com/lc/gau/v2/cmd/gau@latest
go_tool anew github.com/tomnomnom/anew@latest
go_tool assetfinder github.com/tomnomnom/assetfinder@latest
go_tool gowitness github.com/sensepost/gowitness@latest
go_tool httprobe github.com/tomnomnom/httprobe@latest
go_tool httpx github.com/projectdiscovery/httpx/cmd/httpx@latest
go_tool dnsx github.com/projectdiscovery/dnsx/cmd/dnsx@latest
go_tool subfinder github.com/projectdiscovery/subfinder/v2/cmd/subfinder@latest
go_tool uncover github.com/projectdiscovery/uncover/cmd/uncover@latest

ensure_core_dir

# waymore
clone_or_pull https://github.com/xnl-h4ck3r/waymore.git "$CORE_DIR/waymore"
(cd "$CORE_DIR/waymore" && sudo python3 setup.py install)
sudo chmod +x "$CORE_DIR/waymore/waymore.py"
sudo ln -sf "$CORE_DIR/waymore/waymore.py" /usr/local/bin/waymore

# DNS Recon
clone_or_pull https://github.com/darkoperator/dnsrecon.git "$CORE_DIR/dnsrecon"
sudo pip3 install -r "$CORE_DIR/dnsrecon/requirements.txt" --no-warn-script-location
sudo ln -sf "$CORE_DIR/dnsrecon/dnsrecon.py" /usr/local/bin/dnsrecon

# pspy
pspy_url=$(curl --silent "https://api.github.com/repos/DominicBreuker/pspy/releases/latest" |
	grep browser_download_url | grep -m 1 pspy64 | awk '{print $2}' | tr -d '"')
retry 3 sudo wget "$pspy_url" -O /usr/local/bin/pspy64
sudo chmod +x /usr/local/bin/pspy64

# Findomain
retry 3 sudo wget https://github.com/findomain/findomain/releases/latest/download/findomain-linux -O /usr/local/bin/findomain
sudo chmod +x /usr/local/bin/findomain

# Burp Suite Community
curl -L 'https://portswigger.net/burp/releases/startdownload?product=community&version=2023.9.3&type=Linux' --output /tmp/burp.sh
chmod +x /tmp/burp.sh
sh /tmp/burp.sh
