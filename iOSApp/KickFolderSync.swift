import AppCore
import SwiftUI
import UniformTypeIdentifiers

/// "Send automatically": the folder the player picked, its state on this iPhone and the writing into it (`KickFolder` in AppCore).
enum KickFolderFiles {
    /// Its own file, so the bookmark and the ledger are in no backup file the app makes.
    private static var url: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("KickFolder.json")
    }

    static func load() -> KickFolderState? {
        (try? Data(contentsOf: url)).flatMap { try? JSONDecoder().decode(KickFolderState.self, from: $0) }
    }

    static func save(_ state: KickFolderState) {
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? JSONEncoder().encode(state).write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    static func forget() {
        try? FileManager.default.removeItem(at: url)
    }

    /// The bookmark of a folder the picker has just returned.
    static func bookmark(of folder: URL) throws -> Data {
        let scoped = folder.startAccessingSecurityScopedResource()
        defer { if scoped { folder.stopAccessingSecurityScopedResource() } }
        return try folder.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil)
    }

    enum Outcome: Sendable {
        /// With a new bookmark when the old one was stale.
        case written(renewed: Data?)
        /// Nothing to send in it.
        case empty
        /// It cannot be read now; left waiting.
        case unreadable
        case failed
    }

    enum Source: Sendable {
        case session(StoredRecord)
        case recording(URL)
    }

    /// Reads, encodes and writes one file. Megabytes and a coordinated write, so never on the main thread.
    static func send(_ source: Source, player: Int, bookmark: Data) -> Outcome {
        let file: (name: String, data: Data)
        do {
            switch source {
            case .session(let stored):
                guard let made = try KickFolder.file(for: stored.decode(), player: player) else { return .empty }
                file = made
            case .recording(let url):
                guard let recording = KickRecording.decode(try Data(contentsOf: url)) else { return .unreadable }
                file = try KickFolder.file(for: recording, player: player)
            }
        } catch {
            return .unreadable
        }
        do {
            return .written(renewed: try write(file.data, name: file.name, bookmark: bookmark))
        } catch {
            return .failed
        }
    }

    private static func write(_ data: Data, name: String, bookmark: Data) throws -> Data? {
        var stale = false
        let folder = try URL(resolvingBookmarkData: bookmark, bookmarkDataIsStale: &stale)
        guard folder.startAccessingSecurityScopedResource() else { throw CocoaError(.fileWriteNoPermission) }
        defer { folder.stopAccessingSecurityScopedResource() }
        var coordination: NSError?
        var writing: (any Error)?
        NSFileCoordinator().coordinate(writingItemAt: folder.appendingPathComponent(name), options: .forReplacing,
                                       error: &coordination) { url in
            do { try data.write(to: url, options: .atomic) } catch { writing = error }
        }
        if let error = coordination ?? writing { throw error }
        return stale ? try? folder.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil) : nil
    }
}

/// The row under "Share collected kick data": choose the folder, what has been written, turn it off.
struct KickFolderRow: View {
    @Environment(AppModel.self) private var model
    @State private var picking = false
    @State private var pickFailed = false

    var body: some View {
        let s = KickStrings.current
        VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: s.autoTitle)
            if let folder = model.kickFolder {
                Text(verbatim: s.autoCounts(folder.sent, model.kickFolderWaiting))
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
                if let last = folder.lastWritten {
                    Text(verbatim: s.autoLast(folder.folderName, last.formatted(date: .abbreviated, time: .shortened)))
                        .font(.footnote)
                        .foregroundStyle(Theme.secondary)
                }
                if folder.failed || pickFailed {
                    Text(verbatim: s.autoFailed).font(.footnote)
                    button(s.chooseAgain) { picking = true }
                }
                button(s.autoOff) { model.forgetKickFolder() }
                Text(verbatim: s.autoOffNote)
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
            } else {
                Text(verbatim: s.autoText)
                    .font(.footnote)
                    .foregroundStyle(Theme.secondary)
                if pickFailed { Text(verbatim: s.autoFailed).font(.footnote) }
                button(s.chooseFolder) { picking = true }
            }
        }
        .fileImporter(isPresented: $picking, allowedContentTypes: [.folder]) { result in
            guard case .success(let url) = result else { return }
            pickFailed = !model.chooseKickFolder(url)
        }
    }

    private func button(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(verbatim: title).frame(minHeight: 44)
        }
        .buttonStyle(.borderless)
    }
}
