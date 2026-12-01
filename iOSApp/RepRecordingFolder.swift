import AppCore
import Foundation

/// Rep-counting recordings from the watch (only with "Help improve rep counting" on): kept on this iPhone, shared
/// only with "Prepare all recordings for sharing", deleted with "Delete all data".
enum RepRecordingFolder {
    static var url: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("RepRecordings", isDirectory: true)
    }

    /// From the WatchConnectivity queue. Only a file that decodes is kept, under its own name.
    static func save(_ data: Data) {
        guard let batch = RepRecordingBatch.decode(data) else { return }
        do {
            try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
            try data.write(to: url.appendingPathComponent(batch.fileName), options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        } catch {
            // Tuning data only.
        }
    }

    static func files() -> [URL] {
        let files = (try? FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: nil)) ?? []
        return files.filter { $0.pathExtension == "json" }.sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    static func deleteAll() {
        try? FileManager.default.removeItem(at: url)
    }
}
