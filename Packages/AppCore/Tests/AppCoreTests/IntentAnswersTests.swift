@testable import AppCore
import Foundation
import Testing

private let utc: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "UTC")!
    return c
}()
/// 07:00 UTC.
private let morning = Date(timeIntervalSince1970: 1_796_022_000)

struct QuickStartTests {
    let kickoffSoon = [WatchMatch(kickoff: morning.addingTimeInterval(40 * 60), label: "vs FK Dubina")]

    func decide(_ style: QuickStartStyle, matches: [WatchMatch] = [], open: WatchActivity? = nil, battery: Double = 0.8,
                charging: Bool = false) -> QuickStartDecision {
        QuickStart.decide(style, matches: matches, now: morning, open: open, batteryLevel: battery, charging: charging)
    }

    @Test func autoRecordsTheMatchTheStartScreenOffers() {
        #expect(decide(.auto, matches: kickoffSoon) == .start(.match))
        let inTwoHours = [WatchMatch(kickoff: morning.addingTimeInterval(2 * 3600), label: nil)]
        #expect(decide(.auto, matches: inTwoHours) == .start(.training))
        #expect(decide(.auto) == .start(.training))
    }

    @Test func aChosenKindWinsOverTheFixtures() {
        #expect(decide(.training, matches: kickoffSoon) == .start(.training))
        #expect(decide(.match) == .start(.match))
    }

    @Test func nothingStartsOverAnOpenSession() {
        #expect(decide(.match, open: .session) == .busy(.session))
        #expect(decide(.auto, matches: kickoffSoon, open: .session, battery: 0.02) == .busy(.session))
    }

    /// A guided workout or fitness test only on screen (or waiting for the plan with a prepared workout session)
    /// counts like a running one: a recording started under it would stay hidden and end its workout session.
    @Test func nothingStartsOverAnOpenGuidedWorkoutOrFitnessTest() {
        for style in QuickStartStyle.allCases {
            #expect(decide(style, matches: kickoffSoon, open: .guidedWorkout) == .busy(.guidedWorkout))
            #expect(decide(style, open: .fitnessTest, battery: 0.02) == .busy(.fitnessTest))
        }
    }

    @Test func aBatteryAtTheSaveLevelDoesNotStart() {
        #expect(decide(.training, battery: 0.05) == .batteryLow)
        #expect(decide(.training, battery: 0.05, charging: true) == .start(.training))
        #expect(decide(.training, battery: 0.08) == .start(.training))
        #expect(decide(.training, battery: -1) == .start(.training))
    }

    @Test func onlyARefusalHasAMessage() {
        let none: String? = nil
        #expect(QuickStart.message(.start(.match), language: .en) == none)
        for language in AppLanguage.allCases {
            let t = IntentStrings.strings(language)
            #expect(QuickStart.message(.busy(.session), language: language) == t.watchBusy)
            #expect(QuickStart.message(.busy(.guidedWorkout), language: language) == t.watchGuidedOpen)
            #expect(QuickStart.message(.busy(.fitnessTest), language: language) == t.watchFitnessTestOpen)
            #expect(QuickStart.message(.batteryLow, language: language) == t.watchBatteryLow)
        }
    }

    /// Siri names what is open, so the player knows what to finish or close.
    @Test func eachOpenActivityHasItsOwnMessage() {
        for language in AppLanguage.allCases {
            let messages = WatchActivity.allCases.compactMap { QuickStart.message(.busy($0), language: language) }
            #expect(Set(messages).count == WatchActivity.allCases.count, "\(language): \(messages)")
        }
    }
}

struct TodayPlanAnswerTests {
    let dubina = ReadinessSnapshot.NextMatch(date: morning.addingTimeInterval(2 * 86_400), hasKickoffTime: true,
                                             opponent: "FK Dubina", isHome: true)

    func snapshot(_ type: TrainingType = .light, level: ReadinessSnapshot.Level = .green, match: ReadinessSnapshot.NextMatch?,
                  checkInDone: Bool = true, at date: Date = morning, score: Int? = nil, ill: Bool? = nil) -> ReadinessSnapshot {
        let signs = ["wellness", "sleep", "restingHR", "hrv"].map { ReadinessSnapshot.Sign(id: $0, status: .deviation) }
        return ReadinessSnapshot(generatedAt: date, level: level, signs: signs, adviceType: type.rawValue, nextMatch: match,
                                 loadThisWeek: 1500, loadUsual: 1000, checkInDone: checkInDone, ill: ill, score: score)
    }

