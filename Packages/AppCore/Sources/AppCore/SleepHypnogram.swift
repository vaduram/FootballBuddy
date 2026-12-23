import Foundation

/// Last night's stages over time, for the picture on Today: one segment per run of the same stage. Built from the
/// samples Health holds; nothing is stored or sent. Nights without timed stages have none (Today draws the stage bar).
public struct SleepHypnogram: Sendable, Hashable {
    public struct Segment: Sendable, Hashable {
        public var stage: SleepStage
        public var start: Date
        public var end: Date

        public init(stage: SleepStage, start: Date, end: Date) {
            self.stage = stage
            self.start = start
            self.end = end
        }

        public var seconds: Double { end.timeIntervalSince(start) }
    }

    public var segments: [Segment]

    public init(segments: [Segment]) {
        self.segments = segments
    }

    public var start: Date { segments.first?.start ?? .distantPast }
    public var end: Date { segments.last?.end ?? .distantPast }
    public var seconds: Double { max(0, end.timeIntervalSince(start)) }

    /// The staged samples of the device that wrote the night's stages, between the night's first sleep and last wake-up.
    /// Where samples overlap the more specific stage wins, as in `SleepStageBreakdown`. `nil` when the night has no stages
    /// or its times, or fewer than two runs come out.
    public static func lastNight(samples: [HealthSleepSample], night: SleepNight) -> SleepHypnogram? {
        guard let from = night.startedAt, let to = night.endedAt, night.stages != nil, to > from else { return nil }
        let sourceID = night.stagesFrom?.id
        let relevant = samples.filter {
            $0.stage != nil && $0.end > from && $0.start < to && $0.end > $0.start && (sourceID == nil || $0.source.id == sourceID)
        }
        guard !relevant.isEmpty else { return nil }
        var points = Set([from, to])
        for sample in relevant {
            points.insert(max(sample.start, from))
            points.insert(min(sample.end, to))
        }
        var segments: [Segment] = []
        for (a, b) in zip(points.sorted(), points.sorted().dropFirst()) {
            let covering = relevant.filter { $0.start <= a && $0.end >= b }
            guard let stage = covering.compactMap(\.stage).max(by: { $0.priority < $1.priority }) else { continue }
            if let last = segments.last, last.stage == stage, last.end == a {
                segments[segments.count - 1].end = b
            } else {
                segments.append(Segment(stage: stage, start: a, end: b))
            }
        }
        return segments.count >= 2 ? SleepHypnogram(segments: segments) : nil
    }
}
