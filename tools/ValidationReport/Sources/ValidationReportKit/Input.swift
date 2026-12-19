import AppCore
import Foundation

public enum InputError: Error, CustomStringConvertible {
    case unreadable(String)
    case noSessions
    case noSuchSession(String)
    case ambiguous(String)

    public var description: String {
        switch self {
        case .unreadable(let message): "Cannot read the file: \(message)"
        case .noSessions: "The file holds no session."
        case .noSuchSession(let selector): "No session matches '\(selector)'. Use --list."
        case .ambiguous(let selector): "'\(selector)' matches more than one session. Use a longer id or the index."
        }
    }
}

public struct LoadedSessions {
    /// Oldest first; the index the player sees in `--list` is the position here plus one.
    public var sessions: [SessionRecord]
    /// Sessions of a backup that no longer decode.
    public var skipped: Int
}

/// Reads a `.footballbuddy` backup or one session file with AppCore's own decoding. Nothing is written or sent.
public enum SessionSource {
    public static func load(_ url: URL) throws -> LoadedSessions {
        let data: Data
        do { data = try Data(contentsOf: url) } catch { throw InputError.unreadable("\(error)") }
        do {
            if BackupArchive.isBackup(data) {
                let reading = try BackupArchive.read(data)
                return LoadedSessions(sessions: reading.contents.sessions.sorted { $0.startDate < $1.startDate },
                                      skipped: reading.skippedSessions + reading.skippedEntries)
            }
            return LoadedSessions(sessions: [try SessionCodec.decode(data)], skipped: 0)
        } catch let error as InputError {
            throw error
        } catch {
            throw InputError.unreadable("\(error)")
        }
    }

    /// `nil` picks the newest session; a number up to the session count is the 1-based index of `--list`; anything else is the start of the id.
    public static func choose(_ sessions: [SessionRecord], selector: String?) throws -> (index: Int, record: SessionRecord) {
        guard !sessions.isEmpty else { throw InputError.noSessions }
        guard let selector, !selector.isEmpty else { return (sessions.count, sessions[sessions.count - 1]) }
        if let number = Int(selector), (1...sessions.count).contains(number) {
            return (number, sessions[number - 1])
        }
        let matches = sessions.indices.filter { sessions[$0].id.uuidString.lowercased().hasPrefix(selector.lowercased()) }
        guard let first = matches.first else { throw InputError.noSuchSession(selector) }
        guard matches.count == 1 else { throw InputError.ambiguous(selector) }
        return (first + 1, sessions[first])
    }

    public static func listing(_ sessions: [SessionRecord]) -> String {
        let formatter = ISO8601DateFormatter()
        return sessions.enumerated().map { index, record in
            let receiver = record.locations.filter { $0.speed != nil }.count
            return "\(index + 1)\t\(formatter.string(from: record.startDate))\t\(record.id.uuidString.prefix(8).lowercased())\t"
                + "\(record.kind.rawValue)\t\(record.details.name)\tfixes \(record.locations.count) (receiver speed \(receiver))\t"
                + "heart rate \(record.heartRates.count)\t\(record.watchModel ?? "-")"
        }.joined(separator: "\n")
    }
}
