#!/usr/bin/env bash
# Installiert Christians Hyprland-Setup (ML4W + eigene Anpassungen) auf einem Arch-System.
#
#   ./install.sh            Dotfiles, Skripte, Pakete (Benutzerteil)
#   ./install.sh --login    zusaetzlich Login-Bildschirm im Fuji-Design, fragt nach sudo
#   ./install.sh --grub     zusaetzlich Minecraft-GRUB-Theme, fragt nach sudo
#   ./install.sh --all      alles
#
# Als normaler Benutzer starten, nicht mit sudo.
set -euo pipefail

REPO="$(cd -- "$(dirname "$0")" && pwd -P)"
DOT="$HOME/.mydotfiles/com.ml4w.dotfiles.stable"
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP="$HOME/.dotfiles-backup/$STAMP"

DO_LOGIN=0; DO_GRUB=0
for a in "$@"; do
    case "$a" in
        --login) DO_LOGIN=1 ;;
        --grub)  DO_GRUB=1 ;;
        --all)   DO_LOGIN=1; DO_GRUB=1 ;;
        -h|--help) sed -n '2,10p' "$0"; exit 0 ;;
        *) echo "Unbekannte Option: $a"; exit 2 ;;
    esac
done

[[ $(id -u) -ne 0 ]] || { echo "Nicht mit sudo starten, sondern als dein Benutzer: ./install.sh"; exit 1; }
command -v pacman >/dev/null || { echo "Das ist kein Arch-System (pacman fehlt)."; exit 1; }

step() { printf '\n\033[1;36m== %s\033[0m\n' "$*"; }

# ---------------------------------------------------------------- 1. ML4W
step "1/6 ML4W-Basis"
if [[ -d $DOT ]]; then
    echo "ML4W ist schon installiert ($DOT)."
