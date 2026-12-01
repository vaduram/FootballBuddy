import Foundation

// Pace taps during a guided run (WORKOUTS.md §5.4). The watch measures speed from 1 Hz GPS fixes, which
// scatter by metres and drop out under trees, bridges and buildings, so the taps follow the same pattern as
// the heart-rate taps (`GuidedNudger`): a smoothed speed, a band, hysteresis, a hold and a minimum gap.

public enum PaceCue: String, Sendable, Equatable {
    case speedUp, slowDown
}

/// How the wrist says "faster" or "slower". watchOS has no custom haptic patterns (Core Haptics is not on
/// the watch), so both patterns are sequences of system haptics the app plays one after another.
public enum PaceHapticStyle: String, Codable, Sendable, CaseIterable {
    /// One tap: too slow, speed up. Two taps: too fast, slow down.
    case count
    /// Taps that come faster and faster: speed up. Taps that come slower and slower: slow down.
    case rhythm
    /// Colour on the screen only.
    case off
}

/// The watch plays `strong` as a single firm tap and `light` as a click (`WKHapticType.start` and `.click`).
public enum HapticAtom: String, Sendable, Equatable {
    case strong, light
}

public struct HapticStep: Sendable, Equatable {
    /// Seconds after the first tap.
    public var offset: Double
    public var atom: HapticAtom

    public init(offset: Double, atom: HapticAtom) {
        self.offset = offset
        self.atom = atom
    }
}

/// The tap sequences. Apple: a new haptic while one plays stops it and waits at least 100 ms, so taps are spaced
/// far wider than that (WKInterfaceDevice.play docs). The gaps are design choices (D) to check on a real watch.
public enum PaceHaptics {
    public static let countGap = 0.6
    /// Speed up: the gaps shrink; slow down: the same gaps the other way round.
    public static let rhythmGaps = [0.8, 0.6, 0.45, 0.35]

    public static func pattern(_ cue: PaceCue, style: PaceHapticStyle) -> [HapticStep] {
        switch style {
        case .off:
            return []
        case .count:
            let taps = cue == .speedUp ? 1 : 2
            return (0..<taps).map { HapticStep(offset: Double($0) * countGap, atom: .strong) }
        case .rhythm:
            let gaps = cue == .speedUp ? rhythmGaps : rhythmGaps.reversed()
            var offset = 0.0
            var steps = [HapticStep(offset: 0, atom: .light)]
            for gap in gaps {
                offset += gap
                steps.append(HapticStep(offset: offset, atom: .light))
            }
            return steps
        }
    }
}

extension PaceGuide {
    /// The speed window of a steady run's pace taps (D): about 15 fixes, so one wild fix cannot move the median.
    public static let steadyWindowSeconds = 15.0
    /// Each speed is the straight line between two fixes this far apart (D).
    public static let steadyChordSeconds = 3.0
    /// Below this share of the window covered by usable chords there is no speed (D).
    public static let steadyCoverage = 0.6

    /// km/h of a steady run: the time-weighted median of the speeds between fixes 3 s apart over the last `window`
    /// seconds. Chords, not the 1-s steps: the jitter of each fix adds sideways length to every short step, which
    /// would read a steady runner too fast, while a 3-s chord on a 400-m track's bend is only 0.2 % shorter than the arc.
    /// A median, so one jump or a lagging fix changes nothing. `nil` when the chords cover less than `steadyCoverage` of
    /// the window (tunnel, trees, a drop-out).
    public static func steadySpeedKmh(_ samples: [LocationSample], now: Double, window: Double = steadyWindowSeconds,
                                      filter: TrackFilter = TrackFilter()) -> Double? {
        let recent = samples.filter { $0.time > now - window - filter.maxGap && $0.time <= now }.sorted { $0.time < $1.time }
        let fixes = MovementAnalyzer.withoutSpikes(recent, filter: filter)
        var chords: [(start: Double, end: Double, speed: Double)] = []
        var j = 0
        for i in fixes.indices {
            j = max(j, i + 1)
            while j < fixes.count, fixes[j].time - fixes[i].time < steadyChordSeconds { j += 1 }
            guard j < fixes.count else { break }
            let seconds = fixes[j].time - fixes[i].time
            guard seconds <= filter.maxGap else { continue }
            let speed = Geo.distanceMeters(fixes[i].coordinate, fixes[j].coordinate) / seconds
            let start = max(fixes[i].time, now - window), end = min(fixes[j].time, now)
            guard speed <= filter.maxPlausibleSpeed, end > start else { continue }
            chords.append((start, end, speed))
        }
        var covered = 0.0
        var reach = -Double.infinity
        for chord in chords.sorted(by: { $0.start < $1.start }) where chord.end > reach {
            covered += chord.end - max(chord.start, reach)
            reach = chord.end
        }
        guard covered >= window * steadyCoverage else { return nil }
        let total = chords.reduce(0) { $0 + $1.end - $1.start }
        var sum = 0.0
        for chord in chords.sorted(by: { $0.speed < $1.speed }) {
            sum += chord.end - chord.start
            if sum >= total / 2 { return chord.speed * 3.6 }
        }
        return nil
    }
}

