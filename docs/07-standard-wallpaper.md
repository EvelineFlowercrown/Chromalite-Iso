# Standard-Wallpaper im Livesystem

Im Live-System fehlte beim ersten Login das Hintergrundbild. Waypaper stand
zwar in der Konfiguration (`~/.config/waypaper/config.ini`) mit
`wallpaper = ~/.local/share/chromalite/wallpapers/basic.png`, aber diesen
Pfad gab es im Home von `liveuser` nicht.

## Was dotman macht und was im skel fehlt

In einem normal installierten ChromaLite erledigen zwei Modul-Skripte die
Wallpaper-Ablage. Das Modul `waypaper` legt `~/Pictures/Wallpapers` an und
verlinkt `~/.local/share/chromalite/wallpapers` dorthin. Das Modul
`chromalite` kopiert `basic.png` aus `~/.config/chromalite/wallpaper/` nach
`~/.local/share/chromalite/wallpapers/basic.png`, wenn die Datei fehlt.

Der ISO-Build übernimmt aber nur die Stow-Pfade der Module in
`archiso/airootfs/etc/skel`. Die `script:`-Blöcke aus `module.yaml` laufen
dabei nicht. Deshalb gibt es im Live-Home zwar die Konfiguration, aber weder
den Wallpaper-Ordner noch die Datei. Der Autostart-Ruf
`restore-wallpaper.sh` fand das Bild nicht und der Bildschirm blieb schwarz.

## Lösung im Overlay

`archiso/skel-overlay/` bildet dieselbe Ablage mit relativen Symlinks nach:

```
Pictures/Wallpapers/basic.png -> ../../.config/chromalite/wallpaper/basic.png
.local/share/chromalite/wallpapers -> ../../../Pictures/Wallpapers
```

Damit bleibt die eigentliche Bilddatei an einer Stelle im Dotfiles-Repo
(`modules/chromalite/.config/chromalite/wallpaper/basic.png`), die
Waypaper-Konfiguration stimmt unverändert, und neue Dateien unter
`~/Pictures/Wallpapers` erscheinen automatisch auch in Waypaper. Beide Pfade
sind relativ, weil `/etc/skel` nach `/home/liveuser` kopiert wird.

Prüfen lässt sich das im gebooteten System mit:

```
tools/ssh-guest.sh 'ls -l ~/Pictures/Wallpapers/basic.png ~/.local/share/chromalite/wallpapers; readlink -f ~/.local/share/chromalite/wallpapers/basic.png'
tools/ssh-guest.sh 'XDG_RUNTIME_DIR=/run/user/1000 WAYLAND_DISPLAY=wayland-1 ~/.config/chromalite/scripts/restore-wallpaper.sh; XDG_RUNTIME_DIR=/run/user/1000 WAYLAND_DISPLAY=wayland-1 awww query'
```

Die zweite Ausgabe muss `currently displaying: image: ...basic.png` enthalten.
