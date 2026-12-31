import Foundation

/// Compact binary form of a whole session for the watch → phone transfer:
/// "FBS1", the metadata as JSON, then the sample columns. About 6 bytes per GPS fix instead of ~80 in JSON.
/// "FBS2" is the same with the receiver's speed and course in the location columns (`SampleColumns`); a session
/// whose fixes carry none of them is still written as "FBS1", so a reader of the older format can read it.
/// Both are read.
public enum CompactSessionCodec {
    static let magic = Data([0x46, 0x42, 0x53, 0x31])
    static let magicV2 = Data([0x46, 0x42, 0x53, 0x32])

    public static func isCompact(_ data: Data) -> Bool {
        data.prefix(magic.count) == magic || data.prefix(magicV2.count) == magicV2
    }

    public static func encode(_ record: SessionRecord) throws -> Data {
        var meta = record
        meta.locations = []
        meta.heartRates = []
        let receiverFields = record.locations.contains(where: \.hasReceiverFields)
        var w = ByteWriter()
        (receiverFields ? magicV2 : magic).forEach { w.byte($0) }
        w.bytes(try SessionCodec.encode(meta))
        try SampleColumns.write(record.locations, to: &w, receiverFields: receiverFields)
        try SampleColumns.write(record.heartRates, to: &w)
        return w.data
    }

    public static func decode(_ data: Data) throws -> SessionRecord {
        guard isCompact(data) else { throw BinaryFormatError.malformed }
        var r = ByteReader(data.dropFirst(magic.count))
        var record = try SessionCodec.decodeJSON(r.bytes())
        record.locations = try SampleColumns.readLocations(&r, receiverFields: data.prefix(magic.count) == magicV2)
        record.heartRates = try SampleColumns.readHeartRates(&r)
        return record
    }
}

public enum JournalTransition: UInt8, Sendable, CaseIterable {
    case start = 1, pause, resume, endPeriod, startNextPeriod, finish
}

public enum JournalEvent: Sendable, Equatable {
    case header(SessionRecord)
    case transition(JournalTransition, Double)
    case locations([LocationSample])
    case heartRates([HeartRateSample])
    case mark(SessionMark)
    case motionWindow(MotionWindow)
    case strongKicks([Double])
    case strongKickWindow(MotionWindow, kickTime: Double)
}

/// Crash safety on the watch: an append-only log of what happened during the session.
/// Replaying it rebuilds the recorder exactly as it was at the last write.
public enum SessionJournal {
    private enum Tag: UInt8 {
        case header = 1, transition, locations, heartRates, mark, motionWindow
        /// `locations` with the receiver fields. Written only for samples that carry some, so a journal without
        /// them stays readable by the older app.
        case locationsWithReceiver
        /// Written only with kick data on.
        case strongKicks
        case strongKickWindow
    }

    public static func encode(_ event: JournalEvent) throws -> Data {
        var payload = ByteWriter()
        let tag: Tag
        switch event {
        case .header(let record):
            tag = .header
            var meta = record
            meta.locations = []
            meta.heartRates = []
            meta.marks = []
            meta.intervals = []
            meta.motionWindows = nil
            meta.strongKicks = nil
            meta.strongKickWindows = nil
            payload.bytes(try SessionCodec.encode(meta))
        case .transition(let kind, let time):
            tag = .transition
            payload.byte(kind.rawValue)
            payload.signed(Int64((time * 100).rounded()))
        case .locations(let samples):
            let receiverFields = samples.contains(where: \.hasReceiverFields)
            tag = receiverFields ? .locationsWithReceiver : .locations
            try SampleColumns.write(samples, to: &payload, receiverFields: receiverFields)
        case .heartRates(let samples):
            tag = .heartRates
            try SampleColumns.write(samples, to: &payload)
        case .mark(let mark):
            tag = .mark
            payload.signed(Int64((mark.time * 100).rounded()))
            payload.bytes(Data(mark.kind.rawValue.utf8))
        case .motionWindow(let window):
            tag = .motionWindow
            write(window, to: &payload)
        case .strongKickWindow(let window, let kickTime):
            tag = .strongKickWindow
            payload.signed(Int64((kickTime * 100).rounded()))
            write(window, to: &payload)
        case .strongKicks(let times):
            tag = .strongKicks
            payload.varint(UInt64(times.count))
            for time in times { payload.signed(Int64((time * 100).rounded())) }
        }
        var chunk = ByteWriter()
        chunk.byte(tag.rawValue)
        chunk.bytes(payload.data)
        return chunk.data
    }

