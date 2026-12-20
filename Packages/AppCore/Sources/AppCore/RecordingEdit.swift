import Foundation

// Edit of a recording after the match (package D1, decisions C16, C24 and P28 of the December 2026 research): the player
// trims the start or the end, moves the end of a half, adds time off the pitch inside a half or takes it away again, and
// goes back to the watch's own stretches. The samples (GPS, heart rate) and the marks are never changed or deleted: an edit
// replaces only `SessionRecord.intervals`, and the stretches the watch recorded stay in `SessionRecord.watchIntervals`.
// The app never edits by itself; `RecordingEditHints` only offers.
// docs/research/algorithms/RECORDING_EDIT.md.

public enum RecordingEdit {
    /// No stretch the edit makes or changes is shorter than this: a tap on the wrong time must not leave a stretch that
    /// holds a sprint's worth of data. Our choice, not a measured limit.
    public static let minimumStretchSeconds = 60.0

    /// A time counts as recorded when a GPS fix or a heart-rate reading lies within this many seconds of it and no two
    /// neighbouring readings are further apart. Our choice: the watch reads GPS once a second and heart rate every few
    /// seconds, and it keeps nothing while paused.
    public static let sampleToleranceSeconds = 10.0

    public enum Refusal: Error, Equatable, Sendable {
        /// The result would hold no stretch on the pitch.
        case noStretchLeft
        /// A half would hold no stretch on the pitch.
        case halfWouldBeEmpty
        /// A stretch that the edit makes or changes is shorter than `minimumStretchSeconds`.
        case stretchTooShort
        /// A stretch reaches outside the time the watch recorded (first to last reading, and its own stretches).
        case outsideRecording
        /// A stretch covers a time when the watch was paused and kept no readings.
        case noSamples
        /// Stretches overlap or are out of order.
        case overlap
        /// The two stretches to join belong to different halves, or there is no such pair.
        case notSameHalf
        /// The time off the pitch lies outside every stretch, or the stretch does not exist.
        case nothingToChange
    }

    /// What an edit is checked against: the stretches the watch recorded and when the watch kept readings.
    public struct Basis: Sendable {
        /// The stretches the watch recorded, ordered.
        public let watch: [ActiveInterval]
        /// Every reading time (GPS and heart rate), ordered.
        let samples: [Double]
        /// The recorded time: from the first reading or watch stretch to the last.
        public let lowerBound: Double
        public let upperBound: Double

        public init(record: SessionRecord) {
            watch = record.originalIntervals.sorted { $0.start < $1.start }
            samples = (record.locations.map(\.time) + record.heartRates.map(\.time)).sorted()
            let starts = watch.map(\.start) + (samples.first.map { [$0] } ?? [])
            let ends = watch.map(\.end) + (samples.last.map { [$0] } ?? [])
            lowerBound = starts.min() ?? 0
            upperBound = ends.max() ?? 0
        }

        // MARK: Operations (each returns the new stretches or throws and changes nothing)

        /// The match starts later: what lies before `time` leaves the pitch time. An earlier `time` extends the first
        /// stretch where the watch kept readings.
        public func trimStart(_ stretches: [ActiveInterval], to time: Double) throws -> [ActiveInterval] {
            var result: [ActiveInterval] = []
            var dropped = false
            for stretch in Self.ordered(stretches) {
                if stretch.end <= time {
                    dropped = true
                    continue
                }
                var kept = stretch
                if result.isEmpty { kept.start = dropped ? max(stretch.start, time) : time }
                result.append(kept)
            }
            return try checked(result, from: stretches)
        }

        /// The match ends earlier (or later, where the watch kept readings): what lies after `time` leaves.
        public func trimEnd(_ stretches: [ActiveInterval], to time: Double) throws -> [ActiveInterval] {
            var result: [ActiveInterval] = []
            var dropped = false
            for stretch in Self.ordered(stretches).reversed() {
                if stretch.start >= time {
                    dropped = true
                    continue
                }
                var kept = stretch
                if result.isEmpty { kept.end = dropped ? min(stretch.end, time) : time }
                result.append(kept)
            }
            return try checked(result.reversed(), from: stretches)
        }

        /// Moves the end of half `period` and the start of the next half. `nil` leaves that edge as it is.
        public func moveHalfBoundary(_ stretches: [ActiveInterval], period: Int, end: Double?,
                                     nextStart: Double?) throws -> [ActiveInterval] {
            var result = Self.ordered(stretches)
            guard let last = result.lastIndex(where: { $0.period == period }),
                  let first = result.firstIndex(where: { $0.period == period + 1 }) else { throw Refusal.notSameHalf }
            if let end { result[last].end = end }
            if let nextStart { result[first].start = nextStart }
            return try checked(result, from: stretches)
        }

