# x86-64-v2-Basis und Hardware-Optimierer

## Warum die v2-Basis

Unsere eigenen Pakete wurden bisher mit CachyOS' `/etc/makepkg.conf` gebaut, die `CFLAGS=-march=native` und `RUSTFLAGS=-C target-cpu=native` setzt. Auf dem Zen-4-Buildhost landeten dadurch AVX-512-/Zen-4-Instruktionen in `chromashell`, `chroma-md`, `chromafetch` usw.; auf einem x86-64-v3-Rechner fuehrte das zu SIGILL. Zusaetzlich zeigte `archiso/pacman.conf` auf die CachyOS-Repos `cachyos-v3`/`-core-v3`/`-extra-v3`, die ebenfalls mindestens v3 voraussetzen.

Das ist jetzt umgestellt:

- `archiso/pacman.conf` und `archiso/airootfs/etc/pacman.conf` nutzen nur das generische `[cachyos]` (`https://mirror.cachyos.org/repo/$arch/$repo`) sowie Arch `core`, `extra`, `multilib`. Alle 174 regulaeren ISO-Pakete sind in diesen generischen Repos vorhanden; librewolf, awww, firefoxpwa, pinta usw. kommen inzwischen aus Arch `extra`.
- `tools/build-local-repo.sh` schreibt eine temporaere makepkg-Konfiguration, die `/etc/makepkg.conf` sourced und `-march=native` durch `-march=x86-64-v2` sowie `-C target-cpu=native` durch `-C target-cpu=x86-64-v2` ersetzt (Default `CHROMALITE_MARCH=x86-64-v2`). Fuer spaetere Varianten-Repos kann man `CHROMALITE_MARCH=x86-64-v3/v4/znver4` und `CHROMALITE_REPO_DIR=repo-v3` setzen. So gebaute Pakete landen per Default in `repo/` und werden in die ISO gepackt.
- Pruefung: Ein v2-Paket darf in seinen Binaries keine AVX/AVX2/AVX-512-Registerbefehle enthalten; nach dem Neubau kann man das z. B. mit `objdump -d` auf `%ymm`/`%zmm` pruefen und die ISO auf dem v3-Rechner des Vaters testen.

## Hardware-Optimierer

Das Paket `chromalite-hwopt` (`packages/chromalite-hwopt/`) installiert `/usr/bin/chromalite-hwopt` und eine einmalig aktivierte Systemd-Unit `chromalite-hwopt.service`:

- `chromalite-hwopt detect` liest `/proc/cpuinfo` und liefert `v2`, `v3`, `v4` oder `znver4` (AMD-Familie 25 mit AVX-512). v4 verlangt AVX-512F/BW/CD/DQ/VL, v3 AVX/AVX2/BMI1/BMI2/FMA/MOVBE/XSAVES/OSXSAVE.
- `chromalite-hwopt status` zeigt CPU-Level, State-Datei und den aktuell in `/etc/pacman.conf` gesetzten Repo-Block.
- `chromalite-hwopt apply [--level LEVEL]` schaltet die passenden CachyOS-Repos vor `[cachyos]` in `/etc/pacman.conf` und fuehrt `pacman -Syu --noconfirm` aus; vorher wird `/etc/pacman.conf.pre-hwopt` gesichert, bei einem Fehler zurueckgespielt. Die Repo-Server sind:
  - v3: `cachyos-v3`, `cachyos-core-v3`, `cachyos-extra-v3` unter `/repo/x86_64_v3/$repo`
  - v4: `cachyos-v4`, `cachyos-core-v4`, `cachyos-extra-v4` unter `/repo/x86_64_v4/$repo`
  - znver4: `cachyos-znver4`, `cachyos-core-znver4`, `cachyos-extra-znver4` unter `/repo/x86_64_v4/$repo`
