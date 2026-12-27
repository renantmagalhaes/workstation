#!/usr/bin/env zsh
# Run with zsh -f. Keep real files, history and the zoxide database untouched.
emulate -R zsh
setopt errexit
root=${0:A:h:h}/dotfiles/zsh
for file in "$root"/{zshenv,zshrc,theme-preview,zsh-files/*.zsh}; do
  zsh -fn "$file"
done
for tool in bat fd fzf zoxide git; do
  (( $+commands[$tool] )) || { print -ru2 -- "Missing test dependency: $tool"; exit 1; }
done

sandbox=$(mktemp -d)
trap 'command rm -rf -- "$sandbox"' EXIT
export HOME="$sandbox/home" _ZO_DATA_DIR="$sandbox/zo" XDG_CONFIG_HOME="$sandbox/config"
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
unset _ZO_EXCLUDE_DIRS _ZO_RESOLVE_SYMLINKS FZF_DEFAULT_OPTS BAT_PAGER ZDOTDIR ZSH_CUSTOM
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
unset WORKSTATION_OMP_THEME WORKSTATION_LSD_STYLE POSH_SESSION_ID POSH_CONFIG
export XDG_CACHE_HOME="$sandbox/cache"
mkdir -p "$HOME" "$_ZO_DATA_DIR" "$XDG_CACHE_HOME"
builtin cd "$HOME"
source "$root/zsh-files/functions.zsh"

fail() { print -ru2 -- "FAIL: $*"; exit 1; }
first="$HOME/a dir:with [brackets]"
second="$HOME/second"
gone="$HOME/gone"
mkdir -p "$first/child" "$second" "$gone" "${_CD_SCORE_FILE:h}"
print -rl -- "$first:4" "$second:6" "$first:5" "$gone:90" 'relative:1' '/bad:score' > "$_CD_SCORE_FILE"
zoxide add "$first" "$first/child" "$gone"
rmdir "$gone"
menu=$(_cd_get_scored_dirs)
[[ $menu == "$first"$'\n'"$second"$'\n'"$first/child" ]] || fail "ranking or deduplication: $menu"
[[ $(<"$_CD_SCORE_FILE") != *"$gone"* && $(zoxide query -la) != *"$gone"* ]] || fail "stale history"
grep -Fxq -- "$first:9" "$_CD_SCORE_FILE" || fail "merged score"

# Simulate picker decisions and deletion between rendering and Enter.
fzf() {
  command cat > "$sandbox/menu"
  [[ -n $pick ]] || return 130
  [[ -z $vanish ]] || rmdir "$vanish"
  print -r -- "$pick"
}
pick=$first
cd
[[ $PWD == "$first" ]] || fail "selection"
grep -Fxq -- "$first:10" "$_CD_SCORE_FILE" || fail "selection score"
pick=$HOME
cd .
[[ $PWD == "$HOME" ]] || fail "parent"
pick=
if cd; then fail "cancel returned success"; fi
[[ $PWD == "$HOME" ]] || fail "cancel changed directory"
cd -- "$second"
if cd -- "$gone" 2>/dev/null; then fail "failed builtin returned success"; fi
grep -Fxq -- "$second:7" "$_CD_SCORE_FILE" || fail "direct cd score"
pick=$first
dirstack=("$gone" "$first")
cd -
[[ $(<"$sandbox/menu") == "$first" ]] || fail "recent list includes missing paths"
pick=$second
vanish=$second
zoxide add "$second"
if cd 2>"$sandbox/error"; then fail "vanished selection returned success"; fi
[[ $PWD == "$first" && $(<"$_CD_SCORE_FILE") != *"$second"* && $(zoxide query -la) != *"$second"* ]] || fail "vanished selection"
unset vanish
unfunction fzf
export FZF_DEFAULT_OPTS='--filter=child'
cd child
[[ $PWD == "$first/child" ]] || fail "real fzf"
builtin cd "$HOME"

for i in {1..8}; do
  _cd_scores add "$HOME" &
done
wait
grep -Fxq -- "$HOME:9" "$_CD_SCORE_FILE" || fail "concurrent scores"
(
  path=()
  cd "$first"
  cd
  [[ $PWD == "$HOME" ]] || fail "builtin fallback"
)

# Load the actual startup files twice, without an installed Oh My Zsh.
ln -s "$root/zsh-files" "$HOME/.zsh"
ln -s "$root/zshrc" "$HOME/.zshrc"
alias tailf='tail -f | bat' visearch='nvim'
unsetopt errexit
source "$HOME/.zshrc" || fail "startup"
[[ $WORKSTATION_OMP_THEME == dracula.yaml && $WORKSTATION_LSD_STYLE == full ]] || fail "default theme and listing"
if (( $+commands[oh-my-posh] )); then
  [[ $POSH_CONFIG == "$root/themes/dracula/omp.yaml" ]] || fail "gallery prompt through ~/.zshrc"
  (
    # Existing installations may still have the old ~/.config/omp link.
    WORKSTATION_OMP_THEME=atomic.yml
    source "$HOME/.zshrc" || fail "standalone startup"
    [[ $POSH_CONFIG == "$root/themes/zzz-extras/atomic.yml" ]] || fail "standalone prompt by filename"
    WORKSTATION_OMP_THEME=missing.yaml
    source "$HOME/.zshrc" || fail "fallback startup"
    [[ $POSH_CONFIG == "$root/themes/zzz-extras/oh-my-posh-minimal.yaml" ]] || fail "minimal fallback"
  ) || fail "standalone prompt selection"
fi
before_path=$PATH
before_fpath=$FPATH
source "$root/zshrc" || fail "reload"
setopt errexit
[[ $PATH == "$before_path" && $FPATH == "$before_fpath" ]] || fail "path changes on reload"
[[ $_comps[cd] == _cd && $+functions[z] == 1 ]] || fail "completion or zoxide"
[[ $aliases[cat] == 'bat --paging=never' ]] || fail "cat pager"
[[ $+functions[tailf] == 1 && $+aliases[tailf] == 0 ]] || fail "old tailf alias"
if (( $+commands[lsd] )); then
  (
    unset NO_COLOR
    for mode in 755 777 1755 1777; do
      mkdir "$sandbox/$mode"
      chmod "$mode" "$sandbox/$mode"
      listing=$(command lsd -d --color always --icon always "$sandbox/$mode")
      [[ $listing == *$'\e[38;2;189;147;249m'* && $listing != *$'\e[48;'* ]] || fail "directory color for mode $mode"
    done
    if [[ -r /proc/self/mountinfo ]] && (( $+commands[python3] && $+commands[script] )); then
      # Use an existing Linux mount and a local namesake, with no mount privileges.
      mkdir "$sandbox/777/proc"
      chmod 777 "$sandbox/777/proc"
      listing=$(script -qec 'python3 -IS "$HOME/.zsh/lsd-mounts.py" -1d --color always --icon always /proc "$HOME/../777/proc"' /dev/null)
      bg=$'\e[48;2;59;48;96m'
      [[ $listing == *"$bg"$'\e[38;2;213;255;87m \e[38;2;189;147;249m/proc\e[49m'* ]] || fail "mount highlight"
      [[ $listing != *"$bg"*"$bg"* ]] || fail "highlight on local namesake"
      [[ $listing != *''*''* && $listing != *$'\e]8;'* ]] || fail "false mount or leaked hyperlink"
      [[ $(lsd -d /proc) == /proc ]] || fail "piped lsd output"
    fi

    # The palette must reach filenames, metadata and completions, without
    # redirecting any other tool's configuration.
    WORKSTATION_OMP_THEME=lagoon
    WORKSTATION_LSD_STYLE=full
    unsetopt errexit
    source "$root/zshrc" || fail "themed reload"
    setopt errexit
    if (( $+commands[oh-my-posh] )); then
      [[ $POSH_CONFIG == "$root/themes/lagoon/omp.yaml" ]] || fail "theme by directory name"
    fi
    listing=$(lsd -ld --color always "$sandbox/1777")
    [[ $listing == *$'\e[38;2;87;227;204m'* && $listing == *$'\e[38;2;149;199;255m'* ]] || fail "Lagoon directory and owner"
    zstyle -a ':completion:*' list-colors colors
    [[ $colors[1] == 'di=01;38;2;87;227;204' ]] || fail "Lagoon completion"
    if [[ -r /proc/self/mountinfo ]] && (( $+commands[python3] && $+commands[script] )); then
      listing=$(script -qec 'python3 -IS "$HOME/.zsh/lsd-mounts.py" -1d --color always --icon always /proc' /dev/null)
      [[ $listing == *$' \e[38;2;87;227;204m/proc\e[49m'* ]] || fail "Lagoon mount highlight"
    fi
    lsd -d "$HOME" >/dev/null
    [[ $HOME == "$sandbox/home" && $XDG_CONFIG_HOME == "$sandbox/config" ]] || fail "lsd changed shell environment"
    for WORKSTATION_LSD_STYLE in compact git clean; do
      source "$root/zsh-files/lsd.zsh"
      listing=$(lsd -ld --color never "$sandbox/1777")
      case $WORKSTATION_LSD_STYLE in
        compact) [[ $listing == [[:digit:]]* && $listing != <->-<->-<->* ]] || fail "compact listing" ;;
        git) [[ $listing == *rwx*:* ]] || fail "Git listing" ;;
        clean) [[ $listing == <->-<->-<->* ]] || fail "clean listing" ;;
      esac
    done
  )
fi
print -r -- 'plain text' > "file with spaces"
[[ $(cat "file with spaces" 2>"$sandbox/warning") == 'plain text' && ! -s "$sandbox/warning" ]] || fail "cat output"
git init -q
git add -- "file with spaces"
print -r -- 'new line' >> "file with spaces"
if (( $+commands[lsd] )); then
  (
    WORKSTATION_OMP_THEME=lagoon.yaml
    WORKSTATION_LSD_STYLE=full
    source "$root/zsh-files/lsd.zsh"
    listing=$(lsd -l --color never --icon never "file with spaces")
    [[ $listing == 'NM '* ]] || fail "Full listing missing staged and modified Git status"
  )
fi
gitd > "$sandbox/diff"
grep -q 'new line' "$sandbox/diff" || fail "gitd filename"
print 'Zsh checks passed'

# Use a fresh session so a parent shell's cached theme cannot override -c.
if (( $+commands[oh-my-posh] )); then
  (
    unset POSH_SESSION_ID
    render_prompt() {
      oh-my-posh print primary --plain --shell zsh --config "$root/themes/eldritch/omp.yaml" "$@"
    }
    wide=$(render_prompt --terminal-width 120 --status 127 --execution-time 3456)
    [[ $wide == *' '*'3.456s'*$'× 127\n└  ' ]] || fail "Git, duration or exit code pill"
    [[ $wide == *'✓ +1'* && $wide == *'?'<->* && $wide == *'~1'* ]] || fail "staged, untracked and modified Git counters"
    narrow=$(render_prompt --terminal-width 40 --status 0)
    [[ $narrow != *' '* && $narrow != *'× '* && $narrow == *'└  '* ]] || fail "compact prompt after success"
    [[ $(render_prompt --terminal-width 40 --status 1) == *$'× 1\n└  ' ]] || fail "compact exit code pill"
    # Render both palettes from outside the config directory to exercise inheritance.
    unset NO_COLOR
    builtin cd "$first/child"
    check_palette() {
      local prompt_text
      prompt_text=$(oh-my-posh print primary --shell universal --config "$root/themes/$1/omp.yaml" --terminal-width 40 --status 0)
      [[ $prompt_text == *"${4}m┌ "*"${2}m "*"${3}mchild"*"${4}m└ "*"${2}m "* ]] || fail "$1 prompt colors"
    }
    check_palette eldritch '181;153;255' '226;228;243' '181;153;255'
    check_palette soft-sage '137;187;167' '174;216;193' '203;122;92'
    check_palette dracula '189;147;249' '248;248;242' '255;121;198'
    if (( $+commands[lsd] )); then
      gallery=$(zsh-themes --all)
      swatches=$(zsh-themes --list)
      for palette in "$root"/themes/*/lsd/colors.yaml; do
        theme=${palette:h:h:t}
        [[ $gallery == *"   $theme"$'\e[0m'* ]] || fail "missing $theme page"
        WORKSTATION_OMP_THEME=$theme.yaml
        source "$root/zsh-files/lsd.zsh"
        accent=${${LS_COLORS%%:*}#di=01;}
        [[ ${${swatches#*"$theme"}%%$'\n'*} == *"${accent}m██"* ]] || fail "$theme swatch"
        prompt_text=$(oh-my-posh print primary --shell universal --config "$root/themes/$theme/omp.yaml" --terminal-width 40)
        [[ $prompt_text == *"${accent}m "* ]] || fail "$theme directory and prompt accents differ"
      done
      preview=$(zsh-themes tokyo-night-storm.yaml)
      [[ $preview == *'   tokyo-night-storm'* && $preview != *'   dracula'* ]] || fail "direct theme preview"
    fi
    print 'Oh My Posh checks passed'
  )
fi
