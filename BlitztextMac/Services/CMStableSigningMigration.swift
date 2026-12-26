import Foundation
import Security

// [CM-CUSTOM F12] Einmaliger Wechsel von ad-hoc auf die feste Signatur.
//
// Ältere Tec12Text-Versionen waren ad-hoc signiert. Ihr Eintrag in Systemeinstellungen ›
// Bedienungshilfen passt nicht zur fest signierten Version – er kann „an“ zeigen und trotzdem
// nicht gelten, und Umschalten hilft nicht. Damit Nutzer das nicht selbst lösen müssen, räumt
// die erste fest signierte Version beim Start einmal auf: alten Eintrag zurücksetzen (nur für
// diese App) und die macOS-Abfrage zeigen. Danach bleibt die Freigabe über alle Updates erhalten.
// Nur für bestehende Nutzer; bei einer Neuinstallation führt der Einrichtungs-Assistent.
// Der Verlauf steht in „CMCustom.stableSigningStatus“ (und im Diagnose-Block, F10).
// Doku: docs/custom/CUSTOM_FEATURES.md › F12
@MainActor
enum CMStableSigningMigration {
    private static let flagKey = "CMCustom.didResetPermissionsForStableSigning"
    private static let statusKey = "CMCustom.stableSigningStatus"

    static func runIfNeeded(appState: AppState) {
        #if DEBUG
        // Bild-Export (-BlitztextSnapshotDir) darf nie echte Freigaben anfassen.
        if MacSnapshots.folder != nil { return }
        #endif
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: flagKey) else { return }
        // Ad-hoc-Builds (CM_SIGNING=0) lassen den Merker offen, damit der Wechsel später greift.
        guard isSignedWithCertificate else {
            note("übersprungen: App ist nicht mit Zertifikat signiert")
            return
        }
        defaults.set(true, forKey: flagKey)
        guard appState.appSettings.hasSeenOnboarding else {
            note("übersprungen: Neuinstallation, der Einrichtungs-Assistent fragt")
            return
        }
        guard !AccessibilityPermissionService.currentStatus() else {
            note("nicht nötig: Bedienungshilfen bereits erlaubt")
            return
        }
        note("alter Bedienungshilfen-Eintrag wird zurückgesetzt, macOS fragt neu")
        Task { @MainActor in
            let reset = await AccessibilityPermissionService.resetPermission()
            note(reset ? "zurückgesetzt, Abfrage gezeigt" : "Zurücksetzen fehlgeschlagen, Abfrage gezeigt")
            appState.requestAccessibilityPermission()
        }
    }

    private static func note(_ text: String) {
        let stamp = ISO8601DateFormatter().string(from: Date())
        UserDefaults.standard.set("\(stamp) \(text)", forKey: statusKey)
    }

    /// True, wenn diese App mit einem Zertifikat signiert ist (nicht ad-hoc).
    static var isSignedWithCertificate: Bool {
        var code: SecCode?
        guard SecCodeCopySelf([], &code) == errSecSuccess, let code else { return false }
        var staticCode: SecStaticCode?
        guard SecCodeCopyStaticCode(code, [], &staticCode) == errSecSuccess, let staticCode else { return false }
        var info: CFDictionary?
        guard SecCodeCopySigningInformation(staticCode, SecCSFlags(rawValue: kSecCSSigningInformation), &info) == errSecSuccess,
              let dict = info as? [String: Any],
              let certificates = dict[kSecCodeInfoCertificates as String] as? [SecCertificate] else { return false }
        return !certificates.isEmpty
    }
}
