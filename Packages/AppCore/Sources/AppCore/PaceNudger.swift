import Foundation

// Pace taps during a guided run (WORKOUTS.md §5.4). The watch measures speed from 1 Hz GPS fixes, which
// scatter by metres and drop out under trees, bridges and buildings, so the taps follow the same pattern as
// the heart-rate taps (`GuidedNudger`): a smoothed speed, a band, hysteresis, a hold and a minimum gap.

public enum PaceCue: String, Sendable, Equatable {
    case speedUp, slowDown
}

/// A pace tap: which way, and how far off the band the runner is (1 just outside, 3 far), which sets how long and how
/// strong the tap is (`PaceHaptics`).
public struct PaceTap: Sendable, Equatable {
    public var cue: PaceCue
    public var level: Int

    public init(cue: PaceCue, level: Int) {
        self.cue = cue
        self.level = level
    }
}

/// How the wrist says "faster" or "slower" (Martin's request of 22 Dec 2026, replacing decisions H2 and C22 for runs).
/// On by default: the watch saved "off" under the old key, so the key changed (`GuidedOptions`).
public enum PaceHapticStyle: String, Codable, Sendable, CaseIterable {
    /// Buzz = slow down, double taps = speed up (`PaceHaptics`).
    case taps
    /// Colour on the screen only.
    case off
}

/// The watch plays `strong` as a single firm tap (`WKHapticType.start`), `light` as a click (`.click`); the others are the
/// system's own types, used by the phase haptics (`GuidedHaptics`).
public enum HapticAtom: String, Sendable, Equatable {
    case strong, light, stop, notification, directionDown, success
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

/// The pace taps. watchOS has no Core Haptics, so a pattern is a sequence of system haptics the app plays itself. Every
/// number is a design choice (D) to tune on a wrist:
/// - too fast, slow down: a continuous buzz, one `.start` every 0.2 s (Apple: a haptic that cuts a running one waits 100 ms,
///   so the buzz runs together). It gets shorter and lighter as the runner nears the band: 3 s, 2 s strong, 1 s of clicks;
/// - too slow, speed up: double taps ("ta-tam"), 0.18 s apart, a pair every 0.7 s: 3, 2 or 1 pairs, the last one light.
public enum PaceHaptics {
    public static let buzzGap = 0.2
    public static let pairGap = 0.18
    public static let pairSpacing = 0.7
    public static let levels = 1...3

    public static func clamped(_ level: Int) -> Int { min(levels.upperBound, max(levels.lowerBound, level)) }

    /// Strong for the far levels, the click for the nearest.
    public static func atom(level: Int) -> HapticAtom { clamped(level) == 1 ? .light : .strong }

    /// Seconds of the buzz of "slow down": 1, 2 or 3.
    public static func buzzSeconds(level: Int) -> Double { Double(clamped(level)) }

    /// Number of double taps of "speed up": 1, 2 or 3.
    public static func pairs(level: Int) -> Int { clamped(level) }

    public static func pattern(_ cue: PaceCue, level: Int) -> [HapticStep] {
        let atom = atom(level: level)
        switch cue {
        case .slowDown:
            let count = Int((buzzSeconds(level: level) / buzzGap).rounded()) + 1
            return (0..<count).map { HapticStep(offset: Double($0) * buzzGap, atom: atom) }
        case .speedUp:
            return (0..<pairs(level: level)).flatMap { pair in
                let start = Double(pair) * pairSpacing
                return [HapticStep(offset: start, atom: atom), HapticStep(offset: start + pairGap, atom: atom)]
            }
        }
    }

    public static func pattern(_ cue: PaceCue, level: Int, style: PaceHapticStyle) -> [HapticStep] {
        style == .off ? [] : pattern(cue, level: level)
    }

    /// First to last tap.
    public static func duration(_ cue: PaceCue, level: Int) -> Double { pattern(cue, level: level).last?.offset ?? 0 }

    /// How far beyond the band edge a speed is: 2 km/h or more is level 3, 1 km/h level 2, else 1 (D).
    public static func level(kmhBeyondBand beyond: Double) -> Int { beyond >= 2.0 ? 3 : beyond >= 1.0 ? 2 : 1 }

    /// The same for a heart rate beyond the target band: 15 bpm or more is level 3, 8 bpm level 2, else 1 (D).
    public static func level(bpmBeyondBand beyond: Double) -> Int { beyond >= 15 ? 3 : beyond >= 8 ? 2 : 1 }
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

/// A steady run that has had no GPS speed for `noSpeedSeconds` (a treadmill, a hall, a long drop-out) taps by heart rate
/// instead, as with "Screen only" (decision H8, 4 Dec 2026). The time counts from the block's start, and again from every
/// speed, so a run that starts without GPS switches after 60 s and one that loses GPS 60 s after its last speed. A speed
/// coming back (also below `PaceNudger.stoppedKmh`: a stop is not missing GPS) gives the pace taps back at once; their own
/// 30-s hold keeps a pace tap from following a heart-rate tap closely. 60 s is the decision's value (D).
public struct PaceFallback: Sendable {
    public static let noSpeedSeconds = 60.0

    /// Block seconds of the last speed; `nil` before the first one in this block.
    private var lastSpeed: Double?

    public init() {}

    /// A new block.
    public mutating func reset() {
        lastSpeed = nil
    }

    /// `elapsedInBlock`: the block's active seconds (pauses excluded), as `PaceNudger.check` gets them.
    public mutating func usesHeartRate(speedKmh: Double?, elapsedInBlock: Double) -> Bool {
        if speedKmh != nil {
            lastSpeed = elapsedInBlock
            return false
        }
        return elapsedInBlock - (lastSpeed ?? 0) >= Self.noSpeedSeconds
    }
}

/// Decides when the wrist gets a pace tap. All numbers are design choices (D, WORKOUTS.md §5.4):
/// - only in work blocks of at least `minimumBlockSeconds`: a 15-s run is over before a smoothed speed means anything
///   (it gets colour, and the rest screen shows its metres);
/// - none in the first `settleSeconds` of a block (getting up to speed, then one full window of it) or in its last
///   `quietEndSeconds` (the block's own haptic is about to come);
/// - off pace means the smoothed speed `marginKmh` past the band (`GuidedGuide.paceBand`), held for `holdSeconds`;
///   back on pace means inside the band (hysteresis);
/// - while off pace one tap every `repeatSeconds` (Martin, 22 Dec 2026: "once a minute or two"), the first after the excursion
///   has held `holdSeconds`; two taps at least `minimumGapSeconds` apart, the same direction again only after `repeatSeconds`
///   unless the pace came back onto the band in between; each tap says how far off the band the runner is (`PaceHaptics.level`);
/// - no GPS speed, or slower than `stoppedKmh` (a stop at a crossing), ends the excursion: no tap; so does a pause.
public struct PaceNudger: Sendable {
    public static let minimumBlockSeconds = 60
    public static let settleSeconds = 30.0
    public static let quietEndSeconds = 10.0
    public static let marginKmh = 0.5
    public static let holdSeconds = 20.0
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
                               now: Double) -> PaceTap? {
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
        let beyond = off.cue == .speedUp ? band.lowerBound - speedKmh : speedKmh - band.upperBound
        return PaceTap(cue: off.cue, level: PaceHaptics.level(kmhBeyondBand: beyond))
    }
}
