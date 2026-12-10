import Foundation
#if canImport(FoundationXML)
import FoundationXML
#endif

/// GPX 1.1 with Garmin's TrackPointExtension for heart rate: the format almost every
/// sports watch and app can export and import.
public enum GPX {
    public static func export(_ record: SessionRecord) -> String {
        let formatter = ISO8601DateFormatter()
        func time(_ seconds: Double) -> String {
            formatter.string(from: record.startDate.addingTimeInterval(seconds))
        }
        let heartRates = record.heartRates.sorted { $0.time < $1.time }
        var hrIndex = 0
        func heartRate(at t: Double) -> Int? {
            while hrIndex + 1 < heartRates.count && heartRates[hrIndex + 1].time <= t {
                hrIndex += 1
            }
            guard hrIndex < heartRates.count, abs(heartRates[hrIndex].time - t) <= 10 else { return nil }
            return Int(heartRates[hrIndex].bpm.rounded())
        }

        let name = escape(record.details.name)
        var lines = [
            #"<?xml version="1.0" encoding="UTF-8"?>"#,
            #"<gpx version="1.1" creator="Football Buddy" xmlns="http://www.topografix.com/GPX/1/1" xmlns:gpxtpx="http://www.garmin.com/xmlschemas/TrackPointExtension/v1">"#,
            "  <metadata><name>\(name)</name><time>\(time(0))</time></metadata>",
            "  <trk><name>\(name)</name><type>soccer</type>",
        ]
        let locations = record.locations.sorted { $0.time < $1.time }
        let intervals = record.intervals.isEmpty
            ? [ActiveInterval(period: 0, start: locations.first?.time ?? 0, end: locations.last?.time ?? 0)]
            : record.intervals
        for interval in intervals {
            lines.append("    <trkseg>")
            for fix in locations where interval.contains(fix.time) {
                var point = "      <trkpt lat=\"\(decimal(fix.coordinate.latitude))\" lon=\"\(decimal(fix.coordinate.longitude))\"><time>\(time(fix.time))</time>"
                if let hr = heartRate(at: fix.time) {
                    point += "<extensions><gpxtpx:TrackPointExtension><gpxtpx:hr>\(hr)</gpxtpx:hr></gpxtpx:TrackPointExtension></extensions>"
                }
                lines.append(point + "</trkpt>")
            }
            lines.append("    </trkseg>")
        }
        lines.append("  </trk>")
        lines.append("</gpx>")
        return lines.joined(separator: "\n")
    }

    public enum ImportError: Error, Equatable {
        case unreadable
        case noTrackPoints
        /// A FIT session longer than `FIT.maxSessionSeconds`.
        case implausibleLength
    }

    /// A GPX track from another device as a session. Each track segment becomes an active interval, split
    /// again where the points stop for longer than `ActivityFile.pauseGap` (decision Z15).
    public static func importSession(_ data: Data, kind: SessionKind) throws -> SessionRecord {
        let delegate = GPXReader()
        let parser = XMLParser(data: data)
        parser.delegate = delegate
        guard parser.parse() else { throw ImportError.unreadable }
        let points = delegate.segments.flatMap { $0 }
        guard let start = points.compactMap(\.time).min() else { throw ImportError.noTrackPoints }

        var record = SessionRecord(kind: kind, startDate: start)
        record.details.name = delegate.name ?? kind.title
        record.importedFrom = .gpx
        for segment in delegate.segments {
            let timed: [(t: TimeInterval, point: GPXReader.Point)] = segment
                .compactMap { point in point.time.map { (t: $0.timeIntervalSince(start), point: point) } }
                .sorted { $0.t < $1.t }
            record.intervals += ActivityFile.intervals(timed.map { $0.t })
            for (t, point) in timed {
                record.locations.append(LocationSample(time: t, coordinate: GeoCoordinate(latitude: point.lat, longitude: point.lon)))
                if let hr = point.heartRate {
                    record.heartRates.append(HeartRateSample(time: t, bpm: hr))
                }
            }
        }
        guard !record.locations.isEmpty else { throw ImportError.noTrackPoints }
        return record
    }

    /// Seven decimals (about 1 cm) without an exponent: GPX coordinates are xsd:decimal.
    private static func decimal(_ degrees: Double) -> String {
        String(format: "%.7f", degrees)
    }

    private static func escape(_ text: String) -> String {
        text.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
    }
}

/// Times in GPX and TCX files: `xsd:dateTime`, where the zone is optional. Without one the time is UTC,
/// as the GPX 1.1 schema says. The formatters with a zone go first: the ones without would read
/// "12:00:00+02:00" as 12:00 UTC on some platforms.
final class ActivityFileTimes {
    private let zoned = ISO8601DateFormatter()
    private let zonedFraction = ActivityFileTimes.formatter([.withInternetDateTime, .withFractionalSeconds])
    private let utcFraction = ActivityFileTimes.formatter([.withFullDate, .withDashSeparatorInDate, .withTime,
                                                           .withColonSeparatorInTime, .withFractionalSeconds])
    private let utc = ActivityFileTimes.formatter([.withFullDate, .withDashSeparatorInDate, .withTime, .withColonSeparatorInTime])

    private static func formatter(_ options: ISO8601DateFormatter.Options) -> ISO8601DateFormatter {
        let f = ISO8601DateFormatter()
        f.formatOptions = options
        f.timeZone = TimeZone(identifier: "UTC")
        return f
    }

    func date(_ text: String) -> Date? {
        zoned.date(from: text) ?? zonedFraction.date(from: text) ?? utcFraction.date(from: text) ?? utc.date(from: text)
    }
}

private final class GPXReader: NSObject, XMLParserDelegate {
    struct Point {
        var lat: Double
        var lon: Double
        var time: Date?
        var heartRate: Double?
    }

    var segments: [[Point]] = []
    var name: String?
    private var current: Point?
    private var text = ""
    private var inTrack = false
    private let times = ActivityFileTimes()

    private func local(_ name: String) -> String {
        name.split(separator: ":").last.map(String.init) ?? name
    }

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?,
                qualifiedName qName: String?, attributes attributeDict: [String: String] = [:]) {
        text = ""
        switch local(elementName) {
        case "trk": inTrack = true
        case "trkseg": segments.append([])
        case "trkpt":
            if let lat = attributeDict["lat"].flatMap(Double.init), let lon = attributeDict["lon"].flatMap(Double.init),
               GeoCoordinate(latitude: lat, longitude: lon).isValid {
                current = Point(lat: lat, lon: lon)
            }
        default: break
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        text += string
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        switch local(elementName) {
        case "time":
            current?.time = times.date(value)
        case "hr":
            // Some devices write 0 while the sensor has no contact; values the analysis ignores are dropped too.
            current?.heartRate = Double(value).flatMap { HeartRateProfile.validBpm.contains($0) ? $0 : nil }
        case "name":
            if inTrack && name == nil && !value.isEmpty { name = value }
        case "trkpt":
            if let point = current {
                if segments.isEmpty { segments.append([]) }
                segments[segments.count - 1].append(point)
            }
            current = nil
        case "trk":
            inTrack = false
        default: break
        }
        text = ""
    }
}
