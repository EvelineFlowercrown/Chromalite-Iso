#!/usr/bin/env bash
# Laeuft waehrend mkarchiso im Chroot des Livesystems (archiso-Support ist als
# deprecated markiert, funktioniert aber und ist der einzige Punkt, an dem
# Paketdateien im airootfs ergaenzt werden koennen). Ohne locale-gen bleibt
# /usr/lib/locale leer und LANG=en_US.UTF-8 aus /etc/locale.conf ist ungueltig;
# rofi bricht dann mit "Failed to set locale" ab und ALT+Space wirkt tot.
#
# Plymouth-Theme, plymouthd.conf und der plymouth-Hook in archiso.conf liegen
# dagegen schon vor pacstrap im Profil. Die Initramfs-Images werden von den
# Paket-Hooks waehrend pacstrap mit diesem Stand gebaut; ein mkinitcpio -P
# hier ist weder noetig noch erfolgreich (linux.preset/archiso-Preset bricht
# mit den CachyOS-Kernen ab und verhindert den fertigen ISO-Build).
set -euo pipefail
locale-gen
fc-cache -f
