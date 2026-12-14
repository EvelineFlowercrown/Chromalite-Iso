# ChromaLite Live: auf dem ersten TTY startet die Desktop-Session.
# Auf anderen TTYs und im Rettungsmodus bleibt eine normale Shell.
if [ -z "${WAYLAND_DISPLAY:-}" ] && [ -z "${DISPLAY:-}" ] && [ "$(tty)" = "/dev/tty1" ]; then
	if command -v uwsm >/dev/null 2>&1; then
		exec uwsm start hyprland.desktop
	fi
	exec Hyprland
fi
