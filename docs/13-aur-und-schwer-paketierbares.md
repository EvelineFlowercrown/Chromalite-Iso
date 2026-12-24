# AUR-Pakete und was davon doch aus den Repos kommt

In der Blockliste von `tools/gen-packages.py` standen neben Entwicklerwerkzeugen fünf Pakete aus den Dotfiles, die beim ersten Durchgang entweder in den AUR oder für nicht paketierbar gehalten wurden: `oh-my-zsh-git`, `awesome-terminal-fonts`, `pinta`, `firefoxpwa` und `python-pywalfox`. Beim zweiten Blick sind vier davon in den Repositories vorhanden, die die ISO ohnehin nutzt:

- `firefoxpwa` und `pinta` liegen in Arch `extra` (`pinta` ist ein .NET-Programm und deshalb `arch=any`), `awesome-terminal-fonts` ebenfalls in `extra`.
- `oh-my-zsh-git` liegt im CachyOS-Repository `[cachyos]` unter `/repo/x86_64/cachyos/` und ist `arch=any`.
- `python-pywalfox` gibt es in keinem aktivierten Repository. Es wird aus dem AUR-PKGBUILD in `packages/python-pywalfox/PKGBUILD` als eigenes Paket gebaut.

Die vier Repository-Pakete stehen deshalb nicht mehr in der Blockliste und kommen automatisch über `packages.arch` der Module in `packages.x86_64`. `python-pywalfox` bleibt geblockt, steht aber im Abschnitt „Eigene ChromaLite-Pakete“ in `archiso/packages.base` und wird aus `repo/` installiert.

Das AUR-PKGBUILD für `python-pywalfox` lädt `pywalfox-2.9.0.tar.gz` von PyPI, baut es mit `python setup.py build` und installiert per `setup.py install --root`. In `prepare()` wird im Native-Messaging-Manifest `pywalfox.json` der Pfad auf `usr/lib/python3/site-packages/pywalfox/bin/main.sh` umgeschrieben; das Manifest landet unter `/usr/lib/mozilla/native-messaging-hosts/pywalfox.json`. Das Binary `/usr/bin/pywalfox` ist der native Helfer für die Browser-Erweiterung, den Matugens Post-Hook mit `pywalfox update` aufruft. Die Abhängigkeit ist nur `python`; zum Bauen braucht der Host `python-setuptools` (auf dem Build-Rechner vorhanden).

Bauen und prüfen:

```
tools/build-local-repo.sh python-pywalfox
tools/build-iso.sh --no-repo
```

Im Livesystem:

```
tools/ssh-guest.sh 'command -v pywalfox oh-my-zsh-git firefoxpwa pinta; ls /usr/lib/mozilla/native-messaging-hosts/pywalfox.json; ls /usr/share/fonts/awesome-terminal-fonts | head -3; ls /usr/share/oh-my-zsh/oh-my-zsh.sh'
```

Hinweis: `awesome-terminal-fonts` heisst als Befehl nicht so, deshalb prüft der `command -v`-Aufruf nur die vorhandenen Binaries; die Fonts und das Native-Messaging-Manifest liegen an den genannten Pfaden. `oh-my-zsh-git` wird von `modules/zsh/.config/zsh/01-oh-my-zsh.zsh` über `/usr/share/oh-my-zsh/oh-my-zsh.sh` erkannt. Das Pinta-Modul setzt ausserdem die MIME-Zuordnung auf die Desktopdatei `com.github.PintaProject.Pinta.desktop`, die das Paket aus `extra` mitbringt.
