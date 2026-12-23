#!/usr/bin/env python3
"""[CM-CUSTOM F8] Nimmt den Benutzerordner des Build-Macs aus den Programmdateien.

Der Compiler schreibt Quellpfade wie /Users/<name>/Library/… in die App. Zum Laufen braucht sie
niemand. Der Name wird durch gleich viele Unterstriche ersetzt, damit sich in den Dateien nichts
verschiebt. Muss vor dem Signieren laufen.

    python3 -I scripts/cm-neutral-paths.py <App>
"""
import os
import sys

home = os.path.expanduser("~").encode()
parent, name = os.path.split(home)
old, new = home + b"/", parent + b"/" + b"_" * len(name) + b"/"
changed = 0
for folder, _, files in os.walk(sys.argv[1]):
    for file in files:
        path = os.path.join(folder, file)
        if os.path.islink(path):
            continue
        with open(path, "rb") as f:
            data = f.read()
        if old in data:
            changed += data.count(old)
            with open(path, "r+b") as f:
                f.write(data.replace(old, new))
            data = data.replace(old, new)
        if home in data:
            sys.exit(f"❌ Benutzerordner steht noch in {path}")
print(f"🧽 Benutzerordner aus {changed} Pfaden entfernt")
