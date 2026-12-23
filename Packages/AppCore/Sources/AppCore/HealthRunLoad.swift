import Foundation

// Runs from Apple Health in the activity log (Martin, 23 Dec 2026): each run has one entry, so it counts in the load, the
// fatigue before a match and the plan like any other training. Rules and design choices: docs/RUN_LOG.md.

public enum HealthRunLoad {
    /// From this effort a Health run counts as a hard session, else as an easy one (design choice D: 7 is "very hard" on CR-10).
    public static let hardEffort = 7

    /// The effort the run's heart rate suggests; `nil` without a usable heart rate, and the player is asked for it.
    public static func effort(_ run: GuidedRunRecord, maxHeartRate: Double, scale: EffortScale) -> Int? {
        EffortEstimate.fromHeartRate(samples: run.heartLine, seconds: run.seconds, maxHeartRate: maxHeartRate, scale: scale)
    }

    /// The log with one entry for every Health run without a library workout from the time the log keeps such entries
    /// (`ActivityLogRetention.windowDays`):
    /// - a running entry the player logged that day stands for it (one entry, one run); a ticked suggestion without minutes
    ///   takes the run's numbers,
    /// - a run over a football session is that session, recorded twice,
    /// - a run the player took out of the load stays out (`GuidedRunLog.uncountedRuns`).
    /// A rated entry is never changed. `removesOrphans` also drops the entries of runs no longer in the run log.
    public static func reconciled(_ log: [ActivityLogEntry], runs: GuidedRunLog, football: [RunSpan], now: Date,
                                  removesOrphans: Bool, calendar: Calendar = .current,
                                  effort: (GuidedRunRecord) -> Int?) -> [ActivityLogEntry] {
        let since = calendar.date(byAdding: .day, value: -ActivityLogRetention.windowDays, to: now) ?? now
        let ids = Set(runs.runs.map(\.id))
        let counted = runs.runs.filter { run in
            run.isFromHealth && run.workout == nil && !runs.uncountedRuns.contains(run.id)
                && !football.contains { run.overlaps(start: $0.start, seconds: $0.seconds) }
        }
        let countedIDs = Set(counted.map(\.id))
        var log = log.filter { entry in
            guard let id = entry.healthRun else { return true }
            return ids.contains(id) ? countedIDs.contains(id) : !removesOrphans
        }
        var claimed = Set<Int>()
        for run in counted {
            let end = run.start.addingTimeInterval(run.seconds)
            let own = log.firstIndex { $0.healthRun == run.id }
            guard end >= since, own == nil || !log[own!].isRated else { continue }
            let minutes = max(1, Int((run.seconds / 60).rounded()))
            let other = log.indices.first { i in
                let entry = log[i]
                guard entry.done, entry.healthRun == nil, !claimed.contains(i), !entry.isAbortedAttempt,
                      calendar.isDate(entry.day(in: calendar), inSameDayAs: run.start),
                      OtherActivity(id: run.id, entry: entry).family == .running else { return false }
                // The watch's own record of that workout is another run.
                return !runs.runs.contains { record in
                    entry.workout.map(record.workoutIDs.contains) == true && calendar.isDate(record.start, inSameDayAs: entry.day)
                }
            }
            if let other {
                claimed.insert(other)
                if log[other].minutes == nil {
                    let estimate = effort(run)
                    log[other].day = end
                    log[other].minutes = minutes
                    log[other].effort = estimate
                    log[other].effortEstimated = estimate == nil ? nil : true
                    log[other].healthRun = run.id
                }
                if let own {
                    log.remove(at: own)
                    claimed = Set(claimed.map { $0 > own ? $0 - 1 : $0 })
                }
            } else if own == nil {
                let estimate = effort(run)
                log.append(ActivityLogEntry(day: end, kind: .easyRun, done: true, minutes: minutes, effort: estimate,
                                            effortEstimated: estimate == nil ? nil : true, healthRun: run.id))
            }
        }
        return log
    }
}
