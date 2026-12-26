#!/bin/bash
set -euo pipefail

# Blitztext macOS App - Build & Run
# Voraussetzungen: Xcode Command Line Tools, xcodegen

RUN_AFTER=false
INSTALL_APP=false
BUILD_CONFIGURATION="Release"
UNIVERSAL_ARCHS="arm64 x86_64"
# Signing identity for the finished app. Default "-" is ad hoc: works on this Mac, but
# macOS treats every rebuild as a new app and asks for the Accessibility permission again.
# Set CODESIGN_IDENTITY to a certificate from `security find-identity -v -p codesigning`,
# e.g. "Apple Development: Name (TEAMID)" from a free Apple ID in Xcode, and the
# permission survives rebuilds. The app needs no provisioning profile for that.
CODESIGN_IDENTITY="${CODESIGN_IDENTITY:--}"

for arg in "$@"; do
    case "$arg" in
        --debug)
            BUILD_CONFIGURATION="Debug"
            ;;
        --run)
            RUN_AFTER=true
            ;;
        --install)
            INSTALL_APP=true
            ;;
        --release)
            BUILD_CONFIGURATION="Release"
            ;;
        *)
            echo "Unbekannte Option: $arg"
            echo "Verwendung: ./build.sh [--install] [--run] [--release] [--debug]"
            exit 1
            ;;
    esac
done

verify_universal_app() {
    local app_path="$1"
    local app_name
    local binary_path
    local archs

    # [CM-CUSTOM F7] Das Bundle kann „Tec12Text.app“ heißen, das Binary bleibt „Blitztext“:
    # deshalb den Namen aus CFBundleExecutable lesen statt aus dem Ordnernamen.
    app_name="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$app_path/Contents/Info.plist" 2>/dev/null || basename "$app_path" .app)"
    binary_path="$app_path/Contents/MacOS/$app_name"

    if [ ! -f "$binary_path" ]; then
        echo "❌ Konnte App-Binary nicht finden: $binary_path"
        exit 1
    fi

    archs="$(lipo -archs "$binary_path" 2>/dev/null || true)"

    if [[ -z "$archs" ]]; then
        echo "❌ Konnte Architekturen nicht lesen: $binary_path"
        file "$binary_path" 2>/dev/null || true
        exit 1
    fi

    if [[ " $archs " != *" arm64 "* || " $archs " != *" x86_64 "* ]]; then
        echo "❌ Build ist nicht universal. Erwartet: arm64 + x86_64"
        echo "   Gefunden: $archs"
        file "$binary_path" 2>/dev/null || true
        exit 1
    fi

    echo "✅ Universal Binary verifiziert: $archs"
}

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$SCRIPT_DIR/BlitztextMac"
PROJECT_FILE="$PROJECT_DIR/BlitztextMac.xcodeproj"
# Keep DerivedData outside iCloud-synced folders (Desktop/Documents): the file
# provider adds com.apple.FinderInfo xattrs to bundles, which breaks codesign with
# "resource fork, Finder information, or similar detritus not allowed".
# (cmagnussen/blitztext-app PR #5)
DERIVED_DATA_PATH="$HOME/Library/Caches/blitztext-build/derivedData"

# [CM-CUSTOM F7] Tec12Text-Branding (TecOneTwo-CI). Das Repo bleibt upstream-nah: die Quellen
# werden in eine Arbeitskopie gespiegelt, dort ersetzt scripts/cm-branding.py Texte, Farben,
# Schrift und Icons, gebaut wird aus der Arbeitskopie. Ergebnis: Tec12Text.app.
# Ohne Branding (Original-Look): CM_BRANDING=0 ./build.sh
APP_BUNDLE_NAME="Blitztext"
if [ "${CM_BRANDING:-1}" = "1" ]; then
    BRANDED_ROOT="$HOME/Library/Caches/blitztext-build/branded-src"
    echo "🎨 Bereite Tec12Text-Branding vor (Arbeitskopie: $BRANDED_ROOT) ..."
    mkdir -p "$BRANDED_ROOT"
    # --delete räumt nur die eigene Arbeitskopie im Build-Cache auf, nie das Repo.
    rsync -a --delete \
        --exclude '.git/' --exclude '.derivedData*/' --exclude '*.app/' \
        --exclude 'BlitztextMac/BlitztextMac.xcodeproj/' --exclude 'docs/screenshots/' \
        --exclude '.*backup*/' --exclude '*.p12' --exclude '*.enc' --exclude '*.local.env' --exclude 'intern/' --exclude 'Installationsdateien/' --exclude '*.dmg' \
        "$SCRIPT_DIR/" "$BRANDED_ROOT/"
    /usr/bin/python3 -I "$SCRIPT_DIR/scripts/cm-branding.py" "$BRANDED_ROOT" "$SCRIPT_DIR"
    # [CM-CUSTOM F9] Freigegebene Texte (Sie-Form) einsetzen, Quelle docs/custom/texte/freigegeben.json.
    /usr/bin/python3 -I "$SCRIPT_DIR/scripts/cm-texts.py" "$BRANDED_ROOT" "$SCRIPT_DIR"
    PROJECT_DIR="$BRANDED_ROOT/BlitztextMac"
    PROJECT_FILE="$PROJECT_DIR/BlitztextMac.xcodeproj"
    APP_BUNDLE_NAME="Tec12Text"
