# The gallery sources this file too, so both paths use the same lsd settings.
_workstation_lsd_home=
_workstation_lsd_config=
_workstation_cursor=

() {
  setopt localoptions extendedglob
  local root=${${(%):-%x}:A:h:h} theme=${WORKSTATION_OMP_THEME%.yaml}
  local directory='01;38;2;181;153;255'
  local -a rules=(${(s.:.)LS_COLORS})
  case $WORKSTATION_LSD_STYLE in
    compact|git|clean) _workstation_lsd_config="$root/themes/$WORKSTATION_LSD_STYLE.yaml" ;;
  esac

  if [[ -r $root/themes/$theme/lsd/colors.yaml && -r $root/omp/$theme.yaml ]]; then
    _workstation_lsd_home="$root/themes/$theme"
    : ${_workstation_lsd_config:="$root/lsd-config.yaml"}

    # The palette overrides are flat, quoted hex values. Reuse them for
    # filenames, completion and the Kitty cursor without a YAML dependency.
    local key value rgb ext
    local -A color
    while read -r key value; do
      value=${(Q)value}
      [[ $value == \#([[:xdigit:]])(#c6) ]] || continue
      printf -v rgb '%d;%d;%d' 0x$value[2,3] 0x$value[4,5] 0x$value[6,7]
      color[${key%:}]="38;2;$rgb"
      [[ $key == accent: ]] && _workstation_cursor=$value
    done < "$root/omp/$theme.yaml"

    directory="01;$color[accent]"
    rules=("fi=$color[folder]" "ex=$color[mint]" "ln=$color[cyan]"
           "or=$color[rose]" "mi=$color[rose]" "pi=$color[amber]" "so=$color[pink]")
    for ext in md txt rst; do rules+=("*.$ext=$color[violet]"); done
    for ext in yaml yml json toml ini; do rules+=("*.$ext=$color[blue]"); done
    for ext in zip gz tar xz bz2 7z zst; do rules+=("*.$ext=$color[amber]"); done
    for ext in png jpg jpeg svg webp gif mp4; do rules+=("*.$ext=$color[pink]"); done
  fi

  # Sticky and world-writable directories (including CIFS mounts) outrank di.
  rules=("di=$directory" "ow=$directory" "st=$directory" "tw=$directory" "${(@)rules:#(di|ow|st|tw)=*}")
  export LS_COLORS="${(j.:.)rules}"
}

function lsd {
  local mounts="$HOME/.zsh/lsd-mounts.py"
  if [[ -n $_workstation_lsd_config && -z ${(M)@:#--config-file*} && -z ${(M)@:#--ignore-config} ]]; then
    set -- --config-file="$_workstation_lsd_config" "$@"
    # lsd 1.1 looks under ~/.config before XDG_CONFIG_HOME for colors.yaml,
    # even with --config-file. Limit both overrides to this invocation.
    if [[ -n $_workstation_lsd_home ]]; then
      local -x HOME=$_workstation_lsd_home XDG_CONFIG_HOME=$_workstation_lsd_home
    fi
  fi

  # Only decorate interactive Linux listings. Leave explicit hyperlinks intact.
  if [[ ! -t 1 || ! -r /proc/self/mountinfo || ! -r $mounts ||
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
  command python3 -IS "$mounts" "$@"
}
