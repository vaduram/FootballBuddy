import Foundation

public enum PlayingPosition: String, Codable, Sendable, CaseIterable {
    case goalkeeper, defender, midfielder, forward

    public var title: String { title(.current) }

    public func title(_ language: AppLanguage) -> String {
        let s = L10n.strings(language)
        return switch self {
        case .goalkeeper: s.positionGoalkeeper
        case .defender: s.positionDefender
        case .midfielder: s.positionMidfielder
        case .forward: s.positionForward
        }
    }
}

public enum Foot: String, Codable, Sendable, CaseIterable {
    case left, right, both

    public var title: String {
        switch self {
        case .left: L10n.s.footLeft
        case .right: L10n.s.footRight
        case .both: L10n.s.footBoth
        }
    }
}

public enum MaxHeartRateSource: Codable, Sendable, Hashable {
    /// The age estimate, raised when two sessions of the last 12 months measure a higher maximum
    /// within 3 bpm of each other (`PlayerProfile`). Never lowered by easy sessions, which don't
    /// reach the true maximum.
    case automatic
    /// Highest heart rate seen in the sessions of the last 12 months (`PlayerProfile`).
    case measured
    /// Tanaka et al. (2001): 208 − 0.7 × age.
    case estimate
    case custom(Double)
}

public enum SpeedZoneMode: String, Codable, Sendable, CaseIterable {
    /// Absolute thresholds used by most football GPS providers (shown as "Standard").
    case fixed
    /// High-speed running from the player's aerobic speed, sprints from their top speed.
    case personal
}

