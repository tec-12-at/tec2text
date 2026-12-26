# Update auf eine neue Upstream-Version

Ziel: Neues Release von `cmagnussen/blitztext-app` übernehmen, **alle** eigenen Features (F1–F15, siehe [CUSTOM_FEATURES.md](CUSTOM_FEATURES.md)) wieder einbauen und aktiviert lassen.

## Prinzip

- Die eigenen Änderungen liegen als eigene Commits auf `main`, über dem Upstream-Stand.
- Beim Update werden diese Commits per `git rebase` auf das neue `origin/main` gesetzt.
- Nach dem Rebase prüft ein Marker-Check, dass jedes Feature (`[CM-CUSTOM F1]` … `F15`) noch im Code steckt.

## Ablauf

```bash
./scripts/cm-update-from-upstream.sh          # holen, rebasen, Marker prüfen, bauen
./scripts/cm-update-from-upstream.sh --check  # nur anzeigen, was neu ist
```

1. Das Skript bricht ab, wenn uncommittete Änderungen da sind. Vorher committen.
2. Es zeigt die neuen Upstream-Commits und setzt einen Sicherungs-Tag `cm-backup/<datum>`, der auch ins private Archiv-Repo (Remote `archiv`) hochgeladen wird, falls es eingerichtet ist.
3. Es rebased auf `origin/main`. Bei Konflikten stoppt es: Konflikte lösen (auf die `[CM-CUSTOM]`-Kommentare achten), dann `git rebase --continue` und das Skript erneut starten.
4. Der Marker-Check muss für F1–F15 grün sein. Fehlt ein Marker, hat Upstream die Stelle umgebaut. Dann das Feature neu einbauen, siehe Abschnitt „Dateien“ in CUSTOM_FEATURES.md.
5. In `scripts/cm-update-channel.env` `CM_NUMBER=1` setzen (bei weiteren eigenen Versionen jeweils +1). Build mit `./build.sh --install` (F5, F7 und F8 sind darin enthalten; es muss „🛡 Hardened Runtime aktiv“ und „🔏 Feste Signatur“ melden). Meldet das Branding „Regeln greifen nicht mehr“, die genannten Regeln in `scripts/cm-branding.py` an den neuen Upstream-Text anpassen. Danach die Tests aus CUSTOM_FEATURES.md durchgehen.
6. `CHANGELOG.md` um die neue Version ergänzen (Neu / Geändert / Behoben / Sicherheit, übernommene Blitztext-Versionen in die Tabelle). Die Statusspalte in CUSTOM_FEATURES.md aktualisieren.
7. Lokale Modelle prüfen: `python3 -I scripts/cm-check-models.py`. Das Ergebnis kommt in die Tabelle in CUSTOM_FEATURES.md.
8. Texte: `scripts/cm-texts.py` läuft im Build mit. Es bricht ab und nennt geänderte Schlüssel sowie neue Upstream-Texte in Du-Form. Diese in `docs/custom/texte/freigegeben.json` nachziehen (`docs/custom/texte/README.md`) und dem Benutzer zur Freigabe zeigen. Modellliste in `CMModelPicker.swift` gegen die Anbieter-Dokus prüfen.
9. Ins eigene Repo hochladen (https://github.com/tec-12-at/tec12text, Remote `tec12text`). Weil der Rebase die eigenen Commits neu aufsetzt, ist ein erzwungener Push nötig:
   ```bash
   git tag -a v<version>-cm1 -m "Tec12Text <version>-cm1"
   git push --force-with-lease tec12text main
   git push tec12text v<version>-cm1   # nie --tags: sonst landen alte Sicherungen im Repo
   ```
   Danach **veröffentlichen**: `./scripts/cm-make-release.sh --publish` baut `Tec12Text.dmg` und `appcast.xml`, prüft beides und legt das GitHub-Release an. Erst dann bekommen installierte Apps das Update.
   `origin` bleibt das Original-Projekt (nur lesen).
10. Handbuch (`HANDBUCH.md`) prüfen und an geänderte Bedienung anpassen.
11. Optional: Installer-DMG neu bauen mit `./scripts/cm-make-installer-dmg.sh --encrypt` (landet in `Installationsdateien/`).

## Paketstände erneuern

`build.sh` baut nur die Swift-Pakete, deren Commits in `BlitztextMac/Package.resolved` stehen (F8). Ändert Upstream die Paketversionen in `project.yml`, bricht der Build mit „an out-of-date resolved file was detected“ ab. Dann die Datei neu erzeugen, vom Projektordner aus:

```bash
cd BlitztextMac && xcodegen generate
LOCK=BlitztextMac.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved
mkdir -p "$(dirname "$LOCK")" && cp Package.resolved "$LOCK"
xcodebuild -resolvePackageDependencies -project BlitztextMac.xcodeproj -scheme BlitztextMac
cp "$LOCK" Package.resolved && git diff Package.resolved
```

Vor dem Commit jede geänderte Zeile prüfen: Gehört der neue Commit im Repo des Pakets zur genannten Version, und ist das Paket erwartet? Neue Pakete nie ungeprüft übernehmen.

## Bekannte Stolpersteine (Update auf 1.21.1, 2026-12-23)

- **Metal-Werkzeug fehlt nach einem Xcode-Update** („cannot execute tool 'metal'“): `xcodebuild -downloadComponent MetalToolchain` (ca. 840 MB). Ohne das Werkzeug setzt `build.sh` die Metal-Bibliothek eines früheren Builds ein, aber nur bei exakt derselben mlx-Version. Für die Unit-Tests dann `EXCLUDED_SOURCE_FILE_NAMES='*.metal'` anhängen.
- **Alter Build-Cache:** Nach geänderten Paketversionen fehlen sonst Typen („cannot find OfflineDiarizerManager“). `build.sh` legt den Cache dann selbst neu an. Für die Tests einen neuen `-derivedDataPath` nehmen.
- **Übersetzungskatalog:** Der deutsche Originaltext im Code ist der Schlüssel in `Localizable.xcstrings`. Texte deshalb nie im Swift-Code umschreiben, sondern über `freigegeben.json` den Katalogwert setzen.

## Was tun, wenn Upstream ein Feature selbst einführt?

Beispiel: Upstream hat F3 teilweise übernommen. Dann den eigenen Code für diesen Teil weglassen, den Status in CUSTOM_FEATURES.md auf „von Upstream abgedeckt“ setzen und in den Release Notes festhalten. Den Marker im Skript nur entfernen, wenn das ganze Feature abgedeckt ist.

## Zurück zum alten Stand

```bash
git tag -l 'cm-backup/*'
git reset --hard cm-backup/<datum>   # nur, wenn wirklich nötig
```
