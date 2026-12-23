import XCTest

// [CM-CUSTOM F15] Ein Update darf nie in ein Diktat, Meeting oder laufende Arbeit platzen.
final class CMAutoUpdateTests: XCTestCase {
    func testWaitsWhileBusy() {
        XCTAssertFalse(CMUpdatePause.shouldInstall(isBusy: true, idleSeconds: 3600))
    }

    func testWaitsWhileMacIsInUse() {
        XCTAssertFalse(CMUpdatePause.shouldInstall(isBusy: false, idleSeconds: 299))
    }

    func testInstallsAfterPause() {
        XCTAssertTrue(CMUpdatePause.shouldInstall(isBusy: false, idleSeconds: 300))
    }
}
