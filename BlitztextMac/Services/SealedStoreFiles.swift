import Foundation

/// The files of a store sealed with the Keychain file key: the history and the meetings.
///
/// While the Keychain does not give the key (a denied prompt, a Jamf restart outside the user's
/// session, a locked keychain), nothing new is written: the store keeps what is recorded then in
/// memory, tells the user (`isMemoryOnly`) and saves it once the key is there again. A main file
/// that does not open stays as it is until then. Tests pass their own folder and keys.
///
/// [CM-CUSTOM F8] Earlier builds sealed a side file (`pendingURL`), or a new main file, with the
/// machine key in that case, which any process on this Mac can compute. Those files are still
/// read; with the key, the side file is merged into the main file and removed. Until then they
/// only ever lose records (`dropDeleted`).
struct SealedStoreFiles {
    let mainURL: URL
    let pendingURL: URL
    /// Throws `KeychainError.keyUnavailable` without the key.
    var seal: (Data) throws -> Data
    /// Passes the content of a file sealed with a machine-derived key through the closure and
    /// seals it with that key again (`KeychainService.editedLegacy`).
    var editLegacy: (Data, (Data) -> Data?) -> Data?
    var open: (Data) -> Data?
    var keyIsUnavailable: () -> Bool
    /// Moves a main file still sealed with a machine-derived key to the Keychain key.
    var migrateLegacy: (URL) -> Void

    enum Read<Value> {
        case missing
        case value(Value)
        case unreadable
    }

    func readMain<Value: Decodable>(_ type: Value.Type) -> Read<Value> {
        read(type, at: mainURL)
    }

    /// Nil when there is no side file. One this build cannot read (another Mac's machine key,
    /// a later format) is moved aside first, so no later save overwrites or removes it: it may
    /// hold meetings whose audio is already gone.
    func readPending<Value: Decodable>(_ type: Value.Type, now: Date = Date()) -> Value? {
        switch read(type, at: pendingURL) {
        case .value(let value):
            return value
        case .missing:
            return nil
        case .unreadable:
            moveAside(pendingURL, now: now)
            return nil
        }
    }

    func writeMain<Value: Encodable>(_ value: Value) throws {
        try FileManager.default.createDirectory(at: mainURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try seal(try JSONEncoder().encode(value)).write(to: mainURL, options: .atomic)
    }

    enum Save {
        case onDisk
        /// The Keychain gives no key: the records are only in memory.
        case withoutKey
        /// The key is there, the write failed (a full disk).
        case failed
    }

    /// Writes all records of a store.
    /// - Parameter isLockedOut: The main file did not open without the key. It stays untouched.
    func save<Record: Codable & Identifiable>(_ records: [Record], isLockedOut: Bool) -> Save {
        if !isLockedOut {
            do {
                try writeMain(records)
                removePending()
                return .onDisk
            } catch KeychainError.keyUnavailable {
                // Below.
            } catch {
                return .failed
            }
        }
        dropDeleted(from: isLockedOut ? [pendingURL] : [mainURL, pendingURL], keeping: records)
        return .withoutKey
    }

    /// Without the key, a record that was deleted or expired still has to leave the files an
    /// earlier build sealed with a machine-derived key: any process on this Mac can open them.
    /// Only takes out what is not in `records`; what stays is what the file already held, and
    /// nothing new or changed goes in. A file sealed with the Keychain key does not open here
    /// and stays as it is.
    private func dropDeleted<Record: Codable & Identifiable>(from urls: [URL], keeping records: [Record]) {
        let kept = Set(records.map(\.id))
        for url in urls {
            guard let sealed = try? Data(contentsOf: url) else { continue }
            let smaller = editLegacy(sealed) { data in
                guard let stored = try? JSONDecoder().decode([Record].self, from: data) else { return nil }
                let left = stored.filter { kept.contains($0.id) }
                return left.count < stored.count ? try? JSONEncoder().encode(left) : nil
            }
            try? smaller?.write(to: url, options: .atomic)
        }
    }

    func removeMain() {
        try? FileManager.default.removeItem(at: mainURL)
    }

    func removePending() {
        try? FileManager.default.removeItem(at: pendingURL)
    }

    /// A main file that does not open although the key is there (another Mac's key, a later
    /// format): kept aside instead of being overwritten, so it can still be recovered.
    func moveMainAside(now: Date = Date()) {
        moveAside(mainURL, now: now)
    }

    private func moveAside(_ url: URL, now: Date) {
        let aside = url.deletingLastPathComponent()
            .appendingPathComponent(url.lastPathComponent + ".unreadable-\(Int(now.timeIntervalSince1970))")
        try? FileManager.default.moveItem(at: url, to: aside)
    }

    private func read<Value: Decodable>(_ type: Value.Type, at url: URL) -> Read<Value> {
        guard let stored = try? Data(contentsOf: url) else { return .missing }
        guard let data = open(stored), let value = try? JSONDecoder().decode(type, from: data) else { return .unreadable }
        return .value(value)
    }
}

extension SealedStoreFiles {
    /// Sealed with the Keychain file key only (`KeychainService`).
    static func keychain(main: URL, pending: URL) -> SealedStoreFiles {
        SealedStoreFiles(
            mainURL: main,
            pendingURL: pending,
            seal: KeychainService.sealData,
            editLegacy: KeychainService.editedLegacy,
            open: KeychainService.openData,
            keyIsUnavailable: { KeychainService.fileKeyIsUnavailable },
            migrateLegacy: { KeychainService.migrateIfLegacy(at: $0) }
        )
    }

    static var history: SealedStoreFiles {
        keychain(main: AppSupportPaths.historyURL, pending: AppSupportPaths.historyPendingURL)
    }
}

/// Records kept in memory or in a side file without the key, merged into the ones of the main
/// file: for the same id they win (they are newer), newest first.
enum LockedOutMerge {
    static func merged<Record: Identifiable>(
        _ main: [Record], _ pending: [Record], date: (Record) -> Date
    ) -> [Record] where Record.ID: Hashable {
        let pendingIDs = Set(pending.map(\.id))
        return (pending + main.filter { !pendingIDs.contains($0.id) })
            .sorted { date($0) > date($1) }
    }
}
