check_cmd() {
  command -v "$1" >/dev/null 2>&1
}

# Zsh ties PATH and FPATH to these arrays. Keep the first occurrence, including
# when the login shell, a parent terminal or a reload already added a directory.
typeset -gU path fpath
os_check=${OSTYPE%%[0-9.]*}
[[ $OSTYPE == linux* ]] && os_check=linux

is_wsl() {
  [[ $os_check == linux ]] && {
    [[ -n $WSL_INTEROP || -n $WSL_DISTRO_NAME ]] ||
      grep -qiE '(microsoft|wsl)' /proc/sys/kernel/osrelease 2>/dev/null
  }
}

# GUI terminals may start without the login profile.
[[ -d $HOME/.nix-profile/bin ]] && path=("$HOME/.nix-profile/bin" "${path[@]}")
if [[ $os_check == darwin ]]; then
  for brew_bin in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    if [[ -x $brew_bin ]]; then
      eval "$("$brew_bin" shellenv zsh)"
      break
    fi
  done
  unset brew_bin
  path+=("/Applications/Visual Studio Code.app/Contents/Resources/app/bin")
elif [[ $os_check == linux ]]; then
  path=("$HOME/.local/bin" /usr/sbin /usr/share/code/bin "$HOME/.cargo/bin"
        "$HOME/.local/share/nvim/mason/bin" "$HOME/go/bin" "${path[@]}")
  if [[ -x /home/linuxbrew/.linuxbrew/bin/brew ]]; then
    eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv zsh)"
  fi

  if is_wsl; then
    path+=(/mnt/c/Windows /mnt/c/Windows/System32)
    if check_cmd cmd.exe && check_cmd wslpath; then
      win_profile=$(cmd.exe /c echo %USERPROFILE% 2>/dev/null | tr -d '\r')
      if [[ -n $win_profile ]] && WIN_HOME=$(wslpath "$win_profile") && [[ $WIN_HOME == /* ]]; then
        path+=("$WIN_HOME/AppData/Local/Microsoft/WindowsApps"
               "$WIN_HOME/AppData/Local/Microsoft/WinGet/Links"
               "$WIN_HOME/AppData/Local/Programs/Microsoft VS Code/bin")
        if [[ -n $WSL_DISTRO_NAME && -x "$WIN_HOME/AppData/Local/Programs/Microsoft VS Code/bin/code" ]]; then
          code() {
            local arg
            local -a args
            for arg in "$@"; do
              [[ -e $arg ]] && arg=${arg:A}
              args+=("$arg")
            done
            "$WIN_HOME/AppData/Local/Programs/Microsoft VS Code/bin/code" \
              -n --remote "wsl+$WSL_DISTRO_NAME" "${args[@]}"
          }
        fi
      fi
      unset win_profile
    fi
  fi
fi

[[ -x $HOME/.fzf/bin/fzf ]] && path+=("$HOME/.fzf/bin")

# Prefer system tools, with the dedicated OpenCode install first.
path=(/usr/bin /bin "${path[@]}")
[[ -d $HOME/.opencode/bin ]] && path=("$HOME/.opencode/bin" "${path[@]}")

export WORKON_HOME="$HOME/.virtualenvs"
export VIRTUALENVWRAPPER_PYTHON="${commands[python3]:-/usr/bin/python3}"
export TMUX_TMPDIR='/tmp'
unset MAILCHECK

HISTFILE="$HOME/.zsh_history"
HISTSIZE=1000000
SAVEHIST=1000000
setopt HIST_IGNORE_ALL_DUPS HIST_FIND_NO_DUPS

# Oh My Zsh runs compinit before it sources plugin scripts. Put the actual
# completion definitions on fpath now, even on a cold start.
ZSH_CUSTOM="${ZSH_CUSTOM:-$ZSH/custom}"
ZSH_CACHE_DIR="${ZDOTDIR:-$HOME}/.zsh_cache"
mkdir -p "$ZSH_CACHE_DIR"
if [[ -d $ZSH_CUSTOM/plugins/zsh-completions/src ]]; then
  fpath+=("$ZSH_CUSTOM/plugins/zsh-completions/src")
fi

GIT_AUTO_FETCH_INTERVAL=10
plugins=(
  git kubectl colored-man-pages colorize docker docker-compose tmux virtualenv
  git-auto-fetch aws sudo copyfile copybuffer copypath systemadmin rsync
)
# fzf --zsh restores ZLE options and needs a terminal. fzf-tab wraps its
# widgets after completion initialization and before syntax highlighting.
if [[ -t 0 ]] && (( $+commands[fzf] )); then
  plugins+=(fzf)
  [[ -r $ZSH_CUSTOM/plugins/fzf-tab/fzf-tab.plugin.zsh ]] && plugins+=(fzf-tab)
fi
