# Tec2Text – Handbuch

Tec2Text wandelt gesprochene Sprache auf Ihrem Mac in Text um und setzt ihn dort ein, wo Ihr Cursor steht: in E-Mails, Chats, Dokumenten, Formularen. Auf Wunsch formuliert eine KI den Text vorher um, etwa sachlicher oder als E-Mail. Außerdem nimmt Tec2Text Meetings auf und fasst sie zusammen.

**Tec2Text ist kostenlos.** Sie brauchen kein Konto und keinen API-Key, nur einmal den Download des Sprachmodells, das Sie verwenden. Details: [Kosten und Modelle](#kosten-und-modelle).

Tec2Text ist die erweiterte Fassung von **[Blitztext](https://blitztext.de)**, der freien Diktier-App von **Blackboat**, angepasst von TecOneTwo für den Mac. Was dazugekommen ist und warum: [Blitztext und Tec2Text](#13-blitztext-und-tec2text).

> Stand: Version 1.21.1-cm4, Dezember 2026. Fragen und Fehler bitte über **Einstellungen › Über › Feedback senden** melden.

---

## Inhalt

1. [Voraussetzungen](#1-voraussetzungen) · [Kosten und Modelle](#kosten-und-modelle)
2. [Installation und erste Einrichtung](#2-installation-und-erste-einrichtung)
3. [Diktieren](#3-diktieren)
4. [Die Modi](#4-die-modi)
5. [Audiodateien umwandeln](#5-audiodateien-umwandeln)
6. [Meetings](#6-meetings)
7. [Verlauf](#7-verlauf)
8. [Die Einstellungen im Überblick](#8-die-einstellungen-im-überblick)
9. [Datenschutz: Was bleibt auf dem Mac?](#9-datenschutz-was-bleibt-auf-dem-mac)
10. [Probleme lösen](#10-probleme-lösen)
11. [Feedback senden](#11-feedback-senden)
12. [Updates](#12-updates)
13. [Blitztext und Tec2Text](#13-blitztext-und-tec2text)
14. [Lizenz](#14-lizenz)

---

## 1. Voraussetzungen

| | Mindestens | Empfohlen |
|---|---|---|
| Mac | Apple-Chip (M1 oder neuer) oder Intel | Apple-Chip |
| macOS | 14 | 26 oder neuer (für Apple Intelligence) |
| Arbeitsspeicher | 8 GB | 16 GB oder mehr (für die lokale KI für Meetings) |
| Speicherplatz | ca. 1 GB für die Spracherkennung | weitere 5–7 GB für die lokale KI für Meetings |

- **Apple Intelligence** läuft auf jedem Mac mit Apple-Chip ab M1, wenn macOS 26 oder neuer installiert und Apple Intelligence in den Systemeinstellungen eingeschaltet ist. Ist sie auf einem geeigneten Mac ausgeschaltet, weist Tec2Text einmal darauf hin und öffnet auf Wunsch Systemeinstellungen › Apple Intelligence & Siri. Ohne Apple Intelligence laufen die KI-Modi über Ihren KI-Anbieter (z. B. OpenAI); das Diktat Wort für Wort und die Spracherkennung brauchen keine KI.
- **Lokale KI für Meetings:** Gemma 4 E4B braucht mindestens 16 GB, Gemma 4 12B mindestens 24 GB Arbeitsspeicher. Mit weniger Arbeitsspeicher fasst Apple Intelligence die Meetings zusammen.
- **Online-Meetings mit Ton des Macs** brauchen macOS 14.2 oder neuer.

### Kosten und Modelle

| Was Sie tun möchten | Kosten | API-Key |
|---|---|---|
| Diktieren, Wort für Wort | keine | nein |
| Audiodateien umwandeln | keine | nein |
| Meetings mitschreiben, mit Personen | keine | nein |
| Meetings zusammenfassen | keine (Apple Intelligence oder lokale KI) | nein |
| Diktat+, Sachlich, Mit Emojis, eigene Modi mit Apple Intelligence | keine | nein |
| Dieselben Modi mit einem eigenen KI-Anbieter, z. B. OpenAI | rechnet der Anbieter direkt mit Ihnen ab | ja |

Ein **API-Key** ist ein Zugangsschlüssel zu einem KI-Anbieter. Die meisten brauchen keinen. Auf Macs ohne Apple Intelligence, zum Beispiel mit Intel-Chip, funktionieren die umschreibenden Modi nur mit einem eigenen KI-Anbieter oder einem KI-Server auf dem Mac.

**Unsere Empfehlung: Parakeet Ultra.** Es ist voreingestellt und für die meisten die beste Wahl. Sie müssen nichts umstellen.

| Sprachmodell | Download | Wann verwenden? |
|---|---|---|
| **Parakeet Ultra** (empfohlen) | ca. 630 MB | Deutsch, Englisch und 23 weitere europäische Sprachen. Schnell, sehr genau, nötig für Meetings, läuft auch auf Intel-Macs. |
| Cohere Transcribe 2 Nano | siehe Einstellungen › Modelle | Wenn Ihnen jedes Wort wichtig ist: macht weniger Fehler, braucht aber länger. Nur mit Apple-Chip. |
| Whisper Large v3 Turbo | ca. 630 MB | Für Sprachen außerhalb Europas, rund 100 Sprachen. Langsamer. Nur mit Apple-Chip. |

In einer Messung des Blitztext-Projekts lag Parakeet Ultra bei deutschen Testsätzen bei 4,9 % falschen Wörtern, also etwa 5 von 100. Mit Ihrer Stimme und Ihrem Mikrofon kann es abweichen. Namen und Fachbegriffe tragen Sie am besten ins [Wörterbuch](#wörterbuch) ein.

## 2. Installation und erste Einrichtung

Eine Anleitung mit Bildern finden Sie auf der [Startseite](https://github.com/tec-12-at/tec2text#so-installieren-sie-tec2text).

1. Laden Sie **[Tec2Text.dmg](https://github.com/tec-12-at/tec2text/releases/latest/download/Tec2Text.dmg)** und öffnen Sie die Datei mit einem Doppelklick. Ziehen Sie **Tec2Text** auf den Ordner **Programme**. Nur dort startet die App zuverlässig mit dem Mac und aktualisiert sich selbst.
2. Starten Sie Tec2Text aus dem Ordner Programme. **Beim ersten Mal** meldet macOS, dass die App nicht überprüft werden konnte. Klicken Sie auf **Fertig**, dann in **Systemeinstellungen › Datenschutz & Sicherheit** ganz unten auf **Dennoch öffnen**. Das ist nur einmal nötig. Der Grund: TecOneTwo hat kein kostenpflichtiges Entwicklerkonto bei Apple, deshalb prüft Apple die App nicht vorab.
   Das Symbol erscheint oben rechts in der Menüleiste. Ein Klick darauf öffnet das Menü.
3. Der **Einrichtungs-Assistent** führt Sie durch drei Schritte:
   - **Mikrofon erlauben:** macOS fragt einmal nach. Die Aufnahme bleibt auf Ihrem Mac.
   - **Einfügen erlauben:** Damit der Text an der Cursor-Position erscheint, braucht Tec2Text die macOS-Freigabe **Bedienungshilfen**: Systemeinstellungen › Datenschutz & Sicherheit › Bedienungshilfen › Tec2Text einschalten. Der Assistent geht danach von selbst weiter.
   - **Spracherkennung laden:** einmaliger Download (ca. 630 MB). Danach funktioniert die Spracherkennung ohne Internet.

Beim ersten Start lädt Tec2Text einmalig die Spracherkennung **Parakeet** nach (Hinweis „Neue Spracherkennung wird eingerichtet“, ca. 630 MB, im Hintergrund). Sie können Tec2Text währenddessen normal nutzen; danach stellt es automatisch auf Parakeet um.

## 3. Diktieren

1. Setzen Sie den Cursor in ein Textfeld.
2. Halten Sie das Kürzel gedrückt und sprechen Sie.
3. Lassen Sie los. Der Text erscheint nach einem kurzen Moment an der Cursor-Position.

### Kürzel

| Kürzel | Modus |
|---|---|
| **fn + Shift** | Diktat (Wort für Wort) |
| **Ctrl + Shift** | Diktat – für externe Tastaturen ohne fn-Taste, z. B. Logitech MX Keys |
| fn + Control | Diktat+ |
| fn + Option | Sachlich |
| fn + Cmd | Mit Emojis |
| fn + Shift + Ctrl | Diktat lokal: wie Diktat, aber ohne „Modus je App“ (abschaltbar unter Einstellungen › Diktat › Tastenkürzel) |

- **Halten oder Drücken:** Unter Einstellungen › Diktat › Tastenkürzel › Modus wählen Sie, ob Sie die Tasten während der Aufnahme halten oder einmal zum Starten und noch einmal (oder Escape) zum Beenden drücken.
- **Eigene Kürzel:** Für externe Tastaturen funktioniert fn nicht. Legen Sie dort pro Modus ein eigenes Kürzel fest (Knopf „Eigenes“), z. B. ⌃⌥D oder F13. ⌃Leertaste und ⌃⌥Leertaste sind von macOS belegt; Kürzel mit ⌃⇧ + Taste kollidieren mit Ctrl + Shift.
- **Ctrl + Shift** lässt sich unter Einstellungen › Diktat › Tastenkürzel ausschalten.

### Die Aufnahmeanzeige

Während der Aufnahme erscheint unten am Bildschirm eine kleine Anzeige, die sich mit Ihrer Stimme bewegt.

- **Klick:** beendet die Aufnahme (bei einem Meeting: öffnet das Meeting-Fenster).
- **Ziehen:** verschiebt die Anzeige.
- **Rechtsklick:** für diese Aufnahme ausblenden oder Position zurücksetzen, im Meeting auch markieren, wer gerade spricht.
- „Wird erstellt“: Spracherkennung und KI arbeiten. „Fertig“: Der Text ist eingefügt. „In Zwischenablage“: Einfügen war nicht möglich, der Text liegt in der Zwischenablage (mit ⌘V einfügen).

### Wort für Wort statt KI-Ergebnis

Nach einem Diktat mit einem KI-Modus zeigt das Menü die Karte **„Wort für Wort statt …“**. Ein Klick auf **Ersetzen** tauscht das KI-Ergebnis gegen Ihr Diktat, Wort für Wort.

### Nichts geht verloren

- Scheitert nur der KI-Schritt, liegt der Wort-für-Wort-Text in der Zwischenablage.
- Scheitert die Spracherkennung, bleibt die Aufnahme 24 Stunden gespeichert. Im Menü erscheint **„Aufnahme ohne Ergebnis“** mit dem Knopf **Umwandeln**.

## 4. Die Modi

| Modus | Was passiert | Braucht KI |
|---|---|---|
| **Diktat** | Ihr Text, Wort für Wort, mit Satzzeichen | nein |
| **Diktat+** | Rechtschreibung, Grammatik und Lesefluss verbessert, Bedeutung bleibt; Ton formell, neutral oder locker | ja |
| **Sachlich** | emotional Gesagtes wird zu einer ruhigen, respektvollen und klaren Nachricht | ja |
| **Mit Emojis** | Ihr Text mit passenden Emojis | ja |
| **Eigene Modi** | Ihr Format nach Ihrer Anweisung, z. B. E-Mail, Stichpunkte, Englisch | ja |

„KI“ heißt: Apple Intelligence auf dem Mac oder ein KI-Anbieter mit API-Key (siehe [KI-Modi](#modelle)).

### Eigene Modi

Einstellungen › Modi › Eigene Modi:

- **Neuer Modus** oder **Aus Vorlage** (Als E-Mail, Antworten, Stichpunkte, Auf Englisch, Kurzfassung).
- **Anweisung:** Was die KI mit Ihrem Diktat tun soll, z. B. „Formuliere den Text als kurze, freundliche Antwort an einen Kunden.“ Ohne Anweisung bleibt der Text Wort für Wort.
- **Kürzel:** Eigene Modi starten nur mit einem eigenen Kürzel, über das Menü oder über „Modus je App“.

### Nach dem Einfügen Enter drücken

Auf Wunsch drückt Tec2Text nach dem Einfügen die Eingabetaste, zum Beispiel im Chat oder in der Suche. Das schalten Sie pro Modus unter Einstellungen › Modi ein. Standard: aus.

### KI-Texte im Terminal

In einem Terminal kann jede Zeile sofort als Befehl laufen. Texte aus einem KI-Modus fügt Tec2Text dort deshalb in **einer Zeile** ein und drückt danach nie Enter, auch wenn das für den Modus eingeschaltet ist. Prüfen Sie den Text und drücken Sie selbst Enter.

- Das gilt für Terminal-Programme (Terminal, iTerm, SSH-Programme) und für Terminals auf Webseiten in den gängigen Browsern. Im eingebauten Terminal von Editoren wie VS Code oder JetBrains bleiben Absätze erhalten: Prüfen Sie dort den Text, bevor Sie einen KI-Modus verwenden.
- Die Fassung mit Absätzen kopieren Sie bei Bedarf aus dem Verlauf.
- Diktate Wort für Wort sind davon nicht betroffen.

### Weitere Modi

Haben Sie sechs oder mehr Modi, zeigt das Menü die vier, die Sie am häufigsten nutzen. Die anderen stehen unter **Weitere Modi**.

### Modus je App

Einstellungen › Modi › Modus je App: Das Diktat-Kürzel kann in bestimmten Apps oder auf bestimmten Websites automatisch einen anderen Modus verwenden, zum Beispiel Diktat+ in Gmail. Überall sonst bleibt es beim Diktat Wort für Wort.

- Websites erkennt Tec2Text in Safari, Chrome, Edge, Brave, Arc und Firefox.
- Eine Regel für eine Website hat Vorrang vor der Regel für den Browser und gilt auch für alle Unterseiten.

## 5. Audiodateien umwandeln

Menü › **Audiodatei**: Sprachmemo, WhatsApp-Sprachnachricht oder eine andere Audiodatei auswählen. Sie können Dateien auch im Finder auf das Tec2Text-Symbol ziehen.

- Die Datei wird auf diesem Mac umgewandelt und bleibt unverändert.
- Das Ergebnis liegt in der Zwischenablage und im Verlauf.
- **Umschreiben als …** formuliert das Ergebnis mit einem KI-Modus um.
- **Mehrere Personen**, etwa ein Interview oder ein aufgezeichnetes Telefonat: Menü › **Meetings** › **Audiodatei auswerten …**. Das Ergebnis trennt die Personen wie bei einem Meeting.

## 6. Meetings

Im Menü unter **Meeting** mit **Im Raum** (Gespräch vor Ort) oder **Online** (Teams, Zoom, Meet) starten. Frühere Meetings stehen oben unter **Meetings**. Tec2Text nimmt das Gespräch auf, erkennt, wer spricht, und erstellt auf Wunsch eine Zusammenfassung mit To-dos. Alles läuft auf diesem Mac; die Tonaufnahme wird nach der Auswertung gelöscht.

> **Wichtig:** Informieren Sie vorher alle Teilnehmenden und holen Sie ihr Einverständnis ein. Der Knopf **„Einwilligungs-Frage für den Chat kopieren“** liefert einen fertigen Text dafür.

### Optionen vor dem Start

| Option | Bedeutung |
|---|---|
| **Online-Meeting** (Beta) | nimmt zusätzlich den Ton des Macs auf (Teams, Zoom, Meet). Ihr Mikrofon zählt als „Ich“, der Ton des Macs als die anderen. Mit Kopfhörern wird das Transkript am saubersten. Beim ersten Mal fragt macOS nach der Freigabe für Systemaudio. |
| **Live-Notizen** (Beta) | Tec2Text notiert alle 2,5 Minuten, was besprochen und entschieden wurde. „Was habe ich verpasst?“ fasst die letzten Minuten zusammen. |
| **Danach automatisch zusammenfassen** | Wenn aus: nur das Transkript mit Personen, dafür schneller. Die Zusammenfassung können Sie später erstellen. |

### Während und nach dem Meeting

- Sie können das Fenster schließen; die Aufnahme läuft weiter. Bitte den Mac **nicht zuklappen**.
- **Wer spricht gerade?** Klicken Sie auf der Meeting-Seite auf den Namen oder mit Rechtsklick auf die Aufnahmeanzeige. Die Namen stehen danach im Transkript und in der Zusammenfassung.
- **Pausieren / Fortsetzen**, **Beenden und auswerten**, **Verwerfen**.
- Nach der Auswertung: **Personen** anklicken zum Umbenennen, im **Transkript** auf einen Namen klicken, um einen Abschnitt einer anderen Person zuzuordnen. Danach **Neu erstellen**, damit Zusammenfassung und To-dos stimmen.
- **Titel anklicken**, um das Meeting umzubenennen. **Transkript kopieren**, **Alles kopieren** oder als **Markdown-Datei speichern** (die Datei ist nicht verschlüsselt).
- Prüfen Sie in der Zusammenfassung vor allem die Zuständigkeiten.

Für Meetings braucht Tec2Text die Spracherkennung **Parakeet** und für die Zusammenfassung Apple Intelligence, die lokale KI für Meetings oder einen KI-Server auf diesem Mac (z. B. Ollama, LM Studio), der in Ihrem Benutzerkonto läuft. An eine http://-Adresse, unter der ein anderes Benutzerkonto antwortet, sendet Tec2Text nichts. Meetings werden nie an einen KI-Anbieter geschickt.

## 7. Verlauf

Menü › **Verlauf** zeigt die letzten Ergebnisse mit **Am Cursor einfügen** und **Kopieren**.

- Aufbewahrung unter Einstellungen › Diktat › Aufnahme & Einfügen › Verlauf aufbewahren: **Aus**, **24 Std.** oder **7 Tage**.
- Der Verlauf liegt nur auf diesem Mac und ist verschlüsselt. „Aus“ löscht ihn sofort.

## 8. Die Einstellungen im Überblick

Einstellungen öffnen: Zahnrad oben rechts im Menü. Sie erscheinen in einem eigenen Fenster mit den Seiten Allgemein, Diktat, Modi, Modelle, Meeting und Wörterbuch.

### Allgemein

- **So arbeitet Tec2Text:** zeigt, welche Spracherkennung und welche KI gerade aktiv sind.
- **Sprache:** Oberfläche auf Deutsch oder Englisch. Ihre Diktate bleiben in der Sprache, in der Sie sprechen.
- **Beim Anmelden:** Tec2Text beim Anmelden automatisch starten.
- **Über Tec2Text:** Version, Handbuch, Feedback, Neuigkeiten, Lizenzen, Link zum Original-Projekt.

### Diktat

- **Tastenkürzel:** Kürzel pro Modus, Ctrl + Shift für externe Tastaturen, Halten oder Drücken.
- **Aufnahme & Einfügen:**
  - **Mikrofon:** gilt für Diktate. Tec2Text nimmt direkt mit dem gewählten Mikrofon auf, die Einstellung in macOS bleibt unverändert. Meetings nutzen immer das macOS-Standardmikrofon.
  - **Aufnahmeanzeige zeigen**
  - **Andere Töne während der Aufnahme stumm schalten:** Musik oder Videos sind stumm und danach sofort wieder hörbar.
  - **Zwischenablage nach dem Einfügen wiederherstellen**
  - **Automatische Absätze:** lange Diktate erhalten etwa alle vier Sätze einen Absatz.
  - **Leerzeichen und Großschreibung anpassen:** passt den Text an den Text vor und nach dem Cursor an (Passwortfelder werden nie gelesen).
  - **Verlauf aufbewahren**
- **Schreibweise:** Deutsch oder Deutsch (Schweiz).

### Modelle

- **Spracherkennung:** Standard ist **Parakeet** – schnell, auf Deutsch sehr genau, nötig für Meetings; Deutsch, Englisch und 23 weitere europäische Sprachen. **Whisper** erkennt rund 100 Sprachen, ist aber langsamer – wählen Sie es, wenn Sie Sprachen außerhalb Europas diktieren. **Cohere Transcribe 2 Nano** (nur Apple-Chip) macht weniger Fehler als Parakeet, ist aber langsamer. Alle sind kostenlos und laufen auf diesem Mac. Balken zeigen Genauigkeit und Tempo. Whisper und Nano können Sie hier wieder entfernen, Parakeet bleibt. **Whisper Small** gibt es seit Version 1.21.1-cm1 nicht mehr.
- **KI-Modi:** legt fest, wer Diktat+, Sachlich, Mit Emojis und eigene Modi umschreibt:
  - **Zuerst auf diesem Mac:** Apple Intelligence; nur wenn sie fehlt, der KI-Anbieter.
  - **Immer KI-Anbieter:** immer der Anbieter – oft bessere Ergebnisse, der Text verlässt aber den Mac.
  - **KI-Modi lesen den Text rund um den Cursor mit:** z. B. die E-Mail, auf die Sie antworten. Bei einem KI-Anbieter wird dieser Text mitgeschickt.
- **KI-Anbieter:** OpenAI, Anthropic (Claude), Google Gemini, Mistral, OpenRouter oder eine eigene Adresse (z. B. Ollama, LM Studio). API-Key einfügen, **Speichern**, Modell wählen, **Verbindung testen**. Eine eigene Adresse bestätigen Sie zusätzlich mit **Adresse freigeben**, auch nach jeder Änderung. Vorher schickt Tec2Text nichts dorthin. Steht dort eine Adresse, die Sie nicht eingetragen haben, geben Sie sie nicht frei.

#### Welches Modell?

Fahren Sie in der Auswahl mit der Maus über ein Modell, um die Erklärung zu sehen.

| Anbieter | Empfohlen | Wann ein anderes? |
|---|---|---|
| OpenAI | **GPT-6 Luna** – günstig und schnell | GPT-6.1 Terra oder Sol für lange Texte und anspruchsvolle eigene Modi; GPT-6 Astra ist für Diktate meist zu teuer |
| Anthropic | **Claude Haiku 5.5** | Sonnet 5.5 für lange Texte, Opus 5.5 nur bei Bedarf |
| Google | **Gemini 3.5 Flash-Lite** | Gemini 3.6 Flash für lange Texte |
| Mistral | **Mistral Small** (Server in der EU) | Medium oder Large für bessere Qualität |

GPT-4o mini wird von OpenAI am 14.01.2027 abgeschaltet. Tec2Text stellt es automatisch auf GPT-6 Luna um.

### Meeting

- **Lokale KI für Meetings** (Beta): Gemma 4 für genauere Zusammenfassungen auf diesem Mac.

### Modi

Einstellungen für Diktat+ (Schreibstil, wofür Sie schreiben, eigene Anweisung), Sachlich (Anweisung), Mit Emojis (Anzahl), dazu Eigene Modi und Modus je App (siehe [Die Modi](#4-die-modi)).

### Wörterbuch

- **Eigennamen:** Namen und Fachbegriffe, die genau so geschrieben werden sollen. **Ähnlich klingende Schreibweisen korrigieren** macht z. B. aus „Tec Two Text“ immer „Tec2Text“.
- **Ersetzungen:** für Begriffe, die man anders spricht als schreibt, z. B. „n acht n“ → „n8n“. Eine Ersetzung kann mehrere Zeilen haben, etwa eine Grußformel mit Namen.
- **Kopieren und Einfügen:** überträgt das ganze Wörterbuch als Text auf einen anderen Mac. Neue Ersetzungen zeigt Tec2Text vor dem Speichern an. Übernehmen Sie nur Einträge, die Sie kennen.
- **Füllwörter:** „Äh“ und „ähm“ entfernen.

## 9. Datenschutz: Was bleibt auf dem Mac?

| Was | Wo |
|---|---|
| Ihre Sprachaufnahme | immer nur auf diesem Mac |
| Spracherkennung | immer auf diesem Mac |
| Diktat (Wort für Wort) | immer auf diesem Mac |
| KI-Modi mit Apple Intelligence | auf diesem Mac |
| KI-Modi mit KI-Anbieter | der erkannte Text mit der Anweisung des Modus (und, wenn eingeschaltet, der Text rund um den Cursor) geht an den Anbieter, nie die Aufnahme. Aus dem Wörterbuch nennt die Anweisung nur Begriffe und kurze Ersetzungen, die in diesem Text vorkommen |
| Meetings | immer auf diesem Mac, nie an einen KI-Anbieter |
| Verlauf und Meetings | verschlüsselt auf diesem Mac; ohne Freigabe des Schlüsselbunds nur bis zum Beenden im Arbeitsspeicher |
| API-Key | im Schlüsselbund dieses Macs |

## 10. Probleme lösen

**Der Text wird nicht eingefügt, sondern landet in der Zwischenablage.**
Tec2Text fehlt die Freigabe „Bedienungshilfen“. Systemeinstellungen › Datenschutz & Sicherheit › Bedienungshilfen › Tec2Text einschalten. Tec2Text erkennt die Änderung nach wenigen Sekunden, ein Neustart ist nicht nötig. Steht Tec2Text dort schon auf „an“ (z. B. nach einem Update), unter Einstellungen › Allgemein › Berechtigungen **Freigabe zurücksetzen** und danach neu erlauben. Klappt auch das nicht: in den Bedienungshilfen Tec2Text markieren, mit „−“ entfernen und neu hinzufügen.

Erscheint Tec2Text nach dem Zurücksetzen nicht mehr in der Liste, fügen Sie es von Hand hinzu: in den Bedienungshilfen unten auf **+** klicken, `Programme › Tec2Text` wählen, **Öffnen**, dann den Schalter einschalten.

> **Nach Updates:** Ab Version 1.16.4-cm4 bleibt die Freigabe „Bedienungshilfen“ bei Updates erhalten. Beim ersten Start von 1.16.4-cm4 räumt Tec2Text den alten Eintrag einmal selbst auf, und macOS fragt noch ein letztes Mal – bitte erlauben.
>
> **Schlüsselbund-Abfrage nach einem Update:** Tec2Text zeigt zuerst den Hinweis „Tec2Text wurde aktualisiert“. Danach fragt macOS, ob Tec2Text seine gespeicherten Daten im Schlüsselbund verwenden darf (Ihren KI-Schlüssel und den Schlüssel für Verlauf und Meetings). Geben Sie Ihr Mac-Passwort ein und klicken Sie auf **„Immer erlauben“**, je nach Einstellung ein- oder zweimal. Bis zum nächsten Update fragt macOS dann nicht mehr. Mit nur „Erlauben“ fragt macOS bei jedem Start erneut.
>
> **Wenn Sie ablehnen:** Tec2Text speichert Verlauf und Meetings dann nicht und zeigt das im Menü an. Neue Texte und Meeting-Ergebnisse gehen beim Beenden verloren, die Aufnahme eines Meetings wird trotzdem nach der Auswertung gelöscht. Sichern Sie ein Meeting-Ergebnis vorher als Markdown-Datei. Beim nächsten Start fragt macOS erneut.

> **Ab macOS 27.3** heißt die Freigabe zum Einfügen anders. Tec2Text zeigt Ihnen die neuen Schritte. Reicht die Freigabe nicht, bleibt das Diktat in der Zwischenablage.

**„Für die Aufnahme braucht Tec2Text das Mikrofon“.**
Systemeinstellungen › Datenschutz & Sicherheit › Mikrofon › Tec2Text einschalten.

**„Mikrofon ist sehr leise eingestellt“ oder es fehlen Wörter.**
Im Menü **Lauter stellen** klicken oder Systemeinstellungen › Ton › Eingang lauter stellen. Bei zugeklapptem MacBook ein Headset oder externes Mikrofon anschließen.

**„In der Aufnahme war keine Sprache zu hören.“**
Prüfen Sie, ob das richtige Mikrofon gewählt ist (Einstellungen › Diktat › Aufnahme & Einfügen › Mikrofon).

**Diktat+, Sachlich oder Mit Emojis starten nicht.**
Diese Modi brauchen Apple Intelligence oder einen KI-Anbieter. Einstellungen › Modelle zeigt, was fehlt. Eine eigene Adresse muss dort freigegeben sein (**Adresse freigeben**). Bei „Der API-Key wurde abgelehnt“ den Key neu einfügen und **Verbindung testen**.

**fn + Shift funktioniert auf der externen Tastatur nicht.**
Externe Tastaturen melden die fn-Taste nicht. Verwenden Sie **Ctrl + Shift** oder legen Sie ein eigenes Kürzel fest.

**„Die Spracherkennung wird vorbereitet“ dauert lange.**
Nach einem macOS-Update bereitet macOS das Modell einmalig neu vor (einige Minuten). Bitte Tec2Text so lange nicht beenden.

**Tec2Text startet doppelt oder nicht automatisch.**
Einstellungen › Allgemein › Installation zeigt, ob Tec2Text im Programme-Ordner liegt und ob es weitere Kopien gibt. Behalten Sie nur eine Kopie im Programme-Ordner.

**Tec2Text beenden.**
Rechtsklick auf das Symbol in der Menüleiste › **Beenden**, oder im Menü unten **Beenden**.

## 11. Feedback senden

Einstellungen › Über › **Feedback senden** öffnet eine vorbereitete E-Mail an office@tec12.at. Bitte beschreiben Sie oberhalb der Linie, was passiert ist.

Unter der Linie hängt Tec2Text einen Diagnose-Block an (zwischen `--- TEC2TEXT-DIAGNOSE v1 ---` und `--- ENDE DIAGNOSE ---`): Version, macOS, Chip, Arbeitsspeicher, Apple-Intelligence-Status, KI-Anbieter und Modell, Freigaben und die letzten Fehlermeldungen mit Uhrzeit. **Diktate, Transkripte und API-Keys sind nie enthalten.** Sie sehen alles vor dem Senden und können den Block löschen.

## 12. Updates

**Tec2Text aktualisiert sich selbst.** Sie müssen nichts tun.

- Einmal am Tag sieht Tec2Text nach, ob es eine neue Version gibt, und lädt sie im Hintergrund.
- Eingerichtet wird sie, wenn Sie Ihren Mac mindestens fünf Minuten nicht benutzen und kein Diktat, Meeting oder Download läuft. Tec2Text startet dabei kurz neu. Im Menü steht so lange **„Update bereit“**. Mit **Jetzt** geht es sofort.
- **Neue Sprachmodelle** kommen mit neuen Versionen. Gibt es für Ihr Modell einen Nachfolger, lädt Tec2Text ihn im Hintergrund.
- Jedes Update ist von TecOneTwo digital unterschrieben. Veränderte oder fremde Dateien lehnt Tec2Text ab.
- Selbst nachsehen oder abschalten: Einstellungen › Allgemein › Über Tec2Text.

**Nach einem Update** kann macOS einmal nach Ihrem Mac-Passwort fragen, damit Tec2Text wieder auf Ihre gespeicherten Daten zugreifen darf. Tec2Text kündigt das vorher an. Klicken Sie auf **„Immer erlauben“**.

**Von einer Version vor 1.21.1-cm2:** Diese Versionen aktualisieren sich noch nicht selbst. Laden Sie Tec2Text einmal neu und ersetzen Sie die App im Ordner Programme. Ihre Einstellungen bleiben erhalten.

Bitte installieren Sie **nicht** Blitztext zusätzlich oder darüber. Beide Apps verwenden dieselben Einstellungen und stören sich gegenseitig.

Was sich geändert hat, steht im [Versionsverlauf](CHANGELOG.md).

## 13. Blitztext und Tec2Text

**[Blitztext](https://blitztext.de)** ist eine freie Diktier-App für den Mac, entwickelt und gepflegt von **Blackboat**. Spracherkennung, KI-Modi und Meetings stammen von dort. **Tec2Text** baut darauf auf: TecOneTwo übernimmt neue Blitztext-Versionen und ergänzt sie um das, was im Alltag gefehlt hat, besonders für Menschen, die sich nicht mit Technik beschäftigen möchten.

| Was Tec2Text ergänzt | Warum |
|---|---|
| Diktat mit **Ctrl + Shift** | Viele externe Tastaturen, etwa Logitech MX Keys, melden die fn-Taste nicht an den Mac. |
| **Texte in Sie-Form**, Erklärungen beim Darüberfahren | Einstellungen sollen ohne Vorwissen verständlich sein. |
| **Parakeet Ultra lädt beim ersten Start von selbst** | Sie können sofort loslegen und müssen keine Modelle vergleichen. |
| **Freigaben werden live erkannt** | Nach dem Erlauben geht es ohne Neustart weiter. |
| **Hinweis, wenn Apple Intelligence nur ausgeschaltet ist** | So nutzen Sie die kostenlosen KI-Modi, statt sie zu übersehen. |
| **Auswahl der KI-Modelle mit Erklärung** | Sie sehen Vorteile und Kosten, bevor Sie sich entscheiden. Abgekündigte Modelle ersetzt Tec2Text selbst. |
| **Updates in Arbeitspausen** | Ein Neustart soll nie mitten in ein Diktat platzen. |
| **Rechtsklick-Menü** mit Handbuch und Beenden | Häufige Wege sind kürzer. |
| **Feedback mit Fehlerdetails** | Fehler lassen sich schneller finden. Diktate sind nie enthalten. |
| **Dieses Handbuch** | Alles auf Deutsch an einem Ort. |

**Wo Blitztext im Vorteil ist:** Blitztext ist von Apple geprüft. Dort entfallen „Dennoch öffnen“ beim ersten Start und die Passwort-Abfrage nach Updates. Neue Funktionen erscheinen dort zuerst.

Tec2Text ist eine eigenständige App. Sie ist kein Produkt von Blackboat und wird von Blackboat weder betreut noch empfohlen. Bitte melden Sie Fehler in Tec2Text an TecOneTwo, nicht an Blackboat.

## 14. Lizenz

Tec2Text steht wie [Blitztext](https://github.com/cmagnussen/blitztext-app) unter der [MIT-Lizenz](LICENSE) (Copyright © 2026 Blitztext contributors). Die Lizenztexte aller verwendeten Komponenten und Sprachmodelle finden Sie in der App unter Einstellungen › Allgemein › Lizenzen und Hinweise sowie in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
