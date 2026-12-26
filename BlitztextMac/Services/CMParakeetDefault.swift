import AppKit
import Foundation

// [CM-CUSTOM F13] Parakeet als Standard-Spracherkennung, beim ersten Start nachgeladen.
//
// Parakeet Ultra ist auf Deutsch genauer und vielfach schneller als Whisper und wird für
// Meetings gebraucht (Wort-Zeitpunkte für die Zuordnung zu Personen). Installationen über die
// Installer-DMG oder ältere Versionen haben aber oft nur Whisper. Deshalb lädt Tec12Text
// Parakeet beim ersten Start einmal im Hintergrund nach (ca. 630 MB, kostenlos, CC BY 4.0),
// sagt das vorher in einem Hinweis und stellt nach dem Download automatisch auf Parakeet um.
// Whisper bleibt installiert und lässt sich unter Einstellungen › Modelle wieder wählen
// (z. B. für Sprachen außerhalb Europas).
// Neuinstallationen ohne Installer laden Parakeet schon im Einrichtungs-Assistenten.
// Ohne Internet: kein Fehlerdialog, nächster Versuch beim nächsten Start.
// Doku: docs/custom/CUSTOM_FEATURES.md › F13
@MainActor
enum CMParakeetDefault {
    private static let doneKey = "CMCustom.parakeetIsDefault"
    private static let infoShownKey = "CMCustom.parakeetInfoShown"

    static func runIfNeeded(appState: AppState) {
        #if DEBUG
        if AppState.isToolRun { return }
        #endif
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: doneKey),
              appState.appSettings.hasSeenOnboarding else { return }

        if ParakeetTranscriber.isInstalled {
            activate(appState: appState)
            return
        }
        guard !appState.isDownloadingLocalModel else { return }

        if !defaults.bool(forKey: infoShownKey) {
            defaults.set(true, forKey: infoShownKey)
            showInfo()
        }

        let modelName = ParakeetTranscriber.modelName
        appState.localModelDownloadProgress = 0
        appState.localModelDownloadStatusText = "Parakeet wird geladen …"
        appState.localModelDownloadErrorText = nil
        Task { @MainActor in
            do {
                _ = try await LocalTranscriptionService.shared.downloadAndInstall(modelName: modelName) { progress in
                    Task { @MainActor in
                        let value = min(max(progress, 0), 1)
                        appState.localModelDownloadProgress = value
                        appState.localModelDownloadStatusText = "Parakeet wird geladen: \(Int(value * 100)) %"
                    }
                }
                appState.localModelDownloadProgress = nil
                activate(appState: appState)
            } catch {
                appState.localModelDownloadProgress = nil
                appState.localModelDownloadStatusText = nil
                CMDiagnostics.record("Parakeet-Download", error.localizedDescription) // F10
            }
        }
    }

    private static func activate(appState: AppState) {
        let modelName = ParakeetTranscriber.modelName
        appState.appSettings.selectedLocalTranscriptionModelName = modelName
        UserDefaults.standard.set(true, forKey: doneKey)
        appState.localModelDownloadStatusText = "\(ParakeetTranscriber.displayName) ist installiert und jetzt Ihre Spracherkennung."
        Task { try? await LocalTranscriptionService.shared.prepare(modelName: modelName) }
    }

    private static func showInfo() {
        let app = NSApplication.shared
        app.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.alertStyle = .informational
        alert.icon = app.applicationIconImage
        alert.messageText = "Neue Spracherkennung wird eingerichtet"
        alert.informativeText = """
        Tec12Text lädt jetzt einmalig die Spracherkennung „Parakeet“ (ca. 630 MB). \
        Sie ist schneller und auf Deutsch genauer als die bisherige und wird für Meetings gebraucht.

        Der Download läuft im Hintergrund – Sie können Tec12Text währenddessen wie gewohnt nutzen. \
        Danach stellt Tec12Text automatisch um. Parakeet ist kostenlos und arbeitet ohne Internet auf diesem Mac.
        """
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }
}