public struct AppSettings: Codable, Sendable, Hashable {
    public var onboardingDone = false
    /// The app tour was shown; it opens by itself only right after the onboarding.
    public var tourSeen = false
    public var birthYear: Int?
    public var position: PlayingPosition?
    public var foot: Foot?
    public var maxHeartRateSource: MaxHeartRateSource = .automatic
    public var speedZoneMode: SpeedZoneMode = .fixed
    public var heartRateZoneMode: HeartRateZoneMode = .maximum
    public var sprintMinDuration: Double = SprintRule.minimumDuration
    public var saveToHealth = true
    /// Starting a gym set on the iPhone wakes the watch app and keeps it in step; off, the watch can still start it itself.
    public var openGymOnWatch = true
    public var defaultHalfMinutes = 45
    /// The half length the player entered for a format (`MatchFormat.rawValue`); a format without one uses `defaultHalfMinutes`
    /// (decision Q5, package B7). Keyed by the raw value so the file stays a plain JSON object.
    public var halfMinutesByFormat: [String: Int] = [:]
    /// "I play for fun" (decision P11): after a match no rating, no comparison with references or other matches. The
    /// recording, the diary and the enjoyment question stay; nothing is deleted.
    public var playForFun = false
    public var pitches: [PitchCalibration] = []
    /// Grounds of saved pitches the player deleted (Z20): the map never adds them again on its own (`PitchMemory.notDeleted`).
    public var deletedPitches: [DeletedPitch] = []
    /// Look the pitch up on OpenStreetMap after a session (sends only the area around the track).
    public var automaticPitchLookup = true
    /// Look the weather up at Apple Weather after a session (sends only the rounded place and the hour).
    public var automaticWeather = true
    /// When the player answered "Weather and pitch lookup" (S1); `nil` = not yet, and then nothing goes to Apple Weather,
    /// Overpass or Apple's geocoder whatever the two switches above say (LookupConsent.swift).
    public var lookupConsentAnswered: Date?
    /// The next match the player told the app about; drives the day advice.
    public var nextMatchDate: Date?
    /// The player's own choice about collecting kick data (beta, Series 8 and newer); `nil` follows `kickDataDefault`. An
    /// explicit choice is never overwritten by the default. Read through `collectKickData`.
    public var kickDataChoice: Bool?
    /// When the player answered the card that says what is collected; `nil` = not yet, and the default is not in effect.
    public var kickNoticeAnswered: Date?
    /// Marks this player's shared kick data: random, made at the first share and derived from nothing.
    public var kickPlayerNumber: Int?
    /// Keep the wrist motion of counted strength sets with the confirmed count, to tune rep counting (beta). Off by
    /// default: storing it waits for Martin's decision 10 in GYM.md §6.6. Stays on the watch and iPhone.
    public var collectRepMotion = false
    /// Water Lock on the watch while a match, training, run or cycling workout records, so nothing is pressed by accident. On by
    /// default (Martin, 24 Dec 2026; it was a match-only option, off, before: C22). The old key `waterLockInMatch` is not read:
    /// its `false` was the default, not a choice.
    public var waterLock = true
    /// Two short lines on the watch's half-time screen and one vibration during the break (`HalfTimeTips`). Off by default
    /// (decision C25: every prompt is optional); a match only.
    public var halfTimeTips = false
    /// What the watch shows while recording a match, a training and an own run.
    public var liveScreens = LiveScreenLayouts()
    /// Hour of the daily check-in reminder; `nil` means off.
    public var checkInReminderHour: Int?
    /// Days the player usually trains, as `Calendar` weekdays (1 = Sunday).
    public var trainingDays: Set<Int> = []
    /// Remind the FIFA 11+ warm-up on training days until it is done twice that week.
    public var warmUpReminder = false
    /// ISO 3166 region code of the country the player plays in.
    public var country: String?
    public var competition: String?
    public var club: String?
    /// Czech tier 1–10 (`CzechCompetitions`); with the class and the answer below it stays on this phone.
    public var competitionTier: Int?
    /// The competition's class, chosen directly outside Czechia (CompetitionLevel.swift).
    public var competitionLevel: CompetitionLevel?
    /// The player's answer to "How many times a week does your team train?"; a team schedule wins over it.
    public var teamTrainingsPerWeek: Int?
    /// New players start on `LevelAmbition.standard`; settings saved before the ambition existed load as
    /// `LevelAmbition.existingPlayer` (L19).
    public var ambition: LevelAmbition = .standard
    /// Where the club's fixtures come from; `nil` until the player chooses.
    public var fixtureSource: FixtureSource?
    /// https or webcal link to an iCalendar feed, for `.calendarLink`.
    public var fixtureCalendarURL: String?
    /// EventKit calendar identifier, for `.deviceCalendar`.
    public var fixtureCalendarID: String?
    /// The player's team in a club-wide calendar (L22, `ClubTeams`): only its matches count. `nil` counts every team of the
    /// club, as before the choice existed.
    public var fixtureTeam: String?
    /// When each achievement was earned (personal bests: the latest record), by `AchievementKind`
    /// raw value. Kept because check-ins, HRV and Health sleep are trimmed to a window; `nil` until
    /// the first evaluation, which saves what the history already shows without celebrating it.
    public var achievementDates: [String: Date]?
    /// What the endless levels have counted and this and past months' challenges (AchievementLedger.swift);
    /// `nil` until the first evaluation with levels, which saves the history quietly.
    public var achievementLedger: AchievementLedger?
    /// The team's weekly trainings; read through `schedule`, which falls back to `trainingDays`.
    public var teamSessions: [TeamSession] = []
    /// Opt-in suggestions for gym, swimming and other activities around the team's week.
    public var suggestExtraActivities = false
    /// The activities the player likes or has access to.
    public var extraActivities: Set<ActivityKind> = []
    /// Which Health writer (watch, ring …) sleep and resting heart rate come from.
    public var sleepSource: HealthSourceChoice = .automatic
    public var restingHeartRateSource: HealthSourceChoice = .automatic
    /// Evening reminder before the suggested bedtime; off by default.
    public var bedtimeReminder = false
    /// Three optional extra check-in questions (alcohol, late caffeine, stress outside football).
    public var habitQuestions = false
    /// The check-in row "Yesterday evening" with cold water and sauna (EveningContext.swift); off by default.
    public var eveningMarks = false
    /// The one optional tap "My cycle affects me today" in the check-in; off by default. Nothing else about the cycle is kept.
    public var cycleMark = false
    /// The training plan the player started; `nil` when none runs.
    public var trainingPlan: TrainingPlan?
    /// The last plan suggestion the player turned down.
    public var dismissedPlanSuggestion: PlanDismissal?
    /// The player set the check-in reminder hour by hand; until then it follows the usual wake-up.
    public var checkInHourChosen = false
    /// The player declined the team schedule learned from their sessions.
    public var learnedScheduleDismissed = false
    /// When the player agreed to share full recordings (GPS track and heart rate); `nil` = no consent.
    public var recordingSharingConsent: Date?
    /// The name printed on the player card; empty or `nil` prints none.
    public var cardName: String?
    /// Opt-in body measurements from a smart scale (BodyComposition.swift).
    public var body = BodySettings()
    /// The after-training card and its optional approximate body mass (RecoveryNutrition.swift).
    public var nutrition = NutritionSettings()
    /// What the player has at home, when to take it and today's ticks (Supplements.swift). Stays on the iPhone and in the player's
    /// own backup.
    public var supplements = SupplementSettings()
    /// The match-day card and the player's own routine, goal and cue word (MatchDay.swift). They stay on the iPhone and in the
    /// player's own backup.
    public var matchDay = MatchDaySettings()
    /// When the player agreed to keep a pain log (health data, GDPR art. 9); `nil` = no consent, no log.
    public var painLogConsent: Date?
    /// Matches the player marked as important (start of day): the 7 days before them taper (PLANNING.md R7).
    public var importantMatchDays: [Date] = []
    /// Days the player labelled "hard day outside football" (start of day), shown with the day's sessions. A note only: no
    /// load, fatigue, readiness or advice reads it (`HardDayOutside`).
    public var hardDaysOutside: [Date] = []
    /// Days the team led the FIFA 11+ warm-up (start of day); each one is also a completion in `warmUps`.
    public var teamWarmUpDays: [Date] = []
    /// FIFA 11+ part 2 after training (10 min); a full session only together with parts 1 and 3 before that training.
    public var postTrainingWarmUps: [Date] = []
    /// Watch plans of a workout already done that day, started again on purpose: their results are logged beside the first one.
    public var repeatPlans: [UUID] = []
    /// FIFA 11+ parts 1 and 3 before training, the first half of a split session; with part 2 after it the same day
    /// it is one full session (`FIFA11Plus.splitSessionDone`).
    public var splitWarmUpParts: [Date] = []
    /// The part 2 level the player chose, and since when (for the next-level offer).
    public var warmUpLevel = 1
    public var warmUpLevelSince: Date?
    /// The Sunday evening reminder for the weekly review; on by default.
    public var weeklyReviewReminder = true
    /// Its time in minutes after midnight when the player set one; `nil` follows the last Sunday session.
    public var weeklyReviewMinutes: Int?
    /// The break plan's strict nudges: an evening reminder when a planned session is open, a morning one after a missed day.
    public var missedDayReminder = true
    /// The one "when and where" plan of the weekly review (P52); `nil` while there is none.
    public var whenWherePlan: WhenWherePlan?
    /// The player's community ID (`PlayerShareProfile.id`), here so that backups carry it: after a
    /// reinstall the shared records stay the player's. `nil` until the player first shares.
    public var communityPlayerID: UUID?
    /// Players this player blocked in the community; only this phone and its backups know them.
    public var communityBlocked: Set<UUID> = []
    /// Community IDs whose shared data the player deleted: a backup made before never brings one back, so the next
    /// opt-in starts under a new ID (`CommunityIdentity.retire`, docs/COMMUNITY.md).
    public var communityRetiredIDs: Set<UUID> = []
    /// The last illness and the player's answers about the test session after it (IllnessReturn.swift). Stays on the device.
    public var illnessReturn: IllnessReturn?
    /// The sleep need the player answered, the shift work switch, the nights marked as not usual and the departure times of away
    /// matches (SleepProfile.swift). Stays on the device and in the player's own backup.
    public var sleepProfile = SleepProfile()
    /// The day number of the return whose "Welcome back" card the player closed (`Returns`).
    public var welcomeBackClosed: Int?
    /// When the player closed the fitness test's invitation on Today (`FitnessInvite`).
    public var fitnessInviteClosed: [Date] = []
    /// The player's own line for each half-season (SeasonGoal.swift). Stays on the device and in the player's own backup.
    public var seasonGoals: [SeasonGoal] = []
    /// "My runs" and what was deleted from it (MyRun.swift), synced with the watch.
    public var myRuns = MyRunLibrary()
    /// "Values from" in Settings (package D12b): which published values the app starts from, see `ReferenceValues`. `nil` = not
    /// chosen = men's values, as before the choice existed. Stays on the iPhone and in the player's own backup; use
    /// `referenceValues` and `setReferenceValues(_:)`.
    public var valuesFrom: ReferenceValues?
    /// Home strength by area: off until the player picks an area (HomeStrength.swift).
    public var homeStrength = HomeStrengthSettings()
    /// Was here before Plus was sold and keeps everything; `nil` until then (`markPlusEarly`). In the player's own backup, so
    /// a new iPhone knows it too.
    public var plusEarly: Bool?

