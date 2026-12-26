#!/bin/bash
# [CM-CUSTOM] Eigenes Skript, nicht Teil von Upstream. Doku: docs/custom/CUSTOM_FEATURES.md
#
# Baut eine Installer-DMG für weitere EIGENE Macs mit vorbefüllten Zugangsdaten:
#   - Tec12Text.app (eigener Build, Standard: ./Tec12Text.app, sonst ./Blitztext.app)
#   - settings.json dieses Macs
#   - das gewählte lokale Whisper-Modell und die Tokenizer
#   - OpenAI-Key + Anbieter-Konfiguration (landen beim Einrichten im Schlüsselbund)
#
#   ./scripts/cm-make-installer-dmg.sh [--encrypt] [pfad/zur/App.app] [ziel.dmg]
#   Standard-Ziel: Installationsdateien/<App>-<Version>-cm<n>-Installer.dmg im Projektordner
#
#   --encrypt  [CM-CUSTOM F8] DMG mit AES-256 verschlüsseln. Das Passwort tippst du selbst
#              ein; es wird beim Öffnen der DMG auf dem anderen Mac abgefragt.
#
# ⚠️  Ohne --encrypt enthält die DMG den API-Key im Klartext. Nur für eigene Geräte.
# Temporäre Dateien werden am Ende gelöscht, die DMG wird nie gemountet gelassen.
set -euo pipefail

ENCRYPT=false
if [ "${1:-}" = "--encrypt" ]; then ENCRYPT=true; shift; fi

REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
DEFAULT_APP="$REPO_DIR/Tec12Text.app"
[ -d "$DEFAULT_APP" ] || DEFAULT_APP="$REPO_DIR/Blitztext.app"
APP_SRC="${1:-$DEFAULT_APP}"
APP_NAME="$(basename "$APP_SRC" .app)"
VERSION=$(defaults read "$APP_SRC/Contents/Info.plist" CFBundleShortVersionString 2>/dev/null || echo "x")
# [CM-CUSTOM] Ziel: Projektordner „Installationsdateien“ (Git und build.sh ignorieren ihn),
# Name mit der eigenen Versionsnummer aus dem letzten Tag, z. B. Tec12Text-1.16.4-cm5-Installer.dmg.
CM_VERSION="$(git -C "$REPO_DIR" describe --tags --abbrev=0 --match 'v*-cm*' 2>/dev/null | sed 's/^v//')"
[ -n "$CM_VERSION" ] || CM_VERSION="$VERSION-cm"
INSTALL_DIR="$REPO_DIR/Installationsdateien"
mkdir -p "$INSTALL_DIR" && chmod 700 "$INSTALL_DIR"
OUT="${2:-$INSTALL_DIR/$APP_NAME-$CM_VERSION-Installer.dmg}"
SUPPORT="$HOME/Library/Application Support/Blitztext"

[ -d "$APP_SRC" ] || { echo "❌ App nicht gefunden: $APP_SRC (erst ./build.sh)"; exit 1; }
if [ -e "$OUT" ]; then
    echo "❌ $OUT existiert schon. Bitte umbenennen oder anderen Zielpfad angeben."
    exit 1
fi

STAGE="$(mktemp -d -t blitztext-dmg)"
MOUNTPOINT=""
cleanup() {
    [ -n "$MOUNTPOINT" ] && hdiutil detach "$MOUNTPOINT" -quiet 2>/dev/null || true
    rm -rf "$STAGE"   # nur unser eigenes Temp-Verzeichnis
}
trap cleanup EXIT

ROOT="$STAGE/root"
mkdir -p "$ROOT/.setup/models/whisperkit"
umask 077

echo "📦 App ($APP_NAME) ..."
ditto "$APP_SRC" "$ROOT/$APP_NAME.app"
xattr -cr "$ROOT/$APP_NAME.app"
codesign --verify --deep --strict "$ROOT/$APP_NAME.app"

echo "⚙️  Einstellungen ..."
cp "$SUPPORT/settings.json" "$ROOT/.setup/settings.json"

MODEL=$(/usr/bin/python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1])).get("app",{}).get("selectedLocalTranscriptionModelName",""))' "$SUPPORT/settings.json")
if [ -n "$MODEL" ] && [ -d "$SUPPORT/models/whisperkit/$MODEL" ]; then
    echo "🧠 Modell $MODEL ..."
    ditto "$SUPPORT/models/whisperkit/$MODEL" "$ROOT/.setup/models/whisperkit/$MODEL"
