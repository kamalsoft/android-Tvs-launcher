#!/usr/bin/env bash
# Control an Android TV from this Mac over Wi-Fi: mirror it with scrcpy (keyboard and mouse forwarded),
# type text into its search or browser box, send remote keys, and take a screenshot.
# Needs network ADB on the TV (Developer options > Network/ADB debugging) and the same Wi-Fi as this Mac.
# Usage:
#   TV_HOST=<tv ip> scripts/tv-remote.sh connect
#   TV_HOST=<tv ip> scripts/tv-remote.sh mirror            # opens a window; your keyboard types on the TV
#   TV_HOST=<tv ip> scripts/tv-remote.sh type "text here"  # ASCII only; spaces are handled
#   TV_HOST=<tv ip> scripts/tv-remote.sh key BACK          # HOME, BACK, ENTER, DPAD_UP, SEARCH, ...
#   TV_HOST=<tv ip> scripts/tv-remote.sh shot out.png
#   TV_HOST=<tv ip> scripts/tv-remote.sh disconnect        # close network ADB when you are done
# shortcut: plain ASCII only for `type` (adb input text drops other characters); use `mirror` for the rest.
set -euo pipefail

cmd="${1:-}"; shift || true
: "${TV_HOST:?set TV_HOST to the IP address of the TV}"
SERIAL="$TV_HOST:5555"

case "$cmd" in
  connect)    adb connect "$SERIAL" ;;
  disconnect) adb disconnect "$SERIAL" ;;
  mirror)     scrcpy -s "$SERIAL" --window-title "TV $TV_HOST" "$@" ;;
  type)
    text="${1:?usage: type \"text\"}"
    # adb input text: spaces become %s; shell metacharacters get a backslash so the device shell passes them through.
    escaped=""
    for (( i = 0; i < ${#text}; i++ )); do
      c="${text:i:1}"
      if [ "$c" = " " ]; then escaped+="%s"
      elif [[ $c =~ ^[[:alnum:]._,:/=+@%-]$ ]]; then escaped+="$c"
      else escaped+="\\$c"; fi
    done
    adb -s "$SERIAL" shell input text "$escaped" ;;
  key)
    key="${1:?usage: key <NAME>, e.g. BACK, HOME, ENTER, DPAD_UP, SEARCH}"
    adb -s "$SERIAL" shell input keyevent "KEYCODE_$key" ;;
  shot)
    out="${1:?usage: shot out.png}"
    # Through /sdcard: screencap's stdout gets corrupted by vendor log lines on some firmware.
    adb -s "$SERIAL" shell screencap -p /sdcard/tv-remote-shot.png
    adb -s "$SERIAL" pull /sdcard/tv-remote-shot.png "$out" >/dev/null
    adb -s "$SERIAL" shell rm -f /sdcard/tv-remote-shot.png
    echo "$out" ;;
  *)
    sed -n '2,13p' "$0" >&2; exit 2 ;;
esac