    @Test func saysTheSuggestionTheNextMatchAndAnOpenCheckIn() {
        let s = snapshot(match: dubina, checkInDone: false)
        #expect(IntentAnswers.todayPlan(s, now: morning, calendar: utc, language: .en)
            == "Today: Light session. Easy session, technique and ball work. Next match: vs FK Dubina, home, in 2 days. "
            + "Your morning check-in is still open.")
        #expect(IntentAnswers.todayPlan(s, now: morning, calendar: utc, language: .cs)
            == "Dnes: Lehký trénink. Lehký trénink, technika a práce s míčem. Další zápas: proti FK Dubina, doma, za 2 dny. "
            + "Ranní dotazník ještě nemáš vyplněný.")
    }

    @Test func leavesOutWhatIsNotThere() {
        #expect(IntentAnswers.todayPlan(snapshot(.recovery, match: nil), now: morning, calendar: utc, language: .en)
            == "Today: Recovery. Rest, or 20–30 minutes of easy movement.")
        let played = ReadinessSnapshot.NextMatch(date: morning.addingTimeInterval(-86_400), hasKickoffTime: true,
                                                 opponent: "FK Dubina", isHome: false)
        #expect(!IntentAnswers.todayPlan(snapshot(match: played), now: morning, calendar: utc, language: .en).contains("Dubina"))
    }

    /// Only the headline of Today and the widget: the signs and the load never reach Siri; the level only with the number,
    /// as the widget's headline (U1).
    @Test func keepsTheReadinessSignsAndLoadInTheApp() {
        for language in AppLanguage.allCases {
            let w = WidgetStrings.strings(language)
            let text = IntentAnswers.todayPlan(snapshot(level: .red, match: dubina), now: morning, calendar: utc, language: language)
            for word in [w.signSleep, w.signRestingHR, w.signHRV, w.levelEasyDay, w.readiness, w.loadOfUsual(150)] {
                #expect(!text.localizedCaseInsensitiveContains(word), "\(language): \(text)")
            }
            let scored = IntentAnswers.todayPlan(snapshot(level: .red, match: dubina, score: 40), now: morning, calendar: utc,
                                                 language: language)
            for word in [w.signSleep, w.signRestingHR, w.signHRV, w.loadOfUsual(150)] {
                #expect(!scored.localizedCaseInsensitiveContains(word), "\(language): \(scored)")
            }
        }
    }

    /// U1: the widget's headline comes first, exactly when the widget shows the number.
    @Test func startsWithTheWidgetsHeadlineWhenItShowsTheNumber() {
        let leads: [AppLanguage: String] = [
            .en: "Readiness 82, ready. ", .cs: "Připravenost 82, připraven. ", .de: "Bereitschaft 82, bereit. ",
            .fr: "Forme du jour : 82, prêt. ", .es: "Preparación 82, listo. ", .pl: "Gotowość 82, gotowy. ",
        ]
        for language in AppLanguage.allCases {
            let plain = IntentAnswers.todayPlan(snapshot(match: dubina, checkInDone: false), now: morning, calendar: utc,
                                                language: language)
            let withNumber = IntentAnswers.todayPlan(snapshot(match: dubina, checkInDone: false, score: 82), now: morning,
                                                     calendar: utc, language: language)
            #expect(withNumber == (leads[language] ?? "?") + plain, "\(language): \(withNumber)")
        }
    }

    /// No number on the widget (none yet, or a day marked ill): no lead.
    @Test func noLeadWithoutTheNumberOrOnAnIllDay() {
        let plain = IntentAnswers.todayPlan(snapshot(match: dubina), now: morning, calendar: utc, language: .en)
        let ill = IntentAnswers.todayPlan(snapshot(match: dubina, score: 60, ill: true), now: morning, calendar: utc, language: .en)
        #expect(ill == plain)
        #expect(plain.hasPrefix("Today: "))
    }

    /// Each level word reads in the middle of a sentence, German nouns kept.
    @Test func theLevelWordReadsInsideASentence() {
        for language in AppLanguage.allCases {
            let w = WidgetStrings.strings(language)
            for level in [ReadinessSnapshot.Level.green, .orange, .red, .unknown] {
                let word = IntentAnswers.inSentence(w.level(level))
                let lower = word.first.map(\.isLowercase) ?? false
                #expect(lower, "\(language) \(level): \(word)")
            }
        }
        #expect(IntentAnswers.inSentence(WidgetStrings.strings(.de).level(.red)) == "lockerer Tag")
        #expect(IntentAnswers.inSentence("") == "")
    }

    /// WP5's watch action says the same lead.
    @Test func theWatchSaysTheSameLead() {
        let fresh = snapshot(match: dubina, score: 82)
        #expect(IntentAnswers.todayPlan(fresh, now: morning, calendar: utc, language: .en, onWatch: true)
            == IntentAnswers.todayPlan(fresh, now: morning, calendar: utc, language: .en))
    }

    @Test func aStaleOrMissingSnapshotAsksToOpenTheApp() {
        let yesterday = snapshot(match: dubina, at: morning.addingTimeInterval(-86_400))
        for language in AppLanguage.allCases {
            let open = IntentStrings.strings(language).openApp
            #expect(IntentAnswers.todayPlan(yesterday, now: morning, calendar: utc, language: language) == open)
            #expect(IntentAnswers.todayPlan(nil, now: morning, calendar: utc, language: language) == open)
        }
    }

    /// H18: the watch answers from its copy of the snapshot; without a fresh one only the iPhone app can help.
    @Test func theWatchAsksToOpenThePhoneAppWithoutAFreshSnapshot() {
        let yesterday = snapshot(match: dubina, at: morning.addingTimeInterval(-86_400))
        for language in AppLanguage.allCases {
            let t = IntentStrings.strings(language)
            #expect(t.openPhoneApp != t.openApp)
            #expect(IntentAnswers.todayPlan(nil, now: morning, calendar: utc, language: language, onWatch: true) == t.openPhoneApp)
            #expect(IntentAnswers.todayPlan(yesterday, now: morning, calendar: utc, language: language, onWatch: true) == t.openPhoneApp)
            let fresh = snapshot(match: dubina, checkInDone: false)
            #expect(IntentAnswers.todayPlan(fresh, now: morning, calendar: utc, language: language, onWatch: true)
                == IntentAnswers.todayPlan(fresh, now: morning, calendar: utc, language: language))
        }
    }
}

