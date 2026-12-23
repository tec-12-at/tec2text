import CryptoKit
import XCTest

/// History and meetings while the Keychain does not give the file key: what is recorded then
/// waits in memory and is merged in once the key is back. Nothing is sealed with a key derived
/// from the machine, which any process can compute; files an earlier build sealed with it are
/// read and lose deleted records. A folder of its own and fake keys, never Application Support
/// or the real Keychain.
@MainActor
final class LockedOutStoreTests: XCTestCase {
    /// Stands in for `KeychainService`: the file key while available; the machine key only
    /// opens files.
    private final class FakeKeys {
        let fileKey = SymmetricKey(size: .bits256)
        let machineKey = SymmetricKey(size: .bits256)
        var fileKeyAvailable = true

        func seal(_ data: Data, with key: SymmetricKey) throws -> Data {
            try XCTUnwrap(AES.GCM.seal(data, using: key).combined)
        }

        func open(_ data: Data) -> Data? {
            guard let box = try? AES.GCM.SealedBox(combined: data) else { return nil }
            let keys = (fileKeyAvailable ? [fileKey] : []) + [machineKey]
            return keys.lazy.compactMap { try? AES.GCM.open(box, using: $0) }.first
        }
    }

    private var folder: URL!
    private let keys = FakeKeys()

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent("blitztext-test-store-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: folder)
    }

    private func files(_ name: String) -> SealedStoreFiles {
        let keys = keys
        return SealedStoreFiles(
            mainURL: folder.appendingPathComponent(".\(name)"),
            pendingURL: folder.appendingPathComponent(".\(name)-pending"),
            seal: { try KeychainService.seal($0, withKnownKey: keys.fileKeyAvailable ? keys.fileKey : nil) },
            editLegacy: { KeychainService.edited($0, legacyKeys: [keys.machineKey], $1) },
            open: { keys.open($0) },
            keyIsUnavailable: { !keys.fileKeyAvailable },
            migrateLegacy: { _ in }
        )
    }

    private func entry(_ text: String, minutesAgo: Double) -> TranscriptHistoryEntry {
        TranscriptHistoryEntry(id: UUID(), createdAt: Date().addingTimeInterval(-minutesAgo * 60), workflow: .tapTalk, text: text)
    }

    private func contents(_ url: URL) -> Data? {
        try? Data(contentsOf: url)
    }