- Die Unit hat `ConditionPathExists=!/run/archiso` (Livesystem bleibt immer v2) und `!/var/lib/chromalite/hwopt.done`. Sie laeuft als `Type=oneshot` (damit der danach geordnete `chromalite-gpuopt.service` nicht parallel `pacman` aufruft) und zieht bewusst weder `network-online.target` noch `NetworkManager.service` als Startbedingung nach vorn, damit weder Multi-User noch Graphical Target auf das Netz oder auf den Optimierer warten. Das Warten auf Netzkonnektivitaet erledigt `chromalite-hwopt --auto` selbst mit begrenzten Wiederholungen; ohne Netz bricht sie ohne Done-Datei ab und versucht es beim naechsten Boot erneut. Nach Erfolg steht das gewaehlte Level in `/var/lib/chromalite/hwopt.done`, das Protokoll in `/var/log/chromalite-hwopt.log`.
- Zum selben Paket gehoert das NVIDIA-GPU-Setup (`chromalite-gpu`, `chromalite-gpuopt.service`): Kernel-Option `nvidia_drm.modeset=1` schon im Installer und Treiberinstallation ueber `chwd --autoconfigure` beim ersten Start, siehe `docs/25-grafiktreiber-nvidia.md`.

Die eigenen Pakete (`chromashell` usw.) sind in der ISO v2. Fuer maximale Leistung nach der Installation koennen wir spaeter zusaetzlich Varianten-Repos (v3/v4/znver4) bauen (`CHROMALITE_MARCH`, `CHROMALITE_REPO_DIR`) und im Optimierer als `[chromalite]` ergaenzen; die ISO waechst dadurch nicht. Alternativ ist ein optionaler nativer Rebuild auf dem Zielsystem moeglich (Rust + base-devel, `makepkg` mit `-march=native`).

Der Optimierer aendert nichts an der Offline-Installation selbst: Die ISO ist weiterhin komplett offline installierbar, die Optimierung ist ein optionaler, netzabhaengiger Schritt danach.

## Bootfehler des installierten Systems

Der erste Verdacht war btrfs-Kompression: In `archiso/airootfs/usr/share/chromalite/calamares/modules/mount.conf` wurde `compress=zstd` aus `hddOptions`/`ssdOptions`/`nvmeOptions` entfernt (`defaults,noatime`). Das allein behob den Fehler aber nicht: Auch mit unkomprimiertem btrfs brach GRUB 2.16 beim Laden mit `premature end of file /@/boot/vmlinuz-linux-cachyos-lts` ab.

Die tatsaechliche Ursache liegt in Calamares' `unpackfs`: Es kopiert die Kernel mit `rsync -S` (sparse). Die letzten 512 Byte der CachyOS-bzImages sind Nullbytes; rsync legt sie deshalb als Loch am Dateiende an. Auf btrfs mit `NO_HOLES` zeigt `filefrag` dann nur 4361 statt 4362 Bloecke, waehrend die Dateigroesse 512 Byte weiter reicht. GRUBs btrfs-Treiber bricht beim Lesen dieses Tail-Lochs mit `premature end of file` ab. Die Datei-Hashes stimmen mit der ISO ueberein, der Kernel selbst ist also intakt.

Der Fix in `shellprocess-prepare.conf` schreibt beide Kernel nach dem Entpacken mit `cp --sparse=never` vollstaendig neu (`vmlinuz-linux-cachyos` und `vmlinuz-linux-cachyos-lts`). Danach hat die Datei wieder einen durchgehenden Extent bis zum Dateiende; das installierte System bootet von der Testplatte bis zum Kernel. Die btrfs-Optionen bleiben ohne `compress=zstd`, weil das Lochproblem auch mit dieser Einstellung auftrat.

## Varianten-Repo und Fallback auf nativen Selbstbau

