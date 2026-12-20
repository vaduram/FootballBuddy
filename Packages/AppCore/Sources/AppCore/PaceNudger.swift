import Foundation

// Pace taps during a guided run (WORKOUTS.md §5.4). The watch measures speed from 1 Hz GPS fixes, which
// scatter by metres and drop out under trees, bridges and buildings, so the taps follow the same pattern as
// the heart-rate taps (`GuidedNudger`): a smoothed speed, a band, hysteresis, a hold and a minimum gap.

public enum PaceCue: String, Sendable, Equatable {
    case speedUp, slowDown
}

/// How the wrist says "faster" or "slower" (decision H2, 4 Dec 2026: rhythms instead of 1×/2× taps). watchOS has no custom
/// haptic patterns (Core Haptics is not on the watch), so a rhythm is a sequence of system haptics the app plays itself.
/// Off by default (decision C22): Apple warns that overused and overlapping clicks lose their use, and nobody has tested
/// whether five clicks can be told apart on a running wrist. The player can turn the rhythm on on the plan screen.
public enum PaceHapticStyle: String, Codable, Sendable, CaseIterable {
    /// Taps that come faster and faster: speed up. Taps that come slower and slower: slow down.
    case rhythm
    /// Colour on the screen only: the default.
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

/// The pace rhythms (decision H2, 4 Dec 2026). Every number is a design choice (D) to measure on a Series 4+ watch
/// (ROADMAP.md device checklist): about 1.7 s in all (Martin: 1–2 s), each gap about 0.82 × the one before, the shortest
/// 0.3 s, three times the 100 ms Apple waits before a haptic that cuts a running one (`WKInterfaceDevice.play` docs).
public enum PaceHaptics {
    /// Seconds between the taps of "speed up", longest first: the taps come closer and closer. "Slow down" plays the same
    /// gaps the other way round.
    public static let speedUpGaps: [Double] = [0.55, 0.45, 0.37, 0.30]
    /// Every tap of a rhythm: the click, the shortest system haptic (inferred from its purpose; Apple gives no durations),
    /// so 0.3 s gaps do not cut each other. If it is too weak to feel while running, `.strong` (`.start`) is the fallback.
    public static let atom: HapticAtom = .light

    /// First to last tap of either rhythm.
    public static var duration: Double { speedUpGaps.reduce(0, +) }

    /// Seconds of every tap after the first one, starting at 0.
    public static func offsets(_ cue: PaceCue) -> [Double] {
        let gaps = cue == .speedUp ? speedUpGaps : Array(speedUpGaps.reversed())
        var offsets = [0.0]
        for gap in gaps {
            offsets.append((offsets.last ?? 0) + gap)
        }
        return offsets
    }

    public static func pattern(_ cue: PaceCue, style: PaceHapticStyle) -> [HapticStep] {
        switch style {
        case .off: return []
        case .rhythm: return offsets(cue).map { HapticStep(offset: $0, atom: atom) }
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
