import AppKit
import ServiceManagement

// [CM-CUSTOM F7] Umzug von Tec2Text zu Tec12Text bei bestehenden Nutzern (seit 1.21.1-cm7).
//
// Sparkle behält beim Update den alten Dateinamen, die neue Version hieße im Ordner „Programme“
// also weiter Tec2Text.app. Deshalb benennt sich die App beim ersten Start selbst um und startet
// einmal neu. Klappt das nicht (z. B. fehlende Rechte), läuft sie unter dem alten Namen weiter.
// Danach erscheint einmal der Hinweis auf den neuen Namen. Liegt noch eine alte Tec2Text.app
// daneben (gleiche Bundle-ID), bietet die App an, sie in den Papierkorb zu legen.
// Läuft vor CMKeychainUpdateNotice und AppState (AppDelegate). Doku: CUSTOM_FEATURES.md › F7
@MainActor
enum CMAppRename {
    private static let noticeKey = "CMCustom.renameNoticeDone"
    private static let loginItemKey = "CMCustom.renameRestoreLoginItem"
    /// Setzt jede fest signierte Version beim ersten Start (CMStableSigningMigration).
    private static let existingUserKey = "CMCustom.didResetPermissionsForStableSigning"

    @discardableResult
    static func runIfNeeded() -> Bool {
        #if DEBUG
        if AppState.isToolRun { return false }
        #endif
        let plan = CMAppRenamePlan.decide(
            bundleURL: Bundle.main.bundleURL,
            build: build(of: Bundle.main) ?? "0",
            applicationFolders: [
                BlitztextInstallLocationService.systemApplicationsDirectoryURL,
                BlitztextInstallLocationService.userApplicationsDirectoryURL,
            ],
            buildOfCopy: buildOfCopy(at:)
        )
        switch plan {
        case .rename(let target):
            let startsAtLogin = SMAppService.mainApp.status == .enabled
            do {
                try FileManager.default.moveItem(at: Bundle.main.bundleURL, to: target)
                UserDefaults.standard.set(startsAtLogin, forKey: loginItemKey)
                relaunch(target)
            } catch {
                NSLog("Tec12Text: Umbenennen nicht möglich: \(error.localizedDescription)")
            }
        case .switchTo(let other):
            relaunch(other)
        case .none, .offerTrash:
            break
        }

        restoreLoginItem()
        showNoticeOnce()
        if case .offerTrash(let old) = plan { offerTrash(old) }
        return true
    }

    // MARK: - Schritte

    /// Der Anmeldestart hängt am Dateipfad. War er an und ist nach dem Umbenennen weg, neu setzen.
    private static func restoreLoginItem() {
        let defaults = UserDefaults.standard
        guard defaults.bool(forKey: loginItemKey) else { return }
        defaults.removeObject(forKey: loginItemKey)
        if SMAppService.mainApp.status != .enabled { try? SMAppService.mainApp.register() }
    }

    private static func showNoticeOnce() {
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: noticeKey) else { return }
        defaults.set(true, forKey: noticeKey)
        guard defaults.bool(forKey: existingUserKey) else { return } // Neuinstallation
        _ = alert(
            title: text("Tec2Text heißt jetzt Tec12Text", "Tec2Text is now called Tec12Text"),
            message: text("Ihre Einstellungen bleiben erhalten.", "Your settings are kept."),
            buttons: [text("Weiter", "Continue")]
        )
    }

    private static func offerTrash(_ old: URL) {
        let answer = alert(
            title: text("Alte Version in den Papierkorb legen?", "Move the old version to the Trash?"),
            message: text(
                "Tec2Text heißt jetzt Tec12Text. Die alte App „Tec2Text“ liegt noch im Ordner „Programme“ und wird nicht mehr gebraucht. Ihre Einstellungen bleiben erhalten.",
                "Tec2Text is now called Tec12Text. The old app “Tec2Text” is still in the Applications folder and is no longer needed. Your settings are kept."
            ),
            buttons: [text("In den Papierkorb legen", "Move to Trash"), text("Später", "Later")]
        )
        guard answer == .alertFirstButtonReturn else { return }
        // Läuft die alte Version noch, zuerst normal beenden. Lehnt sie ab, bleibt sie liegen.
        let oldPath = old.standardizedFileURL.path
        let running = NSRunningApplication.runningApplications(withBundleIdentifier: Bundle.main.bundleIdentifier ?? "")
            .filter { $0.bundleURL?.standardizedFileURL.path == oldPath }
        running.forEach { $0.terminate() }
        let deadline = Date().addingTimeInterval(5)
        while running.contains(where: { !$0.isTerminated }), Date() < deadline {
            RunLoop.current.run(until: Date().addingTimeInterval(0.1))
        }
        guard running.allSatisfy(\.isTerminated) else { return }
        do {
            try FileManager.default.trashItem(at: old, resultingItemURL: nil)
        } catch {
            NSLog("Tec12Text: Alte Version nicht verschoben: \(error.localizedDescription)")
        }
    }

    // MARK: - Hilfen

    /// Startet die andere App, sobald diese beendet ist (gleiche Bundle-ID, nie zwei zugleich).
    private static func relaunch(_ app: URL) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = [
            "-c", "while /bin/kill -0 \"$1\" 2>/dev/null; do /bin/sleep 0.2; done; /usr/bin/open \"$2\"",
            "sh", String(ProcessInfo.processInfo.processIdentifier), app.path,
        ]
        do {
            try process.run()
            exit(0)
        } catch {
            NSLog("Tec12Text: Neustart nicht möglich: \(error.localizedDescription)")
        }
    }

    private static func build(of bundle: Bundle) -> String? {
        bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String
    }

    /// Build-Nummer, aber nur, wenn dort wirklich diese App liegt (gleiche Bundle-ID).
    private static func buildOfCopy(at url: URL) -> String? {
        guard let info = NSDictionary(contentsOf: url.appendingPathComponent("Contents/Info.plist")),
              info["CFBundleIdentifier"] as? String == Bundle.main.bundleIdentifier else { return nil }
        return info["CFBundleVersion"] as? String
    }

    private static func alert(title: String, message: String, buttons: [String]) -> NSApplication.ModalResponse {
        let app = NSApplication.shared
        app.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.alertStyle = .informational
        alert.icon = app.applicationIconImage
        alert.messageText = title
        alert.informativeText = message
        buttons.forEach { alert.addButton(withTitle: $0) }
        return alert.runModal()
    }

    /// Die Sprache der Oberfläche steht erst mit AppState fest, deshalb hier direkt gelesen.
    private static func text(_ german: String, _ english: String) -> String {
        UserDefaults.standard.string(forKey: UILanguagePreference.key) == UILanguage.english.rawValue ? english : german
    }
}
