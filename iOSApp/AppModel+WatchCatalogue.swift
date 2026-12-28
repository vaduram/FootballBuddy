import AppCore
import Foundation
import WatchConnectivity

/// What the watch needs to start any workout without the iPhone (`WatchCatalogue`, docs/AUTOMATION.md 3d): built from the
/// same plans as "Start on watch" and the same week as Today, sent only when it differs from the last one.
extension AppModel {
    private static let sentCatalogueURL = URL.applicationSupportDirectory.appending(path: "watch-catalogue-sent.json")

    /// Waits a moment so that several changes in a row make one catalogue. Not before the app was opened: a launch in the
    /// background may not read Health, and the advice would be wrong.
    func syncWatchCatalogue() {
        guard !demo, openedSinceLaunch else { return }
        watchCatalogueTask?.cancel()
        watchCatalogueTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled, let self, self.receiver.isWatchAppInstalled else { return }
            let planner = self.workoutPlanner, anchors = self.workoutAnchors, week = self.weekPlan, done = self.todayDone
            let recorded = Set(self.summaries.filter { Calendar.current.isDateInToday($0.startDate) }.map(\.kind))
            let gym = self.catalogueGymSet, longMobility = self.allows(.longMobility)
            let catalogue = await Task.detached {
                WatchCatalogue.build(planner: planner, anchors: anchors, week: week, done: done, recorded: recorded, gym: gym,
                                     longMobility: longMobility)
            }.value
            guard !Task.isCancelled, catalogue != WatchCatalogue.decode(try? Data(contentsOf: Self.sentCatalogueURL)),
                  let data = try? catalogue.encoded(), self.receiver.send(catalogue: data) else { return }
            try? FileManager.default.createDirectory(at: .applicationSupportDirectory, withIntermediateDirectories: true)
            try? data.write(to: Self.sentCatalogueURL, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        }
    }

    /// The watch lost what it had (a new watch app) or the transfer failed: the next one goes even if nothing changed.
    func forgetSentWatchCatalogue() {
        try? FileManager.default.removeItem(at: Self.sentCatalogueURL)
    }

    /// Today's set as sent ahead, dated at the start of the day so it stays equal through the day.
    private var catalogueGymSet: GymWatchPlan? {
        let plan = gymPlan
        guard !plan.isEmpty, let id = UUID(uuidString: "00000000-0000-0000-0000-000000000000") else { return nil }
        let day = Calendar.current.startOfDay(for: Date())
        return GymWatchPlan(GymSessionState(plan: plan, started: day, id: id), log: gymLog, sent: day, plain: !allows(.gymProgress))
    }
}

extension WatchReceiver {
    /// A file, not the application context: it is too large for that. A catalogue still waiting is dropped for this one.
    func send(catalogue data: Data) -> Bool {
        guard !isInert, isWatchAppInstalled, let compressed = try? TransferCompression.compress(data) else { return false }
        let url = FileManager.default.temporaryDirectory.appending(path: "catalogue-\(UUID().uuidString).fbz")
        guard (try? compressed.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])) != nil
        else { return false }
        for transfer in WCSession.default.outstandingFileTransfers
        where transfer.file.metadata?["type"] as? String == WatchCatalogue.transferType {
            transfer.cancel()
        }
        WCSession.default.transferFile(url, metadata: ["type": WatchCatalogue.transferType])
        return true
    }

    func catalogueSent(_ session: WCSession, _ fileTransfer: WCSessionFileTransfer, error: Error?) {
        guard fileTransfer.file.metadata?["type"] as? String == WatchCatalogue.transferType else { return }
        try? FileManager.default.removeItem(at: fileTransfer.file.fileURL)
        // A cancelled one was replaced by a newer one.
        let replaced = session.outstandingFileTransfers.contains {
            $0 !== fileTransfer && $0.file.metadata?["type"] as? String == WatchCatalogue.transferType
        }
        if error != nil && !replaced { onCatalogueFailed?() }
    }
}