    private static func write(_ window: MotionWindow, to payload: inout ByteWriter) {
        payload.signed(Int64((window.start * 10_000).rounded()))
        payload.varint(UInt64(window.sampleRate.rounded()))
        payload.varint(UInt64(window.count))
        payload.bytes(window.samples)
    }

    private static func window(_ r: inout ByteReader) throws -> MotionWindow {
        let start = Double(try r.signed()) / 10_000
        let rate = Double(try r.varint())
        let count = try r.count()
        return MotionWindow(start: start, sampleRate: rate, count: count, samples: try r.bytes())
    }

    /// Events in order. A chunk cut short by a crash mid-write, and anything after it, is ignored.
    public static func decode(_ data: Data) -> [JournalEvent] {
        read(data).events
    }

    /// Bytes at the start of `data` that hold whole chunks. `decode` ignores everything after a
    /// torn chunk, so the file is cut back to this length before anything is appended again.
    public static func validLength(_ data: Data) -> Int {
        read(data).length
    }

    private static func read(_ data: Data) -> (events: [JournalEvent], length: Int) {
        var reader = ByteReader(data)
        var events: [JournalEvent] = []
        var length = 0
        while !reader.isAtEnd {
            guard let rawTag = try? reader.byte(), let tag = Tag(rawValue: rawTag),
                  let payload = try? reader.bytes(),
                  let event = try? decodePayload(tag, payload) else { break }
            events.append(event)
            length = reader.offset
        }
        return (events, length)
    }

    /// The whole journal of a recorder as it stands, to replace a file that missed writes (storage full).
    public static func snapshot(_ recorder: SessionRecorder) throws -> Data {
        let record = recorder.record
        var data = try encode(.header(record))
        guard recorder.state != .ready else { return data }
        var stretches = record.intervals.map { (period: $0.period, start: $0.start, end: Optional($0.end)) }
        if let open = recorder.openIntervalStart { stretches.append((recorder.currentPeriod, open, nil)) }
        for (index, stretch) in stretches.enumerated() {
            let kind: JournalTransition = index == 0 ? .start : stretches[index - 1].period == stretch.period ? .resume : .startNextPeriod
            data += try encode(.transition(kind, stretch.start))
            // A sample belongs to the stretch it was added in: up to the next one's start, also past a break dated back.
            let from = index == 0 ? -Double.infinity : stretch.start
            let to = index + 1 < stretches.count ? stretches[index + 1].start : .infinity
            func isHere(_ time: Double) -> Bool { time >= from && time < to }
            let locations = record.locations.filter { isHere($0.time) }
            if !locations.isEmpty { data += try encode(.locations(locations)) }
            let heartRates = record.heartRates.filter { isHere($0.time) }
            if !heartRates.isEmpty { data += try encode(.heartRates(heartRates)) }
            for mark in record.marks where isHere(mark.time) { data += try encode(.mark(mark)) }
            for window in record.motionWindows ?? [] where isHere(window.start) { data += try encode(.motionWindow(window)) }
            guard let end = stretch.end else { continue }
            if index + 1 < stretches.count {
                data += try encode(.transition(stretches[index + 1].period == stretch.period ? .pause : .endPeriod, end))
            } else {
                switch recorder.state {
                case .paused: data += try encode(.transition(.pause, end))
                case .betweenPeriods: data += try encode(.transition(.endPeriod, end))
                case .finished: data += try encode(.transition(.finish, end))
                case .ready, .running: break
                }
            }
        }
        if let kicks = record.strongKicks { data += try encode(.strongKicks(kicks)) }
        for window in record.strongKickWindows ?? [] {
            data += try encode(.strongKickWindow(window, kickTime: window.start + KickWindows.halfSeconds))
        }
        return data
    }

    /// The session in a journal that is no longer the running one (set aside because the outbox
    /// could not take it): ended where its record stops when the finish never reached the file,
    /// `nil` when it never started.
    public static func finishedRecord(_ data: Data) -> SessionRecord? {
        guard var recorder = replay(decode(data)) else { return nil }
        switch recorder.state {
        case .ready:
            return nil
        case .finished:
            return recorder.record
        case .running, .paused, .betweenPeriods:
            return recorder.finish(at: InterruptedSession.lastActivity(recorder.record))
        }
    }

