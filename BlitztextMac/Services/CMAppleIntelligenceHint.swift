import AppKit
import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

// [CM-CUSTOM F14] Hinweis, wenn Apple Intelligence nur ausgeschaltet ist.
//
// Kann der Mac Apple Intelligence (Apple-Chip, macOS 26+), ist sie aber in den
// Systemeinstellungen aus, laufen die KI-Modi still über den KI-Anbieter (OpenAI) – obwohl sie
// auf dem Mac laufen könnten, privater und ohne Kosten. Tec12Text weist einmal darauf hin und
// öffnet auf Wunsch die passende Seite der Systemeinstellungen. Bei Macs, die Apple
// Intelligence nicht können (Intel, älteres macOS), erscheint nichts.
// Doku: docs/custom/CUSTOM_FEATURES.md › F14
@MainActor
enum CMAppleIntelligenceHint {
    private static let shownKey = "CMCustom.appleIntelligenceHintShown"

    static func runIfNeeded(appState: AppState) {
        #if DEBUG
        if AppState.isToolRun { return }
        #endif
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: shownKey),
              appState.appSettings.hasSeenOnboarding,
              isEligibleButTurnedOff else { return }
        defaults.set(true, forKey: shownKey)

        let app = NSApplication.shared
        app.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.alertStyle = .informational
        alert.icon = app.applicationIconImage
        alert.messageText = "Apple Intelligence ist ausgeschaltet"
        let fallback = AIProviderStore.isConfigured
            ? "Bis dahin übernimmt Ihr KI-Anbieter diese Modi."
            : "Bis dahin funktionieren diese Modi nicht, weil auch kein KI-Anbieter eingerichtet ist."
        alert.informativeText = """
        Ihr Mac kann Apple Intelligence nutzen. Ist sie eingeschaltet, laufen Diktat+, Sachlich, \
        Mit Emojis und Ihre eigenen Modi direkt auf diesem Mac – privater und ohne Kosten. \(fallback)

        Einschalten: Systemeinstellungen › Apple Intelligence & Siri.
        """
        alert.addButton(withTitle: "Systemeinstellungen öffnen")
        alert.addButton(withTitle: "Später")
        if alert.runModal() == .alertFirstButtonReturn {
            openSettings()
        }
    }

    /// Mac und macOS können Apple Intelligence, sie ist aber ausgeschaltet.
    static var isEligibleButTurnedOff: Bool {
        #if canImport(FoundationModels)
        if #available(macOS 26.0, *) {
            if case .unavailable(.appleIntelligenceNotEnabled) = SystemLanguageModel.default.availability {
                return true
            }
        }
        #endif
        return false
    }

    private static func openSettings() {
        let candidates = [
            "x-apple.systempreferences:com.apple.Siri-Settings.extension",
            "x-apple.systempreferences:",
        ]
        for string in candidates {
            if let url = URL(string: string), NSWorkspace.shared.open(url) { return }
        }
    }
}
