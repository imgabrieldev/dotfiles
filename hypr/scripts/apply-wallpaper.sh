#!/usr/bin/env bash
set -euo pipefail

# Starts hyprpaper with the wallpaper picked last time.
#
# hyprpaper 0.8 dropped the IPC that used to switch wallpapers at runtime, so
# the only way to change one is a different config plus a restart. The repo's
# hyprpaper.conf holds the default; the picker writes the chosen image here,
# outside the repo, so switching wallpapers never leaves the git tree dirty.

STATE="$HOME/.cache/hypr/current-wallpaper"
GENERATED="$HOME/.cache/hypr/hyprpaper.conf"
DEFAULT="$HOME/.config/hypr/hyprpaper.conf"

conf="$DEFAULT"

if [[ -r "$STATE" ]]; then
    wall="$(cat "$STATE")"
    if [[ -f "$wall" ]]; then
        mkdir -p "$(dirname "$GENERATED")"
        printf 'wallpaper {\n    monitor =\n    path = %s\n    fit_mode = cover\n}\n' "$wall" > "$GENERATED"
        conf="$GENERATED"
    fi
fi

pkill -x hyprpaper 2>/dev/null || true
exec hyprpaper -c "$conf"