        /// One edge of one stretch (the row editor). The first start and the last end drop the stretches they pass,
        /// like `trimStart` and `trimEnd`; any other edge only moves.
        public func moveStart(of index: Int, in stretches: [ActiveInterval], to time: Double) throws -> [ActiveInterval] {
            let ordered = Self.ordered(stretches)
            guard ordered.indices.contains(index) else { throw Refusal.nothingToChange }
            if index == 0 { return try trimStart(stretches, to: time) }
            var result = ordered
            result[index].start = time
            return try checked(result, from: stretches)
        }

        public func moveEnd(of index: Int, in stretches: [ActiveInterval], to time: Double) throws -> [ActiveInterval] {
            let ordered = Self.ordered(stretches)
            guard ordered.indices.contains(index) else { throw Refusal.nothingToChange }
            if index == ordered.count - 1 { return try trimEnd(stretches, to: time) }
            var result = ordered
            result[index].end = time
            return try checked(result, from: stretches)
        }

        /// Time off the pitch from `from` to `to`: a stretch that holds it is split in two, one that it reaches into is
        /// shortened, one it covers leaves. Every stretch that remains of a cut stretch must last `minimumStretchSeconds`.
        public func addTimeOff(_ stretches: [ActiveInterval], from: Double, to: Double) throws -> [ActiveInterval] {
            guard to > from else { throw Refusal.nothingToChange }
            var result: [ActiveInterval] = []
            var touched = false
            for stretch in Self.ordered(stretches) {
                guard stretch.start < to, stretch.end > from else {
                    result.append(stretch)
                    continue
                }
                touched = true
                if stretch.start < from {
                    result.append(ActiveInterval(period: stretch.period, start: stretch.start, end: from))
                }
                if stretch.end > to {
                    result.append(ActiveInterval(period: stretch.period, start: to, end: stretch.end))
                }
            }
            guard touched else { throw Refusal.nothingToChange }
            return try checked(result, from: stretches)
        }

        /// Joins the stretch `index` and the next one of the same half: the time between them is on the pitch again,
        /// which needs readings from the watch there.
        public func removeTimeOff(after index: Int, in stretches: [ActiveInterval]) throws -> [ActiveInterval] {
            let ordered = Self.ordered(stretches)
            guard ordered.indices.contains(index), ordered.indices.contains(index + 1),
                  ordered[index].period == ordered[index + 1].period else { throw Refusal.notSameHalf }
            var result = ordered
            result[index].end = result[index + 1].end
            result.remove(at: index + 1)
            return try checked(result, from: stretches)
        }

        /// The watch's own stretches, exactly.
        public func restore() -> [ActiveInterval] { watch }

        // MARK: Rules

        /// Throws the first rule the stretches break. `previous` is what the player had before this step: a stretch
        /// the step did not change, and a stretch of the watch, is not judged again for its length or its readings
        /// (a watch stretch of 20 s stays).
        public func validate(_ stretches: [ActiveInterval], changedFrom previous: [ActiveInterval]) throws {
            let ordered = Self.ordered(stretches)
            guard !ordered.isEmpty else { throw Refusal.noStretchLeft }
            for (a, b) in zip(ordered, ordered.dropFirst()) {
                guard b.start >= a.end, b.period >= a.period else { throw Refusal.overlap }
            }
            // The halves of the step before, or the watch's own: a match split into halves after an edit (`HalfTimeFinder`) has
            // more halves than the watch recorded and must stay editable, and the way back must stay open.
            let halves = Set(ordered.map(\.period))
            guard halves == Set(previous.map(\.period)) || halves == Set(watch.map(\.period)) else {
                throw Refusal.halfWouldBeEmpty
            }
            for stretch in ordered {
                guard stretch.end > stretch.start else { throw Refusal.stretchTooShort }
                guard stretch.start >= lowerBound, stretch.end <= upperBound else { throw Refusal.outsideRecording }
                if previous.contains(stretch) || watch.contains(stretch) { continue }
                guard stretch.duration >= RecordingEdit.minimumStretchSeconds else { throw Refusal.stretchTooShort }
                for gap in Self.outside(stretch, of: watch) where !hasReadings(from: gap.start, to: gap.end) {
                    throw Refusal.noSamples
                }
            }
        }

        private func checked(_ result: [ActiveInterval], from previous: [ActiveInterval]) throws -> [ActiveInterval] {
            let ordered = Self.ordered(result)
            try validate(ordered, changedFrom: previous)
            return ordered
        }

        /// Readings lie within `sampleToleranceSeconds` of every time in `from...to`.
        func hasReadings(from: Double, to: Double) -> Bool {
            let tolerance = RecordingEdit.sampleToleranceSeconds
            let near = samples.filter { $0 >= from - tolerance && $0 <= to + tolerance }
            guard let first = near.first, let last = near.last, first <= from + tolerance, last >= to - tolerance else {
                return false
            }
            return zip(near, near.dropFirst()).allSatisfy { $1 - $0 <= tolerance }
        }

