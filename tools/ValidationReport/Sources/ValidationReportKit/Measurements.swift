import AppCore
import Foundation

/// The numbers the validation protocol asks for. Every function states its formula. Nothing here decides anything and
/// no threshold is applied: docs/VALIDATION_DAY.md says which decision each number feeds.
public struct Track {
    public let record: SessionRecord
    /// Fixes, oldest first.
    public let fixes: [LocationSample]
    /// The app's own positional segments (`MovementAnalyzer.segments`: accuracy <= 20 m, jumps and spikes dropped,
    /// gaps above 10 s split the track), computed inside the active intervals as the app does.
    public let segments: [TrackSegment]
    private let byTime: [Double: LocationSample]

    public init(_ record: SessionRecord) {
        self.record = record
        fixes = record.locations.sorted { $0.time < $1.time }
        segments = MovementAnalyzer.segments(fixes, within: record.intervals)
        byTime = Dictionary(fixes.map { ($0.time, $0) }, uniquingKeysWith: { first, _ in first })
    }

    /// The whole recording: from the first fix or heart-rate sample to the last.
    public var span: ClosedRange<Double> {
        let times = record.locations.map(\.time) + record.heartRates.map(\.time)
        return (times.min() ?? 0)...(times.max() ?? 0)
    }

    func fixes(in range: ClosedRange<Double>) -> [LocationSample] { fixes.filter { range.contains($0.time) } }

    func segments(in range: ClosedRange<Double>) -> [TrackSegment] {
        segments.filter { $0.start >= range.lowerBound && $0.end <= range.upperBound }
    }

    func heartRates(in range: ClosedRange<Double>) -> [HeartRateSample] {
        record.heartRates.filter { range.contains($0.time) }.sorted { $0.time < $1.time }
    }

    /// The receiver speed (m/s) of the fix that closes the segment.
    func receiverSpeed(at segment: TrackSegment) -> Double? { byTime[segment.end]?.speed }
}

public enum Measure {
    /// The longest pause between two fixes that still counts as one track: the app's `TrackFilter.maxGap`.
    static let maxGap = TrackFilter().maxGap
    /// How long a heart-rate sample holds when the next one is late: the app's zones (`HeartRateAnalyzer`).
    static let heartRateHold = 30.0
    /// Below this receiver speed (m/s) a segment counts as "standing" in the Z4 trial of note 01.
    public static let stationarySpeed = 0.5

    // MARK: Quality of the fixes

    public struct FixQuality: Equatable {
        public var fixes: Int
        public var withReceiverSpeed: Int
        public var medianAccuracy: Double?
        /// The indicator proposed in note 01 ("podíl času s přesností <= 10 m"), here as a share of fixes.
        public var shareAccuracyWithin10m: Double?
        public var gapsOver10s: Int
        public var longestGap: Double
    }

    /// shareAccuracyWithin10m = count(accuracy <= 10 m) / count(fixes that report an accuracy);
    /// gapsOver10s = count(consecutive fixes more than 10 s apart); longestGap = the largest such difference.
    public static func quality(_ track: Track, _ range: ClosedRange<Double>) -> FixQuality {
        let fixes = track.fixes(in: range)
        let accuracies = fixes.compactMap(\.horizontalAccuracy)
        let gaps = zip(fixes, fixes.dropFirst()).map { $1.time - $0.time }
        return FixQuality(
            fixes: fixes.count,
            withReceiverSpeed: fixes.filter { $0.speed != nil }.count,
            medianAccuracy: median(accuracies),
            shareAccuracyWithin10m: accuracies.isEmpty ? nil : Double(accuracies.filter { $0 <= 10 }.count) / Double(accuracies.count),
            gapsOver10s: gaps.filter { $0 > maxGap }.count,
            longestGap: gaps.max() ?? 0
        )
    }

    // MARK: Standing