fi
cd "$PROJECT_DIR"

if command -v xcodegen &> /dev/null; then
    echo "⚙️  Generiere Xcode-Projekt ..."
    xcodegen generate 2>&1
elif [ -d "$PROJECT_FILE" ]; then
    echo "⚠️  xcodegen nicht gefunden – nutze vorhandenes Xcode-Projekt."
elif command -v brew &> /dev/null; then
    echo "📦 Installiere xcodegen ..."
    brew install xcodegen
    echo "⚙️  Generiere Xcode-Projekt ..."
    xcodegen generate 2>&1
else
    echo "❌ xcodegen fehlt und Homebrew ist nicht installiert."
    echo "   Installiere xcodegen oder stelle sicher, dass $PROJECT_FILE vorhanden ist."
    exit 1
fi

# [CM-CUSTOM F5] Neue Paketversionen brauchen einen frischen Build-Cache: Xcode merkt sich sonst
# alte Paket-Schalter (FluidAudio 0.17 → 0.18: „cannot find OfflineDiarizerManager“).
PACKAGES_HASH="$(sed -n '/^packages:/,/^targets:/p' "$PROJECT_DIR/project.yml" | shasum -a 256 | cut -d' ' -f1)"
PACKAGES_STAMP="$HOME/Library/Caches/blitztext-build/packages.sha256"
MLX_CACHE="$HOME/Library/Caches/blitztext-build/mlx-metallib"
MLX_BUNDLE="mlx-swift_Cmlx.bundle/Contents/Resources/default.metallib"
mlx_revision() { git -C "$DERIVED_DATA_PATH/SourcePackages/checkouts/mlx-swift" rev-parse HEAD 2>/dev/null || true; }
# Übersetzte Metal-Bibliothek je mlx-Version aufheben (Rückfallweg, siehe unten).
save_mlx_metallib() {
    local source="$DERIVED_DATA_PATH/Build/Products/Release/$MLX_BUNDLE" rev
    rev="$(mlx_revision)"
    if [ -n "$rev" ] && [ -f "$source" ] && [ ! -f "$MLX_CACHE/$rev.metallib" ]; then
        mkdir -p "$MLX_CACHE" && cp "$source" "$MLX_CACHE/$rev.metallib"
    fi
}
save_mlx_metallib
if [ -d "$DERIVED_DATA_PATH" ] && [ "$(cat "$PACKAGES_STAMP" 2>/dev/null)" != "$PACKAGES_HASH" ]; then
    echo "🧹 Paketversionen geändert – lege den Build-Cache neu an"
    rm -rf "$DERIVED_DATA_PATH" # nur der eigene Build-Cache unter ~/Library/Caches
    # Auch die alte Paketliste der Arbeitskopie: Xcode lädt sonst zuerst die alte Version und
    # behält deren Schalter. Sie wird unten aus BlitztextMac/Package.resolved neu eingesetzt.
    if [ "${CM_BRANDING:-1}" = "1" ]; then
        rm -f "$BRANDED_ROOT/BlitztextMac/BlitztextMac.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved"
    fi
fi

