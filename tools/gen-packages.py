#!/usr/bin/env python3
"""
Erzeugt archiso/packages.x86_64 aus zwei Quellen:

1. archiso/packages.base          — alles, was nur das Live-System braucht
2. den Modulen aus chromalite-public (packages.arch in jeder module.yaml)

Module, die dotman normalerweise per paru aus dem AUR zieht, tauchen in den
CachyOS-Repos nicht auf. Sie stehen in BLOCKLIST und muessen spaeter als
eigene Pakete in [chromalite] landen (siehe docs/06-paketierung.md).
"""
import argparse
import sys
from pathlib import Path

try:
    import yaml
except ImportError:
    sys.exit("PyYAML fehlt: sudo pacman -S --needed python-yaml")

BLOCKLIST = {
    # Werkzeuge, die nur dotman auf dem Zielsystem braucht
    "paru",
    "base-devel",
    "rust",
    "pkgconf",
    "make",
    "git-lfs",
    # Marp-Praesentationen aus chroma-md brauchen Node/npm; gewollt ohne npm.
    # Dokument-Export nach PDF kommt aus pandoc-cli und typst (freigegeben).
    "nodejs",
    "npm",
    "python-pip",
    # Nur in AUR; liegt als eigenes Paket in [chromalite] (packages/python-pywalfox)
    "python-pywalfox",
    "nvim",  # AUR-Wrapper; das echte Paket heisst neovim
    # Live-System startet ohne Display-Manager
    "sddm",
}


def module_packages(modules_dir: Path) -> set[str]:
    packages: set[str] = set()
    files = sorted(modules_dir.glob("*/module.yaml"))
    if not files:
        sys.exit(f"keine module.yaml unter {modules_dir}")
    for path in files:
        data = yaml.safe_load(path.read_text()) or {}
        arch = (data.get("packages") or {}).get("arch") or []
        packages.update(p for p in arch if p not in BLOCKLIST)
    return packages


def read_list(path: Path) -> list[str]:
    return [
        line.strip()
        for line in path.read_text().splitlines()
        if line.strip() and not line.lstrip().startswith("#")
    ]


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--modules", type=Path, required=True,
                        help="Pfad zu chromalite-public/modules")
    parser.add_argument("--profile", type=Path,
                        default=Path(__file__).resolve().parent.parent / "archiso")
    args = parser.parse_args()

    base = read_list(args.profile / "packages.base")
    modules = module_packages(args.modules)
    missing = sorted(modules - set(base))

    merged = sorted(set(base) | modules)
    out = args.profile / "packages.x86_64"
    header = (
        "# Erzeugt von tools/gen-packages.py — nicht von Hand bearbeiten.\n"
        "# Quellen: packages.base + packages.arch aller Module.\n"
    )
    out.write_text(header + "\n".join(merged) + "\n")

    print(f"{len(merged)} Pakete -> {out}")
    print(f"davon nur aus Modulen: {len(missing)}")
    for name in missing:
        print(f"  {name}")


if __name__ == "__main__":
    main()
