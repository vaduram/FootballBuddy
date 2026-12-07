@testable import AppCore
import Foundation
import Testing

/// LEVEL_AND_OFFSEASON.md part 1 (F1): the level is the competition plus the team's trainings a week (T), T decides,
/// and every default without history follows T. Week of Monday 30 Nov 2026 (UTC).
struct CompetitionLevelTests {
    let calendar = Trends.weekCalendar(timeZone: TimeZone(identifier: "UTC")!)
    let monday = Date(timeIntervalSince1970: 1_795_996_800)

    func day(_ offset: Int, hour: Int = 0) -> Date { monday.addingTimeInterval(TimeInterval(offset * 86_400 + hour * 3600)) }

    func load(_ offset: Int, _ value: Double) -> SessionLoad {
        let start = day(offset, hour: 18)
        return SessionLoad(id: UUID(), kind: .training, start: start, end: start.addingTimeInterval(75 * 60), activeMinutes: 75,
                           load: value, source: .rated, effort: 6, heartRate: nil, mechanical: nil, highSpeedShare: nil,
                           intensity: .moderate)
    }

    func czech(_ tier: Int?, answer: Int? = nil, schedule: [Int] = []) -> AppSettings {
        var settings = AppSettings()
        settings.country = "CZ"
        settings.setCzechTier(tier)
        settings.teamTrainingsPerWeek = answer
        if !schedule.isEmpty {
            settings.schedule = WeeklySchedule(sessions: schedule.map { TeamSession(weekday: $0, startMinutes: 18 * 60) })
        }
        return settings
    }

    // MARK: The Czech map and the class defaults

    @Test func czechPyramidMapsToClasses() {
        let all = CzechCompetitions.all
        #expect(all.map(\.tier) == Array(1...10))
        #expect(Set(all.map(\.name)).count == 10)
        let levels = Dictionary(uniqueKeysWithValues: all.map { ($0.tier, $0.level) })
        #expect(levels[1] == .professional && levels[2] == .professional)
        #expect(levels[3] == .semiProfessional)
        #expect(levels[4] == .upperAmateur)
        #expect(levels[5] == .regionalAmateur && levels[6] == .regionalAmateur)
        #expect(levels[7] == .amateur)
        #expect(levels[8] == .lowerAmateur && levels[9] == .lowerAmateur && levels[10] == .lowerAmateur)
        #expect(CzechCompetitions.competition(tier: 11) == nil && CzechCompetitions.competition(tier: nil) == nil)
    }

    /// §1.4 table; decision 4.5 #3: KP and I. A třída default to two.
    @Test func classDefaultsFollowTheResearchTable() {
        let defaults = CompetitionLevel.allCases.map(\.defaultTeamSessions)
        #expect(defaults == [5, 4, 3, 2, 2, 1, 1])
        for level in CompetitionLevel.allCases {
            #expect(level.teamSessionRange.contains(level.defaultTeamSessions), "\(level)")
        }
        #expect(czech(5).teamPerWeek == 2 && czech(6).teamPerWeek == 2)
        #expect(czech(8).teamPerWeek == 1)
        #expect(czech(4).teamPerWeek == 3)
        #expect(czech(3).teamPerWeek == 4)
        #expect(czech(1).teamPerWeek == 5)
        // Never more demanding by accident: going up a class never lowers the default.
        let ordered = CompetitionLevel.allCases.reversed().map(\.defaultTeamSessions)
        #expect(ordered == ordered.sorted())
        #expect(CompetitionLevel.recreational.higher == .lowerAmateur)
        #expect(CompetitionLevel.professional.higher == nil)
    }

    // MARK: L1 and L2 scenarios

    @Test func districtPlayerTrainingOnceGetsAOneTrainingWeek() {
        let settings = czech(8)
        let estimate = settings.teamSessionsEstimate
        #expect(estimate == TeamSessionsEstimate(count: 1, source: .level))
        #expect(estimate.isEstimate)
        #expect(settings.schedule.perWeek == 1)
        #expect(settings.schedule.sessions.isEmpty)
        #expect(LevelDefaults.typicalWeek(teamSessions: settings.teamPerWeek) == 1170)
        let anchor = PlanProgress.anchor(start: monday, loads: [], extras: [], usualWeek: nil, teamPerWeek: settings.teamPerWeek,
                                         calendar: calendar)
        #expect(anchor.isTypical && anchor.baseline == 1170 && anchor.typicalTeamSessions == 1)
    }

