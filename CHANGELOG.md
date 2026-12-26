# Versionsverlauf Tec12Text

Alle Änderungen von Tec12Text (bis 1.21.1-cm6 unter dem Namen Tec2Text), jüngste zuerst. Ab 1.21.1-cm4 hat jede Version einen Git-Tag und ein [GitHub-Release](https://github.com/tec-12-at/tec12text/releases). Ältere Versionen gibt es nur noch in dieser Liste. Details zu den Funktionen F1–F15: [docs/custom/CUSTOM_FEATURES.md](docs/custom/CUSTOM_FEATURES.md).

Tec12Text basiert auf [Blitztext](https://github.com/cmagnussen/blitztext-app) (MIT-Lizenz). Versionsnummern: `<Blitztext-Version>-cm<n>`.

Gliederung je Version: **Neu** · **Geändert** · **Behoben** (Fehler) · **Sicherheit** · **Bekannte Einschränkungen**

---

## 1.21.1-cm7 – 2026-12-26

Basis: Blitztext 1.21.1

### Geändert
- **Tec2Text heißt jetzt Tec12Text.** Einstellungen, Sprachmodelle, Verlauf und Freigaben bleiben erhalten. Nach dem Update benennt sich die App im Ordner „Programme“ selbst um, startet einmal neu und weist einmal auf den neuen Namen hin.
- Liegt nach einem neuen Download noch die alte Tec2Text.app im Ordner „Programme“, bietet Tec12Text an, sie in den Papierkorb zu legen.
- Der Download heißt jetzt `Tec12Text.dmg`, das Projekt auf GitHub `tec12text`. Alte Links führen weiter dorthin.

## 1.21.1-cm6 – 2026-12-23

Basis: Blitztext 1.21.1

### Behoben
- Knöpfe wie „Nach Updates suchen“, „Handbuch öffnen“ oder „Verwerfen“ sahen aus wie normaler Text. Sie haben jetzt in der ganzen App einen sichtbaren Rahmen und dieselbe Schrift wie die übrigen Knöpfe. Gesperrte Knöpfe sind blasser.

## 1.21.1-cm5 – 2026-12-23

Basis: Blitztext 1.21.1

### Geändert
- Erste Version, die Tec2Text selbst lädt und einrichtet. An den Funktionen ändert sich nichts.

## 1.21.1-cm4 – 2026-12-23

Basis: Blitztext 1.21.1

### Geändert
- Die Programmdateien enthalten keine Ordnerpfade des Entwicklungs-Macs mehr.
- Vorlagen für Fehler und Ideen auf GitHub sind auf Deutsch und fragen nach Tec2Text statt nach Blitztext. Sicherheitslücken lassen sich vertraulich an TecOneTwo melden.

## 1.21.1-cm3 – 2026-12-23

Basis: Blitztext 1.21.1

### Neu
- Tec2Text fragt vor dem Beenden nach, wenn Meeting-Ergebnisse noch nicht gespeichert werden konnten.

### Sicherheit
- Der Build nimmt nur noch die Swift-Pakete, deren genauer Stand im Repo festgehalten ist, auch bei indirekten Paketen.
- Eine eigene Adresse für den KI-Anbieter gilt erst, wenn Sie sie mit „Adresse freigeben“ bestätigen, einmalig auch für eine schon eingetragene Adresse. OpenAI, Anthropic und die anderen festen Anbieter bekommen Texte und API-Key immer nur unter ihrer eigenen Adresse.
- Ein KI-Server auf diesem Mac bekommt Texte über http:// nur noch, wenn er in Ihrem Benutzerkonto läuft.
- KI-Texte kommen in Terminal-Programmen in einer Zeile und ohne Enter an. Steuerzeichen werden aus jedem Text entfernt.
- Verlauf und Meetings werden nur noch mit dem Schlüssel aus dem Schlüsselbund verschlüsselt. Fehlt er, bleiben neue Einträge im Speicher, bis er wieder da ist.
- An die KI gehen nur noch Wörterbuch-Einträge, die im Diktat vorkommen. Eingefügte Ersetzungen zeigt Tec2Text vorher an, unsichtbare Zeichen werden entfernt.
- Ein API-Key aus einer früheren Version schaltet OpenAI nicht mehr von selbst ein. Tec2Text fragt vorher.
- Den API-Key aus dem Installer kann nur noch Tec2Text ohne Nachfrage lesen. **Auf schon eingerichteten Macs** den Key einmal entfernen und neu eingeben.

### Bekannte Einschränkungen
- In eingebauten Terminals von Editoren (z. B. VS Code) kommt KI-Text weiterhin mehrzeilig an. Schalten Sie dort das automatische Enter nicht ein.
- Ein anderes Programm in Ihrem Benutzerkonto könnte Schlüsselbund-Einträge unterschieben. Zuverlässig hilft dagegen nur eine Apple Developer ID.

## 1.21.1-cm2 – 2026-12-23

Basis: Blitztext 1.21.1

### Neu
- **Tec2Text aktualisiert sich selbst.** Neue Versionen werden täglich gesucht, im Hintergrund geladen und eingerichtet, wenn Sie Ihren Mac fünf Minuten nicht benutzen und nichts läuft. Im Menü steht so lange „Update bereit“ mit dem Knopf „Jetzt“. Neue Sprachmodelle kommen auf demselben Weg.
- **Download für alle:** `Tec2Text.dmg` ohne Zugangsdaten, mit Fenster zum Ziehen in den Programme-Ordner.
- **Neue Startseite auf GitHub** mit bebilderter Anleitung für Einsteiger.
- **Handbuch:** Kosten, API-Key und Modellempfehlung auf einen Blick. Eigenes Kapitel über Blitztext von Blackboat und das, was Tec2Text ergänzt.

### Geändert
- Hinweise im Menü mit zwei Knöpfen sind besser lesbar: Die Knöpfe stehen unter dem Text.
- Der Einrichtungs-Assistent sagt gleich, dass Tec2Text kostenlos ist und kein Konto braucht.
- Bei den KI-Anbietern steht, dass das Diktat Wort für Wort keinen braucht.

### Behoben
- Zwei Whisper-Modelle hatten beide den Zusatz „zweiter Build“. Jetzt trägt ihn nur noch eines („zweite Kopie“).
- Die Lizenz der Sprechererkennung (pyannote Community-1, CC BY 4.0) fehlte in den Lizenzhinweisen.

### Sicherheit
- Updates werden nur mit gültiger Unterschrift von TecOneTwo angenommen. Das gilt für die Update-Liste und für das Paket.

### Bekannte Einschränkungen
- Versionen vor 1.21.1-cm2 aktualisieren sich nicht selbst. Bitte einmal neu herunterladen.
- Nach einem Update fragt macOS einmal nach dem Schlüsselbund („Immer erlauben“), beim allerersten Start ist „Dennoch öffnen“ nötig. Beides entfiele nur mit einer kostenpflichtigen Apple Developer ID.

## 1.21.1-cm1 – 2026-12-23

Basis: Blitztext 1.21.1

### Neu (aus Blitztext 1.17 bis 1.21.1)
- **Einstellungen im eigenen Fenster** mit den Seiten Allgemein, Diktat, Modi, Modelle, Meeting, Wörterbuch.
- **Oberfläche auf Deutsch oder Englisch.** Bestehende Installationen bleiben Deutsch.
- **Meetings:** Start mit „Im Raum“ oder „Online“, markieren, wer gerade spricht, umbenennen, als Markdown speichern, Audiodateien mit mehreren Personen auswerten.
- **Spracherkennung Cohere Transcribe 2 Nano** (optional, nur Apple-Chip), Balken für Genauigkeit und Tempo, Modelle entfernen.
- **Diktat:** Uhrzeiten und Zahlen als Ziffern, Schweizer Schreibweise, auf Wunsch Enter nach dem Einfügen, das gewählte Mikrofon nimmt direkt auf.
- **Wörterbuch:** Ersetzungen mit mehreren Zeilen, Kopieren und Einfügen auf einen anderen Mac.
- **macOS 27.3:** Anleitung für die neue Freigabe zum Einfügen.

### Geändert
- Alle eigenen Funktionen F1–F14 auf Blitztext 1.21.1 übertragen und aktiv.
- **Texte (F9):** Sie-Texte stehen jetzt im Übersetzungskatalog statt im Code. 121 neue oder geänderte Blitztext-Texte in Sie-Form übertragen (Freigabe durch den Benutzer steht noch aus).
- **Modusnamen (F7)** auch auf Englisch: Dictation, Dictation+, Factual, With emojis.
- **Whisper Small entfällt** (Blitztext 1.20). Beim ersten Start löscht die App dieses Modell; Parakeet Ultra ersetzt es.

### Behoben (aus Blitztext)
- Kein Einfrieren nach langen Online-Meetings, englische Diktate bleiben Englisch, Whisper verliert keine kurzen Diktate mehr, Leerzeichen nach dem vorigen Diktat, die Aufnahmeanzeige kommt nach dem Ruhezustand zuverlässig zurück.

### Sicherheit (aus Blitztext)
- Tec2Text sieht Tastendrücke anderer Apps nur während eines Diktats (für Escape). API-Keys gehen nie unverschlüsselt an einen anderen Rechner.

### Bekannte Einschränkungen
- Eigene Hinweise von Tec2Text (Modell-Erklärungen, Parakeet-, Schlüsselbund- und Apple-Intelligence-Hinweis) erscheinen auch in der englischen Oberfläche auf Deutsch.

## 1.16.4-cm5 – 2026-11-09

Basis: Blitztext 1.16.4

### Neu
- **Parakeet als Standard (F13):** Beim ersten Start lädt Tec2Text die Spracherkennung Parakeet Ultra im Hintergrund nach (mit Hinweis) und stellt danach automatisch um. Schneller und auf Deutsch genauer als Whisper, nötig für Meetings.
- **Hinweis bei ausgeschalteter Apple Intelligence (F14):** Kann der Mac Apple Intelligence, ist sie aber aus, weist Tec2Text einmal darauf hin und öffnet auf Wunsch die Systemeinstellungen. So laufen die KI-Modi auf dem Mac statt über OpenAI.

### Geändert
- Standard-Spracherkennung ist jetzt Parakeet Ultra statt Whisper. Whisper bleibt installiert und wählbar (z. B. für Sprachen außerhalb Europas).

## 1.16.4-cm4 – 2026-11-09

Basis: Blitztext 1.16.4

### Neu
- **Feste Signatur (F12):** eigenes Zertifikat statt ad-hoc. Die Bedienungshilfen-Freigabe bleibt bei Updates erhalten.
- **Hinweis vor der Schlüsselbund-Abfrage (F12):** Nach einem Update erklärt Tec2Text vorab, warum macOS einmal nach dem Schlüsselbund fragt und dass „Immer erlauben“ richtig ist.

### Behoben
- **Bedienungshilfen nach Updates:** Der Eintrag in den Systemeinstellungen galt nach jeder neuen Version nicht mehr, auch wenn er „an“ zeigte. „Erneut prüfen“ half nicht, und nach „Freigabe zurücksetzen“ verschwand der Eintrag. Die erste fest signierte Version räumt den alten Eintrag einmalig selbst auf und fragt neu. *(gemeldet am 2026-11-09)*

### Sicherheit
- Der Signier-Schlüssel liegt nur auf dem Build-Mac, in einem eigenen Schlüsselbund. Er ist nie im Repo.

### Bekannte Einschränkungen
- Das Zertifikat ist selbst ausgestellt, nicht von Apple: Der erste Start braucht weiterhin Rechtsklick › Öffnen.
- Ohne Apple Developer ID fragt macOS nach jedem Update einmal nach dem Schlüsselbund (KI-Schlüssel, Schlüssel für Verlauf/Meetings). Mit Developer ID entfiele das.

## 1.16.4-cm3 – 2026-11-09

Basis: Blitztext 1.16.4

### Neu
- **Verständliche Texte in Sie-Form (F9):** 296 Texte und Elemente überarbeitet und freigegeben, eingesetzt beim Build (`scripts/cm-texts.py`).
- **Modell-Auswahl (F9):** Auswahlliste mit Erklärung pro Modell statt Freitext beim KI-Anbieter (OpenAI, Anthropic, Gemini, Mistral) plus „Anderes Modell …“.
- **Tooltips „KI-Modi“ (F9):** erklären, was die Einstellung tut.
- **Fehlerdiagnose in der Feedback-Mail (F10):** maschinenlesbarer Block mit Gerät, Einstellungen und den letzten 15 Fehlermeldungen, ohne Diktate oder Keys.
- **Handbuch (F11):** `HANDBUCH.md`, verlinkt unter Einstellungen › Über und im Rechtsklick-Menü.
- **Repo:** privates GitHub-Repo mit Startseite, Versionsverlauf, Releases.

### Geändert
- Standardmodell **GPT-6 Luna** statt gpt-4o-mini; bestehende Einstellungen werden einmalig umgestellt, der Installer schreibt GPT-6 Luna.
- „Feedback senden“ geht an **office@tec12.at** statt an den Blitztext-Entwickler.
- Hinweis unter „Über“: Updates kommen von TecOneTwo, nicht vom Original-Projekt.
- Reiter-Beschriftungen verkleinern sich leicht, statt abgeschnitten zu werden.

### Behoben
- **Bedienungshilfen (F3):** Ein-/Ausschalten in den Systemeinstellungen wurde erst nach erneutem Öffnen des Menüs erkannt. Jetzt live, ohne Neustart. *(gemeldet am 2026-11-09)*
- Nach der Modell-Umstellung nutzte die laufende App bis zum Neustart noch das alte Modell.
- Branding-Fehler aus 1.16.4-cm2: „Tec2Text basiert auf Tec2Text“, „Tec2Text+“ statt „Diktat+“, „nutzen wieder Tec2Text“ statt „normales Diktat“.
- Reste von „Blitztext“ in drei Meldungen (Audiodatei, KI-Modus, Feedback-Mail).
- Hinweis im Modus-Editor verwies auf den falschen Reiter („Allgemein“ statt „Modelle“).
- Überlauf und abgeschnittene Texte: Meeting-Ergebnis über den Fensterrand, Aufnahmeanzeige, Modus-Untertitel im Menü, Knöpfe unter „Installation“, Reiter „Wörterbuch“.

### Bekannte Einschränkungen
- Die App ist ad-hoc signiert, nicht notarisiert: erster Start per Rechtsklick › Öffnen.
- Der Handbuch-Link öffnet nur für angemeldete Mitglieder, solange das Repo privat ist.
- Die Modellliste (Stand 09.11.2026) veraltet und wird bei jedem Update geprüft.

## 1.16.4-cm2 – 2026-11-08

Basis: Blitztext 1.16.4

### Neu
- **Tec2Text-Branding (F7):** Name Tec2Text, App-Icon „Sprechblase“, TecOneTwo-CI (Petrol, Türkis, Cremeweiß), Schrift Montserrat, Kopfzeile „Tec2Text by TecOneTwo“, Hinweis auf Blitztext (MIT) und Lizenztext in der App. Als Build-Schritt (`scripts/cm-branding.py`), `CM_BRANDING=0` baut den Original-Look.
- Werkzeuge: Update-Skript für neue Blitztext-Versionen, Prüfung der lokalen Modelle, Installer-DMG für weitere eigene Macs (optional AES-256-verschlüsselt).

### Sicherheit
- **Hardening (F8):** Hardened Runtime mit Entitlements in der ad-hoc-Signatur; Code-Einschleusung per `DYLD_INSERT_LIBRARIES` geblockt (getestet).
- Installer-DMG: API-Key nicht mehr in der Prozessliste, alte App kommt in den Papierkorb statt gelöscht zu werden.
- Audit von Debug-Werkzeugen, Logs, Zwischenablage, Schlüsselbund, Netzwerk, URL-Schemes, Dateirechten und Lieferkette ohne Befund: [SECURITY_AUDIT.md](docs/custom/SECURITY_AUDIT.md).

## 1.16.4-cm1 – 2026-11-08

Basis: Blitztext 1.16.4

### Neu
- **In-App-Update aus (F5):** verhindert, dass Sparkle den eigenen Build durch die Original-Version ersetzt.
- **OpenAI-Key-Übernahme (F6):** Der Key aus 1.5 wird einmalig in den neuen Key-Speicher kopiert, OpenAI als Anbieter gesetzt.

### Geändert
- Sprung von Blitztext 1.5 auf 1.16.4 (siehe unten): lokale Spracherkennung, Apple Intelligence, mehrere KI-Anbieter, eigene Modi, Meetings, Einrichtungs-Assistent.
- **F1 Ctrl + Shift**, **F2 Rechtsklick › Beenden** und **F3 Bedienungshilfen-Prüfung** auf 1.16.4 portiert; Ctrl + Shift lässt sich unter Allgemein › Tastenkürzel abschalten.
- F4 (build.sh-Signatur) entfällt – von Blitztext selbst abgedeckt.

## 1.5-cm – 2026-08-15

Basis: Blitztext 1.5

### Neu
- **F1:** Ctrl + Shift startet das Diktat auf externen Tastaturen (Logitech MX Keys).
- **F2:** Rechtsklick aufs Menüleisten-Symbol › Beenden.

### Behoben
- **F3:** Hinweis „Bedienungshilfen fehlen“ blieb nach dem Freigeben stehen.
- **F4:** build.sh: Signatur scheiterte an Finder-Metadaten (Xattrs).

---

## Übernommene Blitztext-Versionen

Seit Tec2Text 1.5-cm übernommen, 1.17 bis 1.21.1 mit Tec2Text 1.21.1-cm1 (Details im [Original-Projekt](https://github.com/cmagnussen/blitztext-app/releases)):

| Datum | Blitztext | Inhalt |
|---|---|---|
| 2026-12-18 | 1.21.1 | Aufnahmeanzeige nach dem Ruhezustand, Schalter für „Blitztext Lokal“ |
| 2026-12-16 | 1.21 | englische Oberfläche, Sprecher markieren, mehrzeilige Ersetzungen, Modelle entfernen, macOS 27.3 |
| 2026-12-09 | 1.20 / 1.20.1 | Cohere Nano, Meetings aus Audiodateien, Markdown-Export, Enter nach dem Einfügen, Whisper Small entfällt |
| 2026-12-01 | 1.19 | gewähltes Mikrofon nimmt direkt auf, Zahlen als Ziffern, Wörterbuch kopieren |
| 2026-11-17 | 1.18.1 | Englisch bleibt Englisch, Whisper behält kurze Diktate |
| 2026-11-12 | 1.18 | Einstellungsfenster, Meetings von der Hauptseite |
| 2026-11-09 | 1.17 | Meetings umbenennen, Uhrzeiten, Schweizer Schreibweise, Datenschutz-Fixes |
| 2026-11-05 | 1.16.4 | Schreibmodi bearbeiten Diktate, statt sie zu beantworten |
| 2026-11-03 | 1.16.3 | leise Diktate enden nicht mehr in „keine Sprache“ |
| 2026-11-02 | 1.16.2 | eigene Schreibmodi, Mikrofon wählbar, nichts geht verloren |
| 2026-10-30 | 1.15.2 | stabileres Diktat, verschiebbare Aufnahmeanzeige, Fix für macOS 27.2 |
| 2026-10-21 | 1.15.1 | laufendes Meeting sichtbar, Meetings bleiben auf dem Mac |
| 2026-10-20 | 1.15 | Online-Meetings, Live-Notizen, lokales Sprachmodell |
| 2026-10-19 | 1.14 | Meetings, Einrichtungs-Assistent, Kürzel-Fixes |
| 2026-10-15 | 1.13 | neues Aussehen, Aufnahmeanzeige |
| 2026-10-14 | 1.12 | Parakeet Ultra, eigene Bereinigung, Zwischenablage wiederherstellen |
| 2026-10-13 | 1.11 | Spracherkennung lokal auf dem Mac |

---

## Fehler melden

- In der App: Einstellungen › Über › **Feedback senden** (mit Diagnose-Block).
- Im Repo: [Issues](https://github.com/tec-12-at/tec2text/issues) – jeder Fehler wird beim Beheben hier unter „Behoben“ mit Datum eingetragen.
