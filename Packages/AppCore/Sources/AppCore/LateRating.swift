import Foundation

// The effort rating made honest (research Dec 2026, topic 03, decisions C8, P13, Q1): a rating entered long after the
// session is marked, a session trained without the watch can be added by hand, and the duration in effort × minutes is
// the whole recorded session everywhere. docs/research/algorithms/LOAD.md 3.1.

/// The duration in the product of effort and minutes (sRPE): the whole recorded session, from its start to the end of its
/// last active interval, so pauses and the break between periods count. The same value feeds the stored load, the load
/// shown on the session screen and the estimate for a session without a rating (decisions P13 and Q1).
public enum SessionDuration {
    public static func recorded(intervals: [ActiveInterval]) -> Double {
        let active = intervals.reduce(0) { $0 + $1.duration }
        return max(active, intervals.map(\.end).max() ?? 0)
    }
}

public enum LateRating {
    /// A rating given more than this many hours after the session ended is marked "added later". The note on training
    /// load gives 48-72 h as the range (a rating recalled after 24 h was almost the same as the one given at once, after 72 h
    /// it was not); 48 h, the start of the range, is our choice, not a measured limit.
    public static let hours = 48.0

    /// Scantlebury S, Till K, Sawczuk T, Phibbs P, Jones B. 2018. Validity of Retrospective Session Rating of Perceived
    /// Exertion to Quantify Training Load in Youth Athletes. J Strength Cond Res 32(7):1975-1980. 38 adolescents, one
    /// kind of session, abstract only: r = 0.98 after 24 h, r = 0.73 after 72 h.
    public static let sourceURL = "https://doi.org/10.1519/JSC.0000000000002099"

    /// `ratedAt == nil` is a rating that came with the session from the watch, right after its end: on time.
    public static func isLate(effort: Int?, ratedAt: Date?, sessionEnd: Date) -> Bool {
        guard effort != nil, let ratedAt else { return false }
        return ratedAt.timeIntervalSince(sessionEnd) > hours * 3600
    }
}

extension SessionDetails {
    /// Stamps the time of a rating the player just gave or changed, and drops the stamp of a cleared one. An unchanged
    /// rating keeps its stamp.
    public mutating func stampEffort(previous: Int?, now: Date) {
        guard effort != previous else { return }
        effortRatedAt = effort == nil ? nil : now
    }
}

extension SessionRecord {
    /// The rating was entered more than `LateRating.hours` after the session ended.
    public var ratedLate: Bool {
        LateRating.isLate(effort: details.effort, ratedAt: details.effortRatedAt, sessionEnd: bodySessionWindow.end)
    }
}

extension SessionSummary {
    public var ratedLate: Bool {
        LateRating.isLate(effort: effort, ratedAt: effortRatedAt, sessionEnd: bodySessionWindow.end)
    }
}

/// A session the player trained without the watch (decision C8): kind, start, length and effort, nothing else. It has one
/// active interval of the given length and no places or heart rate, so it counts in the weekly load, the hard days and the
/// fatigue like any rated session, while the card, the per-90 numbers and the trends leave it out as any session without
/// distance (`SeasonCalculator.MatchExclusion.noGPS`).
public enum ManualSession {
    /// Limits of the length the player can enter, in minutes (a design choice, as the guided workouts' 5-180).
    public static let minutes = 5...300

    public static func record(kind: SessionKind, start: Date, minutes length: Int, effort: Int, now: Date,
                              language: AppLanguage = .current) -> SessionRecord {
        let length = min(minutes.upperBound, max(minutes.lowerBound, length))
        var details = SessionDetails(name: kind.title(in: language), effort: effort)
        details.effortRatedAt = now
        var record = SessionRecord(kind: kind, startDate: start, intervals: [ActiveInterval(period: 0, start: 0, end: Double(length) * 60)],
                                   details: details)
        record.addedByHand = true
        return record
    }
}

/// The label "hard day outside football" (decision C8): the player marks a day, the diary shows it. It is a note only, so
/// nothing in the load, the hard-day count, the fatigue, the readiness or the advice reads it.
extension AppSettings {
    public func isHardDayOutside(_ day: Date, calendar: Calendar = .current) -> Bool {
        hardDaysOutside.contains { calendar.isStoredDay($0, sameDayAs: day) }
    }

    public mutating func setHardDayOutside(_ day: Date, _ on: Bool, calendar: Calendar = .current) {
        hardDaysOutside.removeAll { calendar.isStoredDay($0, sameDayAs: day) }
        if on { hardDaysOutside.append(calendar.startOfDay(for: day)) }
    }
}
