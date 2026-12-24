import Foundation

extension L10n {
    /// Text of the readiness number (0–100) in the current language.
    public static var score: ScoreStrings { score(.current) }

    public static func score(_ language: AppLanguage) -> ScoreStrings {
        switch language {
        case .en: .en
        case .cs: .cs
        case .de: .de
        case .fr: .fr
        case .es: .es
        case .pl: .pl
        }
    }
}

/// Every text of the readiness number on Today, the widgets and the Recovery chart. The sentences never call the
/// number validated, a percentage or a forecast (SPORTS_SCIENCE.md 9.1, READINESS_SCORE.md 3.3). Sign names come
/// from `ReadinessStrings.signNames`. Adding a field forces every language to fill it in.
public struct ScoreStrings: Sendable {
    /// The number's name: never the bare word Apple uses for its own Readiness (0–10).
    public let name: String
    /// "82/100": the scale is always shown.
    public let outOf100: @Sendable (Int) -> String
    /// Under the number: what an ordinary day scores.
    public let usualDay: @Sendable (Int) -> String
    /// "82 · Ready" in the widgets.
    public let withLevel: @Sendable (Int, String) -> String
    /// Number, the light's word, signs with a result, signs.
    public let accessibility: @Sendable (Int, String, Int, Int) -> String

    // Sentences under the number
    /// Number, usual day.
    public let todayAbove: @Sendable (Int, Int) -> String
    public let todayNear: @Sendable (Int, Int) -> String
    public let todayBelow: @Sendable (Int, Int) -> String
    /// Signs off with their points ("HRV (−32)"), number, the line it is under.
    public let off: @Sendable (String, Int, Int) -> String
    /// Sign, its points: inside the player's own range after a match.
    public let expectedAfterMatch: @Sendable (String, String) -> String
    /// "check-in +5, sleep +4".
    public let adding: @Sendable (String) -> String
    public let taking: @Sendable (String) -> String
    public let allNearUsual: String
    public let restNearUsual: String
    public let provisional: String
    /// Signs needed, signs with a result, signs.
    public let learning: @Sendable (Int, Int, Int) -> String
    /// The affected signs that are in the number only because it would be missing without them.
    public let affectedInside: @Sendable (String) -> String
    public let ill: String
    /// Points, the sign that changed most.
    public let changeUp: @Sendable (Int, String) -> String
    public let changeDown: @Sendable (Int, String) -> String

    // Points per sign
    /// Over the bars, with the usual day.
    public let barsTitle: @Sendable (Int) -> String
    public let notCounted: String
    public let offTag: String
    public let afterMatchTag: String
    /// The cap on a day marked ill, when one is set.
    public let illName: String

    // Recovery chart
    public let trendNote: String
    /// Days with a number, green, orange, red.
    public let trendCaption: @Sendable (Int, Int, Int, Int) -> String
    public let trendEmpty: String
    /// The two lines where the colour changes.
    public let trendLines: @Sendable (Int, Int) -> String
    public let legendNumber: String
    public let legendProvisional: String

    // Metric guide
    public let metrics: @Sendable () -> [MetricExplanation]
}

/// Numbers the texts quote, taken from the code so text and rule agree.
enum ScoreNumbers {
    static var usual: Int { ReadinessScoring.usualDay }
    static var spread: Int { ReadinessScoring.spread }
    static var penalty: Int { ReadinessScoring.offPenalty }
    static var minimum: Int { ReadinessScoring.minimumSigns }
    static var change: Int { ReadinessScoring.changeSentencePoints }
    static func low(_ level: ReadinessLevel) -> Int { ReadinessScoring.band(level)?.lowerBound ?? 0 }
    static func high(_ level: ReadinessLevel) -> Int { ReadinessScoring.band(level)?.upperBound ?? 0 }
}

extension ScoreStrings {
    /// The widgets' headline: "82 · Ready" with a number, otherwise the light's word (or rest on a day marked ill).
    public func headline(_ snapshot: ReadinessSnapshot, widget: WidgetStrings) -> String {
        guard let score = snapshot.shownScore else { return widget.title(snapshot) }
        return withLevel(score, widget.title(snapshot))
    }

    /// VoiceOver for a widget with a number: "Football readiness 82 out of 100, Ready, based on 4 of 4 signs."
    public func widgetAccessibility(_ snapshot: ReadinessSnapshot, widget: WidgetStrings) -> String? {
        guard let score = snapshot.shownScore else { return nil }
        return accessibility(score, widget.title(snapshot), snapshot.signsCounted, snapshot.signs.count)
    }
}
