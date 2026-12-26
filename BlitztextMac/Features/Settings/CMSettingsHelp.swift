import Foundation

// [CM-CUSTOM F9] Zusätzliche Tooltips für Einstellungen, die ohne Erklärung unklar waren.
// Texte freigegeben über die Tec12Text-Textfreigabe (docs/custom/texte/).
// Doku: docs/custom/CUSTOM_FEATURES.md › F9
enum CMSettingsHelp {
    /// Einstellungen › Modelle › KI-Modi (Auswahl „Zuerst auf diesem Mac“ / „Immer KI-Anbieter“).
    static let aiModes = "KI-Modi sind Diktat+, Sachlich, Mit Emojis und Ihre eigenen Modi. Dabei schreibt eine KI Ihr Diktat um. Hier legen Sie fest, welche KI das übernimmt: \u{201E}Zuerst auf diesem Mac\u{201C} nutzt Apple Intelligence und nur ersatzweise Ihren KI-Anbieter. \u{201E}Immer KI-Anbieter\u{201C} schickt den Text immer an den Anbieter \u{2013} oft bessere Ergebnisse, aber der Text verlässt den Mac."

    /// Einstellungen › Allgemein › So arbeitet … › Zeile „KI-Modi“.
    static let aiModesOverview = "Diese Modi lassen Ihr Diktat von einer KI umschreiben. Das reine Diktat (Wort für Wort) braucht keine KI."
}

// [CM-CUSTOM F11] Handbuch im Repo tec-12-at/tec12text (HANDBUCH.md).
// Solange das Repo privat ist, öffnet der Link nur für angemeldete Mitglieder.
enum CMManual {
    static let url = URL(string: "https://github.com/tec-12-at/tec12text/blob/main/HANDBUCH.md")!
    static let help = "Öffnet das Handbuch mit Anleitung, Einstellungen und Hilfe bei Problemen im Browser."
}
