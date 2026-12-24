# GSettings, GTK-Theme und Cursor im Livesystem

Die Dotfiles setzen im Modul `system` per `gsettings` das Terminal auf Kitty, das GTK-Theme auf `adw-gtk3-dark`, den Farbschema-Modus auf dunkel, die Icon-Themes auf `Papirus-Dark` und den Cursor auf `Bibata-Modern-Classic` mit Größe 24. Ausserdem lädt das Modul das Cursor-Theme von GitHub nach `~/.local/share/icons`. Dieses `script:` aus `module.yaml` läuft im ISO-Build nicht, weil `tools/sync-dotfiles.py` nur die `stow`-Pfade in den Skel kopiert. Ohne die Werte zeigte das Livesystem deshalb das Standard-GTK-Theme und den Fallback-Cursor.

## Warum ein dconf-System-Datenbank-Paket

GSettings liest seine Werte normalerweise aus der Benutzer-Datenbank unter `~/.config/dconf/user`. Für ein Livesystem mit frischem Home bei jedem Boot ist es sauberer, die Werte als systemweite Standardwerte in eine dconf-Datenbank zu legen. dconf liest mehrere Quellen laut Profil `/etc/dconf/profile/user`: zuerst die Benutzer-Datenbank (`user-db:user`), danach die lokale System-Datenbank (`system-db:local`). Ein Schreibzugriff durch den Benutzer landete in der Benutzer-Datenbank und überschreibt den Systemwert weiterhin.

Das Paket `chromalite-settings` bringt drei Dinge mit:

- `/etc/dconf/profile/user` bindet `user-db:user` und `system-db:local` ein.
- `/etc/dconf/db/local.d/00-chromalite` enthält die sechs Schlüssel im Keyfile-Format von dconf.
- `/etc/dconf/db/local` ist die vorkompilierte binäre Datenbank. Sie entsteht im `package()` des PKGBUILDs mit `dconf compile`, damit im Zielsystem kein `dconf update`-Dienst laufen muss.

Die Datei `packages/chromalite-settings/00-chromalite`:

```
[org/cinnamon/desktop/applications/terminal]
exec='kitty'

[org/gnome/desktop/interface]
gtk-theme='adw-gtk3-dark'
color-scheme='prefer-dark'
icon-theme='Papirus-Dark'
cursor-theme='Bibata-Modern-Classic'
cursor-size=24
```

`org.cinnamon.desktop.default-applications.terminal` kommt aus `cinnamon-desktop`, das die Live-ISO ohnehin über `nemo` bekommt. Der Pfad in der dconf-Datei heißt `/org/cinnamon/desktop/applications/terminal/` und nicht wie die Schema-Kennung `default-applications`; mit dem falschen Pfad bleibt der Schema-Default `velocitty` aktiv, obwohl `dconf dump` den Wert `kitty` an der anderen Stelle zeigt. `dconf` und `gsettings-desktop-schemas` stehen als Paketabhängigkeiten in `chromalite-settings`, dazu `adw-gtk-theme`, `papirus-icon-theme` und `bibata-cursor-theme`.

Der Cursor wird nicht mehr von einem Install-Skript nach `~/.local/share/icons` geladen: `bibata-cursor-theme` 2.0.7 liegt im CachyOS-Repository und wird als Abhängigkeit mitinstalliert, das Theme landet unter `/usr/share/icons/Bibata-Modern-Classic`. Die Hyprland-Umgebung setzt `XCURSOR_THEME=Bibata-Modern-Classic` und `XCURSOR_SIZE=24` ohnehin aus `environment_variables.lua`, GTK liest die Cursorwerte aus der GSettings-Datenbank.

## Prüfen

Die kompilierte Datenbank lässt sich auf dem Host testen, ohne sie zu installieren:

```
d=$(mktemp -d)
mkdir "$d/kf"
cp packages/chromalite-settings/00-chromalite "$d/kf/"
dconf compile "$d/local" "$d/kf"
printf 'file-db:%s/local\n' "$d" > "$d/profile"
DCONF_PROFILE="$d/profile" gsettings get org.gnome.desktop.interface gtk-theme
rm -rf "$d"
```

Erwartet wird `'adw-gtk3-dark'`. Im gebooteten Livesystem stehen die Werte nach dem Login in `gsettings get` und `dconf dump /org/gnome/desktop/interface/` bereit.

## Bauen

Das Paket baut ohne Rust und ohne Quellklon. Nach Änderungen an `00-chromalite` oder am Profil reicht:

```
tools/build-local-repo.sh chromalite-settings
tools/build-iso.sh --no-repo
```
