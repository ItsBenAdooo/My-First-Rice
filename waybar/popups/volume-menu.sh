#!/usr/bin/env bash
set -euo pipefail

STYLE="$HOME/.config/waybar/popups/popup.css"

if pgrep -x wofi >/dev/null; then
  pkill -x wofi
  exit 0
fi

vol_info=$(wpctl get-volume @DEFAULT_AUDIO_SINK@)
vol_pct=$(awk '{printf "%d", $2 * 100}' <<< "$vol_info")
if grep -q "MUTED" <<< "$vol_info"; then
  mute_line="  Unmute (currently muted)"
else
  mute_line="󰝟  Mute (currently ${vol_pct}%)"
fi

sinks=$(wpctl status | awk '
  /Audio/ { audio=1 }
  /Video/ { audio=0 }
  audio && /Sinks:/ { sinks=1; next }
  audio && sinks && /Sources:|Streams:|Filters:/ { sinks=0 }
  audio && sinks && /[0-9]+\./ {
    line=$0
    sub(/^[ │├└─]+/, "", line)
    active = (line ~ /^\*/) ? "✓ " : "  "
    sub(/^\*?[ ]*/, "", line)
    split(line, a, "\\.")
    id = a[1]
    name = substr(line, length(id) + 3)
    sub(/ \[vol:.*$/, "", name)
    printf "%sOutput [%s]: %s\n", active, id, name
  }
')

menu=$(printf "%s\n󰕾  Volume 100%%\n󰖀  Volume 75%%\n󰖀  Volume 50%%\n󰕿  Volume 25%%\n+  Increase 10%%\n-  Decrease 10%%\n%s\n" "$mute_line" "$sinks")

"$HOME/.config/waybar/popups/watch-wofi.py" &
WATCH_PID=$!
trap "kill $WATCH_PID 2>/dev/null || true" EXIT

chosen=$(printf "%s\n" "$menu" \
  | wofi --dmenu --hide-search --prompt "Volume (${vol_pct}%)" --width 360 --lines 10 --location top_right --style "$STYLE")

[[ -z "${chosen:-}" ]] && exit 0

case "$chosen" in
  *"Mute"*|*"Unmute"*) wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle ;;
  *"Volume 100%"*)    wpctl set-volume @DEFAULT_AUDIO_SINK@ 1.0 ;;
  *"Volume 75%"*)     wpctl set-volume @DEFAULT_AUDIO_SINK@ 0.75 ;;
  *"Volume 50%"*)     wpctl set-volume @DEFAULT_AUDIO_SINK@ 0.50 ;;
  *"Volume 25%"*)     wpctl set-volume @DEFAULT_AUDIO_SINK@ 0.25 ;;
  *"Increase 10%"*)   wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 10%+ ;;
  *"Decrease 10%"*)   wpctl set-volume @DEFAULT_AUDIO_SINK@ 10%- ;;
  *"Output ["*)
    sink_id=$(sed -nE 's/.*Output \[([0-9]+)\]:.*/\1/p' <<< "$chosen")
    [[ -n "$sink_id" ]] && wpctl set-default "$sink_id"
    ;;
esac
