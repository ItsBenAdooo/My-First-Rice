#!/usr/bin/env bash
set -euo pipefail

STYLE="$HOME/.config/waybar/popups/popup.css"

if pgrep -x wofi >/dev/null; then
  pkill -x wofi
  exit 0
fi

wifi_state=$(nmcli -t -f WIFI g)
if [[ "$wifi_state" == "enabled" ]]; then
  toggle="󰤮  Turn Wi-Fi Off"
else
  toggle="󰤨  Turn Wi-Fi On"
fi

networks=$(nmcli --colors no -t -f IN-USE,SIGNAL,SECURITY,SSID dev wifi list --rescan auto 2>/dev/null \
  | awk -F: '$4 != "" {
      mark = ($1 == "*") ? "✓ " : "  "
      sec  = ($3 != "" && $3 != "--") ? " " : ""
      printf "%s%3s%%  %s%s\n", mark, $2, $4, sec
    }' \
  | awk '!seen[$0]++')

"$HOME/.config/waybar/popups/watch-wofi.py" &
WATCH_PID=$!
trap "kill $WATCH_PID 2>/dev/null || true" EXIT

chosen=$(printf "%s\n%s\n" "$toggle" "$networks" \
  | wofi --dmenu --hide-search --prompt "Wi-Fi" --width 340 --lines 10 --location top_right --style "$STYLE")

[[ -z "${chosen:-}" ]] && exit 0

if [[ "$chosen" == *"Turn Wi-Fi Off"* ]]; then
  nmcli radio wifi off
  exit 0
elif [[ "$chosen" == *"Turn Wi-Fi On"* ]]; then
  nmcli radio wifi on
  exit 0
fi

ssid=$(echo "$chosen" | sed -E 's/^[✓ ]+[0-9]+%  //' | sed 's/ $//')

if nmcli -t -f NAME connection show | grep -Fxq "$ssid"; then
  nmcli connection up id "$ssid" && notify-send "Wi-Fi" "Connected to $ssid"
else
  pass=$(wofi --dmenu --password --prompt "Password for $ssid" --width 340 --lines 1 --location top_right --style "$STYLE" || true)
  if [[ -n "${pass:-}" ]]; then
    nmcli device wifi connect "$ssid" password "$pass" && notify-send "Wi-Fi" "Connected to $ssid"
  else
    nmcli device wifi connect "$ssid" && notify-send "Wi-Fi" "Connected to $ssid"
  fi
fi
