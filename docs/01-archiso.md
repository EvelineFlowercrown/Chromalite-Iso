# archiso: wie aus einem Profil eine ISO wird

archiso ist das Werkzeug, mit dem Arch Linux seine Installations-ISO baut.
Das Skript `mkarchiso` liest ein Profilverzeichnis und erzeugt daraus ein
bootbares Abbild. CachyOS benutzt dasselbe Werkzeug; deshalb ist unser Profil
ein Abkömmling davon.

## Was mkarchiso tut

1. Es installiert die Pakete aus `packages.x86_64` mit `pacstrap` in ein
   temporäres Wurzelverzeichnis (`work/x86_64/airootfs`). Dafür gilt die
   `pacman.conf`, die in `profiledef.sh` steht.
2. Es kopiert `airootfs/` deckungsgleich in dieses Wurzelverzeichnis. Alles,
   was dort liegt, landet also mit demselben Pfad im Live-System.
3. Es kopiert `/etc/skel` in die Home-Verzeichnisse aller Benutzer, die in
   `airootfs/etc/passwd` stehen (bei uns `liveuser`).
4. Es packt das Wurzelverzeichnis in ein Squashfs-Abbild. Das ist das
   schreibgeschützte Dateisystem, das später im Betrieb als Unterlage dient;
   Änderungen landen in einer Overlay-Schicht im RAM.
5. Es baut die Bootmedien: für BIOS ein Syslinux-Menü, für UEFI ein
   GRUB-Menü, jeweils mit Kernel und Initramfs aus dem Abbild.
6. Es packt alles in eine ISO-Datei nach `out/`.

## Die Teile des Profils

| Pfad | Aufgabe |
|------|---------|
| `profiledef.sh` | Name, Label, Version, Bootmodi, Squashfs-Kompression, Dateirechte |
| `packages.x86_64` | die Paketliste, wird generiert (siehe `03-paketliste.md`) |
| `pacman.conf` | Repos für Build und Live-System |
| `airootfs/` | Dateien des Live-Systems, 1:1 übernommen |
| `grub/`, `syslinux/` | Bootmenüs; `%INSTALL_DIR%`, `%ARCH%` und `%ARCHISO_UUID%` ersetzt mkarchiso |
| `skel-overlay/` | Dateien, die die Dotfiles im skel überschreiben (z. B. `.zprofile`) |

`bootmodes` steht auf `bios.syslinux` und `uefi.grub`. Damit bootet die ISO
auf alten BIOS-Rechnern und auf UEFI; Secure Boot ist in M0 aus.

## Squashfs-Kompression

`airootfs_image_tool_options` nutzt im Dev-Betrieb zstd mit Stufe 15. xz
braucht deutlich länger und liefert nur eine etwas kleinere ISO; für ein
Release lohnt sich der Wechsel, beim Debuggen nicht. Die Werte sind
Kommandozeilenargumente von `mksquashfs`, nicht von mkarchiso.

## Was das Profil nicht ist

Ein Profil ist kein Installer. Die ISO startet ein System, das im RAM lebt;
Festplatten beschreibt in M0 niemand. Pakete, Calamares und die
First-Boot-Einrichtung kommen in späteren Meilensteinen dazu.