    public struct Standing: Equatable {
        public var seconds: Double
        public var fixes: Int
        /// Meters "travelled" by the app's segments: what the app would count.
        public var appMeters: Double
        /// Meters of the plain path through every fix in the block, no filter at all.
        public var rawMeters: Double
        public var appMetersPerMinute: Double
        public var radiusMedian: Double?
        public var radius95: Double?
        public var radiusMax: Double?
        /// The mean position of the fixes (mean latitude, mean longitude).
        public var centre: GeoCoordinate?
        /// What is left of `appMeters` when a segment is dropped if the receiver speed of its closing fix is below
        /// 0.5 m/s (note 01, Z4). A segment whose fix has no receiver speed stays and is counted in
        /// `segmentsWithoutReceiverSpeed`.
        public var metersAfterSpeedRule: Double
        public var segmentsWithoutReceiverSpeed: Int
        /// What is left when a segment is dropped if it is shorter than its own accuracy (the worse of its two fixes).
        public var metersAfterAccuracyRule: Double
        public var segmentCount: Int
        public var medianAccuracy: Double?
    }

    /// appMeters = sum of the meters of the segments inside the block;
    /// rawMeters = sum of the haversine distances of consecutive fixes inside the block;
    /// appMetersPerMinute = appMeters / (block seconds / 60);
    /// radius_i = haversine(fix_i, mean position), the mean position being the mean latitude and the mean longitude;
    /// percentile = nearest rank, sorted[ceil(p * n) - 1];
    /// metersAfterSpeedRule = sum of meters of segments with receiver speed >= 0.5 m/s or none;
    /// metersAfterAccuracyRule = sum of meters of segments with meters >= accuracy or no accuracy.
    public static func standing(_ track: Track, _ range: ClosedRange<Double>) -> Standing {
        let fixes = track.fixes(in: range)
        let segments = track.segments(in: range)
        let appMeters = segments.reduce(0) { $0 + $1.meters }
        let rawMeters = zip(fixes, fixes.dropFirst()).reduce(0) { $0 + Geo.distanceMeters($1.0.coordinate, $1.1.coordinate) }
        let centre = GeoCoordinate(latitude: mean(fixes.map(\.coordinate.latitude)) ?? 0,
                                   longitude: mean(fixes.map(\.coordinate.longitude)) ?? 0)
        let radii = fixes.map { Geo.distanceMeters($0.coordinate, centre) }.sorted()
        let seconds = range.upperBound - range.lowerBound
        return Standing(
            seconds: seconds, fixes: fixes.count, appMeters: appMeters, rawMeters: rawMeters,
            appMetersPerMinute: seconds > 0 ? appMeters / (seconds / 60) : 0,
            radiusMedian: median(radii), radius95: percentile(radii, 0.95), radiusMax: radii.last,
            centre: fixes.isEmpty ? nil : centre,
            metersAfterSpeedRule: segments.filter { (track.receiverSpeed(at: $0) ?? .infinity) >= stationarySpeed }
                .reduce(0) { $0 + $1.meters },
            segmentsWithoutReceiverSpeed: segments.filter { track.receiverSpeed(at: $0) == nil }.count,
            metersAfterAccuracyRule: segments.filter { segment in segment.accuracy.map { segment.meters >= $0 } ?? true }
                .reduce(0) { $0 + $1.meters },
            segmentCount: segments.count,
            medianAccuracy: median(fixes.compactMap(\.horizontalAccuracy))
        )
    }

    // MARK: Lap along the lines

    public struct Lap: Equatable {
        public var appMeters: Double
        public var rawMeters: Double
        public var knownMeters: Double?
        /// (measured - known) / known * 100.
        public var appErrorPercent: Double?
        public var rawErrorPercent: Double?
    }

    /// appMeters and rawMeters as in `standing`; errorPercent = (measured - known) / known * 100.
    public static func lap(_ track: Track, _ range: ClosedRange<Double>, knownMeters: Double?) -> Lap {
        let fixes = track.fixes(in: range)
        let app = track.segments(in: range).reduce(0) { $0 + $1.meters }
        let raw = zip(fixes, fixes.dropFirst()).reduce(0) { $0 + Geo.distanceMeters($1.0.coordinate, $1.1.coordinate) }
        func error(_ measured: Double) -> Double? { knownMeters.map { ($0 > 0) ? (measured - $0) / $0 * 100 : 0 } }
        return Lap(appMeters: app, rawMeters: raw, knownMeters: knownMeters, appErrorPercent: error(app), rawErrorPercent: error(raw))
    }

