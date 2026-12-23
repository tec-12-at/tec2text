import Foundation

// [CM-CUSTOM F8] Was vor dem Einfügen aus einem Text entfernt wird. Ein Sprachmodell lässt sich
// durch fremden Text am Cursor oder einen fremden Server steuern; seine Antwort darf in einem
// Terminal (`CMTerminalTarget`) keinen Befehl auslösen.
// Alles läuft pro Unicode-Skalar: `replacingOccurrences` übersieht einen Tabulator, auf den ein
// kombinierendes Zeichen folgt.
enum CMPasteSafety {
    /// Ohne Steuerzeichen (C0, DEL, C1, also auch ESC). Zeilenumbruch und Tabulator bleiben,
    /// jede andere Art von Zeilenumbruch wird zu LF. Gilt für jeden Text und jedes Ziel.
    static func cleaned(_ text: String) -> String {
        var result = String.UnicodeScalarView()
        var afterCarriageReturn = false
        for scalar in text.unicodeScalars {
            switch scalar {
            case "\n":
                if !afterCarriageReturn { result.append("\n") }
            case "\r", "\u{0B}", "\u{0C}", "\u{85}":
                result.append("\n")
            case "\t":
                result.append(scalar)
            default:
                if scalar.properties.generalCategory != .control { result.append(scalar) }
            }
            afterCarriageReturn = scalar == "\r"
        }
        return String(result)
    }

    /// Für KI-Text in einem Terminal: `cleaned`, dazu Zeilenumbrüche und Tabulatoren als ein
    /// Leerzeichen. Ein Umbruch führt dort die Zeile aus, ein Tabulator startet die Ergänzung.
    static func oneLine(_ text: String) -> String {
        var result = String.UnicodeScalarView()
        // Ohne unsichtbare Zeichen: Der Befehl soll so aussehen, wie er ist.
        for scalar in DictionaryTransfer.withoutHiddenCharacters(cleaned(text)).unicodeScalars {
            switch scalar {
            case "\n", "\t", "\u{2028}", "\u{2029}":
                if result.last != " " { result.append(" ") }
            default:
                result.append(scalar)
            }
        }
        return String(result)
    }

    /// Ob das Ergebnis eines Modus von einem Sprachmodell stammt. Ein eigener Modus ohne
    /// Anweisung gibt das Diktat Wort für Wort zurück und hat dann kein `transcript`
    /// (`Workflow.transcript`).
    static func isModelText(_ mode: WorkflowType, transcript: String?) -> Bool {
        switch mode {
        case .tapTalk, .localTapTalk: return false
        case .textImprover, .dampfAblassen, .emojiText: return true
        case .custom: return transcript != nil
        }
    }
}
