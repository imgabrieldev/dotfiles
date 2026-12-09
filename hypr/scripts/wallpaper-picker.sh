#!/usr/bin/env bash
set -euo pipefail

# wofi picker with image previews. Writes the choice and hands over to
# apply-wallpaper.sh, which is what knows how to restart hyprpaper -- 0.8 has
# no runtime IPC for switching wallpapers.

# Notifying is optional: with set -e a missing notify-send would abort the
# script after the wallpaper was already applied.
notify() { command -v notify-send >/dev/null && notify-send "$@" || true; }

WALL_DIR="${WALLPAPER_DIR:-$HOME/dotfiles/wallpapers}"
STATE="$HOME/.cache/hypr/current-wallpaper"
WOFI_CONF="$HOME/.config/wofi/wallpaper.conf"

mkdir -p "$(dirname "$STATE")"

mapfile -t files < <(find "$WALL_DIR" -maxdepth 2 -type f \
    \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) \
    | sort)

if [[ ${#files[@]} -eq 0 ]]; then
    notify -u critical "wallpaper" "no images in $WALL_DIR"
    exit 1
fi

menu=""
for f in "${files[@]}"; do
    menu+="img:$f:text:$(basename "$f")"$'\n'
done

choice=$(printf "%s" "$menu" | wofi --dmenu --conf "$WOFI_CONF" --allow-images || true)
[[ -z "$choice" ]] && exit 0

# wofi hands back the whole menu line, so strip the img: prefix and the
# :text: label. Some versions return only the label, hence the lookup below.
selected="${choice#img:}"
selected="${selected%%:text:*}"

if [[ ! -f "$selected" ]]; then
    for f in "${files[@]}"; do
        if [[ "$(basename "$f")" == "$choice" ]]; then
            selected="$f"
            break
        fi
    done
fi
[[ ! -f "$selected" ]] && { notify -u critical "wallpaper" "invalid file: $selected"; exit 1; }

echo "$selected" > "$STATE"
setsid "$HOME/.config/hypr/scripts/apply-wallpaper.sh" >/dev/null 2>&1 &

notify -t 2000 "wallpaper" "$(basename "$selected")"