fi
# [CM-CUSTOM F13] Parakeet (Standard-Spracherkennung) mitliefern, damit der Ziel-Mac sofort
# diktieren kann und nichts nachladen muss.
if [ "$MODEL" = "parakeet-tdt-0.6b-v3" ] && [ -d "$SUPPORT/models/parakeet" ]; then
    echo "🧠 Modell Parakeet ..."
    ditto "$SUPPORT/models/parakeet" "$ROOT/.setup/models/parakeet"
fi
if [ -d "$SUPPORT/models/tokenizers" ]; then
    ditto "$SUPPORT/models/tokenizers" "$ROOT/.setup/models/tokenizers"
fi

# [CM-CUSTOM F8] „Immer erlauben“ gäbe /usr/bin/security und damit jedem Programm dauerhaft Zugriff.
echo "🔑 OpenAI-Key aus dem Schlüsselbund (fragt macOS nach Zugriff: nur „Erlauben“, nicht „Immer erlauben“) ..."
KEYFILE="$ROOT/.setup/openai_api_key"
security find-generic-password -s app.blitztext.ai-provider -a openAI -w > "$KEYFILE" 2>/dev/null \
  || security find-generic-password -s app.blitztext.preview.credentials -a openAIAPIKey -w > "$KEYFILE" 2>/dev/null \
  || { echo "   ⚠️  Kein OpenAI-Key gefunden – DMG ohne Key."; rm -f "$KEYFILE"; }
# Anbieter-Konfiguration (UserDefaults AIProviderStore.config), Fallback: OpenAI-Standard
defaults export app.blitztext.mac - 2>/dev/null | /usr/bin/python3 -I -c '
import base64, plistlib, sys
try:
    data = plistlib.loads(sys.stdin.buffer.read()).get("AIProviderStore.config")
except Exception:
    data = None
if isinstance(data, bytes):
    sys.stdout.write(base64.b64encode(data).decode())
' > "$ROOT/.setup/provider.json.b64" || true
[ -s "$ROOT/.setup/provider.json.b64" ] || rm -f "$ROOT/.setup/provider.json.b64"

cat > "$ROOT/$APP_NAME einrichten.command" <<'SETUP'
#!/bin/bash
# Eigener Build (CM-CUSTOM): Installation mit vorbefüllten Zugangsdaten.
set -euo pipefail
SRC="$(cd "$(dirname "$0")" && pwd)"; SETUP="$SRC/.setup"
APP_SRC="$(ls -d "$SRC"/*.app | head -1)"; APP_NAME="$(basename "$APP_SRC")"
APP="/Applications/$APP_NAME"; SUPPORT="$HOME/Library/Application Support/Blitztext"

echo "⚡️ $APP_NAME wird eingerichtet ..."
# Blitztext und Tec12Text teilen Bundle-ID und Programmnamen: über die ID beenden.
if pgrep -x Blitztext >/dev/null; then
    osascript -e 'tell application id "app.blitztext.mac" to quit' 2>/dev/null || true; sleep 1
fi

echo "• App nach /Applications"
# Gleiche Bundle-ID: eine ältere Blitztext.app, Tec2Text.app bzw. Tec12Text.app kommt in den Papierkorb (nicht gelöscht).
for old in "/Applications/Blitztext.app" "/Applications/Tec2Text.app" "/Applications/Tec12Text.app"; do
    if [ -d "$old" ]; then mv "$old" "$HOME/.Trash/$(basename "$old" .app)-alt-$(date +%Y%m%d-%H%M%S).app"; echo "  ($(basename "$old") liegt im Papierkorb)"; fi
done
ditto "$APP_SRC" "$APP"
xattr -dr com.apple.quarantine "$APP" 2>/dev/null || true

echo "• Einstellungen"
mkdir -p "$SUPPORT/models"
[ -f "$SUPPORT/settings.json" ] && cp "$SUPPORT/settings.json" "$SUPPORT/settings.json.bak-$(date +%Y%m%d-%H%M%S)"
cp "$SETUP/settings.json" "$SUPPORT/settings.json"

echo "• Lokale Modelle"
ditto "$SETUP/models" "$SUPPORT/models"

