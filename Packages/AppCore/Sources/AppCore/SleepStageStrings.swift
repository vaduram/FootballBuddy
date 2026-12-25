import Foundation

extension L10n {
    /// Text for the sleep stages on the Sleep sheet in the current language.
    public static var sleepStages: SleepStageStrings { sleepStages(.current) }

    public static func sleepStages(_ language: AppLanguage) -> SleepStageStrings {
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

/// Every text the sleep stages (SleepStages.swift) write; a separate table so this work stays in its
/// own files. Wording rules (docs/research/SLEEP_STAGES.md, orthosomnia): no targets, no scores, no
/// "should", the player's own range only, and every explanation says how rough the estimate is.
public struct SleepStageStrings: Sendable {
    // Stage names: short (bar, rows) and inside a sentence ("your deep sleep").
    public let awake: String
    public let rem: String
    public let core: String
    public let deep: String
    public let awakeInSentence: String
    public let remInSentence: String
    public let coreInSentence: String
    public let deepInSentence: String

    // Last night
    public let minutes: @Sendable (Int) -> String
    /// Percent of the night's sleep.
    public let share: @Sendable (Int) -> String
    /// Lowest and highest usual value, formatted ("55", "80 min").
    public let usual: @Sendable (String, String) -> String
    /// Percent of the stage in the first half of the night.
    public let firstHalf: @Sendable (Int) -> String
    /// The median of the last 7 nights, formatted.
    public let weekAbove: @Sendable (String) -> String
    public let weekBelow: @Sendable (String) -> String
    /// Median sleep of the last 7 nights and the usual, formatted.
    public let shorterNights: @Sendable (String, String) -> String
    public let intro: String
    public let accuracyNote: String
    /// The short form that stays visible; `accuracyNote` opens behind an i.
    public let estimateNote: String
    /// What the band and the dot of a stage's row mean.
    public let gaugeNote: String

    // Why there is nothing (yet)
    /// More nights with stages needed.
    public let learning: @Sendable (Int) -> String
    public let noStages: String
    /// The device or app that wrote the night.
    public let noStagesSource: @Sendable (String) -> String
    public let noStagesLastNight: String

    // Patterns: the stage inside a sentence, the difference ("12 min shorter"), nights with and without.
    public let shorter: @Sendable (Int) -> String
    public let longer: @Sendable (Int) -> String
    public let patternHeavyDrinks: @Sendable (String, String, Int, Int) -> String
    public let patternDrinks: @Sendable (String, String, Int, Int) -> String
    public let patternEveningMatch: @Sendable (String, String, Int, Int) -> String
    public let patternMatch: @Sendable (String, String, Int, Int) -> String
    public let patternCaffeine: @Sendable (String, String, Int, Int) -> String

    // What each stage is for (the card behind a row)
    public let awakeSummary: String
    public let awakeWhat: String
    public let awakeHelps: [String]
    public let awakeDisrupts: [String]
    public let awakeEvidence: String
    public let remSummary: String
    public let remWhat: String
    public let remHelps: [String]
    public let remDisrupts: [String]
    public let remEvidence: String
    public let coreSummary: String
    public let coreWhat: String
    public let coreHelps: [String]
    public let coreDisrupts: [String]
    public let coreEvidence: String
    public let deepSummary: String
    public let deepWhat: String
    public let deepHelps: [String]
    public let deepDisrupts: [String]
    public let deepEvidence: String
    /// How far a watch's stage minutes can be trusted, on every card.
    public let accuracy: String

    public func name(_ stage: SleepStage) -> String {
        switch stage {
        case .awake: awake
        case .rem: rem
        case .core: core
        case .deep: deep
        }
    }

    public func inSentence(_ stage: SleepStage) -> String {
        switch stage {
        case .awake: awakeInSentence
        case .rem: remInSentence
        case .core: coreInSentence
        case .deep: deepInSentence
        }
    }

    public func guide(_ stage: SleepStage) -> SleepStageGuide {
        let named = inSentence(stage)
        let title = named.prefix(1).uppercased() + named.dropFirst()
        return switch stage {
        case .awake: SleepStageGuide(stage: stage, title: title, summary: awakeSummary, what: awakeWhat, helps: awakeHelps,
                                     disrupts: awakeDisrupts, accuracy: accuracy, evidence: awakeEvidence)
        case .rem: SleepStageGuide(stage: stage, title: title, summary: remSummary, what: remWhat, helps: remHelps,
                                   disrupts: remDisrupts, accuracy: accuracy, evidence: remEvidence)
        case .core: SleepStageGuide(stage: stage, title: title, summary: coreSummary, what: coreWhat, helps: coreHelps,
                                    disrupts: coreDisrupts, accuracy: accuracy, evidence: coreEvidence)
        case .deep: SleepStageGuide(stage: stage, title: title, summary: deepSummary, what: deepWhat, helps: deepHelps,
                                    disrupts: deepDisrupts, accuracy: accuracy, evidence: deepEvidence)
        }
    }
}
