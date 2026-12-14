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
sudo run_archiso -i out/chromalite-<Datum|string>.iso
```

`run_archiso` gehört zu archiso. Es startet die ISO mit 4 GB RAM, UEFI über
OVMF und einem virtuellen Grafikgerät. Für einen BIOS-Test:

```sh
sudo run_archiso -b -i out/chromalite-<Datum|string>.iso
```

Ohne Hardwarebeschleunigung ist die Hyprland-Session zäh; mit
`-enable-kvm` (macht `run_archiso` automatisch, wenn `/dev/kvm` da ist)
läuft es brauchbar.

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
