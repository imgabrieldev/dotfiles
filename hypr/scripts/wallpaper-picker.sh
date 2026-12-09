#!/usr/bin/env bash
set -euo pipefail

# wofi picker with image previews. Writes the choice and hands over to
# apply-wallpaper.sh, which is what knows how to restart hyprpaper -- 0.8 has
# no runtime IPC for switching wallpapers.

WALL_DIR="${WALLPAPER_DIR:-$HOME/dotfiles/wallpapers}"
STATE="$HOME/.cache/hypr/current-wallpaper"
WOFI_CONF="$HOME/.config/wofi/wallpaper.conf"

mkdir -p "$(dirname "$STATE")"

mapfile -t files < <(find "$WALL_DIR" -maxdepth 2 -type f \
    \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) \
    | sort)

if [[ ${#files[@]} -eq 0 ]]; then
    notify-send -u critical "wallpaper" "no images in $WALL_DIR"
    exit 1
fi

menu=""
for f in "${files[@]}"; do
    menu+="img:$f"$'\n'
done

choice=$(printf "%s" "$menu" | wofi --dmenu --conf "$WOFI_CONF" --allow-images || true)
[[ -z "$choice" ]] && exit 0

selected="${choice#img:}"
[[ ! -f "$selected" ]] && { notify-send -u critical "wallpaper" "invalid file: $selected"; exit 1; }

echo "$selected" > "$STATE"
setsid "$HOME/.config/hypr/scripts/apply-wallpaper.sh" >/dev/null 2>&1 &

notify-send -t 2000 "wallpaper" "$(basename "$selected")"
