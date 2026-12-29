# CachyOS-Paketinstaller im ChromaLite-Look

Der CachyOS-Paketinstaller (`cachyos-packageinstaller`, Programm `cachyos-pi`)
ist Teil der ISO und des Zielsystems. Statt des mitgelieferten Classic-Themes
nutzt er ein eigenes Theme namens `ChromaLite`, das aus derselben
Matugen-Palette wie die Chromashell erzeugt wird.

## Aufbau

- `archiso/airootfs/usr/share/chromalite/pi/render-theme.py` liest
  `~/.config/chromashell/Colors.js` und schreibt daraus eine vollstaendige
  `theme.json` im Custom-Theme-Format von `cachyos-pi` (dunkle und helle
  Palette, Hero-Verlauf, Banner). Fehlt `Colors.js`, gilt die Palette von
  `basic.png` als Rueckfall.
- `archiso/airootfs/usr/bin/chromalite-package-installer` erzeugt das Theme
  bei jedem Start neu und startet dann `/usr/bin/cachyos-pi`. Die Datei ist
  eine echte Datei (kein Symlink), weil `cachyos-pi` Symlinks fuer Themes
  ablehnt.
- `archiso/skel-overlay/.config/CachyOS/cachyos-pi.conf` waehlt beim ersten
  Login `theme=user/chromalite`, `mode=dark` und einen transparenten
  Hintergrund (0.85), passend zu den Chromashell-Fenstern.
- `archiso/skel-overlay/.config/CachyOS/cachyos-pi/chromalite/` enthaelt das
  vorab erzeugte Theme und das ChromaLite-Logo (`banner.png`) fuer das
  Startbanner.
- `archiso/skel-overlay/.local/share/applications/cachyos-pi.desktop`
  ueberschreibt den System-Eintrag: Anzeigename `Package Installer` /
  `Paket-Installer`, Icon `system-software-install`, Start ueber den Wrapper.
- `archiso/packages.base` und `archiso/packages.x86_64` enthalten
  `cachyos-packageinstaller`; `archiso/profiledef.sh` setzt die
  Ausfuehrungsrechte fuer Wrapper und Theme-Verzeichnis.
- `packages/cachyos-packageinstaller/` baut denselben Upstream-Stand mit einem
  kleinen QML-Patch (`chromalite-branding.patch`): sichtbare Texte,
  Fenstertitel und Quellen-Abzeichen sagen ChromaLite statt CachyOS, die
  deutsche Uebersetzung ist angepasst. Das Paket liegt als `2.1.0-2` im
  lokalen Repo und gewinnt durch die Reihenfolge von `[chromalite]` gegen
  das CachyOS-Original.

## Verhalten

Das Theme folgt der aktuellen Matugen-Palette beim naechsten Start des
Installers; ein Wallpaper- oder Farbwechsel braucht also keinen Neubau der
ISO. Aenderungen an der Theme-Auswahl im Installer selbst bleiben erhalten
(`~/.config/CachyOS/cachyos-pi.conf` wird nur angelegt, wenn sie fehlt).

Die Konfiguration der Oberflaeche (Farben, Transparenz, Groesse) bleibt
Sache von `cachyos-pi`; der Wrapper erzeugt nur Theme-Datei und Banner und
ruft das unveraenderte Paket-Binary auf.

## Pruefung

- `python3 -m py_compile archiso/airootfs/usr/share/chromalite/pi/render-theme.py`
- `bash -n archiso/airootfs/usr/bin/chromalite-package-installer`
- `desktop-file-validate archiso/skel-overlay/.local/share/applications/cachyos-pi.desktop`
- Nach dem naechsten ISO-Build im Livesystem `Paket-Installer` bzw.
  `Paket-Installer` oeffnen: Farben muessen zur Chromashell-Palette passen
  (dunkles Rot/Rosa in der Grundpalette von `basic.png`), Fenster
  durchscheinend, Banner mit ChromaLite-Logo; im Installer unter
  Einstellungen muss das Theme `ChromaLite` aktiv sein.
