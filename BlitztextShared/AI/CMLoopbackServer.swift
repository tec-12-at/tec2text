#if os(macOS)
import Foundation

// [CM-CUSTOM F8] http:// zu diesem Mac geht nur an einen Server des eigenen Benutzerkontos.
// „localhost“ steht für ::1 und 127.0.0.1, und jedes Konto dieses Macs darf dort einen freien
// Port belegen. Ohne Prüfung bekäme ein fremder Server die Texte und den API-Key und könnte die
// Antwort bestimmen. https:// braucht das nicht, dort weist sich der Server per Zertifikat aus.
// Eigene Datei ohne AIClient, damit die Regel ohne App und Schlüsselbund getestet werden kann.
enum CMLoopbackServer {
    /// Ein TCP-Port, auf dem ein Prozess des eigenen Benutzerkontos Verbindungen annimmt.
    struct Listener: Equatable {
        /// Numerische Adresse; "0.0.0.0" und "::" stehen für alle Adressen dieses Macs.
        let address: String
        let port: Int
        /// IPv6-Socket, der auf "::" auch IPv4-Verbindungen annimmt.
        var alsoIPv4 = false
        /// Mit SO_REUSEPORT geöffnet: Auf allen Adressen darf dann auch ein anderes Konto an
        /// denselben Port, und macOS verteilt die Verbindungen.
        var sharesPort = false
    }

    struct NoOwnServer: LocalizedError {
        var errorDescription: String? {
            L("Unter dieser Adresse läuft kein KI-Server Ihres Benutzerkontos. Es wurde nichts gesendet. Starten Sie den KI-Server in Ihrem Benutzerkonto.")
        }
    }

    struct SharedPort: LocalizedError {
        var errorDescription: String? {
            L("Der KI-Server lauscht auf allen Adressen und teilt seinen Port. Ein anderes Benutzerkonto könnte mitlesen, deshalb wurde nichts gesendet. Starten Sie den KI-Server nur für diesen Mac (Adresse 127.0.0.1).")
        }
    }