else
    echo "ML4W fehlt noch. Der offizielle ML4W-Installer startet jetzt."
    echo "Beantworte seine Fragen mit den Standardwerten. Danach laeuft dieses Skript weiter."
    read -rp "Weiter mit Enter (Strg+C bricht ab) "
    bash <(curl -fsSL https://ml4w.com/os/stable)
    [[ -d $DOT ]] || { echo "ML4W-Installation hat $DOT nicht angelegt, breche ab."; exit 1; }
fi

# ---------------------------------------------------------------- 2. Pakete
step "2/6 Zusatzpakete"
mapfile -t PKGS < <(sed -E 's/#.*//; s/[[:space:]]+//g; /^$/d' "$REPO/packages.txt")
sudo pacman -S --needed --noconfirm "${PKGS[@]}"
sudo systemctl enable --now bluetooth.service 2>/dev/null || true

# ---------------------------------------------------------------- 3. Dotfiles
step "3/6 Dotfiles einspielen (Sicherung: $BACKUP)"
mkdir -p "$BACKUP"
rsync -a "$DOT/" "$BACKUP/ml4w-dotfiles/"
rsync -a "$REPO/dotfiles/" "$DOT/"
# Pfade auf den aktuellen Benutzer umbiegen (das Repo stammt von /home/christian)
if [[ $HOME != /home/christian ]]; then
    grep -rIl '/home/christian' "$DOT" 2>/dev/null | xargs -r sed -i "s|/home/christian|$HOME|g"
fi

# Jeden Ordner/jede Datei aus dem Repo nach ~ bzw. ~/.config verlinken (wie ML4W es macht)
link() {  # link QUELLE ZIEL
    local src=$1 dst=$2
    if [[ -L $dst && $(readlink -f "$dst") == "$(readlink -f "$src")" ]]; then return; fi
    if [[ -e $dst || -L $dst ]]; then mv "$dst" "$BACKUP/"; fi
    ln -s "$src" "$dst"
    echo "   verlinkt: $dst"
}
mkdir -p "$HOME/.config"
for f in "$DOT"/.config/*; do link "$f" "$HOME/.config/$(basename "$f")"; done
for f in .bashrc .zshrc .gtkrc-2.0 .Xresources; do
    [[ -e $DOT/$f ]] && link "$DOT/$f" "$HOME/$f"
done

# ---------------------------------------------------------------- 4. Eigene Skripte
step "4/6 Eigene Skripte, Starter und Timer"
install -Dm755 -t "$HOME/.local/bin" "$REPO"/home/.local/bin/*
mkdir -p "$HOME/.config/systemd/user" "$HOME/Pictures/wallpaper"
cp "$REPO"/home/.config/systemd/user/* "$HOME/.config/systemd/user/"
# Desktop-Hintergrund: Fuji (liegt als default.jpg im ML4W-Wallpaper-Ordner)
mkdir -p "$HOME/.cache/ml4w/hyprland-dotfiles"
echo "$HOME/.config/ml4w/wallpapers/default.jpg" > "$HOME/.cache/ml4w/hyprland-dotfiles/current_wallpaper"
systemctl --user daemon-reload
systemctl --user enable --now sync-wallpapers.path || true

# ---------------------------------------------------------------- 5. Login (optional)
step "5/6 Login-Bildschirm"
if (( DO_LOGIN )); then
    T=/usr/share/sddm/themes/ml4w
    if [[ ! -f $T/metadata.desktop ]]; then
        echo "Das ML4W-Login-Theme fehlt noch ($T)."
        echo "Einmal einrichten: Terminal -> 'ml4w' -> Settings -> Display Manager -> SDDM-Theme installieren."
        echo "Danach: ./install.sh --login"
    else
        sudo bash -s -- "$REPO/login" <<'ROOT'
set -euo pipefail
SRC=$1; T=/usr/share/sddm/themes/ml4w
mkdir -p /usr/share/fonts/redhat-vf
cp "$SRC"/fonts/*.ttf /usr/share/fonts/redhat-vf/ && fc-cache -f /usr/share/fonts/redhat-vf >/dev/null
cp "$SRC"/backgrounds/fuji.jpg "$T/backgrounds/"
cp "$SRC"/configs/fuji.conf "$T/configs/"
cp -n "$T/metadata.desktop" "$T/metadata.desktop.vor-dotfiles"
sed -i -E 's|^ConfigFile=.*|ConfigFile=configs/fuji.conf|' "$T/metadata.desktop"
[[ -f /etc/sddm.conf ]] || touch /etc/sddm.conf
cp -n /etc/sddm.conf /etc/sddm.conf.vor-dotfiles
grep -q '^\[Theme\]' /etc/sddm.conf || printf '[Theme]\nCurrent=ml4w\n' >> /etc/sddm.conf
sed -i -E 's|^Current=.*|Current=ml4w|' /etc/sddm.conf
systemctl enable sddm.service
ROOT
        echo "Login fertig: Fuji-Design."
    fi
else
    echo "uebersprungen (mit --login einschalten)"
fi

# ---------------------------------------------------------------- 6. GRUB (optional)
step "6/6 GRUB-Theme"
if (( DO_GRUB )); then
    GRUBCFG=$(ls /boot/grub/grub.cfg /boot/efi/grub/grub.cfg /efi/grub/grub.cfg 2>/dev/null | head -1 || true)
    if [[ -z $GRUBCFG ]]; then
        echo "Keine grub.cfg gefunden (nutzt das Geraet systemd-boot?). Uebersprungen."
    else
        sudo bash -s -- "$REPO/grub/minegrub" "$GRUBCFG" <<'ROOT'
set -euo pipefail
SRC=$1; CFG=$2; DEST=$(dirname "$CFG")/themes/minegrub
mkdir -p "$(dirname "$DEST")"; rm -rf "$DEST"; cp -r "$SRC" "$DEST"
cp -n /etc/default/grub /etc/default/grub.vor-minegrub
set_key() { if grep -qE "^#?$1=" /etc/default/grub; then sed -i -E "s|^#?$1=.*|$1=\"$2\"|" /etc/default/grub; else echo "$1=\"$2\"" >> /etc/default/grub; fi; }
set_key GRUB_THEME "$DEST/theme.txt"
set_key GRUB_GFXMODE "1920x1080,auto"
grub-mkconfig -o "$CFG"
N=$(grep -cE '^(menuentry|submenu) ' "$CFG" || true)
sed -i -E "/width of the static bottom bar/,/static_bar\.png/ s|^(\ttop = 40%\+)[0-9]+$|\1$(( 72 * N + 26 ))|" "$DEST/theme.txt"
echo "Minegrub installiert ($N Eintraege). Rueckgaengig: sudo cp /etc/default/grub.vor-minegrub /etc/default/grub && sudo grub-mkconfig -o $CFG"
ROOT
    fi
else
    echo "uebersprungen (mit --grub einschalten)"
fi

echo
echo "Fertig. Alte Dateien liegen in $BACKUP."
echo "Ab- und wieder anmelden (oder neu starten), damit Hyprland alles neu laedt."
