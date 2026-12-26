import Foundation

// [CM-CUSTOM F7] Was nach der Umbenennung von Tec2Text in Tec12Text mit den Dateien passiert.
// Eigene Datei ohne Oberfläche, damit die Regeln ohne App getestet werden können (CMAppRename.swift).
enum CMAppRenamePlan: Equatable {
    static let oldName = "Tec2Text.app"
    static let newName = "Tec12Text.app"

    /// Nichts zu tun.
    case none
    /// Die laufende App heißt noch Tec2Text.app: umbenennen und neu starten.
    case rename(to: URL)
    /// Daneben liegt schon eine gleich neue oder neuere Tec12Text.app: diese starten.
    case switchTo(URL)
    /// Die laufende App heißt richtig, daneben liegt noch eine alte Tec2Text.app.
    case offerTrash(URL)

    /// `buildOfCopy` liefert die Build-Nummer einer App mit derselben Bundle-ID, sonst nil.
    static func decide(
        bundleURL: URL,
        build: String,
        applicationFolders: [URL],
        buildOfCopy: (URL) -> String?
    ) -> CMAppRenamePlan {
        let folder = bundleURL.deletingLastPathComponent().standardizedFileURL.path
        guard applicationFolders.contains(where: { $0.standardizedFileURL.path == folder }) else { return .none }
        let parent = bundleURL.deletingLastPathComponent()

        switch bundleURL.lastPathComponent {
        case oldName:
            let target = parent.appendingPathComponent(newName)
            guard FileManager.default.fileExists(atPath: target.path) else { return .rename(to: target) }
            guard let other = buildOfCopy(target),
                  other.compare(build, options: .numeric) != .orderedAscending else { return .none }
            return .switchTo(target)
        case newName:
            for folder in applicationFolders {
                let old = folder.appendingPathComponent(oldName)
                if buildOfCopy(old) != nil { return .offerTrash(old) }
            }
            return .none
        default:
            return .none
        }
    }
}
