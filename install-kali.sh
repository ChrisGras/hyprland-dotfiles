#!/usr/bin/env bash
# Installiert Christians Hyprland-Setup auf Kali Linux (apt).
#
# Der offizielle ML4W-Installer haelt Kali fuer Ubuntu und bindet Ubuntu-PPAs ein,
# das wuerde Kali beschaedigen. Dieses Skript macht dieselben Schritte wie ML4Ws
# Ubuntu-Weg, nimmt aber nur Pakete aus den Kali-Quellen und baut den Rest selbst.
#
#   ./install-kali.sh
#
# Als normaler Benutzer starten, nicht mit sudo. Dauert beim ersten Mal ein Weilchen
# (matugen, awww und swayosd werden aus dem Quellcode gebaut).
set -euo pipefail

REPO="$(cd -- "$(dirname "$0")" && pwd -P)"
DOT="$HOME/.mydotfiles/com.ml4w.dotfiles.stable"
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP="$HOME/.dotfiles-backup/$STAMP"
export PATH="$HOME/.local/bin:$HOME/.cargo/bin:$PATH"

step() { printf '\n\033[1;36m== %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33m!! %s\033[0m\n' "$*"; }
FAILED=()
try() {  # try NAME BEFEHL...  -> Fehler werden gesammelt statt abzubrechen
    local name=$1; shift
    if ! "$@"; then warn "$name fehlgeschlagen, mache weiter."; FAILED+=("$name"); fi
}

[[ $(id -u) -ne 0 ]] || { echo "Nicht mit sudo starten, sondern als dein Benutzer: ./install-kali.sh"; exit 1; }
command -v apt-get >/dev/null || { echo "apt fehlt, das ist kein Kali/Debian. Auf Arch: ./install.sh"; exit 1; }
. /etc/os-release
if [[ ${ID:-} != kali ]]; then
    warn "Das ist nicht Kali (ID=${ID:-?}). Getestet ist nur der Gedanke an Kali."
    read -rp "Trotzdem weiter? [j/N] " a; [[ $a == [jJ] ]] || exit 1
fi
if grep -rqs "ppa.launchpad" /etc/apt/sources.list /etc/apt/sources.list.d; then
    warn "Es sind Ubuntu-PPAs eingetragen (vielleicht vom ML4W-Installer). Die solltest du entfernen."
fi

TMP=$(mktemp -d -t hypr-kali-XXXXXX)
trap 'rm -rf "$TMP"' EXIT
sudo -v

# ---------------------------------------------------------------- 1. Pakete
step "1/7 Pakete aus den Kali-Quellen"
mapfile -t PKGS < <(sed -E 's/#.*//; s/[[:space:]]+//g; /^$/d' "$REPO/packages-kali.txt")
sudo apt-get update
sudo apt-get install -y "${PKGS[@]}"
sudo systemctl enable --now bluetooth.service 2>/dev/null || true
xdg-user-dirs-update || true

# ---------------------------------------------------------------- 2. Selbst bauen
step "2/7 matugen, awww, grimblast, swayosd bauen"
if ! command -v matugen >/dev/null; then
    try matugen cargo install matugen --locked
fi
if [[ ! -x /usr/local/bin/awww || ! -x /usr/local/bin/awww-daemon ]]; then
    try awww bash -c 'cargo install --git https://codeberg.org/LGFae/awww --tag v0.12.1 awww awww-daemon --locked \
        && sudo install -m755 "$HOME/.cargo/bin/awww" "$HOME/.cargo/bin/awww-daemon" /usr/local/bin/'
fi
if ! command -v grimblast >/dev/null; then
    try grimblast bash -c 'git clone -q --depth=1 https://github.com/hyprwm/contrib.git "$1/contrib" \
        && make -C "$1/contrib/grimblast" && sudo make -C "$1/contrib/grimblast" install' _ "$TMP"
fi
if ! command -v swayosd-server >/dev/null; then
    # Optional: ohne swayosd regeln die F-Tasten trotzdem, nur ohne Anzeige
    try swayosd bash -c 'git clone -q --depth=1 https://github.com/ErikReider/SwayOSD.git "$1/swayosd" \
        && meson setup "$1/swayosd/build" "$1/swayosd" --prefix=/usr/local --buildtype=release \
        && ninja -C "$1/swayosd/build" && sudo ninja -C "$1/swayosd/build" install' _ "$TMP"
fi

# ---------------------------------------------------------------- 3. ML4W-Bausteine
step "3/7 ML4W-Bausteine (Dock, Walker, Power-Menue, Settings, Overview, Oh My Posh)"
fetch() { curl -fsSL --retry 3 "$1"; }
try oh-my-posh bash -c "$(fetch https://ohmyposh.dev/install.sh)" _ -d "$HOME/.local/bin"
try ml4w-settings bash -c 'git clone -q --depth=1 https://github.com/mylinuxforwork/ml4w-dotfiles-settings.git "$1/settings" && make -C "$1/settings" install' _ "$TMP"
for name in ml4w-quickshell-overview ml4w-dock ml4w-powermenu; do
    try "$name" bash -c "$(fetch "https://raw.githubusercontent.com/mylinuxforwork/$name/main/install.sh")"
