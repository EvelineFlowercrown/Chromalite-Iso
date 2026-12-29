# GRUB- und SDDM-Theme im installierten System

Beide Themes stecken jetzt in der ISO und werden beim Offline-Installieren ins Zielsystem uebernommen. Die Dotfiles-Module aus `chromalite-public` installieren SilentSDDM normalerweise per `git clone` und `install.sh`; das ist offline nicht moeglich. Deshalb liegen die Theme-Dateien direkt im `airootfs`.

## SDDM mit SilentSDDM

Die Dateien liegen unter `/usr/share/sddm/themes/silent/` (Main.qml, components, icons, configs/default.conf, backgrounds, Lizenzen). Die Schriften RedHatDisplay/RedHatText/RedHatMono liegen unter `/usr/share/fonts/redhat` und `/usr/share/fonts/redhat-vf`. Fuer SilentSDDM sind zusaetzlich `qt6-svg`, `qt6-virtualkeyboard`, `qt6-multimedia-ffmpeg` und `qt6-imageformats` in `archiso/packages.base` aufgenommen.

`configs/default.conf` nutzt in LockScreen und LoginScreen `background = "current.jpg"`. Im Theme-Verzeichnis liegen `default.jpg`, `smoky.jpg` und `chromalite-default.jpg` (aus `basic.png` als 1920x1080-JPG erzeugt). Beim Installieren kopiert `scripts/setup-sddm-theme.sh` die Vorschau nach `~/.local/state/sddm/current.jpg`, legt `backgrounds/current.jpg` als Symlink dorthin an und traegt in `/etc/sddm.conf` ein:

- `[Theme] Current=silent`
- `[General] InputMethod=qtvirtualkeyboard`
- `[General] GreeterEnvironment=QML2_IMPORT_PATH=/usr/share/sddm/themes/silent/components/,QT_IM_MODULE=qtvirtualkeyboard`

Das Skript laeuft in `shellprocess-post.conf` nach dem Kopieren von `/etc/skel` und `chown` auf das Benutzerhome. Spaetere Wallpaperwechsel schreiben ueber `apply-colors.sh` weiterhin `~/.local/state/sddm/current.jpg`; der Symlink im Theme folgt dann automatisch.

## GRUB-Theme

Das Theme liegt unter `/usr/share/grub/themes/chromalite/` mit `theme.txt`, `background.png` (aus `archiso/grub/splash.png`), DejaVu-Schriften und den Starfield-Pixmaps fuer Menue, Auswahl, Scrollbar und Terminal. Die Farben sind ChromaLite-Cyan `#67e2d5` auf dunklem Hintergrund `#0b1b22`.

`scripts/setup-boot-theme.sh` kopiert das Theme zusaetzlich nach `/boot/grub/themes/chromalite` (GRUB findet es dort zuverlaessig unabhaengig vom `/usr`-Pfad) und setzt im Zielsystem in `/etc/default/grub`:

```
GRUB_THEME="/boot/grub/themes/chromalite/theme.txt"
GRUB_TERMINAL_OUTPUT="gfxterm"
GRUB_GFXMODE="1920x1080,auto"
```

`GRUB_TERMINAL_OUTPUT="gfxterm"` ist noetig, weil Archs `/etc/grub.d/00_header` das Theme nur einbindet, wenn `gfxterm` aktiv ist. Das Skript laeuft in `shellprocess-prepare.conf` vor dem Calamares-`bootloader`-Modul und noch einmal in `shellprocess-post.conf` nach dem Bootloader; dort wird `grub-mkconfig -o /boot/grub/grub.cfg` erneut ausgefuehrt, damit der Bootloader-Schritt das Theme nicht ueberschreiben kann.

Das Live-ISO-GRUB-Menue braucht `/boot/grub/fonts/unicode.pf2` (aus `archiso/grub/fonts/unicode.pf2`); ohne diese Schrift scheitert `loadfont` in `archiso/grub/grub.cfg` und das Menue bleibt schwarz-weiss ohne Hintergrundbild.

## Testen

Nach dem Neubau (`tools/build-iso.sh --no-repo`) und `tools/test-iso.sh --reset-disk`:

```
sudo grep -E 'GRUB_THEME|GRUB_TERMINAL_OUTPUT|GRUB_GFXMODE' /etc/default/grub
sudo grep -n 'theme=' /boot/grub/grub.cfg | head
ls -l /etc/systemd/system/display-manager.service
grep -A3 '^\[Theme\]' /etc/sddm.conf
ls -l /usr/share/sddm/themes/silent/backgrounds/current.jpg ~/.local/state/sddm/current.jpg
```

Beim Boot muss das GRUB-Menue den ChromaLite-Hintergrund und die Cyan-Auswahl zeigen, danach muss SDDM mit SilentSDDM und dem Wallpaper als Hintergrund erscheinen.
