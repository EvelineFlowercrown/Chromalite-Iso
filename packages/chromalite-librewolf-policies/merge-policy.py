#!/usr/bin/env python3
"""Merge the Librewolf distribution policy with ChromaLite additions.

The system policy at /etc/librewolf/policies/policies.json replaces the
distribution file completely, so the base file must be carried along.
"""
import json
import sys
from pathlib import Path

base_path, extras_path, out_path = map(Path, sys.argv[1:4])
base = json.loads(base_path.read_text())
extras = json.loads(extras_path.read_text())

policies = base.setdefault("policies", {})
for key, value in extras.items():
    if key == "ExtensionSettings":
        policies.setdefault("ExtensionSettings", {}).update(value)
    else:
        policies[key] = value

out_path.write_text(json.dumps(base, indent=4, ensure_ascii=False) + "\n")
