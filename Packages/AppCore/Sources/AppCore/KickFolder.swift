import Foundation

// "Send automatically": new kick data is written into a folder the player picked once (usually one the owner of the app
// shares with them in iCloud Drive). The app only writes files; iOS does the syncing, so "written" is all it knows.

/// One file to write: a stored session or a kick recording.
public struct KickFolderItem: Sendable, Hashable {
    public enum Source: Sendable, Hashable {
        case session(UUID)
        /// The file name under `KickRecordings/`.
        case recording(String)
    }

    public var source: Source

    public init(_ source: Source) { self.source = source }

    var key: String {
        switch source {
        case .session(let id): id.uuidString
        case .recording(let name): name
        }
    }
}

/// What the iPhone keeps about the folder, in its own file: not in the settings, so it never goes into a backup file.
public struct KickFolderState: Codable, Sendable, Equatable {
    /// The bookmark of the folder the player picked.
    public var bookmark: Data
    public var folderName: String
    public private(set) var written: Set<String> = []
    /// Opened once and found without wrist motion, so it is not opened again.
    public private(set) var empty: Set<String> = []
    public var lastWritten: Date?
    /// The last attempt could not write into the folder. It is tried again at the next chance.
    public var failed = false

    public init(bookmark: Data, folderName: String) {
        self.bookmark = bookmark
        self.folderName = folderName
    }

    public var sent: Int { written.count }

    /// What still has to be opened and written, in the order given.
    public func waiting(_ items: [KickFolderItem]) -> [KickFolderItem] {
        items.filter { !written.contains($0.key) && !empty.contains($0.key) }
    }

    public mutating func markWritten(_ item: KickFolderItem, at date: Date) {
        written.insert(item.key)
        lastWritten = date
        failed = false
    }

    public mutating func markEmpty(_ item: KickFolderItem) {
        empty.insert(item.key)
    }

    /// The item arrived again (the watch resent a session): it is written again, over the same file.
    public mutating func forget(_ item: KickFolderItem) {
        written.remove(item.key)
        empty.remove(item.key)
    }
}

public enum KickFolder {
    /// "kick-123456-20261223-1512-1a2b3c4d.json" (UTC, so a change of time zone keeps the name and a second write
    /// replaces the file).
    public static func fileName(player: Int, start: Date, id: UUID) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .current
        let c = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: start)
        func pad(_ value: Int?, _ width: Int = 2) -> String {
            let text = String(value ?? 0)
            return String(repeating: "0", count: max(0, width - text.count)) + text
        }
        let day = pad(c.year, 4) + pad(c.month) + pad(c.day)
        let time = pad(c.hour) + pad(c.minute)
        return "kick-\(player)-\(day)-\(time)-\(id.uuidString.prefix(8).lowercased()).json"
    }

    /// The file of one session; `nil` when it holds no wrist motion. Only strong-kick times (a restored backup has no
    /// windows) are not sent: they would replace the full file written before under the same name.
    public static func file(for record: SessionRecord, player: Int) throws -> (name: String, data: Data)? {
        guard let session = KickDataExport.Session(record), !session.windows.isEmpty || !session.strongKickWindows.isEmpty
        else { return nil }
        let export = KickDataExport(player: player, recordings: [], sessions: [session])
        return (fileName(player: player, start: record.startDate, id: record.id), try export.encoded())
    }

    public static func file(for recording: KickRecording, player: Int) throws -> (name: String, data: Data) {
        let export = KickDataExport(player: player, recordings: [recording], sessions: [])
        return (fileName(player: player, start: recording.start, id: recording.id), try export.encoded())
    }
}
