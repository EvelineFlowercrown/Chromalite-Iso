# Nemo-Ordnerfarben und Standardbrowser im Livesystem

## Gefärbte Papirus-Ordner

chromacon färbt die Papirus-Ordnersymbole aus den Material-Rollen der aktuellen Palette. Es schreibt dafür Dateien wie `folder-chroma.svg` in das aktive Icon-Theme und sucht das Theme in `~/.local/share/icons`, `~/.icons` und `/usr/share/icons`, in dieser Reihenfolge. Im Livesystem liegt `Papirus-Dark` nur unter `/usr/share/icons` und gehört root; chromacon lief beim ersten Login über den Matugen-Post-Hook, konnte dort aber nichts schreiben und meldete im Log `/tmp/matugen-chromacon.log` `Recolor fehlgeschlagen: Permission denied`.

Die Lösung ist eine benutzereigene Kopie im Home, die GTK vor dem Systemverzeichnis findet. Wichtig ist, dass `Papirus-Dark` zahlreiche Größendateien per relativem Symlink auf `../Papirus/16x16` und ähnliche Pfade verweist. Kopiert man nur `Papirus-Dark`, zeigen die Symlinks auf ein fehlendes `~/.local/share/icons/Papirus`, chromacon findet dann nur einen Teil der Places-Ordner. Der Matugen-Post-Hook in `modules/matugen/.config/matugen/config.toml` kopiert deshalb beide Themen, `Papirus` und `Papirus-Dark`, einmalig nach `~/.local/share/icons/`, bevor `chromacon` läuft. Auf einem Rechner, der die Kopie schon hat, ist der Schritt ein No-op.

Der Post-Hook legt außerdem `~/.cache/wal` an, bevor er `colors.json` für pywalfox verlinkt; vorher erschien im Log `ln: failed to create symbolic link .../wal/colors.json`. Die Ordnerfarben aus dem ersten Lauf ohne Schreibrechte verschwinden damit; nach dem nächsten Login beziehungsweise Matugen-Lauf zeigt Nemo die eingefärbten Ordner.

Prüfen im Gast:

```
tools/ssh-guest.sh 'chromacon --check; tail -5 /tmp/matugen-chromacon.log; ls ~/.local/share/icons/Papirus-Dark/64x64/places/folder-chroma.svg'
```

## SUPER+W und Librewolf

Die Hyprland-Konfiguration lädt zuerst `source/default_apps.lua` mit den globalen Befehlen `terminal`, `browser`, `fileManager` und so weiter. `browser` stand dort auf `firefox`; die ISO installiert aber wie die Dotfiles-Module `librewolf`. Deshalb lief `SUPER + W` in ein Programm, das im Livesystem nicht existiert. Der Wert ist jetzt `librewolf`. `SUPER + W` führt weiterhin das `browser`-Variable aus `keybinds.lua` aus; wer Firefox möchte, kann das Paket `firefox` in `archiso/packages.base` aufnehmen und den Wert wieder ändern.

Prüfen:

```
tools/ssh-guest.sh 'grep "^browser" ~/.config/hypr/source/default_apps.lua; command -v librewolf'
```

Nach dem Update der Dotfiles im Skel reicht:

```
tools/build-iso.sh --no-repo
```
