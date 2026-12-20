import Foundation

extension L10n {
    /// Text of the honest effort rating: "added later", the session trained without the watch, the return after a break
    /// and the label "hard day outside football" (research Dec 2026, topic 03, decision C8).
    public static var srpe: SRPEStrings { srpe(.current) }

    public static func srpe(_ language: AppLanguage) -> SRPEStrings {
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

/// Adding a field forces every language to fill it in.
public struct SRPEStrings: Sendable {
    /// The mark on a rating entered more than `LateRating.hours` after the session.
    public let lateMark: String
    /// The "Why?" line with its source: the rating given after 24 h and after 72 h.
    public let lateWhy: String
    /// Sessions of the last 7 days that carry the mark.
    public let lateCount: @Sendable (Int) -> String

    /// The weekly review's question about a session without a recording.
    public let unrecordedTitle: String
    public let unrecordedBody: String
    /// The days (names, joined) of planned team trainings without any recorded session.
    public let unrecordedPlanned: @Sendable (String) -> String
    public let addSession: String
    public let addSessionTitle: String
    public let sessionStart: String
    public let sessionLength: String
    public let sessionEffort: String
    public let minutesValue: @Sendable (Int) -> String
    /// On a session added by hand.
    public let byHand: String

    /// After a break: the last 7 days as a whole percent of the usual week before it.
    public let returnShare: @Sendable (Int) -> String

    public let hardDayOutside: String
    public let hardDayOutsideNote: String
}
