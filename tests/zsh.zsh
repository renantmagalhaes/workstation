#!/usr/bin/env zsh
# Run with zsh -f. Keep real files, history and the zoxide database untouched.
emulate -R zsh
setopt errexit
root=${0:A:h:h}/dotfiles/zsh
for file in "$root"/{zshenv,zshrc,zsh-files/*.zsh}; do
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
mkdir -p "$HOME" "$_ZO_DATA_DIR"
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
alias tailf='tail -f | bat' visearch='nvim'
unsetopt errexit
source "$root/zshrc" || fail "startup"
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
      [[ $listing == *$'\e[38;2;181;153;255m'* && $listing != *$'\e[48;'* ]] || fail "directory color for mode $mode"
    done
    if [[ -r /proc/self/mountinfo ]] && (( $+commands[python3] && $+commands[script] )); then
      # Use an existing Linux mount and a local namesake, with no mount privileges.
      mkdir "$sandbox/777/proc"
      chmod 777 "$sandbox/777/proc"
      listing=$(script -qec 'python3 -IS "$HOME/.zsh/lsd-mounts.py" -1d --color always --icon always /proc "$HOME/../777/proc"' /dev/null)
      bg=$'\e[48;2;59;48;96m'
      [[ $listing == *"$bg"$'\e[38;2;213;255;87m \e[38;2;181;153;255m/proc\e[49m'* ]] || fail "mount highlight"
      [[ $listing != *"$bg"*"$bg"* ]] || fail "highlight on local namesake"
      [[ $listing != *''*''* && $listing != *$'\e]8;'* ]] || fail "false mount or leaked hyperlink"
      [[ $(lsd -d /proc) == /proc ]] || fail "piped lsd output"
    fi
  )
fi
print -r -- 'plain text' > "file with spaces"
[[ $(cat "file with spaces" 2>"$sandbox/warning") == 'plain text' && ! -s "$sandbox/warning" ]] || fail "cat output"
git init -q
git add -- "file with spaces"
print -r -- 'new line' >> "file with spaces"
gitd > "$sandbox/diff"
grep -q 'new line' "$sandbox/diff" || fail "gitd filename"
print 'Zsh checks passed'

# Use a fresh session so a parent shell's cached theme cannot override -c.
if (( $+commands[oh-my-posh] )); then
  (
    unset POSH_SESSION_ID
    export XDG_CACHE_HOME="$sandbox/cache"
    mkdir -p "$XDG_CACHE_HOME"
    render_prompt() {
      oh-my-posh print primary --plain --shell zsh --config "$root/omp/eldritch.yaml" "$@"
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
      prompt_text=$(oh-my-posh print primary --shell universal --config "$root/omp/$1.yaml" --terminal-width 40 --status 0)
      [[ $prompt_text == *"${4}m┌ "*"${2}m "*"${3}mchild"*"${4}m└ "*"${2}m "* ]] || fail "$1 prompt colors"
    }
    check_palette eldritch '181;153;255' '226;228;243' '181;153;255'
    check_palette soft-sage '137;187;167' '174;216;193' '187;137;157'
    print 'Oh My Posh checks passed'
  )
fi
