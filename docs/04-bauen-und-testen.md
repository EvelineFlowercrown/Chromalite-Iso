# Bauen und testen

## Abhängigkeiten

mkarchiso braucht root, `pacstrap`, `mksquashfs` und `xorriso`. Auf dem
CachyOS-Host fehlt alles davon:

```sh
sudo pacman -S --needed archiso arch-install-scripts squashfs-tools libisoburn mtools dosfstools grub python-yaml
```

`mtools` und `dosfstools` schreiben das EFI-Image, `libisoburn` liefert
`xorriso` für den ISO-Mantel.

## Bauen

```sh
cd <Repo-Verzeichnis|string>
tools/build-iso.sh
```

Das Skript prüft die Werkzeuge, schreibt die Paketliste neu, kopiert die
Dotfiles nach `airootfs/etc/skel`, notiert Build-Zeitpunkt und Dotfiles-Commit
in `/etc/chromalite-release` und startet dann `sudo mkarchiso -v -w work -o
out archiso`. Beim zweiten Lauf ohne Synchronisation:

```sh
tools/build-iso.sh --no-sync
```

`work/` und `out/` sind Zwischenstand und Ergebnis. `build-iso.sh` löscht
`work/` vor jedem Lauf: mkarchiso setzt dort Marker-Dateien wie
`base._make_packages` und überspringt Schritte, die schon einen Marker haben.
Ein zweiter Build mit demselben `work/` würde deshalb sofort fertig melden
und die alte ISO stehen lassen. Erwartbar sind mehrere
GB Download beim ersten Lauf; die Dauer hängt von Leitung und CPU ab (auf
einem Ryzen-Desktop grob 10–30 Minuten, ungemessen).

## In QEMU testen

```sh
sudo pacman -S --needed qemu-desktop edk2-ovmf
tools/test-iso.sh
```

`tools/test-iso.sh` startet die zuletzt gebaute ISO in QEMU, ohne sudo.
Das ist wichtig: `run_archiso` selbst braucht keine root-Rechte, und als
root ist `XDG_RUNTIME_DIR` nicht gesetzt. QEMU bricht dann mit
`XDG_RUNTIME_DIR not set` ab, weil die Audio-Ausgabe über PipeWire läuft.
Ohne sudo funktionieren außerdem Fenster und Ton auf deinem Desktop.

`run_archiso` gehört zu archiso. Es startet die ISO mit 3 GB RAM, UEFI über
OVMF und einem virtuellen Grafikgerät. Für einen BIOS-Test:

```sh
tools/test-iso.sh --bios
```

Ohne Hardwarebeschleunigung ist die Hyprland-Session zäh; mit
`-enable-kvm` (macht `run_archiso` automatisch, wenn `/dev/kvm` da ist)
läuft es brauchbar.

Die ISO selbst gehört nach dem Build dir, weil `tools/build-iso.sh` am Ende
`work/` und `out/` zurückgibt. Das Kernel-Log landet im Terminal, aus dem du
das Skript startest; Strg+C beendet die VM.

Solange die VM läuft, kommst du mit `tools/ssh-guest.sh` hinein. `run_archiso`
hat den Host-Port 60022 auf Port 22 im Gast weitergeleitet; drinnen läuft
`sshd` mit Schlüsselanmeldung für `liveuser`, der Schlüssel steht in
`archiso/airootfs/home/liveuser/.ssh/authorized_keys`. Damit liest du Logs vom
Host aus, statt sie aus dem Fenster abzutippen, zum Beispiel:

```sh
tools/ssh-guest.sh 'cat "$XDG_RUNTIME_DIR"/hyprland/*/hyprland.log' | tail -50
```

Voraussetzung ist, dass NetworkManager im Gast eine Adresse bezogen hat;
QEMU liefert sie über sein User-Netz automatisch. Falls das nicht klappt,
bleibt die serielle Konsole: Sie hängt am Terminal von `tools/test-iso.sh`,
und `sudo sh -c 'cat <Datei|string> > /dev/ttyS0'` im Gast schreibt dorthin.

## Wenn der Build abbricht

Die häufigsten Fälle:

- `target not found: <Paket>` — Name in `packages.base` falsch oder Paket
  fehlt in den v3-Repos. Mit `pacman -Si <Paket|string>` gegenprüfen.
- Signaturfehler — `pacman-key` im Build-Chroot ist alt. `work/` löschen und
  neu bauen; der Keyring wird dann frisch installiert.
- Kein Platz — `work/` braucht während des Baus ein Vielfaches der
  ISO-Größe.
- Hängt bei „Copying /etc/skel“ — eine Datei im skel gehört root oder hat
  Rechte, die mkarchiso nicht kopieren kann. `tools/sync-dotfiles.py
  --clean` neu laufen lassen.

Im Live-System hilft bei Startproblemen tty2 (Strg+Alt+F2). Dort steht
`journalctl -b` bereit; ein `systemctl --user status` zeigt, ob uwsm die
Usersession aufgebaut hat.

## Pakete und lokales Repo (ab M1)

Ein voller Bau ruft zuerst `tools/build-local-repo.sh` auf und baut die
chromashell-Pakete aus `packages/` nach `repo/`. Mit `--no-repo` wird dieser
Schritt uebersprungen und das vorhandene `repo/` verwendet. Mit
`--no-sync` werden die Dotfiles nicht neu nach `archiso/airootfs/etc/skel`
kopiert. Fuer lokale Paketquellen siehe `docs/05-chromashell-als-paket.md`.
