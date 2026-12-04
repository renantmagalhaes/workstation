# Alias with preview files on
if check_cmd fzf && check_cmd bat; then
    alias pf="fzf --preview 'bat --color=always --style=numbers --line-range=:500 {}'"
fi
# crontab editor
export VISUAL=vim

#Aliases
alias pdf="evince"
check_cmd apt-get && alias sudo="sudo "
check_cmd nala && alias apt="nala"

if check_cmd wsl.exe; then
    alias wsl-update="wsl.exe --update"
    alias wsl-shutdown="wsl.exe --shutdown"
    alias wsl-delete="wsl.exe --unregister"
    alias wsl-rm-zone-file-recursive="find . -type f -name '*Zone.Identifier*' -exec rm -rf {} +"
    alias wsl-rm-zone-file="find . -maxdepth 1 -type f -name '*Zone.Identifier*' -exec rm -rf {} +"
    alias wsl-list="wsl.exe --list"
    alias folder="explorer.exe"
else
    alias folder="nautilus"
fi

# Update every package manager that is actually installed. Each block is
# independent, so an absent (or failed) optional manager does not prevent the
# remaining available managers from running.
update-all() {
    local update_status=0

    if check_cmd apt-get; then
        sudo apt-get update && sudo apt-get upgrade || update_status=1
    elif check_cmd zypper; then
        sudo zypper ref && sudo zypper dup || update_status=1
    fi

    if check_cmd brew; then
        brew update && brew upgrade || update_status=1
    fi

    if check_cmd flatpak; then
        flatpak update -y || update_status=1
    fi

    if check_cmd nix-env; then
        nix-env --upgrade || update_status=1
    fi

    return $update_status
}

# SYSTEM ALIASES
if [[ $macos_check == "darwin" ]]; then
    alias killtmux="killall tmux"
    alias python="python3"
    alias killvivaldi="killall Vivaldi"

elif [[ $linux_check == "linux" ]]; then
    alias killtmux="pidof tmux |xargs kill -9"
    alias python="python3"
    alias killedge="pidof msedge |xargs kill -9"
    alias bluetooth-restart="sudo systemctl stop bluetooth.service && sudo rm -rf /var/lib/bluetooth/* && sudo systemctl start bluetooth.service"
    alias vga-info="lspci -nnk |grep -A3 VGA"
    alias flatpak-home-permission="sudo flatpak override --filesystem=home:ro"
    # LINUX UTILS
    alias mouse-battery='upower --dump |grep -A 5 mouse | egrep -oh '"'"'[0-9]*%'"'"''
    alias ascii-image='jp2a --output=ascii.txt --colors $1'
    alias pdf-signature='xournal'

else
    echo "error on SO check"
fi

alias cp='cp -v'
alias rm='rm -ir'
alias mv='mv -iv'
alias ln='ln -sriv'
check_cmd xclip && alias xclip='xclip -selection c'
check_cmd fzf && alias files='fzf'
command -v vim >/dev/null && alias vi='vim'

### Colorize commands
alias grep='grep --color=auto'
alias fgrep='fgrep --color=auto'
alias egrep='egrep --color=auto'
alias diff='diff --color=auto'
alias ip='ip --color=auto'

### LS & TREE
alias ll='ls -la'
alias la='ls -A'
alias l='ls -F'
# This file loads after Oh My Zsh, so restore the lsd-backed alias only when
# the executable is actually available.
if (( $+commands[lsd] )); then
  alias ls='lsd'
fi

### Navigation
# Re-register _cd completer after compinit (oh-my-zsh resets it if placed earlier).
# This restores directory tab-completion for the custom cd() function wrapper.
compdef _cd cd

### SSH-KEYGEN ###
alias ssh-keygen-4096='ssh-keygen -t rsa -b 4096'
alias ssh-keygen-ed25519='ssh-keygen -t ed25519'

# VIM
if check_cmd nvim; then
    alias vi='nvim'
    if check_cmd fzf && check_cmd bat; then
        alias visearch='nvim $(fzf --preview="bat --style=plain --color=always {}")'
    fi
fi

### UTILS ###
if check_cmd btop; then
    alias top='btop'
else
    unalias top 2>/dev/null
fi
check_cmd ncdu && alias disk-manager='ncdu'
check_cmd nmon && alias system-monitor='nmon'
alias git-sync='git add -A && git commit -m sync && git push'
alias webserver-python='python -m http.server 8888'
alias vim-clean-swap='rm -rf ~/.local/state/nvim/swap/*'
alias nvim-clean-swap='rm -rf ~/.local/state/nvim/swap/*'
alias python-activate-venv='python -m venv venv && source ./venv/bin/activate'
alias systemctl-list-services='sudo systemctl list-unit-files'
alias systemctl-running-services='sudo systemctl |grep running'

### NIX ###
alias ns='nix-shell -p'
alias nsh='nix-shell'
alias ncg='sudo nix-collect-garbage -d && nix-collect-garbage -d'
alias nopt='nix-store --optimise'
alias nix-install='nix-env -i'
alias nix-remove='nix-env --uninstall'
alias nix-search='echo "Go to https://search.nixos.org/packages"'

### System ###
check_cmd pipx && alias pip='pipx'
check_cmd python && alias pip3='python -m pip'
alias vinotes='vi ~/notes.md'
check_cmd lazygit && alias lg='lazygit'
alias killvi='pidof nvim |xargs kill -9'

#Hex color get
if check_cmd xcolor && check_cmd xclip; then
    for name in hex-color color-hex; do
        alias $name='xcolor |xclip && xclip -o'
    done
fi

### Zypper UTILS
alias zypper-reinstall='sudo zypper install --force'

### chmod alias
alias 755d="find . -type d -exec chmod 755 {} \;"
alias 644f="find . -type f -exec chmod 644 {} \;"

### Security Tools ###
alias openssl-check='docker run -it --rm drwetter/testssl.sh'
alias sherlock='docker run -i theyahya/sherlock'
alias legion='docker run -it carlospolop/legion:latest sh -c "/legion/legion.py"'
alias waymore='python3 ~/GIT-REPOS/CORE/waymore/waymore.py'

### ControlD ###
alias ControlD-disable-ttl='python3 ~/.dotfiles/os/controlD/disable_ttl.py'
alias ControlD-allow-website='python3 ~/.dotfiles/os/controlD/allowWebsite.py'