    public static let fallbackMaxHeartRate = 190.0

    public init() {}

    private enum LegacyKeys: String, CodingKey { case collectKickData }

    /// Missing keys keep their defaults, so settings saved by an older version still load.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = AppSettings()
        onboardingDone = try c.decodeIfPresent(Bool.self, forKey: .onboardingDone) ?? d.onboardingDone
        tourSeen = (try? c.decodeIfPresent(Bool.self, forKey: .tourSeen)) ?? d.tourSeen
        birthYear = try c.decodeIfPresent(Int.self, forKey: .birthYear)
        position = decoder.tolerant(PlayingPosition.self, c, .position)
        foot = decoder.tolerant(Foot.self, c, .foot)
        // Settings saved before `automatic` existed used the estimate unless the player chose otherwise.
        maxHeartRateSource = decoder.tolerant(MaxHeartRateSource.self, c, .maxHeartRateSource) ?? .estimate
        speedZoneMode = decoder.tolerant(SpeedZoneMode.self, c, .speedZoneMode) ?? d.speedZoneMode
        heartRateZoneMode = (try? c.decodeIfPresent(HeartRateZoneMode.self, forKey: .heartRateZoneMode)) ?? d.heartRateZoneMode
        // Older versions allowed one-fix sprints (1 s), which a single GPS jump could make.
        sprintMinDuration = max(SprintRule.minimumDuration,
                                try c.decodeIfPresent(Double.self, forKey: .sprintMinDuration) ?? d.sprintMinDuration)
        saveToHealth = try c.decodeIfPresent(Bool.self, forKey: .saveToHealth) ?? d.saveToHealth
        openGymOnWatch = try c.decodeIfPresent(Bool.self, forKey: .openGymOnWatch) ?? d.openGymOnWatch
        defaultHalfMinutes = try c.decodeIfPresent(Int.self, forKey: .defaultHalfMinutes) ?? d.defaultHalfMinutes
        halfMinutesByFormat = (try? c.decodeIfPresent([String: Int].self, forKey: .halfMinutesByFormat)) ?? d.halfMinutesByFormat
        playForFun = (try? c.decodeIfPresent(Bool.self, forKey: .playForFun)) ?? d.playForFun
        pitches = c.contains(.pitches) ? c.decodeLenientList(PitchCalibration.self, forKey: .pitches, in: decoder) : d.pitches
        deletedPitches = (try? c.decodeIfPresent([DeletedPitch].self, forKey: .deletedPitches)) ?? d.deletedPitches
        automaticPitchLookup = try c.decodeIfPresent(Bool.self, forKey: .automaticPitchLookup) ?? d.automaticPitchLookup
        automaticWeather = try c.decodeIfPresent(Bool.self, forKey: .automaticWeather) ?? d.automaticWeather
        lookupConsentAnswered = try? c.decodeIfPresent(Date.self, forKey: .lookupConsentAnswered)
        nextMatchDate = try c.decodeIfPresent(Date.self, forKey: .nextMatchDate)
        kickDataChoice = try c.decodeIfPresent(Bool.self, forKey: .kickDataChoice)
        // Settings saved before the choice existed: collection was off unless the player turned it on, so only "on" is theirs.
        if kickDataChoice == nil,
           try decoder.container(keyedBy: LegacyKeys.self).decodeIfPresent(Bool.self, forKey: .collectKickData) == true {
            kickDataChoice = true
        }
        kickNoticeAnswered = try? c.decodeIfPresent(Date.self, forKey: .kickNoticeAnswered)
        kickPlayerNumber = try? c.decodeIfPresent(Int.self, forKey: .kickPlayerNumber)
        collectRepMotion = try c.decodeIfPresent(Bool.self, forKey: .collectRepMotion) ?? d.collectRepMotion
        waterLock = try c.decodeIfPresent(Bool.self, forKey: .waterLock) ?? d.waterLock
        halfTimeTips = try c.decodeIfPresent(Bool.self, forKey: .halfTimeTips) ?? d.halfTimeTips
        liveScreens = (try? c.decodeIfPresent(LiveScreenLayouts.self, forKey: .liveScreens)) ?? d.liveScreens
        checkInReminderHour = try c.decodeIfPresent(Int.self, forKey: .checkInReminderHour)
        trainingDays = try c.decodeIfPresent(Set<Int>.self, forKey: .trainingDays) ?? d.trainingDays
        warmUpReminder = try c.decodeIfPresent(Bool.self, forKey: .warmUpReminder) ?? d.warmUpReminder
        country = try c.decodeIfPresent(String.self, forKey: .country)
        competition = try c.decodeIfPresent(String.self, forKey: .competition)
        club = try c.decodeIfPresent(String.self, forKey: .club)
        competitionTier = try? c.decodeIfPresent(Int.self, forKey: .competitionTier)
        competitionLevel = try? c.decodeIfPresent(CompetitionLevel.self, forKey: .competitionLevel)
        teamTrainingsPerWeek = try? c.decodeIfPresent(Int.self, forKey: .teamTrainingsPerWeek)
        if c.contains(.ambition) {
            ambition = (try? c.decodeIfPresent(LevelAmbition.self, forKey: .ambition)) ?? d.ambition
        } else {
            // L19: no key = saved before levels (1 Dec 2026); after the onboarding that is an existing player.
            ambition = onboardingDone ? LevelAmbition.existingPlayer : d.ambition
        }
        fixtureSource = try? c.decodeIfPresent(FixtureSource.self, forKey: .fixtureSource)
        fixtureCalendarURL = try c.decodeIfPresent(String.self, forKey: .fixtureCalendarURL)
        fixtureCalendarID = try c.decodeIfPresent(String.self, forKey: .fixtureCalendarID)
        fixtureTeam = try? c.decodeIfPresent(String.self, forKey: .fixtureTeam)
        achievementDates = try c.decodeIfPresent([String: Date].self, forKey: .achievementDates)
        achievementLedger = try? c.decodeIfPresent(AchievementLedger.self, forKey: .achievementLedger)
        teamSessions = c.contains(.teamSessions) ? c.decodeLenientList(TeamSession.self, forKey: .teamSessions, in: decoder) : d.teamSessions
        suggestExtraActivities = try c.decodeIfPresent(Bool.self, forKey: .suggestExtraActivities) ?? d.suggestExtraActivities
        extraActivities = Set((try? c.decodeIfPresent([String].self, forKey: .extraActivities))?.compactMap(ActivityKind.init(rawValue:)) ?? [])
        sleepSource = (try? c.decodeIfPresent(HealthSourceChoice.self, forKey: .sleepSource)) ?? d.sleepSource
        restingHeartRateSource = (try? c.decodeIfPresent(HealthSourceChoice.self, forKey: .restingHeartRateSource)) ?? d.restingHeartRateSource
        bedtimeReminder = try c.decodeIfPresent(Bool.self, forKey: .bedtimeReminder) ?? d.bedtimeReminder
        habitQuestions = try c.decodeIfPresent(Bool.self, forKey: .habitQuestions) ?? d.habitQuestions
        eveningMarks = (try? c.decodeIfPresent(Bool.self, forKey: .eveningMarks)) ?? d.eveningMarks
        cycleMark = (try? c.decodeIfPresent(Bool.self, forKey: .cycleMark)) ?? d.cycleMark
        trainingPlan = try? c.decodeIfPresent(TrainingPlan.self, forKey: .trainingPlan)
        dismissedPlanSuggestion = try? c.decodeIfPresent(PlanDismissal.self, forKey: .dismissedPlanSuggestion)
        checkInHourChosen = try c.decodeIfPresent(Bool.self, forKey: .checkInHourChosen) ?? d.checkInHourChosen
        learnedScheduleDismissed = try c.decodeIfPresent(Bool.self, forKey: .learnedScheduleDismissed) ?? d.learnedScheduleDismissed
        recordingSharingConsent = try c.decodeIfPresent(Date.self, forKey: .recordingSharingConsent)
        cardName = try c.decodeIfPresent(String.self, forKey: .cardName)
        body = (try? c.decodeIfPresent(BodySettings.self, forKey: .body)) ?? d.body
        nutrition = (try? c.decodeIfPresent(NutritionSettings.self, forKey: .nutrition)) ?? d.nutrition
        supplements = (try? c.decodeIfPresent(SupplementSettings.self, forKey: .supplements)) ?? d.supplements
        matchDay = (try? c.decodeIfPresent(MatchDaySettings.self, forKey: .matchDay)) ?? d.matchDay
        painLogConsent = try c.decodeIfPresent(Date.self, forKey: .painLogConsent)
        importantMatchDays = (try? c.decodeIfPresent([Date].self, forKey: .importantMatchDays)) ?? d.importantMatchDays
        hardDaysOutside = (try? c.decodeIfPresent([Date].self, forKey: .hardDaysOutside)) ?? d.hardDaysOutside
        teamWarmUpDays = (try? c.decodeIfPresent([Date].self, forKey: .teamWarmUpDays)) ?? d.teamWarmUpDays
        repeatPlans = (try? c.decodeIfPresent([UUID].self, forKey: .repeatPlans)) ?? d.repeatPlans
        postTrainingWarmUps = (try? c.decodeIfPresent([Date].self, forKey: .postTrainingWarmUps)) ?? d.postTrainingWarmUps
        splitWarmUpParts = (try? c.decodeIfPresent([Date].self, forKey: .splitWarmUpParts)) ?? d.splitWarmUpParts
        warmUpLevel = min(3, max(1, (try? c.decodeIfPresent(Int.self, forKey: .warmUpLevel)) ?? d.warmUpLevel))
        warmUpLevelSince = try? c.decodeIfPresent(Date.self, forKey: .warmUpLevelSince)
        weeklyReviewReminder = (try? c.decodeIfPresent(Bool.self, forKey: .weeklyReviewReminder)) ?? d.weeklyReviewReminder
        weeklyReviewMinutes = try? c.decodeIfPresent(Int.self, forKey: .weeklyReviewMinutes)
        missedDayReminder = (try? c.decodeIfPresent(Bool.self, forKey: .missedDayReminder)) ?? d.missedDayReminder
        whenWherePlan = (try? c.decodeIfPresent(WhenWherePlan.self, forKey: .whenWherePlan)).flatMap { $0.isValid ? $0 : nil }
        communityPlayerID = try? c.decodeIfPresent(UUID.self, forKey: .communityPlayerID)
        communityBlocked = (try? c.decodeIfPresent(Set<UUID>.self, forKey: .communityBlocked)) ?? d.communityBlocked
        communityRetiredIDs = (try? c.decodeIfPresent(Set<UUID>.self, forKey: .communityRetiredIDs)) ?? d.communityRetiredIDs
        illnessReturn = try? c.decodeIfPresent(IllnessReturn.self, forKey: .illnessReturn)
        sleepProfile = (try? c.decodeIfPresent(SleepProfile.self, forKey: .sleepProfile)) ?? d.sleepProfile
        // The onboarding used to ask the sleep need: after it, the player has seen the question.
        if !c.contains(.sleepProfile) || sleepProfile.needAsked == nil { sleepProfile.needAsked = onboardingDone }
        welcomeBackClosed = try? c.decodeIfPresent(Int.self, forKey: .welcomeBackClosed)
        fitnessInviteClosed = (try? c.decodeIfPresent([Date].self, forKey: .fitnessInviteClosed)) ?? d.fitnessInviteClosed
        seasonGoals = ((try? c.decodeIfPresent([SeasonGoal].self, forKey: .seasonGoals)) ?? d.seasonGoals).compactMap { goal in
            let text = SeasonGoals.clipped(goal.text)
            return text.isEmpty ? nil : SeasonGoal(half: goal.half, text: text, weekly: goal.weekly)
        }
        myRuns = (try? c.decodeIfPresent(MyRunLibrary.self, forKey: .myRuns)) ?? d.myRuns
        valuesFrom = decoder.tolerant(ReferenceValues.self, c, .valuesFrom)
        homeStrength = (try? c.decodeIfPresent(HomeStrengthSettings.self, forKey: .homeStrength)) ?? d.homeStrength
        plusEarly = try? c.decodeIfPresent(Bool.self, forKey: .plusEarly)
    }

    public static func estimatedMaxHeartRate(age: Int) -> Double {
        208 - 0.7 * Double(age)
    }

    /// The maximum heart rate the zones use. `measured` is `PlayerProfile.maxHeartRate`.
    /// Never zero: zones built on it must have strictly increasing bounds.
    public func maxHeartRate(currentYear: Int, measured: Double?) -> Double {
        switch maxHeartRateSource {
        case .custom(let value):
            if value > 0 { return value }
        case .measured:
            if let measured, measured > 0 { return measured }
        case .automatic:
            return max(estimatedMaxHeartRate(currentYear: currentYear), measured ?? 0)
        case .estimate:
            break
        }
        return estimatedMaxHeartRate(currentYear: currentYear)
    }

    /// 208 − 0.7 × age, or 190 bpm without a birth year.
    public func estimatedMaxHeartRate(currentYear: Int) -> Double {
        guard let birthYear, currentYear > birthYear else { return Self.fallbackMaxHeartRate }
        return Self.estimatedMaxHeartRate(age: currentYear - birthYear)
    }

    /// `personalTopSpeedKmh` is the player's calibrated maximal sprint speed and `aerobicSpeedKmh`
    /// their maximal aerobic speed; each personal threshold stays standard while its anchor is missing.
    public func speedZones(personalTopSpeedKmh: Double?, aerobicSpeedKmh: Double? = nil) -> ZoneScale {
        .speed(speedThresholds(personalTopSpeedKmh: personalTopSpeedKmh, aerobicSpeedKmh: aerobicSpeedKmh))
    }

    public func sprintRule(personalTopSpeedKmh: Double?, aerobicSpeedKmh: Double? = nil) -> SprintRule {
        SprintRule(thresholdKmh: speedThresholds(personalTopSpeedKmh: personalTopSpeedKmh, aerobicSpeedKmh: aerobicSpeedKmh).sprintKmh,
                   minDuration: sprintMinDuration)
    }

    /// A merged-away pitch's id leads to the pitch it was merged into.
    public func pitch(_ id: UUID?) -> PitchCalibration? {
        guard let id else { return nil }
        return pitches.first { $0.id == id } ?? pitches.first { $0.answers(to: id) }
    }
}
