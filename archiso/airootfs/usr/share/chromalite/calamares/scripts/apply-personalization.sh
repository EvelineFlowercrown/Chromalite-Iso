#!/usr/bin/env bash
# Schreibt die im Installer gewaehlten Optionen in die Zielinstallation und
# wendet das gewaehlte Desktop-Design an.
#
# Aufruf im Ziel-Chroot:
#   apply-personalization.sh <user> <design> <knowledge>
#
# design:    chromalite | windows | custom
# knowledge: beginner | intermediate | advanced
set -euo pipefail

user="${1:-}"
design="${2:-chromalite}"
knowledge="${3:-beginner}"

[ -n "$user" ] || {
	echo "apply-personalization: Benutzer fehlt" >&2
	exit 1
}

home="$(getent passwd "$user" | cut -d: -f6)"
[ -n "$home" ] || home="/home/$user"

case "$design" in
	chromalite|windows|custom) ;;
	*) design="chromalite" ;;
esac

case "$knowledge" in
	beginner|intermediate|advanced) ;;
	*) knowledge="beginner" ;;
esac

install -d -o "$user" -g "$user" "$home/.config/chromalite"
install -d -o "$user" -g "$user" "$home/.config/chromashell"
install -d -o "$user" -g "$user" "$home/.config/hypr/source"

python3 - "$home" "$design" "$knowledge" <<'PY'
import json
import os
import sys
from pathlib import Path

home = Path(sys.argv[1])
design = sys.argv[2]
knowledge = sys.argv[3]

choices_path = home / ".config/chromalite/install-choices.json"
choices = {}
if choices_path.exists():
	try:
		choices = json.loads(choices_path.read_text())
	except Exception:
		choices = {}
choices.update({
	"version": 1,
	"design": design,
	"linux_knowledge": knowledge,
})
choices_path.parent.mkdir(parents=True, exist_ok=True)
choices_path.write_text(json.dumps(choices, indent=2, ensure_ascii=False) + "\n")

if design == "windows":
	settings_path = home / ".config/chromashell/settings.json"
	settings = {}
	if settings_path.exists():
		try:
			settings = json.loads(settings_path.read_text())
		except Exception:
			settings = {}
	settings.update({
		"bar_position": "bottom",
		"windows_float": True,
		"windows_bars": True,
	})
	settings_path.parent.mkdir(parents=True, exist_ok=True)
	settings_path.write_text(json.dumps(settings, indent=2, ensure_ascii=False) + "\n")
PY

chown -R "$user:$user" "$home/.config/chromalite" "$home/.config/chromashell"

# Vault-Verzeichnisse und -Launcher aus dem Dotfiles-Modul `vault` anlegen.
# Der Offline-Installer kopiert nur /etc/skel und fuehrt keine Modul-Skripte
# aus; ohne diese Schritte fehlen ~/Vault.desktop und der Menue-Eintrag.
vault_dir="$home/.local/share/chromalite/vault"
install -d -m 0700 -o "$user" -g "$user" "$vault_dir/encrypted"
install -d -m 0755 -o "$user" -g "$user" "$vault_dir/plain"
install -d -m 0755 -o "$user" -g "$user" "$home/.local/share/applications"
vault_helper="$home/.local/bin/chromalite-vault"
write_vault_desktop() {
	local target="$1"
	cat > "$target" <<EOF
[Desktop Entry]
Type=Application
Version=1.0
Name=Vault
Comment=Unlock the encrypted gocryptfs vault
Comment[de]=Verschluesselten gocryptfs-Vault entsperren
Exec="$vault_helper" open
Icon=folder-locked
Terminal=false
Categories=System;Security;
StartupNotify=false
Actions=lock;

[Desktop Action lock]
Name=Lock vault
Name[de]=Vault sperren
Exec="$vault_helper" close
EOF
	chmod 755 "$target"
	chown "$user:$user" "$target"
}
write_vault_desktop "$home/Vault.desktop"
write_vault_desktop "$home/.local/share/applications/vault.desktop"

if [ "$design" = "custom" ]; then
	install -d -o "$user" -g "$user" "$home/.config/chromalite"
	touch "$home/.config/chromalite/custom-firstrun"
	chown "$user:$user" "$home/.config/chromalite/custom-firstrun"

	autostart="$home/.config/hypr/source/autostart.lua"
	if [ -f "$autostart" ] && ! grep -q 'chromalite-custom-firstrun' "$autostart"; then
		cat >> "$autostart" <<'LUA'

-- ChromaLite: nach der Design-Wahl "Custom" im Installer einmalig die
-- Chromashell-Einstellungen oeffnen (Merker wird danach entfernt).
hl.on("hyprland.start", function()
	hl.exec_cmd("if [ -f $HOME/.config/chromalite/custom-firstrun ]; then rm -f $HOME/.config/chromalite/custom-firstrun; (sleep 4; chromashell-settings) & fi")
end)
LUA
		chown "$user:$user" "$autostart"
	fi
fi