    /// Decision 4.5 #2: a class and a count that disagree keep the count.
    @Test func divisionTeamTrainingFourTimesKeepsTheCount() {
        let settings = czech(4, answer: 4)
        #expect(settings.teamSessionsEstimate == TeamSessionsEstimate(count: 4, source: .answer))
        #expect(!settings.teamSessionsEstimate.isEstimate)
        #expect(settings.competitionClass == .upperAmateur)
        #expect(LevelDefaults.typicalWeek(teamSessions: 4) == 2520)
        #expect(settings.schedule.perWeek == 4)
    }

    @Test func nothingKnownIsATypicalAmateur() {
        let settings = AppSettings()
        #expect(settings.competitionClass == nil)
        #expect(settings.teamSessionsEstimate == TeamSessionsEstimate(count: 2, source: .fallback))
        #expect(LevelDefaults.typicalWeek(teamSessions: settings.teamPerWeek) == PlanProgress.typicalWeek)
        let anchor = PlanProgress.anchor(start: monday, loads: [], extras: [], usualWeek: nil, calendar: calendar)
        #expect(anchor.baseline == 1620 && anchor.typicalTeamSessions == 2)
        #expect(settings.levelNote(in: .en).hasPrefix("We don't know your competition yet"))
    }

    @Test func aScheduleBeatsTheAnswerAndTheClass() {
        let settings = czech(8, answer: 4, schedule: [2, 4, 6])
        #expect(settings.teamSessionsEstimate == TeamSessionsEstimate(count: 3, source: .schedule))
        #expect(settings.schedule.perWeek == 3)
        #expect(settings.levelNote(in: .en).hasPrefix("From your team's schedule: 3 trainings a week."))
        // Older settings with plain training days count too.
        var old = AppSettings()
        old.trainingDays = [3]
        old.competitionLevel = .upperAmateur
        #expect(old.teamSessionsEstimate == TeamSessionsEstimate(count: 1, source: .schedule))
    }

    @Test func answersOutsideTheRangeAreClamped() {
        var settings = AppSettings()
        settings.teamTrainingsPerWeek = 12
        #expect(settings.teamPerWeek == 6)
        settings.teamTrainingsPerWeek = -3
        #expect(settings.teamPerWeek == 0)
        #expect(settings.schedule.perWeek == 0)
    }

    @Test func aCzechTierOnlyCountsInCzechia() {
        var settings = czech(8)
        settings.country = "SK"
        // The class picked with the tier stays; the Czech name does not.
        #expect(settings.czechCompetition == nil)
        #expect(settings.competitionClass == .lowerAmateur)
        settings.competitionLevel = .upperAmateur
        #expect(settings.teamPerWeek == 3)
        settings.country = "cz"
        #expect(settings.competitionClass == .lowerAmateur)
    }

    @Test func ownHistoryOutranksTheTypicalWeek() {
        let loads = (1...4).flatMap { week in [load(-7 * week + 1, 400), load(-7 * week + 3, 400), load(-7 * week + 5, 500)] }
        let anchor = PlanProgress.anchor(start: monday, loads: loads, extras: [], usualWeek: nil, teamPerWeek: 1, calendar: calendar)
        #expect(!anchor.isTypical)
        #expect(anchor.baseline == 1300)
        #expect(anchor.typicalTeamSessions == nil)
    }

    @Test func planNotesNameTheTeamTrainingsBehindATypicalBaseline() {
        let plan = TrainingPlan(kind: .preseason, start: monday, weeks: 5,
                                anchor: PlanProgress.anchor(start: monday, loads: [], extras: [], usualWeek: nil, teamPerWeek: 1,
                                                            calendar: calendar))
        let snapshot = TrainingPlanner.snapshot(plan, today: day(1), teamPerWeek: 1, readiness: .unknown, loadWellAbove: false, log: [],
                                                calendar: calendar, language: .en, history: PlanHistory(loads: []))
        #expect(snapshot.notes.first == "Baseline week: about 1170, a typical week with 1 team training and a match. After three normal weeks with the app it becomes your own.")
        let two = TrainingPlan(kind: .preseason, start: monday, weeks: 5,
                               anchor: PlanProgress.anchor(start: monday, loads: [], extras: [], usualWeek: nil, calendar: calendar))
        let usual = TrainingPlanner.snapshot(two, today: day(1), teamPerWeek: 2, readiness: .unknown, loadWellAbove: false, log: [],
                                             calendar: calendar, language: .en, history: PlanHistory(loads: []))
        #expect(usual.notes.first?.contains("two trainings and a match") == true)
    }

