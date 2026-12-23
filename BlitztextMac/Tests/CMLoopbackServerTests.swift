import XCTest

// [CM-CUSTOM F8] Texte und API-Key gehen per http:// nur an einen KI-Server des eigenen
// Benutzerkontos, nie an den Port eines anderen Kontos auf demselben Mac.
// Die Tests senden nichts: `pinned` legt nur die Adresse fest und fragt keine Namen ab.
final class CMLoopbackServerTests: XCTestCase {
    private typealias Listener = CMLoopbackServer.Listener

    private func pinned(_ address: String, own: [Listener]) throws -> URLRequest? {
        var request = URLRequest(url: try XCTUnwrap(URL(string: address)))
        request.httpMethod = "POST"
        request.httpBody = Data("Text".utf8)
        return try CMLoopbackServer.pinned(request, listeners: { own })
    }

    private func assertRefused(_ address: String, own: [Listener], line: UInt = #line) {
        XCTAssertThrowsError(try pinned(address, own: own), address, line: line) {
            XCTAssertTrue($0 is CMLoopbackServer.NoOwnServer, line: line)
        }
    }

    func testNamesGoToTheAddressOfTheOwnServer() throws {
        for host in ["localhost", "LOCALHOST", "localhost.", "ollama.localhost", "ollama.localhost."] {
            let ipv4 = try XCTUnwrap(pinned("http://\(host):11434/v1/chat/completions", own: [Listener(address: "127.0.0.1", port: 11434)]))
            XCTAssertEqual(ipv4.url?.absoluteString, "http://127.0.0.1:11434/v1/chat/completions", host)

            let ipv6 = try XCTUnwrap(pinned("http://\(host):11434/v1/chat/completions", own: [Listener(address: "::1", port: 11434)]))
            XCTAssertEqual(ipv6.url?.absoluteString, "http://[::1]:11434/v1/chat/completions", host)
        }
    }

    func testRefusesWhenNoOwnServerListens() {
        for host in ["localhost", "localhost.", "ollama.localhost", "127.0.0.1", "127.1", "0.0.0.0", "[::1]", "[::ffff:127.0.0.1]"] {
            assertRefused("http://\(host):11434/v1", own: [])
            assertRefused("http://\(host):11434/v1", own: [Listener(address: "127.0.0.1", port: 1234), Listener(address: "::", port: 1234, alsoIPv4: true)])
        }
    }

    func testAFixedAddressIsNotSwappedForAnother() {
        assertRefused("http://127.0.0.1:11434/v1", own: [Listener(address: "::1", port: 11434)])
        assertRefused("http://[::1]:11434/v1", own: [Listener(address: "127.0.0.1", port: 11434)])
        assertRefused("http://127.0.0.2:11434/v1", own: [Listener(address: "127.0.0.1", port: 11434)])
    }

    func testServerOnAllAddresses() throws {
        let ipv4 = [Listener(address: "0.0.0.0", port: 11434)]
        XCTAssertEqual(try pinned("http://localhost:11434/v1", own: ipv4)?.url?.host, "127.0.0.1")
        XCTAssertEqual(try pinned("http://0.0.0.0:11434/v1", own: ipv4)?.url?.host, "127.0.0.1")
        assertRefused("http://[::1]:11434/v1", own: ipv4)

        // 127.0.0.1 könnte neben dem IPv6-Socket einem anderen Konto gehören, ::1 nicht.
        let both = [Listener(address: "::", port: 11434, alsoIPv4: true)]
        XCTAssertEqual(try pinned("http://127.0.0.1:11434/v1", own: both)?.url?.absoluteString, "http://[::1]:11434/v1")
        assertRefused("http://127.0.0.1:11434/v1", own: [Listener(address: "::", port: 11434)])
    }

    func testServerOnAllAddressesThatSharesItsPortIsRefused() throws {
        for address in ["0.0.0.0", "::"] {
            let own = [Listener(address: address, port: 11434, alsoIPv4: address == "::", sharesPort: true)]
            for host in ["localhost", "127.0.0.1", "[::1]"] {
                XCTAssertThrowsError(try pinned("http://\(host):11434/v1", own: own), host) {
                    XCTAssertTrue($0 is CMLoopbackServer.SharedPort || $0 is CMLoopbackServer.NoOwnServer)
                }
            }
        }
        // Auf einer festen Adresse lässt macOS trotz SO_REUSEPORT kein anderes Konto zu.
        let fixed = [Listener(address: "127.0.0.1", port: 11434, sharesPort: true)]
        XCTAssertEqual(try pinned("http://localhost:11434/v1", own: fixed)?.url?.host, "127.0.0.1")
    }

