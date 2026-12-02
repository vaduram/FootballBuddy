import Foundation
#if canImport(FoundationXML)
import FoundationXML
#endif

/// Garmin Training Center XML, exported by Garmin, Polar, Suunto and others. Each `<Track>`
/// becomes an active interval (watches start a new track after a pause).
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
        for track in reader.tracks {
            let timed = track.filter { $0.time != nil }
            guard let first = timed.first?.time, let last = timed.last?.time else { continue }
            record.intervals.append(ActiveInterval(
                period: 0, start: first.timeIntervalSince(start), end: last.timeIntervalSince(start)
            ))
            for point in timed {
                let t = point.time!.timeIntervalSince(start)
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

    /// Two sessions overlapping by at least this share of the shorter one are the same session (design choice).
    public static let sameSessionOverlap = 0.5

    /// The session in the app that a file repeats: the same file again (starts within a minute), or the
    /// same session recorded by a second watch (overlapping by `sameSessionOverlap`). A summary keeps only
    /// its active time, so its span ends that long after its start, early when it had a pause.
    public static func existing(_ record: SessionRecord, among summaries: [SessionSummary]) -> SessionSummary? {
        let length = max(record.intervals.map(\.end).max() ?? 0, record.locations.map(\.time).max() ?? 0)
        let start = record.startDate, end = start.addingTimeInterval(length)
        return summaries.first { summary in
            if abs(summary.startDate.timeIntervalSince(start)) < 60 { return true }
            let overlap = min(end, summary.startDate.addingTimeInterval(summary.activeSeconds))
                .timeIntervalSince(max(start, summary.startDate))
            let shorter = min(length, summary.activeSeconds)
            return shorter > 0 && overlap >= shorter * sameSessionOverlap
        }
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
            // Some devices write 0 while the sensor has no contact.
            current?.heartRate = Double(value).flatMap { $0.isFinite && $0 > 0 ? $0 : nil }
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
