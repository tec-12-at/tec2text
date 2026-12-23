import Foundation
#if canImport(Darwin)
import Darwin
#endif

// [CM-CUSTOM F10] Fehlerdetails für „Feedback senden“.
// Merkt sich die letzten Fehlermeldungen, die die App angezeigt hat (Diktat, Audiodatei,
// Meeting, Test des KI-Anbieters), und hängt sie zusammen mit Geräte- und Einstellungsdaten
// als maschinenlesbaren Block an die Feedback-Mail. So lässt sich ein Bericht automatisch
// auswerten. Gespeichert wird nur der Meldungstext, nie ein Diktat, Transkript oder API-Key.
// Der Block steht in der Mail sichtbar unter der Linie und kann vor dem Senden gelöscht werden.
// Doku: docs/custom/CUSTOM_FEATURES.md › F10
enum CMDiagnostics {
    struct Entry: Codable, Equatable {
        let date: Date
        let area: String
        let message: String
    }

    static let startMarker = "--- TEC2TEXT-DIAGNOSE v1 ---"
    static let endMarker = "--- ENDE DIAGNOSE ---"

    private static let storageKey = "CMCustom.recentErrors"
    private static let limit = 15
    private static let maxMessageLength = 240

    /// Merkt sich eine angezeigte Fehlermeldung. Gleiche Meldung direkt hintereinander zählt einmal.
    static func record(_ area: String, _ message: String) {
        let clean = String(
            message.replacingOccurrences(of: "\n", with: " ")
                .trimmingCharacters(in: .whitespaces)
                .prefix(maxMessageLength)
        )
        guard !clean.isEmpty else { return }
        var list = entries
        if let first = list.first, first.area == area, first.message == clean,
           Date().timeIntervalSince(first.date) < 5 {
            return
        }
        list.insert(Entry(date: Date(), area: area, message: clean), at: 0)
        if list.count > limit { list.removeLast(list.count - limit) }
        if let data = try? JSONEncoder().encode(list) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    static var entries: [Entry] {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let list = try? JSONDecoder().decode([Entry].self, from: data) else { return [] }
        return list
    }

    static func clear() {
        UserDefaults.standard.removeObject(forKey: storageKey)
    }

    /// Der Block für die Feedback-Mail: eine Zeile pro Fakt, „Schlüssel: Wert“, damit ein
    /// Skript ihn ohne Raten lesen kann.
    static func reportLines() -> [String] {
        var lines = [startMarker]
        lines.append("Chip: \(chipName)")
        lines.append("Arbeitsspeicher: \(ProcessInfo.processInfo.physicalMemory / 1_073_741_824) GB")
        switch TextRewriter.localAvailability {
        case .available:
            lines.append("Apple Intelligence: verfügbar")
        case .unavailable(let reason):
            lines.append("Apple Intelligence: nicht verfügbar (\(reason))")
        }
        if let config = AIProviderStore.config {
            lines.append("KI-Anbieter: \(config.provider.rawValue), Modell \(config.model), Key \(AIProviderStore.isConfigured ? "hinterlegt" : "fehlt")")
        } else {
            lines.append("KI-Anbieter: keiner")
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "de_AT")
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        let list = entries
        if list.isEmpty {
            lines.append("Letzte Fehler: keine")
        } else {
            lines.append("Letzte Fehler (neueste zuerst):")
            lines += list.map { "- \(formatter.string(from: $0.date)) | \($0.area) | \($0.message)" }
        }
        lines.append(endMarker)
        return lines
    }

    private static var chipName: String {
        #if canImport(Darwin)
        var size = 0
        guard sysctlbyname("machdep.cpu.brand_string", nil, &size, nil, 0) == 0, size > 0 else { return "?" }
        var bytes = [CChar](repeating: 0, count: size)
        guard sysctlbyname("machdep.cpu.brand_string", &bytes, &size, nil, 0) == 0 else { return "?" }
        return String(cString: bytes)
        #else
        return "?"
        #endif
    }
}
