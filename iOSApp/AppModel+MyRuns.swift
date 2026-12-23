import AppCore
import Foundation

/// What the run builder's sheet edits: a saved run, or a new one.
struct RunEditorTarget: Identifiable {
    var run: MyRun
    var isNew: Bool
    var id: UUID { run.id }
}

/// My runs: kept in the settings (so backups carry them) and mirrored to the watch (`AppModel.settings`).
extension AppModel {
    /// `false` when My runs is full.
    @discardableResult
    func saveRun(_ run: MyRun) -> Bool {
        var saved = false
        updateWithoutReindex { saved = $0.myRuns.save(run) }
        return saved
    }

    func renameRun(_ id: UUID, to name: String) {
        updateWithoutReindex { $0.myRuns.rename(id, to: name) }
    }

    func duplicateRun(_ run: MyRun) {
        let name = MyRunStrings.current.copyName(MyRunFormat.name(run))
        updateWithoutReindex { _ = $0.myRuns.duplicate(run.id, name: name) }
    }

    func deleteRun(_ id: UUID) {
        updateWithoutReindex { $0.myRuns.delete(id) }
    }

    func receiveMyRuns(_ library: MyRunLibrary) {
        updateWithoutReindex { $0.myRuns = MyRunLibrary.merged($0.myRuns, library) }
    }

    /// The player's own run, sent like a library workout: no planner limit blocks it.
    func startOnWatch(_ run: MyRun) async -> GuidedLaunchOutcome {
        if demo { return .opened }
        guard receiver.isPaired else { return .notPaired }
        let plan = run.plan(maxHeartRate: workoutAnchors.maxHeartRate)
        guard receiver.send(plan) else { return .appMissing }
        updateWithoutReindex { $0.myRuns.markUsed(run.id) }
        return await WatchAppLauncher.open(plan.activity)
    }
}

/// The runs of the demo screens (CI screenshots).
enum DemoRuns {
    static func intervals(now: Date) -> MyRun {
        let work = RunStep(.work, .distance(400), paceKmh: 14.4...15.0)
        let rest = RunStep(.recovery, .time(90))
        return MyRun(id: UUID(uuidString: "6F9C1C39-2B7B-4C56-9B0A-0D8C1E4A6A01")!, created: now.addingTimeInterval(-86_400 * 9),
                     warmUp: RunStep(.warmUp, .time(600)), blocks: [RunBlock(repeats: 6, steps: [work, rest])],
                     coolDown: RunStep(.coolDown, .time(300)))
    }

    static func library(now: Date) -> MyRunLibrary {
        var library = MyRunLibrary()
        _ = library.save(intervals(now: now), now: now.addingTimeInterval(-86_400 * 2))
        _ = library.save(MyRun.quick(.distance(meters: 5_000)), now: now.addingTimeInterval(-86_400 * 5))
        _ = library.save(MyRun.quick(.pacer(meters: 3_000, seconds: 900)), now: now.addingTimeInterval(-86_400 * 7))
        return library
    }
}
