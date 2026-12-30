#!/usr/bin/env bash
# Backend for the island's control centre.
#
# Quickshell's own Quickshell.Networking and Quickshell.Bluetooth modules are
# compiled into this build but report nothing on this system (zero devices,
# null adapter) even though NetworkManager and bluez are both active on DBus,
# so state and actions go through nmcli/bluetoothctl instead.
#
#   control.sh                  -> JSON state snapshot
#   control.sh wifi on|off
#   control.sh wifi-list [--rescan] -> JSON list of visible networks
#   control.sh wifi-connect SSID    -> connect (passphrase only via WIFI_PASSWORD env var)
#   control.sh wifi-disconnect
#   control.sh bt on|off
#   control.sh bt-connect MAC | bt-disconnect MAC
#   control.sh profile NAME
set -uo pipefail

bt() { timeout 4 bluetoothctl "$@" 2>/dev/null; }

state() {
  local radio wifi_dev wifi_state ssid eth_dev eth_state powered profile
  radio=$(nmcli -t radio wifi 2>/dev/null)

  # First wifi / ethernet device, ignoring docker bridges and p2p shims.
  IFS=: read -r wifi_dev _ wifi_state _ < <(
    nmcli -t -f DEVICE,TYPE,STATE,CONNECTION device 2>/dev/null | awk -F: '$2=="wifi"{print; exit}'
  )
  IFS=: read -r eth_dev _ eth_state _ < <(
    nmcli -t -f DEVICE,TYPE,STATE,CONNECTION device 2>/dev/null | awk -F: '$2=="ethernet"{print; exit}'
  )
  if [ -n "${wifi_dev:-}" ] && [ "${wifi_state:-}" = "connected" ]; then
    ssid=$(nmcli -t -f IN-USE,SSID device wifi list ifname "$wifi_dev" --rescan no 2>/dev/null \
      | jq -Rr 'select(startswith("*:")) | gsub("\\\\\\\\"; "\u0001") | gsub("\\\\:"; "\u0002") | (split(":")[1] // "") | gsub("\u0002"; ":") | gsub("\u0001"; "\\")' \
      | head -1)
    if [ -z "$ssid" ]; then
      ssid=$(nmcli -t -f TYPE,NAME connection show --active 2>/dev/null \
        | jq -Rr 'gsub("\\\\\\\\"; "\u0001") | gsub("\\\\:"; "\u0002") | split(":") | map(gsub("\u0002"; ":") | gsub("\u0001"; "\\")) | select(.[0] | test("wireless")) | .[1]' \
        | head -1)
    fi
  else
    ssid=""
  fi

  # Gather detailed ethernet properties for the primary internal cable adapter
  local eth_carrier=false eth_speed=0 eth_mac="" eth_ip="" eth_gateway="" eth_model="" eth_uuid=""
  if [ -n "${eth_dev:-}" ]; then
    [ "$(cat "/sys/class/net/$eth_dev/carrier" 2>/dev/null)" = "1" ] && eth_carrier=true
    eth_speed=$(cat "/sys/class/net/$eth_dev/speed" 2>/dev/null || echo 0)
    eth_mac=$(cat "/sys/class/net/$eth_dev/address" 2>/dev/null || echo "")
    eth_ip=$(ip -j addr show dev "$eth_dev" 2>/dev/null | jq -r '.[0].addr_info[]? | select(.family=="inet") | .local + "/" + (.prefixlen|tostring)' | head -1)
    eth_gateway=$(ip route show default dev "$eth_dev" 2>/dev/null | awk '/default/{print $3; exit}')
    eth_uuid=$(nmcli -t -f DEVICE,UUID connection show --active 2>/dev/null | awk -F: -v d="$eth_dev" '$1==d{print $2; exit}')
    [ -z "$eth_uuid" ] && eth_uuid=$(nmcli -t -f DEVICE,UUID device 2>/dev/null | awk -F: -v d="$eth_dev" '$1==d{print $2; exit}')
    
    local raw_model pat='\(([^)]+)\)'
    raw_model=$(udevadm info -p "/sys/class/net/$eth_dev" 2>/dev/null | awk -F= '$1=="E: ID_MODEL_FROM_DATABASE"{print $2; exit}')
    if [[ "$raw_model" =~ $pat ]]; then
      eth_model="${BASH_REMATCH[1]}"
    elif [ -n "$raw_model" ]; then
      eth_model="$raw_model"
    else
      eth_model="Onboard Gigabit Ethernet"
    fi
  fi

  powered=$(bt show | awk '/Powered:/{print ($2=="yes")?"true":"false"; exit}')
  [ -z "$powered" ] && powered=false

  # Paired devices plus their connection state. One info call each, so keep the
  # list short.
  local devices="[]"
  if [ "$powered" = "true" ]; then
    devices=$(bt devices | head -8 | while read -r _ mac name; do
      [ -z "$mac" ] && continue
      local conn
      conn=$(bt info "$mac" | awk '/Connected:/{print ($2=="yes")?"true":"false"; exit}')
      jq -cn --arg mac "$mac" --arg name "$name" --argjson connected "${conn:-false}" \
        '{mac:$mac, name:$name, connected:$connected}'
    done | jq -sc '.')
    [ -z "$devices" ] && devices="[]"
  fi

  profile=$(powerprofilesctl get 2>/dev/null)

  jq -cn \
    --argjson radio "$([ "$radio" = enabled ] && echo true || echo false)" \
    --arg wifiDev "${wifi_dev:-}" --arg wifiState "${wifi_state:-}" --arg ssid "${ssid:-}" \
    --arg ethDev "${eth_dev:-}" --arg ethState "${eth_state:-}" \
    --argjson ethCarrier "$eth_carrier" --arg ethSpeed "$eth_speed" \
    --arg ethMac "$eth_mac" --arg ethIp "${eth_ip:-}" \
    --arg ethGateway "${eth_gateway:-}" --arg ethModel "$eth_model" \
    --arg ethUuid "${eth_uuid:-}" \
    --argjson powered "$powered" --argjson devices "$devices" \
    --arg profile "${profile:-}" \
    '{wifi:{radio:$radio, device:$wifiDev, state:$wifiState, ssid:$ssid},
      eth:{device:$ethDev, state:$ethState, carrier:$ethCarrier, speed:$ethSpeed, mac:$ethMac, ip:$ethIp, gateway:$ethGateway, model:$ethModel, uuid:$ethUuid},
      bt:{powered:$powered, devices:$devices},
      profile:$profile}'
}

