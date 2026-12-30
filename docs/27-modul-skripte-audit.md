# Audit: Dotfiles-Modul-Skripte vs. Offline-ISO

Stand: 2026-12-30

Der Offline-Installer entpackt das Live-Rootfs und kopiert `/etc/skel`; er
fuehrt die `script:`- und `seed:`-Bloecke der `module.yaml`-Dateien aus
`chromalite-public` **nicht** aus. Diese laufen nur bei `dotman`/
`chromaupdater`-Installationen. Dieses Dokument prueft alle Module mit
Skript oder Seed darauf, ob ihre Wirkung in der ISO abgebildet ist.

## Gefundene und behobene Luecken

| Modul | Wirkung im dotman-Lauf | ISO-Behandlung |
| --- | --- | --- |
| `applications` | `update-desktop-database`, `xdg-mime default` fuer Markdown/CSV/TSV/DIF/JSON/XML | `skel-overlay/.config/mimeapps.list` + `update-desktop-database` in `shellprocess-post.conf`; `desktop-file-utils` in `packages.base` (`f6f54f8`) |
| `pinta` | setzt Pinta fuer PNG/JPEG/BMP/GIF/TIFF/WebP/TGA/ICO/ORA als Standard | dieselben Eintraege in `skel-overlay/.config/mimeapps.list` ergaenzt (`pinta`-Paket ist in der ISO) |
| `vault` | legt `vault/{encrypted,plain}`, `~/Vault.desktop` und `~/.local/share/applications/vault.desktop` an | `apply-personalization.sh` legt Verzeichnisse (encrypted 0700) und beide Launcher mit `Exec=$HOME/.local/bin/chromalite-vault` an; `update-desktop-database` laeuft danach |
| `xdg-dirs` | schreibt je nach Locale `user-dirs.dirs.de` oder `.en`, legt alle XDG-Ordner an | `setup-xdg-dirs.sh` im Ziel-Post waehlt `de`/`en` aus `/etc/locale.conf` (oder `CHROMALITE_XDG_LANG`), installiert die passende Vorlage aus `/usr/share/chromalite/xdg-dirs/` (von `sync-dotfiles.py` aus `chromalite-public` kopiert), legt alle Ordner an und zeigt die Wallpaper-Symlinks auf `Bilder/Wallpapers` bzw. `Pictures/Wallpapers`; englische Platzhalter werden bei `de` entfernt |

## Weitere Module (geprueft, kein Handlungsbedarf)

| Modul | Skript/Seed | Warum in der ISO abgedeckt |
| --- | --- | --- |
| `chroma-md` | `install-chroma-md.sh` (cargo/Binary, `cat-md`-Symlink, Marp/Chrome) | Systempaket `chroma-md` liefert Binary + `cat-md`; Marp/Node ist bewusst nicht Teil der ISO (Design-Entscheidung) |
| `chromacon` | `cargo install` nach `~/.local/bin`, wenn `chromacon` fehlt | Systempaket liefert `/usr/bin/chromacon`; Skript waere No-op |
| `chromafetch` | analog `chromacon` | Systempaket liefert `/usr/bin/chromafetch` |
| `chromalite` | Wallpaper-Ordner/-Datei, Matugen-Initialisierung, optional Codon | `skel-overlay` liefert Wallpaper-Symlink, `basic.png` und `matugen/generated/*`; `gtk-4.0/gtk.css` existiert, Skript wuerde ueberspringen |
| `chromashell` | baut `~/.local/bin/chrom*`, hyprbars, `launch.sh` | Systempaket `chromashell` + `chromashell-hyprbars` liefern `/usr/bin/*` und `/usr/lib/hyprland/plugins/hyprbars.so`; Autostart/Keybinds nutzen `chromactl` aus PATH |
| `chromaupdater` | Selbst-Update per `makepkg` | In der ISO absichtlich nicht aktiv (kein `base-devel`/Rust im Basissystem); Paket kommt aus `[chromalite]` |
| `chromawiki`, `yt-dlp` | `update-desktop-database` | erledigt jetzt der zentrale Aufruf in `shellprocess-post.conf` |
| `hypr` | `hyprctl reload`; Seeds `appearance.lua`/`monitors.lua` | beim Offline-Install laeuft kein Hyprland; Seeds sind ueber Stow im Skel (geprueft) |
| `librewolf-policies` | `install.sh` (Policy-Merge) | Paket `chromalite-librewolf-policies` liefert `/etc/librewolf/policies/policies.json` |
| `limine` | Theme in `$ESP/limine.conf` | ISO nutzt GRUB; Limine-Skript waere No-op |
| `matugen` | Seed `generated/` | im Skel vorhanden (Stow) |
| `plymouth` | Theme-Installation + `mkinitcpio -P` | Theme liegt in `archiso/airootfs/usr/share/plymouth`, initramfs wird bei Build/Install erzeugt |
| `system` | GSettings, Bibata, SilentSDDM | dconf-Datenbank via Paket `chromalite-settings`, `bibata-cursor-theme` + Themes/Setup-Skript in `archiso`, SilentSDDM in `archiso/airootfs/usr/share/sddm/themes/silent` |
| `waypaper` | erstellt `Pictures/Wallpapers` + Symlink `~/.local/share/chromalite/wallpapers` | `skel-overlay` enthaelt Symlink, `Pictures/Wallpapers/basic.png` und Waypaper-Config |

## Stand

Alle Module mit Skript oder Seed sind jetzt in der ISO abgebildet. Die
XDG-Ordner werden im Ziel-Post passend zur Installer-Sprache lokalisiert
(`setup-xdg-dirs.sh`); bei `de` entstehen `Dokumente`, `Musik`, `Bilder`,
`Projekte`, `Vorlagen`, `Öffentlich` und der Wallpaper-Symlink zeigt auf
`Bilder/Wallpapers`, bei `en` bleibt es bei `Documents`, `Music`, `Pictures`
usw. Mit `xdg-mime`/Temp-Home fuer beide Sprachen getestet.
