# Follow the ~/.zsh symlink back to the checkout.
function zsh-themes() {
  "${${(%):-%x}:A:h:h}/theme-preview" "$@"
}

# Colormap
function colormap() {
  local i
  for i in {0..255}; do print -Pn "%K{$i}  %k%F{$i}${(l:3::0:)i}%f " ${${(M)$((i%6)):#3}:+$'\n'}; done
}


### pw generator
function pw () {
    setopt localoptions pipefail
    pwgen -sync "${1:-48}" -1 | clipcopy
}

### get weather
function weather () {
    curl "https://wttr.in/${1}"
}

function ip-geolocation() {
    curl -fsS "http://ip-api.com/json/$1" | jq .
}

source "${${(%):-%x}:A:h}/security.zsh"

### find alias
function find-folder () {
  find "${1:-.}" -type d -iname "${2:-*}" -print
}

function find-folder-root () {
  sudo find "${1:-.}" -type d -iname "${2:-*}" -print
}

function find-file () {
  [[ -n $2 ]] || { print -u2 "Usage: find-file directory pattern"; return 2; }
  find "${1:-.}" -type f -iname "$2" -exec bat --paging=never -- {} +
}

function find-file-root () {
  [[ -n $2 ]] || { print -u2 "Usage: find-file-root directory pattern"; return 2; }
  sudo find "${1:-.}" -type f -iname "$2" -exec bat --paging=never -- {} +
}


## docker remove all

function docker-remove-all () {
    local ids
    ids=$(sudo docker ps -q) || return 1
    [[ -z $ids ]] || sudo docker stop "${(@f)ids}" || return 1
    ids=$(sudo docker ps -aq) || return 1
    [[ -z $ids ]] || sudo docker rm "${(@f)ids}" || return 1
    ids=$(sudo docker images -q) || return 1
    [[ -z $ids ]] || sudo docker rmi "${(@uf)ids}" || return 1
    ids=$(sudo docker volume ls -q) || return 1
    [[ -z $ids ]] || sudo docker volume rm "${(@f)ids}" || return 1
    # Docker's built-in bridge, host and none networks cannot be removed.
    ids=$(sudo docker network ls -q --filter type=custom) || return 1
    [[ -z $ids ]] || sudo docker network rm "${(@f)ids}"
}

## docker update compose

function docker-compose-update-images () {
    { echo "~~ $(date) ~~"; docker images; } >> ~/dockerImages.log
    docker compose pull || return 1
    docker compose up -d --force-recreate || return 1
    docker image prune
}

## Copy directory to clipboard
function copydir {
  print -rn -- "$PWD" | clipcopy
}

## Check the number of redirects a URL have
function url-redirect() {
    local URL=$1
    local REDIRECTS=0

    local OUTPUT HTTP_CODE NEW_URL
    while (( REDIRECTS < 20 )); do
        OUTPUT=$(curl -sS -o /dev/null -w "%{http_code} %{redirect_url}" -- "$URL") || return 1
        HTTP_CODE=${OUTPUT%% *}
        NEW_URL=${OUTPUT#* }

        if [[ "$HTTP_CODE" == "301" ]] || [[ "$HTTP_CODE" == "302" ]] || [[ "$HTTP_CODE" == "303" ]] || [[ "$HTTP_CODE" == "307" ]] || [[ "$HTTP_CODE" == "308" ]]; then
            echo "$URL -> $NEW_URL"
            URL=$NEW_URL
            REDIRECTS=$((REDIRECTS + 1))
        else
            echo "Final URL: $URL"
            echo "Total redirects: $REDIRECTS"
            return 0
        fi
    done
    print -u2 -- "Too many redirects"
    return 1
}

## Launch Strem.IO companion app for web
function stremio-web-companion-app(){
    # Check if docker is installed
    if ! command -v docker >/dev/null 2>&1; then
        echo "docker not found."
        return 1
    fi

    # Remove existing container if it's running/stuck
    if docker ps -a --format '{{.Names}}' | grep -Eq "^stremio-web$"; then
        echo "Stopping and removing existing stremio-web container..."
        docker stop stremio-web >/dev/null 2>&1
        docker rm stremio-web >/dev/null 2>&1
    fi

    echo "Launching Stremio Server with CORS disabled..."
    # Run the official image with NO_CORS enabled
    docker run -d \
      --name stremio-web \
      -p 11470:11470 \
      -p 12470:12470 \
      -e NO_CORS=1 \
      --restart unless-stopped \
      stremio/server:latest
}


# Function to generate a random MAC address
random_mac() {
  local separator="${1:-:}"  # Default separator is ':'
  
  if [[ "$separator" != ":" && "$separator" != "-" ]]; then
    echo "Invalid separator. Use ':' or '-'."
    return 1
  fi

  # Generate a MAC address
  printf "%02X${separator}%02X${separator}%02X${separator}%02X${separator}%02X${separator}%02X\n" \
    $((RANDOM % 256)) $((RANDOM % 256)) $((RANDOM % 256)) \
    $((RANDOM % 256)) $((RANDOM % 256)) $((RANDOM % 256))
}

# Generates a random SMBIOS UUID
function random_smbios() {
  # Use openssl to get 16 random bytes as a hex string (32 hex characters total)
  local random_hex
  random_hex=$(openssl rand -hex 16) || return 1
  
  # Split into 5 parts: 8-4-4-4-12
  local part1=${random_hex:0:8}
  local part2=${random_hex:8:4}
  local part3=${random_hex:12:4}
  local part4=${random_hex:16:4}
  local part5=${random_hex:20:12}
  
  # Set the version and variant bits for UUIDv4.
  part3="4${part3[2,-1]}"
  part4="$(printf '%x' $(( (16#$part4[1] & 3) | 8 )))${part4[2,-1]}"
  echo "${part1}-${part2}-${part3}-${part4}-${part5}"
}

# VI erase config
function vim-delete-config() {
  echo "This will delete the following directories:"
  echo "  - ~/.local/share/nvim"
  echo "  - ~/.local/state/nvim"
  echo "  - ~/.cache/nvim"
  echo
  echo "Type 'DELETE' to confirm:"
  local user_input
  read -r user_input || return 1

  if [[ $user_input == "DELETE" ]]; then
    rm -rf ~/.local/share/nvim \
           ~/.local/state/nvim \
           ~/.cache/nvim || return 1
    echo "Neovim directories removed."
  else
    echo "Operation canceled."
  fi
}

# Wipes all Git history, keeping only the current working-tree files as one commit.
# Usage: git-nuke-history ["commit message"]
git-nuke-history() (
  local root reply del_reply
  # A caller's Git environment must not redirect initialization or staging.
  if [[ -n $GIT_DIR || -n $GIT_WORK_TREE || -n $GIT_INDEX_FILE ]]; then
    print -u2 -- "Cannot reset history with a Git directory, worktree or index override."
    return 1
  fi
  root=$(git rev-parse --show-toplevel 2>/dev/null) || {
    echo "✖ Not inside a Git repo."
    return 1
  }

  if [[ ! -d "$root/.git" || -d "$root/.git/worktrees" || -d "$root/.git/modules" ]]; then
    print -u2 -- "Cannot reset history in a linked worktree or repository with worktrees or submodules."
    return 1
  fi

  local origin_url branch
  origin_url=$(git -C "$root" config --get remote.origin.url) || origin_url=
  branch=$(git -C "$root" branch --show-current)
  [[ -z "$branch" ]] && branch="main"

  echo "⚠️  THIS WILL PERMANENTLY DESTROY ALL GIT HISTORY in:"
  echo "    $root"
  echo
  echo "What will happen:"
  echo "  - All commits, branches, tags, and reflog will be deleted."
  echo "  - The current files on disk will be kept and committed as ONE new commit."
  echo "  - The repo will end up with exactly one branch: '$branch'."
  if [[ -n "$origin_url" ]]; then
    echo "  - '$branch' will be FORCE-PUSHED to origin, overwriting remote history:"
    echo "    $origin_url"
    echo "  - You'll be shown any other remote branches and asked separately before deleting them."
  else
    echo "  - No 'origin' remote configured; this will stay local-only."
  fi
  echo
  echo "Type RESET (all caps) to proceed:"
  read -r reply || return 1
  if [[ "$reply" != "RESET" ]]; then
    echo "Aborted: did not type RESET."
    return 1
  fi

  builtin cd "$root" || return 1

  local msg="${1:-Initial commit}"
  local backup
  backup=$(mktemp -d "${TMPDIR:-/tmp}/git-nuke-backup.XXXXXXXX") || return 1
  if [[ ${backup:A} == "${root:A}"/* ]]; then
    rmdir "$backup"
    print -u2 -- "Choose a TMPDIR outside the repository before resetting history."
    return 1
  fi

  echo "→ Backing up .git to $backup (safety net for this run only)…"
  mv .git "$backup/.git" || { echo "✖ Failed to back up .git. Aborting."; return 1; }

  _git_nuke_restore() {
    print -ru2 -- "$1 Restoring .git from $backup"
    if [[ -e .git ]]; then
      mv .git "$backup/failed-init" || return 1
    fi
    mv "$backup/.git" .git || return 1
  }

  echo "→ Re-initializing repo on branch '$branch'…"
  if ! git init -q --initial-branch="$branch"; then
    _git_nuke_restore "git init failed."
    return 1
  fi

  if [[ -n "$origin_url" ]] && ! git remote add origin "$origin_url"; then
    _git_nuke_restore "Failed to configure origin."
    return 1
  fi

  git add -A || { _git_nuke_restore "Could not stage files."; return 1; }
  if ! git commit -q -m "$msg"; then
    _git_nuke_restore "Nothing to commit (or commit failed)."
    return 1
  fi

  if [[ -n "$origin_url" ]]; then
    echo "→ Force-pushing '$branch' to origin…"
    if ! git push -u -f origin "$branch"; then
      _git_nuke_restore "Push failed. Check credentials/remote URL."
      return 1
    fi

    # A fresh repository only has a tracking ref for the branch just pushed.
    local refs other_branches
    refs=$(git ls-remote --heads origin) || {
      print -ru2 -- "Could not list remote branches. Local backup retained at $backup"
      return 1
    }
    other_branches=$(print -r -- "$refs" | cut -f2 | sed 's#^refs/heads/##' | grep -Fxv -- "$branch") || other_branches=
    if [[ -n "$other_branches" ]]; then
      echo "→ Other remote branches still exist:"
      print -r -- "$other_branches" | sed 's/^/    /'
      echo "Type DELETE-REMOTE-BRANCHES to delete them all, or press enter to keep them:"
      read -r del_reply || del_reply=
      if [[ "$del_reply" == "DELETE-REMOTE-BRANCHES" ]]; then
        git push origin --delete -- "${(@f)other_branches}" || return 1
      else
        echo "→ Kept other remote branches."
      fi
    fi
  fi

  echo "→ Cleaning up backup and running garbage collection…"
  git reflog expire --expire-unreachable=now --all || return 1
  git gc -q --prune=now --aggressive || return 1
  rm -rf "$backup" || return 1

  echo "🎉 Done! Repo now has a single commit on '$branch'."
)

# ==============================================================================
#
# git-optimize-repo
#
# A comprehensive, interactive Zsh function to clean, optimize, and diagnose
# the local Git repository.
#
# USAGE:
#   1. Add this function to your Zsh configuration (e.g., ~/.zsh/functions.zsh).
#   2. Source the file in your .zshrc: `source ~/.zsh/functions.zsh`
#   3. Restart your shell or run `source ~/.zshrc`.
#   4. Navigate to a Git repository and run the command: `git-optimize-repo`
#
# ==============================================================================
git-optimize-repo() (
  # --- Safety Check: Ensure we are in a Git repository ---
  if [[ $(git rev-parse --is-inside-work-tree 2>/dev/null) != true ]]; then
    echo "\e[31mError: Not inside a Git repository.\e[0m"
    return 1
  fi

  # --- Helper function for user confirmation ---
  _ask_for_confirmation() {
    local REPLY
    read -q "REPLY?$1 (y/n): " || { echo; return 1; }
    echo
  }

  # --- Start of Optimization Steps ---
  echo "\e[1;36mStarting Git Repository Optimization...\e[0m"
  echo "You will be prompted to confirm each step."
  echo "---------------------------------------------------"


  # --- Step 1: Clean Untracked Files ---
  echo "\n\e[1;34mStep 1: Clean untracked files with 'git clean'\e[0m"
  echo "\e[39mThis step removes files and directories that are not tracked by Git.\e[0m"
  echo "\e[33mWarning: This is useful for removing build artifacts or logs, but it is a destructive operation. A backup is always a good idea.\e[0m\n"

  # Perform a dry run first to show what would be deleted.
  local untracked_files
  untracked_files=$(git clean -ndx) || return 1

  if [[ -z "$untracked_files" ]]; then
    echo "\e[32m✔ No untracked files to clean.\e[0m"
  else
    echo "The following files and directories would be DELETED:"
    echo "\e[33m$untracked_files\e[0m"
    if _ask_for_confirmation "Do you want to permanently delete these files?"; then
      echo "Cleaning repository..."
      git clean -fdx || return 1
      echo "\e[32m✔ Untracked files have been deleted.\e[0m"
    else
      echo "\e[37mSkipped cleaning untracked files.\e[0m"
    fi
  fi
  echo "---------------------------------------------------"


  # --- Step 2: Garbage Collection ---
  echo "\n\e[1;34mStep 2: Run Garbage Collection with 'git gc'\e[0m"
  echo "\e[39mThis command optimizes the repository's internal structure. It cleans up unnecessary files, compresses file revisions, and improves performance.\e[0m\n"

  if _ask_for_confirmation "Do you want to run garbage collection?"; then
    echo "Running aggressive garbage collection..."
    git gc --prune=now --aggressive || return 1
    echo "\e[32m✔ Repository garbage collection complete.\e[0m"
  else
    echo "\e[37mSkipped garbage collection.\e[0m"
  fi
  echo "---------------------------------------------------"


  # --- Step 3: Repack Objects ---
  echo "\n\e[1;34mStep 3: Repack loose objects with 'git repack'\e[0m"
  echo "\e[39mThis command combines many small Git objects into fewer, larger 'packfiles'. This can significantly speed up operations in repositories with a long history.\e[0m\n"

  if _ask_for_confirmation "Do you want to repack repository objects?"; then
    echo "Repacking objects..."
    # -a: pack all reachable objects
    # -d: delete redundant loose objects after packing
    git repack -ad || return 1
    echo "\e[32m✔ Repository objects have been repacked.\e[0m"
  else
    echo "\e[37mSkipped repacking.\e[0m"
  fi
  echo "---------------------------------------------------"


  # --- Step 4: Check for Large Files (Informational) ---
  echo "\n\e[1;34mStep 4: Identify large files in history (Informational)\e[0m"
  echo "\e[39mThis will scan the entire repository history to find the 10 largest files ever committed. This does NOT delete anything.\e[0m"
  echo "\e[33mNote: If your repo is slow due to large binary files, you may need advanced tools like 'git filter-repo' to remove them from history.\e[0m\n"

  if _ask_for_confirmation "Do you want to check for large files?"; then
    echo "Searching for the 10 largest objects in history..."
    # This command chain finds all objects, gets their sizes, sorts them, and shows the top 10.
    git rev-list --objects --all | \
    git cat-file --batch-check='%(objecttype) %(objectname) %(objectsize) %(rest)' | \
    sed -n 's/^blob //p' | \
    sort --numeric-sort --key=2 | \
    tail -n 10 | \
    awk '{
      size=$2/1024;
      if (size > 1024) {
        printf "%.2f MB\t%s\n", size/1024, $3
      } else {
        printf "%.2f KB\t%s\n", size, $3
      }
    }'
    echo "\e[32m✔ Large file check complete.\e[0m"
  else
    echo "\e[37mSkipped large file check.\e[0m"
  fi
  echo "---------------------------------------------------"


  # --- Step 5: Display Repository Statistics (Informational) ---
  echo "\n\e[1;34mStep 5: Display repository statistics with 'git count-objects'\e[0m"
  echo "\e[39mThis provides a 'health report' of the repository, showing the number of objects and the disk space they consume.\e[0m\n"

  if _ask_for_confirmation "Do you want to display the repository health report?"; then
    git count-objects -vH
    echo "\e[32m✔ Health report complete.\e[0m"
  else
    echo "\e[37mSkipped health report.\e[0m"
  fi
  echo "---------------------------------------------------"

  echo "\n\e[1;32mOptimization and analysis process finished!\e[0m"
)

# Open the current repo's remote URL (e.g. GitHub/GitLab page) in the default browser.
# Usage: git-open-remote [remote-name]  (defaults to "origin")
git-open-remote() {
  if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    echo "✖ Not inside a Git repo."
    return 1
  fi

  local remote="${1:-origin}"
  local url
  url=$(git config --get "remote.${remote}.url")

  if [[ -z "$url" ]]; then
    echo "✖ No URL found for remote '$remote'."
    return 1
  fi

  # Normalize SSH/git-protocol URLs to HTTPS so the browser can open them.
  if [[ "$url" == git@*:* ]]; then
    url="${url#git@}"
    url="${url/://}"
    url="https://${url}"
  elif [[ "$url" == ssh://git@* ]]; then
    url="https://${url#ssh://git@}"
  elif [[ "$url" == git://* ]]; then
    url="https://${url#git://}"
  fi

  url="${url%.git}"

  # If we're inside a subfolder of the repo, deep-link to that folder on the given branch.
  local rel branch
  rel=$(git rev-parse --show-prefix)
  rel="${rel%/}"

  if [[ -n "$rel" ]]; then
    branch=$(git branch --show-current)
    [[ -z "$branch" ]] && branch=$(git symbolic-ref --short HEAD 2>/dev/null)
    [[ -z "$branch" ]] && branch="main"

    if [[ "$url" == *bitbucket.org* ]]; then
      url="${url}/src/${branch}/${rel}"
    else
      url="${url}/tree/${branch}/${rel}"
    fi
  fi

  url="${url// /%20}"

  echo "→ Opening $url"

  if check_cmd xdg-open; then
    xdg-open "$url" >/dev/null 2>&1 &
  elif check_cmd open; then
    open "$url"
  elif check_cmd wslview; then
    wslview "$url"
  else
    echo "✖ No suitable command found to open a browser (tried xdg-open, open, wslview)."
    return 1
  fi
}

# The picker combines our frequency scores, zoxide and its immediate subfolders.
typeset -g _CD_SCORE_FILE="$HOME/.local/share/zsh/cd_scores.db"

# A failed stat can also mean permission denied or an I/O error. Hide those
# entries, but only forget missing paths and paths replaced with files.
_cd_is_stale() {
    zmodload zsh/system || return 1
    local -i ERRNO=0
    [[ -d $1 ]] && return 1
    [[ $ERRNO == 0 || $errnos[ERRNO] == (ENOENT|ENOTDIR) ]]
}

# Keep the existing /absolute/path:score format. Only the final colon separates
# the score. Serialize updates across terminals, including cleanup during fzf.
_cd_scores() {
    emulate -L zsh
    local action=$1 target=${2-} db=${_CD_SCORE_FILE:-$HOME/.local/share/zsh/cd_scores.db}
    local lock tmp contents line dir score index
    local -a records
    local -A scores
    local -i dirty=0

    [[ -d ${db:h} ]] || mkdir -p -- "${db:h}" || return 1
    zmodload zsh/system || return 1
    : >> "$db.lock" || return 1
    zsystem flock -t 1 -i 0.01 -f lock "$db.lock" || return 1
    {
        if [[ -f $db ]]; then
            contents=$(<"$db") || return 1
            records=(${(f)contents})
        fi

        if [[ $action == add ]]; then
            [[ $target == /* && $target != *$'\n'* ]] || return 0
            # Find this exact path without stat'ing or re-parsing every entry.
            # (b) quotes glob characters, (i) returns length + 1 if absent.
            index=${records[(i)${(b)target}:<->]}
            score=${records[index]##*:}
            records[index]="$target:$(( ${score:-0} + 1 ))"
            dirty=1
        else
            for line in "${records[@]}"; do
                if [[ $line != /*:<-> ]]; then
                    dirty=1
                    continue
                fi
                dir=${line%:*}
                score=${line##*:}
                if { [[ $action == list && ! -d $dir ]] && _cd_is_stale "$dir"; } ||
                   [[ $action == forget && $dir == "$target" ]]; then
                    dirty=1
                    continue
                fi
                [[ -n ${scores[$dir]} ]] && dirty=1
                scores[$dir]=$(( ${scores[$dir]:-0} + score ))
            done
            if (( dirty )); then
                records=()
                for dir in "${(@k)scores}"; do
                    records+=("$dir:${scores[$dir]}")
                done
            fi
        fi
        if (( dirty )); then
            tmp=$(mktemp "$db.XXXXXXXX") || return 1
            print -rC1 -- "${records[@]}" >| "$tmp" || return 1
            command mv -f -- "$tmp" "$db" || return 1
        fi
    } always {
        zsystem flock -u "$lock"
        [[ -z $tmp || ! -e $tmp ]] || command rm -f -- "$tmp"
    }

    if [[ $action == list ]]; then
        for dir in "${(@k)scores}"; do
            [[ -d $dir ]] && print -r -- "${scores[$dir]}"$'\t'"$dir"
        done | sort -rn | cut -f2-
    fi
}

_cd_get_scored_dirs() {
    local dir
    local -a roots stale
    # Include unavailable entries so they can be removed from zoxide itself.
    for dir in "${(@f)$(zoxide query -la 2>/dev/null)}"; do
        [[ $dir == /* ]] || continue
        if [[ -d $dir ]]; then
            roots+=("$dir")
        elif _cd_is_stale "$dir"; then
            stale+=("$dir")
        fi
    done
    (( $#stale )) && zoxide remove -- "${stale[@]}" 2>/dev/null
    {
        _cd_scores list
        if (( $#roots )); then
            print -rl -- "${roots[@]}"
            # Use one fd process for all roots. Strip fd's trailing slash so
            # the same directory from multiple sources appears only once.
            fd --max-depth 1 --type d . "${roots[@]}" 2>/dev/null | sed 's:/$::'
        fi
    } | awk 'NF && !seen[$0]++'
}

function cd {
    # A chpwd hook may itself call cd. Zsh's local scope covers that call too.
    (( ${_CD_ACTIVE:-0} )) && return 0
    local _CD_ACTIVE=1
    if (( ! $+commands[fzf] || ! $+commands[zoxide] || ! $+commands[fd] )); then
        builtin cd "$@"
        return
    fi

    local target dir
    local -a choices
    if (( $# == 1 )) && [[ $1 == . ]]; then
        dir=$PWD
        while [[ $dir != / ]]; do
            dir=${dir:h}
            choices+=("$dir")
        done
        (( $#choices )) || return 0
        target=$(print -rl -- "${choices[@]}" | fzf --height 25% --reverse --header "Jump up to which parent directory?") || return 1
    elif (( $# == 1 )) && [[ $1 == - ]]; then
        for dir in "${dirstack[@]}"; do
            [[ -d $dir ]] && choices+=("$dir")
            (( $#choices == 5 )) && break
        done
        (( $#choices )) || return 1
        target=$(print -rl -- "${choices[@]}" | fzf --height 25% --reverse --header "Recent Directories (Chronological)") || return 1
    elif (( $# > 1 )) || [[ -d ${1-} || ${1-} == -* || ${1-} == +<-> ]]; then
        # Preserve options, directory stack indexes and 'cd old new'.
        builtin cd "$@" || return $?
        _cd_scores add "$PWD" || true
        return 0
    else
        # Let fzf rank typed matches, using frequency to break ties.
        target=$(
            _cd_get_scored_dirs | fzf --height 50% --reverse --tiebreak=index \
                --query="${1-}" \
                --header "SMART LIST (Ctrl+F for deep search) | Scored by frequency" \
                --preview 'lsd -a --tree --depth=1 -- {} 2>/dev/null || exa -a --tree --level=2 -- {} 2>/dev/null || ls -la -- {} 2>/dev/null' \
                --bind 'ctrl-f:reload(cd "$HOME" && fd --type d --hidden --absolute-path --exclude /Data 2>/dev/null)+change-header(HOME SEARCH)'
        ) || return 1
    fi

    [[ -n $target ]] || return 1
    # The directory may have disappeared while the picker was open.
    if [[ ! -d $target ]]; then
        target=${target%/}
        if _cd_is_stale "$target"; then
            _cd_scores forget "$target"
            zoxide remove -- "$target" 2>/dev/null
        fi
        print -ru2 -- "cd: directory no longer available: $target"
        return 1
    fi
    builtin cd -- "$target" || return $?
    _cd_scores add "$PWD" || true
}

# Let zoxide resolve its own database location (including _ZO_DATA_DIR).
zoxide_cd_clean() {
    local entries reply
    entries=$(zoxide query -la) || return 1
    [[ -n $entries ]] || { print "Zoxide database already empty."; return 0; }
    read -r "reply?Permanently remove all zoxide entries? [y/N] " || return 1
    [[ $reply == [Yy] ]] || return 0
    zoxide remove -- "${(@f)entries}" || return 1
    print "Zoxide database cleared."
}

# WireGuard connect/disconnect helper
vpn() {
  case "$1" in
    s) sudo wg show; return ;;
    c|d) ;;
    *) print -u2 "Usage: vpn c|d|s [config_name_without_.conf]"; return 2 ;;
  esac
  local confpath confname

  # Optional second arg lets you choose a config by name, e.g. `vpn c mainframe28`
  if [[ -n "$2" ]]; then
    confname="${2%.conf}"
  else
    # Find the first .conf as root to avoid zsh glob errors
    confpath=$(sudo sh -c 'ls -1 /etc/wireguard/*.conf 2>/dev/null | head -n1')
    if [[ -z "$confpath" ]]; then
      echo "No WireGuard config found in /etc/wireguard"
      return 1
    fi
    confname="${confpath##*/}"
    confname="${confname%.conf}"
  fi

  case "$1" in
    c)
      echo "Connecting to $confname..."
      sudo wg-quick up "$confname"
      ;;
    d)
      echo "Disconnecting from $confname..."
      sudo wg-quick down "$confname"
      ;;
  esac
}

# Generate a secure, web-compatible, shell-safe password
# Usage: genpass [length] [count] (Defaults to 20 1)
genpass() {
  local len=${1:-20}
  local count=${2:-1}
  pwgen -s -y -c -n -B -1 "$len" "$count" -r "\`~[](){}:;<>^\\|'\",./?*$"
}

alias passgen='genpass'
alias password_generator='genpass'
alias pwgen_rtm='genpass'

# Force-reload the mangoWM compositor config (equivalent to the SUPER,r keybind)
mango-reload() {
  if ! command -v mmsg >/dev/null 2>&1; then
    echo "✖ mmsg not found (mangoWM IPC client)."
    return 1
  fi
  mmsg dispatch reload_config
}

# Generate a random number
# Usage: random_number [max] OR random_number min max
random_number() {
  local min=1 max=${1:-100} seed
  if (( $# == 2 )); then
    min=$1
    max=$2
  fi
  if (( $# > 2 )) || [[ $min != (|-)<-> || $max != (|-)<-> ]] || (( max < min )); then
    print -u2 -- "Usage: random_number [max] or random_number min max"
    return 2
  fi
  seed=$(od -An -N4 -tu4 < /dev/urandom) || return 1
  print -- $(( seed % (max - min + 1) + min ))
}
