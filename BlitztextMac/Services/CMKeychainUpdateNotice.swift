import AppKit
import Security

// [CM-CUSTOM F12] Verständlicher Hinweis, bevor macOS nach einem Update nach dem Schlüsselbund fragt.
//
// Ohne Apple-Team-ID bindet macOS Schlüsselbund-Einträge an den Fingerabdruck eines Builds.
// Nach jedem Update fragt macOS deshalb einmal, ob Tec12Text auf seine Einträge zugreifen darf
// (KI-Schlüssel „app.blitztext.ai-provider“, Schlüssel für Verlauf und Meetings
// „app.blitztext.file-key“). Ohne Erklärung wirkt das verdächtig.
//
// Ablauf: Tec12Text fragt die Einträge zuerst still ab (Dialoge abgeschaltet). Würde macOS
// nachfragen, erscheint vorher dieser Hinweis; danach folgt die macOS-Abfrage wie gewohnt.
// Ist alles erlaubt, erscheint nichts. Läuft vor dem Aufbau des App-Zustands (AppDelegate),
// weil dieser den Schlüsselbund schon liest.
// Mit einer Apple Developer ID (Team-ID) entfiele die Abfrage ganz.
// Doku: docs/custom/CUSTOM_FEATURES.md › F12
@MainActor
enum CMKeychainUpdateNotice {
    static let services = ["app.blitztext.ai-provider", "app.blitztext.file-key"]

    @discardableResult
    static func presentIfNeeded() -> Bool {
        #if DEBUG
        if AppState.isToolRun { return false }
        #endif
        guard services.contains(where: needsPermission(service:)) else { return false }

        let app = NSApplication.shared
        app.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.alertStyle = .informational
        alert.icon = app.applicationIconImage
        alert.messageText = "Tec12Text wurde aktualisiert"
        alert.informativeText = """
        Gleich fragt macOS einmal, ob Tec12Text seine gespeicherten Daten im Schlüsselbund verwenden darf: \
        Ihren KI-Schlüssel und den Schlüssel für Verlauf und Meetings. Das ist nach einem Update normal.

        Bitte geben Sie Ihr Mac-Passwort ein und klicken Sie auf „Immer erlauben“ – \
        je nach Einstellung ein- oder zweimal. Bis zum nächsten Update fragt macOS dann nicht mehr.
        """
        alert.addButton(withTitle: "Weiter")
        alert.runModal()
        return true
    }

    /// True, wenn macOS für diesen Eintrag einen Dialog zeigen würde.
    nonisolated static func needsPermission(service: String) -> Bool {
        var previous = DarwinBoolean(true)
        let known = SecKeychainGetUserInteractionAllowed(&previous) == errSecSuccess
        SecKeychainSetUserInteractionAllowed(false)
        defer { SecKeychainSetUserInteractionAllowed(known ? previous.boolValue : true) }

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecMatchLimit as String: kSecMatchLimitOne,
            kSecReturnData as String: true,
            kSecUseAuthenticationUI as String: kSecUseAuthenticationUIFail,
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        return status == errSecInteractionNotAllowed || status == errSecAuthFailed
    }
}
