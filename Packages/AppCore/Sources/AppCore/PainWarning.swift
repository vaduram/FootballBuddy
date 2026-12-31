import Foundation

/// The safety text for a knock to the head or chest pain, read without a pain entry: no consent, nothing stored. The same
/// words as the result screen of an entry with that yes answer.
public struct PainWarning: Sendable, Equatable {
    /// The two answers that have a text of their own here.
    public static let questions: [PainQuestion] = [.headKnock, .chestPain]

    public let title: String
    public let lines: [String]
    public let emergencyNumbers: [String]

    public static func title(_ question: PainQuestion, language: AppLanguage = .current) -> String {
        let s = L10n.pain(language)
        return question == .headKnock ? s.headKnockTitle : s.chestWarningTitle
    }

    public init(_ question: PainQuestion, language: AppLanguage = .current,
                country: String? = EmergencyNumbers.deviceCountry) {
        let s = L10n.pain(language)
        let numbers = EmergencyNumbers.phrase(country: country, language: language)
        if question == .headKnock {
            title = s.headKnockTitle
            lines = [s.headKnockSigns, s.emergencyNumberLine(numbers), s.headKnockTimeline]
        } else {
            title = s.emergencyTitle
            lines = [s.emergencyChest(numbers)]
        }
        emergencyNumbers = EmergencyNumbers.numbers(country: country)
    }
}

extension PainLog {
    /// The entry that records a knock to the head or chest pain told without a body area. It goes under "other" and keeps
    /// what an ongoing entry there says; the rules then treat it like the same yes answer on any entry.
    public func warningEntry(_ question: PainQuestion, now: Date, calendar: Calendar) -> PainEntry {
        let previous = ongoing(.other, now: now, calendar: calendar)
        var entry = PainEntry(region: .other, level: previous?.level ?? 0, onset: previous?.onset ?? .sudden,
                              since: previous?.since ?? calendar.startOfDay(for: now), recordedAt: now, note: previous?.note,
                              flags: Set(previous?.openFlags ?? []).union([question]), asked: true)
        entry.answeredLevel = previous?.answeredLevel
        return entry
    }
}
