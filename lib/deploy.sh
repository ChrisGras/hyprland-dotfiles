# Gemeinsamer Teil von install.sh (Arch) und install-kali.sh: spielt Dotfiles und
# eigene Skripte ein. Wird mit "source" geladen, braucht REPO, DOT, BACKUP und step().

deploy_dotfiles() {
    step "Dotfiles einspielen (Sicherung: $BACKUP)"
    mkdir -p "$BACKUP" "$DOT"
    rsync -a "$DOT/" "$BACKUP/ml4w-dotfiles/"
    rsync -a "$REPO/dotfiles/" "$DOT/"
    # Pfade auf den aktuellen Benutzer umbiegen (das Repo stammt von /home/christian)
    if [[ $HOME != /home/christian ]]; then
        grep -rIl '/home/christian' "$DOT" 2>/dev/null | xargs -r sed -i "s|/home/christian|$HOME|g"
    fi

    # Jeden Ordner/jede Datei nach ~ bzw. ~/.config verlinken (wie ML4W es macht)
    _link() {  # _link QUELLE ZIEL
        local src=$1 dst=$2
        if [[ -L $dst && $(readlink -f "$dst") == "$(readlink -f "$src")" ]]; then return; fi
        if [[ -e $dst || -L $dst ]]; then mv "$dst" "$BACKUP/"; fi
        ln -s "$src" "$dst"
        echo "   verlinkt: $dst"
    }
    mkdir -p "$HOME/.config"
    local f
    for f in "$DOT"/.config/*; do _link "$f" "$HOME/.config/$(basename "$f")"; done
    for f in .bashrc .zshrc .gtkrc-2.0 .Xresources; do
        if [[ -e $DOT/$f ]]; then _link "$DOT/$f" "$HOME/$f"; fi
    done
}

deploy_home() {
    step "Eigene Skripte und Timer"
    install -Dm755 -t "$HOME/.local/bin" "$REPO"/home/.local/bin/*
    mkdir -p "$HOME/.config/systemd/user" "$HOME/Pictures/wallpaper"
    cp "$REPO"/home/.config/systemd/user/* "$HOME/.config/systemd/user/"
    # Desktop-Hintergrund: Fuji (liegt als default.jpg im ML4W-Wallpaper-Ordner)
    mkdir -p "$HOME/.cache/ml4w/hyprland-dotfiles"
    echo "$HOME/.config/ml4w/wallpapers/default.jpg" > "$HOME/.cache/ml4w/hyprland-dotfiles/current_wallpaper"
    systemctl --user daemon-reload || true
    systemctl --user enable --now sync-wallpapers.path || true
}
