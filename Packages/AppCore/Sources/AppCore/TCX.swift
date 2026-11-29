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
    private let formatter = ISO8601DateFormatter()
    private let fractionalFormatter: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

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
            current?.time = formatter.date(from: value) ?? fractionalFormatter.date(from: value)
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
