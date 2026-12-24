# Dateirechte im airootfs

Beim Test des Wallpapers fiel auf, dass `restore-wallpaper.sh` im Gast nicht
ausführbar war (`Permission denied`). Im Profil und im generierten skel hat
das Skript `755`, im fertigen Live-System aber `644`.

## Ursache

`mkarchiso` kopiert das Profil-Verzeichnis `archiso/airootfs` mit

```
cp -af --no-preserve=ownership,mode -- airootfs/. <root>
```

Es übernimmt also Besitzer und Rechte der Dateien absichtlich nicht. Danach
setzt es nur die Rechte, die in `profiledef.sh` unter `file_permissions`
stehen. Alles andere landet mit den Standardrechten der Kopie (Dateien `644`,
Verzeichnisse `755`) im Image. Im Live-System waren dadurch alle Skripte der
Dotfiles nicht ausführbar: Wallpaper-Restore, Farbwechsel, Matugen-Hooks,
die Nemo-Aktionen und die Werkzeuge in `~/.local/bin`.

## Lösung

`archiso/profiledef.sh` bekommt für jedes Verzeichnis mit ausführbaren
Skripten einen `file_permissions`-Eintrag mit `755`. Ein Eintrag mit
abschließendem `/` steht für ein Verzeichnis und wird von `mkarchiso`
rekursiv gesetzt. Betroffen sind:

- `/etc/skel/.config/chromalite/scripts/`
- `/etc/skel/.config/chromashell/`
- `/etc/skel/.config/matugen/scripts/`
- `/etc/skel/.config/rofi/scripts/`
- `/etc/skel/.local/bin/`
- `/etc/skel/.local/share/nemo/actions/`

Kommt im skel ein neues Verzeichnis mit ausführbaren Dateien hinzu, muss dort
ein Eintrag ergänzt werden. Eine Datei, die nur als Konfiguration dient,
sollte in keinem solchen Verzeichnis liegen.

Prüfen im gebooteten System:

```
tools/ssh-guest.sh 'ls -l ~/.config/chromalite/scripts/restore-wallpaper.sh ~/.local/bin/wiki-view'
```

Beide Dateien müssen `-rwxr-xr-x` zeigen, nicht `-rw-r--r--`.
