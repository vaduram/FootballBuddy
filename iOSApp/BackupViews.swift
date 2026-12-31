import AppCore
import os
import SwiftUI
import UniformTypeIdentifiers

/// A backup the player picked and has not confirmed yet.
struct PendingRestore: Identifiable {
    let id = UUID()
    let data: Data
    let summary: BackupSummary
}

/// A backup file made for the share sheet.
struct MadeBackup {
    let url: URL
    let sessions: Int
    let tooLarge: Bool
}

/// The `.footballbuddy` file on the iPhone: the AppCore archive inside LZFSE (Shared/TransferCompression).
enum BackupFile {
    static let contentType = UTType(exportedAs: "app.footballbuddy.player.backup", conformingTo: .data)

    static func data(_ contents: BackupContents) throws -> Data {
        try TransferCompression.compress(BackupArchive.encode(contents))
    }

    static func summary(_ data: Data) throws -> BackupSummary {
        try BackupArchive.summary(TransferCompression.decompress(data))
    }

    static func contents(_ data: Data) throws -> BackupArchive.Reading {
        try BackupArchive.read(TransferCompression.decompress(data))
    }

    /// The backup's pain log alone, for the restore sheet's agreement step (S7).
    static func painLog(_ data: Data) throws -> PainLog {
        try BackupArchive.painLog(TransferCompression.decompress(data))
    }

    /// A dated file in the temporary folder, ready for the share sheet.
    static func temporaryFile(_ data: Data, createdAt: Date) throws -> URL {
        let day = Calendar.current.isoDay(createdAt)
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("Football Buddy \(day).\(BackupArchive.fileExtension)")
        try data.write(to: url, options: .atomic)
        return url
    }

    /// The files made for the share sheet carry the pain log, and so do the copies of opened backups iOS left in the
    /// inbox; deleting the log deletes them too.
    static func removeTemporaryFiles() {
        let fileManager = FileManager.default
        for folder in [fileManager.temporaryDirectory] + inboxFolders {
            let files = (try? fileManager.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
            for file in files where file.pathExtension == BackupArchive.fileExtension {
                try? fileManager.removeItem(at: file)
            }
        }
    }

    /// A backup opened from Files, Mail or AirDrop arrives as the app's own copy (`LSSupportsOpeningDocumentsInPlace`
    /// is off) in `Documents/Inbox`, on newer iOS versions in `tmp/<bundle id>-Inbox`, and iOS never removes it.
    static var inboxFolders: [URL] {
        let fileManager = FileManager.default
        let documents = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let temporary = (try? fileManager.contentsOfDirectory(at: fileManager.temporaryDirectory, includingPropertiesForKeys: nil)) ?? []
        return [documents.appendingPathComponent("Inbox", isDirectory: true)]
            + temporary.filter { $0.lastPathComponent.hasSuffix("-Inbox") }
    }

    /// Once read, the copy goes: it is the whole backup, pain log included. Only a copy inside the app's own
    /// container is removed, never a file the player picked elsewhere.
    static func removeReceivedCopy(_ url: URL) {
        let folder = url.deletingLastPathComponent().lastPathComponent
        guard folder == "Inbox" || folder.hasSuffix("-Inbox") else { return }
        let home = URL(fileURLWithPath: NSHomeDirectory()).resolvingSymlinksInPath().path
        guard url.resolvingSymlinksInPath().path.hasPrefix(home + "/") else { return }
        try? FileManager.default.removeItem(at: url)
    }

    /// A file over `TransferCompression.maxFileBytes` is not read: empty data, which `prepareRestore` reports as not a backup.
    static func read(_ url: URL) -> Data? {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        let size = (try? url.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0
        if size > TransferCompression.maxFileBytes { return Data() }
        return try? Data(contentsOf: url)
    }
}

/// The latest backup in the app's iCloud Drive folder. Off (`isEnabled`), and not only for want of an entitlement: a
/// backup holds health data, which App Review 5.1.3(ii) keeps out of iCloud (docs/ICLOUD.md).
/// With SwiftData + CloudKit syncing devices on one Apple ID, this file is the fallback for a
/// fresh install and the bridge the player can copy to another account.
enum CloudBackup {
    static let containerIdentifier = "iCloud.app.footballbuddy.player"
    static let isEnabled = false
    static let fileName = "Latest.\(BackupArchive.fileExtension)"
    private static let log = Logger(subsystem: "app.footballbuddy.player", category: "backup")

    /// Apple asks not to look the container up on the main thread.
    static func fileURL() async -> URL? {
        await Task.detached(priority: .utility) {
            guard isEnabled, FileManager.default.ubiquityIdentityToken != nil,
                  let root = FileManager.default.url(forUbiquityContainerIdentifier: containerIdentifier) else { return nil }
            let folder = root.appendingPathComponent("Documents", isDirectory: true)
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            return folder.appendingPathComponent(fileName)
        }.value
    }

    /// Writes off the main thread (docs/PERFORMANCE.md V5).
    @discardableResult
    static func save(_ data: Data) async -> Bool {
        guard let url = await fileURL() else { return false }
        do {
            return try await Task.detached(priority: .utility) {
                var coordinationError: NSError?
                var writeError: Error?
                NSFileCoordinator().coordinate(writingItemAt: url, options: .forReplacing, error: &coordinationError) { target in
                    do { try data.write(to: target, options: .atomic) } catch { writeError = error }
                }
                if let error = coordinationError ?? writeError { throw error }
                return true
            }.value
        } catch {
            log.error("iCloud backup failed: \(error.localizedDescription, privacy: .public)")
            return false
        }
    }

    /// The backup in iCloud Drive, if there is one this device can read now.
    static func latest() async -> Data? {
        guard let url = await fileURL() else { return nil }
        return await Task.detached(priority: .utility) {
            try? FileManager.default.startDownloadingUbiquitousItem(at: url)
            var data: Data?
            NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: nil) { target in
                data = try? Data(contentsOf: target)
            }
            return data
        }.value
    }
}

/// Settings → Backup.
struct BackupSection: View {
    @Environment(AppModel.self) private var model
    @State private var backup: MadeBackup?
    @State private var making = false
    @State private var sharing = false
    @State private var importing = false
    @State private var cloudBackup: Data?

