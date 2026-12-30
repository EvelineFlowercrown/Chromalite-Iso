# Startfarben und XDG-Ordner im Livesystem

Zwei Dinge, die dotman auf dem Zielsystem ueber `seed` und `script` erledigt,
fehlten bis M0 ebenfalls im Livesystem: die Startfarben fuer Programme, die
normalerweise von Matugen geschrieben werden, und die XDG-Ordnerdateien. Der
ISO-Build fuehrt keine Modulskripte aus, deshalb muessen diese Dateien als
Teil des Skel-Overlays existieren.

## Matugen-Startfarben

Matugen schreibt beim ersten Farblauf erzeugte Dateien nach
`~/.config/matugen/generated/` und verlinkt sie in die config-Ordner der
Programme. In `chromalite-public` sind die Standardfarben eingecheckt; bisher
fehlten dort `chromashell-colors.js`, `chromafetch-colors.json` und
`chromacon-colors.json`. Ausserdem stammten die uebrigen eingecheckten
Dateien von einem aelteren Schema. Sie wurden deshalb alle mit dem
Standard-Wallpaper `basic.png` und den Parametern aus `apply-colors.sh`
(`--type scheme-content --source-color-index 0 --mode dark`) neu erzeugt:

```sh
matugen image modules/chromalite/.config/chromalite/wallpaper/basic.png \
	--type scheme-content --source-color-index 0 --mode dark
```

Das lief mit einer Temporaeren Matugen-Konfiguration ohne `post_hook`, damit
waehrend der Erzeugung keine laufenden Programme neu gestartet werden. Die
18 Dateien liegen in
`chromalite-public/modules/matugen/.config/matugen/generated/` und werden
vom Dotfiles-Sync in das Skel kopiert.

Das Skel-Overlay markiert die drei fehlenden Ziele als relative Symlinks auf
die generierten Dateien:

- `.config/chromashell/Colors.js -> ../matugen/generated/chromashell-colors.js`
- `.config/chromafetch/colors.json -> ../matugen/generated/chromafetch-colors.json`
- `.config/chromacon/colors.json -> ../matugen/generated/chromacon-colors.json`

Die uebrigen Verknuepfungen (GTK, Kitty, Rofi, Mako, Waybar, btop, Yazi,
Kvantum, chroma-md, wlogout) gab es schon. Sobald im Livesystem ein
Wallpaper-Wechsel `apply-colors.sh` startet, ueberschreibt Matugen die
generierten Dateien und die Symlinks zeigen automatisch auf die neuen Farben.

## XDG-Ordner

Das Modul `xdg-dirs` hat kein `stow`; seine Dateien kamen deshalb nie ins
Skel. Das Overlay kopiert jetzt:

- `.config/user-dirs.conf` aus dem Modul (setzt `enabled=False`, damit der
  systemd-Dienst `xdg-user-dirs.service` die Zuordnung nicht bei jedem Login
  neu schreibt),
- `.config/user-dirs.dirs` als englische Vorlage aus
  `templates/user-dirs.dirs.en` (das Live-System laeuft mit `en_US.UTF-8`).
  Im installierten Zielsystem waehlt `setup-xdg-dirs.sh` im Calamares-Post
  anhand von `/etc/locale.conf` die deutsche oder englische Vorlage und legt
  die entsprechenden Ordner samt Wallpaper-Symlink an (siehe `docs/27`).

Weil ohne `xdg-user-dirs.service` auch niemand die Ordner anlegt, bringt das
Overlay die Verzeichnisse mit einer `.gitkeep`-Datei mit: `Desktop`,
`Documents`, `Downloads`, `Music`, `Pictures`, `Projects`, `Public`,
`Templates`, `Videos` sowie die ChromaLite-Erweiterungen `mnt`, `VMs`,
`Scripts` und `.local/share/chromalite/vault`.

Pruefen im Gast:

```sh
tools/ssh-guest.sh 'cat ~/.config/user-dirs.dirs; ls -d ~/Desktop ~/Documents ~/mnt ~/VMs ~/Scripts ~/.local/share/chromalite/vault; readlink ~/.config/chromashell/Colors.js ~/.config/chromafetch/colors.json ~/.config/chromacon/colors.json'
```
