-- On-screen display for volume and brightness (SwayOSD)
hl.on("hyprland.start", function ()
    hl.exec_cmd("sh -c 'command -v swayosd-server >/dev/null && swayosd-server'")
end)

-- Dock (Quickshell) mit Blur wie die Waybar, damit beide gleich aussehen
hl.layer_rule({ match = { namespace = "quickshell" }, blur = true, ignore_alpha = 0.2 })

-- Screenshots direkt ins Clipboard: Print = Bereich, Shift+Print = ganzer Bildschirm
hl.bind("PRINT", hl.dsp.exec_cmd("~/.local/bin/screenshot-clip area"), { description = "Screenshot (Bereich) ins Clipboard" })
hl.bind("SHIFT + PRINT", hl.dsp.exec_cmd("~/.local/bin/screenshot-clip full"), { description = "Screenshot (ganzer Bildschirm) ins Clipboard" })
-- Die Print-Taste des ThinkPads sendet Super+Shift+S (Windows-Snipping-Kuerzel); das war der Scratchpad-Bind. Darum hier ersetzt.
hl.unbind("SUPER + SHIFT + S")
hl.bind("SUPER + SHIFT + S", hl.dsp.exec_cmd("~/.local/bin/screenshot-clip area"), { description = "Screenshot (Bereich) ins Clipboard" })

-- Super+L: abmelden und zurueck zum Login-Bildschirm (SDDM). Sperren bleibt auf Super+Ctrl+L.
hl.bind("SUPER + L", hl.dsp.exec_cmd("~/.config/ml4w/scripts/ml4w-power -e"), { description = "Abmelden zum Login-Bildschirm" })
