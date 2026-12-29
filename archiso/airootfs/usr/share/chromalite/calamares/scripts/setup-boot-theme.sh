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

# Theme zusaetzlich direkt unter /boot/grub ablegen: GRUB kann es dann
# unabhaengig vom /usr-Pfad und vom Chroot-Device zuverlaessig finden.
theme_src=/usr/share/grub/themes/chromalite
theme_dst=/boot/grub/themes/chromalite
theme_path="$theme_dst/theme.txt"
if [ -d "$theme_src" ]; then
	install -d /boot/grub/themes
	rm -rf "$theme_dst"
	cp -a "$theme_src" "$theme_dst"
else
	theme_path="$theme_src/theme.txt"
fi

set_key GRUB_THEME "\"$theme_path\""
set_key GRUB_TERMINAL_OUTPUT '"gfxterm"'
set_key GRUB_GFXMODE '"1920x1080,auto"'
