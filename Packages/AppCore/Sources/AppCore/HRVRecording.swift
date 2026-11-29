import Foundation

/// The morning HRV measurement with a chest strap: 30 s settling, 120 s recording, of which the
/// first 30 s also count as stabilisation. That gives 60 s of rest before the analysed window
/// (Flatt & Esco 2016) and 90 s analysed, more than the 60 s that agree with 5 min recordings
/// (Esco & Flatt 2014). docs/research/algorithms/READINESS.md, section 3.1.
public enum HRVRecording {
    public static let settleSeconds = 30
    public static let recordSeconds = 120
    /// Recorded but not analysed: the second half of the stabilisation.
    public static let discardSeconds = 30.0
    /// App defaults: at least 80 % of the beats kept and 60 s of clean data.
    public static let minimumRetention = 0.8
    public static let minimumCleanSeconds = 60.0
    /// More than this after waking up gets a note: the protocol is "right after waking, still lying down".
    public static let lateAfterWakeMinutes = 60

    public struct Measurement: Sendable, Equatable {
        public var rmssd: Double
        public var lnRMSSD: Double
        /// Mean heart rate of the analysed window: the strap user's resting heart rate.
        public var heartRate: Double
        /// Share of beats in the window that passed the artefact filter.
        public var retained: Double
        public var analysedSeconds: Double
    }

    public enum Result: Sendable, Equatable {
        case ok(Measurement)
        /// The strap sent heart rate without beat-to-beat intervals.
        case noIntervals
        /// Too many beats rejected or too little clean data: repeat.
        case noisy(retained: Double, cleanSeconds: Double)
    }

    /// `rr` are the intervals of the whole 120 s recording, oldest first, in seconds.
    public static func analyse(_ rr: [Double]) -> Result {
        guard !rr.isEmpty else { return .noIntervals }
        var elapsed = 0.0
        let window = rr.drop { interval in
            elapsed += interval
            return elapsed <= discardSeconds
        }
        let clean = HeartRateVariability.clean(Array(window))
        let retained = window.isEmpty ? 0 : Double(clean.count) / Double(window.count)
        let cleanSeconds = clean.reduce(0, +)
        guard retained >= minimumRetention, cleanSeconds >= minimumCleanSeconds, clean.count >= 2 else {
            return .noisy(retained: retained, cleanSeconds: cleanSeconds)
        }
        let squares = zip(clean, clean.dropFirst()).map { pow(($1 - $0) * 1000, 2) }
        let rmssd = (squares.reduce(0, +) / Double(squares.count)).squareRoot()
        guard rmssd > 0 else { return .noisy(retained: retained, cleanSeconds: cleanSeconds) }
        return .ok(Measurement(rmssd: rmssd, lnRMSSD: log(rmssd), heartRate: 60 / (cleanSeconds / Double(clean.count)),
                               retained: retained, analysedSeconds: cleanSeconds))
    }

    /// Minutes after waking up when that is more than an hour; `nil` otherwise or without a wake-up time.
    public static func minutesLate(measuredAt: Date, wokeAt: Date?) -> Int? {
        guard let wokeAt else { return nil }
        let minutes = Int(measuredAt.timeIntervalSince(wokeAt) / 60)
        return minutes > lateAfterWakeMinutes ? minutes : nil
    }
}
