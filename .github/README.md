<!-- [CM-CUSTOM F11] Startseite des Repos. Grafiken: ./scripts/cm-readme-bilder.sh -->
<p align="center">
  <img src="../docs/custom/branding/github/kopf.png" alt="Tec12Text: Sprechen statt tippen. Zwei Tasten halten und reden, Ihr Mac schreibt den Text dorthin, wo Ihr Cursor steht.">
</p>

<p align="center">
  <a href="https://github.com/tec-12-at/tec12text/releases/latest/download/Tec12Text.dmg"><img src="../docs/custom/branding/github/knopf.png" width="345" alt="Tec12Text herunterladen"></a>
</p>

<p align="center">
  Kostenlos. Ohne Konto. Ohne API-Key. Ihre Sprachaufnahme bleibt auf Ihrem Mac.<br>
  Für Macs mit macOS 14 oder neuer.
</p>

Tec12Text ist die erweiterte Fassung von **[Blitztext](https://blitztext.de)**, der freien Diktier-App von **Blackboat**, angepasst von [TecOneTwo](https://www.tec12.at). [Mehr dazu weiter unten.](#blitztext-von-blackboat-die-grundlage)

## Zum ersten Mal auf GitHub?

GitHub ist eine Seite, auf der Programme samt Bauplan veröffentlicht werden. Sie brauchen hier kein Konto und müssen nichts über Programmierung wissen. Die Dateiliste und den grünen Knopf „Code“ können Sie ignorieren. **Für Sie zählt nur der Knopf „Tec12Text herunterladen“ hier oben.**

## So installieren Sie Tec12Text

Das dauert ein paar Minuten und ist nur einmal nötig.

### 1. Herunterladen und öffnen

Klicken Sie auf **[Tec12Text herunterladen](https://github.com/tec-12-at/tec12text/releases/latest/download/Tec12Text.dmg)**. Öffnen Sie danach den Ordner **Downloads** und doppelklicken Sie auf **Tec12Text.dmg**.

<img src="../docs/custom/branding/github/schritt-1.png" width="560" alt="Der Ordner Downloads mit der Datei Tec12Text.dmg">

### 2. In den Ordner „Programme“ ziehen

Es öffnet sich ein Fenster. Ziehen Sie dort das Symbol **Tec12Text** auf den Ordner **Programme**.

<img src="../docs/custom/branding/github/schritt-2.png" width="560" alt="Das Symbol Tec12Text wird auf den Ordner Programme gezogen">

### 3. Beim ersten Start einmal erlauben

Öffnen Sie den Ordner **Programme** und doppelklicken Sie auf **Tec12Text**. Ihr Mac meldet, dass er die App nicht überprüfen konnte. Klicken Sie auf **Fertig**, nicht auf „In den Papierkorb legen“.

Öffnen Sie dann **Systemeinstellungen › Datenschutz & Sicherheit**, scrollen Sie ganz nach unten und klicken Sie auf **Dennoch öffnen**. Bestätigen Sie mit Ihrem Mac-Passwort.

<img src="../docs/custom/branding/github/schritt-3.png" width="560" alt="Systemeinstellungen, Datenschutz und Sicherheit, Knopf Dennoch öffnen">

<details>
<summary><b>Warum warnt mein Mac?</b></summary>
<br>

Apple prüft Apps nur vorab, wenn der Anbieter ein kostenpflichtiges Entwicklerkonto bei Apple hat. Für Tec12Text gibt es das derzeit nicht, deshalb kennt Ihr Mac die App noch nicht. Laden Sie Tec12Text nur von dieser Seite. Der gesamte Bauplan der App ist hier öffentlich einsehbar. Apple beschreibt den Weg selbst: [Apps auf dem Mac sicher öffnen](https://support.apple.com/de-de/102445).
</details>

### 4. Dem Assistenten folgen

Tec12Text begleitet Sie durch drei Schritte: Mikrofon erlauben, Einfügen erlauben, Spracherkennung laden (einmalig ca. 630 MB). Danach klappt das Diktieren auch ohne Internet.

<img src="../docs/custom/branding/github/schritt-4.png" width="560" alt="Einrichtungs-Assistent von Tec12Text mit drei Schritten">

### Fertig. Probieren Sie es aus

1. Klicken Sie in ein Textfeld, zum Beispiel in eine neue E-Mail.
2. Halten Sie **fn** und **Shift** gedrückt und sprechen Sie. Auf Tastaturen ohne fn-Taste nehmen Sie **Ctrl** und **Shift**.
3. Lassen Sie los. Der Text steht da.

Sie finden Tec12Text oben rechts in der Menüleiste, nicht im Dock. Alles Weitere steht im **[Handbuch](../HANDBUCH.md)**.

## So sieht es aus

<img src="../docs/custom/branding/github/ansichten.png" alt="Links das Menü von Tec12Text zum Diktieren, rechts ein ausgewertetes Meeting mit Zusammenfassung, Entscheidungen und To-dos">

- **Diktieren** in jeder App, Wort für Wort.
- **Umformulieren lassen:** flüssiger, sachlicher, mit Emojis oder nach Ihrer eigenen Anweisung.
- **Meetings** mitschreiben und zusammenfassen, mit Personen und To-dos.
- **Audiodateien** in Text umwandeln, etwa Sprachnachrichten.

## Häufige Fragen

**Was kostet Tec12Text?**
Nichts. Auch die Spracherkennung ist kostenlos. Sie laden nur einmal das Sprachmodell, das Sie verwenden.

**Brauche ich einen API-Key oder ein KI-Abo?**
Nein. Diktat, Audiodateien und Meeting-Mitschriften funktionieren ohne. Für das Umformulieren nutzt Tec12Text Apple Intelligence, ebenfalls kostenlos (Mac mit Apple-Chip, macOS 26 oder neuer). Nur wenn Sie dafür lieber einen eigenen KI-Anbieter wie OpenAI verwenden, brauchen Sie dessen API-Key und zahlen direkt dort.

**Welches Sprachmodell soll ich nehmen?**
**Parakeet Ultra.** Es ist voreingestellt, schnell und auf Deutsch sehr genau. Whisper brauchen Sie nur für Sprachen außerhalb Europas. [Vergleich im Handbuch](../HANDBUCH.md#kosten-und-modelle)

**Muss ich Updates selbst installieren?**
Nein. Tec12Text sucht täglich nach neuen Versionen und richtet sie ein, wenn Sie Ihren Mac gerade nicht benutzen. Neue Sprachmodelle kommen auf demselben Weg.

**Wohin geht meine Stimme?**
Nirgendwohin. Die Aufnahme wird auf Ihrem Mac in Text umgewandelt. [Datenschutz im Detail](../HANDBUCH.md#9-datenschutz-was-bleibt-auf-dem-mac)

**Läuft Tec12Text auf Windows, iPhone oder iPad?**
Nein, nur auf dem Mac.

**Es klappt etwas nicht.**
Schauen Sie ins Handbuch unter [Probleme lösen](../HANDBUCH.md#10-probleme-lösen) oder schreiben Sie uns in der App über **Einstellungen › Allgemein › Feedback senden**.

## Blitztext von Blackboat, die Grundlage

Tec12Text gäbe es ohne **Blitztext** nicht. [Blitztext](https://blitztext.de) ist eine freie Diktier-App für den Mac, entwickelt und gepflegt von **Blackboat**. Spracherkennung, KI-Modi und Meetings stammen von dort. TecOneTwo übernimmt neue Blitztext-Versionen und ergänzt, was im Alltag gefehlt hat. Danke an Blackboat und alle, die an Blitztext mitarbeiten.

Tec12Text ist eine eigenständige App. Sie ist kein Produkt von Blackboat und wird von Blackboat nicht betreut. Das Original finden Sie auf [blitztext.de](https://blitztext.de) und [GitHub](https://github.com/cmagnussen/blitztext-app).

### Was Tec12Text ergänzt und warum

| Ergänzung | Warum das hilft |
|---|---|
| **Ctrl + Shift** startet das Diktat | Viele externe Tastaturen haben keine fn-Taste, die der Mac erkennt. |
| **Texte in Sie-Form mit Erklärungen** | Jede Einstellung sagt in einfachen Worten, was sie tut. |
| **Empfohlene Spracherkennung lädt von selbst** | Niemand muss Modelle vergleichen, um anzufangen. |
| **Freigaben werden sofort erkannt** | Sie müssen die App nach dem Erlauben nicht neu starten. |
| **Hinweis bei ausgeschalteter Apple Intelligence** | So nutzen Sie die kostenlosen KI-Modi, statt sie zu übersehen. |
| **Erklärte Auswahl der KI-Modelle** | Sie sehen, welches Modell günstig ist und welches gründlich. |
| **Updates richten sich in Pausen ein** | Nichts unterbricht Ihr Diktat oder Meeting. |
| **Deutsches Handbuch, direkt aus der App** | Hilfe ist einen Klick entfernt. |
| **Feedback mit Fehlerdetails** | Wir finden Fehler schneller. Ihre Texte sind nie dabei. |

---

<details>
<summary><b>Für Entwicklerinnen und Entwickler</b></summary>
<br>

Alle Ergänzungen (F1–F15) mit technischen Details: [CUSTOM_FEATURES.md](../docs/custom/CUSTOM_FEATURES.md). Versionen: [CHANGELOG.md](../CHANGELOG.md), [Releases](https://github.com/tec-12-at/tec12text/releases). Sicherheit: [SECURITY_AUDIT.md](../docs/custom/SECURITY_AUDIT.md).

Voraussetzungen: macOS 14+, Xcode mit Metal Toolchain, [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
./build.sh            # baut Tec12Text.app (Apple-Chip und Intel)
./build.sh --install  # baut und legt die App in /Applications
```

`build.sh` setzt Branding und Texte auf einer Arbeitskopie ein. Der Blitztext-Code im Repo bleibt fast unverändert, damit sich neue Versionen übernehmen lassen: [UPDATE_WORKFLOW.md](../docs/custom/UPDATE_WORKFLOW.md).
</details>

**Lizenz:** [MIT](../LICENSE), wie Blitztext (© 2026 Blitztext contributors). Verwendete Komponenten und Sprachmodelle: [THIRD_PARTY_NOTICES.md](../THIRD_PARTY_NOTICES.md). „Blitztext“ ist der Name des Original-Projekts: [TRADEMARKS.md](../TRADEMARKS.md).