done
# Walkers Installer kennt nur Arch/Fedora/openSUSE/Ubuntu und bricht bei Kali mit
# "Unsupported distribution" ab. Seine Pakete stehen in packages-kali.txt, darum --no-deps.
try ml4w-walker bash -c "$(fetch https://raw.githubusercontent.com/mylinuxforwork/ml4w-walker/main/install.sh)" _ --no-deps
command -v ml4w-walker >/dev/null && try walker-clipboard ml4w-walker add clipboard --no-deps
try hypr-app-switcher bash -c "$(fetch https://raw.githubusercontent.com/anshifmonz/hypr-app-switcher/main/install.sh)"
try pywalfox bash -c 'pipx install pywalfox || pipx upgrade pywalfox'

# ---------------------------------------------------------------- 4. Schriften, Icons, Cursor
step "4/7 Schriften, Icons, Mauszeiger"
fonts() {
    git clone -q --depth=1 --filter=blob:none --sparse https://github.com/mylinuxforwork/dotfiles.git "$TMP/ml4w"
    git -C "$TMP/ml4w" sparse-checkout set setup/fonts
    sudo cp -rf "$TMP"/ml4w/setup/fonts/{FiraCode,Fira_Sans,Material-Icons} /usr/share/fonts/
}
try ml4w-fonts fonts
fontzip() {  # fontzip URL MUSTER ZIEL
    [[ -d $3 ]] && return 0
    rm -rf "$TMP/fz"; mkdir -p "$TMP/fz"
    curl -fsSL --retry 3 -o "$TMP/fz/f.zip" "$1" && unzip -q "$TMP/fz/f.zip" -d "$TMP/fz/x"
    shopt -s nullglob globstar; local files=("$TMP"/fz/x/$2); shopt -u globstar
    (( ${#files[@]} )) && sudo mkdir -p "$3" && sudo cp "${files[@]}" "$3/"
}
try jetbrains-nerd fontzip https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.zip '*.ttf' /usr/share/fonts/JetBrainsMonoNerd
try font-awesome-7 fontzip https://github.com/FortAwesome/Font-Awesome/releases/download/7.3.0/fontawesome-free-7.3.0-desktop.zip '**/otfs/*.otf' /usr/share/fonts/font-awesome-7
sudo fc-cache -f >/dev/null
icons() {
    mkdir -p "$HOME/.local/share/icons"
    git clone -q --depth=1 https://github.com/bikass/kora.git "$TMP/kora"
    cp -rf "$TMP"/kora/{kora,kora-pgrey} "$HOME/.local/share/icons/"
}
[[ -d $HOME/.local/share/icons/kora ]] || try kora-icons icons
cursors() {
    local u=https://github.com/ful1e5/Bibata_Cursor/releases/download/v2.0.7
    for c in Amber Classic Ice; do
        curl -fsSL --retry 3 "$u/Bibata-Modern-$c.tar.xz" | tar -xJ -C "$HOME/.local/share/icons/"
    done
}
[[ -d $HOME/.local/share/icons/Bibata-Modern-Classic ]] || try bibata-cursor cursors

# ---------------------------------------------------------------- 5. Dienste wie bei ML4W/Ubuntu
step "5/7 Benutzerdienste"
for svc in waybar.service hypridle.service hyprsunset.service; do
    systemctl --user list-unit-files "$svc" &>/dev/null && systemctl --user mask "$svc" 2>/dev/null || true
done
systemctl --user unmask swaync.service 2>/dev/null || true
mkdir -p "$HOME/.config/systemd/user/hyprpolkitagent.service.d"
printf '[Unit]\nConditionEnvironment=XDG_CURRENT_DESKTOP=Hyprland\n' \
    > "$HOME/.config/systemd/user/hyprpolkitagent.service.d/hyprland-only.conf"

# ---------------------------------------------------------------- 6+7. Dotfiles und Skripte
source "$REPO/lib/deploy.sh"
step "6/7"; deploy_dotfiles
touch "$HOME/.config/ml4w/.swaync-dbus-activated"   # Marker fuer autostart (wie ML4W/Ubuntu)
step "7/7"; deploy_home

echo
if (( ${#FAILED[@]} )); then
    warn "Nicht geklappt: ${FAILED[*]}"
    echo "Das Setup laeuft trotzdem, nur diese Teile fehlen. Skript einfach nochmal starten probiert es erneut."
fi
echo "Fertig. Alte Dateien liegen in $BACKUP."
echo "Abmelden, im Kali-Login (LightDM) oben rechts die Sitzung 'Hyprland' waehlen und anmelden."
