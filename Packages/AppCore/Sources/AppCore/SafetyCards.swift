import Foundation

/// The library cards of the health and safety package (C14, C17, C19, P27). General information the player
/// opens on purpose. Nothing here reads the pain log and no card is offered because of an entry there.
public enum SafetyCardID: String, CaseIterable, Sendable, Hashable, Codable {
    case collapse, heart, recovery, ankleSprain
}

public struct SafetyCard: Sendable, Equatable {
    public struct Section: Sendable, Equatable {
        public let heading: String
        public let lines: [String]
    }

    public let id: SafetyCardID
    public let title: String
    public let summary: String
    public let sections: [Section]
    /// Sources and limits, one line each, shown under "Why?".
    public let why: [String]
    public let footer: String
    /// Numbers the card can dial; empty when the card has no call button.
    public let emergencyNumbers: [String]
}

public enum SafetyCards {
    public static var all: [SafetyCardID] { SafetyCardID.allCases }

    /// The AED map of the Czech rescue service; other languages get no link.
    public static func aedLink(_ language: AppLanguage) -> URL? {
        language == .cs ? URL(string: "https://www.zachrankaapp.cz/aed") : nil
    }

    public static func title(_ id: SafetyCardID, _ language: AppLanguage) -> String {
        card(id, language).title
    }

    /// `country`: the device's region, which chooses the emergency numbers.
    public static func card(_ id: SafetyCardID, _ language: AppLanguage,
                            country: String? = EmergencyNumbers.deviceCountry) -> SafetyCard {
        let t = L10n.safety(language)
        func section(_ heading: String, _ lines: [String]) -> SafetyCard.Section {
            SafetyCard.Section(heading: heading, lines: lines)
        }
        switch id {
        case .collapse:
            return SafetyCard(
                id: id, title: t.collapseTitle, summary: t.collapseSummary,
                sections: [
                    section(t.collapseStepsHeading,
                            [t.collapseCall(EmergencyNumbers.phrase(country: country, language: language))] + t.collapseSteps),
                    section(t.collapseAEDHeading, [t.aedReminder])
                ],
                why: t.collapseWhy, footer: t.footer,
                emergencyNumbers: EmergencyNumbers.numbers(country: country))
        case .heart:
            return SafetyCard(
                id: id, title: t.heartTitle, summary: t.heartSummary,
                sections: [
                    section(t.heartWarningHeading, [t.heartWarning]),
                    section(t.heartAgeHeading, [t.heartAge]),
                    section(t.heartWatchHeading, [t.heartWatch])
                ],
                why: t.heartWhy, footer: t.footer, emergencyNumbers: [])
        case .recovery:
            return SafetyCard(
                id: id, title: t.recoveryTitle, summary: t.recoverySummary,
                sections: [
                    section(t.recoveryFirstHeading, [t.recoveryFirst]),
                    section(t.recoveryNothingHeading, [t.recoveryNothing]),
                    section(t.recoveryFeelHeading, [t.recoveryFeel]),
                    section(t.recoveryIceHeading, [t.recoveryIce]),
                    section(t.recoveryRollerHeading, [t.recoveryRoller])
                ],
                why: t.recoveryWhy, footer: t.footer, emergencyNumbers: [])
        case .ankleSprain:
            return SafetyCard(
                id: id, title: t.ankleTitle, summary: t.ankleSummary,
                sections: [
                    section(t.ankleFoundHeading, t.ankleFound),
                    section(t.ankleExamHeading, [t.ankleExam])
                ],
                why: t.ankleWhy, footer: t.footer, emergencyNumbers: [])
        }
    }
}
