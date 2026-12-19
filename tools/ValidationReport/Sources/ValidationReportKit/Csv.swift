import AppCore
import Foundation

/// The two CSV files. Comma separated, dot as the decimal mark, UTF-8, empty field for a value the file does not have.
public enum CsvExport {
    public static let locationHeader = "time_s,clock_utc,latitude,longitude,horizontal_accuracy_m,speed_from_positions_mps,"
        + "receiver_speed_mps,speed_accuracy_mps,course_deg,course_accuracy_deg"
    public static let heartRateHeader = "time_s,clock_utc,bpm"

    /// speed_from_positions_mps = haversine(previous fix, this fix) / (this time - previous time) for consecutive fixes
    /// 0 to 10 s apart, from the raw fixes with no filter; empty for the first fix and after a longer gap. Receiver
    /// fields are copied as stored (m/s, degrees).
    public static func locations(_ record: SessionRecord) -> String {
        let fixes = record.locations.sorted { $0.time < $1.time }
        var lines = [locationHeader]
        for (index, fix) in fixes.enumerated() {
            var positional: Double?
            if index > 0 {
                let dt = fix.time - fixes[index - 1].time
                if dt > 0, dt <= Measure.maxGap {
                    positional = Geo.distanceMeters(fixes[index - 1].coordinate, fix.coordinate) / dt
                }
            }
            lines.append([
                number(fix.time, 3), clock(record, fix.time), number(fix.coordinate.latitude, 7), number(fix.coordinate.longitude, 7),
                number(fix.horizontalAccuracy, 1), number(positional, 3), number(fix.speed, 3), number(fix.speedAccuracy, 3),
                number(fix.course, 1), number(fix.courseAccuracy, 1),
            ].joined(separator: ","))
        }
        return lines.joined(separator: "\n") + "\n"
    }

    public static func heartRates(_ record: SessionRecord) -> String {
        var lines = [heartRateHeader]
        for sample in record.heartRates.sorted(by: { $0.time < $1.time }) {
            lines.append([number(sample.time, 3), clock(record, sample.time), number(sample.bpm, 1)].joined(separator: ","))
        }
        return lines.joined(separator: "\n") + "\n"
    }

    static func number(_ value: Double?, _ digits: Int) -> String {
        guard let value, value.isFinite else { return "" }
        return String(format: "%.\(digits)f", value)
    }

    static func clock(_ record: SessionRecord, _ time: Double) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.string(from: record.startDate.addingTimeInterval(time))
    }
}
