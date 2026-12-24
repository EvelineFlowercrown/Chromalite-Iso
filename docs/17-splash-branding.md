# Boot-Splash und Branding der Live-ISO

Vorher zeigte die ISO beim BIOS-/UEFI-Menü die CachyOS-Splashbilder, und der Boot dazwischen war nur das scrollende Kernel-Log. Der ChromaLite-Splash existierte zwar im Dotfiles-Pack (Modul `plymouth` und Limine-Wallpaper), wurde aber im ISO-Profil nicht verwendet. Jetzt sind beide Boot-Phasen auf ChromaLite umgestellt.

## Bootloader-Menüs (Syslinux und Grub)

Als Hintergrund dient das offizielle Limine-Wallpaper aus `chromalite-public/modules/limine/wallpaper/chromalite-bg.png` (2560×1440). `archiso/grub/splash.png` und `archiso/syslinux/splash.png` sind daraus auf 1920×1080 skaliert, `archiso/syslinux/splash1.png` ist die 640×480-Fassung mit schwarzen Balken. Syslinux nutzt das Bild über `MENU BACKGROUND splash.png`; die Menüfarben in `archiso/syslinux/archiso_head.cfg` wurden auf das ChromaLite-Cyan `#67e2d5` umgestellt ( Titel und Auswahlbalken). Grub hatte zwar `splash.png` im Profil, aber keine Referenz darauf; `archiso/grub/grub.cfg` lädt jetzt `insmod png`, setzt `background_image /boot/grub/splash.png` und färbt die Menütexte weiß auf schwarz mit cyanfarbener Auswahl.

## Kernel-Cmdline und Plymouth

Die grafischen Grub- und Syslinux-Einträge starten mit `quiet splash`. Der `splash`-Parameter aktiviert Plymouth, das im Initramfs steckt. Dafür musste der `plymouth`-Hook in `archiso/airootfs/etc/mkinitcpio.conf.d/archiso.conf` ergänzt werden; vorher enthielt der Initramfs-`HOOKS`-Eintrag kein Plymouth, selbst wenn `splash` gesetzt gewesen wäre. Dazu kommt das Theme aus dem Pack (`modules/plymouth/theme/`, 287 PNGs plus `chromalite.plymouth`) nach `/usr/share/plymouth/themes/chromalite`. Die Dateien werden wie die Dotfiles beim Build synchronisiert (`tools/build-iso.sh` kopiert sie aus `../chromalite-public/modules/plymouth/theme` und prüft vor dem Build, dass `chromalite.plymouth` da ist); das Verzeichnis ist deshalb in `.gitignore`. Der Cursor-/Font-Eintrag im Theme nutzt Inter, deshalb steht `inter-font` zusätzlich in `archiso/packages.base`.

`/etc/plymouth/plymouthd.conf` setzt `Theme=chromalite` und `UseSimpledrm=1`. Die Konfiguration liegt wie das Theme und der Hook bereits im Profil, bevor `pacstrap` die Pakete installiert; die Initramfs-Images entstehen dort über die Paket-Hooks und enthalten Plymouth samt Theme (erkennbar an rund 7 MB größeren Images). Ein nachträgliches `mkinitcpio -P` im Profilskript ist deshalb nicht nötig und schlägt mit dem archiso-Preset sogar fehl, sodass die ISO gar nicht fertig gebaut wird. `customize_airootfs.sh` erledigt nur noch `locale-gen`; das Plymouth-Konfigfile in `archiso/airootfs/etc/plymouth/plymouthd.conf` bleibt als Profildatei erhalten, pacman legt die Default-Fassung nur als `.pacnew` daneben. Die Kommandozeilen-Einträge für CLI und `nomodeset` ohne Splash bleiben absichtlich ohne `quiet splash`, damit man bei Grafikproblemen die Kernel-Logs sieht.

Bauen und prüfen:

```
tools/build-iso.sh --no-repo
```

Im Gast kontrollieren:

```
tools/ssh-guest.sh 'cat /proc/cmdline; ls /etc/plymouth/plymouthd.conf; cat /etc/plymouth/plymouthd.conf; ls /usr/share/plymouth/themes/chromalite | head -3'
```

Beim Boot sollte zuerst das ChromaLite-Menü mit dem Rainbow-Hintergrund erscheinen, danach der Plymouth-Logo-Splash und dann Hyprland. `archiso` gibt beim Build wegen `customize_airootfs.sh` eine Deprecation-Warnung aus; das ist derzeit erwartet (siehe auch `docs/16-locale-und-rofi.md`).
