#!/usr/bin/env python3
# [CM-CUSTOM F9] Freigegebene Oberflächentexte (Sie-Form) in die gebrandete Arbeitskopie einsetzen.
#
# Läuft in build.sh direkt nach scripts/cm-branding.py, auf derselben Arbeitskopie
# (~/Library/Caches/blitztext-build/branded-src). Das Repo selbst bleibt upstream-nah.
# Quelle der Texte: docs/custom/texte/freigegeben.json.
#
# Seit Blitztext 1.21 stehen die Oberflächentexte in einem Übersetzungskatalog
# (Localizable.xcstrings). Der deutsche Originaltext ist der Schlüssel und steht so im Code.
# Die Sie-Texte werden dort als deutscher Wert eingetragen, der Code bleibt unverändert.
#
# Der Build bricht ab, wenn
#   - ein erfasster Schlüssel fehlt (Upstream hat den Text geändert),
#   - ein neuer Upstream-Text die Du-Form benutzt und noch nicht erfasst ist,
#   - Platzhalter (%@, %lld) nicht zusammenpassen.
# Dann den Text in freigegeben.json nachziehen (docs/custom/texte/README.md).
#
# Aufruf: python3 -I scripts/cm-texts.py <branded-root> <repo-root>
import json
import re
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from cm_swift_literals import SPEC  # noqa: E402

HEADER = "// [CM-CUSTOM F9] Beim Build von scripts/cm-texts.py angepasst (freigegebene Texte, Sie-Form).\n"
CATALOG = "BlitztextMac/Resources/Localizable.xcstrings"
INFO_CATALOG = "BlitztextMac/Resources/InfoPlist.xcstrings"
DU = re.compile(r"\b(du|dich|dir|dein|deine[mnrs]?)\b", re.IGNORECASE)

# Feste Ersetzungen außerhalb der Freigabeliste (Entscheidungen vom 09.11.2026).
EXTRA = [
    # „Feedback senden“ geht an TecOneTwo statt an den Original-Entwickler.
    ("BlitztextShared/Support/FeedbackMail.swift", 'static let address = "blitztext@blackboat.com"', 'static let address = "office@tec12.at"'),
    ("BlitztextShared/Support/FeedbackMail.swift", '"App: Blitztext \\(version)', '"App: Tec12Text \\(version)'),
    ("BlitztextShared/Support/FeedbackMail.swift", '"Blitztext Feedback (', '"Tec12Text Feedback ('),
    # Blitztext nutzt „Einfügen“ und „Modell“ an je zwei Stellen mit verschiedener Bedeutung. Die
    # freigegebenen Texte passen nur zur ersten, die zweite bekommt einen eigenen Schlüssel („zusatz“).
    ("BlitztextMac/Features/Settings/SettingsContentView.swift", 'Button("Einf\\u{00FC}gen") { pasteDictionary() }', 'Button("W\\u{00F6}rterbuch einf\\u{00FC}gen") { pasteDictionary() }'),
    ("BlitztextMac/Features/Settings/MacAIProviderSection.swift", 'Text("Modell")', 'Text("KI-Modell")'),
]


def placeholders(text: str) -> list:
    """Platzhalter in Reihenfolge der Argumente (%2$@ zählt als zweites Argument)."""
    found = []
    for n, m in enumerate(SPEC.finditer(text.replace("%%", "")), 1):
        pos = re.match(r"%(\d+)\$", m.group(0))
        found.append((int(pos.group(1)) if pos else n, re.sub(r"\d+\$", "", m.group(0))))
    return sorted(found)


def unit(value: str) -> dict:
    return {"stringUnit": {"state": "translated", "value": value}}


def main() -> int:
    root, repo = Path(sys.argv[1]), Path(sys.argv[2])
    data = json.loads((repo / "docs/custom/texte/freigegeben.json").read_text(encoding="utf-8"))
    catalog = json.loads((root / CATALOG).read_text(encoding="utf-8"))
    strings, problems = catalog["strings"], []

    for item in data["zusatz"]:
        # Eigene Texte und Modusnamen, die Upstream nicht kennt.
        entry = strings.setdefault(item["key"], {"extractionState": "manual"})
        entry.setdefault("localizations", {})
        for lang in ("de", "en"):
            if item.get(lang):
                entry["localizations"][lang] = unit(item[lang])

    for item in data["texte"]:
        key = item["key"]
        if key not in strings:
            problems.append(f"Schlüssel fehlt im Katalog (Upstream-Text geändert): {key[:110]}")
            continue
        for lang in ("de", "en"):
            if not item.get(lang):
                continue
            if placeholders(item[lang]) != placeholders(key):
                problems.append(f"Platzhalter passen nicht ({lang}): {key[:90]}")
            strings[key].setdefault("localizations", {})[lang] = unit(item[lang])

    for key, entry in strings.items():
        german = entry.get("localizations", {}).get("de", unit(key))["stringUnit"]["value"]
        if DU.search(german):
            problems.append(f"Neuer Text in Du-Form, noch nicht erfasst: {key[:110]}")

    info = json.loads((root / INFO_CATALOG).read_text(encoding="utf-8"))
    for key, value in data["infoplist"].items():
        if key not in info["strings"]:
            problems.append(f"InfoPlist-Schlüssel fehlt: {key}")
            continue
        info["strings"][key]["localizations"]["de"] = unit(value)

    files = {}
    for rel, old, new in EXTRA:
        body = files.get(rel) or (root / rel).read_text(encoding="utf-8")
        if body.count(old) != 1:
            problems.append(f"Feste Regel greift nicht ({body.count(old)}×): {rel}: {old[:60]}")
            continue
        files[rel] = body.replace(old, new)

    if problems:
        print("❌ cm-texts: Texte müssen nachgezogen werden (docs/custom/texte/freigegeben.json):")
        for p in problems:
            print("   -", p)
        return 1

    for path, content in ((CATALOG, catalog), (INFO_CATALOG, info)):
        (root / path).write_text(json.dumps(content, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    for rel, body in files.items():
        (root / rel).write_text(body if HEADER in body else HEADER + body, encoding="utf-8")
    pending = sum(1 for item in data["texte"] if item["status"] != "ok")
    print(f"📝 Freigegebene Texte: {len(data['texte'])} Texte im Katalog, {len(data['zusatz'])} eigene, {len(EXTRA)} feste Regeln"
          + (f" ({pending} davon noch nicht vom Benutzer freigegeben)" if pending else ""))
    return 0


if __name__ == "__main__":
    sys.exit(main())