        static func ordered(_ stretches: [ActiveInterval]) -> [ActiveInterval] {
            stretches.sorted { ($0.start, $0.end) < ($1.start, $1.end) }
        }

        /// The parts of `stretch` that no stretch of `covered` holds.
        static func outside(_ stretch: ActiveInterval, of covered: [ActiveInterval]) -> [(start: Double, end: Double)] {
            var parts: [(start: Double, end: Double)] = [(stretch.start, stretch.end)]
            for other in covered {
                parts = parts.flatMap { part -> [(start: Double, end: Double)] in
                    guard other.start < part.end, other.end > part.start else { return [part] }
                    var pieces: [(start: Double, end: Double)] = []
                    if part.start < other.start { pieces.append((part.start, other.start)) }
                    if other.end < part.end { pieces.append((other.end, part.end)) }
                    return pieces
                }
            }
            return parts
        }
    }

    /// The record with `stretches` as its time on the pitch. The watch's stretches are kept (once, the first edit's
    /// starting point); stretches equal to them make the record unedited again and store nothing.
    public static func applying(_ stretches: [ActiveInterval], to record: SessionRecord) -> SessionRecord {
        var out = record
        let original = record.originalIntervals
        let sorted = Basis.ordered(stretches)
        if sorted == Basis.ordered(original) {
            out.intervals = original
            out.watchIntervals = nil
        } else {
            out.watchIntervals = original
            out.intervals = sorted
        }
        return out
    }

    /// Minutes on the pitch for the match line "On the pitch 0–32, 51–78 min": each stretch from its start to its end on
    /// the match's own minute scale, time off the pitch inside a half counted (the minutes pass although the player is
    /// off). A half starts at its planned length times its number, else where the earlier halves ended.
    public static func pitchMinutes(of record: SessionRecord) -> [ClosedRange<Int>] {
        let stretches = Basis.ordered(record.intervals)
        var halfStart: [Int: Double] = [:]
        var base: [Int: Double] = [:]
        var carried = 0.0
        for period in Set(stretches.map(\.period)).sorted() {
            let inHalf = stretches.filter { $0.period == period }
            let start = inHalf.map(\.start).min() ?? 0
            halfStart[period] = start
            if let planned = record.plannedPeriodMinutes {
                base[period] = Double(period * planned) * 60
            } else {
                base[period] = carried
            }
            carried = (base[period] ?? 0) + ((inHalf.map(\.end).max() ?? start) - start)
        }
        return stretches.map { stretch in
            let offset = base[stretch.period] ?? 0
            let origin = halfStart[stretch.period] ?? 0
            let from = (offset + stretch.start - origin) / 60
            let to = (offset + stretch.end - origin) / 60
            let low = Int(from.rounded(.down))
            return low...max(low, Int(to.rounded()))
        }
    }

    /// "0–32, 51–78", merged where two stretches meet.
    public static func pitchMinutesText(of record: SessionRecord) -> String {
        var merged: [ClosedRange<Int>] = []
        for range in pitchMinutes(of: record) {
            if let last = merged.last, range.lowerBound <= last.upperBound {
                merged[merged.count - 1] = last.lowerBound...max(last.upperBound, range.upperBound)
            } else {
                merged.append(range)
            }
        }
        return merged.map { "\($0.lowerBound)–\($0.upperBound)" }.joined(separator: ", ")
    }

    /// The match details name the stretches when a half holds more than one (time off the pitch), or when the recording was
    /// edited. Two halves of one stretch each are an ordinary match.
    public static func showsStretches(_ record: SessionRecord) -> Bool {
        guard record.kind == .match else { return false }
        return record.isEdited || Dictionary(grouping: record.intervals, by: \.period).values.contains { $0.count > 1 }
    }

    /// A recording the edit screen can work on: it has stretches and readings of its own (not added by hand).
    public static func isEditable(_ record: SessionRecord) -> Bool {
        record.addedByHand != true && !record.intervals.isEmpty && (!record.locations.isEmpty || !record.heartRates.isEmpty)
    }

    /// The stretches as saved by the edit screen: validated against the record's basis, then stored.
    public static func edited(_ record: SessionRecord, stretches: [ActiveInterval]) throws -> SessionRecord {
        let basis = Basis(record: record)
        try basis.validate(stretches, changedFrom: record.intervals)
        return applying(stretches, to: record)
    }
}

extension SessionLibrary {
    /// Saves the player's edit of the time on the pitch and analyses the session again from the new stretches, as
    /// `updateDetails` does after a change of details: the same path, the stored anchors, no new analysis version.
    @discardableResult
    public func editRecording(_ id: UUID, stretches: [ActiveInterval], settings: AppSettings,
                              now: Date) throws -> SessionSummary {
        let record = try store.record(id)
        return try save(try RecordingEdit.edited(record, stretches: stretches), settings: settings, now: now)
    }
}
