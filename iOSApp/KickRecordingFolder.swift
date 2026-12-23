import AppCore
import SwiftUI

/// Kick recordings from the watch (`KickRecording`): kept on this iPhone, shared only by the player, deleted with "Delete all data".
enum KickRecordingFolder {
    static var url: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("KickRecordings", isDirectory: true)
    }

    /// From the WatchConnectivity queue. Only a file that decodes is kept, under its own name.
    static func save(_ data: Data) {
        guard let recording = KickRecording.decode(data) else { return }
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        try? data.write(to: url.appendingPathComponent(recording.fileName), options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    static func files() -> [URL] {
        let files = (try? FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: nil)) ?? []
        return files.filter { $0.pathExtension == "json" }.sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    static func deleteAll() {
        try? FileManager.default.removeItem(at: url)
    }
}

/// "Share kick recordings (4)" under the kick data switch; files that arrive while it is open are added. Without a file it says
/// so: an empty row would also never start its `.task`, and the files would stay hidden.
struct KickRecordingsRow: View {
    let demo: Bool
    @State private var files: [URL] = []

    var body: some View {
        HStack {
            if files.isEmpty {
                Text(verbatim: KickStrings.current.noRecordings).foregroundStyle(Theme.secondary)
            } else {
                ShareLink(items: files) { Text(verbatim: KickStrings.current.share(files.count)) }
            }
        }
        .task {
            while !Task.isCancelled {
                // The recordings on this iPhone belong to the real app; the demo only shows the row filled.
                files = demo ? ["a", "b"].map { URL(fileURLWithPath: "/demo-\($0).json") } : KickRecordingFolder.files()
                try? await Task.sleep(for: .seconds(3))
            }
        }
    }
}
