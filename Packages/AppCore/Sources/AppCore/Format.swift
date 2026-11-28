import Foundation

public enum Format {
    public static func kilometers(_ meters: Double, language: AppLanguage = .current) -> String {
        number(meters / 1000, digits: 2, language: language) + " km"
    }

    public static func speedKmh(_ metersPerSecond: Double, language: AppLanguage = .current) -> String {
        number(metersPerSecond * 3.6, digits: 1, language: language) + " km/h"
    }

    public static func bpm(_ value: Double) -> String {
        "\(Int(value.rounded())) bpm"
    }

    /// "9.0" in English, "9,0" in the languages that write a decimal comma.
    public static func number(_ value: Double, digits: Int, language: AppLanguage = .current) -> String {
        let text = String(format: "%.\(digits)f", value)
        return language.usesDecimalComma ? text.replacingOccurrences(of: ".", with: ",") : text
    }

    /// "5:09", or "1:05:09" from one hour up; the same in every supported language.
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

extension AppLanguage {
    public var usesDecimalComma: Bool { self != .en }
}
