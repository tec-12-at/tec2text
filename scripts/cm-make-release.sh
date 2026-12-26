#!/bin/bash
# [CM-CUSTOM F15] Öffentliche Version bauen: Tec12Text.dmg (OHNE Zugangsdaten) + appcast.xml.
#
# appcast.xml ist die Liste, in der installierte Apps täglich nachsehen, ob es etwas Neues gibt.
# Beide Dateien sind mit dem Update-Schlüssel unterschrieben (scripts/cm-setup-updates.sh).
#
#   ./build.sh --install
#   ./scripts/cm-make-release.sh             # nur bauen und prüfen
#   ./scripts/cm-make-release.sh --publish   # zusätzlich als GitHub-Release veröffentlichen
#
# Ablage: Installationsdateien/veroeffentlichung/<version>/. Notizen: Abschnitt der Version in CHANGELOG.md.
# Diese DMG ist für alle gedacht. Die Installer-DMG mit API-Key (cm-make-installer-dmg.sh) NIE hochladen.
set -euo pipefail
PUBLISH=false
if [ "${1:-}" = "--publish" ]; then PUBLISH=true; fi
REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
. "$REPO_DIR/scripts/cm-update-channel.env"
LOCAL_ENV="$REPO_DIR/scripts/cm-signing.local.env"
[ -f "$LOCAL_ENV" ] || { echo "❌ $LOCAL_ENV fehlt. Vorlage: scripts/cm-signing.env.example"; exit 1; }
. "$LOCAL_ENV"
APP="${CM_APP:-/Applications/Tec12Text.app}"
SIGN_UPDATE="$HOME/Library/Caches/blitztext-build/derivedData/SourcePackages/artifacts/sparkle/Sparkle/bin/sign_update"
fail() { echo "❌ $*"; exit 1; }
info() { /usr/libexec/PlistBuddy -c "Print :$1" "$APP/Contents/Info.plist" 2>/dev/null || true; }

[ -d "$APP" ] || fail "App nicht gefunden: $APP (erst ./build.sh --install)"
[ -x "$SIGN_UPDATE" ] || fail "sign_update fehlt (erst ./build.sh ausführen)."
VERSION="$(info CFBundleShortVersionString)"; BUILD="$(info CFBundleVersion)"
TAG="v$VERSION-cm$CM_NUMBER"
[ "${BUILD##*.}" = "$CM_NUMBER" ] && [ "$BUILD" != "$CM_NUMBER" ] || fail "Build $BUILD passt nicht zu CM_NUMBER=$CM_NUMBER. Neu bauen."
[ "$(info SUFeedURL)" = "$CM_FEED_URL" ] || fail "Falscher Update-Kanal in der App."
[ "$(info SUPublicEDKey)" = "$CM_UPDATE_PUBLIC_KEY" ] || fail "Falscher Update-Schlüssel in der App."
codesign --verify --deep --strict "$APP" || fail "Signatur der App ungültig."
REQ="$(codesign -d -r- "$APP" 2>&1 || true)"
[[ "$REQ" == *"certificate "* ]] || fail "Feste Signatur fehlt."

OUT="$REPO_DIR/Installationsdateien/veroeffentlichung/${TAG#v}"
[ ! -e "$OUT" ] || fail "$OUT gibt es schon. Bitte prüfen und selbst wegräumen."
STAGE="$(mktemp -d -t tec12text-release)"; MOUNT=""
cleanup() { [ -z "$MOUNT" ] || hdiutil detach "$MOUNT" -quiet || true; rm -rf "$STAGE"; } # nur eigene Temp-Dateien
trap cleanup EXIT

# --- Notizen der Version aus CHANGELOG.md ---
/usr/bin/python3 -I - "$REPO_DIR/CHANGELOG.md" "${TAG#v}" "$STAGE/notes.md" <<'PY'
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
m = re.search(r"^## \[?" + re.escape(sys.argv[2]) + r"\b.*?\n(.*?)(?=^## |\Z)", text, re.S | re.M)
if not m or not m.group(1).strip():
    sys.exit(f"❌ Kein Abschnitt für {sys.argv[2]} in CHANGELOG.md")
open(sys.argv[3], "w", encoding="utf-8").write(m.group(1).strip() + "\n")
PY

# --- DMG: App, Verweis auf „Programme“, Fensterlayout. Sonst nichts. ---
ROOT="$STAGE/root"; mkdir -p "$ROOT" "$STAGE/out"
ditto "$APP" "$ROOT/Tec12Text.app"
xattr -cr "$ROOT/Tec12Text.app"
ln -s /Applications "$ROOT/Programme"
LAYOUT="$REPO_DIR/docs/custom/branding/dmg"
if [ -f "$LAYOUT/DS_Store" ]; then
    cp "$LAYOUT/DS_Store" "$ROOT/.DS_Store"
    mkdir "$ROOT/.background"; cp "$LAYOUT/hintergrund.png" "$ROOT/.background/hintergrund.png"
fi
hdiutil create -volname "Tec12Text" -srcfolder "$ROOT" -fs HFS+ -format ULFO "$STAGE/out/Tec12Text.dmg" >/dev/null

