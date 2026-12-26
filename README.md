# ChromaLite ISO

archiso-Profil fuer die ChromaLite-Live-ISO. Stand: M0, also eine ISO, die in
eine Hyprland-Livesession bootet. Installer (Calamares) und eigene Pakete
folgen in M1/M2.

Aufbau und Hintergruende stehen in `docs/`:

- `docs/01-archiso.md` — was archiso macht und wie das Profil aufgebaut ist
- `docs/02-live-session.md` — Autologin, skel, uwsm und Hyprland-Start
- `docs/03-paketliste.md` — wie `packages.x86_64` entsteht
- `docs/04-bauen-und-testen.md` — Abhaengigkeiten, Build, QEMU-Test
- `docs/05-chromashell-als-paket.md` — Chromashell und hyprbars als Systempakete
- `docs/06-startmenue-freeze.md` — Haenger beim Startmenue und sein Fix
- `docs/07-standard-wallpaper.md` — Standard-Wallpaper im Skel
- `docs/08-dateirechte-im-airootfs.md` — warum Skripte 755 brauchen
- `docs/09-chromafetch-chromacon-chroma-md.md` — die drei Programme als Pakete
- `docs/10-startfarben-und-xdg-ordner.md` — Startfarben und Ordnerdateien im Skel
- `docs/11-gsettings-und-cursor.md` — GSettings-Systemdatenbank und Cursor-Paket
- `docs/12-chromaupdater.md` — chromaupdater als Systempaket
- `docs/13-aur-und-schwer-paketierbares.md` — AUR-Pakete, Repos und python-pywalfox
- `docs/14-icons-und-standardbrowser.md` — Papirus-Ordnerfarben und Librewolf als Default
- `docs/15-librewolf-addons.md` — DuckDuckGo-Start und automatische Addons per Policy
- `docs/16-locale-und-rofi.md` — Locale-Archiv im Livesystem und ALT+Space
- `docs/17-splash-branding.md` — Bootloader-Splash, Kernel-Cmdline und Plymouth
- `docs/18-installer-offline.md` — M2 Calamares-Offline-Installer (erster Stand)
- `docs/19-testplatte-und-theme.md` — QEMU-Testplatte und Calamares-Theming
- `docs/20-v2-basis-und-hardware-optimierung.md` — v2-Basis, Hardware-Optimierer und GRUB-Fix

Bauen:

```sh
tools/build-iso.sh
sudo run_archiso -i out/chromalite-*.iso
```

Die Dotfiles werden beim Build aus dem Schwester-Checkout
`../chromalite-public` kopiert. Liegt er woanders:

```sh
CHROMALITE_SRC=<Pfad-zum-Chromalite-Checkout|string> tools/build-iso.sh
```
