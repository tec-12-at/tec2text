# Oberflächentexte (F9)

Ziel: verständliche, einheitliche Texte für Tec12Text in Sie-Form (TecOneTwo-CI).

## So funktioniert es seit Blitztext 1.21

Blitztext ist zweisprachig (Deutsch/Englisch). Alle Texte stehen im Katalog `BlitztextMac/Resources/Localizable.xcstrings`. Der deutsche Originaltext ist der **Schlüssel** und steht so im Swift-Code. `scripts/cm-texts.py` trägt beim Build in der Arbeitskopie unseren Text als **deutschen Wert** ein. Der Code bleibt unverändert, die englische Übersetzung funktioniert weiter.

Quelle ist allein `freigegeben.json`:

| Feld | Bedeutung |
|---|---|
| `texte` | `key` = Originaltext, `de` = Tec12Text-Text, `en` = nur wenn das Englische abweicht, `status` = `ok` (vom Benutzer freigegeben) oder `neu` (noch nicht freigegeben) |
| `zusatz` | eigene Texte und Modusnamen, die Blitztext nicht kennt |
| `infoplist` | Texte der macOS-Abfragen (Mikrofon, Ton des Macs) |

Platzhalter (`%@`, `%lld`, `%%`) müssen erhalten bleiben. Ändert sich ihre Reihenfolge, nummerieren: `%2$@`.

## Nach einem Blitztext-Update

1. `./build.sh` starten. `cm-texts.py` nennt geänderte Schlüssel und neue Texte in Du-Form.
2. Einträge in `freigegeben.json` nachziehen, `status` auf `neu` setzen.
3. Dem Benutzer die neuen Texte zeigen. Nach der Freigabe `status` auf `ok`.

Texte ohne Du-Form meldet das Skript nicht. Sie erscheinen im Original, „Blitztext“ wird automatisch zu „Tec12Text“.
