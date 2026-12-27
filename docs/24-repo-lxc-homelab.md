# Signiertes ChromaLite-Repo im Homelab-LXC

Dieses Dokument beschreibt, wie ein bestehendes Homelab einen kleinen
LXC-Container fuer das signierte Paket-Repo `[chromalite]` bereitstellt. Der
Container liefert nur statische Dateien ueber HTTPS aus; Pakete bauen und
signieren wir auf unserer Seite (Pi oder Build-Rechner). Der Betreiber des
Homelabs braucht dafuer kein Arch- oder GPG-Wissen.

## Ueberblick

```
Build (GitHub Actions oder Arch-Rechner)
        |  Pakete fuer v2 / v3 / v4 / znver4
        v
Pi (24/7): GPG-Schluessel, repo-add --sign, rsync
        |
        |  rsync ueber SSH (deploy-User)
        v
Homelab-LXC: nginx, /srv/chromalite-repo/<variante>/
        ^
        |  HTTPS
Zielsysteme: pacman [chromalite] + Signaturpruefung
```

Warum getrennt: Der Web-Container braucht keinen privaten GPG-Schluessel.
Wenn der Container kompromittiert wird, kann niemand gueltige Pakete
nachschieben. Der Schluessel bleibt auf dem Pi oder einem Admin-Rechner in
einem nur fuer root lesbaren Verzeichnis.

Die offiziellen Arch-/CachyOS-Repos werden **nicht** gespiegelt. Der LXC
hostet nur die eigenen Chroma-Pakete (aktuell 11 Pakete pro Variante).

## Groesse und Ressourcen

| Posten | Wert |
| --- | --- |
| Ein Varianten-Repo (11 Pakete, v2) | ca. 92 MB, davon 83 MB `chromashell` |
| Vier Varianten (v2, v3, v4, znver4) | ca. 370 MB |
| Mit zwei alten Paketstaenden | ca. 1–2 GB |
| Optional zwei ISOs im gleichen Container | zusaetzlich ca. 5–10 GB |
| LXC ohne ISO-Ablage | 1 vCPU, 512 MB RAM, 16 GB Disk |
| LXC mit ISO-Ablage | 1 vCPU, 1 GB RAM, 32 GB Disk |
| Separater Arch-Build-Container (falls nicht GitHub Actions) | 4 vCPU, 8 GB RAM, 50–60 GB Disk |
| Bandbreite | ein Update meist wenige Pakete; `chromashell` ca. 83 MB pro Variante; bei wenigen Nutzern unkritisch |

Der Container ist statisch und schlank; der Plattenplatz ist wichtiger als
CPU oder RAM. Fuer Backups reicht ein taegliches `rsync` des Repo-Ordners
auf ein anderes Ziel im Homelab. Der GPG-Schluessel wird getrennt und
verschluesselt gesichert.

## Was der Homelab-Betreiber bereitstellt

1. Einen unprivilegierten LXC mit Debian 12 oder 13 und systemd.
2. Eine interne IP, optional eine feste DHCP-Reservierung.
3. Einen DNS-Namen, zum Beispiel `repo.chromalite.example`, der auf den
   Reverse Proxy oder den Container zeigt.
4. HTTPS auf Port 443. Entweder uebernimmt das ein vorhandener Reverse
   Proxy im Homelab (dann reicht HTTP auf einem internen Port im LXC), oder
   der LXC bekommt selbst ein Let's-Encrypt-Zertifikat.
5. Einen SSH-Benutzer `deploy` mit Key-Authentifizierung fuer `rsync` in
   `/srv/chromalite-repo/`. Kein root-Login, kein Passwort-Login.
6. Zugriff auf Port 443 von aussen fuer die Zielsysteme. Falls der Anschluss
   hinter CGNAT oder einer dynamischen IP sitzt, uebernimmt der vorhandene
   Reverse Proxy oder ein Tunnel den oeffentlichen Zugang.