    private func names() throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted()
    }

    /// A file as an earlier build left it without the Keychain key.
    private func writeWithMachineKey<Record: Encodable>(_ records: [Record], to url: URL) throws {
        try keys.seal(JSONEncoder().encode(records), with: keys.machineKey).write(to: url)
    }

    /// What any process on this Mac reads from a file: only the machine key opens it.
    private func readableByAnyProcess<Record: Decodable>(_ type: Record.Type, at url: URL) throws -> [Record] {
        let box = try AES.GCM.SealedBox(combined: XCTUnwrap(contents(url)))
        return try JSONDecoder().decode([Record].self, from: AES.GCM.open(box, using: keys.machineKey))
    }

    private func meeting(_ title: String, minutesAgo: Double, status: MeetingRecord.Status = .done) -> MeetingRecord {
        MeetingRecord(id: UUID(), createdAt: Date().addingTimeInterval(-minutesAgo * 60), title: title, duration: 600, status: status)
    }

    private func recording(of record: MeetingRecord) throws -> [URL] {
        let urls = [record.audioURL, record.systemAudioURL].map { folder.appendingPathComponent($0.lastPathComponent) }
        for url in urls { try Data("audio".utf8).write(to: url) }
        return urls
    }

    private func exists(_ url: URL) -> Bool {
        FileManager.default.fileExists(atPath: url.path)
    }

    // MARK: History

    /// A denied prompt or a Jamf restart outside the user's session: the history sealed with the
    /// Keychain key does not open. New texts stay in memory, and the store says so.
    func testHistoryWithoutTheKeyStaysInMemory() throws {
        let files = files("history")
        try files.writeMain([entry("Vorher", minutesAgo: 30)])
        let sealedMain = contents(files.mainURL)

        keys.fileKeyAvailable = false
        let lockedOut = TranscriptHistoryStore(retention: .day, files: files)
        XCTAssertEqual(lockedOut.entries, [])
        XCTAssertTrue(lockedOut.isMemoryOnly)
        lockedOut.add("Im Zug diktiert", workflow: .tapTalk)
        XCTAssertEqual(lockedOut.entries.map(\.text), ["Im Zug diktiert"])
        XCTAssertTrue(lockedOut.isMemoryOnly)
        XCTAssertEqual(try names(), [".history"])
        XCTAssertEqual(contents(files.mainURL), sealedMain, "the main file stays untouched")
    }

    /// Before, a history without a main file was sealed with the machine key.
    func testANewHistoryWithoutTheKeyIsNotWritten() throws {
        let files = files("history")
        keys.fileKeyAvailable = false
        let store = TranscriptHistoryStore(retention: .day, files: files)
        store.add("Eins", workflow: .tapTalk)
        XCTAssertTrue(store.isMemoryOnly)
        XCTAssertEqual(try names(), [])

        keys.fileKeyAvailable = true
        store.prune()
        XCTAssertFalse(store.isMemoryOnly)
        XCTAssertEqual(try names(), [".history"])
        XCTAssertThrowsError(try readableByAnyProcess(TranscriptHistoryEntry.self, at: files.mainURL))
        XCTAssertEqual(TranscriptHistoryStore(retention: .day, files: files).entries.map(\.text), ["Eins"])
    }

    /// A side file of an earlier build: shown without the key, merged and removed with it.
    func testASideFileOfAnEarlierBuildIsMerged() throws {
        let files = files("history")
        try files.writeMain([entry("Vorher", minutesAgo: 30)])
        try writeWithMachineKey([entry("Im Zug diktiert", minutesAgo: 10)], to: files.pendingURL)

        keys.fileKeyAvailable = false
        XCTAssertEqual(TranscriptHistoryStore(retention: .day, files: files).entries.map(\.text), ["Im Zug diktiert"])

        keys.fileKeyAvailable = true
        XCTAssertEqual(TranscriptHistoryStore(retention: .day, files: files).entries.map(\.text), ["Im Zug diktiert", "Vorher"])
        XCTAssertEqual(try names(), [".history"])
        guard case .value(let stored) = files.readMain([TranscriptHistoryEntry].self) else { return XCTFail("main file") }
        XCTAssertEqual(stored.map(\.text), ["Im Zug diktiert", "Vorher"])
    }

    /// Without the key, a deleted text also leaves the file an earlier build sealed with the
    /// machine key, on disk and after a relaunch. Nothing new goes in.
    func testDeletingWithoutTheKeyReachesTheFilesOfEarlierBuilds() throws {
        let files = files("history")
        for url in [files.mainURL, files.pendingURL] {
            let deleted = entry("Geheim", minutesAgo: 20)
            try writeWithMachineKey([deleted, entry("Bleibt", minutesAgo: 30)], to: url)

            keys.fileKeyAvailable = false
            let store = TranscriptHistoryStore(retention: .day, files: files)
            store.add("Neu", workflow: .tapTalk)
            store.remove(deleted)

            let name = url.lastPathComponent
            XCTAssertEqual(store.entries.map(\.text), ["Neu", "Bleibt"], name)
            XCTAssertEqual(try readableByAnyProcess(TranscriptHistoryEntry.self, at: url).map(\.text), ["Bleibt"], name)
            XCTAssertEqual(TranscriptHistoryStore(retention: .day, files: files).entries.map(\.text), ["Bleibt"], name)
            try FileManager.default.removeItem(at: url)
        }
    }

    /// The same for a text that expires while the key is away, and for the last one.
    func testExpiringWithoutTheKeyReachesTheFilesOfEarlierBuilds() throws {
        let files = files("history")
        for url in [files.mainURL, files.pendingURL] {
            let name = url.lastPathComponent
            keys.fileKeyAvailable = false
            try writeWithMachineKey([entry("Bleibt", minutesAgo: 30), entry("Abgelaufen", minutesAgo: 25 * 60)], to: url)
            let store = TranscriptHistoryStore(retention: .day, files: files)
            XCTAssertEqual(try readableByAnyProcess(TranscriptHistoryEntry.self, at: url).map(\.text), ["Bleibt"], name)

            store.prune(now: Date().addingTimeInterval(24 * 60 * 60))
            XCTAssertEqual(try names(), [], name)
        }
    }

    /// While the main file is locked, a deletion only touches the side file.
    func testDeletingWithoutTheKeyLeavesALockedHistoryAlone() throws {
        let files = files("history")
        try files.writeMain([entry("Vorher", minutesAgo: 30)])
        let sealedMain = contents(files.mainURL)
        let deleted = entry("Geheim", minutesAgo: 10)
        try writeWithMachineKey([deleted], to: files.pendingURL)

        keys.fileKeyAvailable = false
        let store = TranscriptHistoryStore(retention: .day, files: files)
        store.remove(deleted)
        XCTAssertEqual(try names(), [".history"])
        XCTAssertEqual(contents(files.mainURL), sealedMain)
        XCTAssertTrue(store.isMemoryOnly)

        keys.fileKeyAvailable = true
        store.prune()
        XCTAssertEqual(store.entries.map(\.text), ["Vorher"])
    }

    /// The key comes back while the app runs (a keychain unlocked later): the next save merges.
    func testHistoryMergesOnceTheKeyIsBackInTheSameSession() throws {
        let files = files("history")
        try files.writeMain([entry("Vorher", minutesAgo: 30)])

        keys.fileKeyAvailable = false
        let store = TranscriptHistoryStore(retention: .day, files: files)
        store.add("Eins", workflow: .tapTalk)
        keys.fileKeyAvailable = true
        store.add("Zwei", workflow: .tapTalk)

        XCTAssertEqual(store.entries.map(\.text), ["Zwei", "Eins", "Vorher"])
        XCTAssertFalse(store.isMemoryOnly)
        XCTAssertNil(contents(files.pendingURL))
        guard case .value(let stored) = files.readMain([TranscriptHistoryEntry].self) else { return XCTFail("main file") }
        XCTAssertEqual(stored.map(\.text), ["Zwei", "Eins", "Vorher"])
    }

    /// The key is there and the file still does not open (another Mac's key): kept aside,
    /// never overwritten, and the history goes on.
    func testHistoryThatDoesNotOpenWithTheKeyIsKeptAside() throws {
        let files = files("history")
        let foreign = try XCTUnwrap(AES.GCM.seal(Data("[]".utf8), using: SymmetricKey(size: .bits256)).combined)
        try foreign.write(to: files.mainURL)

        let store = TranscriptHistoryStore(retention: .day, files: files)
        store.add("Neu", workflow: .tapTalk)

        let names = try FileManager.default.contentsOfDirectory(atPath: folder.path)
        XCTAssertTrue(names.contains { $0.hasPrefix(".history.unreadable-") })
        guard case .value(let stored) = files.readMain([TranscriptHistoryEntry].self) else { return XCTFail("main file") }
        XCTAssertEqual(stored.map(\.text), ["Neu"])
    }

    // MARK: Meetings

    /// The result of a meeting evaluated without the key is only in memory, and the store says
    /// so. Its unencrypted recording goes all the same, with and without a locked main file.
    func testAMeetingEvaluatedWithoutTheKeyLeavesNoRecordingBehind() throws {
        let files = files("meetings")
        for hasMain in [false, true] {
            if hasMain {
                keys.fileKeyAvailable = true
                try files.writeMain([meeting("Vorher", minutesAgo: 60)])
            }
            let before = try names()
            let sealedMain = contents(files.mainURL)

            keys.fileKeyAvailable = false
            let store = MeetingStore(files: files)
            XCTAssertTrue(store.isMemoryOnly, "known before the recording starts")
            XCTAssertFalse(store.hasUnsavedResults)
            var today = meeting("Heute", minutesAgo: 0, status: .pending)
            XCTAssertFalse(store.upsert(today))
            let audio = try recording(of: today)

            today.status = .done
            today.summary = "Vertraulich"
            XCTAssertTrue(store.storeEvaluated(today))

            XCTAssertEqual(audio.filter(exists), [])
            XCTAssertEqual(store.meeting(id: today.id), today)
            XCTAssertTrue(store.isMemoryOnly)
            XCTAssertTrue(store.hasUnsavedResults)
            XCTAssertEqual(try names(), before)
            XCTAssertEqual(contents(files.mainURL), sealedMain)

            // Nothing comes back after a quit.
            XCTAssertEqual(MeetingStore(files: files).meetings, [])
        }
    }

    /// With the key, only a write that failed keeps the recording.
    func testAFailedWriteKeepsTheRecording() throws {
        let files = files("meetings")
        let store = MeetingStore(files: files)
        let today = meeting("Heute", minutesAgo: 0)
        let audio = try recording(of: today)
        // A folder with content in the place of the file: every write fails.
        try FileManager.default.createDirectory(at: files.mainURL.appendingPathComponent("x"), withIntermediateDirectories: true)
        XCTAssertFalse(store.storeEvaluated(today))
        XCTAssertEqual(audio.filter(exists), audio)
        XCTAssertFalse(store.isMemoryOnly)

        try FileManager.default.removeItem(at: files.mainURL)
        XCTAssertTrue(store.storeEvaluated(today))
        XCTAssertEqual(audio.filter(exists), [])
        XCTAssertEqual(MeetingStore(files: files).meetings, [today])
    }

    /// A key that comes back while the write fails: the recording is not taken for one whose
    /// result is safe, and the result waits for the next save.
    func testAFailedWriteAfterTheKeyIsBackKeepsTheRecordingToo() throws {
        let files = files("meetings")
        keys.fileKeyAvailable = false
        let store = MeetingStore(files: files)
        let today = meeting("Heute", minutesAgo: 0)
        let audio = try recording(of: today)

        keys.fileKeyAvailable = true
        try FileManager.default.createDirectory(at: files.mainURL.appendingPathComponent("x"), withIntermediateDirectories: true)
        XCTAssertFalse(store.storeEvaluated(today))
        XCTAssertEqual(audio.filter(exists), audio)
        XCTAssertTrue(store.isMemoryOnly)

        try FileManager.default.removeItem(at: files.mainURL)
        store.saveIfKeyIsBack()
        XCTAssertFalse(store.isMemoryOnly)
        XCTAssertEqual(MeetingStore(files: files).meetings, [today])
    }

    /// Without another meeting nothing else would save: opening the menu and quitting do.
    func testResultsInMemoryAreSavedOnceTheKeyIsBack() throws {
        let files = files("meetings")
        try files.writeMain([meeting("Vorher", minutesAgo: 60)])
        keys.fileKeyAvailable = false
        let store = MeetingStore(files: files)
        XCTAssertTrue(store.storeEvaluated(meeting("Heute", minutesAgo: 0)))
        store.saveIfKeyIsBack()
        XCTAssertTrue(store.isMemoryOnly)

        keys.fileKeyAvailable = true
        store.saveIfKeyIsBack()
        XCTAssertFalse(store.isMemoryOnly)
        XCTAssertEqual(store.meetings.map(\.title), ["Heute", "Vorher"])
        XCTAssertEqual(MeetingStore(files: files).meetings.map(\.title), ["Heute", "Vorher"])
        XCTAssertThrowsError(try readableByAnyProcess(MeetingRecord.self, at: files.mainURL))
    }

    /// Like the recordings: every write replaces the file, and its mark with it.
    func testTheListOfWaitingRecordingsStaysOutOfBackups() throws {
        let files = files("meetings")
        keys.fileKeyAvailable = false
        let store = MeetingStore(files: files)
        for minutes in [10.0, 5.0] {
            let waiting = meeting("Wartet", minutesAgo: minutes, status: .pending)
            _ = try recording(of: waiting)
            store.upsert(waiting)
            let list = URL(fileURLWithPath: folder.appendingPathComponent(".meetings-waiting").path)
            XCTAssertEqual(try list.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup, true)
        }
    }

    /// A recording not evaluated before the app quit still waits at the next launches, also next
    /// to a side file. The list on disk says no more than the recording itself.
    func testAWaitingRecordingWithoutTheKeyOutlivesAQuit() throws {
        let files = files("meetings")
        let list = folder.appendingPathComponent(".meetings-waiting")
        try writeWithMachineKey([meeting("Aus der Seitendatei", minutesAgo: 90)], to: files.pendingURL)
        keys.fileKeyAvailable = false
        var waiting = meeting("K\u{00FC}ndigung M\u{00FC}ller", minutesAgo: 10, status: .pending)
        waiting.liveNotes = "Vertraulich"
        waiting.speakerMarks = [SpeakerMark(time: 1, name: "M\u{00FC}ller")]
        MeetingStore(files: files).upsert(waiting)
        let audio = try recording(of: waiting)
        let orphan = try recording(of: meeting("Ohne Eintrag", minutesAgo: 5))

        let keysOnDisk = try XCTUnwrap(JSONSerialization.jsonObject(with: XCTUnwrap(contents(list))) as? [[String: Any]])
        XCTAssertEqual(keysOnDisk.map { Set($0.keys) }, [["id", "createdAt", "duration"]])

        for available in [false, true] {
            keys.fileKeyAvailable = available
            let next = MeetingStore(files: files)
            XCTAssertEqual(next.meetings.map(\.id).first, waiting.id)
            XCTAssertEqual(next.meetings.map(\.title), [MeetingRecord.title(startedAt: waiting.createdAt), "Aus der Seitendatei"])
            XCTAssertEqual(next.meeting(id: waiting.id)?.status, .pending)
            XCTAssertEqual(audio.filter(exists), audio)
            XCTAssertEqual(orphan.filter(exists), [], "a recording nobody waits for goes as before")
        }
        XCTAssertFalse(exists(list))
        XCTAssertFalse(exists(files.pendingURL))
    }

    /// Its 30 days count from the recording, however often the app starts without the key.
    func testAWaitingRecordingWithoutTheKeyGoesAfterThirtyDays() throws {
        let files = files("meetings")
        keys.fileKeyAvailable = false
        let old = meeting("Alt", minutesAgo: 31 * 24 * 60, status: .pending)
        MeetingStore(files: files).upsert(old)
        let audio = try recording(of: old)
        _ = MeetingStore(files: files)
        XCTAssertEqual(audio.filter(exists), [])
        XCTAssertEqual(MeetingStore(files: files).meetings, [])
    }

    /// Like the history: a deleted meeting leaves the files of earlier builds without the key.
    func testDeletingAMeetingWithoutTheKeyReachesTheFilesOfEarlierBuilds() throws {
        let files = files("meetings")
        for url in [files.mainURL, files.pendingURL] {
            let name = url.lastPathComponent
            let deleted = meeting("Geheim", minutesAgo: 20)
            let kept = meeting("Bleibt", minutesAgo: 30)
            try writeWithMachineKey([deleted, kept], to: url)

            keys.fileKeyAvailable = false
            let store = MeetingStore(files: files)
            XCTAssertTrue(store.storeEvaluated(meeting("Neu", minutesAgo: 0)))
            store.rename(id: kept.id, to: "Neuer Name")
            store.delete(id: deleted.id)

            XCTAssertEqual(store.meetings.map(\.title), ["Neu", "Neuer Name"], name)
            XCTAssertEqual(try readableByAnyProcess(MeetingRecord.self, at: url), [kept], "\(name): nothing new goes in")
            XCTAssertEqual(MeetingStore(files: files).meetings, [kept], name)

            store.delete(id: kept.id)
            XCTAssertEqual(try readableByAnyProcess(MeetingRecord.self, at: url), [], name)
            try FileManager.default.removeItem(at: url)
        }
    }

    /// A side file of an earlier build next to a locked main file, merged once the key is back.
    func testAMeetingSideFileOfAnEarlierBuildIsMerged() throws {
        let files = files("meetings")
        try files.writeMain([meeting("Vorher", minutesAgo: 60)])
        try writeWithMachineKey([meeting("Heute", minutesAgo: 0)], to: files.pendingURL)

        keys.fileKeyAvailable = false
        XCTAssertEqual(MeetingStore(files: files).meetings.map(\.title), ["Heute"])

        keys.fileKeyAvailable = true
        let merged = MeetingStore(files: files)
        XCTAssertEqual(merged.meetings.map(\.title), ["Heute", "Vorher"])
        XCTAssertFalse(merged.isMemoryOnly)
        XCTAssertEqual(try names(), [".meetings"])
    }

    func testMeetingsMergeOnceTheKeyIsBackInTheSameSession() throws {
        let files = files("meetings")
        let earlier = MeetingRecord(id: UUID(), createdAt: Date().addingTimeInterval(-3600), title: "Vorher", duration: 600, status: .done)
        try files.writeMain([earlier])

        keys.fileKeyAvailable = false
        let store = MeetingStore(files: files)
        var today = MeetingRecord(id: UUID(), createdAt: Date(), title: "Heute", duration: 900, status: .pending)
        XCTAssertFalse(store.upsert(today))
        keys.fileKeyAvailable = true
        today.status = .done
        XCTAssertTrue(store.upsert(today))

        XCTAssertEqual(store.meetings.map(\.title), ["Heute", "Vorher"])
        XCTAssertEqual(store.meeting(id: today.id)?.status, .done)
        XCTAssertNil(contents(files.pendingURL))
    }

    /// Review of #70: a side file this build cannot read (another Mac's machine key) was
    /// overwritten or removed by the next save. It is moved aside now, for both stores.
    func testUnreadableSideFileIsKeptAside() throws {
        let unreadable = Data("sealed with another Mac's key".utf8)
        for name in ["history", "meetings"] {
            let files = files(name)
            try unreadable.write(to: files.pendingURL)

            keys.fileKeyAvailable = name == "history"
            if name == "history" {
                let store = TranscriptHistoryStore(retention: .day, files: files)
                store.add("Neu", workflow: .tapTalk)
            } else {
                let store = MeetingStore(files: files)
                XCTAssertFalse(store.upsert(MeetingRecord(id: UUID(), createdAt: Date(), title: "Neu", duration: 60, status: .done)))
            }

            let aside = try FileManager.default.contentsOfDirectory(atPath: folder.path)
                .filter { $0.hasPrefix(".\(name)-pending.unreadable-") }
            XCTAssertEqual(aside.count, 1, name)
            XCTAssertEqual(contents(folder.appendingPathComponent(aside[0])), unreadable, name)
        }
    }

    /// The side file wins for the same id (it is newer), newest first.
    func testMergeKeepsTheNewerRecord() {
        let id = UUID()
        let main = [entry("Alt", minutesAgo: 10), TranscriptHistoryEntry(id: id, createdAt: Date(), workflow: .tapTalk, text: "Erste Fassung")]
        let pending = [TranscriptHistoryEntry(id: id, createdAt: Date(), workflow: .tapTalk, text: "Zweite Fassung")]
        let merged = LockedOutMerge.merged(main, pending, date: \.createdAt)
        XCTAssertEqual(merged.map(\.text), ["Zweite Fassung", "Alt"])
    }
}
