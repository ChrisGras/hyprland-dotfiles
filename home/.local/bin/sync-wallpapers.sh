#!/usr/bin/env bash
# Kopiert neue Bilder aus ~/Pictures/wallpaper nach ~/.config/ml4w/wallpapers (ueberschreibt nichts)
src="$HOME/Pictures/wallpaper"
dst="$HOME/.config/ml4w/wallpapers"
mkdir -p "$dst"
find "$src" -maxdepth 1 -type f -exec cp -n -t "$dst" {} +
