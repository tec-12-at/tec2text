# Eigene Features (CM-CUSTOM)

Dieses Repo ist ein lokaler Fork von [cmagnussen/blitztext-app](https://github.com/cmagnussen/blitztext-app) (wir haben dort nur Leserechte).
Auf jedes neue Upstream-Release werden **alle** Features hier wieder eingebaut und **standardmäßig aktiviert**.

- Im Code ist jede Änderung mit `[CM-CUSTOM Fx]` markiert. Mit `grep -rn "CM-CUSTOM" BlitztextMac build.sh` findest du alle Stellen.
- Neue Dateien beginnen mit `CM` (z. B. `CMLegacyOpenAIKeyMigration.swift`).
- Änderungen an Upstream-Code bleiben klein und additiv. Bestehende Funktionen werden nicht entfernt.
- Verlauf pro Version: [CHANGELOG.md](../../CHANGELOG.md). Update-Ablauf: [UPDATE_WORKFLOW.md](UPDATE_WORKFLOW.md).

## Übersicht

| ID | Feature | Standard | Seit | Status in 1.21.1 |
|----|---------|----------|------|------------------|
| F1 | Ctrl + Shift startet Blitztext (externe Tastatur / Logitech MX Keys) | an | 1.5-cm (2026-08-15) | portiert (Schalter jetzt unter Einstellungen › Diktat) |
| F2 | Rechtsklick aufs Menüleisten-Icon → Menü „Beenden“ | an | 1.5-cm | portiert |
| F3 | Bedienungshilfen-Status robuster neu prüfen | an | 1.5-cm | portiert, nutzt die neue Freigabe-Prüfung |
| F4 | build.sh: Xattrs vor dem Signieren entfernen, ad-hoc signieren | an | 1.5-cm | **von Upstream abgedeckt** |
| F5 | Kein Update aus dem Kanal von Blitztext (würde Tec12Text ersetzen), siehe F15 | an | 1.16.4-cm1 | portiert, Build-Cache und Metal ergänzt |
| F6 | OpenAI-Key aus 1.5 einmalig übernehmen | an | 1.16.4-cm1 | portiert |
| F7 | TEC12-Branding „Tec12Text“ (Name, CI-Farben, Montserrat, Icon C, neutrale Modusnamen, Hinweis auf Blitztext/MIT) | an (`CM_BRANDING=0` schaltet ab) | 1.16.4-cm2 | portiert, Name im Übersetzungskatalog |
| F8 | Security-Hardening: Hardened Runtime, sichere Installer-DMG ([SECURITY_AUDIT.md](SECURITY_AUDIT.md)) | an (`CM_HARDENING=0` schaltet ab) | 1.16.4-cm2 | portiert |
| F9 | Verständliche Texte (Sie-Form), Tooltips „KI-Modi“, Modell-Auswahl, Umstellung auf GPT-6 Luna | an | 1.16.4-cm3 | portiert, Texte im Übersetzungskatalog (121 neu, Freigabe offen) |
| F10 | Fehlerdetails maschinenlesbar in der Feedback-Mail | an | 1.16.4-cm3 | portiert |
| F11 | Handbuch (`HANDBUCH.md`), verlinkt unter Über und im Rechtsklick-Menü | an | 1.16.4-cm3 | portiert, Handbuch aktualisiert |
| F12 | Feste Signatur mit eigenem Zertifikat: Bedienungshilfen-Freigabe übersteht Updates, alter Eintrag wird einmalig bereinigt, Hinweis vor der Schlüsselbund-Abfrage | an (`CM_SIGNING=0` signiert ad-hoc) | 1.16.4-cm4 | portiert (`CODESIGN_IDENTITY` hat Vorrang) |
| F13 | Parakeet als Standard-Spracherkennung: beim ersten Start mit Hinweis nachgeladen und automatisch aktiviert | an | 1.16.4-cm5 | portiert |
| F14 | Einmaliger Hinweis, wenn Apple Intelligence nur ausgeschaltet ist (öffnet die Systemeinstellungen) | an | 1.16.4-cm5 | portiert |
| F15 | Automatische Updates aus dem eigenen, signierten Kanal | an (nur Release-Build mit Branding und fester Signatur) | 1.21.1-cm2 | neu |

---

## F1 – Ctrl + Shift für externe Tastaturen

**Warum:** Die fn-Taste der Logitech MX Keys (und vieler anderer Tastaturen) wird in der Firmware ausgewertet und kommt nie als fn-Modifier bei macOS an. `fn + Shift` geht dort also nicht. Ein Upstream-Kürzel („Eigenes Kürzel“) braucht immer eine Taste plus Modifier. Ein reines `Ctrl + Shift` lässt sich damit nicht einstellen.

**Verhalten:**
- `Ctrl + Shift` löst denselben Workflow aus wie `fn + Shift` (Blitztext, `.tapTalk`), im Modus „Halten“ und „Drücken“. Auch „Modus je App/Website“ greift dabei.
- `fn + Shift` auf der internen Tastatur bleibt unverändert.
- In der Menüleiste stehen bei Blitztext beide Badges: `fn + Shift` / `Ctrl + Shift`.
- Schalter: Einstellungen → Diktat → Tastenkürzel → „Externe Tastatur: Ctrl + Shift startet das Diktat“ (Standard: an).
- Während ein eigenes Kürzel aufgenommen wird, ist Ctrl + Shift pausiert, genau wie die fn-Kürzel.

**Bekannte Einschränkung:** Ein eigenes Kürzel der Form `Ctrl + Shift + Taste` kollidiert damit, ebenso App-Kürzel wie `Ctrl + Shift + Tab`. Beim Drücken startet kurz Blitztext und stoppt sofort wieder. Für eigene Kürzel also andere Modifier nehmen (z. B. `⌃⌥D`).

**Dateien:**
- `BlitztextMac/Features/Workflows/WorkflowProtocol.swift`: Setting `externalKeyboardTranscriptionShortcutEnabled` (Property, CodingKey, Decoding mit Standard `true`)
- `BlitztextMac/Services/HotkeyService.swift`: Property, Konstante `externalKeyboardCombo`, Erkennung in `handleFlags`
- `BlitztextMac/App/AppState.swift`: Weitergabe an den HotkeyService (Start + `didSet`), `extraHotkeyLabels(for:)`
- `BlitztextMac/Features/MenuBar/WorkflowRowView.swift`: `extraHotkeyLabels` mit mehreren Badges
- `BlitztextMac/Features/MenuBar/MenuBarView.swift`: übergibt `extraHotkeyLabels`
- `BlitztextMac/Features/Settings/SettingsContentView.swift`: Toggle + Hinweistext

**Test:** Cursor in ein Textfeld setzen, auf der MX Keys `Ctrl + Shift` halten, sprechen, loslassen. Der Text erscheint. Danach den Schalter aus- und wieder einschalten und prüfen, dass das Kürzel aus- bzw. wieder angeht.

## F2 – Rechtsklick-Menü „Beenden“

**Warum:** Ein Rechtsklick aufs Menüleisten-Icon soll die App nicht versehentlich schließen und kein Popover öffnen. Stattdessen erscheint ein kleines Menü mit „Beenden“ (⌘Q).

**Dateien:** `BlitztextMac/App/BlitztextMacApp.swift`: `sendAction(on: [.leftMouseUp, .rightMouseUp])`, Weiche in `togglePopover()`, `cmShowStatusContextMenu()`, `cmQuitApp()`

**Test:** Rechtsklick aufs Icon zeigt das Menü mit „Beenden“, ein Linksklick öffnet wie gewohnt das Popover.

## F3 – Bedienungshilfen-Status robuster

**Warum:** Nach dem Freigeben in den Systemeinstellungen blieb der Hinweis „Bedienungshilfen fehlen“ oft stehen.

**Verhalten:**
- Der Status wird bei jedem Öffnen des Popovers neu geprüft (`prepareForPopoverPresentation`).
- Der Status wird geprüft, sobald Blitztext aktiv wird (`NSApplication.didBecomeActiveNotification`).
- Nach „Erlauben“ wird bis zu 30 s lang nachgeprüft (1, 3, 6, 10, 20, 30 s) statt nur nach 1 s und 3 s.
- Neu in 1.16.4-cm3: Wer Tec12Text direkt in den Systemeinstellungen ein- oder ausschaltet, macht die Menüleisten-App nicht aktiv. Deshalb hört die App auf die macOS-Meldung `com.apple.accessibility.api` und prüft zusätzlich alle 3 s (`AXIsProcessTrusted()`, billig). Die Oberfläche wird nur bei einer echten Änderung neu gezeichnet. Ein Neustart ist nicht nötig.
- *Von Upstream abgedeckt:* `currentStatus()` fragt ohne Prompt ab (`AXIsProcessTrusted()`). Das war in 1.5-cm ein eigener Fix, ist jetzt nicht mehr nötig.

**Dateien:** `BlitztextMac/App/AppState.swift`, `BlitztextMac/App/BlitztextMacApp.swift`

## F4 – build.sh Signatur (von Upstream abgedeckt)

In 1.5-cm hat `build.sh` vor dem Signieren die Xattrs entfernt (Fehler „resource fork, Finder information, or similar detritus not allowed“) und mit Runtime + Entitlements signiert.
Upstream (PR #5, #16) macht jetzt `xattr -cr` und legt DerivedData außerhalb von iCloud ab. **Nicht portiert:** die ad-hoc-Signatur mit `--options runtime`. 1.16.4 bettet dynamische Frameworks ein (Sparkle). Unter Hardened Runtime mit ad-hoc-Signatur würde die Library Validation deren Laden blockieren.

## F5 – In-App-Update im eigenen Build aus

**Warum:** Seit 1.15 aktualisiert sich Blitztext per Sparkle selbst aus den offiziellen GitHub-Releases. Das würde den eigenen Build stillschweigend ersetzen, und F1–F6 wären weg.

**Umsetzung:** `build.sh` übergibt `SPARKLE_FEED_URL=""` an xcodebuild. Damit ist `AppUpdateService.isConfigured == false`, Sparkle startet nicht und die Einstellungen zeigen den Hinweis „nicht konfiguriert“. Upstream-Code bleibt unverändert.

**Updates stattdessen:** [UPDATE_WORKFLOW.md](UPDATE_WORKFLOW.md) bzw. `scripts/cm-update-from-upstream.sh`.

**Datei:** `build.sh`

## F6 – OpenAI-Key aus 1.5 übernehmen

**Warum:** 1.5 hat den OpenAI-Key unter `app.blitztext.preview.credentials` / `openAIAPIKey` gespeichert. Ab 1.11 liegen Keys im `APIKeyStore` (`app.blitztext.ai-provider` / `openAI`). Upstream übernimmt den alten Key nicht, nach dem Update wären die KI-Modi also ohne Key.

**Verhalten:** Läuft beim ersten Start einmal (`UserDefaults`-Flag `CMCustom.didMigrateLegacyOpenAIKey`). Ist ein alter Key da, wird er nach `APIKeyStore` kopiert, sofern dort noch keiner liegt. Ist kein Modell-Anbieter eingestellt, fragt Tec12Text einmal „KI-Modi mit OpenAI verbinden?“ und sagt dazu, dass dann Texte den Mac verlassen. Nur bei „Mit OpenAI verbinden“ wird OpenAI gesetzt; sonst bleibt es bei „Keiner, nur auf diesem Mac“ (auch für Nutzer, die das oder in 1.5 den „Sicheren lokalen Modus“ bewusst gewählt hatten). Später geht es über Einstellungen › Modelle. Der alte Eintrag wird **nicht** gelöscht. macOS fragt eventuell einmal nach dem Schlüsselbund-Zugriff: „Erlauben“ klicken.

**Datei:** `BlitztextMac/Services/CMLegacyOpenAIKeyMigration.swift` (neu), Aufruf in `AppState.swift`

## F7 – TEC12-Branding „Tec12Text“

**Warum:** Der eigene Build soll im TecOneTwo-CI erscheinen. Laut `TRADEMARKS.md` des Originals sind Name, Logo und Icons von Blitztext nicht freigegeben. Ein eigener Build braucht deshalb einen eigenen Namen und ein eigenes Icon, mit Hinweis auf das Original (MIT).

**Prinzip, damit Updates konfliktfrei bleiben:** Die rund 80 Texte mit „Blitztext“, die Farben, die Schrift und die Icons werden **nicht im Repo** geändert. `build.sh` spiegelt die Quellen nach `~/Library/Caches/blitztext-build/branded-src`, `scripts/cm-branding.py` ersetzt dort, gebaut wird aus dieser Kopie. Jede gezielte Regel muss greifen. Hat Upstream eine Stelle umgebaut, bricht der Build mit einer Liste ab, statt still ein halbes Branding zu liefern. Geänderte Dateien in der Arbeitskopie tragen oben den Kommentar `// [CM-CUSTOM F7] …`.

**Seit Blitztext 1.21:** Die deutschen Texte im Code sind die Schlüssel des Übersetzungskatalogs. `cm-branding.py` lässt sie im Code stehen und ersetzt „Blitztext“ in den Katalogwerten (Deutsch und Englisch). Nur Literale ohne Katalogeintrag ändert es im Code.

**Was sich ändert:**
- Name „Tec12Text“: Finder/Dock (`APP_DISPLAY_NAME`), Bundle `Tec12Text.app`, alle UI-Texte, Tooltip.
- Modusnamen: Diktat, Diktat lokal, Diktat+, Sachlich, Mit Emojis.
- Farben nach CI-Kurzmanual V1.1: Akzent Petrol `#263E46` (dunkel: Türkis `#2FB0B5`), Seite Cremeweiß `#FDFCF5`, tonale Flächen Türkis-Tönung, Aufnahme-Pill Petrol mit türkisen Balken, Modusfarben Petrol/Türkis. Sprecherfarben im Meeting bleiben bunt, weil sie Personen unterscheiden.
- Schrift: Montserrat (4 Schnitte, SIL OFL 1.1) statt Public Sans, 5 % kleiner wegen der größeren Laufweite.
- Kopfzeile: Tec12Text-Zeichen + „by TecOneTwo“ statt „Blitztext by Blackboat“ (`BlitztextMac/Views/CMTec12TextMark.swift`).
- App-Icon C (Sprechblase) und Menüleisten-Symbol aus `docs/custom/branding/tec2text-icon/`.
- „Über“-Bereich: „Tec12Text basiert auf Blitztext (Open Source, MIT-Lizenz) …“. Der MIT-Lizenztext liegt als `LICENSE-Blitztext.txt` in der App.

**Bewusst unverändert:** Bundle-ID `app.blitztext.mac`, Ordner `~/Library/Application Support/Blitztext`, Schlüsselbund-Einträge, UserDefaults-Schlüssel, Startargumente und Audio-Gerätenamen. So bleiben Einstellungen, Modelle, API-Keys und macOS-Freigaben beim Wechsel erhalten. Folge: Tec12Text und eine alte Blitztext.app teilen sich die Daten. Es sollte nur eine der beiden installiert sein.

**Umbenennung Tec2Text → Tec12Text (1.21.1-cm7):** Grund sind die EU-Marken „Tec2“ und „Tec2Track“. Sparkle behält beim Update den alten Dateinamen. Deshalb benennt `CMAppRename.swift` (Regeln: `CMAppRenamePlan.swift`) `Tec2Text.app` beim ersten Start in `Tec12Text.app` um, startet neu und zeigt bestehenden Nutzern einmal den Hinweis auf den neuen Namen. Liegt eine alte `Tec2Text.app` daneben, bietet die App den Papierkorb an. Der Anmeldestart wird bei Bedarf neu gesetzt. Den alten Namen behalten bewusst: das Signier-Zertifikat (F12), die Schlüsselbund-Einträge des Build-Macs, die Diagnose-Marke (F10) und der Ordner `tec2text-icon` (Website-Skripte greifen darauf zu). **Auf GitHub nie wieder ein Repo `tec2text` anlegen:** Installierte Apps bis 1.21.1-cm6 suchen Updates unter der alten Adresse und brauchen die Weiterleitung.

**Noch offen:** Die App spricht weiterhin per „du“, das CI sieht „Sie“ vor. Das ist eine eigene Entscheidung.

**Dateien:** `scripts/cm-branding.py` (alle Regeln), `build.sh` (Arbeitskopie, `CM_BRANDING`, Bundle-Name, Binary-Prüfung), `BlitztextMac/Views/CMTec12TextMark.swift`, `docs/custom/branding/` (Icons, Schriften, Lizenz)

**Test:** `./build.sh` muss mit „🎨 Tec12Text-Branding: … Regeln“ durchlaufen. Danach `Tec12Text.app` starten: Kopfzeile Tec12Text, Modi Diktat/Diktat+/Sachlich/Mit Emojis, Petrol-Buttons, Montserrat.

---

## F9 – Verständliche Texte, Tooltips und Modell-Auswahl

**Warum:** Viele Texte waren kompliziert, missverständlich oder in der du-Form. Die CI verlangt Sie-Form. Das Modell-Feld des KI-Anbieters war ein Freitext ohne Hinweis auf gültige Namen.

**Was:**
- **Seit 1.21.1-cm1:** Texte als deutsche Werte in `Localizable.xcstrings`, Quelle `freigegeben.json` (346 Einträge, davon 121 mit `status: neu`). Neue Upstream-Texte in Du-Form lassen den Build scheitern.
- 277 Texte in Sie-Form (freigegeben). Sie werden beim Build von `scripts/cm-texts.py` in die Arbeitskopie eingesetzt, Quelle `docs/custom/texte/freigegeben.json`. Dazu kommen feste Regeln für die Feedback-Mail (Empfänger office@tec12.at, Name Tec12Text, Sie-Form).
- Tooltips „KI-Modi“ (`CMSettingsHelp.swift`).
- **Seit 1.21.1-cm6:** Textknöpfe haben immer einen Rahmen (`SubtleButtonStyle` in `BlitztextStyle.swift`). Reine Symbolknöpfe nutzen `SubtleButtonStyle(isIcon: true)`. Neue Upstream-Symbolknöpfe ebenso kennzeichnen.
- Modell-Auswahl mit Erklärung pro Modell und „Anderes Modell …“ (`CMModelPicker.swift`).
- Einmalige Umstellung abgekündigter OpenAI-Modelle (gpt-4o-mini u. a.) auf GPT-6 Luna (`CMRetiredModelMigration`). Der Installer schreibt ebenfalls GPT-6 Luna.

**Dateien:** `scripts/cm-texts.py`, `scripts/cm_swift_literals.py`, `build.sh`, `docs/custom/texte/`, `BlitztextMac/Features/Settings/CMModelPicker.swift`, `CMSettingsHelp.swift`, kleine Einschübe in `MacAIProviderSection.swift`, `SettingsContentView.swift`, `PipelineOverviewSection.swift`, `AppState.swift`, `scripts/cm-make-installer-dmg.sh`.

**Bei Upstream-Updates:** Meldet `cm-texts.py` „Regeln greifen nicht mehr“, hat Upstream den Text geändert. Dann die Texte neu erfassen (`docs/custom/texte/README.md`) und die betroffenen Stellen neu freigeben. Die Modellliste in `CMModelPicker.swift` gegen die Anbieter-Dokumentation prüfen.

**Test:** Build meldet „📝 Freigegebene Texte: …“. Einstellungen › Modelle: Modell-Auswahl zeigt Liste mit Erklärung; Tooltip an „KI-Modi“.

---

## F10 – Fehlerdetails in der Feedback-Mail

**Warum:** Feedback soll sich automatisch und schnell auswerten lassen.

**Was:** `CMDiagnostics` (BlitztextShared/Support) merkt sich die letzten 15 angezeigten Fehlermeldungen: Diktat, Audiodatei, Meeting und Test des KI-Anbieters. Gespeichert wird nur der Meldungstext, nie ein Diktat, Transkript oder Key. „Feedback senden“ hängt einen Block zwischen `--- TEC2TEXT-DIAGNOSE v1 ---` und `--- ENDE DIAGNOSE ---` an, eine Zeile pro Fakt im Format `Schlüssel: Wert`. Inhalt: Chip, Arbeitsspeicher, Apple-Intelligence-Status, KI-Anbieter und Modell (nur ob ein Key hinterlegt ist), Rechte, Ctrl + Shift an/aus und die letzten Fehler mit Zeitstempel. Der Nutzer sieht alles vor dem Senden und kann es löschen.

**Dateien:** `BlitztextShared/Support/CMDiagnostics.swift`, Einschübe in `FeedbackMail.swift`, `AppState.swift` (menuBarStatus), `MeetingController.swift`, `AudioFileController.swift`, `MacAIProviderSection.swift`, `SettingsContentView.swift` (sendFeedback).

**Test:** Einen Fehler auslösen, zum Beispiel „Verbindung testen“ mit falschem Key. Danach Einstellungen › Über › Feedback senden: Der Block erscheint mit dem Fehler.

---

## F11 – Handbuch

**Was:** `HANDBUCH.md` im Repo-Stamm (Sie-Form, für Endnutzer). Die App verlinkt es unter Einstellungen › Über › „Handbuch öffnen“ und im Rechtsklick-Menü des Menüleisten-Symbols. Die Adresse steht in `CMSettingsHelp.swift` › `CMManual` (https://github.com/tec-12-at/tec12text/blob/main/HANDBUCH.md). Solange das Repo privat ist, öffnet der Link nur für angemeldete Mitglieder.

**Pflege:** Bei jeder Änderung an Bedienung, Texten oder Modellen das Handbuch mitziehen.

**Dateien:** `HANDBUCH.md`, `.github/README.md` (Startseite des Repos mit Bezug auf Blitztext), `CMSettingsHelp.swift`, Einschübe in `SettingsContentView.swift` (Über) und `BlitztextMacApp.swift` (Rechtsklick-Menü).

---

## F12 – Feste Signatur

**Warum:** Ad-hoc signiert erkennt macOS jede neue Version als neue App (Kennung = Fingerabdruck des Builds). Der Eintrag in den Bedienungshilfen gilt dann nicht mehr, auch wenn er „an“ zeigt, und Umschalten hilft nicht. Nutzer mussten die Freigaben nach jedem Update neu setzen.

**Was:**
- `scripts/cm-setup-signing.sh` legt einmalig ein eigenes Code-Signing-Zertifikat „Tec2Text Signing (TecOneTwo)“ an (RSA 3072, 30 Jahre). Es liegt in einem eigenen Schlüsselbund auf dem Build-Mac, die Orte nennt nur `scripts/cm-signing.local.env` (Git ignoriert die Datei, Vorlage: `cm-signing.env.example`). Die Suchliste der Schlüsselbunde bleibt unverändert. **Nichts davon kommt ins Repo.**
- `build.sh` signiert automatisch damit (sonst ad-hoc mit Warnung) und prüft, dass die feste Kennung in der App steckt: `designated => identifier "app.blitztext.mac" and certificate root = H"…"`.
- Die erste fest signierte Version setzt beim Start bei bestehenden Nutzern einmalig den alten Bedienungshilfen-Eintrag zurück und zeigt die macOS-Abfrage (`CMStableSigningMigration.swift`). Danach bleibt die Freigabe über alle Updates erhalten.

**Schlüsselbund (getestet am 2026-11-09):** Die feste Signatur hilft bei den Bedienungshilfen (die Freigabe hat einen Build-Wechsel überstanden), **nicht** beim Schlüsselbund. macOS bindet Schlüsselbund-Einträge bei Apps ohne Apple-Team-ID an den Fingerabdruck jedes Builds. Das war auch bei ad-hoc so. In ein selbst ausgestelltes Zertifikat lässt sich keine Team-ID einbauen. Deshalb fragt macOS nach jedem Update einmal nach dem KI-Schlüssel und dem Datei-Schlüssel. Entscheidung des Benutzers: Der Schlüsselbund bleibt (Sicherheit wie bei Blitztext), dafür zeigt `CMKeychainUpdateNotice.swift` vorher einen verständlichen Hinweis („bitte ‚Immer erlauben‘“). Er erscheint nur, wenn eine stille Probe-Abfrage ergibt, dass macOS fragen würde. Mit einer Apple Developer ID entfiele die Abfrage ganz; dann `build.sh` auf die Developer ID umstellen und notarisieren.

**Sicherheit:** Wer den Signier-Schlüssel hätte, könnte eine App bauen, die macOS als Tec12Text mit dessen Freigaben behandelt. Deshalb: eigener Schlüsselbund, Sicherung nur mit Passwort, nie ins Repo. Für Weitergabe an Dritte später besser: Apple Developer ID mit Notarisierung.

**Neuer Build-Mac:** `./scripts/cm-setup-signing.sh --import signing.p12` – mit demselben Zertifikat bleiben die Freigaben der Nutzer erhalten. Ein neues Zertifikat bedeutet: alle Nutzer müssen einmal neu freigeben.

**Dateien:** `scripts/cm-setup-signing.sh`, `build.sh`, `BlitztextMac/Services/CMStableSigningMigration.swift`, `BlitztextMac/Services/CMKeychainUpdateNotice.swift`, Einschübe in `BlitztextMacApp.swift`.

---

## F13 – Parakeet als Standard

**Warum:** Parakeet Ultra ist auf Deutsch genauer (ca. 4,9 % statt 6,8 % Fehlerquote) und vielfach schneller (ca. 140× statt 10–16× Echtzeit) als Whisper und wird für Meetings gebraucht. Installer und ältere Versionen bringen aber oft nur Whisper mit.

**Was:** `CMParakeetDefault.swift`. Beim ersten Start bestehender Nutzer (Einrichtung schon durchlaufen) zeigt Tec12Text einmal den Hinweis „Neue Spracherkennung wird eingerichtet“. Dann lädt es Parakeet im Hintergrund (ca. 630 MB) mit Fortschritt in den Einstellungen und stellt danach automatisch auf Parakeet um. Ohne Internet gibt es keinen Fehlerdialog; der Fehler landet im Diagnose-Block (F10), und beim nächsten Start versucht Tec12Text es erneut. Whisper bleibt installiert und wählbar. Neuinstallationen ohne Installer laden Parakeet im Einrichtungs-Assistenten.

**Kosten/Lizenz:** kostenlos, CC BY 4.0 (Nennung in der App vorhanden), läuft ohne Internet auf dem Mac.

**Dateien:** `BlitztextMac/Services/CMParakeetDefault.swift`, Einschub in `BlitztextMacApp.swift`.

---

## F14 – Hinweis bei ausgeschalteter Apple Intelligence

**Warum:** Kann ein Mac Apple Intelligence, ist sie aber ausgeschaltet, laufen die KI-Modi still über OpenAI, obwohl sie auf dem Mac laufen könnten (privater, ohne Kosten). Der Installer prüft das nicht. Die App erkennt es aber über `SystemLanguageModel.default.availability == .unavailable(.appleIntelligenceNotEnabled)`.

**Was:** `CMAppleIntelligenceHint.swift` zeigt in diesem Fall einmal beim Start „Apple Intelligence ist ausgeschaltet“ mit „Systemeinstellungen öffnen“ (Apple Intelligence & Siri) oder „Später“. Bei Macs, die Apple Intelligence nicht können (Intel, macOS vor 26), erscheint nichts; dort laufen die KI-Modi wie bisher über den KI-Anbieter.

**Dateien:** `BlitztextMac/Services/CMAppleIntelligenceHint.swift`, Einschub in `BlitztextMacApp.swift`.

---

## Lokale Modelle – sind sie aktuell?

Prüfen mit `python3 -I scripts/cm-check-models.py`. Das Skript vergleicht jede Datei der installierten Whisper-Modelle (Größe, bei großen Dateien SHA-256) mit Hugging Face. Es ändert nichts und lädt nichts herunter.

| Modelltyp | Wie Blitztext 1.16.4 updatet |
|-----------|------------------------------|
| Whisper (WhisperKit, `models/whisperkit/`) | **gar nicht.** Ein vollständiger Ordner gilt als fertig, es gibt keinen Abgleich mit Hugging Face. Neue Versionen erscheinen bei argmaxinc als neue Ordnernamen, nicht als Update im selben Ordner. |
| Parakeet (FluidAudio) | an die App-Version gebunden. Neue Builds (z. B. v3 → Ultra) lädt die App im Hintergrund nach. |
| Lokales Sprachmodell (Gemma, MLX) | pro App-Version auf Revision + SHA-256 fixiert. Ändert ein App-Update die Revision, gilt das Modell als „nicht installiert“ und muss neu geladen werden. |

**Prüfung am 2026-11-08** (HF `main` @ `0f63a780`):

| Modell | Ergebnis | Letzte Änderung auf HF |
|--------|----------|------------------------|
| `openai_whisper-large-v3-v20240930_626MB` (aktiv) | aktuell, 17/17 Dateien identisch | 2025-01-14 |
| `openai_whisper-large-v3-v20240930_turbo_632MB` | aktuell, 22/22 Dateien identisch | 2024-10-04 |
| `openai_whisper-small_216MB` | aktuell, 19/19 Dateien identisch | 2025-04-18 |

**Prüfung am 2026-12-23** (HF `main` @ `0f63a780`): alle drei Whisper-Modelle unverändert aktuell. Whisper Small entfällt mit 1.21.1-cm1.

---

## F15 – Automatische Updates

**Warum:** Wer Tec12Text herunterlädt, soll nie wieder an Updates denken müssen. Auch neue Modelle kommen über App-Versionen: `upgradeParakeetIfNeeded()` und `upgradeCohereNanoIfNeeded()` laden Nachfolger nach.

**Verhalten:**
- Sparkle prüft täglich `releases/latest/download/appcast.xml` im Repo `tec-12-at/tec12text` und lädt still (`SUAutomaticallyUpdate`).
- `CMAutoUpdate` richtet das Update ein, wenn 5 Minuten keine Eingabe kam, kein Fenster offen ist und nichts läuft. Vorher steht „Update bereit“ im Menü, mit „Jetzt“.
- Update-Liste und Paket müssen mit unserem Schlüssel unterschrieben sein (`SURequireSignedFeed`, `SUVerifyUpdateBeforeExtraction`).
- Build-Nummer: `<Blitztext-Build>.<CM_NUMBER>`, z. B. 57.2. Sie muss mit jeder Version steigen, sonst sieht niemand das Update.

**Voraussetzung:** Das Repo ist öffentlich. Solange es privat ist, findet die App die Liste nicht. Die Suche im Hintergrund bleibt dann still, „Nach Updates suchen“ zeigt einen Fehler.

**Dateien:** `Services/CMAutoUpdate.swift`, `Services/CMUpdatePause.swift`, `Tests/CMAutoUpdateTests.swift`, Einschübe in `AppUpdateService.swift`, `BlitztextMacApp.swift`, `MenuBarView.swift`, `project.yml`, `build.sh`. Skripte: `cm-update-channel.env` (Kanal, `CM_NUMBER`), `cm-setup-updates.sh` (Schlüssel), `cm-make-release.sh` (DMG, Update-Liste, Veröffentlichung). DMG-Fenster: `docs/custom/branding/dmg/`.

**Schlüssel:** nur auf dem Build-Mac, mit verschlüsselter Sicherung (Orte: `scripts/cm-signing.local.env`). Geht er verloren, bekommen installierte Apps keine Updates mehr. Anderer Mac: `./scripts/cm-setup-updates.sh --restore`.

**Grenzen ohne Apple Developer ID:** „Dennoch öffnen“ beim ersten Start, Schlüsselbund-Abfrage nach jedem Update (F12).

**Test:** Menüansicht mit `-CMUpdateReadyVersion 1.2.3` im Debug-Build. Nach der Veröffentlichung einer Version auf einem Mac mit der Vorversion „Nach Updates suchen“ klicken.

---

## Installer-DMG für weitere eigene Macs

`scripts/cm-make-installer-dmg.sh` baut eine DMG mit der App, deinen Einstellungen, dem gewählten lokalen Modell und dem OpenAI-Key, der beim Einrichten direkt in den Schlüsselbund geschrieben wird. Die DMG enthält den Key im Klartext: nur für eigene Geräte verwenden, nicht weitergeben, nach der Installation löschen.
