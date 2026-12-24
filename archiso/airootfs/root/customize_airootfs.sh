#!/usr/bin/env bash
# Laeuft waehrend mkarchiso im Chroot des Livesystems (archiso-Support ist als
# deprecated markiert, funktioniert aber und ist der einzige Punkt, an dem
# Paketdateien im airootfs ergaenzt werden koennen). Ohne locale-gen bleibt
# /usr/lib/locale leer und LANG=en_US.UTF-8 aus /etc/locale.conf ist ungueltig;
# rofi bricht dann mit "Failed to set locale" ab und ALT+Space wirkt tot.
set -euo pipefail
locale-gen

# Plymouth-Theme fuer den Boot-Splash: Konfiguration setzen und Initramfs
# nachbauen, damit das Theme und der plymouth-Hook sicher in beiden Kernen
# landen (die Paket-Hooks liefen schon waehrend pacstrap).
cat > /etc/plymouth/plymouthd.conf <<'PLYEOF'
[Daemon]
UseSimpledrm=1
Theme=chromalite
PLYEOF
mkinitcpio -P
