#!/usr/bin/env python3
"""Fails if a string key is used but missing from the catalog, or unused."""
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
PREFIXES = ("add.", "capture.", "day.", "import.", "length.", "mood.", "sheet.", "tile.", "trim.")
# Interpolated arguments that are integers rather than strings.
INTEGER_KEYS = ("length.seconds",)

catalog = set(json.loads((ROOT / "Detent/Resources/Localizable.xcstrings").read_text())["strings"])
used = set()
for source in (ROOT / "Detent").rglob("*.swift"):
    for literal in re.findall(r'"((?:[^"\\\n]|\\\([^()]*(?:\([^()]*\))?[^()]*\)|\\.)*)"', source.read_text()):
        if not literal.startswith(PREFIXES):
            continue
        base = literal.split(" ")[0]
        placeholder = "%lld" if base in INTEGER_KEYS else "%@"
        used.add(re.sub(r"\\\(.*\)", placeholder, literal))

missing, unused = sorted(used - catalog), sorted(catalog - used)
for key in missing:
    print(f"error: '{key}' is used but not in Localizable.xcstrings")
for key in unused:
    print(f"error: '{key}' is in Localizable.xcstrings but never used")
print(f"{len(used)} keys used, {len(catalog)} in the catalog")
sys.exit(1 if missing or unused else 0)
