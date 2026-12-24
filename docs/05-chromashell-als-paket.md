# Chromashell als Systempaket

Bis M0 steckten in der Live-ISO nur die Dotfiles. Chromashell selbst wurde
nicht mitgeliefert: die Panels, die Top-Bar und chromactl fehlten, und der
Autostart des Doctors lief ins Leere. Der normale Installer von Chromashell
baut alles als Benutzer nach ~/.local/bin und braucht dafuer git, Rust und
Netz. Fuer ein Live-System und spaeter fuer die Offline-Installation ist das
der falsche Ort. Deshalb werden die Binaries jetzt als Pacman-Pakete gebaut
und liegen unter /usr.

## Zwei Pakete

`packages/chromashell/PKGBUILD` baut die Shell und alle Werkzeuge. Es gibt
zwei Quellen: das chromashell-Repo und amane, die Wayland-Bibliothek, auf der
die Shell aufsetzt. amane wird vor dem Bau mit den Patches aus
`tools/amane-*.patch` im chromashell-Repo gepatcht; ohne diese Patches fehlen
der Shell unter anderem Zeigerposition und Zwischenablage. Die amane-Quelle
ist auf einen Commit festgelegt, weil die Patches nur zu diesem Stand passen.
Der Bau laeuft in drei Schritten: die amane-CLI wird als Release-Binary
gebaut, mit ihr erzeugt `amane compile` die Shell (sie landet in einem
temporaeren Cache unter `src/.cache/amane/amane-shell`), danach baut cargo
alle Apps im Workspace `apps/` als Release-Binaries.

Im Paket landet:

- `/usr/lib/chromashell/amane-shell`, die eigentliche Shell
- `/usr/bin/chromactl`, das Startwerkzeug
- `/usr/bin/chromashell-*`, die Panels und Hilfsprogramme (Audio, Bluetooth,
  Netzwerk, Einstellungen, Taskmanager, VPN, Diagnose, SSH, QR, Timer,
  Doctor, Bridge, Sitzung, Display, Storage, Updater, Mixer, Matugen,
  Archiv-FUSE)

`packages/chromashell-hyprbars/PKGBUILD` baut das hyprbars-Plugin aus
hyprland-plugins v0.57.0 mit den Patches aus dem chromashell-Repo und legt es
unter `/usr/lib/hyprland/plugins/hyprbars.so` ab. Das Plugin muss zur
laufenden Hyprland-Version passen. Deshalb ist es ein eigenes Paket mit
Abhaengigkeit auf hyprland und wird spaeter bei einem Hyprland-Update neu
gebaut; der Quellcode der Shell sucht die Datei bereits an diesem Ort.

## Systemmodus in chromactl

chromactl kannte bisher nur den Quellbaum: es suchte ein Repository, rief
`amane compile` und `amane run` auf und sprach den IPC-Socket ueber
`amane ipc call` an. Der Quellbaum-Modus bleibt erhalten und hat Vorrang,
damit Entwickler weiter lokal bauen koennen.

Ohne Quellbaum schaltet chromactl in den Systemmodus. Er findet die Shell
ueber `CHROMASHELL_SHELL` (falls gesetzt und vorhanden) oder nimmt
`/usr/lib/chromashell/amane-shell` bzw. `/usr/bin/amane-shell`. Statt sie zu
bauen, startet er sie direkt als abgesetzten Prozess. Im Bar-Modus setzt er
dabei `CHROMASHELL_TOPBAR=1`, im Launcher-Modus entfernt er die Variable.
Damit die Shell benachrichtigt werden kann, spricht chromactl den
amane-Socket selbst an: unter `$XDG_RUNTIME_DIR/amane.sock` wird pro Aufruf
eine Zeile mit dem Namen und je Argument eine Zeile geschrieben, dann wird
die Schreibseite geschlossen und die Antwort bis EOF gelesen. `chromactl
toggle` fragt so den Launcher ab; laeuft keine Shell, startet chromactl
sie erst.

Die Dotfiles und die Shell rufen ihre Programme weiter zuerst aus
`~/.local/bin` auf, damit eine lokale Installation Vorrang hat. Fehlt die
Datei dort, wird das Programm aus dem PATH gestartet. In `autostart.lua`,
`keybinds.lua`, den Desktop-Dateien und den Default-Keybinds der Shell steht
dafuer eine kleine if-Kette. So laufen Host-Installation und Systempaket mit
denselben Dateien.

## Lokales Repo und Build

`tools/build-local-repo.sh` baut jedes Paket unter `packages/` mit makepkg
als normaler Benutzer und legt die Pakete samt Datenbank in `repo/` ab
(`chromalite.db.tar.gz`). Das Repo ist nicht Teil der ISO-Paketkonfiguration
im Profil. `tools/build-iso.sh` kopiert `archiso/pacman.conf` nach
`build/pacman.conf`, haengt dort `[chromalite]` mit
`Server = file://<absoluter Pfad>/repo` an und gibt diese Datei mit `-C` an
mkarchiso. So sieht nur der temporaere pacstrap-Root der ISO das lokale
Repo; das spaeter installierte System bekommt eine eigene Repo-Adresse.

Fuer einen Bau mit dem lokalen Entwicklungsstand von chromashell (Branch
`feat/system-install` im Worktree `chromashell-sys`) die Quellen umschalten:

```
CHROMASHELL_SRC="file://$PWD/../chromashell-sys" CHROMASHELL_REF=feat/system-install tools/build-iso.sh
```

Ohne diese Variablen klont makepkg das entfernte chromashell-Repo auf
GitLab und Branch main. amane kommt immer von GitHub aus dem festgelegten
Commit. Nur die Pakete neu bauen und das Repo aktualisieren:

```
tools/build-local-repo.sh
```

Nur ein Paket neu bauen:

```
tools/build-local-repo.sh chromashell
```

## Testen im Gast

Im laufenden Live-System ueber die SSH-Bruecke pruefen:

```
tools/ssh-guest.sh 'command -v chromactl; pgrep -af amane-shell; systemctl --user --failed --no-pager'
```

Erwartet sind `/usr/bin/chromactl`, ein laufender Prozess `amane-shell` und
keine fehlgeschlagene Einheit mehr. Das Hyprland-Log liegt unter
`/run/user/1000/hypr/*/hyprland.log`. Die frueheren aquamarine-Fehler zum
Wayland-Backend sind harmlos, Hyprland faellt auf DRM zurueck.

## Was noch fehlt

Die Pakete sind noch nicht signiert, das Repo hat keinen Keyring und der Bau
haengt am Netz. Fuer M2 muss `repo/` mit auf die ISO und im Installer als
Offline-Quelle eingebunden werden, damit Calamares chromashell ohne Netz
installieren kann. Fuer hyprbars fehlt ein Pacman-Hook, der bei einem
Hyprland-Update neu baut. Die GitLab-Spiegelung des ISO-Repos und ein
automatischer Paketbau in der CI stehen noch aus.
