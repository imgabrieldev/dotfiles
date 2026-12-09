#!/usr/bin/env bash
set -euo pipefail

# Starts whichever wallpaper backend the last pick needs, and stops the other.
#
# Images go through hyprpaper. hyprpaper 0.8 dropped the IPC that used to
# switch wallpapers at runtime, so changing one means a different config plus a
# restart: the picker writes the choice outside the repo and this generates the
# config from it. The repo's hyprpaper.conf is only the default.
#
# Videos go through mpvpaper, which hyprpaper cannot play at all.

# pkill -x does not work here: NixOS runs these as .<name>-wrapped, so the
# process name never matches. pidof resolves the wrapper and finds them.
stop() { local p; p="$(pidof "$1" 2>/dev/null || true)"; [[ -n "$p" ]] && kill $p || true; }

STATE="$HOME/.cache/hypr/current-wallpaper"
GENERATED="$HOME/.cache/hypr/hyprpaper.conf"
DEFAULT="$HOME/.config/hypr/hyprpaper.conf"

wall=""
[[ -r "$STATE" ]] && wall="$(cat "$STATE")"
[[ -n "$wall" && ! -f "$wall" ]] && wall=""

case "${wall,,}" in
*.mp4 | *.webm | *.mkv)
    stop hyprpaper
    stop mpvpaper
    # hwdec keeps the decoding on the iGPU; without it this pins a CPU core
    # for as long as the session lasts.
    exec mpvpaper -f -o "--loop-file=inf --no-audio --hwdec=auto-safe" '*' "$wall"
    ;;
esac

stop mpvpaper

conf="$DEFAULT"
if [[ -n "$wall" ]]; then
    mkdir -p "$(dirname "$GENERATED")"
    printf 'wallpaper {\n    monitor =\n    path = %s\n    fit_mode = cover\n}\n' "$wall" >"$GENERATED"
    conf="$GENERATED"
fi

stop hyprpaper
exec hyprpaper -c "$conf"
