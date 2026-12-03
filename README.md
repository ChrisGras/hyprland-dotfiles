# Hyprland-Dotfiles (ML4W + eigene Anpassungen)

> **Basiert auf [ML4W Dotfiles](https://github.com/mylinuxforwork/dotfiles)**
> von Stephan Raabe / [mylinuxforwork](https://github.com/mylinuxforwork)
> ([ml4w.com](https://ml4w.com)). Fast alles in `dotfiles/` stammt von dort,
> ich habe es nur angepasst. Lizenz: GPL-3.0, siehe [`LICENSE`](LICENSE).

Mein Hyprland-Setup vom Lenovo V14G (Arch), so verpackt, dass es auf einem
anderen Arch-Gerät genauso aussieht und sich genauso bedient.

## Was drin ist

| Ordner | Inhalt |
|---|---|
| `dotfiles/` | Kompletter ML4W-Dotfiles-Stand (`~/.mydotfiles/com.ml4w.dotfiles.stable`): Hyprland (Lua-Config, `custom.lua` mit eigenen Tasten), Waybar (binnewbs-Theme), Rofi, Kitty, Quickshell-Dock, SwayNC, Shells. Wallpaper: nur Fuji (als `default.jpg`) |
| `home/` | Eigene Skripte in `~/.local/bin` (Screenshot ins Clipboard, Wallpaper-Ordner-Sync) und deren systemd-User-Dienst |
| `login/` | Login-Design für SDDM: Fuji (Auto) |
| `grub/` | Minecraft-GRUB-Theme ([Lxtharia/minegrub-theme](https://github.com/Lxtharia/minegrub-theme), MIT) |
| `packages.txt` | Pakete, die über ML4W hinaus gebraucht werden |

## Installation auf einem neuen Gerät

Voraussetzung: frisches Arch (archinstall, Profil *Minimal*, NetworkManager,
pipewire, Benutzer mit sudo, Zusatzpakete `git curl`).

```bash
git clone https://github.com/ChrisGras/hyprland-dotfiles.git ~/hyprland-dotfiles
cd ~/hyprland-dotfiles
./install.sh
```

Das Skript:

1. installiert ML4W über den offiziellen Installer, falls es noch fehlt,
2. installiert die Zusatzpakete aus `packages.txt`,
3. spielt die Dotfiles ein und verlinkt sie nach `~/.config` (alte Dateien landen in `~/.dotfiles-backup/<Datum>`),
4. installiert die eigenen Skripte und Timer.

Optional danach:

```bash
./install.sh --login   # Login-Bildschirm im Fuji-Design
./install.sh --grub    # Minecraft-GRUB-Theme
```

Für `--login` muss zuerst das ML4W-SDDM-Theme da sein:
`ml4w` → Settings → Display Manager.

Danach ab- und wieder anmelden.

## Eigene Tastenkürzel

| Taste | Aktion |
|---|---|
| `Print` | Screenshot (Bereich) ins Clipboard |
| `Shift+Print` | Screenshot (ganzer Bildschirm) ins Clipboard |
| `Super+Shift+S` | Screenshot (Bereich) ins Clipboard |
| `Super+L` | Abmelden zum Login (Sperren: `Super+Ctrl+L`) |

## Nicht enthalten (gerätespezifisch oder privat)

- Monitor-Einstellungen hängen am Bildschirm, ggf. mit `nwg-displays` neu setzen
- Vault-Sync (rclone) und alles mit Zugangsdaten
- Eigenes GRUB-Bootmenü des V14G (Dual-Boot-Einträge)
- Programme wie Claude Desktop, Spotify, Helium (AUR, nach Bedarf mit `yay`)

## Credits

- [ML4W Dotfiles](https://github.com/mylinuxforwork/dotfiles) (GPL-3.0): Grundlage des ganzen Setups
- [SilentSDDM](https://github.com/uiriansan/SilentSDDM): Login-Theme, das ML4W mitbringt
- [minegrub-theme](https://github.com/Lxtharia/minegrub-theme) von Lxtharia (MIT): GRUB-Theme
- Waybar-Theme nach dem Vorbild von binnewbs