# [CM-CUSTOM F8] Lieferkette: nur die eingecheckten Paketstände bauen. BlitztextMac/Package.resolved
# nennt für jedes Swift-Paket, auch die indirekten, den genauen Commit. Ohne die Datei nähme Xcode bei
# frischem Cache die neueste passende Version oder einen verschobenen Tag. Passt die Datei nicht zu
# project.yml oder fehlt darin ein Paket, das neu geladen werden müsste, bricht xcodebuild ab
# (-onlyUsePackageVersionsFromResolvedFile).
# Paketstände bewusst ändern: docs/custom/UPDATE_WORKFLOW.md, „Paketstände erneuern“.
PACKAGES_LOCK="$SCRIPT_DIR/BlitztextMac/Package.resolved"
[ -f "$PACKAGES_LOCK" ] || { echo "❌ Paketstände fehlen: $PACKAGES_LOCK"; exit 1; }
RESOLVED_DIR="$PROJECT_FILE/project.xcworkspace/xcshareddata/swiftpm"
mkdir -p "$RESOLVED_DIR"
cp -f "$PACKAGES_LOCK" "$RESOLVED_DIR/Package.resolved"

# [CM-CUSTOM F5] Seit Xcode 26 ist das Metal-Werkzeug ein eigener Download und fehlt nach jedem
# Xcode-Update (Nachinstallieren: xcodebuild -downloadComponent MetalToolchain). Ohne das Werkzeug
# werden die Metal-Dateien übersprungen und die Bibliothek eines früheren Builds derselben
# mlx-Version eingesetzt. Gibt es keine passende, bricht der Build unten ab.
METAL_ARGS=()
if ! xcrun metal --version >/dev/null 2>&1; then
    echo "⚠️  Metal-Werkzeug fehlt – verwende die Metal-Bibliothek eines früheren Builds (gleiche mlx-Version)."
    METAL_ARGS=("EXCLUDED_SOURCE_FILE_NAMES=*.metal")
fi

# [CM-CUSTOM F15] Automatische Updates kommen aus dem eigenen Kanal (scripts/cm-update-channel.env),
# nie aus dem von Blitztext: Sonst würde das offizielle Release diese App ersetzen und die eigenen
# Funktionen wären weg. Ohne Branding, ohne feste Signatur oder im Debug-Build bleiben Updates aus.
. "$SCRIPT_DIR/scripts/cm-update-channel.env"
UPDATE_ARGS=("SPARKLE_FEED_URL=")
CM_UPDATES=0
if [ "${CM_BRANDING:-1}" = "1" ] && [ "${CM_SIGNING:-1}" = "1" ] && [ "$BUILD_CONFIGURATION" = "Release" ] \
    && [ -n "$CM_UPDATE_PUBLIC_KEY" ]; then
    CM_UPDATES=1
    UPSTREAM_BUILD="$(sed -n 's/^ *CURRENT_PROJECT_VERSION: *"\([0-9]*\)".*/\1/p' "$PROJECT_DIR/project.yml" | head -1)"
    [ -n "$UPSTREAM_BUILD" ] || { echo "❌ Build-Nummer in project.yml nicht gefunden."; exit 1; }
    UPDATE_ARGS=(
        "SPARKLE_FEED_URL=$CM_FEED_URL"
        "SPARKLE_PUBLIC_ED_KEY=$CM_UPDATE_PUBLIC_KEY"
        "CURRENT_PROJECT_VERSION=$UPSTREAM_BUILD.$CM_NUMBER"
    )
fi

# Bauen
echo "🔨 Baue Blitztext ..."
xcodebuild \
    -project BlitztextMac.xcodeproj \
    -scheme BlitztextMac \
    -destination 'platform=macOS' \
    -configuration "$BUILD_CONFIGURATION" \
    -derivedDataPath "$DERIVED_DATA_PATH" \
    -onlyUsePackageVersionsFromResolvedFile \
    ONLY_ACTIVE_ARCH=NO \
    ARCHS="$UNIVERSAL_ARCHS" \
    "${UPDATE_ARGS[@]}" \
    ${METAL_ARGS[@]+"${METAL_ARGS[@]}"} \
    clean build
echo "$PACKAGES_HASH" > "$PACKAGES_STAMP"

# App finden
APP_PATH="$DERIVED_DATA_PATH/Build/Products/$BUILD_CONFIGURATION/Blitztext.app"

if [ ! -d "$APP_PATH" ]; then
    echo "❌ Build fehlgeschlagen – keine App gefunden."
    exit 1
fi

verify_universal_app "$APP_PATH"

# Resources manuell ins Bundle kopieren (xcodegen kopiert sie nicht automatisch)
echo "📋 Kopiere Resources ..."
RESOURCES_DIR="$APP_PATH/Contents/Resources"
mkdir -p "$RESOURCES_DIR"
cp -f "$PROJECT_DIR/Resources/AppIcon.icns" "$RESOURCES_DIR/" 2>/dev/null || true
cp -f "$PROJECT_DIR/Resources/menubar_icon.png" "$RESOURCES_DIR/" 2>/dev/null || true
cp -f "$PROJECT_DIR/Resources/menubar_icon@2x.png" "$RESOURCES_DIR/" 2>/dev/null || true

