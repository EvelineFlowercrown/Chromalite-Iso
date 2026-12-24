# Locale, rofi und ALT+Space

In `/etc/locale.conf` der Live-ISO steht `LANG=en_US.UTF-8`, aber das reicht nicht: Die glibc bringt Locales nicht fertig kompiliert mit. `/etc/locale.gen` stammt aus dem glibc-Paket und hat alle Zeilen auskommentiert, und `locale-gen` läuft in einem archiso-Build nirgends von selbst. Im Livesystem zeigte `locale -a` deshalb nur `C`, `C.utf8` und `POSIX`, und `locale` meldete Fehler für `en_US.UTF-8`. rofi prüft beim Start die Locale und bricht mit einer Meldung wie „Failed to set locale“ ab, bevor überhaupt ein Fenster erscheint. Deshalb war auch `ALT + SPACE` wirkungslos: Der Hyprland-Bind in `keybinds.lua` startet `rofi -show drun`, und der Prozess beendete sich sofort wieder. `SUPER + SPACE` mit Chromashell war nicht betroffen, weil die Shell die Locale anders behandelt.

Die ISO bringt jetzt eine eigene `/etc/locale.gen` mit der Zeile `en_US.UTF-8 UTF-8` mit. Dazu kommt `archiso/airootfs/root/customize_airootfs.sh`: mkarchiso führt dieses Skript im Chroot nach der Paketinstallation aus, darin ruft `locale-gen` die Locale-Archive-Datei `/usr/lib/locale/locale-archive` erzeugen. archiso markiert `customize_airootfs.sh` als deprecated und gibt beim Build eine Warnung aus; solange das Skript unterstützt wird, ist es der einfachste Platz für den Schritt. Sollte archiso es später entfernen, muss `locale-gen` alternativ in `tools/build-iso.sh` in einer Chroot-Phase vor dem Squashfs-Bau laufen.

Kontrollieren nach einem neuen Boot:

```
tools/ssh-guest.sh 'locale -a | grep -i en_US; locale; WAYLAND_DISPLAY=wayland-1 XDG_RUNTIME_DIR=/run/user/1000 timeout 2 rofi -show drun; echo rc=$?'
```

`locale -a` muss `en_US.utf8` zeigen, und rofi darf nicht mehr sofort mit einem Locale-Fehler enden; `timeout` beendet es dann nach zwei Sekunden mit Status 124. Im laufenden Livesystem ohne Neubau ließe sich das zum Testen mit `sudo locale-gen` nachholen, dauerhaft steckt es aber erst mit dem nächsten ISO-Build (nach `locale.gen` und `customize_airootfs.sh`) drin:

```
tools/build-iso.sh --no-repo
```
