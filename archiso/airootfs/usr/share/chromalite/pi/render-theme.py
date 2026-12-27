#!/usr/bin/env python3
"""Schreibt das ChromaLite-Theme fuer den CachyOS-Paketinstaller.

Liest die Matugen-Palette aus ~/.config/chromashell/Colors.js (dieselben
Rollen wie Chromashells theme.rs) und erzeugt daraus eine vollstaendige
theme.json im Benutzerverzeichnis des Installers. Das Format ist das
offizielle Custom-Theme-Format von cachyos-pi (siehe README des Projekts);
theme.json muss eine echte Datei sein, weil der Installer Symlinks ablehnt.
"""
import json
import shutil
import sys
from pathlib import Path

FALLBACK = {
    "surface": "#1f0f0d",
    "surfaceContainer": "#2d1b19",
    "surfaceContainerHigh": "#392523",
    "outlineVariant": "#5d3f3b",
    "onSurface": "#fcdbd6",
    "onSurfaceVariant": "#e7bdb7",
    "primary": "#ffb4aa",
    "primaryContainer": "#db1f1c",
    "primaryFixedDim": "#ffb4aa",
    "onPrimaryContainer": "#ffffff",
    "onPrimary": "#690003",
    "tertiary": "#ffb961",
    "error": "#ffb4ab",
}


def read_colors(path):
    colors = dict(FALLBACK)
    if path and path.is_file():
        text = path.read_text(errors="replace")
        for line in text.splitlines():
            if not line.startswith("var "):
                continue
            try:
                key, value = line[4:].split("=", 1)
            except ValueError:
                continue
            key = key.strip()
            value = value.strip().strip(";").strip().strip('"')
            if key in colors and len(value) >= 7 and value.startswith("#"):
                colors[key] = value[:7].lower()
    return colors


def rgb(hex_color):
    value = hex_color.lstrip("#")
    return tuple(int(value[i : i + 2], 16) for i in (0, 2, 4))


def hexcolor(channels):
    return "#" + "".join(f"{max(0, min(255, round(c))):02x}" for c in channels)


def mix(a, b, t):
    return hexcolor(a + (b - a) * t for a, b in zip(rgb(a), rgb(b)))


def dark_palette(c):
    surface = c["surface"]
    container = c["surfaceContainer"]
    high = c["surfaceContainerHigh"]
    on_surface = c["onSurface"]
    primary = c["primary"]
    error = c["error"]
    tertiary = c["tertiary"]
    arch = mix(c["primaryContainer"], primary, 0.60)

    return {
        "window": surface,
        "sidebar": mix(surface, "#000000", 0.12),
        "surface": container,
        "surfaceHover": mix(container, on_surface, 0.06),
        "surfaceAlt": high,
        "border": c["outlineVariant"],
        "text": on_surface,
        "textMuted": mix(on_surface, surface, 0.35),
        "accent": primary,
        "accentHover": mix(primary, on_surface, 0.15),
        "accentSoft": mix(primary, surface, 0.80),
        "onAccent": c["onPrimary"],
        "danger": error,
        "dangerSoft": mix(error, surface, 0.80),
        "warning": tertiary,
        "warningSoft": mix(tertiary, surface, 0.80),
        "arch": arch,
        "archSoft": mix(arch, surface, 0.80),
    }


def light_palette(c):
    base = mix(c["onSurface"], "#ffffff", 0.82)
    surface = mix(base, "#ffffff", 0.55)
    on_surface = c["onSurface"]
    primary = mix(c["primaryContainer"], "#000000", 0.15)
    error = mix(c["error"], "#000000", 0.50)
    tertiary = mix(c["tertiary"], "#000000", 0.55)
    arch = mix(mix(c["primaryContainer"], c["primary"], 0.30), "#000000", 0.20)

    return {
        "window": base,
        "sidebar": mix(base, c["outlineVariant"], 0.10),
        "surface": surface,
        "surfaceHover": mix(surface, primary, 0.05),
        "surfaceAlt": mix(base, c["onSurfaceVariant"], 0.14),
        "border": mix(base, c["outlineVariant"], 0.35),
        "text": mix(on_surface, "#000000", 0.86),
        "textMuted": mix(on_surface, "#000000", 0.54),
        "accent": primary,
        "accentHover": mix(primary, "#000000", 0.10),
        "accentSoft": mix(c["primaryContainer"], base, 0.86),
        "onAccent": c["onPrimaryContainer"],
        "danger": error,
        "dangerSoft": mix(c["error"], base, 0.80),
        "warning": tertiary,
        "warningSoft": mix(c["tertiary"], base, 0.80),
        "arch": arch,
        "archSoft": mix(c["primaryContainer"], base, 0.90),
    }


def build_theme(c):
    primary_container = c["primaryContainer"]
    surface = c["surface"]
    white = c["onPrimaryContainer"]
    ink = mix(primary_container, surface, 0.20)
    return {
        "name": "ChromaLite",
        "hint": "Matches the Chromashell palette",
        "scrim": "#99000000",
        "dark": dark_palette(c),
        "light": light_palette(c),
        "hero": {
            "stops": [
                mix(primary_container, surface, 0.35),
                primary_container,
                mix(primary_container, c["tertiary"], 0.05),
            ],
            "text": white,
            "sub": mix(white, c["onSurface"], 0.25),
            "button": mix(white, c["primary"], 0.12),
            "buttonHover": "#ffffff",
            "ink": ink,
            "image": "banner.png",
        },
    }


def main():
    if len(sys.argv) < 2:
        sys.exit("Aufruf: render-theme.py <theme-dir> [Colors.js] [banner.png]")
    theme_dir = Path(sys.argv[1]).expanduser()
    colors_file = Path(sys.argv[2]).expanduser() if len(sys.argv) > 2 else None
    banner = Path(sys.argv[3]).expanduser() if len(sys.argv) > 3 else None

    theme_dir.mkdir(parents=True, exist_ok=True)
    theme = build_theme(read_colors(colors_file))
    target = theme_dir / "theme.json"
    tmp = theme_dir / ".theme.json.tmp"
    tmp.write_text(json.dumps(theme, indent=4) + "\n")
    tmp.replace(target)
    if banner and banner.is_file():
        try:
            shutil.copyfile(banner, theme_dir / "banner.png")
        except OSError:
            pass


if __name__ == "__main__":
    main()