# [CM-CUSTOM F5] Metal-Bibliothek für das lokale KI-Modell (mlx) sicherstellen, siehe oben.
if [ ${#METAL_ARGS[@]} -gt 0 ]; then
    MLX_SOURCE="$MLX_CACHE/$(mlx_revision).metallib"
    if [ ! -f "$MLX_SOURCE" ]; then
        echo "❌ Metal-Bibliothek für diese mlx-Version fehlt. Bitte ausführen:"
        echo "   xcodebuild -downloadComponent MetalToolchain"
        exit 1
    fi
    mkdir -p "$(dirname "$RESOURCES_DIR/$MLX_BUNDLE")"
    cp -f "$MLX_SOURCE" "$RESOURCES_DIR/$MLX_BUNDLE"
else
    save_mlx_metallib
fi
[ -f "$RESOURCES_DIR/$MLX_BUNDLE" ] || { echo "❌ Metal-Bibliothek fehlt in der App."; exit 1; }

# Ziel vorab bestimmen: nur einmal kopieren, signieren und pruefen, ohne zweite Kopie
# im Projektordner (cmagnussen/blitztext-app PR #16).
if [ "$INSTALL_APP" = true ]; then
    APPS_DIR="/Applications"
    DEST="$APPS_DIR/$APP_BUNDLE_NAME.app" # [CM-CUSTOM F7] Tec12Text.app, eine alte Blitztext.app bleibt unberührt
    if [ ! -w "$APPS_DIR" ]; then
        echo "❌ /Applications ist nicht beschreibbar."
        echo "   Fuehre den Befehl mit passenden Rechten erneut aus oder ziehe die App manuell nach /Applications."
        exit 1
    fi
else
    DEST="$SCRIPT_DIR/$APP_BUNDLE_NAME.app" # [CM-CUSTOM F7]
fi

rm -rf "$DEST"
cp -R "$APP_PATH" "$DEST"
# iCloud or the file provider may have added xattrs again; codesign refuses them.
xattr -cr "$DEST" 2>/dev/null || true
# [CM-CUSTOM F15] Updates still laden und einrichten; nur signierte Feeds und Pakete annehmen.
if [ "$CM_UPDATES" = "1" ]; then
    for key in SUAutomaticallyUpdate SURequireSignedFeed SUVerifyUpdateBeforeExtraction; do
        /usr/libexec/PlistBuddy -c "Delete :$key" "$DEST/Contents/Info.plist" 2>/dev/null || true
        /usr/libexec/PlistBuddy -c "Add :$key bool true" "$DEST/Contents/Info.plist"
    done
    echo "🔄 Automatische Updates aktiv (Build $UPSTREAM_BUILD.$CM_NUMBER)"
fi
# [CM-CUSTOM F8] Benutzerordner des Build-Macs aus den Programmdateien nehmen (vor dem Signieren).
/usr/bin/python3 -I "$SCRIPT_DIR/scripts/cm-neutral-paths.py" "$DEST"
# [CM-CUSTOM F8] Hardened Runtime: blockiert Code-Einschleusung (DYLD_INSERT_LIBRARIES u. a.)
# und das Anhängen fremder Prozesse. Die Entitlements (Mikrofon, Netzwerk) kommen sonst nicht
# in die ad-hoc-Signatur. disable-library-validation ist nötig, weil ad-hoc-Signaturen keine
# Team-ID haben (Begründung und Test: scripts/cm-hardened.entitlements, docs/custom/SECURITY_AUDIT.md).
# Original-Signatur ohne Härtung: CM_HARDENING=0 ./build.sh
# [CM-CUSTOM F12] Feste Signatur statt ad-hoc, wenn eingerichtet (scripts/cm-setup-signing.sh).
# Ad-hoc ändert sich die Kennung mit jedem Build, und macOS verlangt nach jedem Update die
# Freigaben (Bedienungshilfen, Mikrofon) neu. Mit dem festen Zertifikat bleibt sie gleich.
# Ad-hoc erzwingen: CM_SIGNING=0 ./build.sh
SIGN_IDENTITY="-"
SIGN_KEYCHAIN_ARGS=()
# Wo die Schlüssel liegen, steht nur auf dem Build-Mac (Vorlage: scripts/cm-signing.env.example).
CM_SIGN_KEYCHAIN=""; CM_SIGN_SERVICE=""
if [ -f "$SCRIPT_DIR/scripts/cm-signing.local.env" ]; then . "$SCRIPT_DIR/scripts/cm-signing.local.env"; fi
if [ "$CODESIGN_IDENTITY" != "-" ]; then
    # Seit Blitztext 1.17: ausdrücklich gewähltes Zertifikat (z. B. Apple Developer ID) hat Vorrang.
    SIGN_IDENTITY="$CODESIGN_IDENTITY"
elif [ "${CM_SIGNING:-1}" = "1" ] && [ -f "$CM_SIGN_KEYCHAIN" ]; then
    CM_SIGN_KCPW="$(security find-generic-password -s "$CM_SIGN_SERVICE" -a keychain-password -w 2>/dev/null || true)"
    if [ -n "$CM_SIGN_KCPW" ] && security unlock-keychain -p "$CM_SIGN_KCPW" "$CM_SIGN_KEYCHAIN" 2>/dev/null; then
        SIGN_IDENTITY="Tec2Text Signing (TecOneTwo)"
        SIGN_KEYCHAIN_ARGS=(--keychain "$CM_SIGN_KEYCHAIN")
    fi
    unset CM_SIGN_KCPW
fi
if [ "$SIGN_IDENTITY" = "-" ]; then
    echo "⚠️  Keine feste Signatur – signiere ad-hoc. Nutzer müssen die Freigaben nach diesem Update neu setzen."
    echo "   Einrichten: ./scripts/cm-setup-signing.sh"
fi
if [ "${CM_HARDENING:-1}" = "1" ]; then
    codesign --force --deep --sign "$SIGN_IDENTITY" ${SIGN_KEYCHAIN_ARGS[@]+"${SIGN_KEYCHAIN_ARGS[@]}"} --options runtime \
        --entitlements "$SCRIPT_DIR/scripts/cm-hardened.entitlements" "$DEST" 2>&1
    # Ausgabe erst einsammeln: `codesign | grep -q` scheitert unter pipefail (SIGPIPE).
    SIGNATURE_INFO="$(codesign -dv "$DEST" 2>&1 || true)"
    [[ "$SIGNATURE_INFO" == *"runtime"* ]] || { echo "❌ Hardened Runtime fehlt in der Signatur."; exit 1; }
    echo "🛡  Hardened Runtime aktiv"
else
    codesign --force --deep --sign "$SIGN_IDENTITY" ${SIGN_KEYCHAIN_ARGS[@]+"${SIGN_KEYCHAIN_ARGS[@]}"} "$DEST" 2>&1
fi
# [CM-CUSTOM F12] Prüfen, dass die feste Kennung wirklich in der App steckt.
if [ "$SIGN_IDENTITY" != "-" ]; then
    REQUIREMENT="$(codesign -d -r- "$DEST" 2>&1 || true)"
    [[ "$REQUIREMENT" == *"certificate "* ]] || { echo "❌ Feste Signatur fehlt in der App."; exit 1; }
    echo "🔏 Feste Signatur: $SIGN_IDENTITY (Freigaben bleiben bei Updates erhalten)"
fi
if ! codesign --verify --deep --strict "$DEST" 2>&1; then
    echo "❌ Signatur ungültig: $DEST"
    exit 1
fi
echo "✅ Signatur geprüft"
verify_universal_app "$DEST"

RUN_TARGET="$DEST"

echo ""
echo "✅ Fertig! App liegt unter:"
echo "   $DEST"
echo ""
echo "Build-Typ: $BUILD_CONFIGURATION"
echo "Signatur: $([ "$SIGN_IDENTITY" = "-" ] && echo "ad hoc" || echo "$SIGN_IDENTITY")"
echo "Architekturen: $UNIVERSAL_ARCHS"
echo "Kompatibel: Apple Silicon + Intel (macOS 14+)"
echo ""
echo "Naechste Schritte:"
echo "1. App starten"
echo "2. Mikrofon erlauben"
echo "3. Fuer direktes Einfuegen zusaetzlich Bedienungshilfen erlauben"
echo "4. Lokales Sprachmodell laden, optional einen Modell-Anbieter mit API-Key eintragen"
echo "5. Fertige, signierte Version: https://github.com/cmagnussen/blitztext-app/releases"
echo ""

# Optional: direkt starten
if [ "$RUN_AFTER" = true ]; then
    echo "🚀 Starte Blitztext ..."
    open "$RUN_TARGET"
fi
