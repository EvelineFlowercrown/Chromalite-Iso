#!/usr/bin/env bash
# Startet eine gebaute ISO in QEMU, standardmaessig mit einer 30-GB-Testplatte
# (out/test-disk.qcow2), auf die der Calamares-Installer installieren kann.
#
# Aufruf:
#   tools/test-iso.sh                 # neueste ISO + Testplatte, UEFI
#   tools/test-iso.sh --bios          # neueste ISO + Testplatte, BIOS/Syslinux
#   tools/test-iso.sh --no-disk       # nur ISO, ohne Testplatte
#   tools/test-iso.sh --disk-only     # nur die Testplatte booten (installiertes System)
#   tools/test-iso.sh --reset-disk    # Testplatte neu anlegen (loescht Installation)
#   tools/test-iso.sh --disk FILE     # andere Platten-Image-Datei verwenden
#   tools/test-iso.sh out/foo.iso     # bestimmte ISO
#
# Bewusst ohne sudo: QEMU braucht keine root-Rechte. Als root fehlt
# XDG_RUNTIME_DIR, und qemu bricht dann mit "XDG_RUNTIME_DIR not set" ab,
# weil seine Audio-Ausgabe ueber PipeWire/Pulse laeuft.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
boot_type=uefi
use_disk=1
disk_only=0
reset_disk=0
disk="$REPO/out/test-disk.qcow2"
iso=""

while [ "$#" -gt 0 ]; do
	case "$1" in
	--bios) boot_type=bios ;;
	--no-disk) use_disk=0 ;;
	--disk-only) disk_only=1 ;;
	--reset-disk) reset_disk=1 ;;
	--disk) shift; disk="${1:?--disk braucht einen Pfad}" ;;
	-*) echo "unbekannte Option: $1" >&2; exit 2 ;;
	*) iso="$1" ;;
	esac
	shift
done

if [ "$disk_only" = 0 ]; then
	if [ -z "$iso" ]; then
		iso="$(ls -t "$REPO"/out/*.iso 2>/dev/null | head -1)"
	fi
	if [ -z "$iso" ] || [ ! -f "$iso" ]; then
		echo "keine ISO gefunden; erst tools/build-iso.sh laufen lassen" >&2
		exit 1
	fi
fi

for tool in qemu-system-x86_64 qemu-img; do
	command -v "$tool" >/dev/null 2>&1 || {
		echo "fehlt: $tool" >&2
		echo "Installieren: sudo pacman -S --needed qemu-desktop edk2-ovmf" >&2
		exit 1
	}
done

if [ "$use_disk" = 1 ]; then
	if [ "$reset_disk" = 1 ] && [ -f "$disk" ]; then
		rm -f "$disk"
	fi
	if [ ! -f "$disk" ]; then
		echo "lege Testplatte an: $disk (30G, qcow2)"
		qemu-img create -f qcow2 "$disk" 30G >/dev/null
	fi
fi

qemu_args=(
	-machine "type=q35,smm=on,usb=on,pcspk-audiodev=snd0"
	-cpu max
	-smp 4
	-global ICH9-LPC.disable_s3=1
	-vga virtio
	-m "size=3072,slots=0,maxmem=$((3072*1024*1024))"
	-k en-us
	-name "chromalite-test,process=chromalite_test"
	-device virtio-scsi-pci,id=scsi0
	-display sdl
	-audiodev pa,id=snd0
	-device ich9-intel-hda
	-device hda-output,audiodev=snd0
	-device virtio-net-pci,romfile=,netdev=net0
	-netdev user,id=net0,hostfwd=tcp::60022-:22
	-device qemu-xhci
	-device usb-kbd
	-device usb-mouse
	-device usb-tablet
	-serial stdio
	-no-reboot
)
if command -v kvm-ok >/dev/null 2>&1 || [ -w /dev/kvm ]; then
	qemu_args+=(-enable-kvm)
fi

if [ "$boot_type" = uefi ]; then
	ovmf_code=/usr/share/edk2/x64/OVMF_CODE.secboot.4m.fd
	ovmf_vars_src=/usr/share/edk2/x64/OVMF_VARS.4m.fd
	[ -f "$ovmf_code" ] || { echo "fehlt: $ovmf_code (edk2-ovmf)" >&2; exit 1; }
	tmpdir="$(mktemp -d "${TMPDIR:-/tmp}/chromalite-vm.XXXXXX")"
	trap 'rm -rf "$tmpdir"' EXIT
	cp "$ovmf_vars_src" "$tmpdir/OVMF_VARS.4m.fd"
	qemu_args+=(
		-drive "if=pflash,format=raw,unit=0,file=$ovmf_code,read-only=on"
		-drive "if=pflash,format=raw,unit=1,file=$tmpdir/OVMF_VARS.4m.fd"
		-global driver=cfi.pflash01,property=secure,value=off
	)
else
	qemu_args=(
		-machine "type=pc,usb=on,pcspk-audiodev=snd0"
		-cpu max
		-smp 4
		-vga virtio
		-m "size=3072,slots=0,maxmem=$((3072*1024*1024))"
		-k en-us
		-name "chromalite-test,process=chromalite_test"
		-device virtio-scsi-pci,id=scsi0
		-display sdl
		-audiodev pa,id=snd0
		-device ich9-intel-hda
		-device hda-output,audiodev=snd0
		-device virtio-net-pci,romfile=,netdev=net0
		-netdev user,id=net0,hostfwd=tcp::60022-:22
		-device qemu-xhci
		-device usb-kbd
		-device usb-mouse
		-device usb-tablet
		-serial stdio
		-no-reboot
	)
	if [ -w /dev/kvm ]; then qemu_args+=(-enable-kvm); fi
fi

if [ "$disk_only" = 0 ]; then
	qemu_args+=(
		-boot "order=d,menu=on,reboot-timeout=5000"
		-device scsi-cd,bus=scsi0.0,drive=cdrom0
		-drive "id=cdrom0,if=none,format=raw,media=cdrom,read-only=on,file=$iso"
	)
else
	qemu_args+=(-boot "order=c,menu=on,reboot-timeout=5000")
fi

if [ "$use_disk" = 1 ]; then
	qemu_args+=(
		-device scsi-hd,bus=scsi0.0,drive=hd0
		-drive "id=hd0,if=none,format=qcow2,file=$disk"
	)
fi

if [ "$disk_only" = 0 ]; then
	echo "starte ${iso} mit Testplatte ${disk}"
else
	echo "starte installiertes System von ${disk}"
fi
exec qemu-system-x86_64 "${qemu_args[@]}"
