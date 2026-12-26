import Foundation

public enum Format {
    public static func kilometers(_ meters: Double, language: AppLanguage = .current) -> String {
        number(meters / 1000, digits: 2, language: language) + " km"
    }

    public static func speedKmh(_ metersPerSecond: Double, language: AppLanguage = .current) -> String {
        number(metersPerSecond * 3.6, digits: 1, language: language) + " km/h"
    }

    /// "3 : 1", ours first.
    public static func score(_ ours: Int, _ theirs: Int) -> String {
        "\(ours) : \(theirs)"
    }

    /// The short date of the apps and widgets, in the order of the iPhone's region: "pá 25. 12.", "Fri, 12/25".
    public static func day(_ date: Date, locale: Locale = .autoupdatingCurrent, timeZone: TimeZone = .autoupdatingCurrent) -> String {
        date.formatted(dateStyle(locale, timeZone).weekday(.abbreviated).day().month(.defaultDigits))
    }

    /// The same without the weekday, for chart axes and ranges: "25. 12.", "12/25".
    public static func dayMonth(_ date: Date, locale: Locale = .autoupdatingCurrent,
                                timeZone: TimeZone = .autoupdatingCurrent) -> String {
        date.formatted(dayMonthStyle(locale: locale, timeZone: timeZone))
    }

    public static func dayMonthStyle(locale: Locale = .autoupdatingCurrent,
                                     timeZone: TimeZone = .autoupdatingCurrent) -> Date.FormatStyle {
        dateStyle(locale, timeZone).day().month(.defaultDigits)
    }

    private static func dateStyle(_ locale: Locale, _ timeZone: TimeZone) -> Date.FormatStyle {
        var style = Date.FormatStyle(locale: locale)
        style.timeZone = timeZone
        return style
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

extension String {
    /// One full stop where a sentence ends on an abbreviation that has its own ("8 Std. 12 Min." + "."); an ellipsis
    /// of three or more stops stays.
    public var singleFullStops: String {
        var result = ""
        var stops = 0
        for character in self {
            if character == "." {
                stops += 1
                continue
            }
            result += String(repeating: ".", count: stops == 2 ? 1 : stops)
            stops = 0
            result.append(character)
        }
        return result + String(repeating: ".", count: stops == 2 ? 1 : stops)
    }
}
