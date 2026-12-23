# Vom Booten zur Hyprland-Session

Die ISO bootet in ein System ohne Display-Manager. Stattdessen startet der
Kernel mit `graphical.target`, systemd öffnet auf tty1 eine Konsole mit
automatischer Anmeldung, und die Login-Shell startet den Compositor.

## Die Kette

1. `getty@tty1.service` startet `agetty` mit `--autologin liveuser`. Die
   Erweiterung liegt als Drop-in in
   `airootfs/etc/systemd/system/getty@tty1.service.d/autologin.conf`.
2. `login` startet die Shell aus `/etc/passwd`, bei `liveuser` also
   `/bin/zsh`, als Login-Shell.
3. zsh liest `.zprofile`. Unsere Version startet nur auf `/dev/tty1` und nur
   ohne bestehende Anzeige den Compositor:
   `uwsm start hyprland.desktop`.
4. uwsm legt eine systemd-Usersession an (Session-Bus, `XDG_RUNTIME_DIR`,
   Zielunits) und startet darin Hyprland. Ohne uwsm fehlt der Session-Bus,
   und `systemctl --user` sowie Portal-Aktivierung funktionieren nicht.
5. Hyprland liest `~/.config/hypr/hyprland.lua` und lädt die Module aus
   `source/`. Der Autostart darin startet Wallpaper-Daemon, Doctor und Bar.

Schritt 3 und 4 sind in M0 noch nicht auf echter Hardware getestet. Wenn
uwsm fehlt, fällt `.zprofile` auf `exec Hyprland` zurück.

## Woher die Konfiguration kommt

dotman gibt es im Live-System nicht: es braucht Netz, sudo und stellt
Konfliktdialoge. Stattdessen füllt `tools/sync-dotfiles.py` das Verzeichnis
`airootfs/etc/skel` mit den Stow-Pfaden aller Module. mkarchiso kopiert
`/etc/skel` beim Bauen nach `/home/liveuser` und setzt die Besitzrechte.

Damit ist die Konfiguration eine Kopie, keine Verlinkung. Änderungen im
Live-System überleben den Neustart nicht, was für eine Live-ISO richtig ist.

## Was in M0 fehlt

Die Bar, das Startmenü und die Panels sind Chromashell-Programme. Sie liegen
heute nur als Quelltext vor und werden benutzerlokal gebaut. In M0 startet
Hyprland deshalb ohne Leiste; die Keybindings auf `chromactl` und
`launch.sh` laufen ins Leere. M1 paketiert Chromashell und nimmt es in die
Paketliste auf.

## Debuggen

Bleibt der Bildschirm schwarz, hilft ein Wechsel auf tty2 (Strg+Alt+F2) und
dort `journalctl -b -u getty@tty1` oder `journalctl --user -b`. Das
Bootmenü hat außerdem einen Eintrag mit `systemd.unit=multi-user.target`,
der ohne Compositor in eine Root-Shell bootet.

Am bequemsten geht es über SSH vom Host aus. Das Live-System startet `sshd`
und erlaubt `liveuser` die Anmeldung nur per Schlüssel. QEMU hat den
Host-Port 60022 an Port 22 im Gast weitergeleitet, also:

```sh
tools/ssh-guest.sh
```

Von dort liest du mit `cat "$XDG_RUNTIME_DIR"/hyprland/*/hyprland.log` das
Hyprland-Log, ohne etwas abschreiben zu müssen. Klappt SSH nicht, weil
Netzwerk oder sshd nicht laufen, gibt es die serielle Konsole als
Rückfallebene: Sie hängt am Terminal von `tools/test-iso.sh`, im Gast ist das
`/dev/ttyS0`. Ein `sudo sh -c 'cat <Datei|string> > /dev/ttyS0'` schreibt
jede Datei dorthin.
