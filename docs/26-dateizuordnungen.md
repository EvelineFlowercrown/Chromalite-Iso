# Dateizuordnungen (MIME-Defaults)

Stand: 2026-12-30

## Problem

Nach der Offline-Installation waren `.md`-Dateien (und ebenso CSV/TSV/DIF/
JSON/XML) nicht standardmaessig mit `chroma-md` verknuepft. Der Doppelklick
oeffnete sie donc nicht mit `md-chroma-md.desktop`.

## Ursache

Die Zuordnung steht im Dotfiles-Modul `applications` (`chromalite-public`) im
`script:`-Block:

```
xdg-mime default md-chroma-md.desktop text/markdown
xdg-mime default md-chroma-md.desktop text/x-markdown
...
```

Diese Modul-Skripte laufen nur bei `dotman`/`chromaupdater`-Installationen.
Der Offline-Installer entpackt aber das Live-Rootfs und kopiert `/etc/skel`
ins Benutzerhome; er fuehrt keine Modul-Skripte aus. Deshalb fehlten im Ziel
sowohl `~/.config/mimeapps.list` als auch die mit
`update-desktop-database ~/.local/share/applications` erzeugte
`mimeinfo.cache`.

## Fix

1. `archiso/skel-overlay/.config/mimeapps.list` (wird von
   `tools/sync-dotfiles.py` zuletzt nach `/etc/skel` kopiert) enthaelt jetzt
   `[Default Applications]` mit denselben Eintraegen wie das Modul-Skript:
   Markdown, Tabellen (CSV/TSV/DIF) und Markup (JSON/JSONC/XML).
2. `shellprocess-post.conf` fuehrt nach dem Kopieren von `/etc/skel` im Ziel
   `update-desktop-database /home/${USER}/.local/share/applications` aus und
   erzeugt so die Anwendungsdatenbank fuer die lokalen `.desktop`-Dateien; das
   anschliessende `chown -R` uebernimmt die Datei fuer den Benutzer.
3. `desktop-file-utils` (liefert `update-desktop-database`) steht jetzt
   explizit in `archiso/packages.base`.
4. `customize_airootfs.sh` baut die Datenbank auch fuer `/home/liveuser`, falls
   das Home beim Build schon existiert.

Verifiziert mit `xdg-mime query default` gegen die Skel-Dateien:
`text/markdown` -> `md-chroma-md.desktop`, `text/csv` ->
`table-chroma-md.desktop`, `application/json` -> `markup-chroma-md.desktop`.

Hinweis: Auf einem bereits installierten System ohne neue ISO lassen sich die
Zuordnungen sofort nachziehen:

```
xdg-mime default md-chroma-md.desktop text/markdown
xdg-mime default md-chroma-md.desktop text/x-markdown
xdg-mime default table-chroma-md.desktop text/csv
xdg-mime default table-chroma-md.desktop text/tab-separated-values
xdg-mime default table-chroma-md.desktop application/x-dif
xdg-mime default markup-chroma-md.desktop application/json
xdg-mime default markup-chroma-md.desktop application/jsonc
xdg-mime default markup-chroma-md.desktop application/xml
xdg-mime default markup-chroma-md.desktop text/xml
update-desktop-database ~/.local/share/applications
```
