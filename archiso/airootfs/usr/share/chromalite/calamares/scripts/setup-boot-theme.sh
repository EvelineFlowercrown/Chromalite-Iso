#!/usr/bin/env bash
# Aktiviert das ChromaLite-GRUB-Theme im Zielsystem. Laeuft im Calamares-Chroot
# vor dem bootloader-Modul, damit grub-mkconfig das Theme schon einbindet.
set -euo pipefail

default_grub=/etc/default/grub
[ -f "$default_grub" ] || exit 0

set_key() {
	local key="$1"
	local value="$2"
	if grep -qE "^#?${key}=" "$default_grub"; then
		sed -i -E "s|^#?${key}=.*|${key}=${value}|" "$default_grub"
	else
		printf '\n%s=%s\n' "$key" "$value" >> "$default_grub"
	fi
}

set_key GRUB_THEME '"/usr/share/grub/themes/chromalite/theme.txt"'
set_key GRUB_TERMINAL_OUTPUT '"gfxterm"'
set_key GRUB_GFXMODE '"1920x1080,auto"'
