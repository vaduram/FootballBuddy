import Foundation

/// The sessions of a backup restore that are still to save, kept on the device while the restore runs so that a kill
/// in the background does not lose them (docs/PERFORMANCE.md, backup restore). Written when the session part of a
/// restore starts, deleted when it ends; the app keeps it out of backups and never sends it anywhere.
///
/// Layout: magic `FBR1`, the counters as one JSON block, the record count, then every record in the compact form as a
/// length-prefixed block. A record that no longer decodes is dropped; the others still resume.
public struct PendingRestoreFile: Sendable {
    /// Every session of the restore, saved ones included (`SessionRestore.total`).
    public var total: Int
    public var alreadyOnPhone: Int
    public var skippedSessions: Int
    public var skippedEntries: Int
    /// Sessions not saved when the file was written.
    public var records: [SessionRecord]

    public init(total: Int, alreadyOnPhone: Int, skippedSessions: Int, skippedEntries: Int, records: [SessionRecord]) {
        self.total = total
        self.alreadyOnPhone = alreadyOnPhone
        self.skippedSessions = skippedSessions
        self.skippedEntries = skippedEntries
        self.records = records
    }

    private static let magic = Data([0x46, 0x42, 0x52, 0x31])

    private struct Counters: Codable {
        var total: Int
        var alreadyOnPhone: Int
        var skippedSessions: Int
        var skippedEntries: Int
    }

    public func encoded() throws -> Data {
        var writer = ByteWriter()
        Self.magic.forEach { writer.byte($0) }
        let counters = Counters(total: total, alreadyOnPhone: alreadyOnPhone, skippedSessions: skippedSessions,
                                skippedEntries: skippedEntries)
        writer.bytes(try JSONEncoder().encode(counters))
        writer.varint(UInt64(records.count))
        for record in records {
            writer.bytes(try CompactSessionCodec.encode(record))
        }
        return writer.data
    }

    public init(decoding data: Data) throws {
        guard data.prefix(Self.magic.count) == Self.magic else { throw BinaryFormatError.malformed }
        var reader = ByteReader(data.dropFirst(Self.magic.count))
        let counters = try JSONDecoder().decode(Counters.self, from: try reader.bytes())
        let count = try reader.count()
        var records: [SessionRecord] = []
        records.reserveCapacity(count)
        for _ in 0..<count {
            let block = try reader.bytes()
            if let record = try? CompactSessionCodec.decode(block) { records.append(record) }
        }
        self.init(total: counters.total, alreadyOnPhone: counters.alreadyOnPhone,
                  skippedSessions: counters.skippedSessions, skippedEntries: counters.skippedEntries, records: records)
    }
}

/// The one file of `PendingRestoreFile` in a directory, written atomically.
public struct PendingRestoreStore: Sendable {
    public let url: URL

    public init(url: URL) {
        self.url = url
    }

    public var exists: Bool { FileManager.default.fileExists(atPath: url.path) }

    public func save(_ file: PendingRestoreFile) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try file.encoded().write(to: url, options: .atomic)
    }

    /// `nil` when there is no file or it cannot be read; an unreadable one is removed, so it does not wait forever.
    public func load() -> PendingRestoreFile? {
        guard exists else { return nil }
        if let data = try? Data(contentsOf: url), let file = try? PendingRestoreFile(decoding: data) {
            return file
        }
        remove()
        return nil
    }

    public func remove() {
        try? FileManager.default.removeItem(at: url)
    }
}
