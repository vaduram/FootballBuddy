import Foundation

extension L10n {
    /// Text for what the player tells the app about their sleep (SleepProfile.swift) in the current language.
    public static var sleepProfile: SleepProfileStrings { sleepProfile(.current) }

    public static func sleepProfile(_ language: AppLanguage) -> SleepProfileStrings {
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

/// Every text of the sleep need question, the shift work switch, the night labels, the regularity, the departure time, the
/// new-algorithm line and the match-day order of the readiness sentences. Wording rules (docs/research/SLEEP_STAGES.md 6.8):
/// no goal, no verdict, a short or irregular night is never the player's mistake, an estimate says "probably".
public struct SleepProfileStrings: Sendable {
    public let sleepSettingsTitle: String
    public let needQuestion: String
    public let needQuestionNote: String
    public let needNotSure: String
    /// The need line of the plan while the answer is all there is.
    public let needAnswered: String
    /// The player's answer and the value from the nights, formatted.
    public let needCheck: @Sendable (String, String) -> String
    public let worksShifts: String
    public let worksShiftsNote: String
    public let markNightTitle: String
    public let markNightNote: String
    public let labelNightShift: String
    public let labelUnusual: String
    public let labelNone: String
    /// After the sentence with the night's hours, when the player marked the night.
    public let markedNight: String
    public let regularityTitle: String
    public let regularityLearning: String
    /// Average fall-asleep and wake-up time, formatted.
    public let regularityAverages: @Sendable (String, String) -> String
    /// Minutes of the night-to-night spread of the fall-asleep time.
    public let regularityVariation: @Sendable (Int) -> String
    public let regularityVariationLater: String
    public let regularityLeftOut: String
    public let regularityNote: String
    public let regularityShiftNote: String
    public let departureLabel: String
    public let departureNone: String
    public let departureNote: String
    /// The departure time, formatted.
    public let planDeparture: @Sendable (String) -> String
    /// The watchOS major version and the date the first night on it was recorded, formatted.
    public let stagesNewAlgorithm: @Sendable (String, String) -> String
    public let stagesShow: String
    public let stagesHide: String
    /// The signs that are off, formatted, and the line under which the number sits.
    public let matchDayOff: @Sendable (String, Int) -> String

    func label(_ label: NightLabel?) -> String {
        switch label {
        case .nightShift?: labelNightShift
        case .unusual?: labelUnusual
        case nil: labelNone
        }
    }
}

func capitalisedSentence(_ text: String) -> String {
    text.prefix(1).uppercased() + text.dropFirst()
}
