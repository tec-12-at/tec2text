import CryptoKit
import Foundation

// [CM-CUSTOM F8] Freigabe der „Eigenen Adresse“ eines KI-Anbieters. Die Anbieter-Einstellung liegt
// in den UserDefaults, die jedes Programm des Benutzers ändern kann. Texte und API-Key gehen
// deshalb erst an eine Adresse, die der Benutzer in den Einstellungen freigegeben hat.
// Die Freigabe ist ein Prüfwert (HMAC) über genau diese Adresse. Berechnen kann ihn nur, wer den
// Datei-Schlüssel der App aus dem Schlüsselbund lesen darf (`KeychainService`). Ein eigener
// Schlüsselbund-Eintrag wäre hier schlechter: Ihn könnte auch ein anderes Programm anlegen, und
// macOS würde nach jedem Update ein weiteres Mal fragen.
enum CMProviderApproval {
    static let defaultsKey = "CMCustom.approvedProviderAddress"

    /// Feste Anbieter haben immer ihre eigene Adresse (`AIProviderConfig.address`).
    static func allows(
        _ config: AIProviderConfig,
        defaults: UserDefaults = .standard,
        code: (Data) -> Data? = code
    ) -> Bool {
        guard config.provider == .custom else { return true }
        // Zuerst der gespeicherte Wert: Ohne Freigabe wird der Schlüsselbund nicht gefragt.
        guard !config.address.isEmpty, let stored = defaults.data(forKey: defaultsKey),
              let expected = code(message(config)) else { return false }
        return stored == expected
    }

    /// Nur für den Knopf in den Einstellungen. False, wenn der Schlüsselbund den Schlüssel nicht gibt.
    static func approve(
        _ config: AIProviderConfig,
        defaults: UserDefaults = .standard,
        code: (Data) -> Data? = code
    ) -> Bool {
        guard config.provider == .custom, !config.address.isEmpty, let value = code(message(config)) else { return false }
        defaults.set(value, forKey: defaultsKey)
        return true
    }

    /// Bei jeder Änderung von Anbieter oder Adresse in den Einstellungen.
    static func revoke(defaults: UserDefaults = .standard) {
        defaults.removeObject(forKey: defaultsKey)
    }

    private static func message(_ config: AIProviderConfig) -> Data {
        Data((config.provider.rawValue + "\n" + config.address).utf8)
    }

    static func code(_ message: Data) -> Data? {
        KeychainService.authenticationCode(for: message, purpose: "provider-address")
    }
}
