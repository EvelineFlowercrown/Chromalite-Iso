#!/usr/bin/env python3
"""
Fuellt archiso/airootfs/etc/skel mit den Dotfiles aus chromalite-public.

dotman macht auf dem Zielsystem dasselbe mit stow: fuer jedes Modul werden
die Stow-Pfade (fast immer .config, .local, .zshrc) in $HOME verlinkt. Im
Live-System gibt es kein dotman, deshalb kopieren wir die Dateien. mkarchiso
kopiert /etc/skel danach in die Home-Verzeichnisse aller Benutzer aus
/etc/passwd (hier: liveuser).
"""
import argparse
import shutil
import sys
from pathlib import Path

try:
    import yaml
except ImportError:
    sys.exit("PyYAML fehlt: sudo pacman -S --needed python-yaml")


def copy_entry(src: Path, skel: Path, entry: str) -> None:
    dst = skel / entry
    if src.is_dir():
        shutil.copytree(src, dst, dirs_exist_ok=True, symlinks=True,
                        ignore=shutil.ignore_patterns(".git"))
    elif src.is_file():
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(src, dst)
    else:
        print(f"  fehlt: {src}")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--source", type=Path, required=True,
                        help="Pfad zum chromalite-public-Checkout")
    parser.add_argument("--profile", type=Path,
                        default=Path(__file__).resolve().parent.parent / "archiso")
    parser.add_argument("--clean", action="store_true",
                        help="skel vorher leeren (ausser .gitkeep)")
    args = parser.parse_args()

    skel = args.profile / "airootfs/etc/skel"
    if args.clean and skel.exists():
        for child in skel.iterdir():
            if child.name == ".gitkeep":
                continue
            if child.is_dir() and not child.is_symlink():
                shutil.rmtree(child)
            else:
                child.unlink()
    skel.mkdir(parents=True, exist_ok=True)

    modules_dir = args.source / "modules"
    files = sorted(modules_dir.glob("*/module.yaml"))
    if not files:
        sys.exit(f"keine module.yaml unter {modules_dir}")

    count = 0
    for path in files:
        data = yaml.safe_load(path.read_text()) or {}
        module_dir = path.parent
        for entry in data.get("stow") or []:
            copy_entry(module_dir / entry, skel, entry)
            count += 1
        print(f"  {path.parent.name}: {len(data.get('stow') or [])} Pfade")

    # XDG-Ordner-Vorlagen fuer den Installer (setup-xdg-dirs.sh waehlt de/en).
    xdg_templates = args.source / "modules/xdg-dirs/templates"
    xdg_dest = args.profile / "airootfs/usr/share/chromalite/xdg-dirs"
    if xdg_templates.is_dir():
        xdg_dest.mkdir(parents=True, exist_ok=True)
        for name in ("user-dirs.dirs.de", "user-dirs.dirs.en"):
            src = xdg_templates / name
            if src.is_file():
                shutil.copy2(src, xdg_dest / name)

    # Overlay zuletzt: Live-spezifische Dateien (z.B. .zprofile) gewinnen.
    overlay = args.profile / "skel-overlay"
    if overlay.is_dir():
        shutil.copytree(overlay, skel, dirs_exist_ok=True, symlinks=True)

    print(f"{count} Stow-Pfade -> {skel}")


if __name__ == "__main__":
    main()
