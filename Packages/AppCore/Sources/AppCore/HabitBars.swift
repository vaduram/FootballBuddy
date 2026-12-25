import Foundation

/// A habit's two averages as bars on one scale: with the habit and without it. Only a picture of `HabitPattern.text`,
/// which keeps the counts and says whether the difference is clear.
public struct HabitBars: Sendable, Equatable {
    public struct Bar: Sendable, Equatable {
        public var label: String
        public var value: String
        /// The end of the bar on the scale, 0...1.
        public var end: Double
    }

    /// What the bars measure, e.g. "Sleep".
    public var measure: String
    /// Where both bars start on the scale: its left end, or the middle for a value against the usual.
    public var start: Double
    public var with: Bar
    public var without: Bar

    static func morningHeartRate(_ language: AppLanguage) -> String {
        switch language {
        case .en: "Next-morning heart rate against your usual"
        case .cs: "Ranní tep proti obvyklému"
        case .de: "Puls am Morgen gegenüber deinem üblichen"
        case .fr: "Pouls du matin par rapport à l’habitude"
        case .es: "Pulso de la mañana frente a lo habitual"
        case .pl: "Poranne tętno względem zwykłego"
        }
    }

    /// The heart-rate scale reaches at least this many beats to each side (our choice), so a small difference looks small.
    static let heartRateReach = 6.0

    /// `nil` until both groups have enough mornings.
    public init?(_ pattern: HabitPattern, language: AppLanguage = .current) {
        guard let with = pattern.valueWith, let without = pattern.valueWithout else { return nil }
        let s = L10n.plan(language), r = L10n.readiness(language)
        let names = switch pattern.kind {
        case .alcohol: pattern.afterMatch ? (r.condAlcoholAfterMatch, r.condNoAlcoholAfterMatch) : (s.condAlcohol, s.condNoAlcohol)
        case .lateCaffeine: (s.condCaffeine, s.condNoCaffeine)
        case .outsideStress: (s.condStressHigh, s.condStressLow)
        }
        // From the lowest to the highest value the measure can have; the hours from zero.
        let scale: ClosedRange<Double>
        let text: (Double) -> String
        switch pattern.metric {
        case .sleepHours:
            scale = 0...max(10, with, without)
            text = { ReadinessCalculator.hoursText($0, language: language) }
        case .sleepQuality:
            scale = 1...5
            text = { s.ofFive(Format.number($0, digits: 1, language: language)) }
        case .checkInWithoutStress:
            scale = 4...20
            text = { Format.number($0, digits: 1, language: language) + "/20" }
        case .morningHeartRate:
            let reach = max(Self.heartRateReach, abs(with), abs(without))
            scale = -reach...reach
            text = { value in
                let beats = Int(value.rounded())
                return (beats > 0 ? "+" : beats < 0 ? "−" : "") + "\(abs(beats)) " + L10n.insights(language).bpm
            }
        }
        measure = switch pattern.metric {
        case .sleepHours: s.metricSleep
        case .sleepQuality: s.metricSleepQuality
        case .checkInWithoutStress: r.metricCheckInWithoutStress
        case .morningHeartRate: Self.morningHeartRate(language)
        }
        func place(_ value: Double) -> Double {
            min(1, max(0, (value - scale.lowerBound) / (scale.upperBound - scale.lowerBound)))
        }
        start = pattern.metric == .morningHeartRate ? 0.5 : 0
        self.with = Bar(label: names.0, value: text(with), end: place(with))
        self.without = Bar(label: names.1, value: text(without), end: place(without))
    }
}