    var body: some View {
        Section {
            if let backup {
                Button {
                    sharing = true
                } label: {
                    Label("Share backup (\(backup.sessions) sessions)", systemImage: "square.and.arrow.up")
                }
                .sheet(isPresented: $sharing) {
                    ActivitySheet(url: backup.url) { completed, dismissed in
                        // A file over the reader's limit is not a backup the player can rely on.
                        if completed && !backup.tooLarge { model.noteBackup() }
                        if completed || dismissed { sharing = false }
                    }
                    .presentationDetents([.medium, .large])
                    .ignoresSafeArea()
                }
            } else {
                Button {
                    makeBackup()
                } label: {
                    HStack {
                        Text("Back up all data")
                        if making {
                            Spacer()
                            ProgressView()
                        }
                    }
                }
                .disabled(making)
            }
            Button("Restore from backup") { importing = true }
            if let cloudBackup {
                Button("Restore from iCloud backup") { model.prepareRestore(cloudBackup) }
            }
            if let date = model.lastBackupDate {
                LabeledContent("Last backup", value: date.formatted(date: .abbreviated, time: .shortened))
            }
        } header: {
            SettingsHeader(String(localized: "Backup"), [
                String(localized: "Save the file to iCloud Drive, Files or another device. Restore it on a new iPhone or after you switch to another Apple ID: sessions, settings, check-ins, HRV and fixtures come back. Sleep and resting heart rate stay in Apple Health."),
            ])
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [BackupFile.contentType, .data]) { result in
            if let url = try? result.get(), let data = BackupFile.read(url) {
                model.prepareRestore(data)
            }
        }
        .task { cloudBackup = await CloudBackup.latest() }
        .onChange(of: model.painLog) { backup = nil }
        // Delete all data removes the file; a new or deleted session makes it out of date.
        .onChange(of: model.summaries) { backup = nil }
    }

