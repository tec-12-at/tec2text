#!/usr/bin/env python3
# [CM-CUSTOM] Eigenes Skript, nicht Teil von Upstream. Doku: docs/custom/CUSTOM_FEATURES.md
#
# Prüft, ob die lokal installierten WhisperKit-Modelle dem aktuellen Stand auf
# Hugging Face (argmaxinc/whisperkit-coreml, Branch main) entsprechen: jede Datei wird
# nach Größe, LFS-Dateien zusätzlich per SHA-256 verglichen. Ändert und lädt nichts.
#
#   python3 -I scripts/cm-check-models.py
#
# Hintergrund: Blitztext prüft Whisper-Modelle nie auf Updates (Stand 1.16.4). Das lokale
# Sprachmodell (Gemma) und Parakeet sind dagegen pro App-Version auf eine Revision fixiert.
import hashlib, json, os, sys, urllib.request
base = os.path.expanduser("~/Library/Application Support/Blitztext/models/whisperkit")
repo = "argmaxinc/whisperkit-coreml"
info = json.load(urllib.request.urlopen(f"https://huggingface.co/api/models/{repo}/revision/main"))
print("HF main commit:", info.get("sha"), "lastModified:", info.get("lastModified"))
for model in sorted(os.listdir(base)):
    d = os.path.join(base, model)
    if not os.path.isdir(d): continue
    url = f"https://huggingface.co/api/models/{repo}/tree/main/{model}?recursive=true&expand=true"
    remote = [e for e in json.load(urllib.request.urlopen(url)) if e["type"] == "file"]
    diffs, missing, checked, lastc = [], [], 0, ""
    for e in remote:
        lc = (e.get("lastCommit") or {}).get("date", "")
        lastc = max(lastc, lc)
        rel = e["path"][len(model)+1:]
        lp = os.path.join(d, rel)
        if not os.path.exists(lp):
            missing.append(rel); continue
        size = os.path.getsize(lp)
        if e.get("lfs"):
            if size != e["lfs"]["size"]:
                diffs.append(rel + " (Größe)"); continue
            h = hashlib.sha256()
            with open(lp, "rb") as f:
                for chunk in iter(lambda: f.read(1 << 22), b""): h.update(chunk)
            if h.hexdigest() != e["lfs"]["oid"]: diffs.append(rel + " (sha256)")
        else:
            if size != e["size"]: diffs.append(rel + " (Größe)")
        checked += 1
    status = "AKTUELL" if not diffs and not missing else "ABWEICHUNG"
    print(f"\n{model}: {status} – {checked}/{len(remote)} Dateien geprüft, letzte Änderung auf HF: {lastc[:10]}")
    for x in diffs: print("   anders:", x)
    for x in missing: print("   fehlt lokal:", x)