find_wifi_uuid() {
  local ssid="$1" uuid
  uuid=$(nmcli -t -f UUID,TYPE,NAME connection show 2>/dev/null \
    | jq -Rr --arg ssid "$ssid" '
      gsub("\\\\\\\\"; "\u0001") | gsub("\\\\:"; "\u0002") | split(":")
      | map(gsub("\u0002"; ":") | gsub("\u0001"; "\\"))
      | select(.[1]=="802-11-wireless" and .[2]==$ssid) | .[0]' \
    | head -1)
  if [ -z "$uuid" ]; then
    while IFS= read -r u; do
      [ -z "$u" ] && continue
      if [ "$(nmcli -g 802-11-wireless.ssid connection show uuid "$u" 2>/dev/null)" = "$ssid" ]; then
        uuid="$u"
        break
      fi
    done < <(nmcli -t -f UUID,TYPE connection show 2>/dev/null | awk -F: '$2=="802-11-wireless"{print $1}')
  fi
  printf '%s' "$uuid"
}

clean_nm_err() {
  printf '%s\n' "$1" | sed -n 's/^Error: *//p' | tail -1
}

wifi_list() {
  local rescan_mode="auto" saved_ssids
  [ "${1:-}" = "--rescan" ] && rescan_mode="yes"

  saved_ssids=$(nmcli -t -f TYPE,NAME connection show 2>/dev/null \
    | jq -Rsc '
      gsub("\r"; "")
      | split("\n")
      | map(select(length>0)
            | gsub("\\\\\\\\"; "\u0001") | gsub("\\\\:"; "\u0002") | split(":")
            | map(gsub("\u0002"; ":") | gsub("\u0001"; "\\")))
      | map(select(.[0]=="802-11-wireless") | .[1])
    ')

  nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY device wifi list --rescan "$rescan_mode" 2>/dev/null \
    | jq -Rsc --argjson saved "${saved_ssids:-[]}" '
      split("\n")
      | map(select(length>0)
            | gsub("\\\\\\\\"; "\u0001") | gsub("\\\\:"; "\u0002") | split(":")
            | map(gsub("\u0002"; ":") | gsub("\u0001"; "\\")))
      | map(select((.[1] // "") | length > 0))
      | map(. as $r | {
          active: ($r[0] == "*"),
          ssid: $r[1],
          signal: ($r[2] | tonumber? // 0),
          security: (($r[3] // "") | if . == "--" then "" else . end),
          saved: ($saved | index($r[1]) != null)
        })
      | group_by(.ssid)
      | map(sort_by([(if .active then 0 else 1 end), -.signal])[0])
      | sort_by([(if .active then 0 else 1 end), -.signal])
      | .[0:20]
    '
}

# Security column of the strongest visible AP for SSID ("" for open, or
# unknown when it is not in the cached scan results).
wifi_security() {
  nmcli -t -f SSID,SECURITY device wifi list --rescan no 2>/dev/null \
    | jq -Rr --arg ssid "$1" '
      gsub("\\\\\\\\"; "\u0001") | gsub("\\\\:"; "\u0002") | split(":")
      | map(gsub("\u0002"; ":") | gsub("\u0001"; "\\"))
      | select(.[0]==$ssid) | (.[1] // "") | if . == "--" then "" else . end' \
    | head -1
}

# Key management for a passphrase network: SAE only when the AP offers WPA3
# and nothing older, so mixed WPA2/WPA3 networks keep working with wpa-psk.
# Prints nothing for security this path cannot set up (WEP, 802.1X): those
# need options a passphrase prompt can't collect, so callers point the user at
# the connection editor instead of creating a profile that is bound to fail.
key_mgmt_for() {
  case "$1" in
    *802.1X*|*WEP*) ;;
    *WPA3*) [[ "$1" == *WPA1* || "$1" == *WPA2* ]] && echo wpa-psk || echo sae ;;
    *) echo wpa-psk ;;
  esac
}

# Encode a secret for an nmcli passwd-file value. nmcli unescapes values with
# nm_utils_buf_utf8safe_unescape(..., STRIP_SPACES): backslash is an escape
# character and unescaped leading/trailing whitespace is dropped. So escape
# backslashes and write spaces/tabs as octal escapes. The secret travels on
# stdin (printf is a builtin), never in an argv.
passwd_escape() {
  printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/ /\\040/g' -e 's/\t/\\011/g'
}

# Activate a profile, handing the passphrase to nmcli on fd 3 (a here-string,
# so it never appears in any process's argv). nmcli registers itself as the
# secret agent for this activation and answers NetworkManager's request for
# 802-11-wireless-security.psk from that file. Because the profile's psk-flags
# are 0 (system-owned) and the request is user-initiated, NetworkManager saves
# the secret it got from the agent to the profile once the agent's user passes
# the settings.modify.own check (always true for our private profiles) -- so a
# password that worked is remembered for next time without ever running
# `nmcli connection modify ... psk <secret>`.
#
# Trade-off: if the profile already holds a stale psk, NetworkManager tries it
# first and only asks the agent after that handshake fails, so a corrected
# password costs one extra failed handshake (a few seconds). Clearing the
# stored psk first would avoid that, but would also throw away a working
# secret if the newly typed one is wrong.
activate_with_psk() {
  local uuid="$1" pw="$2"
  nmcli connection up uuid "$uuid" passwd-file /dev/fd/3 2>&1 \
    3<<<"802-11-wireless-security.psk:$(passwd_escape "$pw")"
}

# Remove a private profile we created if activation failed (e.g. wrong
# password), so the next attempt can prompt again cleanly. Only private
# (user-permission) profiles are ever deleted.
drop_private_profile() {
  local uuid="$1"
  if [ -n "$uuid" ] && [ -n "$(nmcli -g connection.permissions connection show uuid "$uuid" 2>/dev/null)" ]; then
    nmcli connection delete uuid "$uuid" >/dev/null 2>&1 || true
  fi
}

# Create a private (user-permission) profile for SSID without any secret and
# print its UUID. The passphrase is supplied at activation by activate_with_psk.
add_private_profile() {
  local ssid="$1" name="$2" key_mgmt="$3" out uuid
  out=$(nmcli connection add type wifi con-name "$name" ssid "$ssid" \
    connection.permissions "user:${USER:-$(id -un)}" \
    802-11-wireless-security.key-mgmt "$key_mgmt" \
    802-11-wireless-security.psk-flags 0 2>&1) || {
    fail_with "$out" "Failed to create connection profile"
    return 1
  }
  uuid=$(printf '%s\n' "$out" | grep -oE '[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}' | tail -1)
  printf '%s' "$uuid"
}

unsupported_security() {
  echo "$1 uses WEP or Enterprise security — set it up in Network settings" >&2
}

fail_with() {
  local out="$1" fallback="$2" msg
  msg=$(clean_nm_err "$out")
  echo "${msg:-${out:-$fallback}}" >&2
}

wifi_connect() {
  # The passphrase only ever arrives through the environment (never argv), and
  # is dropped from it straight away so child processes do not inherit it.
  local ssid="${1:-}" pw="${WIFI_PASSWORD:-}"
  unset WIFI_PASSWORD
  if [ -z "$ssid" ]; then
    echo "No network selected" >&2
    return 1
  fi

  local existing_uuid out rc perms key_mgmt sec uuid name
  existing_uuid=$(find_wifi_uuid "$ssid")

  # Saved network, no new password: let NetworkManager use what it has. A
  # missing or rejected secret surfaces as "Secrets were required..." which
  # the UI turns into the password prompt.
  if [ -n "$existing_uuid" ] && [ -z "$pw" ]; then
    out=$(nmcli connection up uuid "$existing_uuid" 2>&1)
    rc=$?
    [ "$rc" -ne 0 ] && { fail_with "$out" "Failed to activate saved connection"; return "$rc"; }
    return 0
  fi

  # Unknown open network: nothing secret to pass.
  if [ -z "$existing_uuid" ] && [ -z "$pw" ]; then
    out=$(nmcli device wifi connect "$ssid" private yes 2>&1)
    rc=$?
    if [ "$rc" -ne 0 ]; then
      drop_private_profile "$(find_wifi_uuid "$ssid")"
      fail_with "$out" "Failed to connect"
      return "$rc"
    fi
    return 0
  fi

  # From here on there is a password.
  if [ -n "$existing_uuid" ]; then
    perms=$(nmcli -g connection.permissions connection show uuid "$existing_uuid" 2>/dev/null)
    if [ -n "$perms" ]; then
      # Our own profile: make sure it is a passphrase profile (no secret in
      # argv), then activate with the new passphrase.
      key_mgmt=$(nmcli -g 802-11-wireless-security.key-mgmt connection show uuid "$existing_uuid" 2>/dev/null)
      if [ -z "$key_mgmt" ]; then
        key_mgmt=$(key_mgmt_for "$(wifi_security "$ssid")")
        [ -z "$key_mgmt" ] && { unsupported_security "$ssid"; return 1; }
        out=$(nmcli connection modify uuid "$existing_uuid" \
          802-11-wireless-security.key-mgmt "$key_mgmt" 2>&1) \
          || { fail_with "$out" "Failed to update connection"; return 1; }
      fi
      out=$(activate_with_psk "$existing_uuid" "$pw")
      rc=$?
      [ "$rc" -ne 0 ] && { fail_with "$out" "Failed to connect"; return "$rc"; }
      return 0
    fi
    # Existing profile is system-wide; use (or create) a personal profile
    # instead of triggering a root polkit prompt when modifying it.
    name="${ssid} (${USER:-user})"
    uuid=$(nmcli -g connection.uuid connection show id "$name" 2>/dev/null | head -1)
    if [ -n "$uuid" ] && [ -n "$(nmcli -g connection.permissions connection show uuid "$uuid" 2>/dev/null)" ]; then
      out=$(activate_with_psk "$uuid" "$pw")
      rc=$?
      [ "$rc" -ne 0 ] && { fail_with "$out" "Failed to connect"; return "$rc"; }
      return 0
    fi
  else
    name="$ssid"
  fi

  sec=$(wifi_security "$ssid")
  key_mgmt=$(key_mgmt_for "$sec")
  [ -z "$key_mgmt" ] && { unsupported_security "$ssid"; return 1; }
  uuid=$(add_private_profile "$ssid" "$name" "$key_mgmt") || return 1
  if [ -z "$uuid" ]; then
    echo "Failed to create connection profile" >&2
    return 1
  fi
  out=$(activate_with_psk "$uuid" "$pw")
  rc=$?
  if [ "$rc" -ne 0 ]; then
    drop_private_profile "$uuid"
    fail_with "$out" "Failed to connect"
    return "$rc"
  fi
  return 0
}

case "${1:-state}" in
  state) state ;;
  wifi) nmcli radio wifi "${2:-on}" >/dev/null 2>&1 ;;
  wifi-list) wifi_list "${2:-}" ;;
  wifi-connect) wifi_connect "${2:-}" ;;
  wifi-disconnect)
    wdev=$(nmcli -t -f DEVICE,TYPE device 2>/dev/null | awk -F: '$2=="wifi"{print $1; exit}')
    if [ -n "$wdev" ]; then
      out=$(nmcli device disconnect "$wdev" 2>&1) || {
        msg=$(clean_nm_err "$out")
        echo "${msg:-${out:-Failed to disconnect}}" >&2
        exit 1
      }
    fi
    ;;
  eth-toggle)
    edev="${2:-}"
    if [ -z "$edev" ]; then
      edev=$(nmcli -t -f DEVICE,TYPE device 2>/dev/null | awk -F: '$2=="ethernet"{print $1; exit}')
    fi
    if [ -n "$edev" ]; then
      est=$(nmcli -t -f DEVICE,STATE device 2>/dev/null | awk -F: -v d="$edev" '$1==d{print $2; exit}')
      if [ "$est" = "connected" ]; then
        nmcli device disconnect "$edev" >/dev/null 2>&1
      else
        nmcli device connect "$edev" >/dev/null 2>&1
      fi
    fi
    ;;
  eth-connect)
    edev="${2:-}"
    [ -z "$edev" ] && edev=$(nmcli -t -f DEVICE,TYPE device 2>/dev/null | awk -F: '$2=="ethernet"{print $1; exit}')
    [ -n "$edev" ] && nmcli device connect "$edev" >/dev/null 2>&1
    ;;
  eth-disconnect)
    edev="${2:-}"
    [ -z "$edev" ] && edev=$(nmcli -t -f DEVICE,TYPE device 2>/dev/null | awk -F: '$2=="ethernet"{print $1; exit}')
    [ -n "$edev" ] && nmcli device disconnect "$edev" >/dev/null 2>&1
    ;;
  edit-connection)
    target="${2:-}"
    if [ -n "$target" ]; then
      if [[ "$target" =~ ^[0-9a-fA-F-]{36}$ ]]; then
        nm-connection-editor --edit "$target" >/dev/null 2>&1 &
      else
        u=$(nmcli -t -f DEVICE,UUID connection show --active 2>/dev/null | awk -F: -v d="$target" '$1==d{print $2; exit}')
        [ -z "$u" ] && u=$(nmcli -t -f NAME,UUID connection show 2>/dev/null | awk -F: -v d="$target" '$1==d{print $2; exit}')
        if [ -n "$u" ]; then
          nm-connection-editor --edit "$u" >/dev/null 2>&1 &
        else
          nm-connection-editor >/dev/null 2>&1 &
        fi
      fi
    else
      nm-connection-editor >/dev/null 2>&1 &
    fi
    ;;
  open-editor) nm-connection-editor >/dev/null 2>&1 & ;;
  bt) bt power "${2:-on}" >/dev/null ;;
  bt-connect) bt connect "${2:-}" >/dev/null ;;
  bt-disconnect) bt disconnect "${2:-}" >/dev/null ;;
  profile) powerprofilesctl set "${2:-balanced}" >/dev/null 2>&1 ;;
  *) echo "unknown: $1" >&2; exit 1 ;;
esac
