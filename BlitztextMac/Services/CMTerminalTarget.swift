import AppKit

// [CM-CUSTOM F8] Erkennt, ob ⌘V gerade in einem Terminal landet. KI-Text kommt dort nur in einer
// Zeile und ohne Enter an (`AppState.performPaste`). Drei Merkmale, eines genügt: bekannte
// Terminal-App, App, die sich bei macOS als Terminal anmeldet, Terminal-Feld mit Fokus.
// Editoren mit eingebautem Terminal (VS Code, JetBrains) zählen nicht als Ganzes: Von außen ist
// nicht sicher zu sehen, welcher Teil den Fokus hat, und im Editor gingen sonst Absätze verloren.
// Ihre Terminals schützt nur die eingeklammerte Einfügung der Shell; `CMPasteSafety.cleaned`
// sorgt dafür, dass kein Text aus dieser Klammer ausbrechen kann.
enum CMTerminalTarget {
    /// Reine Terminals, SSH-Programme und Konsolen.
    private static let knownApps = Set([
        "com.apple.Terminal", "com.googlecode.iterm2", "com.mitchellh.ghostty", "net.kovidgoyal.kitty",
        "org.alacritty", "io.alacritty", "com.github.wez.wezterm", "dev.warp.Warp-Stable", "dev.warp.Warp-Preview",
        "co.zeit.hyper", "org.tabby", "com.raphaelamorim.rio", "dev.commandline.waveterm", "org.electerm.electerm",
        "org.xquartz.X11", "org.macosforge.xquartz.X11", "com.vandyke.SecureCRT", "com.panic.Prompt", "com.panic.prompt.3",
        "com.termius.mac", "com.termius-dmg.mac", "com.lemonmojo.RoyalTSX.App",
    ].map { $0.lowercased() })

    static func isKnownApp(_ bundleID: String?) -> Bool {
        bundleID.map { knownApps.contains($0.lowercased()) } ?? false
    }

    /// Meldet sich die App bei macOS als Terminal an? Terminals öffnen ssh://-Links oder führen
    /// Dateien aus (Rolle „Shell“). So zählen auch Terminals, die in keiner Liste stehen.
    static func declaresTerminal(_ info: [String: Any]) -> Bool {
        let links = info["CFBundleURLTypes"] as? [[String: Any]] ?? []
        let schemes = links.flatMap { $0["CFBundleURLSchemes"] as? [String] ?? [] }.map { $0.lowercased() }
        if schemes.contains("ssh") || schemes.contains("telnet") { return true }
        let documents = info["CFBundleDocumentTypes"] as? [[String: Any]] ?? []
        return documents.contains { ($0["CFBundleTypeRole"] as? String)?.lowercased() == "shell" }
    }

    static func isTerminalApp(_ app: NSRunningApplication?) -> Bool {
        guard let app else { return false }
        if isKnownApp(app.bundleIdentifier) { return true }
        return app.bundleURL.flatMap { Bundle(url: $0)?.infoDictionary }.map(declaresTerminal) ?? false
    }

    /// Klassen und Beschriftung des Eingabefelds von xterm.js ("xterm-helper-textarea",
    /// "Terminal input") und hterm. Nur der Anfang zählt, damit ein Chat-Feld wie
    /// "Nachricht an #terminal" ein normales Feld bleibt.
    static func marksTerminal(_ mark: String) -> Bool {
        let mark = mark.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return ["xterm", "hterm", "terminal"].contains { mark.hasPrefix($0) }
    }

    /// Geprüft werden die vorderste App und die App mit dem Tastaturfokus: Ein schwebendes
    /// Terminalfenster hat den Fokus, ohne dass seine App vorne ist.
    @MainActor
    static func hasFocus() -> Bool {
        let pids = Set([
            NSWorkspace.shared.frontmostApplication?.processIdentifier, FocusedFieldReader.focusedAppPID(),
        ].compactMap { $0 })
        return pids.contains { pid in
            let app = NSRunningApplication(processIdentifier: pid)
            return isTerminalApp(app)
                || FocusedFieldReader.focusMarks(pid: pid, bundleID: app?.bundleIdentifier).contains(where: marksTerminal)
        }
    }
}