# --- Prüfen: Inhalt, Signatur, keine Zugangsdaten ---
hdiutil verify "$STAGE/out/Tec12Text.dmg" >/dev/null 2>&1 || fail "DMG beschädigt."
MOUNT="$STAGE/mnt"; mkdir "$MOUNT"
hdiutil attach -nobrowse -readonly -mountpoint "$MOUNT" "$STAGE/out/Tec12Text.dmg" >/dev/null
EXTRA="$(ls -A "$MOUNT" | /usr/bin/grep -vxE 'Tec12Text\.app|Programme|\.DS_Store|\.background|\.fseventsd|\.Trashes' || true)"
[ -z "$EXTRA" ] || fail "Unerwartete Dateien in der DMG: $EXTRA"
codesign --verify --deep --strict "$MOUNT/Tec12Text.app" || fail "Signatur in der DMG ungültig."
if find "$MOUNT" \( -name 'settings.json' -o -name '*api_key*' -o -name 'provider.json*' -o -name '*.p12' -o -name '*.enc' -o -name '.setup' \) 2>/dev/null | /usr/bin/grep -q .; then
    fail "Zugangsdaten in der DMG gefunden."
fi
if LC_ALL=C /usr/bin/grep -rlaE 'sk-(proj|svcacct)-[A-Za-z0-9_-]{20,}|BEGIN (RSA |EC )?PRIVATE KEY' "$MOUNT/Tec12Text.app" 2>/dev/null | /usr/bin/grep -q .; then
    fail "Etwas in der App sieht aus wie ein Schlüssel."
fi
if LC_ALL=C /usr/bin/grep -rqaF "$HOME/" "$MOUNT/Tec12Text.app"; then fail "Der Benutzerordner dieses Macs steht noch in der App."; fi
hdiutil detach "$MOUNT" -quiet; MOUNT=""

# --- Unterschreiben und Update-Liste schreiben ---
# Der geheime Schlüssel geht nur über die Standardeingabe, nie als Argument oder Datei.
sign() { security find-generic-password -s "${CM_SIGN_SERVICE:?}" -a update-key -w | "$SIGN_UPDATE" --ed-key-file - "$@"; }
SIGNATURE="$(sign -p "$STAGE/out/Tec12Text.dmg")"
[ -n "$SIGNATURE" ] || fail "Unterschrift fehlt."
MIN_OS="$(info LSMinimumSystemVersion)"
/usr/bin/python3 -I - "$STAGE/notes.md" "$STAGE/out/Tec12Text.dmg" "$STAGE/out/appcast.xml" "$CM_REPO" "$TAG" "$BUILD" "${MIN_OS:-14.0}" "$SIGNATURE" <<'PY'
import os, sys
from email.utils import formatdate
from xml.sax.saxutils import escape, quoteattr
notes, dmg, out, repo, tag, build, min_os, sig = sys.argv[1:]
body = escape(open(notes, encoding="utf-8").read())
url = f"https://github.com/{repo}/releases/download/{tag}/Tec12Text.dmg"
open(out, "w", encoding="utf-8").write(f"""<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
  <channel>
    <title>Tec12Text</title>
    <link>https://github.com/{repo}</link>
    <language>de</language>
    <item>
      <title>Tec12Text {escape(tag[1:])}</title>
      <pubDate>{formatdate(usegmt=True)}</pubDate>
      <sparkle:version>{escape(build)}</sparkle:version>
      <sparkle:shortVersionString>{escape(tag[1:])}</sparkle:shortVersionString>
      <sparkle:minimumSystemVersion>{escape(min_os)}</sparkle:minimumSystemVersion>
      <description sparkle:format="markdown">{body}</description>
      <enclosure url={quoteattr(url)} length="{os.path.getsize(dmg)}" type="application/octet-stream" sparkle:edSignature={quoteattr(sig)}/>
    </item>
  </channel>
</rss>
""")
PY
xmllint --noout "$STAGE/out/appcast.xml"
sign "$STAGE/out/appcast.xml" >/dev/null
sign --verify "$STAGE/out/appcast.xml" >/dev/null || fail "Unterschrift der Update-Liste ungültig."
sign --verify "$STAGE/out/Tec12Text.dmg" "$SIGNATURE" >/dev/null || fail "Unterschrift der DMG ungültig."

mkdir -p "$(dirname "$OUT")"
mv "$STAGE/out" "$OUT"
cp "$STAGE/notes.md" "$OUT/notizen.md"
echo "✅ $OUT"; ls -lh "$OUT" | tail -n +2 | awk '{print "   "$5"  "$9}'

if [ "$PUBLISH" = true ]; then
    [ -z "$(git -C "$REPO_DIR" status --porcelain)" ] || fail "Es gibt nicht gesicherte Änderungen. Erst committen."
    [ "$(git -C "$REPO_DIR" rev-parse "$TAG^{commit}" 2>/dev/null)" = "$(git -C "$REPO_DIR" rev-parse HEAD)" ] || fail "Tag $TAG fehlt oder zeigt nicht auf den aktuellen Stand."
    git -C "$REPO_DIR" ls-remote --exit-code --tags tec12text "refs/tags/$TAG" >/dev/null || fail "Tag $TAG ist noch nicht auf GitHub (git push tec12text $TAG)."
    gh release create "$TAG" --repo "$CM_REPO" --verify-tag --latest --title "Tec12Text ${TAG#v}" --notes-file "$OUT/notizen.md" \
        "$OUT/Tec12Text.dmg" "$OUT/appcast.xml"
    if [ "$(gh repo view "$CM_REPO" --json visibility -q .visibility)" != "PUBLIC" ]; then
        echo "⚠️  Das Repo ist privat: Download und automatische Updates funktionieren erst, wenn es öffentlich ist."
    fi
fi
