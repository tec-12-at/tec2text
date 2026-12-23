#!/bin/bash
# [CM-CUSTOM F11] Grafiken der GitHub-Startseite und den DMG-Hintergrund aus HTML erzeugen.
# Quellen: docs/custom/branding/github/quelle/*.html · braucht Google Chrome oder Playwright-Chromium.
set -euo pipefail
G="$(cd "$(dirname "$0")/../docs/custom/branding" && pwd)"
CHROME="$(ls -d "$HOME"/Library/Caches/ms-playwright/chromium_headless_shell-*/chrome-headless-shell-mac-*/chrome-headless-shell 2>/dev/null | tail -1 || true)"
[ -n "$CHROME" ] || CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
PROFILE="$(mktemp -d)"; trap 'rm -rf "$PROFILE"' EXIT
bild() { # Name Breite Höhe Skalierung Ziel
    "$CHROME" --headless --user-data-dir="$PROFILE" --allow-file-access-from-files --hide-scrollbars --default-background-color=00000000 \
        --force-device-scale-factor="$4" --window-size="$2,$3" --screenshot="$5" "file://$G/github/quelle/$1.html" >/dev/null 2>&1
    [ -s "$5" ] || { echo "❌ $1"; exit 1; }
}
bild kopf 1280 560 2 "$G/github/kopf.png"
bild knopf 460 76 2 "$G/github/knopf.png"
bild schritt-1 760 300 2 "$G/github/schritt-1.png"
bild schritt-2 760 300 2 "$G/github/schritt-2.png"
bild schritt-3 760 300 2 "$G/github/schritt-3.png"
bild schritt-4 760 600 2 "$G/github/schritt-4.png"
bild ansichten 1280 860 2 "$G/github/ansichten.png"
bild dmg 640 400 1 "$G/dmg/hintergrund.png"
echo "✅ Grafiken erzeugt"
