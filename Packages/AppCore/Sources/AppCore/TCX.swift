import Foundation
#if canImport(FoundationXML)
import FoundationXML
#endif

/// Garmin Training Center XML, exported by Garmin, Polar, Suunto and others. Each `<Track>`
/// becomes an active interval (watches start a new track after a pause), split again where the
/// points stop for longer than `ActivityFile.pauseGap` (decision Z15).
public enum TCX {
    public static func importSession(_ data: Data, kind: SessionKind) throws -> SessionRecord {
        let reader = TCXReader()
        let parser = XMLParser(data: data)
        parser.delegate = reader
        guard parser.parse() else { throw GPX.ImportError.unreadable }
        let points = reader.tracks.flatMap { $0 }
        guard let start = points.compactMap(\.time).min() else { throw GPX.ImportError.noTrackPoints }

        var record = SessionRecord(kind: kind, startDate: start)
        record.details.name = kind.title
        record.importedFrom = .tcx
        for track in reader.tracks {
            let timed: [(t: TimeInterval, point: TCXReader.Point)] = track
                .compactMap { point in point.time.map { (t: $0.timeIntervalSince(start), point: point) } }
                .sorted { $0.t < $1.t }
            record.intervals += ActivityFile.intervals(timed.map { $0.t })
            for (t, point) in timed {
                if let lat = point.lat, let lon = point.lon, GeoCoordinate(latitude: lat, longitude: lon).isValid {
                    record.locations.append(LocationSample(time: t, coordinate: GeoCoordinate(latitude: lat, longitude: lon)))
                }
                if let hr = point.heartRate {
                    record.heartRates.append(HeartRateSample(time: t, bpm: hr))
                }
            }
        }
        guard !record.locations.isEmpty else { throw GPX.ImportError.noTrackPoints }
        return record
    }
}

/// Picks the reader by the file's content, so the user does not have to know the format.
public enum ActivityFile {
    public static func importSession(_ data: Data, kind: SessionKind) throws -> SessionRecord {
        if FIT.isFIT(data) {
            return try FIT.importSession(data, kind: kind)
        }
        let head = String(decoding: data.prefix(2048), as: UTF8.self)
        if head.contains("TrainingCenterDatabase") {
            return try TCX.importSession(data, kind: kind)
        }
        return try GPX.importSession(data, kind: kind)
    }

    /// A file and a session in the app are the same session when they overlap by at least this share of the
    /// imported file (design choice; decision Z19, 4 Dec 2026).
    public static let sameSessionOverlap = 0.5

    /// A gap without points longer than this splits a GPX track segment or a TCX track into two active
    /// intervals, so a half-time inside one segment is not played time (decision Z15, 4 Dec 2026). An app
    /// rule, not from a source: verify on real Garmin Connect and Strava exports (DEVICE_INTEGRATIONS.md I1).
    public static let pauseGap: TimeInterval = 120

    /// The session in the app that a file repeats: the same file again (starts within a minute), or the
    /// same session recorded by a second watch, overlapping it by `sameSessionOverlap` of the file's own
    /// length. A short recording inside a long file (a warm-up from the watch inside an imported match) no
    /// longer blocks the file (decision Z19). A summary keeps only its active time, so its span ends that
    /// long after its start, early when it had a pause.
    public static func existing(_ record: SessionRecord, among summaries: [SessionSummary]) -> SessionSummary? {
        let length = length(of: record)
        return summaries.first { summary in
            if abs(summary.startDate.timeIntervalSince(record.startDate)) < 60 { return true }
            return length > 0 && overlap(record, length: length, with: summary) >= length * sameSessionOverlap
        }
    }

    /// The point times of one segment, in order, as active intervals: a new one starts after every gap
    /// longer than `pauseGap`.
    static func intervals(_ times: [TimeInterval]) -> [ActiveInterval] {
        guard var start = times.first, var last = times.first else { return [] }
        var result: [ActiveInterval] = []
        for time in times.dropFirst() {
            if time - last > pauseGap {
                result.append(ActiveInterval(period: 0, start: start, end: last))
                start = time
            }
            last = time
        }
        result.append(ActiveInterval(period: 0, start: start, end: last))
        return result
    }

    /// A session from a file, not from the app's watch: the watch always sends its capabilities, and a
    /// fitness test its test record.
    public static func isImported(_ record: SessionRecord) -> Bool {
        record.capabilities == nil && record.fitnessTest == nil
    }

