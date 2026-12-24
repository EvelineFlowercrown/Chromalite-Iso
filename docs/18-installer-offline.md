# M2: Calamares-Offline-Installer (erster Stand)

Der Installer basiert auf dem CachyOS-Calamares-Fork (`cachyos-calamares` aus `[cachyos]`) und ist auf den Offline-Betrieb ausgelegt: Die Live-ISO enthält bereits den kompletten Rootfs im Squashfs, Calamares entpackt ihn auf die Zielplatte und richtet Bootloader, Benutzer, Locale und Dienste ein. Netz wird nur für die Librewolf-Addons beim ersten Browserstart gebraucht, nicht für die Installation.

## Aufbau

- `archiso/packages.base`: `cachyos-calamares`, `sddm` (fuer das installierte System, nicht fuer den Live-Start) und weiterhin `grub`, `plymouth`, `linux-cachyos`, `linux-cachyos-lts`. Der Profil-Symlink `/usr/lib/libboost_python314.so.1.92.0 -> libboost_python314.so.1.93.0` ueberbrueckt analog zu KPMcore den Boost-Soname-Sprung im CachyOS-Repo. Der Wrapper ist ausserdem in `autostart.lua` eingetragen: im Livesystem startet Calamares nach dem Login automatisch (mit 2 s Verzoegerung), im Zielsystem ist der Wrapper entfernt und der Aufruf ein stiller No-op.
- Eigene Calamares-Konfiguration unter `/usr/share/chromalite/calamares` im airootfs, nicht unter `/etc/calamares`, weil das `cachyos-calamares`-Paket dort seine eigenen Dateien besitzt. Aufruf ueber den Wrapper `/usr/bin/chromalite-installer`: `calamares -c /usr/share/chromalite/calamares` (mit `pkexec`, wenn nicht root). `-c` ersetzt in Calamares das Datenverzeichnis; `settings.conf`, `branding/chromalite/` und `modules/*.conf` werden deshalb aus unserem Verzeichnis geladen, die Modul-Binaries weiter aus `/usr/lib/calamares/modules`.
- `settings.conf` zeigt `welcome`, `locale`, `keyboard`, `partition`, `users`, `summary` und führt danach aus: `partition`, `mount`, `unpackfs`, `machineid`, `fstab`, `locale`, `keyboard`, `localecfg`, `plymouthcfg`, `shellprocess@prepare`, `initcpiocfg`, `initcpio`, `removeuser`, `users`, `displaymanager`, `grubcfg`, `bootloader`, `services-systemd`, `shellprocess@post`, `umount`. `packages`/`pacstrap` fehlen bewusst, weil der Rootfs schon entpackt wird; das spart die Online-Paketliste und macht den Installer offline.
- `unpackfs.conf` entpackt `/run/archiso/bootmnt/arch/x86_64/airootfs.sfs` und kopiert beide Kernel (`linux-cachyos`, `linux-cachyos-lts`) nach `/boot`; die Initramfs baut spaeter Calamares' `initcpio`-Modul.
- `shellprocess-prepare.conf` raeumt Live-Reste im Zielsystem auf: entfernt `archiso.conf` und `linux.preset` aus dem Mkinitcpio-Pfad (sonst wuerde die Ziel-Initramfs archiso-Hooks bekommen), entfernt `liveuser`-Home, den Live-getty-Autologin, die SSH-Debug-Konfiguration und den `pacman-init`-Dienst, setzt `%wheel ALL=(ALL:ALL) ALL` statt des Live-NOPASSWD-Eintrags und bereinigt die Live-Sudoersdatei. `shellprocess-post.conf` kopiert `/etc/skel` in das neue Benutzerhome und entfernt den Installer aus dem Zielsystem.
- `users.conf`: Benutzer-Shell `/bin/zsh`, Gruppen `wheel`, `video`, `audio`, `network`, `storage`, `rfkill`, `sys`, `users`, `nopasswdlogin`; Root-Passwort wird gesetzt; Hostname ist `chromalite`.
- `bootloader.conf` und `grubcfg.conf`: GRUB als Bootloader, `efiBootloaderId: chromalite`, Kernel-Parameter `quiet splash nowatchdog`, `GRUB_TOP_LEVEL` auf `linux-cachyos`; `partition.conf` legt die EFI-Partition auf `/boot/efi` (512M) passend zu GRUB. `initcpiocfg.conf` setzt die Systemd-Hooks und erkennt Plymouth automatisch, `plymouthcfg.conf` setzt das Theme `chromalite` mit `UseSimpledrm=1`.
- `services-systemd.conf`: aktiviert `NetworkManager`, `bluetooth`, `fstrim.timer` und deaktiviert `pacman-init`; `displaymanager.conf` richtet SDDM ein (`sddm`-Paket ist installiert). `grub`/`plymouth`/`hyprland` sind in der Live-Basis enthalten; die Hyprland-Session-Datei kommt aus dem `hyprland`-Paket.
- Branding: `branding/chromalite/branding.desc` mit ChromaLite-Cyan (`#67e2d5`) und Bildern aus dem ChromaLite-Logo und Limine-Wallpaper; kein Slideshow/QML, damit die Konfiguration unabhaengig von CachyOS-Branding-Assets bleibt.
- Installer-Start in der Live-Sitzung: `/usr/bin/chromalite-installer` und `/usr/share/applications/chromalite-installer.desktop` sowie eine Kopie auf dem Desktop im Skel (`/etc/skel/Desktop/chromalite-installer.desktop`, 755).

