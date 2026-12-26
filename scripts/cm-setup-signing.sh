#!/bin/bash
# [CM-CUSTOM F12] Feste Signatur für Tec12Text einrichten (einmalig pro Build-Mac).
#
# Warum: Ad-hoc signiert erkennt macOS jede neue Version als neue App. Die Freigaben
# „Bedienungshilfen“ und „Mikrofon“ gelten dann nicht mehr und Nutzer müssen sie nach jedem
# Update neu setzen. Mit einem eigenen, festen Zertifikat bleibt die Kennung der App gleich:
#   designated => identifier "app.blitztext.mac" and certificate root = H"<fest>"
# Freigaben überstehen damit Updates – auf jedem Mac, ohne dass Nutzer etwas tun müssen.
#
# Was das Skript anlegt (nichts im Repo):
#   einen eigenen Schlüsselbund nur für den Build, Zertifikat + Sicherung (.p12) und die Passwörter
#   im Login-Schlüsselbund. Die Orte stehen in scripts/cm-signing.local.env (nur auf dem Build-Mac).
# Die Suchliste der Schlüsselbunde bleibt unverändert.
#
# Aufruf:
#   ./scripts/cm-setup-signing.sh                  # einrichten bzw. Stand anzeigen
#   ./scripts/cm-setup-signing.sh --import <p12>   # Sicherung auf neuem Build-Mac einspielen
#
# WICHTIG: Die Datei signing.p12 sichern (z. B. im Passwort-Manager). Geht sie verloren, gibt
# es ein neues Zertifikat, und alle Nutzer müssen die Freigaben noch einmal neu setzen.
set -euo pipefail

IDENTITY="Tec2Text Signing (TecOneTwo)"
LOCAL_ENV="$(cd "$(dirname "$0")" && pwd)/cm-signing.local.env"
[ -f "$LOCAL_ENV" ] || { echo "❌ $LOCAL_ENV fehlt. Vorlage: scripts/cm-signing.env.example"; exit 1; }
. "$LOCAL_ENV"
KEYCHAIN="${CM_SIGN_KEYCHAIN:?}"
STORE="${CM_SIGN_STORE:?}"
SERVICE="${CM_SIGN_SERVICE:?}"
OPENSSL="$(command -v openssl)"

secret() { security find-generic-password -s "$SERVICE" -a "$1" -w 2>/dev/null || true; }
save_secret() { security add-generic-password -U -s "$SERVICE" -a "$1" -w "$2" -j "Tec2Text: Build-Signatur (scripts/cm-setup-signing.sh)" >/dev/null; }

IMPORT_P12=""
if [ "${1:-}" = "--import" ]; then
    IMPORT_P12="${2:?Pfad zur .p12-Datei fehlt}"
fi

if [ -f "$KEYCHAIN" ] && [ -n "$(secret keychain-password)" ] && [ -z "$IMPORT_P12" ]; then
    security unlock-keychain -p "$(secret keychain-password)" "$KEYCHAIN"
    if security find-certificate -c "$IDENTITY" "$KEYCHAIN" >/dev/null 2>&1; then
        echo "✅ Feste Signatur ist eingerichtet: $IDENTITY"
        echo "   Schlüsselbund: $KEYCHAIN"
        echo "   Sicherung:     $STORE/signing.p12 (Passwort im Login-Schlüsselbund, Dienst „$SERVICE“, Konto „p12-password“)"
        exit 0
    fi
fi

mkdir -p "$STORE"
chmod 700 "$STORE"
SEARCH_LIST="$(security list-keychains -d user | sed 's/"//g' | xargs)"
restore_search_list() { security list-keychains -d user -s $SEARCH_LIST; }
trap restore_search_list EXIT

if [ -n "$IMPORT_P12" ]; then
    read -r -s -p "Passwort der .p12-Datei: " P12PW; echo
    cp "$IMPORT_P12" "$STORE/signing.p12"
else
    echo "🔐 Erzeuge festes Signatur-Zertifikat „$IDENTITY“ (30 Jahre gültig) ..."
    WORK="$(mktemp -d)"
    trap 'rm -rf "$WORK"; restore_search_list' EXIT
    cat > "$WORK/cert.cnf" <<'EOF'
[req]
distinguished_name = dn
x509_extensions = ext
prompt = no
[dn]
CN = Tec2Text Signing (TecOneTwo)
O = TecOneTwo
[ext]
basicConstraints = critical, CA:false
keyUsage = critical, digitalSignature
extendedKeyUsage = critical, codeSigning
subjectKeyIdentifier = hash
EOF
    "$OPENSSL" req -x509 -newkey rsa:3072 -nodes -keyout "$WORK/key.pem" -out "$STORE/certificate.pem" \
        -days 10950 -config "$WORK/cert.cnf" 2>/dev/null
    P12PW="$("$OPENSSL" rand -hex 24)"
    # Älteres PKCS#12-Format: der macOS-Schlüsselbund liest das neue AES-Format von OpenSSL 3 nicht.
    LEGACY=""; "$OPENSSL" version | grep -q '^OpenSSL 3' && LEGACY="-legacy"
    "$OPENSSL" pkcs12 -export $LEGACY -inkey "$WORK/key.pem" -in "$STORE/certificate.pem" \
        -out "$STORE/signing.p12" -name "$IDENTITY" -passout "pass:$P12PW" \
        -keypbe PBE-SHA1-3DES -certpbe PBE-SHA1-3DES -macalg sha1
    rm -f "$WORK/key.pem"
fi
chmod 600 "$STORE/signing.p12"
save_secret p12-password "$P12PW"

KCPW="$("$OPENSSL" rand -hex 24)"
[ -f "$KEYCHAIN" ] && security delete-keychain "$KEYCHAIN" 2>/dev/null || true
security create-keychain -p "$KCPW" "$KEYCHAIN"
restore_search_list
save_secret keychain-password "$KCPW"
security set-keychain-settings "$KEYCHAIN"            # nicht automatisch sperren
security unlock-keychain -p "$KCPW" "$KEYCHAIN"
security import "$STORE/signing.p12" -k "$KEYCHAIN" -P "$P12PW" -T /usr/bin/codesign >/dev/null
security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "$KCPW" "$KEYCHAIN" >/dev/null

security find-certificate -c "$IDENTITY" "$KEYCHAIN" >/dev/null
FINGERPRINT="$(security find-certificate -c "$IDENTITY" -Z "$KEYCHAIN" | awk '/SHA-1/{print $3}')"
cat > "$STORE/LIESMICH.txt" <<EOF
Tec2Text – feste Build-Signatur (CM-CUSTOM F12)

Zertifikat: $IDENTITY
SHA-1:      $FINGERPRINT
Angelegt:   $(date '+%Y-%m-%d %H:%M')

signing.p12 ist die Sicherung von Zertifikat und Schlüssel. Bitte zusätzlich im
Passwort-Manager sichern (Passwort: Login-Schlüsselbund › Dienst „$SERVICE“ › „p12-password“).
Geht sie verloren, müssen alle Nutzer die Freigaben nach dem nächsten Update neu setzen.
Wiederherstellen: ./scripts/cm-setup-signing.sh --import signing.p12
EOF
echo "✅ Feste Signatur eingerichtet: $IDENTITY (SHA-1 $FINGERPRINT)"
echo "   ./build.sh signiert ab jetzt automatisch damit."
echo "   Bitte $STORE/signing.p12 zusätzlich sichern."
