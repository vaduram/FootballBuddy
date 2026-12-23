import AppCore
import SwiftUI
import UniformTypeIdentifiers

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

/// One row under the kick data switch: everything collected as one file. The file is made only when the player shares it.
struct KickDataShareRow: View {
    @Environment(AppModel.self) private var model
    @State private var counts = (recordings: 0, sessions: 0)

    var body: some View {
        let s = KickStrings.current
        HStack {
            if counts.recordings + counts.sessions == 0 {
                Text(verbatim: s.nothingToShare).foregroundStyle(Theme.secondary)
            } else {
                ShareLink(item: KickDataFile { [model] in try await model.writeKickDataExport() },
                          preview: SharePreview(s.shareAll)) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(verbatim: s.shareAll)
                        Text(verbatim: s.shareCounts(counts.sessions, counts.recordings))
                            .font(.footnote)
                            .foregroundStyle(Theme.secondary)
                    }
                }
            }
        }
        // Recordings arrive from the watch while the screen is open.
        .task {
            while !Task.isCancelled {
                counts = await model.kickDataCounts()
                try? await Task.sleep(for: .seconds(10))
            }
        }
    }
}

private struct KickDataFile: Transferable {
    let write: @Sendable () async throws -> URL

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .json) { file in SentTransferredFile(try await file.write()) }
    }
}

/// Said once, before anything is collected under the default: what, where it stays, what it costs.
struct KickNoticeSheet: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let s = KickStrings.current
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Image(systemName: "soccerball").font(.largeTitle).foregroundStyle(Theme.accent).accessibilityHidden(true)
                Text(verbatim: s.noticeTitle).font(.title2.bold()).accessibilityAddTraits(.isHeader)
                Text(verbatim: s.noticeText).foregroundStyle(Theme.secondary)
                Button { model.answerKickNotice(turnOff: false) } label: {
                    Text(verbatim: "OK")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .background(Theme.accentFill, in: RoundedRectangle(cornerRadius: Corner.row))
                        .foregroundStyle(Theme.onAccent)
                }
                .buttonStyle(.press)
                Button { model.answerKickNotice(turnOff: true) } label: {
                    Text(verbatim: s.turnOff).frame(maxWidth: .infinity, minHeight: 44)
                }
                .foregroundStyle(Theme.secondary)
            }
            .padding(24)
        }
        .background(Theme.background)
        .presentationDetents([.medium, .large])
        .interactiveDismissDisabled()
    }
}