## Stand und Test

Dieser Stand ist implementiert und in den ISO-Build eingebunden, aber noch nicht in QEMU durchinstalliert. Beim naechsten Build:

```
tools/build-iso.sh --no-repo
```

Dann die ISO booten, `Install ChromaLite` in der Anwendungssuche (oder auf dem Desktop) starten und die Installation in einer frischen QEMU-VM mit leerer Platte durchklicken. Danach von der Zielplatte booten und pruefen: GRUB-Menue, SDDM-Anmeldung mit Hyprland, Benutzerhome mit Dotfiles, `locale`, `sudo` mit Passwort, Netzwerk, `plymouth`-/Splash-Theme im Zielsystem. Bekannte moegliche Nacharbeiten: SDDM-Theme (z. B. SilentSDDM aus dem Dotfiles-Modul), Limine/Grub-Theme im Zielsystem, Firstboot-Module (Gsettings/Cursor/Papyrus sind ueber das Paket `chromalite-settings` und den Skel bereits abgedeckt), Pruefung der Paketabhaengigkeiten des `cachyos-calamares`-Pakets in unserer `[cachyos]`-Repo-Kombination.

## Kalamares-Start: KPMcore-Soname, QML und Slideshow

Beim ersten Startversuch brach `/usr/bin/calamares` mit `libkpmcore.so.13: cannot open shared object file` ab. Das CachyOS-Paket `cachyos-calamares` 3.4.2-10 ist gegen KPMcore mit Soname 13 gebaut, die aktuellen Repos liefern aber `kpmcore` 26.12.0 mit `libkpmcore.so.14`. Der Profil-Symlink `/usr/lib/libkpmcore.so.13 -> libkpmcore.so.14` in `archiso/airootfs/usr/lib/` überbrückt das, bis CachyOS das Calamares-Paket gegen die neue KPMcore-Version neu baut; der Start und das Laden aller Module funktionieren damit.

Ausserdem erwartet Calamares im mit `-c` gesetzten Datenverzeichnis ein Unterverzeichnis `qml/`. Es wird in `/usr/share/chromalite/calamares/qml` auf das mitgelieferte `/usr/share/calamares/qml` verlinkt. Das Branding braucht einen `slideshow`-Eintrag; `branding.desc` nutzt dafuer die Bildliste `[ "welcome.png" ]` statt eines QML-Skripts. Nach diesen drei Korrekturen startete Calamares im Offscreen-Test (`QT_QPA_PLATFORM=offscreen calamares -c ... -D8`) und lud die Seiten; der Test endete nur wegen der fehlenden leeren Zielplatte in der VM.

## Start ueber rofi/pkexec: Umgebung und /tmp-Log

`pkexec` leert die Umgebung. Ohne explizit mitgegebene Wayland- und DBus-Variablen startet Calamares als root nicht auf dem Display und bricht mit `could not connect to display` bzw. einem Qt-xcb-Fehler ab. Der Wrapper `/usr/bin/chromalite-installer` ruft deshalb `pkexec /usr/bin/env HOME=... WAYLAND_DISPLAY=... XDG_RUNTIME_DIR=... DBUS_SESSION_BUS_ADDRESS=... XDG_CURRENT_DESKTOP=... XDG_SESSION_TYPE=... LANG=...` auf. Ausserdem entfernt er vorher ein eventuell vorhandenes `/tmp/cachyos-install.log`: CachyOS' Installer-Libs schreiben dort hinein, und bei `fs.protected_regular=2` verweigert der Kernel root das Oeffnen, wenn die Datei zuvor von `liveuser` angelegt wurde (Permission denied). In einer frischen Live-Sitzung ist das nicht kritisch, nach eigenen Testlaeufen aber schon.
