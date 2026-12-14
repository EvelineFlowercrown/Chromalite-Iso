#!/usr/bin/env bash
# Startet eine gebaute ISO in QEMU.
#
# Aufruf:
#   tools/test-iso.sh                 # neueste ISO, UEFI
#   tools/test-iso.sh --bios          # neueste ISO, BIOS/Syslinux
#   tools/test-iso.sh out/foo.iso     # bestimmte ISO
#
# Bewusst ohne sudo: run_archiso braucht keine root-Rechte. Als root fehlt
# XDG_RUNTIME_DIR, und qemu bricht dann mit "XDG_RUNTIME_DIR not set" ab,
# weil seine Audio-Ausgabe ueber PipeWire/Pulse laeuft.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
boot=()
iso=""

for arg in "$@"; do
	case "$arg" in
	--bios) boot=(-b) ;;
	-*) echo "unbekannte Option: $arg" >&2; exit 2 ;;
	*) iso="$arg" ;;
	esac
done

if [ -z "$iso" ]; then
	iso="$(ls -t "$REPO"/out/*.iso 2>/dev/null | head -1)"
fi
if [ -z "$iso" ] || [ ! -f "$iso" ]; then
	echo "keine ISO gefunden; erst tools/build-iso.sh laufen lassen" >&2
	exit 1
fi

for tool in run_archiso qemu-system-x86_64; do
	if ! command -v "$tool" >/dev/null 2>&1; then
		echo "fehlt: $tool" >&2
		echo "Installieren: sudo pacman -S --needed archiso qemu-desktop edk2-ovmf" >&2
		exit 1
	fi
done

echo "starte $iso"
exec run_archiso ${boot[@]+"${boot[@]}"} -i "$iso"
