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

`work/` und `out/` sind Zwischenstand und Ergebnis. Erwartbar sind mehrere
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
