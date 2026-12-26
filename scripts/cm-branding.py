#!/usr/bin/env python3
# [CM-CUSTOM F7] Eigenes Skript, nicht Teil von Upstream. Doku: docs/custom/CUSTOM_FEATURES.md
#
# Tec12Text-Branding (TecOneTwo CI-Kurzmanual V1.1) für einen eigenen Build.
#
# Arbeitet NUR auf einer Arbeitskopie der Quellen (build.sh spiegelt das Repo nach
# ~/Library/Caches/blitztext-build/branded-src). Das Repo selbst bleibt upstream-nah, damit
# neue Blitztext-Releases ohne Konflikte in den vielen UI-Texten übernommen werden können.
#
#   python3 -I scripts/cm-branding.py <arbeitskopie> <repo>
#
# Jede gezielte Regel MUSS greifen. Greift eine nicht mehr (Upstream hat die Stelle
# umgebaut), bricht das Skript mit einer Liste ab, statt still ein halbes Branding zu bauen.
#
# Bewusst NICHT geändert: Bundle-ID app.blitztext.mac, Ordner „Application Support/Blitztext“,
# Schlüsselbund-Einträge, UserDefaults-Schlüssel und Startargumente. So bleiben Einstellungen,
# Modelle, API-Keys und macOS-Freigaben beim Wechsel von Blitztext auf Tec12Text erhalten.

import json
import shutil
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from cm_swift_literals import WORD, inner_literals, literals, norm_key, norm_literal  # noqa: E402

APP_NAME = "Tec12Text"
MARK = "// [CM-CUSTOM F7] Beim Build von scripts/cm-branding.py angepasst (Tec12Text-Branding)."

# Modusnamen: „Blitztext“ ist eine fremde Marke (TRADEMARKS.md), daher neutrale Namen.
# Über L(), damit sie auch in der englischen Oberfläche übersetzt erscheinen (Katalogeinträge
# in docs/custom/texte/freigegeben.json unter „zusatz“). „Blitztext Lokal“ ist bei Upstream
# selbst ein Katalogtext und wird dort umbenannt.
MODE_NAMES = {
    '"Blitztext"': 'L("Diktat")',
    '"Blitztext+"': 'L("Diktat+")',
    '"Blitztext $%&!"': 'L("Sachlich")',
    '"Blitztext :)"': 'L("Mit Emojis")',
}

