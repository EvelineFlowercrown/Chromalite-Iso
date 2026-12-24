#!/usr/bin/env bash
# Laeuft waehrend mkarchiso im Chroot des Livesystems (archiso-Support ist als
# deprecated markiert, funktioniert aber und ist der einzige Punkt, an dem
# Paketdateien im airootfs ergaenzt werden koennen). Ohne locale-gen bleibt
# /usr/lib/locale leer und LANG=en_US.UTF-8 aus /etc/locale.conf ist ungueltig;
# rofi bricht dann mit "Failed to set locale" ab und ALT+Space wirkt tot.
set -euo pipefail
locale-gen
