#!/usr/bin/env python3
"""Ersetzt die Farb-Tokens im Calamares-Branding durch die aktuelle
Matugen-Palette aus ~/.config/chromashell/Colors.js (dieselben Rollen wie
Chromashells theme.rs). Fehlt die Datei, gelten die Fallback-Werte der
basic.png-Dark-Palette."""
import re
import sys
from pathlib import Path

branding_dir = Path(sys.argv[1])
colors_file = Path(sys.argv[2]) if len(sys.argv) > 2 else None

fallback = {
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

colors = dict(fallback)
if colors_file and colors_file.is_file():
    text = colors_file.read_text(errors="replace")
    for match in re.finditer(r'var\s+([A-Za-z0-9_]+)\s*=\s*"(#[0-9a-fA-F]{6,8})"', text):
        key, value = match.group(1), match.group(2)
        if key in fallback:
            colors[key] = value[:7]

tokens = {
    "@SURFACE@": "surface",
    "@SURFACE_CONTAINER@": "surfaceContainer",
    "@SURFACE_CONTAINER_HIGH@": "surfaceContainerHigh",
    "@OUTLINE_VARIANT@": "outlineVariant",
    "@ON_SURFACE@": "onSurface",
    "@ON_SURFACE_VARIANT@": "onSurfaceVariant",
    "@PRIMARY@": "primary",
    "@PRIMARY_CONTAINER@": "primaryContainer",
    "@ON_PRIMARY@": "onPrimary",
    "@ON_PRIMARY_CONTAINER@": "onPrimaryContainer",
    "@TERTIARY@": "tertiary",
    "@ERROR@": "error",
}

for name in ("branding.desc", "stylesheet.qss"):
    path = branding_dir / name
    if not path.exists():
        continue
    data = path.read_text()
    for token, key in tokens.items():
        data = data.replace(token, colors[key])
    path.write_text(data)
