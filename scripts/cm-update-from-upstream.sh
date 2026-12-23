#!/bin/bash
# [CM-CUSTOM] Eigenes Skript, nicht Teil von Upstream. Doku: docs/custom/UPDATE_WORKFLOW.md
#
# Holt ein neues Release von cmagnussen/blitztext-app, setzt die eigenen Commits
# (CM-CUSTOM F1–F6) per Rebase darauf, prüft, dass jedes Feature noch im Code steckt,
# und baut die App.
#
#   ./scripts/cm-update-from-upstream.sh           # holen, rebasen, prüfen, bauen
#   ./scripts/cm-update-from-upstream.sh --check   # nur zeigen, was upstream neu ist
#   ./scripts/cm-update-from-upstream.sh --verify  # nur Marker-Check
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$REPO_DIR"

UPSTREAM_REMOTE="origin"
UPSTREAM_BRANCH="main"
# Jede ID muss mindestens einmal im Code vorkommen. F4 ist von Upstream abgedeckt.
REQUIRED_MARKERS=(F1 F2 F3 F5 F6 F7 F8 F9 F10 F11 F12 F13 F14 F15)

verify_markers() {
    local missing=0
    echo "🔎 Prüfe CM-CUSTOM-Marker ..."
    for id in "${REQUIRED_MARKERS[@]}"; do
        local hits
        hits=$(grep -rn "\[CM-CUSTOM $id\]" BlitztextMac build.sh scripts 2>/dev/null | wc -l | tr -d ' ')
        if [ "$hits" -gt 0 ]; then
            echo "   ✅ $id ($hits Stellen)"
        else
            echo "   ❌ $id fehlt – siehe docs/custom/CUSTOM_FEATURES.md"
            missing=1
        fi
    done
    return $missing
}

case "${1:-}" in
    --verify)
        verify_markers
        exit $?
        ;;
esac

git fetch "$UPSTREAM_REMOTE" --tags
NEW_COMMITS=$(git log --oneline "HEAD..$UPSTREAM_REMOTE/$UPSTREAM_BRANCH")
LATEST_TAG=$(git describe --tags --abbrev=0 "$UPSTREAM_REMOTE/$UPSTREAM_BRANCH" 2>/dev/null || echo "?")

if [ -z "$NEW_COMMITS" ]; then
    echo "✅ Bereits auf dem neuesten Upstream-Stand ($LATEST_TAG)."
    verify_markers
    exit $?
fi

echo "🆕 Neu bei Upstream (bis $LATEST_TAG):"
echo "$NEW_COMMITS" | sed 's/^/   /'
echo

if [ "${1:-}" = "--check" ]; then
    exit 0
fi

if [ -n "$(git status --porcelain)" ]; then
    echo "❌ Es gibt uncommittete Änderungen. Bitte erst committen, dann erneut starten."
    git status --short
    exit 1
fi

BACKUP_TAG="cm-backup/$(date +%Y%m%d-%H%M%S)"
git tag "$BACKUP_TAG"
echo "🏷  Sicherung des aktuellen Stands: $BACKUP_TAG"
# [CM-CUSTOM] Sicherung auch im privaten Archiv-Repo ablegen (nie im öffentlichen Repo), damit der
# Stand vor dem Rebase erhalten bleibt, selbst wenn danach main neu aufgesetzt wird.
if git remote get-url archiv >/dev/null 2>&1; then
    git push -q archiv "$BACKUP_TAG" && echo "☁️  Sicherung im Archiv-Repo: $BACKUP_TAG" \
        || echo "⚠️  Sicherung konnte nicht ins Archiv-Repo – lokal vorhanden."
fi

echo "🔁 Rebase der eigenen Commits auf $UPSTREAM_REMOTE/$UPSTREAM_BRANCH ..."
if ! git rebase "$UPSTREAM_REMOTE/$UPSTREAM_BRANCH"; then
    echo
    echo "⚠️  Konflikte beim Rebase. Auf die [CM-CUSTOM]-Kommentare achten, lösen, dann:"
    echo "     git add <dateien> && git rebase --continue"
    echo "   und dieses Skript erneut starten. Abbrechen: git rebase --abort"
    exit 1
fi

if ! verify_markers; then
    echo "❌ Mindestens ein eigenes Feature fehlt nach dem Rebase. Bitte nachziehen."
    exit 1
fi

echo "🔨 Baue (build.sh enthält F5: In-App-Update aus) ..."
./build.sh

echo
echo "✅ Fertig. Nächste Schritte:"
echo "   1. Tests aus docs/custom/CUSTOM_FEATURES.md durchgehen"
echo "   2. CHANGELOG.md um '$LATEST_TAG-cm1' ergänzen"
echo "   3. Optional: ./scripts/cm-make-installer-dmg.sh"
