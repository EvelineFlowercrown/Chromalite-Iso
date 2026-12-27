# Installer: Design und Linux-Kenntnisse

Der Calamares-Installer hat einen eigenen Schritt `Design & experience` zwischen Tastatur und Festplattenauswahl. Die Seite wird als QML-Modul `notesqml@personalize` geladen (`settings.conf`, `modules/personalize.conf`) und nutzt die Branding-Datei `branding/chromalite/chromalite-personalize.qml`. Die Auswahl bleibt im Global Storage von Calamares (`chromalite_design`, `chromalite_knowledge`) und wird von `shellprocess-post` an das Skript `scripts/apply-personalization.sh` im Zielsystem uebergeben.

## Design-Auswahl

- `ChromaLite`: die aktuellen Standardwerte. Keine Aenderung an `~/.config/chromashell/settings.json`; die Shell startet mit oberer Leiste, Tiling und dem bekannten Chromashell-Look.
- `Windows-like`: schreibt `bar_position = bottom`, `windows_float = true` und `windows_bars = true` in `~/.config/chromashell/settings.json`. Die Chromashell-Aufgabenleiste sitzt unten, Fenster starten schwebend und bekommen Fensterleisten mit Minimieren/Maximieren/Schliessen. Vorhandene Schluessel der Datei bleiben erhalten.
- `Custom`: laesst die Design-Einstellungen auf den ChromaLite-Standards und legt `~/.config/chromalite/custom-firstrun` an. Der Installer haengt an `~/.config/hypr/source/autostart.lua` einen einmaligen Startblock an, der nach dem ersten Login `chromashell-settings` oeffnet und den Merker danach entfernt. So laesst sich die Shell direkt beim ersten Start durchkonfigurieren.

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

Nach einem neuen ISO-Build erscheint die Seite im Installer zwischen Tastatur und Partitionierung. Fuer die Pruefung reichen drei Durchlaeufe mit jeweils frischer Testplatte (`tools/test-iso.sh --reset-disk`):

- `ChromaLite` + `Beginner`: nach der Installation existiert nur `install-choices.json`, `settings.json` fehlt.
- `Windows-like` + `Intermediate`: `bar_position` steht auf `bottom`, `windows_float` und `windows_bars` sind `true`; die Leiste sitzt nach dem ersten Login unten und Fenster haben Leisten.
- `Custom` + `Advanced`: nach dem ersten Login oeffnet sich einmal `chromashell-settings`; `custom-firstrun` ist danach verschwunden.

Die Funktion ist auf der Installer-Seite so aufgebaut, dass weitere Auswahlschritte spaeter einfach als weitere `notesqml`-Instanz mit eigener QML-Datei ergaenzt werden koennen.