    /// Echte Sockets: IPv4 über einen IPv6-Socket (Java) und SO_REUSEPORT.
    func testReadsMappedAddressesAndPortSharing() throws {
        let descriptor = socket(AF_INET6, SOCK_STREAM, 0)
        defer { close(descriptor) }
        var off: Int32 = 0, on: Int32 = 1
        XCTAssertEqual(setsockopt(descriptor, IPPROTO_IPV6, IPV6_V6ONLY, &off, 4), 0)
        XCTAssertEqual(setsockopt(descriptor, SOL_SOCKET, SO_REUSEPORT, &on, 4), 0)
        let port = try bindToLoopback(descriptor, family: AF_INET6, mapped: true)
        XCTAssertEqual(listen(descriptor, 1), 0)
        XCTAssertEqual(
            CMLoopbackServer.ownListeners().filter { $0.port == port },
            [Listener(address: "127.0.0.1", port: port, sharesPort: true)]
        )
    }

    func testKeepsTheRestOfTheRequest() throws {
        let own = [Listener(address: "127.0.0.1", port: 11434), Listener(address: "127.0.0.1", port: 80)]
        let request = try XCTUnwrap(pinned("http://ollama.localhost:11434/v1/chat/completions?a=b", own: own))
        XCTAssertEqual(request.url?.absoluteString, "http://127.0.0.1:11434/v1/chat/completions?a=b")
        XCTAssertEqual(request.value(forHTTPHeaderField: "Host"), "ollama.localhost:11434")
        XCTAssertEqual(request.httpMethod, "POST")
        XCTAssertEqual(request.httpBody, Data("Text".utf8))

        XCTAssertEqual(try pinned("http://localhost/v1", own: own)?.url?.absoluteString, "http://127.0.0.1/v1")
        XCTAssertEqual(try pinned("http://localhost/v1", own: own)?.value(forHTTPHeaderField: "Host"), "localhost")
    }

    func testOtherAddressesStayAsTheyAre() throws {
        for address in ["https://localhost:11434/v1", "https://api.openai.com/v1", "http://192.0.2.5:11434/v1",
                        "http://localhost.example.com/v1", "http://127.0.0.1.example.com/v1"] {
            XCTAssertNil(try pinned(address, own: []), address)
        }
    }

    /// Echte Abfrage bei macOS: Ein Port zählt nur, solange dieser Prozess dort lauscht.
    func testFindsOwnListenersOnly() throws {
        for (family, address) in [(AF_INET, "127.0.0.1"), (AF_INET6, "::1")] {
            let descriptor = socket(family, SOCK_STREAM, 0)
            XCTAssertGreaterThanOrEqual(descriptor, 0)
            let port = try bindToLoopback(descriptor, family: family)
            let listener = Listener(address: address, port: port)
            XCTAssertFalse(CMLoopbackServer.ownListeners().contains(listener), "belegt, lauscht aber noch nicht")
            XCTAssertEqual(listen(descriptor, 1), 0)
            XCTAssertTrue(CMLoopbackServer.ownListeners().contains(listener), address)
            close(descriptor)
            XCTAssertFalse(CMLoopbackServer.ownListeners().contains(listener), "geschlossen")
        }
    }

    /// Freier Port auf 127.0.0.1 bzw. ::1, nie auf einer Netzwerkadresse.
    private func bindToLoopback(_ descriptor: Int32, family: Int32, mapped: Bool = false) throws -> Int {
        var storage = sockaddr_storage()
        var length = socklen_t(family == AF_INET ? MemoryLayout<sockaddr_in>.size : MemoryLayout<sockaddr_in6>.size)
        return try withUnsafeMutablePointer(to: &storage) { pointer in
            if family == AF_INET {
                pointer.withMemoryRebound(to: sockaddr_in.self, capacity: 1) {
                    $0.pointee.sin_family = sa_family_t(AF_INET)
                    $0.pointee.sin_addr.s_addr = UInt32(INADDR_LOOPBACK).bigEndian
                }
            } else {
                pointer.withMemoryRebound(to: sockaddr_in6.self, capacity: 1) {
                    $0.pointee.sin6_family = sa_family_t(AF_INET6)
                    $0.pointee.sin6_addr = in6addr_loopback
                    if mapped { inet_pton(AF_INET6, "::ffff:127.0.0.1", &$0.pointee.sin6_addr) }
                }
            }
            return try pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) { address in
                guard Darwin.bind(descriptor, address, length) == 0, getsockname(descriptor, address, &length) == 0 else {
                    throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
                }
                // sin_port und sin6_port liegen an derselben Stelle.
                return address.withMemoryRebound(to: sockaddr_in.self, capacity: 1) { Int(UInt16(bigEndian: $0.pointee.sin_port)) }
            }
        }
    }
}