    // MARK: Ambition (L3)

    @Test func keepingUpAsksOnlyForTheMinimumInSeason() {
        let two = TrainingPlanner.week(.inSeason, index: 0, of: nil, teamPerWeek: 2, ambition: .keepUp).target
        #expect(two.strength == 1 && two.conditioning == 0 && two.upperCore == 0 && !two.intervals)
        let one = TrainingPlanner.week(.inSeason, index: 0, of: nil, teamPerWeek: 1, ambition: .keepUp).target
        #expect(one.strength == 1 && one.conditioning == 1 && one.intervals && one.hardSessions == 1)
        let improve = TrainingPlanner.week(.inSeason, index: 0, of: nil, teamPerWeek: 2, ambition: .improve).target
        #expect(improve == TrainingPlanner.week(.inSeason, index: 0, of: nil, teamPerWeek: 2).target)
        #expect(improve.strength == 1 && improve.conditioning == 1 && improve.upperCore == 1)
        #expect(TrainingPlanner.week(.inSeason, index: 0, of: nil, teamPerWeek: 2, ambition: .stepUp).target == improve)
        for team in 0...6 {
            let keep = PlanWeekTarget.unplanned(teamPerWeek: team, ambition: .keepUp)
            let usual = PlanWeekTarget.unplanned(teamPerWeek: team)
            #expect(keep.total <= usual.total, "team \(team)")
            #expect(keep.strength == 1 && keep.mobility == 3, "team \(team)")
            #expect(keep.hardSessions <= keep.conditioning)
        }
        // Pre-season, comeback and break templates do not follow the ambition.
        for kind in [TrainingPlanKind.preseason, .comeback, .seasonBreak] {
            #expect(TrainingPlanner.week(kind, index: 1, of: 4, teamPerWeek: 2, ambition: .keepUp)
                == TrainingPlanner.week(kind, index: 1, of: 4, teamPerWeek: 2, ambition: .stepUp))
        }
        #expect(AppSettings().ambition == .keepUp)
    }

    // MARK: Storage and privacy

    @Test func olderSettingsLoadWithoutALevel() throws {
        let settings = try JSONDecoder().decode(AppSettings.self, from: Data(#"{"onboardingDone":true,"country":"CZ"}"#.utf8))
        #expect(settings.competitionTier == nil && settings.competitionLevel == nil && settings.teamTrainingsPerWeek == nil)
        // L19: saved before levels, after the onboarding: the player keeps the extras they had.
        #expect(settings.ambition == .improve)
        let odd = try JSONDecoder().decode(AppSettings.self, from: Data(#"{"competitionLevel":"galactic","ambition":"x","competitionTier":"6"}"#.utf8))
        #expect(odd.competitionLevel == nil && odd.ambition == .keepUp && odd.competitionTier == nil)

        var saved = czech(6, answer: 3)
        saved.ambition = .stepUp
        let decoded = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(saved))
        #expect(decoded.competitionTier == 6 && decoded.competitionLevel == .regionalAmateur && decoded.teamTrainingsPerWeek == 3)
        #expect(decoded.ambition == .stepUp)
    }

    /// L19 (decided 4 Dec 2026): a player whose settings predate the ambition keeps the extras they had; new players keep up.
    @Test func playersFromBeforeLevelsKeepGettingBetter() throws {
        let old = try JSONDecoder().decode(AppSettings.self, from: Data(#"{"onboardingDone":true}"#.utf8))
        #expect(old.ambition == .improve)
        // T stays 2 without a schedule, and the week plan's caps are the ones from before levels.
        #expect(old.teamPerWeek == 2 && old.schedule.perWeek == 2)
        let caps = PlanWeekTarget.unplanned(teamPerWeek: old.schedule.perWeek, ambition: old.ambition)
        #expect(caps.strength == 1 && caps.conditioning == 1 && caps.upperCore == 1 && caps.mobility == 3 && !caps.intervals)
        // Saved once, the ambition is in the settings and stays until the player changes it.
        let saved = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(old))
        #expect(saved.ambition == .improve)
        var changed = saved
        changed.ambition = .keepUp
        let again = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(changed))
        #expect(again.ambition == .keepUp)
        // New players: a fresh install, an old install still in the onboarding, a new player's saved settings.
        #expect(AppSettings().ambition == .keepUp)
        let onboarding = try JSONDecoder().decode(AppSettings.self, from: Data(#"{"onboardingDone":false}"#.utf8))
        #expect(onboarding.ambition == .keepUp)
        var newPlayer = AppSettings()
        newPlayer.onboardingDone = true
        let newSaved = try JSONDecoder().decode(AppSettings.self, from: JSONEncoder().encode(newPlayer))
        #expect(newSaved.ambition == .keepUp)
    }

    /// Decision 4.5 #11: nothing about the level or the trainings a week reaches the community.
    @Test func theLevelIsNeverShared() throws {
        var settings = czech(6, answer: 3)
        settings.ambition = .stepUp
        settings.competition = "IA trida skupina B"
        let profile = PlayerShareProfile(handle: "#Test").updated(from: settings)
        let json = String(decoding: try JSONEncoder().encode(profile), as: UTF8.self)
        for key in ["competitionTier", "competitionLevel", "teamTrainingsPerWeek", "ambition", "regionalAmateur", "stepUp"] {
            #expect(!json.contains(key), "\(key) in \(json)")
        }
        #expect(json.contains("IA trida skupina B"))
    }

    // MARK: Text

    @Test func notesSayWhereTheCountComesFrom() {
        #expect(czech(8).levelNote(in: .en).hasPrefix("An estimate for Lower amateur: 1 training a week."))
        #expect(czech(8, answer: 2).levelNote(in: .en).hasPrefix("You set how often your team trains."))
        #expect(czech(8).levelNote(in: .cs).hasPrefix("Odhad pro úroveň Nižší amatéři: 1 trénink týdně."))
        for language in AppLanguage.allCases {
            #expect(AppSettings().levelNote(in: language).count > 40)
        }
    }

    @Test func countsUseTheLanguagesPluralForms() {
        for language in AppLanguage.allCases {
            let s = TeamLevelStrings.strings(language)
            func words(_ text: String, _ n: Int) -> String { text.replacingOccurrences(of: "\(n)", with: "#") }
            #expect(words(s.fromSchedule(1), 1) != words(s.fromSchedule(2), 2), "\(language)")
            #expect(words(s.levelEstimate("X", 1), 1) != words(s.levelEstimate("X", 2), 2), "\(language)")
            #expect(words(s.baselineTypicalTeam(900, 1), 1) != words(s.baselineTypicalTeam(900, 2), 2), "\(language)")
            if language == .cs || language == .pl {
                #expect(words(s.fromSchedule(2), 2) != words(s.fromSchedule(5), 5), "\(language)")
                #expect(words(s.levelEstimate("X", 2), 2) != words(s.levelEstimate("X", 5), 5), "\(language)")
            }
            for level in CompetitionLevel.allCases {
                #expect(!s.levelTitle(level).isEmpty && !s.levelExample(level).isEmpty)
            }
            #expect(Set(CompetitionLevel.allCases.map(s.levelTitle)).count == CompetitionLevel.allCases.count, "\(language)")
            #expect(Set(LevelAmbition.allCases.map(s.ambitionTitle)).count == LevelAmbition.allCases.count, "\(language)")
            #expect(s.timesAWeek(0) != s.timesAWeek(1))
        }
        #expect(TeamLevelStrings.strings(.fr).ambitionDetail(.keepUp).contains("tes matchs"))
    }

    @Test func dontKnowClearsTheCzechClassAndTheAnswerCanGoBackToTheEstimate() {
        var settings = czech(8)
        #expect(settings.teamSessionsEstimate == TeamSessionsEstimate(count: 1, source: .level))
        settings.setCzechTier(nil)
        #expect(settings.competitionClass == nil && settings.competitionLevel == nil)
        #expect(settings.teamSessionsEstimate == TeamSessionsEstimate(count: 2, source: .fallback))
        #expect(settings.levelNote(in: .en).hasPrefix(TeamLevelStrings.strings(.en).unknownLevel))
        // "Use the estimate" clears the player's own count.
        var divize = czech(4, answer: 2)
        #expect(divize.teamSessionsEstimate.source == .answer)
        divize.teamTrainingsPerWeek = nil
        #expect(divize.teamSessionsEstimate == TeamSessionsEstimate(count: 3, source: .level))
        for language in AppLanguage.allCases {
            #expect(!TeamLevelStrings.strings(language).useEstimate.isEmpty)
        }
    }
}
