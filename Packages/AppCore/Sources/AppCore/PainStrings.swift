import Foundation

extension L10n {
    /// Text for the pain log in the current language.
    public static var pain: PainStrings { pain(.current) }

    public static func pain(_ language: AppLanguage) -> PainStrings {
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

/// Every text of the pain log, its result screen, consent and settings. Copy rules (PAIN.md 1.2 and 4.4):
/// describe and refer, never diagnose, never reassure after a yes answer, never offer an exercise for the
/// pain, and none of treat, heal, rehab, therapy, relieve pain, cure or diagnosis in any language
/// (PainLogTests checks every field). Adding a field forces every language to fill it in.
public struct PainStrings: Sendable {
    // Entry points and the Today card
    public let logTitle: String
    public let anythingHurting: String
    public let anythingHurtingDetail: String
    public let logPain: String
    public let update: String
    public let gone: String
    public let cardNothing: String
    /// Area, level.
    public let cardRow: @Sendable (String, Int) -> String
    /// Area of an entry nobody updated for two weeks.
    public let cardStale: @Sendable (String) -> String
    public let footer: String
    public let historyTitle: String

    // The form
    public let whereQuestion: String
    public let figureFront: String
    public let figureBack: String
    public let levelQuestion: String
    public let level: @Sendable (Int) -> String
    public let levelNone: String
    public let levelWorst: String
    public let onsetQuestion: String
    public let onsetSudden: String
    public let onsetGradual: String
    public let onsetHint: String
    public let sinceQuestion: String
    public let noteTitle: String
    public let notePlaceholder: String
    public let questionsTitle: String
    public let questionsIntro: String
    public let yes: String
    public let no: String
    public let answerAll: String
    /// The safety question for an area; some areas get their own wording.
    public let question: @Sendable (PainQuestion, BodyRegion) -> String
    /// A yes answer in a few words, for the referral sentence.
    public let flagLabel: @Sendable (PainQuestion) -> String
    public let flagSevere: String
    public let flagRising: String
    /// Joins labels into one phrase: "a, b and c".
    public let list: @Sendable ([String]) -> String

    // Result screen
    public let emergencyTitle: String
    /// The argument is `EmergencyNumbers.phrase`.
    public let emergencyBack: @Sendable (String) -> String
    public let emergencyChest: @Sendable (String) -> String
    public let referralTitle: String
    /// The yes answers, already joined.
    public let referralBody: @Sendable (String) -> String
    public let referralToday: String
    public let headKnockTitle: String
    public let headKnockBody: String
    /// The guideline's timeline and warning signs, text only; the planner does not use them.
    public let headKnockTimeline: String
    public let headKnockSigns: String
    public let callNumber: @Sendable (String) -> String
    /// The rows and the safety texts opened without a pain entry (`PainWarning`).
    public let chestWarningTitle: String
    public let emergencyNumberLine: @Sendable (String) -> String
    public let recordWarning: String
    public let clearButton: String
    public let clearNote: String
    public let restTitle: String
    /// Area, level.
    public let restLevel: @Sendable (String, Int) -> String
    public let restWorse: @Sendable (String) -> String
    public let restNotSettled: @Sendable (String) -> String
    public let restSudden: String
    public let restCommon: String
    public let mildTitle: String
    /// Area, level.
    public let mildBody: @Sendable (String, Int) -> String
    /// S8, a mild entry on a day it cannot make lighter: a recovery day's title, a match day's and the day before's title,
    /// and the first line (area, level).
    public let mildKeptTitle: String
    public let mildCoachTitle: String
    public let mildKeptBody: @Sendable (String, Int) -> String
    public let guardLine: String
    public let painFreeTitle: String
    public let painFreeBody: String
    public let clearedLine: String
    public let negativeScreen: String
    public let persistentLine: @Sendable (String) -> String

    // Today's suggestion
    public let dayEmergency: String
    public let dayHeadKnock: String
    public let dayReferral: @Sendable (String) -> String
    /// Area, level.
    public let dayRest: @Sendable (String, Int) -> String
    public let dayMild: @Sendable (String, Int) -> String
    /// Area, level: mild pain on a day that cannot get lighter (a match day, the day before one, a recovery day; S8).
    public let dayMildKept: @Sendable (String, Int) -> String
    public let dayMatch: String
    /// The day before a match with mild pain (S8), as `dayMatch` on the match day.
    public let dayMatchTomorrow: String

    // Status on the Today card
    public let statusEmergency: String
    public let statusReferral: String
    public let statusHeadKnock: String
    public let statusRest: String
    public let statusMild: String
    /// S8: a mild area's status on a recovery day, and on a match day or the day before.
    public let statusMildKept: String
    public let statusMildCoach: String

    // Next-morning check and guided routines
    public let morningQuestion: @Sendable (String) -> String
    public let morningSettled: String
    public let morningWorse: String
    public let routineGuard: String
    public let routineStop: String

    // Consent and settings
    public let consentIntro: String
    /// The restore screen's first line when a backup would bring the log back to an iPhone without the agreement (S7).
    public let consentRestoreIntro: String
    public let consentWhat: String
    public let consentWhy: String
    public let consentWhere: String
    public let consentBackup: String
    public let consentDelete: String
    public let consentNotMedical: String
    public let consentAgree: String
    public let consentDecline: String
    /// The day the player agreed, formatted.
    public let settingsOn: @Sendable (String) -> String
    public let settingsOff: String
    public let settingsStart: String
    public let settingsEntries: @Sendable (Int) -> String
    public let settingsExport: String
    public let settingsDelete: String
    public let settingsWithdraw: String
    public let settingsFooter: String
    public let settingsDeleteConfirm: String
}

/// "a, b and c" with the language's last separator.
func joinedList(_ items: [String], and last: String) -> String {
    guard items.count > 1 else { return items.first ?? "" }
    return items.dropLast().joined(separator: ", ") + " \(last) " + (items.last ?? "")
}
