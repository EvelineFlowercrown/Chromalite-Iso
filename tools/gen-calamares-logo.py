#!/usr/bin/env python3
"""Erzeugt die Branding-Bilder fuer Calamares aus den offiziellen
Regenbogen-Logo-Frames des Plymouth-Themes (chromalite-public)."""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
FRAME_DIR = ROOT.parent / "chromalite-public/modules/plymouth/theme"
OUT = ROOT / "archiso/airootfs/usr/share/chromalite/calamares/branding/chromalite"

frames = sorted(FRAME_DIR.glob("progress-*.png"))
if not frames:
    raise SystemExit("keine progress-*.png gefunden")
ims = [Image.open(p).convert("RGBA") for p in frames]

# Frame mit der groessten Alpha-Abdeckung als statisches Logo
best = max(ims, key=lambda im: sum(1 for a in im.getchannel("A").getdata() if a > 16))

def fit_height(im, h):
    w = round(im.width * h / im.height)
    return im.resize((w, h), Image.LANCZOS)

logo = fit_height(best, 256)
logo.save(OUT / "logo.png")
icon_canvas = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
small = fit_height(best, 112)
icon_canvas.alpha_composite(small, ((128 - small.width)//2, (128 - small.height)//2))
icon_canvas.save(OUT / "icon.png")

# Animiertes GIF: alle 281 Frames, Hoehe 128, 66 ms pro Frame, Endlosschleife
gif_frames = [fit_height(im, 128) for im in ims]
gif_frames[0].save(OUT / "logo-anim.gif", save_all=True, append_images=gif_frames[1:],
                   duration=66, loop=0, disposal=2, transparency=0, optimize=True)
print(f"Frames: {len(ims)}, Logo {logo.size}, GIF {gif_frames[0].size}")
