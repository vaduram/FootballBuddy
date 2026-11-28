import Foundation

public enum Format {
    public static func kilometers(_ meters: Double) -> String {
        String(format: "%.2f km", meters / 1000)
    }

    public static func speedKmh(_ metersPerSecond: Double) -> String {
        String(format: "%.1f km/h", metersPerSecond * 3.6)
    }

    public static func bpm(_ value: Double) -> String {
        "\(Int(value.rounded())) bpm"
    }

    /// "5:09", or "1:05:09" from one hour up.
    public static func duration(_ seconds: Double) -> String {
        let total = max(0, Int(seconds.rounded()))
        let hours = total / 3600
        let minutes = total / 60 % 60
        let secs = total % 60
        return hours > 0
            ? "\(hours):\(twoDigits(minutes)):\(twoDigits(secs))"
            : "\(minutes):\(twoDigits(secs))"
    }

    private static func twoDigits(_ value: Int) -> String {
        value < 10 ? "0\(value)" : "\(value)"
    }
}