    /// Ohne Proxy: Die Anfrage soll genau bei dem geprüften Prozess ankommen.
    static let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.connectionProxyDictionary = [:]
        return URLSession(configuration: configuration, delegate: NoRedirects(), delegateQueue: nil)
    }()

    /// Eine Weiterleitung ginge an eine Adresse, die niemand geprüft hat.
    private final class NoRedirects: NSObject, URLSessionTaskDelegate {
        func urlSession(
            _ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
            newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void
        ) {
            completionHandler(nil)
        }
    }

    /// Die Anfrage mit fester Adresse, unter der ein eigener Prozess antwortet. nil, wenn sie
    /// nicht per http:// an diesen Mac geht. Wirft, wenn dort kein eigener Prozess lauscht.
    static func pinned(_ request: URLRequest, listeners: () -> [Listener] = ownListeners) throws -> URLRequest? {
        guard let url = request.url, url.scheme?.lowercased() == "http", let host = url.host else { return nil }
        let addresses = loopbackAddresses(of: host)
        guard !addresses.isEmpty else { return nil }

        guard var parts = URLComponents(url: url, resolvingAgainstBaseURL: true),
              let originalHost = parts.encodedHost
        else { throw NoOwnServer() }
        let address = try ownAddress(among: addresses, port: parts.port ?? 80, listeners: listeners())
        parts.encodedHost = address.contains(":") ? "[\(address)]" : address
        guard let target = parts.url else { throw NoOwnServer() }

        var pinned = request
        pinned.url = target
        // Der Server sieht den eingetragenen Namen (ein lokaler Proxy unterscheidet danach).
        pinned.setValue(parts.port.map { "\(originalHost):\($0)" } ?? originalHost, forHTTPHeaderField: "Host")
        return pinned
    }

    /// Die Loopback-Adressen, für die `host` steht; leer bei jedem anderen Rechner. Fragt nie
    /// die Namensauflösung. Andere Schreibweisen (127.1, ::ffff:127.0.0.1) zählen mit.
    static func loopbackAddresses(of host: String) -> [String] {
        var name = host.lowercased()
        if name.hasSuffix(".") { name.removeLast() }
        if name == "localhost" || name.hasSuffix(".localhost") { return ["::1", "127.0.0.1"] }
        switch numericAddress(name) {
        case "::1", "::": return ["::1"]
        case "0.0.0.0": return ["127.0.0.1"]
        case let address? where address.hasPrefix("127."): return [address]
        default: return []
        }
    }

    /// Die Adresse, unter der sicher ein eigener Prozess antwortet. Belegt er eine Adresse oder
    /// alle Adressen einer IP-Version, lässt macOS dort kein anderes Konto an denselben Port.
    /// Ausnahme: alle Adressen mit `sharesPort`; so ein Server zählt nicht.
    private static func ownAddress(among addresses: [String], port: Int, listeners: [Listener]) throws -> String {
        let samePort = listeners.filter { $0.port == port }
        let own = samePort.filter { !($0.sharesPort && ["::", "0.0.0.0"].contains($0.address)) }
        for address in addresses {
            let any = address.contains(":") ? "::" : "0.0.0.0"
            if own.contains(where: { $0.address == address || $0.address == any }) { return address }
        }
        // IPv4 über einen IPv6-Socket: 127.0.0.1 kann daneben einem anderen Konto gehören,
        // ::1 führt sicher zum selben eigenen Prozess.
        if own.contains(where: { $0.address == "::" && $0.alsoIPv4 }) { return "::1" }
        if own.count < samePort.count { throw SharedPort() }
        throw NoOwnServer()
    }

    /// Alle lauschenden TCP-Ports der eigenen Prozesse. Prozesse anderer Konten zeigt macOS
    /// hier nicht; schlägt die Abfrage fehl, fehlt der Port, und es wird nichts gesendet.
    static func ownListeners() -> [Listener] {
        let user = geteuid()
        let pidSize = MemoryLayout<pid_t>.stride
        var pids = [pid_t](repeating: 0, count: Int(max(proc_listpids(UInt32(PROC_UID_ONLY), user, nil, 0), 0)) / pidSize + 64)
        let pidBytes = proc_listpids(UInt32(PROC_UID_ONLY), user, &pids, Int32(pids.count * pidSize))
        return pids.prefix(Int(max(pidBytes, 0)) / pidSize).filter { $0 > 0 }.flatMap(listeners(of:))
    }

    private static func listeners(of pid: pid_t) -> [Listener] {
        let entrySize = MemoryLayout<proc_fdinfo>.stride
        var files = [proc_fdinfo](repeating: proc_fdinfo(), count: Int(max(proc_pidinfo(pid, PROC_PIDLISTFDS, 0, nil, 0), 0)) / entrySize + 16)
        let fileBytes = proc_pidinfo(pid, PROC_PIDLISTFDS, 0, &files, Int32(files.count * entrySize))
        return files.prefix(Int(max(fileBytes, 0)) / entrySize).compactMap { file in
            guard file.proc_fdtype == UInt32(PROX_FDTYPE_SOCKET) else { return nil }
            var info = socket_fdinfo()
            let size = Int32(MemoryLayout<socket_fdinfo>.size)
            guard proc_pidfdinfo(pid, file.proc_fd, PROC_PIDFDSOCKETINFO, &info, size) == size,
                  info.psi.soi_kind == Int32(SOCKINFO_TCP),
                  info.psi.soi_proto.pri_tcp.tcpsi_state == TSI_S_LISTEN
            else { return nil }

            let socket = info.psi.soi_proto.pri_tcp.tcpsi_ini
            let port = Int(UInt16(bigEndian: UInt16(truncatingIfNeeded: socket.insi_lport)))
            var text = [CChar](repeating: 0, count: Int(INET6_ADDRSTRLEN))
            // Ein IPv6-Socket nur für IPv4 (::ffff:127.0.0.1, z. B. Java) hat eine IPv4-Adresse.
            let isIPv6 = info.psi.soi_family == AF_INET6 && Int32(socket.insi_vflag) & INI_IPV6 != 0
            if isIPv6 {
                var address = socket.insi_laddr.ina_6
                guard inet_ntop(AF_INET6, &address, &text, socklen_t(text.count)) != nil else { return nil }
            } else {
                var address = socket.insi_laddr.ina_46.i46a_addr4
                guard inet_ntop(AF_INET, &address, &text, socklen_t(text.count)) != nil else { return nil }
            }
            return Listener(
                address: withoutIPv4Prefix(String(cString: text)),
                port: port,
                alsoIPv4: isIPv6 && Int32(socket.insi_vflag) & INI_IPV4 != 0,
                sharesPort: Int32(info.psi.soi_options) & SO_REUSEPORT != 0
            )
        }
    }

    /// Liest eine IP-Adresse wie das System, ohne Namensauflösung (AI_NUMERICHOST).
    private static func numericAddress(_ host: String) -> String? {
        var hints = addrinfo()
        hints.ai_flags = AI_NUMERICHOST
        var found: UnsafeMutablePointer<addrinfo>?
        guard getaddrinfo(host, nil, &hints, &found) == 0, let first = found else { return nil }
        defer { freeaddrinfo(first) }
        var text = [CChar](repeating: 0, count: Int(NI_MAXHOST))
        guard getnameinfo(first.pointee.ai_addr, first.pointee.ai_addrlen, &text, socklen_t(text.count), nil, 0, NI_NUMERICHOST) == 0 else { return nil }
        return withoutIPv4Prefix(String(cString: text))
    }

    /// "::ffff:127.0.0.1" ist 127.0.0.1.
    private static func withoutIPv4Prefix(_ address: String) -> String {
        address.hasPrefix("::ffff:") && address.contains(".") ? String(address.dropFirst("::ffff:".count)) : address
    }
}
#endif
