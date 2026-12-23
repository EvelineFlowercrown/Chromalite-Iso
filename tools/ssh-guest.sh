#!/usr/bin/env bash
# SSH in die laufende Live-VM.
#
# Aufruf:
#   tools/ssh-guest.sh                  # interaktive Shell
#   tools/ssh-guest.sh 'hyprctl version'  # einzelner Befehl
#
# run_archiso leitet Host-Port 60022 auf Port 22 im Gast weiter. Drinnen laeuft
# sshd als liveuser mit dem Schluessel, der in
# archiso/airootfs/home/liveuser/.ssh/authorized_keys liegt.
#
# Host-Keys werden nicht geprueft: Die Live-ISO erzeugt bei jedem Boot neue,
# ein gespeicherter Fingerabdruck waere beim naechsten Start falsch. Der
# Zugang haengt am Schluessel, nicht am Host-Key.
set -euo pipefail

port="${CHROMALITE_SSH_PORT:-60022}"

exec ssh -p "$port" \
	-o StrictHostKeyChecking=no \
	-o UserKnownHostsFile=/dev/null \
	-o LogLevel=ERROR \
	liveuser@127.0.0.1 "$@"
