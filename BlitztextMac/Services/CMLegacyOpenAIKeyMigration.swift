import AppKit
import Foundation
import Security

// [CM-CUSTOM F6] Eigene Erweiterung, nicht Teil von Upstream (cmagnussen/blitztext-app).
// Doku: docs/custom/CUSTOM_FEATURES.md
//
// Blitztext 1.5 hat den OpenAI-Key unter dem Keychain-Service
// "app.blitztext.preview.credentials" / Account "openAIAPIKey" gespeichert. Ab 1.11 liegen
// Anbieter-Keys im `APIKeyStore` ("app.blitztext.ai-provider" / Account "openAI"); Upstream
// übernimmt den alten Key nicht. Diese Migration kopiert ihn einmalig hinüber und fragt, ob
// OpenAI als Modell-Anbieter verbunden werden soll, sofern keiner eingestellt ist.
//
// - Der alte Keychain-Eintrag wird NICHT gelöscht (rückbaubar, nichts geht verloren).
// - Ein vorhandener neuer Key oder ein bereits gewählter Anbieter wird nie überschrieben.
// - Ohne ausdrückliche Zustimmung wird nichts verbunden: „kein Anbieter“ kann auch die bewusste
//   Wahl „Keiner, nur auf diesem Mac“ sein, und in 1.5 kann der „Sichere lokale Modus“ an
//   gewesen sein. Beides ist hier nicht von „nie gewählt“ zu unterscheiden.
// - Läuft nur einmal (UserDefaults-Flag), auch wenn kein alter Key gefunden wurde.
// - macOS fragt evtl. einmal nach Schlüsselbund-Zugriff, weil der alte Eintrag zur alten
//   App-Signatur gehört.
@MainActor
enum CMLegacyOpenAIKeyMigration {
    private static let doneFlag = "CMCustom.didMigrateLegacyOpenAIKey"
    private static let legacyService = "app.blitztext.preview.credentials"
    private static let legacyAccount = "openAIAPIKey"

    static func runIfNeeded(defaults: UserDefaults = .standard) {
        guard !defaults.bool(forKey: doneFlag) else { return }
        defer { defaults.set(true, forKey: doneFlag) }

        guard let legacyKey = loadLegacyKey() else { return }

        if APIKeyStore.key(for: .openAI) == nil {
            APIKeyStore.save(legacyKey, for: .openAI)
        }
        if AIProviderStore.config == nil, userAgreesToConnectOpenAI() {
            AIProviderStore.config = AIProviderConfig(provider: .openAI)
        }
    }

    /// Fragt, bevor Texte den Mac verlassen dürfen. „Nicht verbinden“ ist die Vorgabe (Return).
    private static func userAgreesToConnectOpenAI() -> Bool {
        let app = NSApplication.shared
        app.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.alertStyle = .informational
        alert.icon = app.applicationIconImage
        alert.messageText = "KI-Modi mit OpenAI verbinden?"
        alert.informativeText = """
        Auf diesem Mac ist ein OpenAI-API-Key aus einer früheren Version gespeichert. Wenn Sie OpenAI \
        verbinden, verlassen Texte diesen Mac: Der erkannte Text der KI-Modi (Diktat+, Sachlich, Mit Emojis \
        und Ihre eigenen Modi) geht an OpenAI, wenn Apple Intelligence ihn nicht übernimmt – samt dem Text \
        rund um den Cursor, falls Sie das eingeschaltet haben. Sprachaufnahmen und Meetings bleiben auf \
        diesem Mac. Es gelten die Bedingungen und Kosten von OpenAI.

        Ohne Verbindung geht kein Text an OpenAI. Sie können das jederzeit unter \
        Einstellungen › Modelle › KI-Anbieter ändern.
        """
        alert.addButton(withTitle: "Nicht verbinden")
        alert.addButton(withTitle: "Mit OpenAI verbinden")
        return alert.runModal() == .alertSecondButtonReturn
    }

    private static func loadLegacyKey() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: legacyService,
            kSecAttrAccount as String: legacyAccount,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data,
              let key = String(data: data, encoding: .utf8)?
                  .trimmingCharacters(in: .whitespacesAndNewlines),
              !key.isEmpty
        else { return nil }
        return key
    }
}