    private func makeBackup() {
        guard !making else { return }
        making = true
        Task {
            defer { making = false }
            do {
                backup = try await model.makeBackup()
            } catch {
                model.backupMessage = String(localized: "The backup could not be created.")
            }
        }
    }
}

/// The share sheet, which unlike `ShareLink` says whether the file went anywhere.
private struct ActivitySheet: UIViewControllerRepresentable {
    let url: URL
    /// `completed`: saved or sent. `dismissed`: the sheet itself was closed.
    let done: (_ completed: Bool, _ dismissed: Bool) -> Void

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        controller.completionWithItemsHandler = { activity, completed, _, _ in done(completed, activity == nil) }
        return controller
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

/// First launch on a new iPhone or Apple ID: bring the old data back before setting up.
struct RestoreOnWelcome: View {
    @Environment(AppModel.self) private var model
    @State private var importing = false
    @State private var cloudBackup: Data?

    var body: some View {
        VStack(spacing: 4) {
            if let cloudBackup {
                Button("Restore from iCloud backup") { model.prepareRestore(cloudBackup) }
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            Button("Restore from a backup file") { importing = true }
                .font(.subheadline)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [BackupFile.contentType, .data]) { result in
            if let url = try? result.get(), let data = BackupFile.read(url) {
                model.prepareRestore(data)
            }
        }
        .task { cloudBackup = await CloudBackup.latest() }
    }
}

/// Shown from RootView for any pending restore: Settings, the welcome screen, or a file opened from Files. A backup that
/// would bring pain entries to an iPhone without the pain-log agreement asks for it first, in this sheet (S7).
struct RestoreSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let pending: PendingRestore
    @State private var settingsChoice: BackupMerge.SettingsChoice = .keepCurrent
    @State private var askingPainConsent = false

    var body: some View {
        NavigationStack {
            if askingPainConsent {
                PainConsentView(intro: L10n.pain.consentRestoreIntro,
                                onAgree: { restore(agreedToPainLog: true) },
                                onDecline: { restore(agreedToPainLog: false) })
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) { cancelButton }
                    }
            } else {
                List {
                    Section {
                        LabeledContent("Made on", value: pending.summary.createdAt.formatted(date: .abbreviated, time: .shortened))
                        LabeledContent("Sessions", value: "\(pending.summary.sessionCount)")
                        if let first = pending.summary.firstSession, let last = pending.summary.lastSession {
                            LabeledContent("From", value: "\(first.formatted(date: .abbreviated, time: .omitted)) – \(last.formatted(date: .abbreviated, time: .omitted))")
                        }
                        LabeledContent("Check-ins", value: "\(pending.summary.checkInCount)")
                        LabeledContent("Fixtures", value: "\(pending.summary.fixtureCount)")
                    }
                    Section {
                        Picker("Settings", selection: $settingsChoice) {
                            Text("Keep this iPhone's settings").tag(BackupMerge.SettingsChoice.keepCurrent)
                            Text("Use the backup's settings").tag(BackupMerge.SettingsChoice.replace)
                        }
                        .pickerStyle(.inline)
                        .labelsHidden()
                    } header: {
                        Text("Settings")
                    } footer: {
                        Text("Sessions, check-ins and fixtures already on this iPhone stay as they are; only what is missing is added.")
                    }
                }
                .scrollContentBackground(.hidden)
                .readableWidth()
                .background(Theme.background)
                .navigationTitle("Restore backup")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { cancelButton }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Restore") {
                            if model.restoreNeedsPainConsent(pending) {
                                askingPainConsent = true
                            } else {
                                restore(agreedToPainLog: false)
                            }
                        }
                        .bold()
                    }
                }
                .onAppear { settingsChoice = BackupMerge.suggestedSettingsChoice(current: model.settings) }
            }
        }
    }

    private var cancelButton: some View {
        Button("Cancel") {
            model.pendingRestore = nil
            dismiss()
        }
    }

    private func restore(agreedToPainLog: Bool) {
        // A failure shows its own message (`backupMessage`).
        if model.performRestore(pending, settingsChoice: settingsChoice, agreedToPainLog: agreedToPainLog) {
            model.doneNotice = DoneNotice(text: FeedbackStrings.current.restored)
        }
        dismiss()
    }
}