    // MARK: Flying run

    public struct Flying: Equatable {
        /// m/s. The app's top speed over two consecutive segments (`MovementSummary.sustainedTopSpeed`).
        public var positionalSustained: Double
        /// m/s. The fastest single segment.
        public var positionalSingle: Double
        /// m/s. The highest receiver speed of one fix, and the highest value held over two consecutive fixes.
        public var receiverSingle: Double?
        public var receiverSustained: Double?
        /// m/s. The receiver's own accuracy of its fastest fix.
        public var receiverSpeedAccuracyAtMax: Double?
        /// known / hand seconds, m/s: the average over the timed distance.
        public var handAverage: Double?
        /// Top speed minus the hand-timed average, m/s.
        public var positionalMinusHand: Double?
        public var receiverMinusHand: Double?
    }

    /// positionalSustained = max over consecutive segments of min(speed_i-1, speed_i), speed = meters / seconds;
    /// receiverSustained = max over consecutive fixes (at most 10 s apart) of min(speed_i-1, speed_i);
    /// handAverage = knownMeters / handSeconds; the differences are top speed - handAverage.
    /// The top speed is not expected to equal the average over the distance; the notes give no tolerance.
    public static func flying(_ track: Track, _ range: ClosedRange<Double>, knownMeters: Double?, handSeconds: Double?) -> Flying {
        let segments = track.segments(in: range)
        let summary = MovementAnalyzer.summarize(segments)
        let fixes = track.fixes(in: range)
        let withSpeed = fixes.filter { $0.speed != nil }
        let fastest = withSpeed.max { ($0.speed ?? 0) < ($1.speed ?? 0) }
        let sustained = zip(fixes, fixes.dropFirst()).compactMap { pair -> Double? in
            guard let a = pair.0.speed, let b = pair.1.speed, pair.1.time - pair.0.time <= maxGap else { return nil }
            return min(a, b)
        }.max()
        let hand: Double? = (knownMeters != nil && handSeconds != nil) ? knownMeters! / handSeconds! : nil
        return Flying(
            positionalSustained: summary.sustainedTopSpeed, positionalSingle: summary.topSpeed,
            receiverSingle: fastest?.speed, receiverSustained: sustained,
            receiverSpeedAccuracyAtMax: fastest?.speedAccuracy, handAverage: hand,
            positionalMinusHand: hand.map { summary.sustainedTopSpeed - $0 },
            receiverMinusHand: sustained.flatMap { speed in hand.map { speed - $0 } }
        )
    }

    // MARK: Two speeds by speed band

    public struct BandRow: Equatable {
        public var id: String
        public var lowerKmh: Double
        public var pairs: Int
        public var meanPositional: Double
        public var meanReceiver: Double
        public var meanDifference: Double
        public var meanAbsoluteDifference: Double
    }

    /// One pair per segment whose closing fix has a receiver speed: positional = meters / seconds, receiver = that speed.
    /// The pair goes to the band (the app's `ZoneScale.footballSpeedKmh`) of the mean of the two, so neither speed
    /// chooses the band alone. meanDifference = mean(receiver - positional); meanAbsoluteDifference = mean(|receiver - positional|).
    /// Speeds in m/s. Bands without a pair are left out.
    public static func speedBands(_ track: Track, _ range: ClosedRange<Double>) -> [BandRow] {
        let scale = ZoneScale.footballSpeedKmh
        var pairs: [[(Double, Double)]] = Array(repeating: [], count: scale.bands.count)
        for segment in track.segments(in: range) {
            guard let receiver = track.receiverSpeed(at: segment), segment.duration > 0 else { continue }
            let positional = segment.speed
            guard let band = scale.bandIndex(for: (positional + receiver) / 2 * 3.6) else { continue }
            pairs[band].append((positional, receiver))
        }
        return scale.bands.indices.compactMap { index in
            let rows = pairs[index]
            guard !rows.isEmpty else { return nil }
            let positional = rows.map(\.0), receiver = rows.map(\.1)
            let differences = zip(receiver, positional).map { $0 - $1 }
            return BandRow(
                id: scale.bands[index].id, lowerKmh: scale.bands[index].lowerBound, pairs: rows.count,
                meanPositional: mean(positional) ?? 0, meanReceiver: mean(receiver) ?? 0,
                meanDifference: mean(differences) ?? 0, meanAbsoluteDifference: mean(differences.map { abs($0) }) ?? 0
            )
        }
    }

