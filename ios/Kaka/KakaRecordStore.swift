import Foundation

enum KakaRecordStore {
    struct Snapshot: Codable, Sendable {
        let revision: Int
        let recordJSON: String?
    }

    enum Failure: Error {
        case invalidRecord
        case writeConflict
    }

    private static let limit = 512 * 1024

    static func read(accountID: UUID) throws -> Snapshot {
        let file = try recordURL(accountID)
        do {
            guard let size = try file.resourceValues(forKeys: [.fileSizeKey]).fileSize,
                  size <= 2 * limit else { throw Failure.invalidRecord }
            let data = try Data(contentsOf: file)
            let snapshot = try JSONDecoder().decode(Snapshot.self, from: data)
            guard snapshot.revision > 0, let recordJSON = snapshot.recordJSON else {
                throw Failure.invalidRecord
            }
            var record = try parse(recordJSON)
            // Retire legacy account mirrors in place. Only the writing style is device-owned.
            let profile = record["profile"] as? [String: String]
            guard record["following"] != nil || record["recentVoiceRoomIDs"] != nil ||
                    profile?["name"] != nil || profile?["bio"] != nil else {
                try validate(record)
                return snapshot
            }
            record.removeValue(forKey: "following")
            record.removeValue(forKey: "recentVoiceRoomIDs")
            guard let style = profile?["style"] else { throw Failure.invalidRecord }
            record["profile"] = ["style": style]
            try validate(record)
            let cleaned = try JSONSerialization.data(withJSONObject: record, options: [.sortedKeys])
            guard cleaned.count <= limit else { throw Failure.invalidRecord }
            let migrated = Snapshot(revision: snapshot.revision, recordJSON: String(decoding: cleaned, as: UTF8.self))
            try persist(migrated, to: file)
            return migrated
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile || error.code == .fileNoSuchFile {
            return Snapshot(revision: 0, recordJSON: nil)
        }
    }

    static func write(_ recordJSON: String, ifRevision revision: Int, accountID: UUID) throws -> Snapshot {
        try validate(parse(recordJSON))
        let previous = try read(accountID: accountID)
        guard previous.revision == revision, revision < Int.max else {
            throw Failure.writeConflict
        }
        let updated = Snapshot(revision: revision + 1, recordJSON: recordJSON)
        try persist(updated, to: recordURL(accountID))
        return updated
    }

    private static func persist(_ snapshot: Snapshot, to url: URL) throws {
        let data = try JSONEncoder().encode(snapshot)
        guard data.count <= 2 * limit else { throw Failure.invalidRecord }
        try data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    static func remove(accountID: UUID) throws {
        do {
            try FileManager.default.removeItem(at: recordURL(accountID))
        } catch let error as CocoaError where error.code == .fileNoSuchFile {
            return
        }
    }

    private static func recordURL(_ accountID: UUID) throws -> URL {
        let fm = FileManager.default
        var root = try fm.url(for: .applicationSupportDirectory, in: .userDomainMask,
                              appropriateFor: nil, create: true)
            .appendingPathComponent("Kaka/State", isDirectory: true)
        try fm.createDirectory(at: root, withIntermediateDirectories: true)
        var attributes = URLResourceValues()
        attributes.isExcludedFromBackup = true
        try root.setResourceValues(attributes)
        let file = "studio-v1-\(accountID.uuidString.lowercased()).json"
        return root.appendingPathComponent(file)
    }

    private static func parse(_ json: String) throws -> [String: Any] {
        guard json.utf8.count <= limit,
              let record = try JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any] else {
            throw Failure.invalidRecord
        }
        return record
    }

    private static func validate(_ object: [String: Any]) throws {
        guard Set(object.keys) == Set(["schema", "profile", "favorites", "notes", "scores", "reports"]),
              object["schema"] as? Int == 1,
              let profile = object["profile"] as? [String: String], profile.count == 1,
              let style = profile["style"], style.count <= 20,
              let favorites = object["favorites"] as? [String], favorites.count <= 64,
              let notes = object["notes"] as? [[String: Any]], notes.count <= 64,
              let scores = object["scores"] as? [[String: Any]], scores.count <= 40,
              let reports = object["reports"] as? [[String: Any]], reports.count <= 64 else {
            throw Failure.invalidRecord
        }
    }
}
