#!/usr/bin/env bash
# Baut die ChromaLite-Pakete aus packages/ und legt sie in repo/ ab
# (ein pacman-Repo [chromalite] mit chromalite.db.tar.gz).
#
# Laeuft als normaler Benutzer, nicht als root. Paketquellen sind standardmaessig
# die entfernten Git-Repos; fuer lokale Entwicklungsstaende:
#   CHROMASHELL_SRC=file:///abs/pfad/chromashell-sys CHROMASHELL_REF=feat/system-install \
#   AMANE_SRC=file:///abs/pfad/amane AMANE_REF=main tools/build-local-repo.sh
#
# Nur bestimmte Pakete neu bauen: tools/build-local-repo.sh chromashell
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPO_DIR="${CHROMALITE_REPO_DIR:-$REPO/repo}"
case "$REPO_DIR" in
	/*) ;;
	*) REPO_DIR="$REPO/$REPO_DIR" ;;
esac
MARCH="${CHROMALITE_MARCH:-x86-64-v2}"
ONLY=("$@")

if [ "$(id -u)" -eq 0 ]; then
	echo "build-local-repo.sh als normaler Benutzer ausfuehren, nicht als root (makepkg verweigert root)." >&2
	exit 1
fi

mkdir -p "$REPO_DIR"
REPO_DIR="$(cd "$REPO_DIR" && pwd)"
# Host-unabhaengige Baseline: CachyOS' /etc/makepkg.conf setzt -march=native
# und -C target-cpu=native. Fuer die ISO bauen wir standardmaessig x86-64-v2;
# fuer spaetere Varianten-Repos kann CHROMALITE_MARCH=x86-64-v3/v4/znver4 und
# CHROMALITE_REPO_DIR=repo-v3 gesetzt werden.
CONF="$(mktemp)"
trap 'rm -f "$CONF"' EXIT
cat > "$CONF" <<EOF
source /etc/makepkg.conf
for _c in /etc/makepkg.conf.d/*.conf; do [ -r "\$_c" ] && source "\$_c"; done
CFLAGS="\${CFLAGS//-march=native/-march=$MARCH}"
CXXFLAGS="\${CXXFLAGS//-march=native/-march=$MARCH}"
RUSTFLAGS="-C opt-level=3 -C target-cpu=$MARCH"
EOF
echo "== Baue fuer $MARCH -> $REPO_DIR"
built=0
for pkgdir in "$REPO"/packages/*/; do
	name="$(basename "$pkgdir")"
	if [ "${#ONLY[@]}" -gt 0 ]; then
		wanted=0
		for only in "${ONLY[@]}"; do
			[ "$only" = "$name" ] && wanted=1
		done
		[ "$wanted" = 1 ] || continue
	fi
	echo "== baue $name"
	# Veraltete nackte Git-Spiegel aus frueheren Quell-URLs entfernen; makepkg
	# prueft vorhandene Klone gegen die aktuelle source-URL und bricht sonst ab.
	for stale in "$pkgdir"/*/; do
		[ -f "$stale/HEAD" ] && [ -d "$stale/objects" ] && rm -rf "$stale"
	done
	# --nodeps: Laufzeitabhaengigkeiten muessen auf dem Build-Host nicht
	# installiert sein (z. B. bibata-cursor-theme); sie landen trotzdem als
	# Abhaengigkeiten im Paket. Fehlende Build-Werkzeuge fallen beim Bau auf.
	(cd "$pkgdir" && PKGDEST="$REPO_DIR" makepkg -f -c --noconfirm --noprogressbar --nodeps --config "$CONF")
	built=$((built + 1))
done

[ "$built" -gt 0 ] || { echo "kein Paket gebaut (unbekannter Name?)" >&2; exit 2; }

shopt -s nullglob
packages=("$REPO_DIR"/*.pkg.tar.zst)
[ "${#packages[@]}" -gt 0 ] || { echo "keine Pakete in $REPO_DIR" >&2; exit 1; }
repo-add --remove "$REPO_DIR/chromalite.db.tar.gz" "${packages[@]}"
echo "Repo: $REPO_DIR ($(ls "$REPO_DIR"/*.pkg.tar.zst | wc -l) Pakete)"
