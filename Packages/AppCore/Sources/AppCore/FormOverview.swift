import Foundation

/// The two halves of the Form tab; the choice stays on the device.
public enum FormHalf: String, CaseIterable, Sendable {
    case football, body
}

/// Matches and trainings of the last four weeks against the four weeks before: the picture Form's football half starts with.
public struct FootballForm: Sendable, Equatable {
    public enum Change: Sendable, Equatable {
        case more, same, less
    }

    public struct Count: Sendable, Equatable {
        public var now: Int
        /// `nil` until the history reaches back over the earlier four weeks.
        public var before: Int?

        /// One session more or less out of four or more is the same (a design choice).
        public var change: Change? {
            guard let before else { return nil }
            let difference = now - before
            if difference == 0 || (abs(difference) == 1 && max(now, before) >= 4) { return .same }
            return difference > 0 ? .more : .less
        }
    }

    public var matches: Count
    public var trainings: Count

    public static func compute(matches: [Date], trainings: [Date], now: Date) -> FootballForm {
        let window = Double(TrainingStatus.windowDays) * 86_400
        let recentStart = now.addingTimeInterval(-window)
        let previousStart = now.addingTimeInterval(-2 * window)
        // As in `TrainingStatus`: a history that starts a few days into the earlier window still counts.
        let reaches = (matches + trainings).min().map { $0 <= previousStart.addingTimeInterval(4 * 86_400) } ?? false
        func count(_ dates: [Date]) -> Count {
            Count(now: dates.filter { $0 > recentStart && $0 <= now }.count,
                  before: reaches ? dates.filter { $0 > previousStart && $0 <= recentStart }.count : nil)
        }
        return FootballForm(matches: count(matches), trainings: count(trainings))
    }

    public func headline(language: AppLanguage = .current) -> String {
        let s = FormStrings.strings(language)
        if matches.now == 0 && trainings.now == 0 { return s.nothingRecent }
        guard let play = matches.change, let train = trainings.change else { return s.learning }
        let playing = switch play {
        case .more: s.playMore
        case .same: s.playSame
        case .less: s.playLess
        }
        let training = switch train {
        case .more: s.trainMore
        case .same: s.trainSame
        case .less: s.trainLess
        }
        return "\(playing), \(training)"
    }
}

/// The one sentence over sleep and resting heart rate in Form's body half. It describes and gives no advice.
public enum BodySignsState: Sendable, Equatable {
    case usual, off, learning, noData

    /// Older values do not say how the player is doing now (a design choice).
    public static let freshDays = 3

    public static func of(_ series: [RecoverySeries], now: Date, calendar: Calendar) -> BodySignsState {
        let oldest = calendar.date(byAdding: .day, value: -freshDays, to: calendar.startOfDay(for: now)) ?? now
        let latest = series.compactMap(\.points.last).filter { $0.day >= oldest }.map(\.status)
        if latest.isEmpty { return .noData }
        if latest.contains(.deviation) { return .off }
        return latest.contains { $0 == .normal || $0 == .expected } ? .usual : .learning
    }

    public func headline(language: AppLanguage = .current) -> String {
        let s = FormStrings.strings(language)
        return switch self {
        case .usual: s.bodyUsual
        case .off: s.bodyOff
        case .learning: s.learning
        case .noData: s.bodyNoData
        }
    }
}
