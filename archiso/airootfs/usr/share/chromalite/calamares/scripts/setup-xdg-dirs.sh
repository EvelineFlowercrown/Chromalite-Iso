#!/usr/bin/env bash
# Setzt die XDG-Ordnerzuordnung fuer das Zielsystem passend zur im Installer
# gewaehlten Sprache (de/en) und legt die Ordner sowie Wallpaper-Symlinks an.
# Ersetzt fuer den Offline-Installer das Modul-Skript `xdg-dirs`.
#
# Aufruf im Ziel-Chroot: setup-xdg-dirs.sh <user>
set -euo pipefail

user="${1:-}"
[ -n "$user" ] || {
	echo "setup-xdg-dirs: Benutzer fehlt" >&2
	exit 1
}

if [ -n "${CHROMALITE_XDG_DIRS_HOME:-}" ]; then
	home="$CHROMALITE_XDG_DIRS_HOME"
else
	home="$(getent passwd "$user" | cut -d: -f6)"
fi
[ -n "$home" ] || home="/home/$user"

templates="${CHROMALITE_XDG_DIRS_TEMPLATES:-/usr/share/chromalite/xdg-dirs}"
locale_conf="${CHROMALITE_LOCALE_CONF:-/etc/locale.conf}"

# Sprache: expliziter Override > /etc/locale.conf > Umgebung; sonst Englisch.
lang="${CHROMALITE_XDG_LANG:-}"
if [ -z "$lang" ]; then
	loc=""
	if [ -r "$locale_conf" ]; then
		loc="$(sed -n 's/^LANG=//p' "$locale_conf" | tail -n 1)"
	fi
	[ -n "$loc" ] || loc="${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}"
	case "$loc" in
	de|de[_-]*) lang=de ;;
	*) lang=en ;;
	esac
fi

case "$lang" in
	de|en) ;;
	*)
		echo "setup-xdg-dirs: unbekannte Sprache '$lang' (erlaubt: de, en)" >&2
		exit 2
		;;
esac

src="$templates/user-dirs.dirs.$lang"
[ -r "$src" ] || {
	echo "setup-xdg-dirs: Vorlage fehlt: $src" >&2
	exit 1
}

cfg="$home/.config"
install -d -m 0755 -o "$user" -g "$user" "$cfg"
install -m 0644 -o "$user" -g "$user" "$src" "$cfg/user-dirs.dirs"
echo "XDG user dirs: $lang"

# Bei Deutsch die englischen Platzhalter-Ordner aus dem Skel entfernen, sofern
# sie leer sind (nur .gitkeep bzw. der Wallpaper-Symlink). Eigene Dateien
# bleiben unangetastet; rmdir schlaegt dann einfach fehl.
if [ "$lang" = de ]; then
	for old in Documents Music Pictures Projects Templates Public; do
		dir="$home/$old"
		if [ -d "$dir" ] && [ ! -L "$dir" ]; then
			rm -f "$dir/.gitkeep"
			if [ "$old" = Pictures ]; then
				if [ -L "$dir/Wallpapers/basic.png" ]; then
					rm -f "$dir/Wallpapers/basic.png"
				fi
				rmdir "$dir/Wallpapers" 2>/dev/null || true
			fi
			rmdir "$dir" 2>/dev/null || true
		fi
	done
fi

# Alle in user-dirs.dirs definierten Ordner anlegen und die stabilen
# Wallpaper-Symlinks auf den Pictures-Ordner der gewaehlten Sprache zeigen
# lassen (waypaper nutzt ~/.local/share/chromalite/wallpapers/basic.png).
(
	export HOME="$home"
	# shellcheck disable=SC1090
	. "$cfg/user-dirs.dirs"

	for var in XDG_DESKTOP_DIR XDG_DOWNLOAD_DIR XDG_DOCUMENTS_DIR XDG_MUSIC_DIR \
		XDG_PICTURES_DIR XDG_VIDEOS_DIR XDG_PROJECTS_DIR \
		XDG_TEMPLATES_DIR XDG_PUBLICSHARE_DIR \
		XDG_MOUNTS_DIR XDG_VAULT_DIR XDG_VMS_DIR XDG_SCRIPTS_DIR; do
		dir="${!var:-}"
		[ -n "$dir" ] || continue
		install -d -o "$user" -g "$user" "$dir"
	done

	pictures="${XDG_PICTURES_DIR:-$HOME/Pictures}"
	wallpaper_dir="$pictures/Wallpapers"
	install -d -o "$user" -g "$user" "$wallpaper_dir"
	wallpaper_src="$HOME/.config/chromalite/wallpaper/basic.png"
	wallpaper_link="$wallpaper_dir/basic.png"
	if [ -e "$wallpaper_src" ] && [ ! -e "$wallpaper_link" ] && [ ! -L "$wallpaper_link" ]; then
		ln -s ../../.config/chromalite/wallpaper/basic.png "$wallpaper_link"
		chown -h "$user:$user" "$wallpaper_link"
	fi

	install -d -o "$user" -g "$user" "$HOME/.local/share/chromalite"
	stable_link="$HOME/.local/share/chromalite/wallpapers"
	if [ -L "$stable_link" ] || [ ! -e "$stable_link" ]; then
		rel_pictures="$(basename "$pictures")"
		ln -sfn "../../../$rel_pictures/Wallpapers" "$stable_link"
		chown -h "$user:$user" "$stable_link"
	fi
)
