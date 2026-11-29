import Foundation

/// The sprint's start from the watch (docs/VIDEO_TESTS.md, "Start from the watch").
///
/// The watch keeps short 800 Hz accelerometer windows around every burst above 3 g while a session
/// runs with kick data on (Series 8 / Ultra and newer; `MotionWindow`). The first steps of a sprint
/// and a clap both make such a burst. The phone's and the watch's clocks are not known to agree at
/// the 10 ms level (VIDEO_ANALYSIS.md, risk 2), so they are tied together by the clap: the player
/// claps once in view of the camera before getting set. The clap's video frame and the clap's spike
/// on the watch are the same moment, so
///
///     start on the video clock = clap video time + (watch onset − watch clap)
///
/// and the video's own start detection stays the fallback.
public enum SprintWatchStart {
    /// Seconds the two clocks may differ before the clap would be matched to the wrong spike [Inferred].
    public static let maxClockDifference = 2.0
    /// The run must begin this long after the clap, and within `maxClapLead` [Inferred].
    public static let minClapLead = 0.5
    public static let maxClapLead = 30.0
    /// Watch and video starts further apart than this point to a wrong match; the video start stays [Inferred].
    public static let maxDisagreement = 0.5
    /// The quiet stance's band: mean + max(4 SD, 0.08 g) of the smoothed |a| − 1 g [Inferred].
    static let bandFloorG = 0.08
    static let bandNoiseFactor = 4.0
    /// The burst that made the watch keep the window (`KickCandidateDetector`'s threshold).
    static let burstG = 3.0

    /// Session seconds and peak of the strongest spike in a window: the clap's impact.
    public static func spike(in window: MotionWindow) -> (time: Double, peakG: Double)? {
        guard let samples = try? window.accelerations(), !samples.isEmpty, window.sampleRate > 0 else { return nil }
        let magnitudes = samples.map { ($0.x * $0.x + $0.y * $0.y + $0.z * $0.z).squareRoot() }
        guard let index = magnitudes.indices.max(by: { magnitudes[$0] < magnitudes[$1] }) else { return nil }
        return (window.start + Double(index) / window.sampleRate, magnitudes[index])
    }

    /// Session seconds the wrist started moving: the last moment before the burst that the smoothed
    /// dynamic acceleration was inside the stance's band. `nil` without 0.2 s of quiet stance.
    public static func onset(in window: MotionWindow) -> Double? {
        guard let samples = try? window.accelerations(), window.sampleRate > 0 else { return nil }
        let rate = window.sampleRate
        let magnitudes = samples.map { ($0.x * $0.x + $0.y * $0.y + $0.z * $0.z).squareRoot() }
        guard let burst = magnitudes.firstIndex(where: { $0 >= burstG }) else { return nil }
        let half = max(1, Int(0.005 * rate))
        let dynamic = magnitudes.map { abs($0 - 1) }
        var smooth = [Double](repeating: 0, count: dynamic.count)
        for i in dynamic.indices {
            let lo = max(0, i - half), hi = min(dynamic.count - 1, i + half)
            smooth[i] = dynamic[lo...hi].reduce(0, +) / Double(hi - lo + 1)
        }
        let quietEnd = burst - Int(0.3 * rate)
        guard quietEnd >= Int(0.2 * rate), let stats = Stats(Array(smooth[0..<quietEnd])) else { return nil }
        let band = stats.mean + max(bandNoiseFactor * stats.sd, bandFloorG)
        var j = burst
        while j > 0, smooth[j - 1] > band { j -= 1 }
        guard j > Int(0.05 * rate) else { return nil }
        return window.start + Double(j) / rate
    }

    public enum Outcome: Sendable, Equatable {
        /// The start on the video clock.
        case start(Double)
        case failed(SprintWatchNote)
    }

