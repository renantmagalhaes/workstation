#!/usr/bin/env bash
# Volume change for the media keys. The on-screen indicator is the QuickShell Island.
# Supports PulseAudio or PipeWire, allows up to 150%
set -euo pipefail

STEP="${1:-+5}"                                # +5, -5, or "toggle"

have_pamixer=false
command -v pamixer >/dev/null 2>&1 && have_pamixer=true

clamp() {
  local v="$1" min="$2" max="$3"
  (( v < min )) && v="$min"
  (( v > max )) && v="$max"
  printf '%s' "$v"
}

if [[ "$STEP" == "toggle" ]]; then
  if $have_pamixer; then
    pamixer -t
  else
    wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle
  fi
else
  # normalize signed step
  local_sign="+"
  [[ "$STEP" == -* ]] && local_sign="-"
  amt="${STEP#[+-]}"
  [[ -z "$amt" ]] && amt=5

  if $have_pamixer; then
    cur="$(pamixer --get-volume)"
    if [[ "$local_sign" == "+" ]]; then new=$(( cur + amt )); else new=$(( cur - amt )); fi
    new="$(clamp "$new" 0 150)"
    pamixer --set-volume "$new" --allow-boost
  else
    # PipeWire path, set absolute 0.00 to 1.50
    line="$(wpctl get-volume @DEFAULT_AUDIO_SINK@)"     # "Volume: 0.57 [MUTED]" or "Volume: 1.23"
    curp="$(awk '{print int($2*100 + 0.5)}' <<<"$line")"
    if [[ "$local_sign" == "+" ]]; then new=$(( curp + amt )); else new=$(( curp - amt )); fi
    new="$(clamp "$new" 0 150)"
    newf="$(awk -v p="$new" 'BEGIN{printf("%.3f", p/100.0)}')"
    wpctl set-volume @DEFAULT_AUDIO_SINK@ "$newf"
  fi
fi