struct LastSessionAnswerTests {
    func summary(daysAgo: Int, kind: SessionKind = .training, name: String, minutes: Double = 60, meters: Double = 5000,
                 sprints: Int = 5, fitnessTest: Bool = false) -> SessionSummary {
        let record = SessionRecord(kind: kind, startDate: morning.addingTimeInterval(Double(-daysAgo) * 86_400 + 3600))
        var s = SessionSummary(record: record, analysis: SessionAnalysis(record: record, settings: AppSettings(),
                                                                         context: AnalysisContext(currentYear: 2026)))
        s.name = name
        s.activeSeconds = minutes * 60
        s.meters = meters
        s.sprints = sprints
        s.topSpeed = 9.4
        s.sustainedTopSpeed = 8.1
        s.averageHeartRate = 7391
        s.maxHeartRate = 8462
        if fitnessTest { s.fitnessTest = FitnessTestOutcome(kind: .submax, complete: true) }
        return s
    }

    @Test func tellsTheLatestMatchOrTraining() {
        let sessions = [
            summary(daysAgo: 3, name: "Training"),
            summary(daysAgo: 1, kind: .match, name: "vs FK Dubina", minutes: 82.2, meters: 8400, sprints: 14),
            summary(daysAgo: 0, name: "Fitness test", fitnessTest: true),
        ]
        #expect(IntentAnswers.lastSession(sessions, now: morning, calendar: utc, language: .en)
            == "Last session: vs FK Dubina, yesterday. 82 minutes, 8.40 km, 14 sprints, top speed 29.2 km/h.")
        #expect(IntentAnswers.lastSession(sessions, now: morning, calendar: utc, language: .de)
            == "Zuletzt: vs FK Dubina, gestern. 82 Minuten, 8,40 km, 14 Sprints, Höchstgeschwindigkeit 29,2 km/h.")
    }

    @Test func neverSaysTheHeartRate() {
        for language in AppLanguage.allCases {
            let text = IntentAnswers.lastSession([summary(daysAgo: 0, name: "Training")], now: morning, calendar: utc,
                                                 language: language)
            #expect(!text.contains("7391") && !text.contains("8462"), "\(language): \(text)")
        }
    }

    @Test func countsInEveryLanguage() {
        func text(_ minutes: Double, _ sprints: Int, _ language: AppLanguage) -> String {
            IntentAnswers.lastSession([summary(daysAgo: 4, name: "Trénink", minutes: minutes, sprints: sprints)], now: morning,
                                      calendar: utc, language: language)
        }
        #expect(text(1, 1, .cs) == "Naposledy: Trénink, před 4 dny. 1 minuta, 5,00 km, 1 sprint, nejvyšší rychlost 29,2 km/h.")
        #expect(text(2, 5, .cs).contains("2 minuty, 5,00 km, 5 sprintů"))
        #expect(text(22, 22, .pl).contains("22 minuty, 5,00 km, 22 sprinty"))
        #expect(text(5, 0, .fr).contains("5 minutes, 5,00 km, 0 sprint,"))
        #expect(text(1, 2, .en).contains("1 minute, 5.00 km, 2 sprints"))
    }

    /// Indoors or with location off: no "0 km, top speed 0 km/h", only the time.
    @Test func withoutGPSOnlyTheMinutes() {
        let indoors = [summary(daysAgo: 1, name: "Training", minutes: 62, meters: 0, sprints: 0)]
        #expect(IntentAnswers.lastSession(indoors, now: morning, calendar: utc, language: .en)
            == "Last session: Training, yesterday. 62 minutes, no GPS data.")
        #expect(IntentAnswers.lastSession(indoors, now: morning, calendar: utc, language: .cs)
            == "Naposledy: Training, včera. 62 minut, bez dat z GPS.")
        for language in AppLanguage.allCases {
            let text = IntentAnswers.lastSession(indoors, now: morning, calendar: utc, language: language)
            #expect(!text.contains("km") && !text.contains("0,0") && !text.contains("0.0"), "\(language): \(text)")
        }
    }

    /// A name cleared in the details would leave "Last session: , yesterday."
    @Test func aClearedNameSaysTheKind() {
        let match = [summary(daysAgo: 1, kind: .match, name: "  ", minutes: 90)]
        #expect(IntentAnswers.lastSession(match, now: morning, calendar: utc, language: .en)
            == "Last session: Match, yesterday. 90 minutes, 5.00 km, 5 sprints, top speed 29.2 km/h.")
        #expect(IntentAnswers.lastSession(match, now: morning, calendar: utc, language: .pl).hasPrefix("Ostatnio: Mecz, wczoraj."))
        let indoors = [summary(daysAgo: 0, name: "", minutes: 45, meters: 0)]
        #expect(IntentAnswers.lastSession(indoors, now: morning, calendar: utc, language: .de)
            == "Zuletzt: Training, heute. 45 Minuten, ohne GPS-Daten.")
    }

    @Test func noMatchOrTrainingYet() {
        let onlyTest = [summary(daysAgo: 0, name: "Fitness test", fitnessTest: true)]
        for language in AppLanguage.allCases {
            let none = IntentStrings.strings(language).noSessions
            #expect(IntentAnswers.lastSession(onlyTest, now: morning, calendar: utc, language: language) == none)
            #expect(IntentAnswers.lastSession([], now: morning, calendar: utc, language: language) == none)
        }
    }
}

private let (i1, i2) = (Probe.ints[0], Probe.ints[1])
private let (s1, s2, s3, s4) = (Probe.texts[0], Probe.texts[1], Probe.texts[2], Probe.texts[3])

extension LocalizationAuditTests {
    static func fields(of s: IntentStrings) -> [String: [String]] {
        [
            "watchBusy": [s.watchBusy], "watchGuidedOpen": [s.watchGuidedOpen], "watchFitnessTestOpen": [s.watchFitnessTestOpen],
            "watchBatteryLow": [s.watchBatteryLow], "openApp": [s.openApp], "openPhoneApp": [s.openPhoneApp],
            "plan": [s.plan(s1, s2)], "nextMatch": [s.nextMatch(s1)], "checkInOpen": [s.checkInOpen],
            "readiness": [s.readiness(i1, s1)],
            "noSessions": [s.noSessions],
            "lastSession": [s.lastSession(s1, s2, i1, s3, i2, s4)] + Probe.counts.map { s.lastSession(s1, s2, $0, s3, $0, s4) },
            "lastSessionWithoutGPS": [s.lastSessionWithoutGPS(s1, s2, i1)] + Probe.counts.map { s.lastSessionWithoutGPS(s1, s2, $0) },
        ]
    }
}