Was wir liefern: einen oeffentlichen SSH-Key fuer `deploy`, die
Varianten-Ordner, die Pakete und die signierten Repo-Datenbanken. Der
Betreiber muss keine Pakete bauen und keine Schluessel importieren.

## Schritt 1: LXC anlegen

Beispiel fuer Proxmox auf dem Host (Werte anpassen: Storage, Bridge, ID):

```
pct create 120 local:vztmpl/debian-13-standard_13.0-1_amd64.tar.zst \
  --hostname chromalite-repo \
  --cores 1 --memory 512 --swap 512 \
  --rootfs local-lvm:16 \
  --net0 name=eth0,bridge=vmbr0,ip=dhcp \
  --unprivileged 1 --onboot 1 --features nesting=1
pct start 120
pct exec 120 -- bash
```

Fuer einen reinen Dateiserver reicht diese Groesse. Fuer die ISO-Ablage
die Disk auf 32 GB erhoehen. Die IP im Router fest reservieren oder in der
Container-Konfiguration statisch setzen.

## Schritt 2: Pakete und Verzeichnisse im LXC

Im Container als root:

```
apt update && apt full-upgrade -y
apt install -y nginx rsync openssh-server unattended-upgrades curl
systemctl enable --now nginx ssh
```

`ufw` in einem unprivilegierten LXC scheitert oft an fehlenden
Kernel-Rechten. Firewall-Regeln besser im Proxmox-Host oder im Reverse
Proxy pflegen.

Benutzer und Ablage anlegen:

```
useradd --create-home --shell /bin/bash deploy
mkdir -p /srv/chromalite-repo/{x86_64,x86_64_v3,x86_64_v4,znver4}
chown -R deploy:deploy /srv/chromalite-repo
chmod -R u=rwX,g=rX,o=rX /srv/chromalite-repo
```

Die Varianten bedeuten:

| Ordner | CPU-Stufe |
| --- | --- |
| `x86_64` | x86-64-v2 (ISO-Basis und aeltere CPUs) |
| `x86_64_v3` | x86-64-v3 |
| `x86_64_v4` | x86-64-v4 |
| `znver4` | AMD Zen 4/5 |

Jeder Ordner bekommt spaeter `chromalite.db`, `chromalite.db.sig`,
`chromalite.files`, `chromalite.files.sig` sowie die Pakete
`*.pkg.tar.zst` mit passenden `.sig`-Dateien.

## Schritt 3: SSH-Zugang fuer die Veroeffentlichung

Auf unserem Pi oder Admin-Rechner einen Schluessel erzeugen:

```
ssh-keygen -t ed25519 -f ~/.ssh/chromalite-repo -C "chromalite repo deploy"
```

Den Inhalt von `~/.ssh/chromalite-repo.pub` an den Betreiber geben. Im LXC
als `deploy` eintragen:

```
mkdir -p /home/deploy/.ssh
chmod 700 /home/deploy/.ssh
echo '<OEFFENTLICHER-SCHLUESSEL>' >> /home/deploy/.ssh/authorized_keys
chmod 600 /home/deploy/.ssh/authorized_keys
chown -R deploy:deploy /home/deploy/.ssh
```

Optional einschraenken: In `authorized_keys` vor den Schluessel
`from="<IP-ODER-NETZ>",no-agent-forwarding,no-port-forwarding,no-pty` setzen.
Wer nur schreiben darf, kann zusaetzlich `rrsync -wo /srv/chromalite-repo`
als Einschraenkung verwenden; fuer den Anfang reicht ein eigener
`deploy`-Benutzer ohne root-Rechte.

Test von unserem Rechner:

```
ssh -i ~/.ssh/chromalite-repo deploy@<LXC-ADRESSE> 'ls -ld /srv/chromalite-repo'
```

## Schritt 4: nginx einrichten

Variante A: Der LXC macht selbst HTTPS. Dann Port 80/443 im Homelab
weiterleiten und Zertifikat im Container holen:

