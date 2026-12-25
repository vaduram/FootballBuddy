import Foundation

/// What one workout of a combined session did.
public struct GuidedResultPart: Codable, Sendable, Hashable {
    public var workout: WorkoutID
    public var minutes: Int
    public var completedWork: Int
    public var totalWork: Int
    /// A home strength session comes as one part, so its areas reach the log.
    public var home: HomeStrengthTag?

    public init(workout: WorkoutID, minutes: Int, completedWork: Int, totalWork: Int, home: HomeStrengthTag? = nil) {
        self.workout = workout
        self.minutes = minutes
        self.completedWork = completedWork
        self.totalWork = totalWork
        self.home = home
    }

    /// The parts that were reached, with the session's `minutes` split between them. A part lasts from the walk before it
    /// to the walk before the next one (`starts`: seconds into the session when each part began; the first starts at 0),
    /// the last reached one to the end, the cool-down and the free running included. A part never reached, or one that
    /// rounds to no minute, is left out and its time stays with the one before. `nil` for a plain plan other than a home strength one.
    public static func split(plan: GuidedPlan, run: GuidedRun, starts: [Int: Double], minutes: Int) -> [GuidedResultPart]? {
        if let home = plan.home {
            let blocks = run.blocks.indices.filter { run.blocks[$0].kind == .work && run.blocks[$0].part == .main }
            return [GuidedResultPart(workout: plan.workout, minutes: minutes, completedWork: blocks.filter(run.doneBlocks.contains).count,
                                     totalWork: blocks.count, home: home)]
        }
        guard let parts = plan.parts, parts.count > 1 else { return nil }
        let reached = parts.indices.filter { $0 == 0 || starts[$0] != nil }
        var bounds = reached.map { $0 == 0 ? 0 : min(minutes, max(0, Int(((starts[$0] ?? 0) / 60).rounded()))) }
        bounds.append(minutes)
        var out: [GuidedResultPart] = []
        for (n, index) in reached.enumerated() {
            let own = bounds[n + 1] - bounds[n]
            let blocks = run.blocks.indices.filter { i in
                let block = run.blocks[i]
                guard block.kind == .work, plan.steps.indices.contains(block.step) else { return false }
                let step = plan.steps[block.step]
                // The shared warm-up and each cool-down are not a part's main work.
                return step.part == .main && !step.isTransition && step.segment == index
            }
            guard own > 0 else { continue }
            out.append(GuidedResultPart(workout: parts[index].workout, minutes: own,
                                        completedWork: blocks.filter(run.doneBlocks.contains).count, totalWork: blocks.count))
        }
        return out.isEmpty ? nil : out
    }
}