    private static func decodePayload(_ tag: Tag, _ payload: Data) throws -> JournalEvent {
        var r = ByteReader(payload)
        switch tag {
        case .header:
            return .header(try SessionCodec.decodeJSON(r.bytes()))
        case .transition:
            guard let kind = JournalTransition(rawValue: try r.byte()) else { throw BinaryFormatError.malformed }
            return .transition(kind, Double(try r.signed()) / 100)
        case .locations:
            return .locations(try SampleColumns.readLocations(&r))
        case .locationsWithReceiver:
            return .locations(try SampleColumns.readLocations(&r, receiverFields: true))
        case .heartRates:
            return .heartRates(try SampleColumns.readHeartRates(&r))
        case .mark:
            let time = Double(try r.signed()) / 100
            guard let kind = MarkKind(rawValue: String(decoding: try r.bytes(), as: UTF8.self)) else {
                throw BinaryFormatError.malformed
            }
            return .mark(SessionMark(time: time, kind: kind))
        case .motionWindow:
            return .motionWindow(try window(&r))
        case .strongKickWindow:
            let kickTime = Double(try r.signed()) / 100
            return .strongKickWindow(try window(&r), kickTime: kickTime)
        case .strongKicks:
            let count = try r.count()
            return .strongKicks(try (0..<count).map { _ in Double(try r.signed()) / 100 })
        }
    }

    /// Rebuilds the recorder from a journal; `nil` without a header.
    public static func replay(
        _ events: [JournalEvent],
        filter: TrackFilter = TrackFilter(),
        sprintRule: SprintRule = SprintRule(),
        speedChangeRule: SpeedChangeRule = SpeedChangeRule()
    ) -> SessionRecorder? {
        guard case .header(let meta) = events.first else { return nil }
        var recorder = SessionRecorder(
            id: meta.id, kind: meta.kind, startDate: meta.startDate, plannedPeriods: meta.plannedPeriods,
            plannedPeriodMinutes: meta.plannedPeriodMinutes, capabilities: meta.capabilities, watchModel: meta.watchModel,
            wrist: meta.wrist, filter: filter, sprintRule: sprintRule,
            speedChangeRule: speedChangeRule
        )
        for event in events.dropFirst() {
            switch event {
            case .header:
                continue
            case .transition(let kind, let time):
                switch kind {
                case .start: recorder.start(at: time)
                case .pause: recorder.pause(at: time)
                case .resume: recorder.resume(at: time)
                case .endPeriod: recorder.endPeriod(at: time)
                case .startNextPeriod: recorder.startNextPeriod(at: time)
                case .finish: recorder.finish(at: time)
                }
            case .locations(let samples):
                samples.forEach { recorder.add(location: $0) }
            case .heartRates(let samples):
                samples.forEach { recorder.add(heartRate: $0) }
            case .mark(let mark):
                recorder.mark(mark.kind, at: mark.time)
            case .motionWindow(let window):
                recorder.add(motionWindow: window)
            case .strongKicks(let times):
                recorder.add(strongKicks: times)
            case .strongKickWindow(let window, let kickTime):
                recorder.add(strongKickWindow: window, kickAt: kickTime)
            }
        }
        return recorder
    }
}

/// Samples wait here between journal writes, so the watch writes to flash every few seconds,
/// not on every fix. A transition first drains the samples, keeping their order in the log.
public struct JournalBuffer: Sendable {
    private var locations: [LocationSample] = []
    private var heartRates: [HeartRateSample] = []

    public init() {}

    public var pendingCount: Int { locations.count + heartRates.count }

    public mutating func add(location: LocationSample) { locations.append(location) }
    public mutating func add(heartRate: HeartRateSample) { heartRates.append(heartRate) }

    public mutating func drain() -> [JournalEvent] {
        var events: [JournalEvent] = []
        if !locations.isEmpty { events.append(.locations(locations)) }
        if !heartRates.isEmpty { events.append(.heartRates(heartRates)) }
        locations.removeAll(keepingCapacity: true)
        heartRates.removeAll(keepingCapacity: true)
        return events
    }

    public mutating func drain(then transition: JournalTransition, at time: Double) -> [JournalEvent] {
        drain() + [.transition(transition, time)]
    }

    public mutating func drain(then mark: SessionMark) -> [JournalEvent] {
        drain() + [.mark(mark)]
    }
}
