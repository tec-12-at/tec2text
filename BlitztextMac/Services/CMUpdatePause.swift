import Foundation

// [CM-CUSTOM F15] Wann ein geladenes Update die App neu starten darf (siehe CMAutoUpdate.swift).
// Eigene Datei ohne Sparkle, damit die Regel ohne App getestet werden kann.
enum CMUpdatePause {
    static let requiredIdleSeconds: TimeInterval = 5 * 60

    static func shouldInstall(isBusy: Bool, idleSeconds: TimeInterval) -> Bool {
        !isBusy && idleSeconds >= requiredIdleSeconds
    }
}
