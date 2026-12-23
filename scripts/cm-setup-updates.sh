#!/bin/bash
# [CM-CUSTOM F15] Signierschlüssel für die automatischen Updates einrichten (einmalig pro Build-Mac).
#
# Sparkle installiert ein Update nur, wenn es mit genau diesem Schlüssel unterschrieben ist.
# Der öffentliche Teil steht in scripts/cm-update-channel.env und steckt in jeder App.
# Der geheime Teil liegt NUR hier:
#   im Login-Schlüsselbund und als verschlüsselte Sicherung. Die Orte stehen in
#   scripts/cm-signing.local.env (nur auf dem Build-Mac).
# WICHTIG: Geht er verloren, bekommen installierte Apps keine Updates mehr. Nie ins Repo.
#
#   ./scripts/cm-setup-updates.sh             # einrichten bzw. Stand prüfen
#   ./scripts/cm-setup-updates.sh --restore   # Schlüssel aus update-key.enc in den Schlüsselbund holen
set -euo pipefail
REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
CHANNEL="$REPO_DIR/scripts/cm-update-channel.env"
LOCAL_ENV="$(cd "$(dirname "$0")" && pwd)/cm-signing.local.env"
[ -f "$LOCAL_ENV" ] || { echo "❌ $LOCAL_ENV fehlt. Vorlage: scripts/cm-signing.env.example"; exit 1; }
. "$LOCAL_ENV"
STORE="${CM_SIGN_STORE:?}"
SERVICE="${CM_SIGN_SERVICE:?}"
OPENSSL="$(command -v openssl)"
umask 077

secret() { security find-generic-password -s "$SERVICE" -a "$1" -w 2>/dev/null || true; }
# Über die Standardeingabe, damit der Schlüssel nie in der Prozessliste steht.
save_key() { printf 'add-generic-password -s "%s" -a update-key -w "%s" -j "Tec2Text: Update-Signatur (scripts/cm-setup-updates.sh)"\n' "$SERVICE" "$1" | security -i >/dev/null; }
# Öffentlicher Teil zu einem geheimen Schlüssel (Base64 des 32-Byte-Seeds).
public_of() {
    { printf '302e020100300506032b657004220420' | xxd -r -p; printf '%s' "$1" | base64 -D; } \
        | "$OPENSSL" pkey -inform DER -pubout -outform DER | tail -c 32 | base64
}

. "$CHANNEL"
KEY="$(secret update-key)"
if [ "${1:-}" = "--restore" ]; then
    [ -z "$KEY" ] || { echo "✅ Schlüssel ist schon im Schlüsselbund."; exit 0; }
    KEY="$(P="$(secret p12-password)" "$OPENSSL" enc -d -aes-256-cbc -pbkdf2 -iter 600000 -pass env:P -in "$STORE/update-key.enc")"
    save_key "$KEY"
fi
if [ -z "$KEY" ]; then
    # Nie still einen zweiten Schlüssel erzeugen: Installierte Apps vertrauen nur dem ersten.
    [ -z "$CM_UPDATE_PUBLIC_KEY" ] || { echo "❌ Schlüssel fehlt auf diesem Mac. Bitte --restore verwenden, keinen neuen anlegen."; exit 1; }
    [ -n "$(secret p12-password)" ] || { echo "❌ Erst ./scripts/cm-setup-signing.sh ausführen."; exit 1; }
    KEY="$("$OPENSSL" genpkey -algorithm ed25519 -outform DER | tail -c 32 | base64)"
    save_key "$KEY"
    mkdir -p "$STORE"
    printf '%s' "$KEY" | P="$(secret p12-password)" "$OPENSSL" enc -aes-256-cbc -pbkdf2 -iter 600000 -pass env:P -out "$STORE/update-key.enc"
    PUBLIC="$(public_of "$KEY")"
    sed -i '' "s|^CM_UPDATE_PUBLIC_KEY=.*|CM_UPDATE_PUBLIC_KEY=\"$PUBLIC\"|" "$CHANNEL"
    CM_UPDATE_PUBLIC_KEY="$PUBLIC"
    echo "🔑 Update-Schlüssel angelegt. Bitte den Ordner sichern: $STORE"
fi
[ "$(public_of "$(secret update-key)")" = "$CM_UPDATE_PUBLIC_KEY" ] || { echo "❌ Schlüssel passt nicht zu cm-update-channel.env."; exit 1; }
echo "✅ Update-Schlüssel ist eingerichtet und passt zur App."