    // MARK: Most intense 5 minutes

    public struct BestWindow: Equatable {
        /// Seconds since the session start.
        public var start: Double
        public var metersPerMinute: Double
        /// Tracked seconds inside the window / window seconds.
        public var trackedShare: Double
    }

    public static let windowSeconds = 300.0

    /// Over every window of 300 s that starts at the start of a piece and lies inside the block:
    /// metersPerMinute = sum of meters of the pieces inside the window / 5. The window with the highest value wins.
    /// Pieces are the app's segments (positional) or, for the receiver, speed_i * dt between consecutive fixes
    /// at most 10 s apart. trackedShare = sum of piece seconds / 300. `nil` when the block is shorter than 300 s.
    public static func bestWindow(pieces: [(start: Double, end: Double, meters: Double)], _ range: ClosedRange<Double>) -> BestWindow? {
        guard range.upperBound - range.lowerBound >= windowSeconds else { return nil }
        let sorted = pieces.filter { range.contains($0.start) && range.contains($0.end) }.sorted { $0.start < $1.start }
        var best: BestWindow?
        for first in sorted where first.start + windowSeconds <= range.upperBound {
            var meters = 0.0, seconds = 0.0
            for piece in sorted where piece.start >= first.start {
                if piece.end > first.start + windowSeconds { break }
                meters += piece.meters
                seconds += piece.end - piece.start
            }
            let value = meters / (windowSeconds / 60)
            if best == nil || value > best!.metersPerMinute {
                best = BestWindow(start: first.start, metersPerMinute: value, trackedShare: seconds / windowSeconds)
            }
        }
        return best
    }

    public static func positionalPieces(_ track: Track, _ range: ClosedRange<Double>) -> [(start: Double, end: Double, meters: Double)] {
        track.segments(in: range).map { ($0.start, $0.end, $0.meters) }
    }

    public static func receiverPieces(_ track: Track, _ range: ClosedRange<Double>) -> [(start: Double, end: Double, meters: Double)] {
        let fixes = track.fixes(in: range)
        return zip(fixes, fixes.dropFirst()).compactMap { pair in
            let dt = pair.1.time - pair.0.time
            guard let speed = pair.1.speed, dt > 0, dt <= maxGap else { return nil }
            return (pair.0.time, pair.1.time, speed * dt)
        }
    }

    // MARK: Heart rate

    public struct HeartRateCoverage: Equatable {
        public var seconds: Double
        public var samples: Int
        public var coveredSeconds: Double
        /// coveredSeconds / seconds.
        public var coverage: Double
        public var gapsOver30s: Int
        public var longestGap: Double
        /// Median seconds between consecutive samples (about 1 s from a strap, about 5 s from the watch sensor, notes 02 and 27).
        public var medianInterval: Double?
        public var mean: Double?
        public var maximum: Double?
        public var maxHeartRate: Double?
        public var secondsAtOrAbove85: Double?
        public var secondsAtOrAbove90: Double?
    }