# (Datei relativ zur Arbeitskopie, alt, neu) – jede Regel muss genau so vorkommen.
TARGETED = [
    # --- Modusnamen ---------------------------------------------------------------------
    *[("BlitztextMac/Features/Workflows/WorkflowType.swift", f"return {old}", f"return {new}")
      for old, new in MODE_NAMES.items()],
    # Verschachteltes Literal in einer Interpolation (vom allgemeinen Ersetzen nicht erfasst).
    ("BlitztextMac/App/MenuBarStatusController.swift",
     '?? "Blitztext"): \\(message)', '?? "Tec12Text"): \\(message)'),
    # --- Markenzeile oben im Popover -------------------------------------------------------
    ("BlitztextMac/Features/MenuBar/MenuBarView.swift", "BrandRow()", "CMTec12TextBrandRow()"),
    # --- App-Name in Finder und Dock -------------------------------------------------------
    ("BlitztextMac/project.yml", "APP_DISPLAY_NAME: Blitztext", f"APP_DISPLAY_NAME: {APP_NAME}"),
    # --- Schrift: Montserrat statt Public Sans --------------------------------------------
    ("BlitztextShared/Design/BlackboatTokens.swift", '"PublicSans-Regular"', '"Montserrat-Regular"'),
    ("BlitztextShared/Design/BlackboatTokens.swift", '"PublicSans-SemiBold"', '"Montserrat-SemiBold"'),
    ("BlitztextShared/Design/BlackboatTokens.swift", '"PublicSans-Bold"', '"Montserrat-Bold"'),
    ("BlitztextShared/Design/BlackboatTokens.swift", '"PublicSans-ExtraBold"', '"Montserrat-ExtraBold"'),
    # Montserrat läuft breiter als Public Sans: 5 % kleiner, damit feste Layouts passen.
    ("BlitztextMac/Views/BlitztextStyle.swift",
     "return .custom(face.rawValue, fixedSize: size)",
     "return .custom(face.rawValue, fixedSize: size * 0.95)"),
    # --- Farben (CI: Petrol #263E46, Türkis #2FB0B5, Cremeweiß #FDFCF5) --------------------
    ("BlitztextMac/Views/BlitztextStyle.swift",
     "static let accent = BlackboatColor.accent",
     "static let accent = BlackboatColor.dynamic(light: 0x263E46, dark: 0x2FB0B5)"),
    ("BlitztextMac/Views/BlitztextStyle.swift",
     "static let onAccent = BlackboatColor.dynamic(light: 0xFFFFFF, dark: 0x0F1116)",
     "static let onAccent = BlackboatColor.dynamic(light: 0xFFFFFF, dark: 0x0B1A1F)"),
    ("BlitztextMac/Views/BlitztextStyle.swift",
     "static let page = BlackboatColor.dynamic(light: 0xF5F5F5, dark: 0x050722)",
     "static let page = BlackboatColor.dynamic(light: 0xFDFCF5, dark: 0x0E1A1E)"),
    ("BlitztextMac/Views/BlitztextStyle.swift",
     "static let card = BlackboatColor.surfaceElevated",
     "static let card = BlackboatColor.dynamic(light: 0xFFFFFF, dark: 0x17262B)"),
    ("BlitztextMac/Views/BlitztextStyle.swift",
     "static let inset = BlackboatColor.dynamic(light: 0xF5F5F5, dark: 0x191B46)",
     "static let inset = BlackboatColor.dynamic(light: 0xF1F4F4, dark: 0x213238)"),
    ("BlitztextMac/Views/BlitztextStyle.swift",
     "static let tonal = BlackboatColor.dynamic(light: 0x70A5FF, dark: 0xBB84DF).opacity(0.26)",
     "static let tonal = BlackboatColor.dynamic(light: 0xD5EFF0, dark: 0x1D4A4E)"),
    ("BlitztextMac/Views/BlitztextStyle.swift",
     "static let onTonal = BlackboatColor.dynamic(light: 0x0B0EC1, dark: 0xFFFFFF)",
     "static let onTonal = BlackboatColor.dynamic(light: 0x263E46, dark: 0xFFFFFF)"),
    ("BlitztextMac/Views/BlitztextStyle.swift",
     "static let lilac = BlackboatColor.dynamic(light: 0x8337A8, dark: 0xBB84DF)",
     "static let lilac = BlackboatColor.dynamic(light: 0x263E46, dark: 0x2FB0B5)"),
    # „Bereit“-/Erfolgsfarbe (Häkchen, Schloss „bleibt auf diesem Mac“): Petrol / Türkis statt Lila.
    ("BlitztextMac/Views/BlitztextStyle.swift",
     "static let ready = BlackboatColor.successForeground",
     "static let ready = BlackboatColor.dynamic(light: 0x263E46, dark: 0x2FB0B5)"),
    # Modusfarben: dunkleres, geprüftes Türkis #1E7F83 (4,8 : 1 auf Weiß, Stilprofil Tec12:
    # „dunklerer, geprüfter Türkiston“), damit die Symbolkreise türkis getönt wirken.
    ("BlitztextMac/Views/BlitztextStyle.swift",
     "case .tapTalk, .localTapTalk: return BlackboatColor.Source.day.primary",
     "case .tapTalk, .localTapTalk: return BlackboatColor.dynamic(light: 0x1E7F83, dark: 0x2FB0B5)"),
    ("BlitztextMac/Views/BlitztextStyle.swift",
     "case .dampfAblassen: return BlackboatColor.Source.night.primary",
     "case .dampfAblassen: return BlackboatColor.dynamic(light: 0x1E7F83, dark: 0x2FB0B5)"),
    ("BlitztextMac/Views/BlitztextStyle.swift",
     "case .textImprover, .emojiText: return BlackboatColor.Source.evening.primary",
     "case .textImprover, .emojiText: return BlackboatColor.dynamic(light: 0x1E7F83, dark: 0x2FB0B5)"),
    # Aufnahme-Pill: Petrol-Fläche mit türkisen Balken statt Nachtblau/Lila.
    ("BlitztextMac/Features/RecordingIndicator/RecordingIndicator.swift",
     "private static let lilac = BlackboatColor.hex(0xBB84DF)",
     "private static let lilac = BlackboatColor.hex(0x2FB0B5)"),
    ("BlitztextMac/Features/RecordingIndicator/RecordingIndicator.swift",
     "private static let night = BlackboatColor.hex(0x050722)",
     "private static let night = BlackboatColor.hex(0x263E46)"),
]