if [ -s "$SETUP/openai_api_key" ]; then
    echo "• OpenAI-Key in den Schlüsselbund"
    # [CM-CUSTOM F8] Key über die Standardeingabe an `security -i`, nicht als Argument:
    # so taucht er nie in der Prozessliste (ps) auf.
    # [CM-CUSTOM F8] Nur die App steht auf der Zugriffsliste, nie /usr/bin/security: Das darf jeder
    # Prozess starten und könnte den Key damit ohne Abfrage lesen. Ein vorhandener Eintrag wird
    # vorher gelöscht, denn ein Update (-U) würde seine alte Zugriffsliste behalten.
    KEY="$(tr -d '\r\n' < "$SETUP/openai_api_key")"
    security delete-generic-password -s app.blitztext.ai-provider -a openAI >/dev/null 2>&1 || true
    printf 'add-generic-password -s app.blitztext.ai-provider -a openAI -T "%s" -w "%s"\n' "$APP" "$KEY" \
        | security -i >/dev/null \
        || echo "  ⚠️  Der Key wurde nicht gespeichert. Bitte in der App unter Einstellungen › Modelle eingeben."
    unset KEY
    if [ -s "$SETUP/provider.json.b64" ]; then
        PROVIDER_HEX=$(base64 -D < "$SETUP/provider.json.b64" | xxd -p | tr -d '\n')
    else
        # [CM-CUSTOM F9] Standardmodell GPT-6 Luna (gpt-4o-mini wird am 14.01.2027 abgeschaltet).
        PROVIDER_HEX=$(printf '%s' '{"provider":"openAI","model":"gpt-6-luna","baseURL":"https:\/\/api.openai.com\/v1"}' | xxd -p | tr -d '\n')
    fi
    defaults write app.blitztext.mac AIProviderStore.config -data "$PROVIDER_HEX"
    defaults write app.blitztext.mac CMCustom.didMigrateLegacyOpenAIKey -bool true
fi

echo; echo "✅ Fertig. Mikrofon und Bedienungshilfen erlauben, bei Schlüsselbund-Frage „Immer erlauben“."
echo "⚠️  Diese DMG enthält deinen API-Key – bitte jetzt löschen."
open "$APP"
SETUP
chmod +x "$ROOT/$APP_NAME einrichten.command"

cat > "$ROOT/LIESMICH.txt" <<EOF
$APP_NAME $VERSION (eigener Build mit CM-CUSTOM-Features, basiert auf Blitztext, MIT-Lizenz)

1. Doppelklick auf „$APP_NAME einrichten.command“.
   Blockiert macOS das Skript, im Terminal ausführen:
       bash "/Volumes/$APP_NAME/$APP_NAME einrichten.command"
2. Mikrofon erlauben, Bedienungshilfen aktivieren, $APP_NAME neu starten.
3. Fragt macOS nach dem Schlüsselbund: „Immer erlauben“.

Kürzel: fn + Shift (MacBook-Tastatur) · Ctrl + Shift (Logitech MX Keys)
Rechtsklick aufs Menüleisten-Icon: Beenden.
Updates kommen automatisch.

⚠️  Enthält den OpenAI API Key. Nach der Installation löschen.
EOF

echo "💿 Erzeuge DMG ..."
if [ "$ENCRYPT" = true ]; then
    # [CM-CUSTOM F8] Passwort nur interaktiv, nie als Argument oder Datei.
    read -r -s -p "DMG-Passwort: " PW1; echo
    read -r -s -p "DMG-Passwort wiederholen: " PW2; echo
    [ -n "$PW1" ] && [ "$PW1" = "$PW2" ] || { echo "❌ Passwörter leer oder ungleich."; exit 1; }
    printf '%s' "$PW1" | hdiutil create -volname "$APP_NAME" -srcfolder "$ROOT" -fs HFS+ -format ULFO \
        -encryption AES-256 -stdinpass "$OUT" >/dev/null
    unset PW1 PW2
else
    hdiutil create -volname "$APP_NAME" -srcfolder "$ROOT" -fs HFS+ -format ULFO "$OUT" >/dev/null
fi

if [ "$ENCRYPT" = false ]; then
    echo "🔍 Prüfe DMG ..."
    hdiutil verify "$OUT" >/dev/null
    MOUNTPOINT=$(hdiutil attach -nobrowse -readonly "$OUT" | awk -F'\t' '/\/Volumes\//{print $NF}')
    codesign --verify --deep --strict "$MOUNTPOINT/$APP_NAME.app"
    bash -n "$MOUNTPOINT/$APP_NAME einrichten.command"
    hdiutil detach "$MOUNTPOINT" -quiet; MOUNTPOINT=""
fi

echo "✅ $OUT ($(du -h "$OUT" | cut -f1))"
if [ "$ENCRYPT" = true ]; then
    echo "🔒 Verschlüsselt (AES-256). Passwort getrennt von der DMG aufbewahren."
else
    echo "⚠️  Enthält den API-Key im Klartext – nur für eigene Geräte, besser mit --encrypt bauen."
fi
