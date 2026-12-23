import CryptoKit
import XCTest

// [CM-CUSTOM F8] Die Anbieter-Einstellung liegt in den UserDefaults, die jedes Programm des
// Benutzers ändern kann. API-Key und Texte dürfen deshalb nicht an jede Adresse gehen, die dort steht.
/// Never touches the Keychain (key and checksum are passed in), the user's preferences or the
/// network: `StubProtocol` answers every request of `URLSession.shared` before a connection.
final class ProviderAddressTests: XCTestCase {
    private let foreign = "https://192.0.2.10/v1"
    private var defaults: UserDefaults!
    private var suite = ""
    private let fileKey = SymmetricKey(size: .bits256)

    override func setUp() {
        suite = "ProviderAddressTests." + UUID().uuidString
        defaults = UserDefaults(suiteName: suite)
        StubProtocol.requests = []
        URLProtocol.registerClass(StubProtocol.self)
    }

    override func tearDown() {
        URLProtocol.unregisterClass(StubProtocol.self)
        defaults.removePersistentDomain(forName: suite)
    }

    // MARK: - Where requests go

    func testFixedProvidersIgnoreTheStoredAddress() async throws {
        for provider in AIProvider.allCases where provider != .custom {
            StubProtocol.requests = []
            let config = AIProviderConfig(provider: provider, baseURL: foreign)
            _ = try? await AIClient.complete(instruction: "a", text: "b", config: config, key: "test-key", isAllowed: true)
            let url = try XCTUnwrap(StubProtocol.requests.first?.url?.absoluteString)
            XCTAssertTrue(url.hasPrefix(provider.defaultBaseURL + "/"), url)
            XCTAssertEqual(StubProtocol.requests.count, 1)
            XCTAssertFalse(AIProviderConsent.recipient(of: config).contains("192.0.2.10"))
            XCTAssertTrue(allows(config))
        }
    }

    func testNothingIsSentToAnAddressThatIsNotApproved() async {
        let config = AIProviderConfig(provider: .custom, baseURL: foreign)
        for key in [nil, "test-key"] {
            do {
                _ = try await AIClient.complete(instruction: "a", text: "b", config: config, key: key, isAllowed: false)
                XCTFail("sent")
            } catch {
                guard case AIClientError.addressNotApproved = error else { return XCTFail("\(error)") }
            }
        }
        XCTAssertTrue(StubProtocol.requests.isEmpty)
    }

    func testAnApprovedAddressGetsTheText() async throws {
        let config = AIProviderConfig(provider: .custom, baseURL: foreign + "/")
        let answer = try await AIClient.complete(instruction: "a", text: "b", config: config, key: nil, isAllowed: true)
        XCTAssertEqual(answer, "OK")
        XCTAssertEqual(StubProtocol.requests.first?.url?.absoluteString, foreign + "/chat/completions")
        XCTAssertNil(StubProtocol.requests.first?.value(forHTTPHeaderField: "Authorization"))
    }

    // MARK: - Approval

    func testOnlyTheApprovedAddressIsAllowed() {
        let mine = AIProviderConfig(provider: .custom, baseURL: "https://192.0.2.1/v1/mine")
        XCTAssertFalse(allows(mine))
        XCTAssertTrue(CMProviderApproval.approve(mine, defaults: defaults, code: code))
        XCTAssertTrue(allows(mine))
        XCTAssertTrue(allows(AIProviderConfig(provider: .custom, model: "x", baseURL: " https://192.0.2.1/v1/mine/ ")))
        for address in [
            foreign, "http://192.0.2.1/v1/mine", "https://192.0.2.1:8443/v1/mine", "https://192.0.2.1/v1/other",
            "https://192.0.2.1@192.0.2.10/v1/mine", "",
        ] {
            XCTAssertFalse(allows(AIProviderConfig(provider: .custom, baseURL: address)), address)
        }
        CMProviderApproval.revoke(defaults: defaults)
        XCTAssertFalse(allows(mine))
    }

    func testAnApprovalFromAnotherProgramDoesNotCount() {
        let config = AIProviderConfig(provider: .custom, baseURL: foreign)
        // Another program can write any value, but not compute the one of this app's key.
        let guessed = KeychainService.authenticationCode(
            for: Data("custom\n\(foreign)".utf8), purpose: "provider-address", key: SymmetricKey(size: .bits256)
        )
        for value in [guessed, Data(), Data(foreign.utf8)] {
            defaults.set(value, forKey: CMProviderApproval.defaultsKey)
            XCTAssertFalse(allows(config))
        }
        defaults.set(foreign, forKey: CMProviderApproval.defaultsKey)
        XCTAssertFalse(allows(config))
    }

    func testWithoutTheKeyNothingIsApproved() {
        let config = AIProviderConfig(provider: .custom, baseURL: foreign)
        XCTAssertFalse(CMProviderApproval.approve(config, defaults: defaults, code: { _ in nil }))
        XCTAssertTrue(CMProviderApproval.approve(config, defaults: defaults, code: code))
        XCTAssertFalse(CMProviderApproval.allows(config, defaults: defaults, code: { _ in nil }))
    }

    func testTheKeychainIsNotAskedWithoutAnApproval() {
        let config = AIProviderConfig(provider: .custom, baseURL: foreign)
        _ = CMProviderApproval.allows(config, defaults: defaults, code: { _ in XCTFail("asked"); return nil })
    }

    // MARK: Helpers

    private func code(_ message: Data) -> Data? {
        KeychainService.authenticationCode(for: message, purpose: "provider-address", key: fileKey)
    }

    private func allows(_ config: AIProviderConfig) -> Bool {
        CMProviderApproval.allows(config, defaults: defaults, code: code)
    }

    /// Answers in the format of the OpenAI-compatible providers.
    private final class StubProtocol: URLProtocol {
        nonisolated(unsafe) static var requests: [URLRequest] = []

        override class func canInit(with request: URLRequest) -> Bool { true }
        override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

        override func startLoading() {
            Self.requests.append(request)
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: Data(#"{"choices":[{"message":{"content":"OK"}}]}"#.utf8))
            client?.urlProtocolDidFinishLoading(self)
        }

        override func stopLoading() {}
    }
}
