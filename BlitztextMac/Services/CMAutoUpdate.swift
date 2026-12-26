import AppKit
import Observation
import Sparkle

// [CM-CUSTOM F15] Automatische Updates aus dem eigenen Tec12Text-Kanal.
//
// Sparkle prüft einmal täglich die Releases von TecOneTwo und lädt neue Versionen still im
// Hintergrund (SUAutomaticallyUpdate, gesetzt in build.sh). Von sich aus richtet Sparkle ein
// geladenes Update erst beim Beenden der App ein. Eine Menüleisten-App läuft aber oft wochenlang.
// Deshalb startet Tec12Text sich selbst neu, sobald der Mac ein paar Minuten nicht benutzt wird
// und nichts läuft (Diktat, Meeting, Audiodatei, Download, offenes Fenster).
// Wer nicht warten will, klickt im Menü auf „Jetzt“.
// Doku: docs/custom/CUSTOM_FEATURES.md › F15
@Observable
@MainActor
final class CMAutoUpdate: NSObject, SPUUpdaterDelegate {
    static let shared = CMAutoUpdate()

    /// Version, die geladen ist und auf den Neustart wartet.
    private(set) var readyVersion: String?

    #if DEBUG
    /// Nur für Bilder der Oberfläche: `-CMUpdateReadyVersion 1.21.1-cm3` zeigt den Hinweis im Menü.
    override private init() {
        super.init()
        readyVersion = UserDefaults.standard.string(forKey: "CMUpdateReadyVersion")
    }
    #endif

    @ObservationIgnored weak var appState: AppState?
    @ObservationIgnored private var install: (() -> Void)?
    @ObservationIgnored private var timer: Timer?

    func updater(
        _ updater: SPUUpdater,
        willInstallUpdateOnQuit item: SUAppcastItem,
        immediateInstallationBlock immediateInstallHandler: @escaping () -> Void
    ) -> Bool {
        readyVersion = item.displayVersionString
        install = immediateInstallHandler
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.installIfIdle() }
        }
        return true
    }

    /// „Jetzt“ im Menü. Läuft gerade etwas, bleibt das Update vorgemerkt.
    func installNow() {
        guard let install, !isBusy else { return }
        install()
    }

    private func installIfIdle() {
        // [CM-CUSTOM F8] Ohne Schlüssel aus dem Schlüsselbund stehen Meeting-Ergebnisse nur im
        // Speicher. Ein Neustart ohne Zutun des Benutzers würde sie löschen.
        let wouldLoseResults = appState?.meeting.store.hasUnsavedResults == true
        guard CMUpdatePause.shouldInstall(isBusy: isBusy || hasOpenWindow || wouldLoseResults, idleSeconds: Self.secondsSinceLastInput) else { return }
        install?()
    }

    var isBusy: Bool {
        guard let appState else { return true }
        return appState.activeWorkflow?.phase.isActive == true
            || appState.audioFile.isWorking
            || appState.meeting.isRecording
            || appState.meeting.isProcessing
            || appState.isDownloadingLocalModel
    }

    private var hasOpenWindow: Bool {
        appState?.isPopoverShown == true || NSApp.modalWindow != nil
            || NSApp.windows.contains { $0.isVisible && $0.styleMask.contains(.titled) }
    }

    private static var secondsSinceLastInput: TimeInterval {
        guard let anyInput = CGEventType(rawValue: ~0) else { return 0 }
        return CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: anyInput)
    }
}