# Allgemein: „Blitztext“ als eigenes Wort in Swift-Textliteralen → „Tec12Text“.
# Literale, die zugleich Schlüssel im Übersetzungskatalog sind (seit Blitztext 1.21), bleiben
# im Code unverändert – sonst fände die App die Übersetzung nicht. Dort ändert sich der Wert.
# Ausgenommen: Dateien mit technischen Namen (Pfade, Schlüsselbund, Audiogeräte) und
# Bezeichner wie „BlitztextSnapshotDir“ (direkt ein Buchstabe dahinter).
GENERIC_EXCLUDE = {
    "BlitztextMac/Services/AppSupportPaths.swift",
    "BlitztextMac/Services/KeychainService.swift",
    "BlitztextMac/Services/SystemAudioCapture.swift",
    "BlitztextMac/Views/CMTec12TextMark.swift",
}
CATALOG = "BlitztextMac/Resources/Localizable.xcstrings"
INFO_CATALOG = "BlitztextMac/Resources/InfoPlist.xcstrings"

# Dateien aus dem Repo, die in die Arbeitskopie kommen (Quelle relativ zum Repo).
ASSETS = [
    ("docs/custom/branding/tec2text-icon/AppIcon.icns", "BlitztextMac/Resources/AppIcon.icns"),
    ("docs/custom/branding/tec2text-icon/MenuBar-bereit.png", "BlitztextMac/Resources/menubar_icon.png"),
    ("docs/custom/branding/tec2text-icon/MenuBar-bereit@2x.png", "BlitztextMac/Resources/menubar_icon@2x.png"),
    *[(f"docs/custom/branding/fonts/Montserrat-{w}.ttf", f"BlitztextShared/Fonts/Montserrat-{w}.ttf")
      for w in ("Regular", "SemiBold", "Bold", "ExtraBold")],
    ("docs/custom/branding/fonts/OFL-Montserrat.txt", "BlitztextShared/Fonts/OFL-Montserrat.txt"),
    # MIT verlangt den Lizenztext des Originals in jeder Kopie.
    ("LICENSE", "BlitztextMac/Resources/LICENSE-Blitztext.txt"),
]
ICONSET = "docs/custom/branding/tec2text-icon/AppIcon.iconset"
APPICONSET = "BlitztextMac/Resources/Assets.xcassets/AppIcon.appiconset"


def mark(path: Path, text: str) -> str:
    if path.suffix == ".swift" and MARK not in text:
        return MARK + "\n" + text
    return text


def brand_literals(src: str, keys: set) -> tuple:
    """Ersetzt „Blitztext“ in allen Literalen, die kein Katalogschlüssel sind."""
    out, pos, hits = [], 0, 0
    for a, b in literals(src):
        literal = src[a:b]
        out.append(src[pos:a])
        pos = b
        if norm_literal(literal) not in keys:
            # Nur den Text ersetzen; verschachtelte Literale, die selbst Schlüssel sind, schützen.
            protected = [(x, y) for x, y in inner_literals(src, a, b) if norm_literal(src[x:y]) in keys]
            parts, p = [], a
            for x, y in protected + [(b, b)]:
                new, n = WORD.subn(APP_NAME, src[p:x])
                parts += [new, src[x:y]]
                hits += n
                p = y
            literal = "".join(parts)
        out.append(literal)
    out.append(src[pos:])
    return "".join(out), hits


def brand_catalog(path: Path) -> int:
    """App-Name in den Werten eines String-Katalogs. Die Schlüssel bleiben (sie stehen im Code)."""
    data = json.loads(path.read_text(encoding="utf-8"))
    source, hits = data["sourceLanguage"], 0
    for key, entry in data["strings"].items():
        locs = entry.setdefault("localizations", {})
        if source not in locs and WORD.search(key):
            locs[source] = {"stringUnit": {"state": "translated", "value": key}}
        for loc in locs.values():
            unit = loc["stringUnit"]
            unit["value"], n = WORD.subn(APP_NAME, unit["value"])
            hits += n
    path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return hits


