#!/usr/bin/env bash
# Baut die ChromaLite-Live-ISO.
#
# Aufruf (aus dem Repo-Wurzelverzeichnis):
#   tools/build-iso.sh            # Pakete, Paketliste + Dotfiles aktualisieren, bauen
#   tools/build-iso.sh --no-sync  # Pakete bauen, Dotfiles nicht neu syncen
#   tools/build-iso.sh --no-repo  # lokales Repo nicht neu bauen (repo/ wiederverwenden)
#
# mkarchiso braucht root (pacstrap, chroot, mount). Das Skript startet sich
# selbst per sudo neu, wenn es als normaler Benutzer laeuft.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CHROMALITE_SRC="${CHROMALITE_SRC:-$REPO/../chromalite-public}"
SYNC=1
BUILD_REPO=1

for arg in "$@"; do
	case "$arg" in
	--no-sync) SYNC=0 ;;
	--no-repo) BUILD_REPO=0 ;;
	*) echo "unbekannte Option: $arg" >&2; exit 2 ;;
	esac
done

ROOT_STEP="${CHROMALITE_ROOT_STEP:-0}"
if [ "$(id -u)" -eq 0 ] && [ "$ROOT_STEP" != 1 ]; then
	echo "build-iso.sh als normaler Benutzer starten; es holt sich sudo nur fuer mkarchiso." >&2
	exit 1
fi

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

if [ "$ROOT_STEP" != 1 ]; then
if [ "$SYNC" = 1 ]; then
	python3 "$REPO/tools/gen-packages.py" --modules "$CHROMALITE_SRC/modules"
	python3 "$REPO/tools/sync-dotfiles.py" --source "$CHROMALITE_SRC" --clean
	rm -rf "$REPO/archiso/airootfs/usr/share/plymouth/themes/chromalite"
	install -d "$REPO/archiso/airootfs/usr/share/plymouth/themes/chromalite"
	cp -a "$CHROMALITE_SRC/modules/plymouth/theme/." "$REPO/archiso/airootfs/usr/share/plymouth/themes/chromalite/"
	{
		echo "CHROMALITE_BUILD=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
		echo "CHROMALITE_DOTFILES=$(git -C "$CHROMALITE_SRC" rev-parse --short HEAD 2>/dev/null || echo unbekannt)"
	} > "$REPO/archiso/airootfs/etc/chromalite-release"
fi

if [ "$BUILD_REPO" = 1 ]; then
	"$REPO/tools/build-local-repo.sh"
fi
[ -f "$REPO/repo/chromalite.db.tar.gz" ] || {
	echo "repo/chromalite.db.tar.gz fehlt — erst tools/build-local-repo.sh laufen lassen." >&2
	exit 1
}
[ -f "$REPO/archiso/airootfs/usr/share/plymouth/themes/chromalite/chromalite.plymouth" ] || {
	echo "Plymouth-Theme fehlt im Profil — tools/build-iso.sh ohne --no-sync laufen lassen." >&2
	exit 1
}
[ -f "$REPO/archiso/airootfs/usr/share/chromalite/xdg-dirs/user-dirs.dirs.de" ] || {
	echo "XDG-Ordner-Vorlagen fehlen im Profil — tools/build-iso.sh ohne --no-sync laufen lassen." >&2
	exit 1
}

# mkarchiso baut in einem temporaeren Root mit eigenem pacman.conf. Das lokale
# Repo [chromalite] haengt nur dort dran, nicht im Live-System.
mkdir -p "$REPO/build"
# [chromalite] zuerst: pacman bevorzugt das erste Repo, in dem ein Paket
# vorkommt. So gewinnt der lokale KPMcore-Pin (26.12.0-2, Inhalt 26.11.80)
# gegen kpmcore 26.12.0 aus den CachyOS-Repos.
{
	cat <<PACMAN
[chromalite]
SigLevel = Optional TrustAll
Server = file://$REPO/repo

PACMAN
	cat "$REPO/archiso/pacman.conf"
} > "$REPO/build/pacman.conf"

# Paketdatenbanken fuer den Paketinstaller in Live- und Zielsystem sichern.
# mkarchiso loescht /var/lib/pacman/sync nach dem Bau; deshalb liegt der
# Snapshot unter /usr/share/chromalite/pacman-sync und wird beim Start bzw.
# beim Installieren nach /var/lib/pacman/sync kopiert. Ohne diesen Snapshot
# zeigt der Paketinstaller nur die lokalen (installierten) Pakete.
sync_snapshot="$REPO/archiso/airootfs/usr/share/chromalite/pacman-sync"
rm -rf "$sync_snapshot"
mkdir -p "$sync_snapshot"
sync_tmp="$(mktemp -d)"
mkdir -p "$sync_tmp/db" "$sync_tmp/cache"
if fakeroot pacman -Sy --noconfirm --config "$REPO/build/pacman.conf" \
        --dbpath "$sync_tmp/db" --cachedir "$sync_tmp/cache" >/dev/null 2>&1; then
	cp -a "$sync_tmp/db/sync/"*.db* "$sync_snapshot/" 2>/dev/null || true
	echo "Paket-DB-Snapshot: $(find "$sync_snapshot" -maxdepth 1 -name '*.db' | wc -l) Datenbanken"
else
	echo "WARN: Paket-DB-Snapshot konnte nicht erzeugt werden" >&2
fi
rm -rf "$sync_tmp"

exec sudo env CHROMALITE_ROOT_STEP=1 "$REPO/tools/build-iso.sh" --no-sync --no-repo
fi

cd "$REPO"

# Haengengebliebene Chroot-Mounts aus abgebrochenen Laeufen (proc/sys/dev/...)
# zuerst loesen; sonst scheitert rm mit "Die Operation ist nicht erlaubt".
umount_stale() {
	local dir="$1" target
	while IFS= read -r target; do
		[ -n "$target" ] && [ "$target" != "$dir" ] || continue
		umount "$target" 2>/dev/null || umount -l "$target" 2>/dev/null || true
	done < <(findmnt -R -n -o TARGET -- "$dir" 2>/dev/null | sort -r)
}
trap 'umount_stale "$REPO/work"' EXIT
umount_stale "$REPO/work"

# mkarchiso legt in work/ Marker-Dateien an (base._make_packages usw.) und
# ueberspringt jeden Schritt, dessen Marker schon da ist. Ein zweiter Build
# mit demselben work/-Verzeichnis wuerde deshalb nichts tun und die alte ISO
# unveraendert stehen lassen. Deshalb vor jedem Build leeren.
rm -rf -- "$REPO/work"
mkarchiso -v -C "$REPO/build/pacman.conf" -w work -o out archiso

# mkarchiso laeuft als root. work/ und out/ sollen danach wieder dem
# aufrufenden Benutzer gehoeren, sonst laesst sich weder aufraeumen noch die
# ISO ohne sudo lesen.
owner="${SUDO_USER:-root}"
chown -R "$owner:" "$REPO/work" "$REPO/out"

echo "ISO: $(ls -t "$REPO"/out/*.iso | head -1)"
