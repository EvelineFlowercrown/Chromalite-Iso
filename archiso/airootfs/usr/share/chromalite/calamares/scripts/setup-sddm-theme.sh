#!/usr/bin/env bash
# Konfiguriert SilentSDDM samt Hintergrund und Vorschau-wallpaper im Zielsystem.
# Aufruf im Ziel-Chroot: setup-sddm-theme.sh <user>
set -euo pipefail

user="${1:-}"
theme=/usr/share/sddm/themes/silent

[ -n "$user" ] || {
	echo "setup-sddm-theme: Benutzer fehlt" >&2
	exit 1
}
[ -d "$theme" ] || exit 0

home="$(getent passwd "$user" | cut -d: -f6)"
[ -n "$home" ] || home="/home/$user"

# install -d setzt Besitzer nur auf der letzten Verzeichnisstufe; die
# Zwischenstufen muessen daher einzeln dem Benutzer gehoeren, sonst kann
# spaeter kein Programm (~/.local/state/waypaper, chromalite) darunter anlegen.
install -d -m 0755 -o "$user" -g "$user" "$home/.local"
install -d -m 0755 -o "$user" -g "$user" "$home/.local/state"
install -d -m 0755 -o "$user" -g "$user" "$home/.local/state/sddm"
if [ -f "$theme/backgrounds/chromalite-default.jpg" ]; then
	cp -f "$theme/backgrounds/chromalite-default.jpg" "$home/.local/state/sddm/current.jpg"
	chown "$user:$user" "$home/.local/state/sddm/current.jpg"
fi
ln -sfn "$home/.local/state/sddm/current.jpg" "$theme/backgrounds/current.jpg"

python3 - <<'PY'
import re
from pathlib import Path

path = Path("/etc/sddm.conf")
lines = path.read_text().splitlines() if path.exists() else []

updates = {
	"Theme": {
		"Current": "silent",
	},
	"General": {
		"InputMethod": "qtvirtualkeyboard",
		"GreeterEnvironment": "QML2_IMPORT_PATH=/usr/share/sddm/themes/silent/components/,QT_IM_MODULE=qtvirtualkeyboard",
	},
}

blocks = [[None, []]]
for line in lines:
	m = re.match(r"^\s*\[([^\]]+)\]\s*$", line)
	if m:
		blocks.append([m.group(1), []])
	else:
		blocks[-1][1].append(line)

for section, keys in updates.items():
	found = [b for b in blocks if b[0] == section]
	if not found:
		block = [section, []]
		blocks.append(block)
		found = [block]
	for block in found:
		block[1] = [
			line for line in block[1]
			if not any(re.match(rf"^\s*{re.escape(k)}\s*=", line) for k in keys)
		]
	for key, value in keys.items():
		found[0][1].append(f"{key}={value}")

out = []
for header, body in blocks:
	if header is not None:
		out.append(f"[{header}]")
	out.extend(body)
path.write_text("\n".join(out).rstrip() + "\n")
PY