def main() -> int:
    if len(sys.argv) != 3:
        print(__doc__ or "usage: cm-branding.py <arbeitskopie> <repo>")
        return 2
    work, repo = Path(sys.argv[1]).resolve(), Path(sys.argv[2]).resolve()
    if work == repo:
        print("❌ Arbeitskopie und Repo sind identisch – das Skript ändert nie das Repo selbst.")
        return 2

    missing = []
    changed = {}
    modified = set()  # nur Dateien mit echtem Treffer werden geschrieben und markiert

    def load(rel: str) -> str:
        if rel not in changed:
            changed[rel] = (work / rel).read_text(encoding="utf-8")
        return changed[rel]

    for rel, old, new in TARGETED:
        if not (work / rel).exists():
            missing.append(f"{rel}: Datei fehlt")
            continue
        text = load(rel)
        count = text.count(old)
        if count == 0:
            missing.append(f"{rel}: nicht gefunden → {old[:70]}")
            continue
        changed[rel] = text.replace(old, new)
        modified.add(rel)

    keys = {norm_key(k) for k in json.loads((work / CATALOG).read_text(encoding="utf-8"))["strings"]}
    generic_hits = 0
    for path in sorted((work / "BlitztextMac").rglob("*.swift")):
        rel = str(path.relative_to(work))
        if "/Tests/" in rel or rel in GENERIC_EXCLUDE:
            continue
        text = load(rel)
        new_text, hits = brand_literals(text, keys)
        if hits:
            changed[rel] = new_text
            modified.add(rel)
            generic_hits += hits

    if missing:
        print("❌ Branding unvollständig – diese Regeln greifen nicht mehr (Upstream geändert?):")
        for item in missing:
            print("   •", item)
        print("   Regeln in scripts/cm-branding.py anpassen, dann erneut bauen.")
        return 1

    written = 0
    for rel in sorted(modified):
        text = changed[rel]
        path = work / rel
        original = path.read_text(encoding="utf-8")
        text = mark(path, text)
        if text != original:
            path.write_text(text, encoding="utf-8")
            written += 1

    catalog_hits = brand_catalog(work / CATALOG) + brand_catalog(work / INFO_CATALOG)

    for src, dst in ASSETS:
        source = repo / src
        if not source.exists():
            print(f"❌ Asset fehlt im Repo: {src}")
            return 1
        (work / dst).parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(source, work / dst)

    icon_count = 0
    for png in sorted((repo / ICONSET).glob("icon_*.png")):
        target = work / APPICONSET / png.name
        if target.exists():
            shutil.copy2(png, target)
            icon_count += 1
    # 64er-Größen gibt es im Asset-Katalog zusätzlich: 64 px aus 32@2x, 128 px aus 128.
    for name, src in (("icon_64x64.png", "icon_32x32@2x.png"), ("icon_64x64@2x.png", "icon_128x128.png")):
        target = work / APPICONSET / name
        if target.exists():
            shutil.copy2(repo / ICONSET / src, target)
            icon_count += 1

    leftover = []
    for path in sorted((work / "BlitztextMac").rglob("*.swift")):
        rel = str(path.relative_to(work))
        if "/Tests/" in rel or rel in GENERIC_EXCLUDE:
            continue
        src = path.read_text(encoding="utf-8")
        for a, b in literals(src):
            if WORD.search(src[a:b]) and norm_literal(src[a:b]) not in keys:
                leftover.append(f"{rel}:{src.count(chr(10), 0, a) + 1}")

    print(f"🎨 Tec12Text-Branding: {len(TARGETED)} gezielte Regeln, {generic_hits} Texte im Code und {catalog_hits} im Katalog „Blitztext“ → „{APP_NAME}“,")
    print(f"   {written} Dateien geändert, {len(ASSETS)} Assets und {icon_count} App-Icon-Größen kopiert.")
    if leftover:
        print("⚠️  Noch „Blitztext“ in Texten:", ", ".join(leftover[:10]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