    /// Each sample holds until the next one, at most 30 s, the last one until the end of the block (coveredSeconds =
    /// sum of those holds); coverage = coveredSeconds / block seconds; a gap is the time between two samples, or from the
    /// block edge to the first or last sample, above 30 s.
    /// medianInterval = median of the differences of consecutive sample times.
    /// secondsAtOrAbove90 = `HeartRateAnalyzer.secondsAtOrAbove` of the app with bpm = 0.9 * maxHeartRate (the same
    /// rule the app's zones use); 85 likewise. Both are `nil` without a maximum heart rate.
    public static func heartRate(_ track: Track, _ range: ClosedRange<Double>, maxHeartRate: Double?) -> HeartRateCoverage {
        let samples = track.heartRates(in: range)
        let seconds = range.upperBound - range.lowerBound
        let times = [range.lowerBound] + samples.map(\.time) + [range.upperBound]
        let gaps = zip(times, times.dropFirst()).map { $1 - $0 }
        let covered = samples.indices.reduce(0.0) { total, index in
            let next = index + 1 < samples.count ? samples[index + 1].time : range.upperBound
            return total + min(next - samples[index].time, heartRateHold)
        }
        return HeartRateCoverage(
            seconds: seconds, samples: samples.count, coveredSeconds: covered,
            coverage: seconds > 0 ? covered / seconds : 0,
            gapsOver30s: gaps.filter { $0 > heartRateHold }.count, longestGap: gaps.max() ?? 0,
            medianInterval: median(zip(samples, samples.dropFirst()).map { $1.time - $0.time }),
            mean: mean(samples.map(\.bpm)), maximum: samples.map(\.bpm).max(), maxHeartRate: maxHeartRate,
            secondsAtOrAbove85: maxHeartRate.map { HeartRateAnalyzer.secondsAtOrAbove(samples, bpm: 0.85 * $0) },
            secondsAtOrAbove90: maxHeartRate.map { HeartRateAnalyzer.secondsAtOrAbove(samples, bpm: 0.90 * $0) }
        )
    }

    public struct HeartRateAgreement: Equatable {
        public var pairs: Int
        /// other - this, bpm.
        public var meanDifference: Double
        public var meanAbsoluteDifference: Double
        public var shareWithin5: Double
    }

    /// Each sample of this recording is paired with the nearest sample of the other one in absolute time (start date +
    /// seconds), when it is at most 3 s away. meanDifference = mean(other - this); meanAbsoluteDifference =
    /// mean(|other - this|); shareWithin5 = count(|other - this| <= 5 bpm) / pairs. The 5 bpm is only a yardstick from
    /// note 27 (published accuracy "to 5 beats"), not a pass mark.
    public static func agreement(_ track: Track, _ range: ClosedRange<Double>, with other: SessionRecord) -> HeartRateAgreement? {
        let others = other.heartRates.map { (other.startDate.timeIntervalSince1970 + $0.time, $0.bpm) }.sorted { $0.0 < $1.0 }
        let offset = track.record.startDate.timeIntervalSince1970
        let differences = track.heartRates(in: range).compactMap { sample -> Double? in
            let at = offset + sample.time
            guard let nearest = others.min(by: { abs($0.0 - at) < abs($1.0 - at) }), abs(nearest.0 - at) <= 3 else { return nil }
            return nearest.1 - sample.bpm
        }
        guard !differences.isEmpty else { return nil }
        return HeartRateAgreement(
            pairs: differences.count, meanDifference: mean(differences) ?? 0,
            meanAbsoluteDifference: mean(differences.map { abs($0) }) ?? 0,
            shareWithin5: Double(differences.filter { abs($0) <= 5 }.count) / Double(differences.count)
        )
    }

    // MARK: Helpers

    static func mean(_ values: [Double]) -> Double? {
        values.isEmpty ? nil : values.reduce(0, +) / Double(values.count)
    }

    static func median(_ values: [Double]) -> Double? {
        guard !values.isEmpty else { return nil }
        let sorted = values.sorted()
        let middle = sorted.count / 2
        return sorted.count % 2 == 1 ? sorted[middle] : (sorted[middle - 1] + sorted[middle]) / 2
    }

    static func percentile(_ sorted: [Double], _ share: Double) -> Double? {
        guard !sorted.isEmpty else { return nil }
        return sorted[max(0, Int((share * Double(sorted.count)).rounded(.up)) - 1)]
    }
}
