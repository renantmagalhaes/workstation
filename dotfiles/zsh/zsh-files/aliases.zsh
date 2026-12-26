# Older shells may still have the aliases these functions replaced.
unalias tailf visearch 2>/dev/null || true

# Load command aliases after Oh My Zsh so plugin setup uses the original tools.
if (( $+commands[bat] )); then
    alias bat='bat --style=plain --theme=OneHalfDark'
    alias cat='bat --paging=never'
    alias less='bat'

    tailf() {
        command tail -f "$@" | command bat --paging=never --style=plain --theme=OneHalfDark -l log
    }

    gitd() {
        local changed
        changed=$(git diff --name-only -z --relative --diff-filter=d) || return 1
        [[ -n $changed ]] || return 0
        command bat --diff -- ${(0)changed}
    }
fi

# Alias with preview files on
if check_cmd fzf && check_cmd bat; then
    alias pf="fzf --preview 'bat --color=always --style=numbers --line-range=:500 {}'"
fi
# crontab editor
export VISUAL="${VISUAL:-vim}"

#Aliases
alias pdf="evince"
check_cmd apt-get && alias sudo="sudo "
check_cmd nala && alias apt="nala"

if is_wsl && check_cmd wsl.exe; then
    check_cmd sdm.exe && alias sdm="sdm.exe"
    alias wsl-update="wsl.exe --update"
    alias wsl-shutdown="wsl.exe --shutdown"
    alias wsl-delete="wsl.exe --unregister"
    alias wsl-rm-zone-file-recursive="find . -type f -name '*Zone.Identifier*' -exec rm -rf {} +"
    alias wsl-rm-zone-file="find . -maxdepth 1 -type f -name '*Zone.Identifier*' -exec rm -rf {} +"
    alias wsl-list="wsl.exe --list"
    alias folder="explorer.exe"
elif [[ $os_check == darwin ]]; then
    alias folder="open"
elif check_cmd nautilus; then
    alias folder="nautilus"
elif check_cmd xdg-open; then
    alias folder="xdg-open"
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
if [[ $os_check == "darwin" ]]; then
    alias killtmux="killall tmux"
    alias python="python3"
    alias killvivaldi="killall Vivaldi"

elif [[ $os_check == "linux" ]]; then
    alias killtmux="pidof tmux |xargs kill -9"
    alias python="python3"
    alias killedge="pidof msedge |xargs kill -9"
    alias bluetooth-restart="sudo systemctl restart bluetooth.service"
    alias drop_cache="sudo sh -c 'echo 3 > /proc/sys/vm/drop_caches && swapoff -a && swapon -a && echo Ram-cache and Swap Cleared'"
    alias vga-info="lspci -nnk |grep -A3 VGA"
    alias flatpak-home-permission="sudo flatpak override --filesystem=home:ro"
    # LINUX UTILS
    alias mouse-battery='upower --dump |grep -A 5 mouse | egrep -oh '"'"'[0-9]*%'"'"''
    alias ascii-image='jp2a --output=ascii.txt --colors'
    alias pdf-signature='xournal'
fi

alias cp='cp -v'
alias rm='rm -ir'
alias mv='mv -iv'
if [[ $os_check == darwin ]]; then
    alias ln='ln -siv'
else
    alias ln='ln -sriv'
fi
check_cmd xclip && alias xclip='xclip -selection c'
check_cmd fzf && alias files='fzf'
command -v vim >/dev/null && alias vi='vim'

### Colorize commands
if [[ $os_check == linux ]]; then
    alias grep='grep --color=auto'
    alias fgrep='grep -F'
    alias egrep='grep -E'
    alias diff='diff --color=auto'
    alias ip='ip --color=auto'
fi

### LS & TREE
alias ll='ls -la'
alias la='ls -A'
alias l='ls -F'
# This file loads after Oh My Zsh, so restore the lsd-backed alias only when
# the executable is actually available.
if (( $+commands[lsd] )); then
  # Only decorate interactive Linux listings. Leave explicit hyperlinks intact.
  function lsd {
    if [[ ! -t 1 || ! -r /proc/self/mountinfo || ! -r $HOME/.zsh/lsd-mounts.py ||
          -n ${(M)@:#--hyperlink*} ]] || (( ! $+commands[python3] )); then
      command lsd "$@"
      return
    fi

    # Skip Python for plain ls/ll in directories with no mounts underneath.
    # Leave escaped mount paths and explicit operands to the full parser.
    local dir=${PWD:A}
    if [[ -z ${@:#-*} && $dir != *[[:space:]\\]* &&
          $(</proc/self/mountinfo) != *" ${dir%/}/"* ]]; then
      command lsd "$@"
      return
    fi
    command python3 -IS "$HOME/.zsh/lsd-mounts.py" "$@"
  }
  alias ls='lsd --group-dirs=first'
  alias tree='lsd --tree'
fi

### SSH-KEYGEN ###
alias ssh-keygen-4096='ssh-keygen -t rsa -b 4096'
alias ssh-keygen-ed25519='ssh-keygen -t ed25519'

# VIM
if check_cmd nvim; then
    alias vi='nvim'
    if check_cmd fzf && check_cmd bat; then
        visearch() {
            local selected
            selected=$(fzf --preview='bat --style=plain --color=always -- {}') || return 1
            [[ -n $selected ]] && nvim -- "$selected"
        }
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
(( $+commands[pipx] && ! $+commands[pip] )) && alias pip='pipx'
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