```
cat >/etc/nginx/sites-available/chromalite-repo <<'EOF'
server {
    listen 80;
    listen [::]:80;
    server_name repo.<DOMAIN>;

    root /srv/chromalite-repo;
    autoindex off;

    location ~ /\. { deny all; }

    location / {
        try_files $uri =404;
    }
}
EOF
rm -f /etc/nginx/sites-enabled/default
ln -s /etc/nginx/sites-available/chromalite-repo /etc/nginx/sites-enabled/chromalite-repo
nginx -t
systemctl reload nginx
apt install -y certbot python3-certbot-nginx
certbot --nginx -d repo.<DOMAIN>
```

Variante B: Ein Reverse Proxy im Homelab beendet TLS und leitet auf den
LXC weiter. Dann hoert nginx im LXC nur intern auf Port 80 (oder 8080) und
der Proxy bekommt den Hostnamen `repo.<DOMAIN>`. In dem Fall kein
`certbot` im Container; der Betreiber traegt den Proxy-Eintrag selbst ein.
Der Proxy muss die Pfade unveraendert weitergeben und darf keine
Verzeichnisliste erzwingen.

Test vom Admin-Rechner:

```
curl -fsSI https://repo.<DOMAIN>/chromalite/x86_64/chromalite.db || true
```

Solange noch nichts hochgeladen ist, ist ein 404 normal; wichtig ist, dass
DNS, TLS und nginx antworten.

## Schritt 5: GPG-Schluessel und Veroeffentlichung auf unserer Seite

Diese Schritte laufen auf dem Pi oder einem Admin-Rechner, **nicht** im
Web-LXC. Beim ersten Mal:

```
export GNUPGHOME="$HOME/.config/chromalite-repo/gnupg"
mkdir -p "$GNUPGHOME"
chmod 700 "$GNUPGHOME"
gpg --batch --generate-key <<'EOF'
Key-Type: RSA
Key-Length: 4096
Subkey-Type: RSA
Subkey-Length: 4096
Name-Real: ChromaLite Repository
Name-Email: repo@<DOMAIN>
Expire-Date: 5y
%no-protection
%commit
EOF
KEYID=$(gpg --list-keys --with-colons "repo@<DOMAIN>" | awk -F: '/^pub/ {print $5; exit}')
echo "$KEYID"
```

`%no-protection` ist nur fuer den automatisierten Betrieb gedacht und
bedeutet: Der Schluessel liegt ohne Passphrase in `GNUPGHOME`. Das
Verzeichnis muss root-only sein und darf nie in den Web-Container kopiert
werden. Besser ist eine Passphrase mit `gpg-agent` oder ein Schluessel auf
einem YubiKey; fuer den ersten Aufbau ist die root-only-Ablage auf dem Pi
vertretbar. Auf jeden Fall einmal verschluesselt exportieren:

```
gpg --export-secret-keys --armor "$KEYID" > chromalite-repo-secret.asc
gpg --armor --export "$KEYID" > chromalite-repo.asc
gpg --gen-revoke "$KEYID" > chromalite-repo-revoke.asc
```

Die letzten zwei Dateien sind fuer Clients und fuer den Notfall; die
geheime Datei gehoert in einen Passwortmanager oder auf einen Offline-Stick,
nicht ins Repo.

Pakete bauen (Beispiel v3; analog v2/v4/znver4):

```
cd chromalite-iso
CHROMALITE_MARCH=x86-64-v3 CHROMALITE_REPO_DIR=repo-v3 tools/build-local-repo.sh
```

Alle Pakete signieren und die Datenbank signieren:

```
cd repo-v3
for pkg in *.pkg.tar.zst; do
    gpg --batch --yes --local-user "$KEYID" --detach-sign --no-armor "$pkg"
done
repo-add --sign --key "$KEYID" --remove chromalite.db.tar.gz *.pkg.tar.zst
```

`repo-add --sign` erzeugt die signierte Datenbank und `.db.sig` /
`.files.sig`; die `.sig`-Dateien der Pakete entstehen mit `gpg --detach-sign`.
Vor dem ersten Upload pruefen:

```
gpg --verify chromalite.db.sig chromalite.db
ls -l chromalite.db* chromalite.files* *.sig
```