/// Decides when the wrist gets a pace tap. All numbers are design choices (D, WORKOUTS.md §5.4):
/// - only in work blocks of at least `minimumBlockSeconds`: a 15-s run is over before a smoothed speed means anything
///   (it gets colour, and the rest screen shows its metres);
/// - none in the first `settleSeconds` of a block (getting up to speed, then one full window of it) or in its last
///   `quietEndSeconds` (the block's own haptic is about to come);
/// - off pace means the smoothed speed `marginKmh` past the band (`GuidedGuide.paceBand`), held for `holdSeconds`;
///   back on pace means inside the band (hysteresis);
/// - two taps at least `minimumGapSeconds` apart, the same direction again only after `repeatSeconds` unless the
///   pace came back onto the band in between;
/// - no GPS speed, or slower than `stoppedKmh` (a stop at a crossing), ends the excursion: no tap; so does a pause.
public struct PaceNudger: Sendable {
    public static let minimumBlockSeconds = 60
    public static let settleSeconds = 30.0
    public static let quietEndSeconds = 10.0
    public static let marginKmh = 0.5
    public static let holdSeconds = 30.0
    public static let minimumGapSeconds = 30.0
    public static let repeatSeconds = 60.0
    public static let stoppedKmh = 4.0

    private var lastCue = -Double.infinity
    /// The direction of the last tap until the pace is back on the band.
    private var cued: PaceCue?
    /// The excursion in progress: which way and since when.
    private var off: (cue: PaceCue, since: Double)?

    public init() {}

    /// Blocks this long get pace taps; shorter ones only colour.
    public static func guides(blockSeconds: Int?) -> Bool { (blockSeconds ?? 0) >= minimumBlockSeconds }

    /// A new block: its own excursion and settling; the time of the last tap still counts for the gap.
    public mutating func reset() {
        cued = nil
        off = nil
    }

    /// Back from a pause: the player gets up to speed again, so an excursion from before the pause no longer counts and
    /// a new one needs its full hold (longer than the speed window, so it settles like a block start); the last tap
    /// still counts for the gap and the repeat.
    public mutating func resume() {
        off = nil
    }

    /// The tap to play now, if any; called on every tick of a work block with a pace target.
    public mutating func check(_ speedKmh: Double?, target: ClosedRange<Double>?, elapsedInBlock: Double, blockSeconds: Int?,
                               now: Double) -> PaceCue? {
        guard let target, let blockSeconds, Self.guides(blockSeconds: blockSeconds),
              let speedKmh, speedKmh >= Self.stoppedKmh else {
            off = nil
            return nil
        }
        let band = GuidedGuide.paceBand(target)
        if band.contains(speedKmh) {
            off = nil
            cued = nil
        } else {
            let cue: PaceCue = speedKmh < band.lowerBound ? .speedUp : .slowDown
            if off?.cue != cue {
                let beyond = cue == .speedUp ? speedKmh < band.lowerBound - Self.marginKmh : speedKmh > band.upperBound + Self.marginKmh
                off = beyond ? (cue, now) : nil
            }
        }
        guard elapsedInBlock >= Self.settleSeconds, elapsedInBlock <= Double(blockSeconds) - Self.quietEndSeconds,
              let off, now - off.since >= Self.holdSeconds,
              now - lastCue >= (cued == off.cue ? Self.repeatSeconds : Self.minimumGapSeconds) else { return nil }
        lastCue = now
        cued = off.cue
        return off.cue
    }
}
