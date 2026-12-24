# Librewolf: Startseite und automatisch installierte Addons

Librewolf liest systemweite Enterprise-Policies aus `/etc/librewolf/policies/policies.json`. Existiert diese Datei, ersetzt sie die mitgelieferte `/usr/lib/librewolf/distribution/policies.json` vollständig. Librewolf bringt dort bereits Datenschutz-Defaults und die Erweiterung uBlock Origin mit. Das Paket `chromalite-librewolf-policies` führt diese Basisdatei beim Bauen mit unseren Ergänzungen zusammen und installiert das Ergebnis nach `/etc/librewolf/policies/policies.json`; so bleiben die Librewolf-Defaults erhalten und unsere Werte kommen obendrauf. Nach einem Librewolf-Update das Paket neu bauen, damit die dann aktualisierte Basisdatei wieder eingeht.

Die Ergänzungen stehen in `packages/chromalite-librewolf-policies/extras.json`, das Zusammenführen macht `merge-policy.py` mit Python:

```
tools/build-local-repo.sh chromalite-librewolf-policies
tools/build-iso.sh --no-repo
```

Eingetragen sind Startseite und Standardsuche auf DuckDuckGo:

- `Homepage` mit `URL: https://duckduckgo.com/?t=ffab` und `StartPage: homepage`
- `SearchEngines` mit `Default: DuckDuckGo`

Dazu kommen fünf Erweiterungen, alle mit `installation_mode: normal_installed`: Sie werden beim ersten Start und in jedem neuen Profil automatisch von addons.mozilla.org installiert, lassen sich aber vom Benutzer deaktivieren oder entfernen (bei `force_installed` wäre beides gesperrt). Der `install_url` zeigt jeweils auf `/firefox/downloads/latest/<slug>/latest.xpi`; für die Installation beim ersten Start braucht der Browser Netz.

| Addon | GUID | AMO-Slug |
| --- | --- | --- |
| uBlock Origin | `uBlock0@raymondhill.net` | `ublock-origin` |
| Bitwarden Password Manager | `{446900e4-71c2-419f-a6a7-df9c091e268b}` | `bitwarden-password-manager` |
| Ctrl + Shift + C Should Copy | `ctrl-shift-c-copy@jeffersonscher.com` | `ctrl-shift-c-should-copy` |
| Progressive Web Apps for Firefox | `firefoxpwa@filips.si` | `pwas-for-firefox` |
| Pywalfox | `pywalfox@frewacom.org` | `pywalfox` |

Vimium ist bewusst nicht eingetragen. Die ExtensionSettings-Policy kennt nur die Modi `allowed`, `blocked`, `normal_installed` und `force_installed`; ein Schalter zum Installieren mit voreingestelltem `disabled` existiert im Policy-Schema nicht. `normal_installed` installiert und aktiviert die Erweiterung, der Benutzer müsste sie einmal von Hand deaktivieren. Da du sie nur installiert und standardmäßig deaktiviert wolltest, bleibt sie draußen.

Prüfen im Gast nach dem Start von Librewolf:

```
tools/ssh-guest.sh 'cat /etc/librewolf/policies/policies.json | head -5; ls ~/.librewolf/*.default-release/extensions/ 2>/dev/null'
```

In `about:policies` zeigt Librewolf die aktiven Policies und ob sie fehlerfrei geparst wurden. Die installierten Addons stehen in `about:addons`; das Profilverzeichnis von Librewolf liegt unter `~/.librewolf/<zufallsname>.default-release/`.

Im Dotfiles-Pack `chromalite-public` liegt derselbe Stand als Modul `librewolf-policies` (`modules/librewolf-policies/` mit `extras.json`, `merge-policy.py` und `install.sh`). Das Modul hängt von `librewolf` ab, führt beim dotman-Lauf `install.sh` aus und vergleicht die zusammengeführte Datei mit `/etc/librewolf/policies/policies.json`. Nur wenn sie sich unterscheidet, schreibt `install.sh` sie per sudo neu; sonst ist der Lauf ein No-op. Die ISO nutzt das Paket `chromalite-librewolf-policies`, das dieselbe Datei baut; Änderungen an Addons oder Startseite müssen in beiden `extras.json` nachgezogen werden.