## Schritt 6: Hochladen

Pakete zuerst hochladen, dann die Datenbank schalten, damit Clients keine
Datenbank sehen, deren Pakete noch fehlen. Aus dem Varianten-Ordner:

```
rsync -av -e "ssh -i ~/.ssh/chromalite-repo" \
  --include='*.pkg.tar.zst' --include='*.pkg.tar.zst.sig' --exclude='*' \
  ./ deploy@<LXC-ADRESSE>:/srv/chromalite-repo/x86_64_v3/

rsync -av --copy-links --delay-updates -e "ssh -i ~/.ssh/chromalite-repo" \
  ./chromalite.db ./chromalite.db.sig \
  ./chromalite.files ./chromalite.files.sig \
  deploy@<LXC-ADRESSE>:/srv/chromalite-repo/x86_64_v3/
```

Alte Pakete nicht sofort loeschen, solange ein Client mitten im Download
sein koennte; nach ein bis zwei Tagen mit einem gezielten `rsync --delete`
oder von Hand aufraeumen. Fuer den Anfang reicht es, nur die jeweils
aktuelle Version zu halten und alte Dateien gelegentlich zu entfernen.

Der Betreiber muss den Inhalt von `/srv/chromalite-repo/` nicht anfassen.
Wenn unser Upload ueber `rsync` laeuft, bleiben Rechte und Dateien so, wie
wir sie schicken.

## Schritt 7: Client-Seite und Abnahme

Auf einem Testsystem den oeffentlichen Schluessel importieren:

```
sudo pacman-key --add chromalite-repo.asc
sudo pacman-key --lsign-key "<FINGERPRINT>"
```

In `/etc/pacman.conf` den passenden Varianten-Eintrag setzen, zum Beispiel
fuer v3:

```
[chromalite]
SigLevel = Required DatabaseOptional
Server = https://repo.<DOMAIN>/chromalite/x86_64_v3
```

Dann testen:

```
sudo pacman -Sy
pacman -Si chromashell
sudo pacman -S chromashell
```

`pacman` muss die Paket- und Datenbanksignaturen akzeptieren; bei
`gpg --verify` auf dem Server und ohne Fehlermeldung in `pacman` ist die
Kette vollstaendig. Fuer die ISO wird der oeffentliche Schluessel spaeter
mit in den Keyring gelegt, damit der Benutzer nichts importieren muss.

## Was der Betreiber spaeter noch einrichten sollte

- Taegliches Backup von `/srv/chromalite-repo/` (Proxmox-Backup oder
  `rsync` auf ein zweites Ziel).
- Automatische Debian-Sicherheitsupdates im Container
  (`unattended-upgrades` ist aktiviert).
- Logrotate fuer nginx; bei oeffentlichem Zugriff Rate-Limits oder
  Fail2ban fuer SSH nur, falls SSH ueberhaupt von aussen erreichbar ist.
- Monitoring: HTTP-Status auf `https://repo.<DOMAIN>/` und Plattenplatz
  des Containers.
- Kein `autoindex`, keine Verzeichnisliste; der Container enthaelt nur
  Pakete oeffentlicher Software.
- Wenn ein eigener Reverse Proxy TLS macht: Zertifikat und Hostname dort
  pflegen, im LXC nur HTTP auf dem internen Port.

## Optionale Variante: alles in einem Arch-LXC

Wenn der Betreiber kein externes Signieren will, kann ein einzelner
Arch-Linux-LXC auch `repo-add` und GPG enthalten. Dafuer im Arch-LXC
`nginx`, `rsync`, `gnupg` installieren, den Schluessel unter
`/root/.gnupg` erzeugen und die Signierbefehle aus Schritt 5 dort
ausfuehren. Pakete muessen dann vorher unsigniert in einen
Staging-Ordner hochgeladen werden. Diese Variante ist einfacher zu
erklaeren, legt aber den privaten Schluessel auf dem Web-Container; die
getrennte Variante mit Pi als Signierer ist langfristig sicherer.
