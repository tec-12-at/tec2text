import XCTest

// [CM-CUSTOM F7] Umzug Tec2Text → Tec12Text: nie zwei Apps mit derselben Bundle-ID nebeneinander.
final class CMAppRenamePlanTests: XCTestCase {
    private var folder: URL!
    private var old: URL { folder.appendingPathComponent("Tec2Text.app") }
    private var new: URL { folder.appendingPathComponent("Tec12Text.app") }

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent("cm-rename-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try FileManager.default.removeItem(at: folder)
    }

    private func decide(_ app: URL, copies: [URL: String] = [:]) throws -> CMAppRenamePlan {
        for url in copies.keys { try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true) }
        return CMAppRenamePlan.decide(bundleURL: app, build: "57.7", applicationFolders: [folder]) { url in
            copies.first { $0.key.path == url.path }?.value
        }
    }

    func testRenamesAfterUpdate() throws {
        guard case .rename(let target) = try decide(old) else { return XCTFail("umbenennen erwartet") }
        XCTAssertEqual(target.path, new.path)
    }

    func testStartsNewerCopyInstead() throws {
        guard case .switchTo(let target) = try decide(old, copies: [new: "57.10"]) else { return XCTFail("wechseln erwartet") }
        XCTAssertEqual(target.path, new.path)
    }

    func testIgnoresOlderOrForeignCopy() throws {
        XCTAssertEqual(try decide(old, copies: [new: "57.6"]), .none)
        XCTAssertEqual(CMAppRenamePlan.decide(bundleURL: old, build: "57.7", applicationFolders: [folder]) { _ in nil }, .none)
    }

    func testOffersToTrashOldCopy() throws {
        guard case .offerTrash(let target) = try decide(new, copies: [old: "57.6"]) else { return XCTFail("Papierkorb erwartet") }
        XCTAssertEqual(target.path, old.path)
        XCTAssertEqual(try decide(new), .none)
    }

    func testLeavesOtherPlacesAlone() {
        let elsewhere = URL(fileURLWithPath: "/tmp/anderswo/Tec2Text.app")
        XCTAssertEqual(CMAppRenamePlan.decide(bundleURL: elsewhere, build: "57.7", applicationFolders: [folder]) { _ in nil }, .none)
    }
}