    /// The watch's start for `test`, from a session recorded on the watch while the test ran.
    public static func start(for test: SprintTest, session: SessionRecord) -> Outcome {
        let windows = (session.motionWindows ?? []).sorted { $0.start < $1.start }
        guard !windows.isEmpty else { return .failed(.noMotionData) }
        guard let clapVideo = test.clapTime else { return .failed(.noClap) }
        // Where the clap falls on the watch's clock if the clocks agree.
        let expected = test.date.addingTimeInterval(clapVideo).timeIntervalSince(session.startDate)
        let spikes = windows.compactMap { window in spike(in: window).map { (window: window, time: $0.time) } }
        guard let clap = spikes.filter({ abs($0.time - expected) <= maxClockDifference })
            .min(by: { abs($0.time - expected) < abs($1.time - expected) }) else { return .failed(.clapNotFound) }
        let firstCrossing = test.gates.compactMap(\.time).filter { $0 > clapVideo }.min()
        for window in windows where window.start + Double(window.count) / window.sampleRate > clap.time + minClapLead {
            guard let onset = onset(in: window) else { continue }
            let lead = onset - clap.time
            guard lead >= minClapLead, lead <= maxClapLead else { continue }
            let videoStart = clapVideo + lead
            if let firstCrossing, videoStart >= firstCrossing { break }
            if let video = test.videoStart, abs(video - videoStart) > maxDisagreement { return .failed(.startMismatch) }
            return .start(videoStart)
        }
        return .failed(.startNotFound)
    }

    /// The test re-scored with the watch's start, or marked so the phone does not try again.
    public static func refined(_ test: SprintTest, session: SessionRecord) -> SprintTest {
        var result = test
        result.watchChecked = true
        switch start(for: test, session: session) {
        case .start(let time):
            result.watchStart = time
            result.watchNote = .used
        case .failed(let note):
            result.watchNote = note
        }
        return result
    }

    /// The session that ran on the watch while the test was recorded.
    public static func covers(_ session: SessionRecord, test: SprintTest) -> Bool {
        let end = session.startDate.addingTimeInterval(session.intervals.map(\.end).max() ?? 0)
        let testTime = test.date.addingTimeInterval(test.clapTime ?? test.videoStart ?? 0)
        return session.startDate <= testTime && testTime <= end
    }
}

// MARK: MSS

/// A sprint test's top speed, for the personal maximal sprint speed.
public struct GuidedSprintSpeed: Codable, Sendable, Hashable {
    public var date: Date
    public var kmh: Double

    public init(date: Date, kmh: Double) {
        self.date = date
        self.kmh = kmh
    }
}

/// When a video sprint test feeds the personal MSS (docs/VIDEO_TESTS.md, "Top speed and MSS").
///
/// The personal zones are applied to the watch's 1 Hz GPS speeds, which under-read short sprints
/// (FITNESS.md §2.9), so a much faster camera value would push the sprint threshold above what the
/// GPS can show. The camera value therefore counts only when it agrees with the GPS-derived top speed:
/// - at least 3 sessions give a GPS top speed in the same 12 months, and
/// - the camera's fastest segment is between 90 % and 108 % of the GPS robust top speed.
/// 108 % is the plausibility bound FITNESS.md §2.9 already uses for a new GPS best; 90 % allows for a
/// 30 m run ending before top speed while catching a sub-maximal run or a mis-tapped marker
/// [Inferred]. A counted test joins the GPS values as one more session (MSS stays the second best,
/// so one test never sets it alone) and makes the MSS usable for zones before 5 GPS sessions, as
/// FITNESS.md §2.9 allows ("≥ 5 good-GPS sessions or 1 guided sprint").
public enum VideoSprintMSSRule {
    public static let minimumGPSSessions = 3
    public static let lowerRatio = 0.90
    public static let upperRatio = 1.08

    public enum Decision: Sendable, Equatable {
        case counts
        case needsGPS(sessions: Int)
        case slowerThanGPS(percent: Int)
        case fasterThanGPS(percent: Int)
    }

    public static func decide(videoKmh: Double, gpsTopSpeedsKmh: [Double]) -> Decision {
        guard gpsTopSpeedsKmh.count >= minimumGPSSessions, let gps = PersonalSpeeds.robustTopSpeed(gpsTopSpeedsKmh), gps > 0 else {
            return .needsGPS(sessions: gpsTopSpeedsKmh.count)
        }
        let ratio = videoKmh / gps
        // Rounded away from the 90–108 % the sentence beside it names: 89.6 % reads 89, not 90.
        if ratio < lowerRatio { return .slowerThanGPS(percent: Int((ratio * 100).rounded(.down))) }
        if ratio > upperRatio { return .fasterThanGPS(percent: Int((ratio * 100).rounded(.up))) }
        return .counts
    }
}