`chromalite-hwopt` waehlt zuerst das beste vorhandene Varianten-Repo fuer die erkannte Stufe (auf znver4 also `hwopt-znver4`, sonst `hwopt-v4`, sonst `hwopt-v3`). Die CachyOS-Repo-Stufe wird davon getrennt bestimmt: Klappt `pacman -Syu` mit znver4 nicht, versucht der Optimierer v4 und danach v3; die eigenen Pakete kommen aber weiterhin aus dem vorhandenen Varianten-Release. Erst wenn kein passendes Release erreichbar ist, baut er nativ. Der Standard-URL ist ein GitHub-Release-Asset unter

```
https://github.com/EvelineFlowercrown/Chromalite-Iso/releases/download/hwopt-<level>
```

mit den Assets `chromalite.db` (die Repo-Datenbank, nicht `.db.tar.gz`) und den `.pkg.tar.zst`-Dateien. Der Check ist `curl -fsSL .../chromalite.db`; ist das Release nicht vorhanden oder nicht erreichbar, nimmt der Optimierer den Fallback. Ueber `CHROMALITE_VARIANT_BASE` (oder `/etc/chromalite/hwopt.conf`, falls gesetzt) laesst sich die Basis-URL umstellen, ueber `CHROMALITE_ISO_REPO` das Quell-Repo fuer den Selbstbau.

Bei erreichbarem Repo wird `[chromalite]` mit in den `chromalite-hwopt`-Block vor `[cachyos]` geschrieben und nach `pacman -Syu` mit `pacman -S --force` aus diesem Repo neu installiert (die Paketversionen sind gleich, deshalb `--force`). Der Optimierer probiert die Stufen von der erkannten Stufe abwaerts: `znver4` versucht `znver4`, danach `v4` und `v3`; `v4` versucht `v4` und danach `v3`. So wird ein vorhandenes `hwopt-v3`-Release auch auf v4-/znver4-CPUs genutzt, wenn fuer die hoehere Stufe kein Release existiert oder `pacman -Syu` mit deren Repo scheitert. Bei fehlendem Repo installiert der Optimierer `base-devel`, `rust`, `cargo`, `git`, `python` und `curl`, klont `chromalite-iso`, baut alle eigenen Pakete mit `CHROMALITE_MARCH=<x86-64-v3|x86-64-v4|znver4>` in `/var/cache/chromalite-hwopt/repo-<level>` und installiert sie mit `pacman -U`. Der Bau dauert einige Minuten, das Protokoll steht in `/var/log/chromalite-hwopt.log`; bei einem fehlgeschlagenen `pacman -Syu` landen die letzten 40 Zeilen zusaetzlich im Journal (`systemctl status chromalite-hwopt`). Der Fallback braucht Netz fuer die Quell-Repos und Cargo-Crates.

Varianten-Repos bauen und als Release veroeffentlichen:

```
CHROMALITE_MARCH=x86-64-v3 CHROMALITE_REPO_DIR=repo-v3 tools/build-local-repo.sh
cp --remove-destination -L repo-v3/chromalite.db.tar.gz repo-v3/chromalite.db
# GitHub Release hwopt-v3 anlegen und chromalite.db + repo-v3/*.pkg.tar.zstUploads hochladen
```

Entsprechend `hwopt-v4` (mit `CHROMALITE_MARCH=x86-64-v4`) und `hwopt-znver4` (`CHROMALITE_MARCH=znver4`).

## SDDM startet nach dem Booten

Nach dem Kernel-Fix bootete die Testplatte bis zum Text-Login auf tty1, SDDM startete aber nicht. Ursache: Calamares' `displaymanager`-Modul schreibt nur `/etc/sddm.conf`, legt aber keinen Enable-Symlink `/etc/systemd/system/display-manager.service` an. `sddm.service` definiert in `[Install]` den Alias `display-manager.service`; der Fix in `shellprocess-post.conf` setzt den Symlink deshalb explizit auf `/usr/lib/systemd/system/sddm.service`. Danach erscheint der SDDM-Anmeldebildschirm mit der Session `Hyprland (uwsm-managed)`.