    /// The imported session that a session arriving from the watch repeats: the same match from a second
    /// watch, imported before the watch's transfer came. The watch's recording is the one to keep (halves,
    /// marks, the pitch it recognised, the effort picked on the watch), so it takes the import's place only
    /// when it covers at least `sameSessionOverlap` of the import: a warm-up the watch recorded inside a
    /// long imported match never replaces the match. Two sessions from the watch are never one: it
    /// records one at a time. `isImported` is asked only for sessions that overlap.
    public static func importRepeated(by record: SessionRecord, among summaries: [SessionSummary],
                                      isImported: (UUID) -> Bool) -> SessionSummary? {
        let length = length(of: record)
        return summaries.first { summary in
            summary.id != record.id && summary.activeSeconds > 0
                && overlap(record, length: length, with: summary) >= summary.activeSeconds * sameSessionOverlap
                && isImported(summary.id)
        }
    }

    /// What the player entered on the imported session goes onto the watch's recording where the watch has
    /// nothing: effort, notes, drink, temperature, the pitch they chose, the attacking direction and, on a
    /// match, opponent, score and match diary. The name stays: a file's name may be the exporter's.
    public static func carryingEntries(of imported: SessionDetails, onto watch: SessionDetails,
                                       kind: SessionKind) -> SessionDetails {
        var out = watch
        if out.effort == nil { out.effort = imported.effort }
        if out.notes.isEmpty { out.notes = imported.notes }
        if out.drankLitres == nil { out.drankLitres = imported.drankLitres }
        if out.temperatureC == nil { out.temperatureC = imported.temperatureC }
        if out.attackingDirectionFlipped == nil { out.attackingDirectionFlipped = imported.attackingDirectionFlipped }
        let playerPitch = imported.pitchChoice == .player || imported.pitchOverride != nil
        if playerPitch, out.pitchChoice != .player, out.pitchOverride == nil {
            out.pitchID = imported.pitchID
            out.pitchOverride = imported.pitchOverride
            out.pitchChoice = imported.pitchChoice
        }
        guard kind == .match else { return out }
        if out.opponent?.isEmpty ?? true { out.opponent = imported.opponent }
        if out.goalsFor == nil, out.goalsAgainst == nil {
            out.goalsFor = imported.goalsFor
            out.goalsAgainst = imported.goalsAgainst
        }
        if out.diary == nil { out.diary = imported.diary }
        return out
    }

    private static func length(of record: SessionRecord) -> TimeInterval {
        max(record.intervals.map(\.end).max() ?? 0, record.locations.map(\.time).max() ?? 0)
    }

    private static func overlap(_ record: SessionRecord, length: TimeInterval, with summary: SessionSummary) -> TimeInterval {
        min(record.startDate.addingTimeInterval(length), summary.startDate.addingTimeInterval(summary.activeSeconds))
            .timeIntervalSince(max(record.startDate, summary.startDate))
    }
}

private final class TCXReader: NSObject, XMLParserDelegate {
    struct Point {
        var time: Date?
        var lat: Double?
        var lon: Double?
        var heartRate: Double?
    }

    var tracks: [[Point]] = []
    private var current: Point?
    private var path: [String] = []
    private var text = ""
    private let times = ActivityFileTimes()

    private func local(_ name: String) -> String {
        name.split(separator: ":").last.map(String.init) ?? name
    }

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?,
                qualifiedName qName: String?, attributes attributeDict: [String: String] = [:]) {
        let name = local(elementName)
        path.append(name)
        text = ""
        switch name {
        case "Track": tracks.append([])
        case "Trackpoint": current = Point()
        default: break
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        text += string
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
        let name = local(elementName)
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let parent = path.count >= 2 ? path[path.count - 2] : ""
        switch name {
        case "Time" where parent == "Trackpoint":
            current?.time = times.date(value)
        case "LatitudeDegrees":
            current?.lat = Double(value)
        case "LongitudeDegrees":
            current?.lon = Double(value)
        case "Value" where parent == "HeartRateBpm":
            // Some devices write 0 while the sensor has no contact; values the analysis ignores are dropped too.
            current?.heartRate = Double(value).flatMap { HeartRateProfile.validBpm.contains($0) ? $0 : nil }
        case "Trackpoint":
            if let point = current {
                if tracks.isEmpty { tracks.append([]) }
                tracks[tracks.count - 1].append(point)
            }
            current = nil
        default: break
        }
        path.removeLast()
        text = ""
    }
}
