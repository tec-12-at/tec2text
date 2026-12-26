# Blitztext – lokaler Fork mit eigenen Features

Upstream: `cmagnussen/blitztext-app` (nur Leserechte). Eigene Erweiterungen sind im Code mit `[CM-CUSTOM Fx]` markiert.

- Vor jeder Änderung `docs/custom/CUSTOM_FEATURES.md` lesen.
- Bei jedem neuen Upstream-Release alle eigenen Features (F1–F15) wieder einbauen und aktiviert lassen. Ablauf: `docs/custom/UPDATE_WORKFLOW.md`, Skript `scripts/cm-update-from-upstream.sh`.
- Jede Änderung in `CHANGELOG.md` (Neu/Geändert/Behoben/Sicherheit) festhalten und mit Dev-Kommentaren `// [CM-CUSTOM Fx] …` im Code markieren.
- Upstream-Code nur additiv und minimal ändern. Nichts entfernen.
- Nichts löschen, was nicht selbst angelegte Temp-Datei ist, ohne vorher zu fragen. Selbst gemountete DMGs immer wieder unmounten.
- Die Installer-DMG mit Zugangsdaten (`scripts/cm-make-installer-dmg.sh`) enthält den API-Key im Klartext. Sie gehört nie ins Repo.
- Eigenes Repo: https://github.com/tec-12-at/tec12text (Remote `tec12text`, Actions aus). Neue Versionen taggen (`v<version>-cm<n>`), pushen, GitHub-Release mit Notizen anlegen. Handbuch `HANDBUCH.md` mitpflegen.
- Signier-Schlüssel (F12): nie ins Repo, nie neu erzeugen ohne Rückfrage – ein neues Zertifikat zwingt alle Nutzer, die Freigaben neu zu setzen. Wo sie liegen, steht nur lokal (`CLAUDE.local.md`, `scripts/cm-signing.local.env`) und gehört in keine Datei des Repos.
- Installer-DMGs liegen in `Installationsdateien/` im Projektordner (Git und build.sh ignorieren ihn), nie auf dem Schreibtisch.
- Auto-Update (F15): Kanal in `scripts/cm-update-channel.env`. Bei jeder neuen Version `CM_NUMBER` erhöhen, `./build.sh --install`, committen, taggen, pushen, dann `./scripts/cm-make-release.sh --publish`. Ohne DMG und `appcast.xml` im Release bekommt niemand das Update. Update-Schlüssel: nie ins Repo, nie neu erzeugen.
- Nie wieder ein GitHub-Repo `tec-12-at/tec2text` anlegen (alter Name). Sonst bricht die Weiterleitung, und Apps bis 1.21.1-cm6 bekommen keine Updates.
- Keine internen Angaben ins Repo: Benutzername, Ordnerpfade, Schlüssel-Standorte, Notizen zu eigenen Macs. Dafür ist `intern/` da.
