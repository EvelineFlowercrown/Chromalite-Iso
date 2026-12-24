#!/usr/bin/env bash
# Baut die ChromaLite-Live-ISO.
#
# Aufruf (aus dem Repo-Wurzelverzeichnis):
#   tools/build-iso.sh            # Paketliste + Dotfiles aktualisieren, bauen
#   tools/build-iso.sh --no-sync  # nur bauen (schneller beim Debuggen)
#
# mkarchiso braucht root (pacstrap, chroot, mount). Das Skript startet sich
# selbst per sudo neu, wenn es als normaler Benutzer laeuft.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CHROMALITE_SRC="${CHROMALITE_SRC:-$REPO/../chromalite-public}"
SYNC=1

for arg in "$@"; do
	case "$arg" in
	--no-sync) SYNC=0 ;;
	*) echo "unbekannte Option: $arg" >&2; exit 2 ;;
	esac
done

if [ ! -d "$CHROMALITE_SRC/modules" ] && [ "$SYNC" = 1 ]; then
	echo "chromalite-public nicht gefunden: $CHROMALITE_SRC" >&2
	echo "Pfad per CHROMALITE_SRC=<Pfad|string> setzen." >&2
	exit 1
fi

for tool in mkarchiso mksquashfs xorriso pacstrap grub-mkstandalone mkfs.vfat mmd; do
	if ! command -v "$tool" >/dev/null 2>&1; then
		echo "fehlt: $tool" >&2
		echo "Installieren: sudo pacman -S --needed archiso squashfs-tools libisoburn arch-install-scripts mtools dosfstools grub" >&2
		exit 1
	fi
done

if [ "$SYNC" = 1 ]; then
	python3 "$REPO/tools/gen-packages.py" --modules "$CHROMALITE_SRC/modules"
	python3 "$REPO/tools/sync-dotfiles.py" --source "$CHROMALITE_SRC" --clean
	{
		echo "CHROMALITE_BUILD=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
		echo "CHROMALITE_DOTFILES=$(git -C "$CHROMALITE_SRC" rev-parse --short HEAD 2>/dev/null || echo unbekannt)"
	} > "$REPO/archiso/airootfs/etc/chromalite-release"
fi

if [ "$(id -u)" -ne 0 ]; then
	exec sudo "$0" --no-sync
fi

cd "$REPO"

# mkarchiso legt in work/ Marker-Dateien an (base._make_packages usw.) und
# ueberspringt jeden Schritt, dessen Marker schon da ist. Ein zweiter Build
# mit demselben work/-Verzeichnis wuerde deshalb nichts tun und die alte ISO
# unveraendert stehen lassen. Deshalb vor jedem Build leeren.
rm -rf -- "$REPO/work"
mkarchiso -v -w work -o out archiso

# mkarchiso laeuft als root. work/ und out/ sollen danach wieder dem
# aufrufenden Benutzer gehoeren, sonst laesst sich weder aufraeumen noch die
# ISO ohne sudo lesen.
owner="${SUDO_USER:-root}"
chown -R "$owner:" "$REPO/work" "$REPO/out"

echo "ISO: $(ls -t "$REPO"/out/*.iso | head -1)"
