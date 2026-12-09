#!/usr/bin/env bash
# Keeps eDP-1 (the laptop panel) off whenever the LG (HDMI-A-1) is connected.

LAPTOP="eDP-1"
EXTERNAL="HDMI-A-1"

apply_state() {
    if hyprctl monitors -j | grep -q "\"name\": \"$EXTERNAL\""; then
        hyprctl keyword monitor "$LAPTOP,disable"
        hyprctl keyword monitor "$EXTERNAL,preferred,0x0,1"
    else
        hyprctl keyword monitor "$LAPTOP,preferred,0x0,1"
    fi
}

apply_state

socat -U - UNIX-CONNECT:"$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket2.sock" | while read -r line; do
    case "$line" in
        monitoradded*"$EXTERNAL"*|monitorremoved*"$EXTERNAL"*|configreloaded*)
            apply_state
            ;;
    esac
done
