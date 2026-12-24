# chromaupdater als Systempaket

`chromaupdater` ist der Fork von `dotman` in Evelines GitLab-Repository und übernimmt die Dotfiles-Module, Paketlisten und Updates. In den Dotfiles wird er vom Modul `chromaupdater` und von Chromashells Updater-Panel aufgerufen (`/usr/bin/chromaupdater`, Aufrufe wie `--update-all`, `--check` und `--update --pack chromalite-public`). Im M1-ISO fehlte das Binary, weil das Modul nur ein Selbst-Update-Skript ist und `gen-packages.py` dessen Paketliste nicht in die ISO übernommen hat.

Das Systempaket `chromaupdater-git` unter `packages/chromaupdater-git/PKGBUILD` folgt dem PKGBUILD im Fork (`packaging/aur/chromaupdater-git`) und installiert:

- `/usr/bin/chromaupdater` aus `cargo build --release --locked`
- Bash-, Zsh- und Fish-Vervollständigungen
- die Lizenzdateien `COPYING` und `NOTICE` nach `/usr/share/licenses/chromaupdater-git/`

Der Paketname ist bewusst `chromaupdater-git`, denn das Selbst-Update im Modul prüft `pacman -Q chromaupdater-git` und vergleicht die Commit-Kurzform aus der pacman-Version (`r<Anzahl>.<sha>`) mit dem HEAD des Forks. Unser Paket trägt denselben Namen und dieselbe Versionsform; `provides=('chromaupdater')` deckt Aufrufe über den Befehlsnamen ab. Der Build nutzt standardmäßig `https://gitlab.pabler.de/EvelineFlowercrown/dotman.git` Branch `main`. Zum Testen eines lokalen Stands gibt es `CHROMAUPDATER_SRC` und `CHROMAUPDATER_REF`, nach demselben Muster wie bei den anderen eigenen Paketen.

Die Laufzeitabhängigkeiten sind `git`, `stow` und `rsync` wie im Upstream-PKGBUILD, dazu `glibc` und `gcc-libs` für das Rust-Binary. In der Live-ISO ist `git` ohnehin vorhanden; `stow` und `rsync` deckt das Paket als Abhängigkeit ab. `makepkg` braucht auf dem Host `rust` und `cargo`.

## Bauen und prüfen

```
tools/build-local-repo.sh chromaupdater-git
tools/build-iso.sh --no-repo
```

Im Livesystem per SSH:

```
tools/ssh-guest.sh 'chromaupdater --version; chromaupdater --help | head'
```

Ein Update-Lauf im Livesystem braucht Netz und sollte auf einer Kopie getestet werden; `chromaupdater --check` ist der harmlose Einstieg. Wichtig für den Installer in M2: das Selbst-Update des Moduls baut bei abweichendem Fork-HEAD per `makepkg -si` neu und braucht dafür `base-devel`. Im Live-System bleibt das aussen vor, solange die installierte Version dem Fork-HEAD entspricht.
