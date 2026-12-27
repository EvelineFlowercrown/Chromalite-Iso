# Installer: Design und Linux-Kenntnisse

Der Calamares-Installer fragt zwischen Tastatur und Festplattenauswahl zwei weitere Dinge ab: das gewuenschte Desktop-Design und die vorhandenen Linux-Kenntnisse. Beide Seiten nutzen das im CachyOS-Calamares enthaltene Modul `packagechooser` (nicht die QML-Variante `packagechooserq` oder `notesqml`: diese Module sind im Paket `cachyos-calamares` nicht enthalten). Die Konfigurationen stehen in `modules/packagechooser_design.conf` und `modules/packagechooser_experience.conf`, eingebunden in `settings.conf` als Instanzen `packagechooser@design` und `packagechooser@experience` mit `method: legacy`.

Die Auswahl landet im Global Storage von Calamares (`packagechooser_design`, `packagechooser_experience`) und wird von `shellprocess-post` an `scripts/apply-personalization.sh` im Zielsystem uebergeben.

Die drei Design-Optionen zeigen Vorschaubilder aus `branding/chromalite/images/screenshots/` (`chromalite.png`, `windows-like.png`, `custom.png`). Die Dateien werden im Branding-Verzeichnis relativ ueber `screenshot:` referenziert, weil Calamares relative Screenshot-Pfade gegen das Branding-Verzeichnis aufloest. Fuer die Linux-Kenntnisse sind noch keine eigenen Bilder hinterlegt.

## Design-Auswahl

- `chromalite`: die aktuellen Standardwerte. Keine Aenderung an `~/.config/chromashell/settings.json`; die Shell startet mit oberer Leiste, Tiling und dem bekannten Chromashell-Look.
- `windows`: schreibt `bar_position = bottom`, `windows_float = true` und `windows_bars = true` in `~/.config/chromashell/settings.json`. Die Chromashell-Aufgabenleiste sitzt unten, Fenster starten schwebend und bekommen Fensterleisten mit Minimieren/Maximieren/Schliessen. Vorhandene Schluessel der Datei bleiben erhalten.
- `custom`: laesst die Design-Einstellungen auf den ChromaLite-Standards und legt `~/.config/chromalite/custom-firstrun` an. `apply-personalization.sh` haengt an `~/.config/hypr/source/autostart.lua` einen einmaligen Startblock an, der nach dem ersten Login `chromashell-settings` oeffnet und den Merker danach entfernt. So laesst sich die Shell direkt beim ersten Start durchkonfigurieren.

## Linux-Kenntnisse

Die zweite Auswahl speichert eine von drei Stufen:

- `beginner`
- `intermediate`
- `advanced`

Die Stufe hat im Installer selbst noch keine Wirkung. Sie ist als stabile Grundlage fuer `chromashell welcome` und die spaetere integrierte Hilfs-KI gedacht: Texte, Erklaerungen und der Systemprompt des Assistenten koennen anhand dieser Stufe formuliert werden. Eine Aenderung in den Chromashell-Einstellungen sollte spaeter denselben Wert in `~/.config/chromalite/install-choices.json` aktualisieren.

## Gespeicherte Dateien

`~/.config/chromalite/install-choices.json` wird immer angelegt:

```
{
  "version": 1,
  "design": "windows",
  "linux_knowledge": "beginner"
}
```

Die Windows-Design-Wahl landet zusaetzlich in `~/.config/chromashell/settings.json`:

```
{
  "bar_position": "bottom",
  "windows_float": true,
  "windows_bars": true
}
```

`apply-personalization.sh` laeuft im Ziel-Chroot als root, ermittelt das Home ueber `getent passwd <user>`, prueft die uebergebenen Werte gegen die erlaubten Schluessel und setzt die Dateien mit `chown` auf den neuen Benutzer.

## Testen

Nach einem neuen ISO-Build erscheinen die Seiten im Installer zwischen Tastatur und Partitionierung. Fuer die Pruefung reichen drei Durchlaeufe mit jeweils frischer Testplatte (`tools/test-iso.sh --reset-disk`):

- `ChromaLite` + `Beginner`: nach der Installation existiert nur `install-choices.json`, `settings.json` fehlt.
- `Windows-like` + `Intermediate`: `bar_position` steht auf `bottom`, `windows_float` und `windows_bars` sind `true`; die Leiste sitzt nach dem ersten Login unten und Fenster haben Leisten.
- `Custom` + `Advanced`: nach dem ersten Login oeffnet sich einmal `chromashell-settings`; `custom-firstrun` ist danach verschwunden.

Die Seiten sind so aufgebaut, dass weitere Auswahlschritte spaeter einfach als weitere `packagechooser`-Instanz mit eigener `.conf` ergaenzt werden koennen.
